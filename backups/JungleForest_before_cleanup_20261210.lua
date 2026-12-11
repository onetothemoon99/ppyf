-- BACKUP 20261210: game.ServerStorage.JungleForest before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- Dense jungle for the hiking range. Built in slices along x so it can be laid down (and
-- redone) a piece at a time; everything lands in Workspace.HikingMap.Jungle.S<n>, one folder
-- per layer. Layers, tallest first: emergent giants, broadleaf canopy (the mesh trees already
-- in HikingMap.Forest), palms, tree ferns, banana-leaf plants, shrubs, ground ferns, logs.
local M = {}

local GEN = require(script.Parent.HikingTrailGen)

local clamp, floor, ceil, sqrt, cos, sin, pi = math.clamp, math.floor, math.ceil, math.sqrt, math.cos, math.sin, math.pi
local function smooth(t) return t*t*(3-2*t) end

local CFG = {
	seed = 20260921,
	x0 = 170, x1 = 2330, z0 = -790, z1 = 790,
	slices = 12,
	fadeIn = 90,              -- the jungle thickens over this distance from the farm side
}
M.CFG = CFG

local M_ = Enum.Material
local LIVE = {[M_.Grass] = true, [M_.LeafyGrass] = true, [M_.Ground] = true, [M_.Mud] = true}

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
rayP.FilterDescendantsInstances = {workspace.Terrain}

local function sample(x, z)
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), rayP)
	if not r or r.Material == M_.Water then return nil end
	return r
end

-- clumps and clearings
local function density(x, z)
	return clamp(0.6 + GEN.fbm(x, z, 200, 3, CFG.seed) * 1.1, 0, 1)
end
local function altFactor(y, from, to) return 1 - clamp((y - from) / (to - from), 0, 1) end

local function exclusions()
	local list = {{GEN.CFG.lake.x, GEN.CFG.lake.z, GEN.CFG.lake.r * 1.15}}
	local hm = workspace.HikingMap
	for _, n in ipairs({"RestCamp", "RestCamp2", "LakeViewpoint", "Summit", "Trailhead"}) do
		local m = hm:FindFirstChild(n)
		if m then local p = m:GetPivot().Position list[#list+1] = {p.X, p.Z, 32} end
	end
	return list
end
local function excluded(list, x, z)
	for _, e in ipairs(list) do
		if (x - e[1])^2 + (z - e[2])^2 < e[3]^2 then return true end
	end
	-- the lake's outlet stream and its fall run through the foot of the range
	return x < 430 and math.abs(z + 205) < 60
end

-- ---------------------------------------------------------------- templates
local tpl
local function bottomOffset(m)
	local cf, sz = m:GetBoundingBox()
	return m:GetPivot().Position.Y - (cf.Position.Y - sz.Y / 2)
end
local function cleaned(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	return m
end
local function loadTemplates()
	if tpl then return tpl end
	local src = game:GetService("ServerStorage").FarmFlora:FindFirstChild("FarmTree") -- 2026-11-04: Forest PineTree became CartoonPine, realistic pine template lives here
	local inner = src and src:FindFirstChildWhichIsA("Model")
	assert(inner, "no FarmTree template in ServerStorage.FarmFlora")
	tpl = {tree = cleaned(inner:Clone())}
	tpl.treeBO = bottomOffset(tpl.tree)
	tpl.leaf = tpl.tree:FindFirstChild("Leaf", true)
	local palm = workspace.Scenery.Foliage:FindFirstChild("Palm")
	if palm then tpl.palm = cleaned(palm:Clone()) tpl.palmBO = bottomOffset(tpl.palm) end
	tpl.logs = {}
	for _, n in ipairs({"Log_1", "Log_2"}) do
		local l = workspace.Scenery.Props:FindFirstChild(n)
		if l then
			local c = cleaned(l:Clone())
			tpl.logs[#tpl.logs+1] = {model = c, bo = bottomOffset(c)}
		end
	end
	return tpl
end

-- ---------------------------------------------------------------- builders
local function mk(parent, shape, size, cf, color, mat, solid)
	local p = Instance.new("Part")
	p.Shape = shape p.Size = size p.CFrame = cf p.Anchored = true
	p.Color = color p.Material = mat
	p.CanCollide = solid or false p.CanTouch = false p.CanQuery = solid or false
	p.CastShadow = size.Magnitude > 12
	p.Parent = parent
	return p
end
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local VERT = CFrame.Angles(0, 0, pi / 2)      -- stands a cylinder (axis along X) upright

local function anchorAll(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
	end
end

local function vine(parent, x, top, z, len, thick, rng)
	mk(parent, CYL, Vector3.new(len, thick, thick), CFrame.new(x, top - len / 2, z) * VERT,
		Color3.fromRGB(rng:NextInteger(56, 84), rng:NextInteger(96, 128), rng:NextInteger(40, 60)), M_.Grass)
end

local TINTS = {
	Color3.new(1, 1, 1), Color3.new(0.82, 0.98, 0.78), Color3.new(0.9, 1, 0.7),
	Color3.new(0.72, 0.9, 0.72), Color3.new(0.95, 0.92, 0.75), Color3.new(0.78, 1, 0.85),
}

local function tintLeaf(m, c)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("SurfaceAppearance") and d.Parent.Name == "Leaf" then d.Color = c end
	end
end

local function meshTree(parent, pos, rng)
	local t = loadTemplates()
	local s = rng:NextNumber(0.75, 1.55)
	if rng:NextNumber() < 0.08 then s = rng:NextNumber(1.7, 2.1) end
	local m = t.tree:Clone()
	anchorAll(m)
	tintLeaf(m, TINTS[rng:NextInteger(1, #TINTS)])
	m:ScaleTo(s)
	m:PivotTo(CFrame.new(pos.X, pos.Y - 1.5 * s + t.treeBO * s, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * pi), 0))
	m.Name = "JungleTree"
	m.Parent = parent
	-- lianas hanging from the canopy
	local leaf = m:FindFirstChild("Leaf", true)
	if leaf and rng:NextNumber() < 0.6 then
		for _ = 1, rng:NextInteger(1, 3) do
			local a, rad = rng:NextNumber(0, 2 * pi), leaf.Size.X * rng:NextNumber(0.15, 0.32)
			vine(m, leaf.Position.X + cos(a) * rad, leaf.Position.Y - leaf.Size.Y * 0.12,
				leaf.Position.Z + sin(a) * rad, rng:NextNumber(9, 20) * s, 0.35 * s, rng)
		end
	end
	m:SetAttribute("R", 15 * s)
	return m, 15 * s
end

local BARK = {Color3.fromRGB(96, 74, 56), Color3.fromRGB(110, 92, 70), Color3.fromRGB(84, 66, 52)}
local function emergent(parent, pos, rng)
	local m = Instance.new("Model") m.Name = "EmergentTree"
	local h, r = rng:NextNumber(55, 90), rng:NextNumber(1.8, 3.0)
	local bark = BARK[rng:NextInteger(1, #BARK)]
	local x, y, z = pos.X, pos.Y, pos.Z
	mk(m, CYL, Vector3.new(h, r * 2, r * 2), CFrame.new(x, y + h / 2 - 1, z) * VERT, bark, M_.Wood, true)
	mk(m, CYL, Vector3.new(6, r * 3.4, r * 3.4), CFrame.new(x, y + 2, z) * VERT, bark, M_.Wood, true)
	mk(m, CYL, Vector3.new(10, r * 2.6, r * 2.6), CFrame.new(x, y + 5, z) * VERT, bark, M_.Wood, true)
	local cy = y + h - 5
	-- the crown is several of the forest's own leaf meshes, piled up and scaled large
	local leaf = loadTemplates().leaf
	for i = 1, rng:NextInteger(3, 4) do
		local a, off = rng:NextNumber(0, 2 * pi), (i == 1) and 0 or rng:NextNumber(8, 15)
		local b = leaf:Clone()
		b.Size = leaf.Size * rng:NextNumber(0.9, 1.35)
		b.Anchored = true b.CanCollide = false b.CanTouch = false b.CanQuery = false
		b.CFrame = CFrame.new(x + cos(a) * off, cy + rng:NextNumber(-3, 4), z + sin(a) * off)
			* CFrame.Angles(0, rng:NextNumber(0, 2 * pi), 0)
		for _, d in ipairs(b:GetChildren()) do
			if d:IsA("SurfaceAppearance") then d.Color = TINTS[rng:NextInteger(1, #TINTS)] end
		end
		b.Name = "Crown"
		b.Parent = m
	end
	for _ = 1, 3 do
		local a, off = rng:NextNumber(0, 2 * pi), rng:NextNumber(5, 13)
		vine(m, x + cos(a) * off, cy - 3, z + sin(a) * off, rng:NextNumber(14, 34), 0.4, rng)
	end
	m.Parent = parent
	m:SetAttribute("R", 20)
	return m, 20
end

local function palm(parent, pos, rng)
	local t = loadTemplates()
	if not t.palm then return nil end
	local s = rng:NextNumber(0.8, 1.4)
	local m = t.palm:Clone()
	anchorAll(m)
	m:ScaleTo(s)
	m:PivotTo(CFrame.new(pos.X, pos.Y - 1 * s + t.palmBO * s, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * pi), 0))
	m.Name = "JunglePalm"
	m.Parent = parent
	m:SetAttribute("R", 11 * s)
	return m, 11 * s
end

-- a ring of flat leaves round a point; `tilt` is radians above horizontal
local function fronds(parent, x, y, z, n, len, width, tiltLo, tiltHi, colour, rng)
	local yaw0 = rng:NextNumber(0, 2 * pi)
	for i = 1, n do
		local L = len * rng:NextNumber(0.8, 1.15)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw0 + i / n * 2 * pi + rng:NextNumber(-0.3, 0.3), 0)
			* CFrame.Angles(0, 0, rng:NextNumber(tiltLo, tiltHi)) * CFrame.new(L / 2, 0, 0)
		mk(parent, BLOCK, Vector3.new(L, 0.15, width), cf,
			colour:Lerp(Color3.fromRGB(rng:NextInteger(40, 90), rng:NextInteger(100, 150), rng:NextInteger(36, 60)), 0.35), M_.LeafyGrass)
	end
end

local function treeFern(parent, pos, rng)
	local m = Instance.new("Model") m.Name = "TreeFern"
	local h = rng:NextNumber(5, 10)
	mk(m, CYL, Vector3.new(h, 0.9, 0.9), CFrame.new(pos.X, pos.Y + h / 2 - 0.5, pos.Z) * VERT, Color3.fromRGB(78, 58, 44), M_.Wood)
	fronds(m, pos.X, pos.Y + h - 0.6, pos.Z, rng:NextInteger(7, 9), 8.5, 2.3, -0.55, 0.35, Color3.fromRGB(64, 128, 52), rng)
	m.Parent = parent
	return m
end

local function banana(parent, pos, rng)
	local m = Instance.new("Model") m.Name = "BigLeafPlant"
	fronds(m, pos.X, pos.Y + 0.6, pos.Z, rng:NextInteger(5, 6), 11, 4.2, 0.8, 1.15, Color3.fromRGB(88, 152, 54), rng)
	m.Parent = parent
	return m
end

local function fern(parent, pos, rng)
	local m = Instance.new("Model") m.Name = "Fern"
	fronds(m, pos.X, pos.Y + 0.25, pos.Z, 5, rng:NextNumber(4, 6.5), 1.4, 0.35, 0.75, Color3.fromRGB(70, 132, 56), rng)
	m.Parent = parent
	return m
end

local function bush(parent, pos, rng)
	local t = loadTemplates()
	if not t.leaf then return nil end
	local b = t.leaf:Clone()
	b.Size = t.leaf.Size * rng:NextNumber(0.12, 0.26)
	b.Anchored = true b.CanCollide = false b.CanTouch = false b.CanQuery = false
	b.CastShadow = false
	b.CFrame = CFrame.new(pos.X, pos.Y + b.Size.Y * 0.3, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * pi), 0)
	for _, d in ipairs(b:GetChildren()) do
		if d:IsA("SurfaceAppearance") then d.Color = TINTS[rng:NextInteger(1, #TINTS)] end
	end
	b.Name = "Shrub"
	b.Parent = parent
	return b
end

local function log(parent, pos, rng)
	local t = loadTemplates()
	local L = t.logs[rng:NextInteger(1, math.max(#t.logs, 1))]
	if not L then return nil end
	local s = rng:NextNumber(0.9, 1.7)
	local m = L.model:Clone()
	anchorAll(m)
	m:ScaleTo(s)
	m:PivotTo(CFrame.new(pos.X, pos.Y - 0.4 * s + L.bo * s, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * pi), 0))
	m.Parent = parent
	return m
end

-- ---------------------------------------------------------------- passes
-- step: candidate spacing; base: chance at full density; dpow: how strongly clumping matters;
-- trail: minimum distance from the path; ny: minimum surface normal Y (flatter = higher);
-- alt: {from, to} altitude fade; hashed: keep canopy overlap in check
local PASSES = {
	{name = "Canopy",   step = 22, base = 0.85, dpow = 1.3, trail = 18, ny = 0.78, alt = {130, 230}, hashed = true, build = meshTree},
	{name = "Emergent", step = 45, base = 0.65, dpow = 1.2, trail = 22, ny = 0.80, alt = {120, 200}, hashed = true, build = emergent},
	{name = "Palms",    step = 40, base = 0.55, dpow = 1.0, trail = 12, ny = 0.80, alt = {0, 110},   hashed = true, build = palm},
	{name = "TreeFerns", step = 20, base = 0.65, dpow = 1.0, trail = 9,  ny = 0.70, alt = {80, 200},  build = treeFern},
	{name = "BigLeaf",  step = 26, base = 0.55, dpow = 1.2, trail = 10, ny = 0.72, alt = {40, 150},  build = banana},
	{name = "Ferns",    step = 15, base = 0.65, dpow = 0.8, trail = 8,  ny = 0.62, alt = {100, 210}, build = fern},
	{name = "Shrubs",   step = 14, base = 0.55, dpow = 0.9, trail = 9,  ny = 0.70, alt = {100, 210}, build = bush},
	{name = "Logs",     step = 90, base = 0.40, dpow = 0.6, trail = 12, ny = 0.88, alt = {60, 170},  build = log},
}

local HCELL = 40
local function hkey(x, z) return floor(x / HCELL) .. "_" .. floor(z / HCELL) end
local function hadd(hash, x, z, r)
	local k = hkey(x, z)
	local t = hash[k] if not t then t = {} hash[k] = t end
	t[#t+1] = {x, z, r}
end
local function crowded(hash, x, z, r)
	local gx, gz = floor(x / HCELL), floor(z / HCELL)
	for a = -1, 1 do
		for b = -1, 1 do
			local t = hash[(gx + a) .. "_" .. (gz + b)]
			if t then
				for _, o in ipairs(t) do
					if (x - o[1])^2 + (z - o[2])^2 < ((r + o[3]) * 0.55)^2 then return true end
				end
			end
		end
	end
	return false
end

local function root()
	local hm = workspace.HikingMap
	local j = hm:FindFirstChild("Jungle")
	if not j then j = Instance.new("Folder") j.Name = "Jungle" j.Parent = hm end
	return j
end

local function bounds(slice)
	local w = (CFG.x1 - CFG.x0) / CFG.slices
	return CFG.x0 + (slice - 1) * w, CFG.x0 + slice * w
end

local function seedHash(xa, xb)
	local hash = {}
	for _, t in ipairs(workspace.HikingMap.Forest:GetChildren()) do
		local p = t:GetPivot().Position
		if p.X > xa - 60 and p.X < xb + 60 then hadd(hash, p.X, p.Z, 15) end
	end
	for _, s in ipairs(root():GetChildren()) do
		for _, layer in ipairs({"Canopy", "Emergent", "Palms"}) do
			local f = s:FindFirstChild(layer)
			if f then
				for _, m in ipairs(f:GetChildren()) do
					local r = m:GetAttribute("R")
					if r then
						local p = m:GetPivot().Position
						if p.X > xa - 60 and p.X < xb + 60 then hadd(hash, p.X, p.Z, r) end
					end
				end
			end
		end
	end
	return hash
end

function M.clear(slice)
	if slice then
		local f = root():FindFirstChild("S" .. slice)
		if f then f:Destroy() end
	else
		root():Destroy()
	end
end

function M.generate(slice)
	M.clear(slice)
	local folder = Instance.new("Folder") folder.Name = "S" .. slice folder.Parent = root()
	local xs0, xs1 = bounds(slice)
	local ex = exclusions()
	local hash = seedHash(xs0, xs1)
	local counts = {}
	for pi_, P in ipairs(PASSES) do
		local rng = Random.new(CFG.seed + slice * 101 + pi_ * 7)
		local sub = Instance.new("Folder") sub.Name = P.name sub.Parent = folder
		local n = 0
		for ix = floor(xs0 / P.step), ceil(xs1 / P.step) - 1 do
			for iz = floor(CFG.z0 / P.step), ceil(CFG.z1 / P.step) - 1 do
				local x = (ix + rng:NextNumber(0.08, 0.92)) * P.step
				local z = (iz + rng:NextNumber(0.08, 0.92)) * P.step
				local roll = rng:NextNumber()
				if x >= xs0 and x < xs1 and z >= CFG.z0 and z <= CFG.z1 then
					local fade = smooth(clamp((x - CFG.x0) / CFG.fadeIn, 0, 1))
					if roll <= P.base * density(x, z) ^ P.dpow * fade and not excluded(ex, x, z) then
						local hit = sample(x, z)
						if hit and LIVE[hit.Material] and hit.Normal.Y >= P.ny then
							local af = altFactor(hit.Position.Y, P.alt[1], P.alt[2])
							if roll <= P.base * density(x, z) ^ P.dpow * fade * af
								and (GEN.trailInfo(x, z)) >= P.trail then
								local inst, r = P.build(sub, hit.Position, rng)
								if inst then
									if P.hashed and crowded(hash, x, z, r) then
										inst:Destroy()
									else
										if P.hashed then hadd(hash, x, z, r) end
										n += 1
									end
								end
							end
						end
					end
				end
			end
		end
		counts[#counts+1] = P.name .. "=" .. n
	end
	return table.concat(counts, " ")
end

-- Lusher ground: grass becomes leafy grass across the slice, plus dark mud and bare earth
-- patches under the trees, so the floor is not one flat green.
function M.paint(slice)
	local xs0, xs1 = bounds(slice)
	local T = workspace.Terrain
	T:ReplaceMaterial(Region3.new(Vector3.new(floor(xs0 / 4) * 4, -128, floor(CFG.z0 / 4) * 4),
		Vector3.new(ceil(xs1 / 4) * 4, 640, ceil(CFG.z1 / 4) * 4)), 4, M_.Grass, M_.LeafyGrass)

	local ex = exclusions()
	local rng = Random.new(CFG.seed + slice * 977)
	local patches = 0
	for _ = 1, 45 do
		local x, z = rng:NextNumber(xs0, xs1), rng:NextNumber(CFG.z0, CFG.z1)
		local R = rng:NextNumber(5, 12)
		local mat = (rng:NextNumber() < 0.6) and M_.Mud or M_.Ground
		local hit = not excluded(ex, x, z) and sample(x, z)
		if hit and LIVE[hit.Material] and hit.Normal.Y > 0.75 and hit.Position.Y < 200
			and (GEN.trailInfo(x, z)) > R + 10 then
			local y0, y1 = floor((hit.Position.Y - 14) / 4) * 4, ceil((hit.Position.Y + 8) / 4) * 4
			local ax, az = floor((x - R - 4) / 4) * 4, floor((z - R - 4) / 4) * 4
			local bx, bz = ceil((x + R + 4) / 4) * 4, ceil((z + R + 4) / 4) * 4
			local reg = Region3.new(Vector3.new(ax, y0, az), Vector3.new(bx, y1, bz))
			local mats, occs = T:ReadVoxels(reg, 4)
			local changed = false
			for i = 1, mats.Size.X do
				local wx = ax + (i - 0.5) * 4
				for k = 1, mats.Size.Z do
					local wz = az + (k - 0.5) * 4
					local rr = R * (0.75 + 0.5 * math.noise(wx / 9, 3, wz / 9))
					if (wx - x)^2 + (wz - z)^2 < rr * rr then
						for y = 1, mats.Size.Y do
							local m0 = mats[i][y][k]
							if m0 == M_.Grass or m0 == M_.LeafyGrass then
								mats[i][y][k] = mat changed = true
							end
						end
					end
				end
			end
			if changed then T:WriteVoxels(reg, 4, mats, occs) patches += 1 end
		end
	end
	return patches
end

return M
