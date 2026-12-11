-- BACKUP 20261210: game.ServerStorage.HikingMapProps before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- Props along the hiking trail. Re-runnable: build() wipes and rebuilds workspace.HikingMap.
local M = {}
local gen = require(game:GetService("ServerStorage").HikingTrailGen)
local rng = Random.new(20260919)

local WOOD  = Color3.fromRGB(112, 78, 48)
local WOOD2 = Color3.fromRGB(148, 108, 66)
local STONE = Color3.fromRGB(122, 122, 118)

local function part(parent, name, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(parent, cf, text, w, h)
	local p = part(parent, "Sign", Vector3.new(w, h, 0.4), cf, WOOD2, Enum.Material.WoodPlanks)
	for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = Vector2.new(420, math.floor(420*h/w))
		g.LightInfluence = 0.35
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(0.94, 0.88)
		t.Position = UDim2.fromScale(0.03, 0.06)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.SourceSansBold
		t.TextColor3 = Color3.fromRGB(255, 246, 225)
		t.TextStrokeTransparency = 0.6
		t.Text = text
		t.Parent = g
	end
	return p
end

local function groundY(x, z)
	local h = gen.finalHeight(x, z)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {workspace:FindFirstChild("HikingMap")}
	local hit = workspace:Raycast(Vector3.new(x, h + 70, z), Vector3.new(0, -180, 0), rp)
	return hit and hit.Position.Y or (h + 2.2)
end

local function slopeAt(x, z)
	local a = gen.finalHeight(x+5, z)
	local b = gen.finalHeight(x-5, z)
	local c = gen.finalHeight(x, z+5)
	local d = gen.finalHeight(x, z-5)
	return math.sqrt(((a-b)/10)^2 + ((c-d)/10)^2)
end

-- sample nearest to a given distance along the trail
local function atDist(pts, s)
	local best, bd = pts[1], math.huge
	for _, p in ipairs(pts) do
		local d = math.abs(p[4] - s)
		if d < bd then bd = d best = p end
	end
	return best
end

local function tangent(pts, p)
	local i
	for k, q in ipairs(pts) do if q == p then i = k break end end
	local a = pts[math.max(1, i-2)]
	local b = pts[math.min(#pts, i+2)]
	local v = Vector3.new(b[1]-a[1], 0, b[2]-a[2])
	if v.Magnitude < 0.01 then v = Vector3.new(1, 0, 0) end
	return v.Unit
end

-- ---------- pieces ----------

local function buildTrailhead(folder, pts)
	local f = Instance.new("Model") f.Name = "Trailhead" f.Parent = folder
	local p = pts[1]
	local dir = tangent(pts, p)
	local perp = Vector3.new(-dir.Z, 0, dir.X)
	local base = Vector3.new(p[1], groundY(p[1], p[2]), p[2])

	for _, s in ipairs({-1, 1}) do
		part(f, "ArchPost", Vector3.new(1.6, 18, 1.6),
			CFrame.new(base + perp*(s*7) + Vector3.new(0, 9, 0)), WOOD, Enum.Material.Wood)
	end
	part(f, "ArchBeam", Vector3.new(1.4, 1.4, 17),
		CFrame.new(base + Vector3.new(0, 17.5, 0)) * CFrame.Angles(0, math.atan2(perp.X, perp.Z), 0),
		WOOD, Enum.Material.Wood)
	sign(f, CFrame.new(base + Vector3.new(0, 13.5, 0)) * CFrame.Angles(0, math.atan2(dir.X, dir.Z) + math.pi, 0),
		"เส้นทางเดินป่า\nยอดเขาหมอก  235 ม.", 15, 5)

	-- a pointer at the farm gate
	local gx, gz = 99, 40
	local gy = groundY(gx, gz)
	part(f, "GatePost", Vector3.new(1, 12, 1), CFrame.new(gx, gy + 6, gz), WOOD, Enum.Material.Wood)
	sign(f, CFrame.new(gx, gy + 11, gz) * CFrame.Angles(0, math.rad(-90), 0), "→ ทางขึ้นเขา", 9, 2.6)
	return f
end

-- a spot beside the trail, on whichever side sits closest to the path's own level
local function besideTrail(pts, p, dist)
	local dir = tangent(pts, p)
	local perp = Vector3.new(-dir.Z, 0, dir.X)
	local bestPos, bestPerp, bestDiff
	for _, s in ipairs({1, -1}) do
		local x = p[1] + perp.X * dist * s
		local z = p[2] + perp.Z * dist * s
		local g = groundY(x, z)
		local diff = math.abs(g - p[3])
		if not bestDiff or diff < bestDiff then
			bestDiff, bestPos, bestPerp = diff, Vector3.new(x, g, z), perp * s
		end
	end
	return bestPos, bestPerp
end

local function buildMarkers(folder, pts)
	local f = Instance.new("Model") f.Name = "TrailMarkers" f.Parent = folder
	local total = gen._len

	-- distance / elevation signs
	for s = 500, total - 150, 500 do
		local p = atDist(pts, s)
		local base, perp = besideTrail(pts, p, 6)
		local sg = Instance.new("Model") sg.Name = ("DistanceSign_%.1fkm"):format(s/1000) sg.Parent = f
		part(sg, "Post", Vector3.new(0.8, 7, 0.8), CFrame.new(base + Vector3.new(0, 3.5, 0)), WOOD, Enum.Material.Wood)
		sign(sg, CFrame.new(base + Vector3.new(0, 7.6, 0)) * CFrame.Angles(0, math.atan2(-perp.X, -perp.Z), 0),
			("%.1f กม.  •  %d ม."):format(s/1000, math.floor(p[3])), 7, 2.2)
	end

	-- cairns: stacked rocks marking the route where the path gets faint
	local cairnN = 0
	for s = 130, total - 80, 160 do
		cairnN += 1
		local p = atDist(pts, s)
		local base = besideTrail(pts, p, 5)
		local cm = Instance.new("Model") cm.Name = ("Cairn_%02d"):format(cairnN) cm.Parent = f
		local y = base.Y
		for i = 1, rng:NextInteger(3, 4) do
			local w = 3.2 - i*0.55
			part(cm, "Cairn", Vector3.new(w, 1.3, w),
				CFrame.new(base.X + rng:NextNumber(-0.4, 0.4), y + 0.6, base.Z + rng:NextNumber(-0.4, 0.4))
					* CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
				STONE, Enum.Material.Rock)
			y = y + 1.25
		end
	end
	return f
end

local function buildCamp(folder, pts, fracLo, fracHi, label)
	local f = Instance.new("Model") f.Name = label f.Parent = folder

	-- pick the gentlest patch of ground beside the lower half of the trail
	local best, bestSlope, bestC = nil, math.huge, nil
	for _, p in ipairs(pts) do
		local frac = p[4] / gen._len
		if frac > fracLo and frac < fracHi and p[3] < 280 then
			local dir = tangent(pts, p)
			local perp = Vector3.new(-dir.Z, 0, dir.X)
			for _, side in ipairs({1, -1}) do
				local cx = p[1] + perp.X * 16 * side
				local cz = p[2] + perp.Z * 16 * side
				local sl = slopeAt(cx, cz)
				if sl < bestSlope then
					bestSlope = sl
					best = p
					bestC = Vector3.new(cx, gen.finalHeight(cx, cz), cz)
				end
			end
		end
	end
	local c = bestC or Vector3.new(pts[1][1], pts[1][3], pts[1][2])
	do  -- average the ground over the clearing so the terrace neither craters nor mounds
		local sum, cnt = gen.finalHeight(c.X, c.Z), 1
		for i = 1, 12 do
			local a = i/12 * math.pi * 2
			for _, rr in ipairs({6, 11, 15}) do
				sum = sum + gen.finalHeight(c.X + math.cos(a)*rr, c.Z + math.sin(a)*rr)
				cnt = cnt + 1
			end
		end
		c = Vector3.new(c.X, sum/cnt, c.Z)
	end

	-- round terrace instead of a square pit: clear a dome of air, then step the ground out
	workspace.Terrain:FillCylinder(CFrame.new(c + Vector3.new(0, 20, 0)), 40, 15, Enum.Material.Air)
	-- top face lands exactly on c.Y so props are not buried
	for i = 0, 2 do
		workspace.Terrain:FillCylinder(CFrame.new(c + Vector3.new(0, -6 - i*1.4, 0)), 12, 11 + i*2, Enum.Material.Ground)
	end

	-- FillCylinder snaps to voxel boundaries, so read the real surface back before placing props
	do
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = {folder}
		-- start inside the cleared dome, or on a slope the ray hits the hillside above it
		local hit = workspace:Raycast(Vector3.new(c.X, c.Y + 18, c.Z), Vector3.new(0, -60, 0), rp)
		if hit then c = Vector3.new(c.X, hit.Position.Y, c.Z) end
	end

	-- campfire
	for i = 1, 6 do
		local a = i/6 * math.pi*2
		part(f, "FireStone", Vector3.new(1.6, 1.1, 1.6),
			CFrame.new(c + Vector3.new(math.cos(a)*2.6, 0.5, math.sin(a)*2.6)) * CFrame.Angles(0, a, 0),
			STONE, Enum.Material.Rock)
	end
	local logs = part(f, "Firewood", Vector3.new(2.6, 0.9, 2.6), CFrame.new(c + Vector3.new(0, 0.7, 0)), WOOD, Enum.Material.Wood)
	local fire = Instance.new("Fire")
	fire.Size = 7 fire.Heat = 12 fire.Parent = logs
	local pl = Instance.new("PointLight")
	pl.Brightness = 2.5 pl.Range = 26 pl.Color = Color3.fromRGB(255, 170, 90) pl.Parent = logs

	for _, s in ipairs({-1, 1}) do
		local seat = part(f, "LogSeat", Vector3.new(7, 1.6, 1.6),
			CFrame.new(c + Vector3.new(0, 0.9, s*6)) * CFrame.Angles(0, 0, math.pi/2),
			WOOD, Enum.Material.Wood)
		seat.Shape = Enum.PartType.Cylinder
	end

	local t = Instance.new("Model") t.Name = "Tent" t.Parent = f
	local tc = c + Vector3.new(-10, 0, 0)
	for _, s in ipairs({-1, 1}) do
		local w = Instance.new("WedgePart")
		w.Size = Vector3.new(9, 5.5, 5)
		w.CFrame = CFrame.new(tc + Vector3.new(0, 2.85, s*2.5)) * CFrame.Angles(0, s > 0 and 0 or math.pi, 0)
		w.Anchored = true
		w.Color = Color3.fromRGB(70, 120, 90)
		w.Material = Enum.Material.Fabric
		w.Parent = t
	end

	part(f, "CampPost", Vector3.new(0.8, 7, 0.8), CFrame.new(c + Vector3.new(0, 3.5, -12)), WOOD, Enum.Material.Wood)
	sign(f, CFrame.new(c + Vector3.new(0, 7.4, -12)) * CFrame.Angles(0, math.pi, 0),
		("%s  •  %d ม."):format(label == "RestCamp2" and "จุดพักที่ 2" or "จุดพักที่ 1", math.floor(c.Y)), 11, 3)
	return f
end

local function buildLakeSpot(folder)
	local f = Instance.new("Model") f.Name = "LakeViewpoint" f.Parent = folder
	local L = gen.CFG.lake
	local water = gen.CFG.waterLevel
	local ang = math.rad(115)

	-- walk in along this bearing until we cross the waterline
	local shoreR = L.r
	for r = L.r * 1.6, 10, -2 do
		local x = L.x + math.cos(ang) * r
		local z = L.z + math.sin(ang) * r
		if gen.finalHeight(x, z) <= water then shoreR = r break end
	end

	local function at(r)
		local x = L.x + math.cos(ang) * r
		local z = L.z + math.sin(ang) * r
		return x, z
	end

	local bx, bz = at(shoreR + 9)
	local by = groundY(bx, bz)
	local face = math.atan2(L.x - bx, L.z - bz)

	part(f, "Post", Vector3.new(0.8, 7, 0.8), CFrame.new(bx, by + 3.5, bz), WOOD, Enum.Material.Wood)
	sign(f, CFrame.new(bx, by + 7.4, bz) * CFrame.Angles(0, face + math.pi, 0), "ทะเลสาบหมอกเช้า", 10, 2.8)

	local sx, sz = at(shoreR + 16)
	local sy = groundY(sx, sz)
	local b = part(f, "Bench", Vector3.new(9, 0.7, 2.4), CFrame.new(sx, sy + 2.2, sz) * CFrame.Angles(0, face, 0), WOOD2, Enum.Material.WoodPlanks)
	for _, s in ipairs({-3.4, 3.4}) do
		part(f, "BenchLeg", Vector3.new(0.7, 2, 2.2), b.CFrame * CFrame.new(s, -1.1, 0), WOOD, Enum.Material.Wood)
	end

	-- jetty running from the shore out over the water
	for i = 0, 6 do
		local px, pz = at(shoreR - 1 - i * 4)
		local plank = part(f, "Plank", Vector3.new(6, 0.5, 4.2), CFrame.new(px, water + 1.1, pz) * CFrame.Angles(0, face, 0), WOOD2, Enum.Material.WoodPlanks)
		if i % 2 == 0 then
			part(f, "Piling", Vector3.new(0.6, 5, 0.6), CFrame.new(px, water - 1.4, pz), WOOD, Enum.Material.Wood)
		end
	end
	return f
end

local function buildSummit(folder, pts)
	local f = Instance.new("Model") f.Name = "Summit" f.Parent = folder
	local p = pts[#pts]
	local c = Vector3.new(p[1], groundY(p[1], p[2]), p[2])

	part(f, "FlagPole", Vector3.new(0.9, 26, 0.9), CFrame.new(c + Vector3.new(0, 13, 0)),
		Color3.fromRGB(190, 190, 195), Enum.Material.Metal)
	local flag = part(f, "Flag", Vector3.new(11, 6.5, 0.25), CFrame.new(c + Vector3.new(5.7, 22, 0)),
		Color3.fromRGB(205, 60, 60), Enum.Material.Fabric)
	flag.CanCollide = false

	local sy = groundY(c.X, c.Z - 7)
	part(f, "SummitStone", Vector3.new(5, 5.5, 5), CFrame.new(c.X, sy + 2.75, c.Z - 7),
		Color3.fromRGB(140, 140, 136), Enum.Material.Slate)
	sign(f, CFrame.new(c.X, sy + 7.6, c.Z - 7), ("ยอดเขาหมอก\n%d ม."):format(math.floor(p[3])), 8, 4)

	local by = groundY(c.X - 9, c.Z + 2)
	local b = part(f, "Bench", Vector3.new(9, 0.7, 2.4), CFrame.new(c.X - 9, by + 2.2, c.Z + 2), WOOD2, Enum.Material.WoodPlanks)
	for _, s in ipairs({-3.4, 3.4}) do
		part(f, "BenchLeg", Vector3.new(0.7, 2, 2.2), CFrame.new(c.X - 9 + s, by + 1.2, c.Z + 2), WOOD, Enum.Material.Wood)
	end
	return f
end

local function buildNature(folder)
	local CFG = gen.CFG
	local trees = Instance.new("Folder") trees.Name = "Forest" trees.Parent = folder
	local rocks = Instance.new("Folder") rocks.Name = "Boulders" rocks.Parent = folder

	local src2 = workspace:FindFirstChild("Tree")
	local template = src2 and src2:FindFirstChildWhichIsA("Model")

	local placed = {}
	local function farEnough(x, z, r)
		for _, q in ipairs(placed) do
			if (q[1]-x)^2 + (q[2]-z)^2 < r*r then return false end
		end
		return true
	end

	local nTrees, tries = 0, 0
	while nTrees < 230 and tries < 45000 and template do
		tries += 1
		local x = rng:NextNumber(CFG.minX + 60, CFG.maxX - 70)
		local z = rng:NextNumber(CFG.minZ + 70, CFG.maxZ - 70)
		local h = gen.finalHeight(x, z)
		local d = gen.trailInfo(x, z)
		if h > 14 and h < 170 and slopeAt(x, z) < 0.55 and d > 24 and gen.lakeMask(x, z) <= 0 and farEnough(x, z, 56) then
			local m2 = template:Clone()
			local cf, size = m2:GetBoundingBox()
			local bottom = Vector3.new(cf.Position.X, cf.Position.Y - size.Y/2, cf.Position.Z)
			m2:PivotTo(m2:GetPivot() + (Vector3.new(x, groundY(x, z) - 1.5, z) - bottom))
			for _, d2 in ipairs(m2:GetDescendants()) do
				if d2:IsA("BasePart") then d2.Anchored = true end
			end
			m2.Name = "PineTree"
			m2.Parent = trees
			placed[#placed+1] = {x, z}
			nTrees += 1
		end
	end

	-- boulders grouped by which kilometre of the trail they sit nearest to
	local samples = gen.samples()
	local bands = {}
	local function band(x, z)
		local bestD, bestS = math.huge, 0
		for _, q in ipairs(samples) do
			local d = (q[1] - x)^2 + (q[2] - z)^2
			if d < bestD then bestD = d bestS = q[4] end
		end
		local k = math.floor(bestS / 1000)
		if not bands[k] then
			local m = Instance.new("Model") m.Name = ("Boulders_km%d"):format(k) m.Parent = rocks
			bands[k] = m
		end
		return bands[k]
	end

	local nRocks = 0
	for _ = 1, 16000 do
		if nRocks >= 200 then break end
		local x = rng:NextNumber(CFG.minX + 40, CFG.maxX - 50)
		local z = rng:NextNumber(CFG.minZ + 50, CFG.maxZ - 50)
		local h = gen.finalHeight(x, z)
		local d = gen.trailInfo(x, z)
		if h > 25 and d > 11 then
			local s = rng:NextNumber(2.5, 8)
			local b = part(band(x, z), "Boulder", Vector3.new(s, s*rng:NextNumber(0.6, 1.0), s*rng:NextNumber(0.7, 1.2)),
				CFrame.new(x, groundY(x, z) + s*0.18, z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(-0.3, 0.3)),
				Color3.fromRGB(118, 118, 114), Enum.Material.Rock)
			b.Shape = Enum.PartType.Block
			nRocks += 1
		end
	end

	return nTrees, nRocks
end

function M.build()
	local existing = workspace:FindFirstChild("HikingMap")
	if existing then existing:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "HikingMap"
	folder.Parent = workspace

	local pts = gen.samples()
	buildTrailhead(folder, pts)
	buildMarkers(folder, pts)
	buildCamp(folder, pts, 0.12, 0.34, "RestCamp")
	buildCamp(folder, pts, 0.48, 0.72, "RestCamp2")
	buildLakeSpot(folder)
	buildSummit(folder, pts)
	local t, r = buildNature(folder)
	return t, r, #folder:GetDescendants()
end

return M
