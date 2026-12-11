-- BACKUP 20261210: game.ServerStorage.HikingTrailGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- Hiking map generator: a multi-summit traverse east of the farm.
-- The route climbs three peaks and links them along raised ridges, so there is no single
-- cone to spiral up (and cut across). Cliff bands make the flanks unwalkable.
local M = {}

local CFG = {
	seed = 1337,
	minX = 108, maxX = 2348,      -- 14 x 10 chunks of 160 studs, all on the voxel grid
	minZ = -800, maxZ = 800,
	chunk = 160,
	res = 4,
	baseY = 16,
	plainY = 12,
	waterLevel = 6,
	rockLine = 130,
	snowLine = 300,

	cliffStart = 105,
	cliffBand = 24,
	cliffRiser = 0.15,
	cliffStrength = 0.9,
	cliffClear = 24,              -- cliffs ease off only this close to the trail

	trailHalf = 6.5,
	trailFeather = 13,
	trailBlend = 26,             -- height is averaged over this radius so hairpin turns
	                             -- merge into one landing instead of two stacked shelves
	maxGrade = 0.45,

	-- peaks 1-4 are on the route, the rest are scenery
	peaks = {
		-- `flat` gives each route summit a small plateau, so the trail can actually reach the
		-- top instead of stopping short on a spire no switchback can climb
		{x=560,  z=340,  h=200, r=300, sharp=1.45, flat=45, name="เขาหญ้า"},
		{x=920,  z=-380, h=260, r=290, sharp=1.55, flat=45, name="เขาลม"},
		{x=1400, z=40,   h=340, r=330, sharp=1.65, flat=50, name="เขาหิน"},
		{x=1900, z=380,  h=470, r=370, sharp=1.80, flat=60, name="ยอดหมอก"},
		{x=300,  z=-520, h=120, r=200, sharp=1.20},
		{x=260,  z=110,  h=40,  r=150, sharp=1.00},
		{x=2100, z=-380, h=250, r=230, sharp=1.60},
		{x=1500, z=-620, h=200, r=220, sharp=1.50},
		{x=820,  z=700,  h=180, r=210, sharp=1.50},
	},
	-- raised, steep-sided spines joining the route summits
	ridges = {
		{a=1, b=2, width=200, height=0.55},
		{a=2, b=3, width=200, height=0.58},
		{a=3, b=4, width=330, height=0.60},
	},
	lake = {x=470, z=-200, r=130, depth=30},

	route = {
		-- a long lowland approach: out past the lake, round the foot of the range, then in
		{op="path", pts={{108,40},{185,65},{260,40},{320,-10},{350,-80},{330,-170},{370,-290},
			{490,-340},{600,-300},{640,-220},{650,-140},{620,-60},{560,0},{480,50},{400,100},{340,140},{314,168}}},
		-- Each peak is climbed on one face and descended on another. The two sweeps must not
		-- share any bearing, or the ascent and descent corridors cross at different heights
		-- and leave a wall standing across the path.
		--   peak 1: up 173-257, down 290-350      peak 2: up  98-182, down  10-70
		--   peak 3: up 208-292, down 350-50       peak 4: up 188-272 (summit, no descent)
		-- Ascent and descent never share a bearing, and any sweep that runs up a ridge stays
		-- narrow enough to keep both ends on the crest.
		--   peak 1: up 173-257 (open face), down 273-321 (to the ridge)
		--   peak 2: up  91-143, down  17-65     peak 3: up 195-247, down  13-61
		--   peak 4: up 192-242 (summit)
		{op="zig", peak=1, dir="up",   bearing=215, rOut=300, rMin=60, legs=5, spread=42},
		{op="zig", peak=1, dir="down", bearing=297, rOut=240, rMin=60, legs=4, spread=24},
		{op="ridge", a=1, b=2, to=230},
		{op="zig", peak=2, dir="up",   bearing=117, rOut=230, rMin=60, legs=4, spread=26},
		{op="zig", peak=2, dir="down", bearing=41,  rOut=220, rMin=60, legs=4, spread=24},
		{op="ridge", a=2, b=3, to=230},
		{op="zig", peak=3, dir="up",   bearing=221, rOut=230, rMin=60, legs=4, spread=26},
		{op="zig", peak=3, dir="down", bearing=37,  rOut=220, rMin=60, legs=4, spread=24},
		{op="ridge", a=3, b=4, to=300},
		{op="zig", peak=4, dir="up",   bearing=217, rOut=300, rMin=60, legs=5, spread=32},
	},
}
M.CFG = CFG

local noise = math.noise
local sqrt, floor, ceil, clamp, min, max, abs = math.sqrt, math.floor, math.ceil, math.clamp, math.min, math.max, math.abs

local function smooth(t) return t*t*(3-2*t) end

local function fbm(x, z, scale, oct, off)
	local amp, freq, sum, norm = 1, 1/scale, 0, 0
	for i = 1, oct do
		sum = sum + noise(x*freq, off + i*17.3, z*freq) * amp
		norm = norm + amp
		amp = amp * 0.5
		freq = freq * 2.05
	end
	return sum / norm
end
M.fbm = fbm

function M.waypoints()
	if M._wp then return M._wp end
	local wp = {}
	local function push(x, z)
		local last = wp[#wp]
		if last and (last[1]-x)^2 + (last[2]-z)^2 < 1 then return end
		wp[#wp+1] = {x, z}
	end

	for _, seg in ipairs(CFG.route) do
		if seg.op == "path" then
			for _, p in ipairs(seg.pts) do push(p[1], p[2]) end

		elseif seg.op == "zig" then
			-- Switchbacks: each leg follows the contour round the peak, sweeping `spread`
			-- degrees either side of `bearing`, then hairpins back. The radius shrinks by a
			-- constant fraction per leg so the gradient stays even as the cone steepens.
			local P = CFG.peaks[seg.peak]
			local n = seg.legs
			-- constant radial step, chosen so neighbouring legs stay further apart than the
			-- carved corridor is wide; otherwise their cut banks eat into each other's tread
			local radii = {}
			for i = 0, n do radii[#radii+1] = seg.rOut + (seg.rMin - seg.rOut) * (i/n) end
			local down = (seg.dir == "down")
			if down then
				push(P.x, P.z)
				local rev = {}
				for i = #radii, 1, -1 do rev[#rev+1] = radii[i] end
				radii = rev
			end
			for leg = 1, n do
				local rA, rB = radii[leg], radii[leg+1]
				local s = ((leg % 2) == 1) and 1 or -1
				local aA = seg.bearing - s * seg.spread
				local aB = seg.bearing + s * seg.spread
				if leg == 1 and not down then aA = seg.bearing end
				for k = 1, 7 do
					local t = k/7
					local ang = math.rad(aA + (aB - aA)*t)
					local r = rA + (rB - rA)*t
					push(P.x + math.cos(ang)*r, P.z + math.sin(ang)*r)
				end
			end
			if not down then push(P.x, P.z) end

		elseif seg.op == "arc" then
			local P = CFG.peaks[seg.peak]
			local steps = seg.steps or 10
			for i = 0, steps do
				local ang = math.rad(seg.from + (seg.to - seg.from) * (i/steps))
				push(P.x + math.cos(ang)*seg.r, P.z + math.sin(ang)*seg.r)
			end

		elseif seg.op == "ridge" then
			-- walk the crest line between two summits
			local A, B = CFG.peaks[seg.a], CFG.peaks[seg.b]
			local vx, vz = B.x - A.x, B.z - A.z
			local L = sqrt(vx*vx + vz*vz)
			local ux, uz = vx/L, vz/L
			local here = wp[#wp]
			local sx, sz = here[1], here[2]
			local ex, ez = B.x - ux*seg.to, B.z - uz*seg.to
			-- if the previous leg already finished past this point, there is nothing to walk
			if (ex-sx)*ux + (ez-sz)*uz <= 8 then continue end
			for i = 0, 4 do
				local t = i/4
				-- a gentle weave so the crest walk is not a dead straight line
				local wob = math.sin(t * math.pi) * 26
				push(sx + (ex-sx)*t - uz*wob, sz + (ez-sz)*t + ux*wob)
			end
		end
	end
	M._wp = wp
	return wp
end

function M.lakeMask(x, z)
	local L = CFG.lake
	local dx, dz = x - L.x, z - L.z
	return clamp(1 - sqrt(dx*dx + dz*dz)/(L.r*1.35), 0, 1)
end

function M.landform(x, z)
	local h = CFG.baseY + fbm(x, z, 420, 5, CFG.seed) * 42
	h = h + fbm(x, z, 70, 3, CFG.seed + 91) * 9

	for _, p in ipairs(CFG.peaks) do
		local dx, dz = x - p.x, z - p.z
		local d = sqrt(dx*dx + dz*dz)
		if d < p.r then
			local flat = p.flat or 0
			local s
			if d <= flat then
				s = 1
			else
				s = smooth((1 - d/p.r) / (1 - flat/p.r)) ^ p.sharp
			end
			-- the plateau is level, and the noise fades back in beyond its rim rather than
			-- switching on at a step
			local ridge = 1 + fbm(x, z, 90, 3, p.x) * 0.24 * smooth(clamp((d - flat)/70, 0, 1))
			h = h + p.h * s * ridge
		end
	end

	for _, rg in ipairs(CFG.ridges) do
		local A, B = CFG.peaks[rg.a], CFG.peaks[rg.b]
		local vx, vz = B.x - A.x, B.z - A.z
		local L2 = vx*vx + vz*vz
		local t = clamp(((x - A.x)*vx + (z - A.z)*vz)/L2, 0, 1)
		local px, pz = A.x + vx*t, A.z + vz*t
		local d = sqrt((x-px)^2 + (z-pz)^2)
		if d < rg.width then
			local lateral = smooth(clamp(1 - d/rg.width, 0, 1)) ^ 0.5
			-- the spine must die away inside each cone, or it piles a shoulder higher than
			-- the summit itself
			local dA = sqrt((x-A.x)^2 + (z-A.z)^2)
			local dB = sqrt((x-B.x)^2 + (z-B.z)^2)
			local along = min(smooth(clamp(dA/(A.r*0.85), 0, 1)), smooth(clamp(dB/(B.r*0.85), 0, 1)))
			local crest = min(A.h, B.h) * rg.height
			h = h + crest * lateral * along * (1 + fbm(x, z, 120, 3, rg.a*31) * 0.18)
		end
	end

	local L = CFG.lake
	local dx, dz = x - L.x, z - L.z
	local dl = sqrt(dx*dx + dz*dz)
	if dl < L.r then
		h = h + ((CFG.waterLevel - L.depth) - h) * smooth(1 - dl/L.r)
	end

	local fz = min(clamp((z - CFG.minZ)/160, 0, 1), clamp((CFG.maxZ - z)/160, 0, 1))
	local fe = clamp((CFG.maxX - x)/160, 0, 1)
	h = CFG.plainY + (h - CFG.plainY) * smooth(min(fz, fe))
	h = h * smooth(clamp((x - CFG.minX - 20)/120, 0, 1))

	local rim = min(clamp((z - CFG.minZ)/45, 0, 1), clamp((CFG.maxZ - z)/45, 0, 1), clamp((CFG.maxX - x)/45, 0, 1))
	return h * smooth(rim)
end

function M.baseHeight(x, z)
	local h = M.landform(x, z)
	if h <= CFG.cliffStart then return h end
	local d = M.trailInfo(x, z)
	local t = clamp((d - CFG.trailFeather)/(CFG.cliffClear - CFG.trailFeather), 0, 1)
	local strength = CFG.cliffStrength * smooth(t)
	if strength < 0.01 then return h end

	local over = h - CFG.cliffStart
	local band = CFG.cliffBand * (1 + fbm(x, z, 260, 2, CFG.seed + 12) * 0.25)
	local f = over / band
	local i = floor(f)
	local lo = 0.5 - CFG.cliffRiser*0.5
	local stepped = clamp(((f - i) - lo)/CFG.cliffRiser, 0, 1)
	local terraced = CFG.cliffStart + (i + stepped) * band
	return h + (terraced - h) * clamp(over/70, 0, 1) * strength
end

function M.samples()
	if M._pts then return M._pts, M._grid end
	local wp = M.waypoints()
	local pts = {}
	for i = 1, #wp - 1 do
		local a, b = wp[i], wp[i+1]
		local dx, dz = b[1]-a[1], b[2]-a[2]
		local len = sqrt(dx*dx + dz*dz)
		local n = max(1, floor(len/4))
		for j = 0, n-1 do
			local t = j/n
			pts[#pts+1] = {a[1]+dx*t, a[2]+dz*t, 0, 0, 0}
		end
	end
	pts[#pts+1] = {wp[#wp][1], wp[#wp][2], 0, 0, 0}
	for i, p in ipairs(pts) do p[5] = i end

	for _, p in ipairs(pts) do p[3] = M.landform(p[1], p[2]) end

	for _ = 1, 24 do
		local src = table.create(#pts)
		for i, p in ipairs(pts) do src[i] = p[3] end
		for i = 2, #pts-1 do
			pts[i][3] = (src[i-1] + src[i]*2 + src[i+1]) * 0.25
		end
	end

	local g = CFG.maxGrade
	for i = 2, #pts do
		local d = sqrt((pts[i][1]-pts[i-1][1])^2 + (pts[i][2]-pts[i-1][2])^2)
		pts[i][3] = min(pts[i][3], pts[i-1][3] + g*d)
	end
	for i = #pts-1, 1, -1 do
		local d = sqrt((pts[i][1]-pts[i+1][1])^2 + (pts[i][2]-pts[i+1][2])^2)
		pts[i][3] = min(pts[i][3], pts[i+1][3] + g*d)
	end

	local acc = 0
	pts[1][4] = 0
	for i = 2, #pts do
		acc = acc + sqrt((pts[i][1]-pts[i-1][1])^2 + (pts[i][2]-pts[i-1][2])^2)
		pts[i][4] = acc
	end
	M._len = acc

	local grid = {}
	for _, p in ipairs(pts) do
		local k = floor(p[1]/48) .. "_" .. floor(p[2]/48)
		local t = grid[k]
		if not t then t = {} grid[k] = t end
		t[#t+1] = p
	end
	M._pts, M._grid = pts, grid
	return pts, grid
end

-- height of one sample's ramp, extended along its own tangent to the query point
local function projected(pts, p, x, z)
	local i = p[5]
	local prev, nxt = pts[i-1] or p, pts[i+1] or p
	local tx, tz = nxt[1] - prev[1], nxt[2] - prev[2]
	local tlen = sqrt(tx*tx + tz*tz)
	if tlen < 0.001 then return p[3] end
	tx, tz = tx/tlen, tz/tlen
	local along = (x - p[1])*tx + (z - p[2])*tz
	local ref = (along >= 0) and nxt or prev
	local run = sqrt((ref[1]-p[1])^2 + (ref[2]-p[2])^2)
	if run < 0.001 then return p[3] end
	return p[3] + (ref[3] - p[3]) / run * abs(along)
end

-- Distance to the trail plus the height it wants the ground to be there. Taking only the
-- nearest sample leaves a hard seam where two switchback legs run close together, which a
-- walker cannot climb over, so nearby samples are blended by distance instead.
function M.trailInfo(x, z)
	local _, grid = M.samples()
	local pts = M._pts
	local R = CFG.trailBlend
	local gx, gz = floor(x/48), floor(z/48)
	local best, bd = nil, 1e9
	local sumW, sumH = 0, 0
	for a = -1, 1 do
		for b = -1, 1 do
			local t = grid[(gx+a) .. "_" .. (gz+b)]
			if t then
				for _, p in ipairs(t) do
					local dx, dz = x-p[1], z-p[2]
					local d2 = dx*dx + dz*dz
					if d2 < bd then bd = d2 best = p end
					if d2 < R*R then
						local w = (1 - sqrt(d2)/R)^2 + 1e-3
						sumW = sumW + w
						sumH = sumH + projected(pts, p, x, z) * w
					end
				end
			end
		end
	end
	if not best then return 1e9, nil, 0 end
	local ty = (sumW > 0) and (sumH / sumW) or projected(pts, best, x, z)
	return sqrt(bd), ty, best[4]
end

function M.finalHeight(x, z)
	local h = M.baseHeight(x, z)
	local d, ty, s = M.trailInfo(x, z)
	if not ty then return h, 0, 0 end
	local w
	if d <= CFG.trailHalf then w = 1
	elseif d >= CFG.trailFeather then w = 0
	else w = smooth(1 - (d - CFG.trailHalf)/(CFG.trailFeather - CFG.trailHalf)) end
	if w > 0 then h = h + (ty - h)*w end
	return h, w, s
end

local MAT = {
	air = Enum.Material.Air, grass = Enum.Material.Grass, leafy = Enum.Material.LeafyGrass,
	ground = Enum.Material.Ground, rock = Enum.Material.Rock, slate = Enum.Material.Slate,
	snow = Enum.Material.Snow, sand = Enum.Material.Sand, water = Enum.Material.Water,
}
M.MAT = MAT

function M.chunkDim()
	return (CFG.maxX - CFG.minX)/CFG.chunk, (CFG.maxZ - CFG.minZ)/CFG.chunk
end

function M.generateChunk(ci, ck)
	local res = CFG.res
	local x0 = CFG.minX + (ci-1)*CFG.chunk
	local z0 = CFG.minZ + (ck-1)*CFG.chunk
	local n = CFG.chunk/res

	local H, W = {}, {}
	local hi, lo = -1e9, 1e9
	for i = 0, n+1 do
		H[i], W[i] = {}, {}
		local wx = x0 + (i-0.5)*res
		for k = 0, n+1 do
			local h, w = M.finalHeight(wx, z0 + (k-0.5)*res)
			H[i][k], W[i][k] = h, w
			if i >= 1 and i <= n and k >= 1 and k <= n then
				if h > hi then hi = h end
				if h < lo then lo = h end
			end
		end
	end

	local floorY = floor((lo - 30)/res)*res
	local topY = ceil((max(hi, CFG.waterLevel) + 6)/res)*res
	local ny = (topY - floorY)/res

	local mats, occs = {}, {}
	for i = 1, n do
		mats[i], occs[i] = table.create(ny), table.create(ny)
		for y = 1, ny do
			mats[i][y] = table.create(n)
			occs[i][y] = table.create(n)
		end
		local wx = x0 + (i-0.5)*res
		for k = 1, n do
			local wz = z0 + (k-0.5)*res
			local h, onTrail = H[i][k], W[i][k]
			local gx = (H[i+1][k] - H[i-1][k])/(2*res)
			local gz = (H[i][k+1] - H[i][k-1])/(2*res)
			local steep = sqrt(gx*gx + gz*gz)
			local wet = M.lakeMask(wx, wz) > 0

			local surf
			if onTrail > 0.45 then surf = MAT.ground
			elseif wet and h < CFG.waterLevel + 3 then surf = MAT.sand
			elseif h > CFG.snowLine + fbm(wx, wz, 60, 2, 7)*26 then surf = MAT.snow
			elseif steep > 0.95 then surf = MAT.rock
			elseif h > CFG.rockLine then surf = (steep > 0.55) and MAT.rock or MAT.slate
			elseif steep > 0.8 then surf = MAT.rock
			else surf = (fbm(wx, wz, 55, 2, 3) > 0.12) and MAT.leafy or MAT.grass end
			local deep = (surf == MAT.snow or surf == MAT.rock or surf == MAT.slate) and MAT.rock or MAT.ground

			for y = 1, ny do
				local bottom = floorY + (y-1)*res
				local occ = clamp((h - bottom)/res, 0, 1)
				local mat
				if occ > 0 then
					local depth = h - (bottom + res*0.5)
					mat = (depth < 3) and surf or ((depth < 16) and deep or MAT.rock)
				elseif wet and bottom + res*0.5 < CFG.waterLevel then
					mat, occ = MAT.water, 1
				else
					mat, occ = MAT.air, 0
				end
				mats[i][y][k] = mat
				occs[i][y][k] = occ
			end
		end
	end

	for _, v in ipairs({x0, floorY, z0, x0 + CFG.chunk, topY, z0 + CFG.chunk}) do
		assert(v % res == 0, ("chunk region off the %d-stud grid: %s"):format(res, tostring(v)))
	end
	workspace.Terrain:WriteVoxels(
		Region3.new(Vector3.new(x0, floorY, z0), Vector3.new(x0 + CFG.chunk, topY, z0 + CFG.chunk)),
		res, mats, occs)
	return ny
end

function M.generateAll()
	local nx, nz = M.chunkDim()
	for i = 1, nx do
		for k = 1, nz do M.generateChunk(i, k) end
	end
	return nx*nz
end

return M
