-- BACKUP 20261210: game.ServerStorage.FarmDressing before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- Terrain work for the farm: one consistent water table, a source for the river up in the
-- hills, irrigation ditches serving the plots, and ground that fades out instead of ending
-- at a cliff against the baseplate.
local M = {}

local CFG = {
	res = 4,
	waterY = 0,                       -- the whole farm water table sits here (a voxel
	                                  -- boundary, so the surface lands exactly on it)
	island = {x0=-340, x1=100, z0=-244, z1=286},
	apron  = {x0=-680, x1=140, z0=-680, z1=560, margin=240, edgeY=3},

	river  = {z=-48, half=24, x0=-360, x1=104, bed=-7},
	nsRiver= {x=96,  half=14, z0=-404, z1=56, bed=-6},

	-- the lake up on the hiking map drains west into the river
	outlet = {z=-205, half=9, xLake=384, xGorgeEnd=228, xFallEnd=186, xRiver=100,
	          upperWater=4, upperBed=-4, lowerBed=-6,
	          -- the fall: lake level (4) runs up to a rock sill at xLip, then drops one voxel
	          -- into a plunge pool at the river's level (0)
	          xLip=208, sillBed=0},

	ditches = {
		{x=-253, z0=-32, z1=200},
		{x=-180, z0=-32, z1=200},
		{x=22,   z0=-32, z1=200},
		-- north field, across the river
		{x=-253, z0=-240, z1=-104},
		{x=-180, z0=-240, z1=-104},
		{x=-92,  z0=-240, z1=-104},
		{x=22,   z0=-240, z1=-104},
		{x=-150, z0=-104, z1=-70},   -- draws off the river into the north header
	},
	headers = {
		{z=104, x0=-262, x1=68},
		{z=200, x0=-262, x1=68, skipX={-220}},   -- a bridge at x=-220 would lead to a fence: no gate or path there
		{z=-104, x0=-300, x1=70},
	},
	-- narrow enough that a 16-stud plank bridge spans bank to bank, which is all the room
	-- there is between neighbouring beds
	ditchHalf = 3, ditchBed = -7, ditchBank = 5,

	pond = {x=-396, z=-48, r=62, bed=-8},

	-- livestock paddock south of the new plot row, with its own pond fed off the canals
	pen = {x0=-280, x1=-60, z0=212, z1=272},
	stockPond = {x=-124, z=244, r=17, bed=-7},
	penFeed = {x=-124, z0=196, z1=230},
}
M.CFG = CFG

local MAT = {
	air = Enum.Material.Air, water = Enum.Material.Water, grass = Enum.Material.Grass,
	ground = Enum.Material.Ground, mud = Enum.Material.Mud, sand = Enum.Material.Sand,
	rock = Enum.Material.Rock, slate = Enum.Material.Slate, leafy = Enum.Material.LeafyGrass,
}

local clamp, min, max, abs, sqrt, floor = math.clamp, math.min, math.max, math.abs, math.sqrt, math.floor
local function smooth(t) return t*t*(3-2*t) end
local function lerp(a, b, t) return a + (b-a)*t end

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = {workspace.Terrain}

-- terrain surface height; raycasts pass straight through terrain water, so this is the bed
function M.topAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -320, 0), terrainOnly)
	return hit and hit.Position.Y or 0
end

-- Rewrites columns of terrain. colFn(x, z, existingTop) returns nil to leave a column alone,
-- or {ground=<height>, water=<surface or nil>, surf=<material>, deep=<material>}.
function M.sculpt(x0, z0, x1, z1, y0, y1, colFn)
	local res = CFG.res
	x0, z0, y0 = floor(x0/res)*res, floor(z0/res)*res, floor(y0/res)*res
	x1, z1, y1 = math.ceil(x1/res)*res, math.ceil(z1/res)*res, math.ceil(y1/res)*res
	local written = 0
	for cx = x0, x1 - 1, 160 do
		for cz = z0, z1 - 1, 160 do
			local ex, ez = min(cx + 160, x1), min(cz + 160, z1)
			local reg = Region3.new(Vector3.new(cx, y0, cz), Vector3.new(ex, y1, ez))
			local mats, occs = workspace.Terrain:ReadVoxels(reg, res)
			local nx, ny, nz = mats.Size.X, mats.Size.Y, mats.Size.Z
			local touched = false
			local waterCells = {}
			for i = 1, nx do
				local wx = cx + (i - 0.5) * res
				for k = 1, nz do
					local wz = cz + (k - 0.5) * res
					local top, exact
					for y = ny, 1, -1 do
						if occs[i][y][k] > 0 and mats[i][y][k] ~= MAT.water then
							top = y0 + (y - 0.5) * res
							exact = y0 + (y - 1) * res + occs[i][y][k] * res   -- true surface height
							break
						end
					end
					local spec = colFn(wx, wz, top, exact)
					if spec and spec.water and exact and not spec.raise then
						-- water channels only ever cut down: a channel written later must not fill in the
						-- bed of one written earlier where the two cross, and a bank it would not deepen
						-- is left exactly as it is (materials, paths and plot beds included)
						if exact >= spec.water and spec.ground >= exact then
							spec = nil
						else
							spec.ground = min(spec.ground, exact)
						end
					end
					if spec and spec.water and spec.ground < spec.water and spec.ground > spec.water - res then
						-- a bed inside the top water voxel leaves that voxel part solid, and the engine
						-- will not put water in it: the surface would show as dry ground. Drop it a voxel.
						spec.ground = spec.water - res
					end
					if spec then
						touched = true
						for y = 1, ny do
							local bottom = y0 + (y - 1) * res
							local o = clamp((spec.ground - bottom) / res, 0, 1)
							if o > 0 then
								local depth = spec.ground - (bottom + res * 0.5)
								mats[i][y][k] = (depth < 3) and spec.surf or (spec.deep or spec.surf)
								occs[i][y][k] = o
							else
								-- water is laid down in a second pass; the engine refuses to
								-- overwrite a partially filled solid voxel with water directly
								mats[i][y][k] = MAT.air
								occs[i][y][k] = 0
								if spec.water and bottom < spec.water then
									waterCells[#waterCells+1] = {i, y, k}
								end
							end
						end
					end
				end
			end
			if touched then
				workspace.Terrain:WriteVoxels(reg, res, mats, occs)   -- clears first
				if #waterCells > 0 then
					for _, c in ipairs(waterCells) do
						mats[c[1]][c[2]][c[3]] = MAT.water
						occs[c[1]][c[2]][c[3]] = 1
					end
					workspace.Terrain:WriteVoxels(reg, res, mats, occs)
				end
				written += 1
			end
		end
	end
	return written
end

-- ground that fades out to baseplate level, so the farm is not an island with a cut edge
function M.apron()
	local A, I = CFG.apron, CFG.island
	local bp = workspace:FindFirstChild("Baseplate3")
	local floorY = bp and (bp.Position.Y + bp.Size.Y/2 - 3) or -36
	return M.sculpt(A.x0, A.z0, A.x1, A.z1, -48, 24, function(x, z, top)
		if top then return nil end                       -- never touch what is already there
		local dx = max(I.x0 - x, x - I.x1, 0)
		local dz = max(I.z0 - z, z - I.z1, 0)
		local d = sqrt(dx*dx + dz*dz)
		if d >= A.margin then return nil end
		local h = lerp(floorY, A.edgeY, smooth(clamp(1 - d / A.margin, 0, 1)))
		return {ground = h, surf = (h > -2) and MAT.grass or MAT.ground, deep = MAT.ground}
	end)
end

-- one channel profile, shared by the river, the ditches and the outlet stream
local function channel(dist, half, bank, bed, bankRun)
	if dist >= half + bankRun then return nil end
	if dist <= half then
		return lerp(bed, bed + 1.5, smooth(dist / half))
	end
	return lerp(bed + 1.5, bank, smooth(clamp((dist - half) / bankRun, 0, 1)))
end

function M.river()
	local R = CFG.river
	local banks = {}
	for x = floor(R.x0/4)*4, R.x1, 4 do
		banks[x] = min(M.topAt(x, R.z - R.half - 26), M.topAt(x, R.z + R.half + 26))
	end
	return M.sculpt(R.x0, R.z - R.half - 28, R.x1, R.z + R.half + 28, -28, 28, function(x, z)
		local bank = banks[floor(x/4)*4] or 4
		local g = channel(abs(z - R.z), R.half, max(bank, CFG.waterY + 1.5), R.bed, 26)
		if not g then return nil end
		return {ground = g, water = CFG.waterY,
			surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
	end)
end

function M.nsRiver()
	local R = CFG.nsRiver
	local banks = {}
	for z = floor(R.z0/4)*4, R.z1, 4 do
		banks[z] = min(M.topAt(R.x - R.half - 22, z), M.topAt(R.x + R.half + 22, z))
	end
	return M.sculpt(R.x - R.half - 24, R.z0, R.x + R.half + 24, R.z1, -28, 28, function(x, z)
		local bank = banks[floor(z/4)*4] or 4
		local g = channel(abs(x - R.x), R.half, max(bank, CFG.waterY + 1.5), R.bed, 22)
		if not g then return nil end
		return {ground = g, water = CFG.waterY,
			surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
	end)
end

-- the lake on the hiking map spills west, drops down a rocky step and joins the river
function M.outlet()
	local O = CFG.outlet
	local banks = {}
	for x = floor(O.xRiver/4)*4, O.xLake, 4 do
		banks[x] = min(M.topAt(x, O.z - O.half - 16), M.topAt(x, O.z + O.half + 16))
	end
	return M.sculpt(O.xRiver, O.z - O.half - 18, O.xLake, O.z + O.half + 18, -28, 48, function(x, z)
		local bed, water, rocky, raise
		if x >= O.xGorgeEnd then
			bed, water, rocky = O.upperBed, O.upperWater, true          -- gorge through the lake rim
		elseif x >= O.xLip then
			-- the bed climbs to a rock sill and the lake level runs right up to its edge
			bed = lerp(O.upperBed, O.sillBed, smooth((O.xGorgeEnd - x) / (O.xGorgeEnd - O.xLip)))
			water, rocky, raise = O.upperWater, true, true
		elseif x >= O.xFallEnd then
			bed, water, rocky, raise = O.lowerBed, CFG.waterY, true, true   -- the plunge pool
		else
			bed, water, rocky = O.lowerBed, CFG.waterY, false            -- run out to the river
		end
		local bank = banks[floor(x/4)*4] or 6
		local g = channel(abs(z - O.z), O.half, max(bank, (water or CFG.waterY) + 1.5), bed, 18)
		if not g then return nil end
		return {ground = g, water = water, raise = raise,
			surf = rocky and MAT.rock or ((g < CFG.waterY + 1) and MAT.mud or MAT.grass),
			deep = rocky and MAT.rock or MAT.ground}
	end)
end

function M.ditches()
	local n = 0
	local half, bed, run = CFG.ditchHalf, CFG.ditchBed, CFG.ditchBank
	for _, d in ipairs(CFG.ditches) do
		local banks = {}
		for z = floor(d.z0/4)*4, d.z1, 4 do
			banks[z] = min(M.topAt(d.x - half - run, z), M.topAt(d.x + half + run, z))
		end
		n += M.sculpt(d.x - half - run - 4, d.z0, d.x + half + run + 4, d.z1, -20, 24, function(x, z)
			local bank = banks[floor(z/4)*4] or 5
			local g = channel(abs(x - d.x), half, max(bank, CFG.waterY + 1.5), bed, run)
			if not g then return nil end
			return {ground = g, water = CFG.waterY,
				surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
		end)
	end
	for _, H in ipairs(CFG.headers) do
		local banks = {}
		for x = floor(H.x0/4)*4, H.x1, 4 do
			banks[x] = min(M.topAt(x, H.z - half - run), M.topAt(x, H.z + half + run))
		end
		n += M.sculpt(H.x0, H.z - half - run - 4, H.x1, H.z + half + run + 4, -20, 24, function(x, z)
			local bank = banks[floor(x/4)*4] or 5
			local g = channel(abs(z - H.z), half, max(bank, CFG.waterY + 1.5), bed, run)
			if not g then return nil end
			return {ground = g, water = CFG.waterY,
				surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
		end)
	end
	return n
end

function M.pond()
	local P = CFG.pond
	return M.sculpt(P.x - P.r - 24, P.z - P.r - 24, P.x + P.r + 24, P.z + P.r + 24, -24, 24, function(x, z, top)
		local d = sqrt((x - P.x)^2 + (z - P.z)^2)
		if d >= P.r then return nil end
		local bank = max(top or 3, CFG.waterY + 1)
		local t = d / P.r
		local g = (t < 0.72) and lerp(P.bed, P.bed + 2, smooth(t/0.72))
			or lerp(P.bed + 2, bank, smooth((t - 0.72)/0.28))
		return {ground = g, water = CFG.waterY,
			surf = (g < CFG.waterY + 1) and MAT.sand or MAT.grass, deep = MAT.ground}
	end)
end

-- any leftover water above the table would read as a second, impossible water level
function M.levelStrayWater()
	local res = CFG.res
	local fixed = 0
	for cx = -560, 104, 160 do
		for cz = -560, 396, 160 do
			local reg = Region3.new(Vector3.new(cx, -28, cz), Vector3.new(min(cx+160, 108), 40, min(cz+160, 400)))
			local mats, occs = workspace.Terrain:ReadVoxels(reg, res)
			local touched = false
			for i = 1, mats.Size.X do
				for y = 1, mats.Size.Y do
					local bottom = -28 + (y-1)*res
					if bottom >= CFG.waterY then
						for k = 1, mats.Size.Z do
							if mats[i][y][k] == MAT.water then
								mats[i][y][k] = MAT.air
								occs[i][y][k] = 0
								touched = true
								fixed += 1
							end
						end
					end
				end
			end
			if touched then workspace.Terrain:WriteVoxels(reg, res, mats, occs) end
		end
	end
	return fixed
end

-- true where a column belongs to a watercourse, so the field work leaves it alone
function M.inChannel(x, z)
	local R = CFG.river
	if x >= R.x0 and x <= R.x1 and abs(z - R.z) <= R.half + 1 then return true end
	local N = CFG.nsRiver
	if z >= N.z0 and z <= N.z1 and abs(x - N.x) <= N.half + 1 then return true end
	for _, d in ipairs(CFG.ditches) do
		if z >= d.z0 and z <= d.z1 and abs(x - d.x) <= CFG.ditchHalf + 1 then return true end
	end
	for _, H in ipairs(CFG.headers) do
		if x >= H.x0 and x <= H.x1 and abs(z - H.z) <= CFG.ditchHalf + 1 then return true end
	end
	local P = CFG.pond
	if (x - P.x)^2 + (z - P.z)^2 <= (P.r - 6)^2 then return true end
	local O = CFG.outlet
	if x >= O.xRiver and x <= O.xLake and abs(z - O.z) <= O.half + 1 then return true end
	local F = CFG.penFeed
	if z >= F.z0 and z <= F.z1 and abs(x - F.x) <= CFG.ditchHalf + 1 then return true end
	local S = CFG.stockPond
	if (x - S.x)^2 + (z - S.z)^2 <= (S.r - 4)^2 then return true end
	return false
end

-- Each plot is a thin slab laid on the terrain. Left on grass, the LeafyGrass blades are
-- taller than the slab and poke straight through the soil, so the ground under and around
-- every plot becomes bare, level earth set clear below the slab.
function M.plotBeds()
	local plots = workspace:FindFirstChild("FarmPlots")
	if not plots then return 0 end
	local pad, skirt = 4, 15
	local n = 0
	for _, plot in ipairs(plots:GetChildren()) do
		local soil = plot:FindFirstChildWhichIsA("BasePart")
		if soil then
			local b = {
				x0 = soil.Position.X - soil.Size.X/2, x1 = soil.Position.X + soil.Size.X/2,
				z0 = soil.Position.Z - soil.Size.Z/2, z1 = soil.Position.Z + soil.Size.Z/2,
				y  = soil.Position.Y - soil.Size.Y/2 - 3.2,
			}
			n += M.sculpt(b.x0 - skirt - 4, b.z0 - skirt - 4, b.x1 + skirt + 4, b.z1 + skirt + 4, -24, 36,
				function(x, z, top)
					local dx = max(b.x0 - x, x - b.x1, 0)
					local dz = max(b.z0 - z, z - b.z1, 0)
					local d = sqrt(dx*dx + dz*dz)
					if d >= skirt or M.inChannel(x, z) then return nil end
					local g = (d <= pad) and b.y
						or lerp(b.y, top or b.y, smooth(clamp((d - pad)/(skirt - pad), 0, 1)))
					return {
						ground = g,
						surf = (d <= pad + 2) and MAT.ground or MAT.grass,
						deep = MAT.ground,
					}
				end)
		end
	end
	return n
end

-- No grass anywhere on a bed: blades grow taller than the slab is thick and would stand up
-- through the soil, which blocks planting. Convert every grass voxel over the plot footprints
-- (and a margin around them) to bare ground, keeping the shape exactly as it is.
function M.clearGrassOnBeds()
	local plots = workspace:FindFirstChild("FarmPlots")
	if not plots then return 0 end
	local margin = 4
	local changed = 0
	for _, plot in ipairs(plots:GetChildren()) do
		local soil = plot:FindFirstChildWhichIsA("BasePart")
		if soil then
			local x0 = floor((soil.Position.X - soil.Size.X/2 - margin)/4)*4
			local x1 = math.ceil((soil.Position.X + soil.Size.X/2 + margin)/4)*4
			local z0 = floor((soil.Position.Z - soil.Size.Z/2 - margin)/4)*4
			local z1 = math.ceil((soil.Position.Z + soil.Size.Z/2 + margin)/4)*4
			local reg = Region3.new(Vector3.new(x0, -24, z0), Vector3.new(x1, 40, z1))
			local mats, occs = workspace.Terrain:ReadVoxels(reg, 4)
			local touched = false
			for a = 1, mats.Size.X do
				for y = 1, mats.Size.Y do
					for c = 1, mats.Size.Z do
						local m = mats[a][y][c]
						if m == MAT.grass or m == MAT.leafy then
							mats[a][y][c] = MAT.ground
							touched = true
							changed += 1
						end
					end
				end
			end
			if touched then workspace.Terrain:WriteVoxels(reg, 4, mats, occs) end
		end
	end
	return changed
end

-- the paddock floor: level, trodden earth rather than tall grass
function M.penGround()
	local P = CFG.pen
	local cx, cz = (P.x0 + P.x1)/2, (P.z0 + P.z1)/2
	local level = M.topAt(cx, cz)
	local feather = 14
	return M.sculpt(P.x0 - feather - 4, P.z0 - feather - 4, P.x1 + feather + 4, P.z1 + feather + 4, -24, 32,
		function(x, z, top)
			if M.inChannel(x, z) then return nil end
			local S = CFG.stockPond
			if (x - S.x)^2 + (z - S.z)^2 < (S.r + 6)^2 then return nil end
			local dx = max(P.x0 - x, x - P.x1, 0)
			local dz = max(P.z0 - z, z - P.z1, 0)
			local d = sqrt(dx*dx + dz*dz)
			if d >= feather then return nil end
			local g = lerp(level, top or level, smooth(clamp(d/feather, 0, 1)))
			-- worn earth inside, grass creeping back at the edges
			local worn = d < feather * 0.55 and (math.noise(x/26, 5, z/26) > -0.28)
			return {ground = g, surf = worn and MAT.ground or MAT.grass, deep = MAT.ground}
		end)
end

function M.stockPond()
	local S = CFG.stockPond
	local n = M.sculpt(S.x - S.r - 20, S.z - S.r - 20, S.x + S.r + 20, S.z + S.r + 20, -24, 24,
		function(x, z, top)
			local d = sqrt((x - S.x)^2 + (z - S.z)^2)
			if d >= S.r then return nil end
			local bank = max(top or 3, CFG.waterY + 1)
			local t = d / S.r
			local g = (t < 0.62) and lerp(S.bed, S.bed + 2, smooth(t/0.62))
				or lerp(S.bed + 2, bank, smooth((t - 0.62)/0.38))
			return {ground = g, water = CFG.waterY,
				surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
		end)
	-- short channel bringing canal water down to it
	local F = CFG.penFeed
	local half, run = CFG.ditchHalf, CFG.ditchBank
	local banks = {}
	for z = floor(F.z0/4)*4, F.z1, 4 do
		banks[z] = min(M.topAt(F.x - half - run, z), M.topAt(F.x + half + run, z))
	end
	n += M.sculpt(F.x - half - run - 4, F.z0, F.x + half + run + 4, F.z1, -20, 24, function(x, z)
		local bank = banks[floor(z/4)*4] or 5
		local g = channel(abs(x - F.x), half, max(bank, CFG.waterY + 1.5), CFG.ditchBed, run)
		if not g then return nil end
		return {ground = g, water = CFG.waterY,
			surf = (g < CFG.waterY + 1) and MAT.mud or MAT.grass, deep = MAT.ground}
	end)
	return n
end

-- Paths through the farm, painted onto whatever height the ground already has.
CFG.paths = {
	{x = -92,  z0 = -96, z1 = 212, half = 6},
	{z = -10,  x0 = -300, x1 = 70,  half = 6},
	{z = 205,  x0 = -172, x1 = -88, half = 5},
	{x = -170, z0 = 202,  z1 = 216, half = 5},
}

function M.paths()
	local painted = 0
	for _, p in ipairs(CFG.paths) do
		local x0, x1, z0, z1
		if p.x then
			x0, x1 = p.x - p.half - 2, p.x + p.half + 2
			z0, z1 = p.z0, p.z1
		else
			x0, x1 = p.x0, p.x1
			z0, z1 = p.z - p.half - 2, p.z + p.half + 2
		end
		x0, z0 = floor(x0/4)*4, floor(z0/4)*4
		x1, z1 = math.ceil(x1/4)*4, math.ceil(z1/4)*4
		for cx = x0, x1 - 1, 160 do
			for cz = z0, z1 - 1, 160 do
				local ex, ez = min(cx + 160, x1), min(cz + 160, z1)
				local reg = Region3.new(Vector3.new(cx, -24, cz), Vector3.new(ex, 40, ez))
				local mats, occs = workspace.Terrain:ReadVoxels(reg, 4)
				local touched = false
				for a = 1, mats.Size.X do
					local wx = cx + (a - 0.5) * 4
					for c = 1, mats.Size.Z do
						local wz = cz + (c - 0.5) * 4
						local dist = p.x and abs(wx - p.x) or abs(wz - p.z)
						if dist <= p.half and not M.inChannel(wx, wz) then
							for y = mats.Size.Y, 1, -1 do
								if occs[a][y][c] > 0 and mats[a][y][c] ~= MAT.air and mats[a][y][c] ~= MAT.water then
									mats[a][y][c] = Enum.Material.Cobblestone
									if y > 1 then mats[a][y-1][c] = Enum.Material.Cobblestone end
									touched = true
									painted += 1
									break
								end
							end
						end
					end
				end
				if touched then workspace.Terrain:WriteVoxels(reg, 4, mats, occs) end
			end
		end
	end
	return painted
end

function M.terrain()
	local r = {}
	r.apron   = M.apron()
	r.river   = M.river()
	r.ns      = M.nsRiver()
	r.outlet  = M.outlet()
	r.ditches = M.ditches()
	r.pond    = M.pond()
	r.penGround = M.penGround()
	r.stockPond = M.stockPond()
	r.plotBeds = M.plotBeds()
	r.grassCleared = M.clearGrassOnBeds()
	r.paths = M.paths()
	r.strayWater = M.levelStrayWater()
	return r
end

-- ---------------------------------------------------------------- props
local rng = Random.new(20260920)
local WOOD  = Color3.fromRGB(116, 80, 48)
local WOOD2 = Color3.fromRGB(152, 112, 68)

local function part(parent, name, size, cf, colour, mat)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf p.Anchored = true
	p.Color = colour p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Ground height for placing props. Terrain only: a plain raycast happily lands on a tree
-- canopy and leaves whatever you place 50 studs in the air.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = {workspace.Terrain}
function M.groundY(x, z, folder)
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -320, 0), groundParams)
	return hit and hit.Position.Y or 0
end

-- raised beds: timber edging that also hides the floating slab edge of each plot
local function plotEdging(folder)
	local f = Instance.new("Model") f.Name = "RaisedBeds" f.Parent = folder
	local plots = workspace:FindFirstChild("FarmPlots")
	if not plots then return f end
	local n = 0
	for _, plot in ipairs(plots:GetChildren()) do
		local soil = plot:FindFirstChildWhichIsA("BasePart")
		if soil then
			n += 1
			local g = Instance.new("Model") g.Name = plot.Name .. "_Edging" g.Parent = f
			local c, s = soil.Position, soil.Size
			local topY = c.Y + s.Y/2
			-- size the timber so it always reaches the soil beneath, however the ground lies
			local gp = RaycastParams.new()
			gp.FilterType = Enum.RaycastFilterType.Exclude
			gp.FilterDescendantsInstances = {folder, plots}
			local gy = math.huge
			for _, pt in ipairs({
				{c.X - s.X/2, c.Z}, {c.X + s.X/2, c.Z}, {c.X, c.Z - s.Z/2}, {c.X, c.Z + s.Z/2},
				{c.X - s.X/2, c.Z - s.Z/2}, {c.X + s.X/2, c.Z - s.Z/2},
				{c.X - s.X/2, c.Z + s.Z/2}, {c.X + s.X/2, c.Z + s.Z/2},
			}) do
				local hit = workspace:Raycast(Vector3.new(pt[1], 140, pt[2]), Vector3.new(0, -220, 0), gp)
				gy = min(gy, hit and hit.Position.Y or 0)
			end
			local h = max(2.0, topY + 0.7 - (gy - 0.4))
			local y = topY + 0.7 - h/2
			for _, sx in ipairs({-1, 1}) do
				part(g, "Beam", Vector3.new(1.4, h, s.Z + 2.8),
					CFrame.new(c.X + sx*(s.X/2 + 0.7), y, c.Z), WOOD, Enum.Material.WoodPlanks)
			end
			for _, sz in ipairs({-1, 1}) do
				part(g, "Beam", Vector3.new(s.X + 2.8, h, 1.4),
					CFrame.new(c.X, y, c.Z + sz*(s.Z/2 + 0.7)), WOOD, Enum.Material.WoodPlanks)
			end
			for _, sx in ipairs({-1, 1}) do
				for _, sz in ipairs({-1, 1}) do
					part(g, "CornerPost", Vector3.new(2.0, h + 1.6, 2.0),
						CFrame.new(c.X + sx*(s.X/2 + 0.7), y + 0.8, c.Z + sz*(s.Z/2 + 0.7)),
						WOOD2, Enum.Material.Wood)
				end
			end
			-- a little marker board on the near corner
			local post = part(g, "SignPost", Vector3.new(0.6, 5, 0.6),
				CFrame.new(c.X - s.X/2 - 2.6, topY + 1.5, c.Z - s.Z/2 - 2.6), WOOD, Enum.Material.Wood)
			local board = part(g, "Sign", Vector3.new(6, 2, 0.3),
				CFrame.new(post.Position + Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, math.rad(-35), 0),
				WOOD2, Enum.Material.WoodPlanks)
			for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face gui.CanvasSize = Vector2.new(300, 100) gui.LightInfluence = 0.3
				gui.Parent = board
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1
				t.TextScaled = true t.Font = Enum.Font.SourceSansBold
				t.TextColor3 = Color3.fromRGB(255, 246, 225)
				t.Text = "แปลงที่ " .. (plot.Name:match("%d+") or "?")
				t.Parent = gui
			end
		end
	end
	return f, n
end

-- A plank crossing. Its span shrinks if a bed is close, so the deck never rides up over
-- the soil where the gap between plots is narrow.
local function bridgeHalf(x, z, alongX)
	local half = 8
	local plots = workspace:FindFirstChild("FarmPlots")
	if plots then
		for _, plot in ipairs(plots:GetChildren()) do
			local s = plot:FindFirstChildWhichIsA("BasePart")
			if s then
				local alongGap, acrossGap
				if alongX then
					alongGap  = abs(x - s.Position.X) - s.Size.X/2
					acrossGap = abs(z - s.Position.Z) - s.Size.Z/2
				else
					alongGap  = abs(z - s.Position.Z) - s.Size.Z/2
					acrossGap = abs(x - s.Position.X) - s.Size.X/2
				end
				if acrossGap < 4 then half = min(half, alongGap - 0.5) end
			end
		end
	end
	return clamp(half, 6, 8)
end

-- Terrain height with no fallback: nil where there is nothing below. (M.groundY answers 0,
-- and the ray also stops on the water surface, so it cannot tell "water" from "no ground".)
local function terrainAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -320, 0), groundParams)
	return hit and hit.Position.Y
end

local bedParams = RaycastParams.new()
bedParams.FilterType = Enum.RaycastFilterType.Include
bedParams.FilterDescendantsInstances = {workspace.Terrain}
bedParams.IgnoreWater = true
local function bedAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -320, 0), bedParams)
	return hit and hit.Position.Y
end

-- Can a crossing stand here? Both landings must be dry ground and the middle must be lower
-- than them (the ditch), otherwise the deck hangs over open water or over nothing.
-- Returns half-span, deck height and the height difference between the landings,
-- or nil plus the reason.
local function planBridge(x, z, alongX)
	local half = bridgeHalf(x, z, alongX)
	local reach = half + 1
	local dx, dz = alongX and reach or 0, alongX and 0 or reach
	-- read the ground under the water, so a landing on a bank a touch below the water table
	-- still counts as dry, and one that really is under water reads as its bed
	local ga, gb, gm = bedAt(x + dx, z + dz), bedAt(x - dx, z - dz), bedAt(x, z)
	if not (ga and gb and gm) then return nil, "no terrain" end
	local dry = CFG.waterY - 0.5
	if ga < dry or gb < dry then return nil, "landing in water" end
	if gm > min(ga, gb) - 0.5 then return nil, "nothing to cross" end
	return half, max(ga, gb) + 0.4, abs(ga - gb)
end

-- One Model per crossing (deck, rails, posts), with the deck as PrimaryPart, so a bridge
-- can be picked up and moved as a single object.
local function bridge(parent, x, z, alongX, half, y)
	local g = Instance.new("Model")
	g.Name = ("Bridge_%s_%d_%d"):format(alongX and "X" or "Z", floor(x + 0.5), floor(z + 0.5))
	g.Parent = parent
	local span = half * 2
	local deck = alongX and Vector3.new(span, 0.7, 7) or Vector3.new(7, 0.7, span)
	g.PrimaryPart = part(g, "Deck", deck, CFrame.new(x, y, z), WOOD2, Enum.Material.WoodPlanks)
	for _, s in ipairs({-1, 1}) do
		local off = alongX and Vector3.new(0, 1.9, s*3.2) or Vector3.new(s*3.2, 1.9, 0)
		local rail = alongX and Vector3.new(span, 0.4, 0.4) or Vector3.new(0.4, 0.4, span)
		part(g, "Rail", rail, CFrame.new(x, y, z) + off, WOOD, Enum.Material.Wood)
		for _, e in ipairs({-half + 1, 0, half - 1}) do
			local po = alongX and Vector3.new(e, 1.0, s*3.2) or Vector3.new(s*3.2, 1.0, e)
			part(g, "Post", Vector3.new(0.6, 3, 0.6), CFrame.new(x, y, z) + po, WOOD, Enum.Material.Wood)
		end
	end
	return g
end

-- When the two landings sit more than 3.5 studs apart (the animal paddock stands on a raised
-- terrace), a flat deck alone leaves one end out of reach. This adds a ramp on the low bank:
-- a straight plank rising at no more than 18 degrees from the ground to the deck end, with
-- rails and trestle legs, all inside the bridge Model so it moves with the bridge.
-- Returns the ramp Model, or nil if the bridge does not need one.
function M.approach(g)
	local deck = g.PrimaryPart
	local alongX = deck.Size.X > deck.Size.Z
	local half = (alongX and deck.Size.X or deck.Size.Z) / 2
	local c = deck.Position
	local axis = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
	local reach = half + 1
	local ga = terrainAt(c.X + axis.X*reach, c.Z + axis.Z*reach)
	local gb = terrainAt(c.X - axis.X*reach, c.Z - axis.Z*reach)
	if not (ga and gb) or abs(ga - gb) <= 3.5 then return nil end
	local dir = ga < gb and 1 or -1                       -- which way the low bank lies
	local topY = c.Y + deck.Size.Y/2
	local slope = math.tan(math.rad(18))
	local edge = Vector3.new(c.X, 0, c.Z) + axis * (dir * half)
	-- walk outwards until an 18-degree line down from the deck end meets the ground
	local A
	for t = 1, 60 do
		local p = edge + axis * (dir * t)
		local gy = terrainAt(p.X, p.Z)
		if gy and topY - t*slope <= gy + 0.1 then A = Vector3.new(p.X, gy + 0.05, p.Z) break end
	end
	if not A then return nil end
	local B = Vector3.new(edge.X, topY, edge.Z)
	-- a ramp must never run over planting soil
	local plots = workspace:FindFirstChild("FarmPlots")
	if plots then
		local w = (alongX and deck.Size.Z or deck.Size.X)/2 + 0.5
		local x0, x1 = math.min(A.X, B.X) - w, math.max(A.X, B.X) + w
		local z0, z1 = math.min(A.Z, B.Z) - w, math.max(A.Z, B.Z) + w
		for _, plot in ipairs(plots:GetChildren()) do
			local s = plot:FindFirstChildWhichIsA("BasePart")
			if s and s.Position.X + s.Size.X/2 > x0 and s.Position.X - s.Size.X/2 < x1
				and s.Position.Z + s.Size.Z/2 > z0 and s.Position.Z - s.Size.Z/2 < z1 then
				return nil
			end
		end
	end
	local len = (B - A).Magnitude
	local base = CFrame.lookAt((A + B)/2, B)
	local unit = (B - A).Unit
	local width = alongX and deck.Size.Z or deck.Size.X
	local ramp = Instance.new("Model") ramp.Name = "Approach" ramp.Parent = g
	part(ramp, "RampDeck", Vector3.new(width, deck.Size.Y, len), base * CFrame.new(0, -deck.Size.Y/2, 0), WOOD2, Enum.Material.WoodPlanks)
	for _, s in ipairs({-1, 1}) do
		part(ramp, "Rail", Vector3.new(0.4, 0.4, len), base * CFrame.new(s*3.2, 1.55, 0), WOOD, Enum.Material.Wood)
		for _, u in ipairs({1, len/2, len - 1}) do
			local p = A + unit * u
			part(ramp, "Post", Vector3.new(0.6, 3, 0.6), CFrame.new(p + base.RightVector*(s*3.2) + Vector3.new(0, 0.65, 0)), WOOD, Enum.Material.Wood)
		end
		-- trestle legs down to the ground every 6 studs where there is a gap to fill
		local u = 3
		while u < len - 1.5 do
			local p = A + unit * u + base.RightVector*(s*3.0)
			local under = (A + unit * u).Y - deck.Size.Y
			local gy = terrainAt(p.X, p.Z)
			if gy and under - gy > 0.6 then
				local h = under - gy + 0.4
				part(ramp, "Leg", Vector3.new(0.9, h, 0.9), CFrame.new(p.X, gy - 0.4 + h/2, p.Z), WOOD, Enum.Material.Wood)
			end
			u += 6
		end
	end
	return ramp
end

-- Builds every crossing. A spot that cannot hold a bridge is retried a little further along
-- the waterway before it is given up. Returns the model plus what was built / skipped /
-- built with landings that sit more than 3.5 studs apart (those get a ramp, see M.approach).
function M.crossings(folder)
	local crossings = Instance.new("Model") crossings.Name = "Crossings" crossings.Parent = folder
	local built, skipped, steep = {}, {}, {}
	local function place(x, z, alongX)
		local why = "no room"
		for _, shift in ipairs({0, -4, 4, -8, 8}) do
			local px, pz = x + (alongX and 0 or shift), z + (alongX and shift or 0)
			local crowded = false
			for _, b in ipairs(built) do
				if b.alongX == alongX and (b.x - px)^2 + (b.z - pz)^2 < 144 then crowded = true break end
			end
			if not crowded then
				local half, y, diff = planBridge(px, pz, alongX)
				if half then
					local g = bridge(crossings, px, pz, alongX, half, y)
					built[#built+1] = {x = px, z = pz, alongX = alongX, name = g.Name}
					if diff > 3.5 then
						steep[#steep+1] = ("%s (landings differ by %.1f, ramp added)"):format(g.Name, diff)
						M.approach(g)
					end
					return
				end
				why = y
			end
		end
		skipped[#skipped+1] = ("%s (%.0f, %.0f): %s"):format(alongX and "X" or "Z", x, z, why)
	end
	for _, d in ipairs(CFG.ditches) do
		local span = d.z1 - d.z0
		place(d.x, d.z0 + span*0.3, true)
		place(d.x, d.z0 + span*0.72, true)
	end
	for _, H in ipairs(CFG.headers) do
		for _, x in ipairs({-220, -170, -92, -30, 44}) do
			if not (H.skipX and table.find(H.skipX, x)) then place(x, H.z, false) end
		end
	end
	return crossings, built, skipped, steep
end

local function sluice(parent, x, z, alongX, folder)
	local gy = M.groundY(x + (alongX and 0 or 9), z + (alongX and 9 or 0), folder)
	local y = max(gy, CFG.waterY + 1)
	local w = alongX and Vector3.new(0.8, 6, 0.8) or Vector3.new(0.8, 6, 0.8)
	for _, s in ipairs({-1, 1}) do
		local off = alongX and Vector3.new(s*6, 1.5, 0) or Vector3.new(0, 1.5, s*6)
		part(parent, "GatePost", w, CFrame.new(x, y, z) + off, WOOD, Enum.Material.Wood)
	end
	local beam = alongX and Vector3.new(13, 0.8, 0.8) or Vector3.new(0.8, 0.8, 13)
	part(parent, "GateBeam", beam, CFrame.new(x, y + 4.2, z), WOOD, Enum.Material.Wood)
	local board = alongX and Vector3.new(11, 4, 0.5) or Vector3.new(0.5, 4, 11)
	part(parent, "GateBoard", board, CFrame.new(x, y + 1.6, z), WOOD2, Enum.Material.WoodPlanks)
end

-- Irrigation gates at the mouth of each ditch that draws straight off the river, one Model per
-- gate. The north-field ditches start well away from the river's south bank, so they get none,
-- and the ditch fed by the water wheel is skipped: the wheel's flume already runs through there.
function M.sluices(folder)
	local gates = Instance.new("Model") gates.Name = "Sluices" gates.Parent = folder
	local bank = CFG.river.z + CFG.river.half
	for _, d in ipairs(CFG.ditches) do
		if abs(d.z0 - bank) < 12 and d.x ~= CFG.ditches[2].x then
			local g = Instance.new("Model") g.Name = ("Sluice_x%d"):format(d.x) g.Parent = gates
			sluice(g, d.x, bank - 2, true, folder)
		end
	end
	return gates
end

local function waterWheel(parent, x, z, folder)
	local gy = M.groundY(x, z - 14, folder)
	local axleY = CFG.waterY + 8
	local g = Instance.new("Model") g.Name = "WaterWheel" g.Parent = parent
	local hub = part(g, "Hub", Vector3.new(3, 2.2, 2.2), CFrame.new(x, axleY, z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(90, 90, 95), Enum.Material.Metal)
	hub.Shape = Enum.PartType.Cylinder
	g.PrimaryPart = hub
	for i = 1, 10 do
		local a = i/10 * math.pi * 2
		part(g, "Spoke", Vector3.new(1.0, 15, 0.8),
			CFrame.new(x, axleY, z) * CFrame.Angles(a, 0, 0), WOOD, Enum.Material.Wood)
		part(g, "Paddle", Vector3.new(3.4, 0.5, 3.2),
			CFrame.new(x, axleY, z) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 7.4, 0),
			WOOD2, Enum.Material.WoodPlanks)
	end
	for _, s in ipairs({-1, 1}) do
		part(g, "Frame", Vector3.new(1.4, axleY - gy + 2, 1.4),
			CFrame.new(x + s*3, (axleY + gy)/2, z - 1), WOOD, Enum.Material.Wood)
	end
	-- a flume carrying water off toward the ditch
	for i = 0, 4 do
		part(g, "Flume", Vector3.new(4.5, 0.4, 5), CFrame.new(x, axleY - 1 - i*0.7, z + 6 + i*5), WOOD2, Enum.Material.WoodPlanks)
		for _, s in ipairs({-1, 1}) do
			part(g, "FlumeSide", Vector3.new(0.4, 1.4, 5), CFrame.new(x + s*2.05, axleY - 0.4 - i*0.7, z + 6 + i*5), WOOD, Enum.Material.Wood)
		end
	end
	-- trestle legs down to the river bed so the wheel is not floating
	for _, s in ipairs({-1, 1}) do
		part(g, "Leg", Vector3.new(1.0, axleY - CFG.river.bed, 1.0),
			CFrame.new(x + s*3, (axleY + CFG.river.bed)/2, z + 2), WOOD, Enum.Material.Wood)
	end
	return g
end

-- reeds and lilies where the ground meets the water
local function bankPlants(folder)
	local f = Instance.new("Model") f.Name = "BankPlants" f.Parent = folder
	-- one Model per waterway, so a bank's reeds can be found (and moved) together
	local groups = {}
	local function grp(name)
		local g = groups[name]
		if not g then g = Instance.new("Model") g.Name = name g.Parent = f groups[name] = g end
		return g
	end
	local lines = {}
	local R = CFG.river
	for x = R.x0 + 20, R.x1 - 20, 9 do lines[#lines+1] = {x, R.z, false, R.half, "River"} end
	local N = CFG.nsRiver
	for z = N.z0 + 30, N.z1 - 20, 9 do lines[#lines+1] = {N.x, z, true, N.half, "NorthSouthRiver"} end
	for _, d in ipairs(CFG.ditches) do
		for z = d.z0 + 10, d.z1 - 10, 8 do lines[#lines+1] = {d.x, z, true, CFG.ditchHalf, ("Ditch_x%d_z%d"):format(d.x, d.z0)} end
	end
	for _, H in ipairs(CFG.headers) do
		for x = H.x0 + 10, H.x1 - 10, 8 do lines[#lines+1] = {x, H.z, false, CFG.ditchHalf, ("Header_z%d"):format(H.z)} end
	end

	local n = 0
	for _, L in ipairs(lines) do
		for _, side in ipairs({-1, 1}) do
			if rng:NextNumber() < 0.55 then
				local off = (L[4] + rng:NextNumber(0.5, 2.5)) * side
				local x = L[1] + (L[3] and off or 0)
				local z = L[2] + (L[3] and 0 or off)
				local gy = M.groundY(x, z, folder)
				if gy > CFG.waterY - 2.5 and gy < CFG.waterY + 3 then
					local clump = rng:NextInteger(3, 6)
					for i = 1, clump do
						local h = rng:NextNumber(2.5, 5)
						local r = part(grp(L[5]), "Reed", Vector3.new(0.35, h, 0.35),
							CFrame.new(x + rng:NextNumber(-1.4, 1.4), gy + h/2 - 0.3, z + rng:NextNumber(-1.4, 1.4))
								* CFrame.Angles(rng:NextNumber(-0.18, 0.18), rng:NextNumber(0, 6.28), rng:NextNumber(-0.18, 0.18)),
							Color3.fromRGB(96, 142, 62), Enum.Material.Grass)
						r.CanCollide = false
						n += 1
					end
				end
			end
		end
	end
	-- lilies on the still water of the pond
	local lilies = Instance.new("Model") lilies.Name = "PondLilies" lilies.Parent = f
	local P = CFG.pond
	for i = 1, 26 do
		local a, rr = rng:NextNumber(0, 6.28), rng:NextNumber(8, P.r - 16)
		local lp = part(lilies, "LilyPad", Vector3.new(rng:NextNumber(2.5, 4.5), 0.25, rng:NextNumber(2.5, 4.5)),
			CFrame.new(P.x + math.cos(a)*rr, CFG.waterY - 0.05, P.z + math.sin(a)*rr) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
			Color3.fromRGB(74, 128, 60), Enum.Material.Grass)
		lp.CanCollide = false
		lp.Shape = Enum.PartType.Cylinder
		lp.Size = Vector3.new(0.25, 4, 4)
		lp.CFrame = CFrame.new(P.x + math.cos(a)*rr, CFG.waterY - 0.05, P.z + math.sin(a)*rr) * CFrame.Angles(0, 0, math.rad(90))
	end
	return f, n
end

-- Tools and a trellis at the bed corners. Everything sits outside the soil footprint so it
-- can never stand in the way of planting.
-- A trellis runs along z at x = tx. Where a bridge deck crosses that line the trellis is cut
-- (with 1.5 studs of margin) so its rails never hang over a walkway. Returns {{z0, z1}, ...};
-- with no bridge in the way that is a single span, exactly the original full length.
local function trellisSpans(folder, tx, cz, len)
	local blocked = {}
	local cr = folder:FindFirstChild("Crossings")
	if cr then
		for _, b in ipairs(cr:GetChildren()) do
			local d = b.PrimaryPart
			if d and abs(d.Position.X - tx) < d.Size.X/2 + 1.5 then
				blocked[#blocked+1] = {d.Position.Z - d.Size.Z/2 - 1.5, d.Position.Z + d.Size.Z/2 + 1.5}
			end
		end
	end
	table.sort(blocked, function(a, b) return a[1] < b[1] end)
	local spans, cur, hi = {}, cz - len/2, cz + len/2
	for _, bl in ipairs(blocked) do
		if bl[2] > cur and bl[1] < hi then
			if bl[1] - cur >= 4 then spans[#spans+1] = {cur, bl[1]} end
			cur = math.max(cur, bl[2])
		end
	end
	if hi - cur >= 4 then spans[#spans+1] = {cur, hi} end
	return spans
end

local function bedProps(folder)
	local f = Instance.new("Model") f.Name = "BedProps" f.Parent = folder
	local plots = workspace:FindFirstChild("FarmPlots")
	if not plots then return f, 0 end
	local n = 0
	local function sub(parent, name)
		local m = Instance.new("Model") m.Name = name m.Parent = parent
		return m
	end
	local function place(x, z, build)
		if M.inChannel(x, z) then return end
		local gy = M.groundY(x, z, folder)
		build(x, gy, z)
		n += 1
	end
	for idx, plot in ipairs(plots:GetChildren()) do
		local s = plot:FindFirstChildWhichIsA("BasePart")
		if s then
			local hx, hz = s.Size.X/2, s.Size.Z/2
			local c = s.Position
			-- one Model per plot (<plot>_Props) holding its Crates, Tools and Trellis
			local kit
			local function plotKit()
				kit = kit or sub(f, plot.Name .. "_Props")
				return kit
			end

			-- crate and sacks on the far corner
			place(c.X + hx + 4.5, c.Z + hz + 4.5, function(x, y, z)
				local g = sub(plotKit(), "Crates")
				part(g, "Crate", Vector3.new(4, 3.6, 4), CFrame.new(x, y + 1.8, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
					WOOD2, Enum.Material.WoodPlanks)
				part(g, "Crate", Vector3.new(3.4, 3, 3.4), CFrame.new(x + 3.6, y + 1.5, z - 1.2) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
					WOOD, Enum.Material.WoodPlanks)
				local sack = part(g, "Sack", Vector3.new(2.6, 3.2, 2.6), CFrame.new(x - 3.4, y + 1.6, z + 0.8) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
					Color3.fromRGB(196, 178, 140), Enum.Material.Fabric)
				sack.Shape = Enum.PartType.Block
			end)

			-- bucket and watering can on the near corner
			place(c.X - hx - 4.5, c.Z + hz + 4.0, function(x, y, z)
				local g = sub(plotKit(), "Tools")
				local b = part(g, "Bucket", Vector3.new(2.4, 2.6, 2.4), CFrame.new(x, y + 1.3, z),
					Color3.fromRGB(110, 112, 118), Enum.Material.Metal)
				b.Shape = Enum.PartType.Cylinder
				b.Size = Vector3.new(2.6, 2.4, 2.4)
				b.CFrame = CFrame.new(x, y + 1.3, z) * CFrame.Angles(0, 0, math.rad(90))
				local can = part(g, "WateringCan", Vector3.new(2.6, 2.2, 1.8), CFrame.new(x + 3.2, y + 1.1, z + 0.6),
					Color3.fromRGB(78, 118, 92), Enum.Material.Metal)
				part(g, "Spout", Vector3.new(2.4, 0.5, 0.5), CFrame.new(can.Position + Vector3.new(2.1, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(12)),
					Color3.fromRGB(78, 118, 92), Enum.Material.Metal)
			end)

			-- a trellis along one long side of the larger beds
			if s.Size.Z > 60 then
				local tx = c.X + hx + 3.2
				if not M.inChannel(tx, c.Z) then
					local gy = M.groundY(tx, c.Z, folder)
					local len = math.min(s.Size.Z - 8, 46)
					local spans = trellisSpans(folder, tx, c.Z, len)
					local g = #spans > 0 and sub(plotKit(), "Trellis")
					for _, sp in ipairs(spans) do
						local a, b = sp[1], sp[2]
						local mid = (a + b)/2
						for _, z in ipairs(b - a > 20 and {a, mid, b} or {a, b}) do
							part(g, "TrellisPost", Vector3.new(0.7, 7.5, 0.7), CFrame.new(tx, gy + 3.5, z), WOOD, Enum.Material.Wood)
						end
						for _, h in ipairs({2.2, 4.4, 6.4}) do
							part(g, "TrellisRail", Vector3.new(0.4, 0.4, b - a), CFrame.new(tx, gy + h, mid), WOOD2, Enum.Material.Wood)
						end
					end
					n += 1
				end
			end
		end
	end
	return f, n
end

-- ------------------------------------------------------------------ livestock paddock
local HIDE  = Color3.fromRGB(242, 240, 234)
local DARK  = Color3.fromRGB(58, 54, 52)
local BARN  = Color3.fromRGB(150, 62, 52)

local function animalCow(f, x, y, z, yaw)
	local g = Instance.new("Model") g.Name = "Cow" g.Parent = f
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local body = part(g, "Body", Vector3.new(7, 4.2, 3.4), base * CFrame.new(0, 4.4, 0), HIDE, Enum.Material.SmoothPlastic)
	for _, o in ipairs({{-1.4, 0.6, 1.75}, {1.6, -0.5, -1.75}, {0.2, 1.0, 1.75}}) do
		local p = part(g, "Patch", Vector3.new(2.2, 1.8, 0.1), base * CFrame.new(o[1], 4.4 + o[2], o[3]), DARK, Enum.Material.SmoothPlastic)
		p.CanCollide = false
	end
	part(g, "Head", Vector3.new(2.6, 2.4, 2.2), base * CFrame.new(4.4, 5.2, 0), HIDE, Enum.Material.SmoothPlastic).CanCollide = false
	part(g, "Snout", Vector3.new(1.3, 1.2, 1.6), base * CFrame.new(5.9, 4.7, 0), Color3.fromRGB(226, 170, 168), Enum.Material.SmoothPlastic).CanCollide = false
	for _, s in ipairs({-1, 1}) do
		part(g, "Ear", Vector3.new(0.5, 0.7, 1.2), base * CFrame.new(4.0, 6.1, s*1.4), HIDE, Enum.Material.SmoothPlastic).CanCollide = false
		part(g, "Horn", Vector3.new(0.4, 0.9, 0.4), base * CFrame.new(4.6, 6.6, s*0.8), Color3.fromRGB(216, 206, 178), Enum.Material.SmoothPlastic).CanCollide = false
	end
	for _, o in ipairs({{-2.4, 1.2}, {-2.4, -1.2}, {2.4, 1.2}, {2.4, -1.2}}) do
		part(g, "Leg", Vector3.new(0.9, 2.5, 0.9), base * CFrame.new(o[1], 1.25, o[2]), DARK, Enum.Material.SmoothPlastic).CanCollide = false
	end
	part(g, "Tail", Vector3.new(0.35, 2.6, 0.35), base * CFrame.new(-3.6, 3.6, 0), DARK, Enum.Material.SmoothPlastic).CanCollide = false
	return g
end

local function animalSheep(f, x, y, z, yaw)
	local g = Instance.new("Model") g.Name = "Sheep" g.Parent = f
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	part(g, "Fleece", Vector3.new(4.6, 3.4, 3.0), base * CFrame.new(0, 3.4, 0), Color3.fromRGB(238, 234, 222), Enum.Material.Fabric)
	part(g, "Head", Vector3.new(1.5, 1.7, 1.5), base * CFrame.new(2.8, 3.8, 0), DARK, Enum.Material.SmoothPlastic).CanCollide = false
	for _, s in ipairs({-1, 1}) do
		part(g, "Ear", Vector3.new(0.4, 0.4, 1.0), base * CFrame.new(2.6, 4.3, s*0.9), DARK, Enum.Material.SmoothPlastic).CanCollide = false
	end
	for _, o in ipairs({{-1.5, 1.0}, {-1.5, -1.0}, {1.5, 1.0}, {1.5, -1.0}}) do
		part(g, "Leg", Vector3.new(0.55, 1.8, 0.55), base * CFrame.new(o[1], 0.9, o[2]), DARK, Enum.Material.SmoothPlastic).CanCollide = false
	end
	return g
end

local function animalChicken(f, x, y, z, yaw)
	local g = Instance.new("Model") g.Name = "Chicken" g.Parent = f
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	part(g, "Body", Vector3.new(1.7, 1.5, 1.3), base * CFrame.new(0, 1.5, 0), HIDE, Enum.Material.SmoothPlastic).CanCollide = false
	part(g, "Head", Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(0.9, 2.4, 0), HIDE, Enum.Material.SmoothPlastic).CanCollide = false
	part(g, "Comb", Vector3.new(0.25, 0.5, 0.6), base * CFrame.new(0.9, 3.0, 0), Color3.fromRGB(198, 62, 56), Enum.Material.SmoothPlastic).CanCollide = false
	part(g, "Beak", Vector3.new(0.6, 0.3, 0.3), base * CFrame.new(1.6, 2.3, 0), Color3.fromRGB(226, 158, 58), Enum.Material.SmoothPlastic).CanCollide = false
	local tail = part(g, "Tail", Vector3.new(0.9, 1.0, 0.3), base * CFrame.new(-1.0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(35)), HIDE, Enum.Material.SmoothPlastic)
	tail.CanCollide = false
	for _, s in ipairs({-1, 1}) do
		part(g, "Leg", Vector3.new(0.2, 0.9, 0.2), base * CFrame.new(0, 0.45, s*0.35), Color3.fromRGB(226, 158, 58), Enum.Material.SmoothPlastic).CanCollide = false
	end
	return g
end

local function buildBarn(f, x, y, z)
	local g = Instance.new("Model") g.Name = "Barn" g.Parent = f
	local w, d, h = 34, 22, 12
	part(g, "Floor", Vector3.new(w + 2, 1, d + 2), CFrame.new(x, y + 0.2, z), Color3.fromRGB(122, 112, 100), Enum.Material.Concrete)
	part(g, "BackWall", Vector3.new(w, h, 0.9), CFrame.new(x, y + h/2, z + d/2), BARN, Enum.Material.WoodPlanks)
	for _, s in ipairs({-1, 1}) do
		part(g, "SideWall", Vector3.new(0.9, h, d), CFrame.new(x + s*w/2, y + h/2, z), BARN, Enum.Material.WoodPlanks)
	end
	for _, s in ipairs({-1, 1}) do
		part(g, "FrontWall", Vector3.new(11, h, 0.9), CFrame.new(x + s*11.5, y + h/2, z - d/2), BARN, Enum.Material.WoodPlanks)
	end
	part(g, "Lintel", Vector3.new(12, 2.4, 0.9), CFrame.new(x, y + h - 1.2, z - d/2), BARN, Enum.Material.WoodPlanks)
	-- pitched roof
	local pitch = math.rad(30)
	local slope = (d/2) / math.cos(pitch)
	for _, s in ipairs({-1, 1}) do
		part(g, "Roof", Vector3.new(w + 3, 0.8, slope + 1.5),
			CFrame.new(x, y + h + (d/4)*math.tan(pitch), z + s*d/4) * CFrame.Angles(s*pitch, 0, 0),
			Color3.fromRGB(62, 56, 54), Enum.Material.Slate)
	end
	for _, s in ipairs({-1, 1}) do
		local wedgeA = Instance.new("WedgePart")
		wedgeA.Size = Vector3.new(0.9, (d/2)*math.tan(pitch), d/2)
		wedgeA.Anchored = true wedgeA.Color = BARN wedgeA.Material = Enum.Material.WoodPlanks
		wedgeA.CFrame = CFrame.new(x + s*w/2, y + h + (d/4)*math.tan(pitch)/1, z - d/4) * CFrame.Angles(0, math.pi, 0)
		wedgeA.Parent = g
		local wedgeB = wedgeA:Clone()
		wedgeB.CFrame = CFrame.new(x + s*w/2, y + h + (d/4)*math.tan(pitch)/1, z + d/4)
		wedgeB.Parent = g
	end
	-- loft door and sign
	part(g, "LoftDoor", Vector3.new(5, 5, 0.5), CFrame.new(x, y + h + 2.2, z - d/2 - 0.2), WOOD, Enum.Material.WoodPlanks)
	return g
end

local function penFence(f, folder)
	local P = CFG.pen
	local gate = {x = (P.x0 + P.x1)/2, w = 14}
	local fence = Instance.new("Model") fence.Name = "Fence" fence.Parent = f
	local sides = {}
	local function side(name)
		if not sides[name] then
			local m = Instance.new("Model") m.Name = name m.Parent = fence
			sides[name] = m
		end
		return sides[name]
	end
	local function run(name, fromX, fromZ, toX, toZ)
		local dx, dz = toX - fromX, toZ - fromZ
		local len = math.sqrt(dx*dx + dz*dz)
		local n = math.max(1, math.floor(len/8))
		local yaw = math.atan2(dx, dz)
		for i = 0, n do
			local t = i/n
			local x, z = fromX + dx*t, fromZ + dz*t
			if not M.inChannel(x, z) then
				local gy = M.groundY(x, z, folder)
				part(side(name), "FencePost", Vector3.new(0.8, 7, 0.8), CFrame.new(x, gy + 3, z), WOOD, Enum.Material.Wood)
			end
		end
		for _, hh in ipairs({2.2, 4.4}) do
			for i = 0, n-1 do
				local t0, t1 = i/n, (i+1)/n
				local x0, z0 = fromX + dx*t0, fromZ + dz*t0
				local x1, z1 = fromX + dx*t1, fromZ + dz*t1
				local mx, mz = (x0+x1)/2, (z0+z1)/2
				if not M.inChannel(mx, mz) then
					local gy = M.groundY(mx, mz, folder)
					part(side(name), "Rail", Vector3.new(0.35, 0.35, len/n + 0.4),
						CFrame.new(mx, gy + hh, mz) * CFrame.Angles(0, yaw, 0), WOOD2, Enum.Material.Wood)
				end
			end
		end
	end
	run("Front", P.x0, P.z0, gate.x - gate.w/2, P.z0)
	run("Front", gate.x + gate.w/2, P.z0, P.x1, P.z0)
	run("Back", P.x0, P.z1, P.x1, P.z1)
	run("West", P.x0, P.z0, P.x0, P.z1)
	run("East", P.x1, P.z0, P.x1, P.z1)
	-- the gate itself
	local gm = Instance.new("Model") gm.Name = "Gate" gm.Parent = fence
	for _, s in ipairs({-1, 1}) do
		local gx = gate.x + s*gate.w/2
		local gy = M.groundY(gx, P.z0, folder)
		part(gm, "GatePost", Vector3.new(1.2, 9, 1.2), CFrame.new(gx, gy + 4, P.z0), WOOD, Enum.Material.Wood)
	end
	local gy = M.groundY(gate.x, P.z0, folder)
	for _, hh in ipairs({2.2, 4.4}) do
		part(gm, "GateRail", Vector3.new(gate.w - 2.4, 0.4, 0.4), CFrame.new(gate.x, gy + hh, P.z0), WOOD2, Enum.Material.Wood)
	end
	part(gm, "GateBrace", Vector3.new(gate.w - 2.4, 0.4, 0.4), CFrame.new(gate.x, gy + 3.3, P.z0) * CFrame.Angles(0, 0, math.rad(18)), WOOD2, Enum.Material.Wood)
end

function M.penProps(folder)
	local f = Instance.new("Model") f.Name = "AnimalPen" f.Parent = folder
	local P = CFG.pen

	penFence(f, folder)

	local bx, bz = P.x0 + 40, (P.z0 + P.z1)/2
	buildBarn(f, bx, M.groundY(bx, bz, folder), bz)

	-- feed and water troughs
	local function trough(x, z, filled)
		if M.inChannel(x, z) then return end
		local gy = M.groundY(x, z, folder)
		local tm = Instance.new("Model") tm.Name = filled == "water" and "WaterTrough" or "FeedTrough" tm.Parent = f
		part(tm, "TroughBase", Vector3.new(11, 1.6, 4), CFrame.new(x, gy + 0.8, z), Color3.fromRGB(128, 122, 112), Enum.Material.Concrete)
		for _, s in ipairs({-1, 1}) do
			part(tm, "TroughSide", Vector3.new(11, 2.2, 0.7), CFrame.new(x, gy + 2.1, z + s*1.65), Color3.fromRGB(128, 122, 112), Enum.Material.Concrete)
		end
		for _, s in ipairs({-1, 1}) do
			part(tm, "TroughEnd", Vector3.new(0.7, 2.2, 4), CFrame.new(x + s*5.15, gy + 2.1, z), Color3.fromRGB(128, 122, 112), Enum.Material.Concrete)
		end
		local fill = part(tm, "TroughFill", Vector3.new(10, 1.2, 3),
			CFrame.new(x, gy + 2.1, z),
			filled == "water" and Color3.fromRGB(86, 148, 186) or Color3.fromRGB(196, 168, 94),
			filled == "water" and Enum.Material.Glass or Enum.Material.Grass)
		fill.CanCollide = false
		if filled == "water" then fill.Transparency = 0.35 end
	end
	trough(P.x0 + 78, P.z0 + 12, "feed")
	trough(P.x0 + 78, P.z1 - 12, "water")

	-- hay: realistic round/square bales, cone haystacks and loose straw (ServerStorage.HayBuilder)
	local HayBuilder = require(game:GetService("ServerStorage"):WaitForChild("HayBuilder"))
	HayBuilder.pen(f, P, function(x, z) return M.groundY(x, z, folder) end, M.inChannel)

	-- the animals themselves
	local S = CFG.stockPond
	local spots = {}
	local tries = 0
	while #spots < 12 and tries < 400 do
		tries += 1
		local x = rng:NextNumber(P.x0 + 10, P.x1 - 10)
		local z = rng:NextNumber(P.z0 + 10, P.z1 - 10)
		local okSpot = not M.inChannel(x, z) and not HayBuilder.inZone(P, x, z)
			and (x - S.x)^2 + (z - S.z)^2 > (S.r + 8)^2
			and not (x > P.x0 + 20 and x < P.x0 + 60 and z > P.z0 + 8 and z < P.z1 - 8)
		for _, s in ipairs(spots) do
			if (s[1]-x)^2 + (s[2]-z)^2 < 18*18 then okSpot = false break end
		end
		if okSpot then spots[#spots+1] = {x, z} end
	end
	local stock = Instance.new("Model") stock.Name = "Livestock" stock.Parent = f
	local made = 0
	for i, s in ipairs(spots) do
		local gy = M.groundY(s[1], s[2], folder)
		local yaw = rng:NextNumber(0, 6.28)
		if i <= 2 then animalCow(stock, s[1], gy, s[2], yaw)
		elseif i <= 6 then animalSheep(stock, s[1], gy, s[2], yaw)
		else animalChicken(stock, s[1], gy, s[2], yaw) end
		made += 1
	end

	-- a sign on the gate
	local gx = (P.x0 + P.x1)/2
	local gy = M.groundY(gx, P.z0 - 4, folder)
	local sg = Instance.new("Model") sg.Name = "PenSign" sg.Parent = f
	local board = part(sg, "PenSign", Vector3.new(11, 3, 0.4), CFrame.new(gx, gy + 8.5, P.z0 - 4), WOOD2, Enum.Material.WoodPlanks)
	part(sg, "SignPost", Vector3.new(0.7, 9, 0.7), CFrame.new(gx - 4.6, gy + 4.5, P.z0 - 4), WOOD, Enum.Material.Wood)
	part(sg, "SignPost", Vector3.new(0.7, 9, 0.7), CFrame.new(gx + 4.6, gy + 4.5, P.z0 - 4), WOOD, Enum.Material.Wood)
	for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face gui.CanvasSize = Vector2.new(440, 120) gui.LightInfluence = 0.3 gui.Parent = board
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.TextScaled = true
		t.Font = Enum.Font.SourceSansBold t.TextColor3 = Color3.fromRGB(255, 246, 225)
		t.Text = "คอกสัตว์" t.Parent = gui
	end
	return f, made
end

function M.props()
	local old = workspace:FindFirstChild("FarmDressing")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "FarmDressing"
	folder.Parent = workspace

	local beds, nPlots = plotEdging(folder)

	M.crossings(folder)

	M.sluices(folder)

	waterWheel(folder, CFG.ditches[2].x, -44, folder)
	local plants, nReeds = bankPlants(folder)
	local props, nBed = bedProps(folder)
	local pen, nAnimals = M.penProps(folder)

	return nPlots, nReeds, #folder:GetDescendants()
end

-- The fall itself. Terrain water has no side faces, so the drop at the sill is dressed with a
-- translucent sheet, spray at the foot and boulders round the plunge pool. Kept in its own
-- folder so it can be rebuilt without redoing the farm props.
function M.waterfall()
	local old = workspace:FindFirstChild("Waterfall")
	if old then old:Destroy() end
	local O = CFG.outlet
	local res = CFG.res

	-- width of the water on the sill: the columns that really hold water just above it
	local reg = Region3.new(Vector3.new(O.xLip, 0, O.z - 40), Vector3.new(O.xLip + res, res, O.z + 40))
	local mats = workspace.Terrain:ReadVoxels(reg, res)
	local zA, zB
	for k = 1, mats.Size.Z do
		if mats[1][1][k] == MAT.water then
			local wz = O.z - 40 + (k - 0.5) * res
			zA = zA and min(zA, wz - res/2) or (wz - res/2)
			zB = zB and max(zB, wz + res/2) or (wz + res/2)
		end
	end
	if not zA then return 0 end
	local width, zc = zB - zA, (zA + zB) / 2

	local f = Instance.new("Folder") f.Name = "Waterfall" f.Parent = workspace
	local top, foot = O.upperWater, CFG.waterY
	local sheet = part(f, "FallSheet", Vector3.new(0.6, top - foot + 1, width),
		CFrame.new(O.xLip - 0.35, (top + foot - 1) / 2 + 0.5, zc),
		Color3.fromRGB(188, 222, 244), Enum.Material.SmoothPlastic)
	sheet.Transparency = 0.45 sheet.CanCollide = false sheet.CanQuery = false sheet.CastShadow = false

	local function emitter(host, rate, life, speed, size, spread)
		local e = Instance.new("ParticleEmitter")
		e.Rate = rate e.Lifetime = NumberRange.new(life * 0.7, life)
		e.Speed = NumberRange.new(speed * 0.6, speed) e.SpreadAngle = Vector2.new(spread, spread)
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size * 1.6)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1)})
		e.Color = ColorSequence.new(Color3.fromRGB(235, 245, 252))
		e.LightEmission = 0.25 e.Rotation = NumberRange.new(0, 360) e.RotSpeed = NumberRange.new(-40, 40)
		e.Parent = host
		return e
	end
	-- spray rising off the pool where the sheet lands
	local mist = part(f, "FallMist", Vector3.new(3, 0.4, width - 2), CFrame.new(O.xLip - 2.5, foot + 0.2, zc),
		Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
	mist.Transparency = 1 mist.CanCollide = false mist.CanQuery = false mist.CastShadow = false
	emitter(mist, math.floor(width * 2.2), 2.2, 5, 3, 25).EmissionDirection = Enum.NormalId.Top
	-- fine streaks peeling off the lip
	local lip = part(f, "FallLip", Vector3.new(0.4, 0.4, width - 2), CFrame.new(O.xLip - 0.6, top - 0.4, zc),
		Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
	lip.Transparency = 1 lip.CanCollide = false lip.CanQuery = false lip.CastShadow = false
	emitter(lip, math.floor(width), 1.0, 3, 1.2, 8).EmissionDirection = Enum.NormalId.Left

	-- boulders round the plunge pool
	local r = Random.new(20260921)
	for i = 1, 9 do
		local side = (i % 2 == 0) and 1 or -1
		local x = r:NextNumber(O.xFallEnd + 6, O.xLip - 3)
		local z = zc + side * (width / 2 + r:NextNumber(-2, 5))
		local s = r:NextNumber(2.5, 5.5)
		-- on a steep bank a box overhangs its footing, so take the lowest ground under it
		local gy = math.huge
		for _, d in ipairs({{0, 0}, {s/2, 0}, {-s/2, 0}, {0, s/2}, {0, -s/2}}) do
			gy = min(gy, M.groundY(x + d[1], z + d[2], f))
		end
		local b = part(f, "Boulder", Vector3.new(s, s * 0.8, s * 1.15),
			CFrame.new(x, gy + s * 0.15, z) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0),
			Color3.fromRGB(118, 120, 126), Enum.Material.Slate)
	end
	return width
end

function M.build()
	local t = M.terrain()
	local a, b, c = M.props()
	M.waterfall()
	return t, a, b, c
end

return M
