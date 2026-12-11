-- BACKUP 20261210: game.ServerStorage.HalloweenDecorExtraGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- HalloweenDecorExtraGen: เครื่องมือใน Studio สร้างของตกแต่งฮาโลวีน "ชุดเพิ่ม" (2026-10-11 ผู้ใช้ขอตกแต่งเพิ่ม)
-- ใช้: loadstring(game.ServerStorage.HalloweenDecorExtraGen.Source)()
-- สร้าง/สร้างทับเฉพาะกลุ่มย่อย "Extra" ในชุด Halloween2026 (หาชุดใน Workspace ก่อน ไม่มีค่อยใช้ ServerStorage.SeasonalDecor)
-- ไม่แตะ ShopArea / FishingArea / Scattered (ตำแหน่งที่แก้มือไว้ไม่หาย) แต่ชิ้นใน Extra ที่แก้มือจะหายถ้ารันซ้ำ
-- face (องศา): 0 = -Z, 90 = -X, 180 = +Z, 270 = +X

local ServerStorage = game:GetService("ServerStorage")
local kit = ServerStorage.SeasonalDecorKit.Halloween2026
local set = workspace:FindFirstChild("Halloween2026") or ServerStorage.SeasonalDecor:FindFirstChild("Halloween2026")
assert(set, "ไม่พบชุด Halloween2026")

local oldExtra = set:FindFirstChild("Extra")
if oldExtra then oldExtra:Destroy() end
local root = Instance.new("Model")
root.Name = "Extra"

local SCALE = { Ghost = 1.2, PumpkinPile = 1.3, Cauldron = 1.2, Arch = 1.7, LanternPost = 2.0, CandyBucket = 0.8, Bat = 1.0, Tombstone = 1.0, Pumpkin = 1.0,
	BlackCat = 0.9, SpookyTree = 1.25, HayStack = 1.0 }

local params = RaycastParams.new()
params.FilterDescendantsInstances = { set, root }
params.FilterType = Enum.RaycastFilterType.Exclude

local rng = Random.new(20261031)
local skipped = 0

local function findGround(x, z, approx)
	local r = workspace:Raycast(Vector3.new(x, approx + 4, z), Vector3.new(0, -12, 0), params)
	if not r then return nil end
	if r.Material == Enum.Material.Water then return nil end -- ไม่วางลงน้ำ
	if r.Normal.Y < 0.6 then return nil end                   -- ไม่วางบนที่ลาดชัน/ผนัง
	return r.Position.Y
end

local function place(folder, kind, x, z, face, approx, opts)
	opts = opts or {}
	local template = kit:FindFirstChild(kind)
	if not template then skipped += 1 return nil end
	local gy = findGround(x, z, approx)
	if not gy then skipped += 1 return nil end
	local m = template:Clone()
	m:ScaleTo((opts.scale or 1) * SCALE[kind])
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = opts.float == nil
			if opts.float then p:AddTag("SeasonBob") end
		end
	end
	m:PivotTo(CFrame.new())
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	m:PivotTo(CFrame.new(x, gy + (opts.float or 0), z) * CFrame.Angles(0, math.rad(face or 0), 0) * CFrame.Angles(0, 0, math.rad(opts.roll or 0)))
	m.Parent = folder
	return m
end

local FLAG_COLORS = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(150, 90, 220), Color3.fromRGB(60, 50, 70), Color3.fromRGB(255, 200, 60) }
local function decoPart(part, parent)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
end
local function bunting(folder, a, b, flags, sag)
	local g = Instance.new("Model")
	g.Name = "Bunting"
	local pts = {}
	local n = flags + 1
	for i = 0, n do
		local t = i / n
		pts[i] = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
	end
	for i = 0, n - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local rope = Instance.new("Part")
		rope.Name = "Rope"
		rope.Size = Vector3.new(0.08, 0.08, (p1 - p0).Magnitude + 0.04)
		rope.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
		rope.Color = Color3.fromRGB(90, 70, 55)
		decoPart(rope, g)
	end
	local dir = (b - a) * Vector3.new(1, 0, 1)
	for i = 1, flags do
		local p = pts[i] - Vector3.new(0, 0.5, 0)
		local flag = Instance.new("WedgePart")
		flag.Name = "Flag"
		flag.Size = Vector3.new(0.06, 1.0, 0.8)
		flag.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(180), 0, 0)
		flag.Color = FLAG_COLORS[(i - 1) % #FLAG_COLORS + 1]
		decoPart(flag, g)
	end
	g.Parent = folder
end

local function sub(name)
	local f = Instance.new("Model")
	f.Name = name
	f.Parent = root
	return f
end

------------------------------------------------------------ ร้านขายของ (พื้น y 4 หน้าร้านหัน -Z)
local shop = sub("ShopExtra")
for _, it in ipairs({
	{ "SpookyTree", -152, 58, -40 },
	{ "SpookyTree", -107, 66, 40, { scale = 0.9 } },
	{ "HayStack", -151.5, 77, -30 },
	{ "HayStack", -112, 72, 35, { scale = 0.9 } },
	{ "BlackCat", -131.5, 72.6, 0 },
	{ "BlackCat", -144.8, 66.8, -25, { scale = 0.85 } },
	{ "BlackCat", -119.5, 68.5, 30 },
	{ "Pumpkin", -139.5, 57.5, -10, { scale = 1.3 } },
	{ "Pumpkin", -120.5, 57.5, 10, { scale = 1.3 } },
	{ "Pumpkin", -149.5, 64, -45, { scale = 0.8 } },
	{ "Pumpkin", -110.5, 58.5, 45, { scale = 0.85 } },
	{ "Pumpkin", -126, 72.8, 5, { scale = 0.7 } },
	{ "Pumpkin", -146.5, 74.5, -30, { scale = 0.7 } },
	{ "Pumpkin", -115.5, 53.5, 30, { scale = 0.75 } },
	{ "Pumpkin", -144.5, 53.5, -30, { scale = 0.75 } },
	{ "CandyBucket", -152.5, 62.5, -40, { scale = 0.8 } },
	{ "Tombstone", -105, 61.5, 60, { scale = 0.85, roll = -5 } },
	{ "Ghost", -150, 60, -40, { float = 11.5 } },
	{ "Ghost", -108.5, 67.5, 40, { float = 10, scale = 0.85 } },
	{ "Ghost", -130, 66, 0, { float = 9, scale = 0.8 } },
	{ "Bat", -154.5, 56, -40, { float = 14 } },
	{ "Bat", -104.5, 64, 40, { float = 12.5, scale = 1.1 } },
	{ "Bat", -126, 62, 5, { float = 12, scale = 0.9 } },
	{ "Bat", -134, 70, -5, { float = 10.5, scale = 0.9 } },
}) do place(shop, it[1], it[2], it[3], it[4], 4, it[5]) end
bunting(shop, Vector3.new(-142.5, 11.6, 66), Vector3.new(-147, 11.6, 52), 7, 1.0)
bunting(shop, Vector3.new(-117.5, 11.6, 66), Vector3.new(-113, 11.6, 52), 7, 1.0)
bunting(shop, Vector3.new(-147, 11.6, 52), Vector3.new(-136.3, 15.2, 57), 6, 0.9)
bunting(shop, Vector3.new(-113, 11.6, 52), Vector3.new(-123.7, 15.2, 57), 6, 0.9)

------------------------------------------------------------ ร้านตกปลา (พื้นทราย y 6 หน้าร้านหัน +Z)
local fish = sub("FishingExtra")
for _, it in ipairs({
	{ "SpookyTree", -403.5, 23, 150 },
	{ "SpookyTree", -447, -4, 225, { scale = 0.9 } },
	{ "HayStack", -431.5, 21, 195 },
	{ "HayStack", -416.5, 21, 165, { scale = 0.9 } },
	{ "BlackCat", -421.5, 12.6, 175 },
	{ "BlackCat", -441, -14, 230, { scale = 0.85 } },
	{ "BlackCat", -433, 17.5, 200, { scale = 0.85 } },
	{ "Pumpkin", -428.5, 31, 190, { scale = 1.2 } },
	{ "Pumpkin", -419.5, 31, 170, { scale = 1.2 } },
	{ "Pumpkin", -401, 19.5, 140, { scale = 0.8 } },
	{ "Pumpkin", -406.5, 26.5, 160, { scale = 0.85 } },
	{ "Pumpkin", -440.5, 12, 215, { scale = 0.8 } },
	{ "Pumpkin", -444.5, -9, 230, { scale = 0.75 } },
	{ "Pumpkin", -411, 24.5, 160, { scale = 0.7 } },
	{ "Pumpkin", -437, 25, 200, { scale = 0.7 } },
	{ "CandyBucket", -402, 25.5, 150, { scale = 0.8 } },
	{ "Tombstone", -449.5, -8, 235, { scale = 0.85, roll = 5 } },
	{ "Ghost", -405.5, 21.5, 150, { float = 11.5 } },
	{ "Ghost", -445, -2.5, 225, { float = 10, scale = 0.85 } },
	{ "Ghost", -424, 18, 180, { float = 9, scale = 0.8 } },
	{ "Ghost", -441.5, 20, 215, { float = 4, scale = 0.8 } },
	{ "Bat", -401.5, 24.5, 150, { float = 14 } },
	{ "Bat", -449, -5.5, 225, { float = 12.5, scale = 1.1 } },
	{ "Bat", -428, 22, 185, { float = 12, scale = 0.9 } },
	{ "Bat", -417, 9, 170, { float = 11, scale = 0.9 } },
}) do place(fish, it[1], it[2], it[3], it[4], 6, it[5]) end

------------------------------------------------------------ จุดเกิด + ตู้กาชา + ป้าย (พื้นราว y 2-4.5)
local spawn = sub("SpawnExtra")
for _, it in ipairs({
	{ "LanternPost", -102.5, 32, 20 },
	{ "LanternPost", -85.5, 32, -20 },
	{ "HayStack", -103.5, 39, 90, { scale = 0.9 } },
	{ "PumpkinPile", -84.5, 39.5, -90, { scale = 0.85 } },
	{ "BlackCat", -100.8, 33.6, 30, { scale = 0.85 } },
	{ "Ghost", -94, 33, 0, { float = 10, scale = 0.9 } },
	{ "Bat", -88, 36, -20, { float = 11 } },
	{ "Bat", -100, 42, 20, { float = 12, scale = 0.9 } },
	{ "BlackCat", -104.5, 46.2, 60, { scale = 0.8 } },            -- ข้างตู้กาชา
	{ "Tombstone", -113.5, 54, 70, { scale = 0.8, roll = 4 } },
	{ "Ghost", -80, 22, 90, { float = 15.5, scale = 0.85 } },     -- เหนือป้ายผู้สนับสนุน
	{ "Bat", -80, 14, 90, { float = 13.5 } },
	{ "Ghost", -104, 18, 270, { float = 16, scale = 0.85 } },    -- เหนือป้ายเวลาเล่น
	{ "Bat", -104, 26, 270, { float = 14 } },
	{ "BlackCat", -163.5, 56.5, 300, { scale = 0.8 } },          -- เครื่องทำอาหารสัตว์
}) do place(spawn, it[1], it[2], it[3], it[4], 4.5, it[5]) end
bunting(spawn, Vector3.new(-102.5, 11.2, 32), Vector3.new(-85.5, 11.2, 32), 9, 1.4)

------------------------------------------------------------ ทั่วฟาร์ม: ฟักทองที่โคนเสาโคมทุกต้น (บางต้นมีค้างคาว/ผี) + แมวบนม้านั่ง + ฟักทองข้างเปลญวน/ม้านั่ง/กองไฟ
local farm = sub("FarmExtra")
local lanterns = {}
for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") and c.Name == "Lantern" then table.insert(lanterns, c) end
end
local lights = workspace:FindFirstChild("Lights")
if lights then
	for _, c in ipairs(lights:GetChildren()) do
		if c:IsA("Model") and c.Name == "Lantern" then table.insert(lanterns, c) end
	end
end
table.sort(lanterns, function(a, b)
	local pa, pb = a:GetPivot().Position, b:GetPivot().Position
	if pa.X ~= pb.X then return pa.X < pb.X end
	return pa.Z < pb.Z
end)
for i, lantern in ipairs(lanterns) do
	local cf, size = lantern:GetBoundingBox()
	local base = cf.Position.Y - size.Y / 2
	local side = (i % 2 == 0) and 1 or -1
	local spot = cf * CFrame.new(side * 1.9, 0, rng:NextNumber(-0.6, 0.6))
	place(farm, "Pumpkin", spot.Position.X, spot.Position.Z, rng:NextInteger(0, 359), base + 0.5, { scale = rng:NextNumber(0.7, 1.0) })
	if i % 4 == 0 then
		place(farm, "Bat", cf.Position.X, cf.Position.Z, rng:NextInteger(0, 359), base + 0.5, { float = size.Y + 1.2, scale = rng:NextNumber(0.9, 1.15) })
	elseif i % 7 == 0 then
		local g = cf * CFrame.new(-side * 2.4, 0, 0)
		place(farm, "Ghost", g.Position.X, g.Position.Z, rng:NextInteger(0, 359), base + 0.5, { float = 4.5, scale = 0.8 })
	end
end
-- ม้านั่งยาว: แมวดำนั่งบนม้านั่ง (Raycast ลงบนที่นั่ง) + ฟักทองข้างขา
for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") and c.Name == "Bench" then
		local cf, size = c:GetBoundingBox()
		local long = size.X >= size.Z and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
		local seat = cf * CFrame.new(long * (math.max(size.X, size.Z) * 0.28))
		place(farm, "BlackCat", seat.Position.X, seat.Position.Z, rng:NextInteger(0, 359), cf.Position.Y + size.Y / 2, { scale = 0.75 })
		local foot = cf * CFrame.new(long * -(math.max(size.X, size.Z) * 0.5 + 1.6))
		place(farm, "Pumpkin", foot.Position.X, foot.Position.Z, rng:NextInteger(0, 359), cf.Position.Y - size.Y / 2 + 0.5, { scale = 0.85 })
	end
end
local rest = workspace:FindFirstChild("RestSpots")
if rest then
	for _, c in ipairs(rest:GetChildren()) do
		if c:IsA("Model") and (c.Name == "BeachHammock" or c.Name:find("Bench")) then
			local cf, size = c:GetBoundingBox()
			local short = size.X < size.Z and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
			local spot = cf * CFrame.new(short * (math.min(size.X, size.Z) * 0.5 + 2))
			place(farm, "Pumpkin", spot.Position.X, spot.Position.Z, rng:NextInteger(0, 359), cf.Position.Y - size.Y / 2 + 0.5, { scale = rng:NextNumber(0.75, 1.0) })
		end
	end
end
local campfire = workspace:FindFirstChild("campfire")
if campfire and campfire:IsA("Model") then
	local cf, size = campfire:GetBoundingBox()
	for k = 0, 2 do
		local a = math.rad(40 + k * 120)
		place(farm, "Pumpkin", cf.Position.X + math.cos(a) * 4.2, cf.Position.Z + math.sin(a) * 4.2, rng:NextInteger(0, 359), cf.Position.Y, { scale = 0.85 })
	end
	place(farm, "Ghost", cf.Position.X, cf.Position.Z, 0, cf.Position.Y, { float = 6.5, scale = 0.85 })
end

root.Parent = set

local parts, total = 0, 0
for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then parts += 1 end end
for _, d in ipairs(set:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
return string.format("Extra %d ชิ้น (ทั้งชุด %d ชิ้น) | ข้าม %d จุด (หาพื้นไม่เจอ/เป็นน้ำ/ลาดชัน) | เสาโคม %d ต้น", parts, total, skipped, #lanterns)
