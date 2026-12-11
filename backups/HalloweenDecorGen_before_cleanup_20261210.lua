-- BACKUP 20261210: game.ServerStorage.HalloweenDecorGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- HalloweenDecorGen: เครื่องมือใน Studio สำหรับจัดวางของตกแต่งฮาโลวีน 2026 ใหม่ทั้งชุด (ไม่ได้รันในเกม)
-- ใช้: loadstring(game.ServerStorage.HalloweenDecorGen.Source)() ใน Command Bar / execute_luau
-- อ่านชิ้นส่วนจาก ServerStorage.SeasonalDecorKit.Halloween2026 แล้วสร้าง ServerStorage.SeasonalDecor.Halloween2026 ทับของเดิม
-- (ใส่ TO_WORKSPACE = true ด้านล่างเพื่อวางใน Workspace ไว้ดูก่อน ชื่อ SeasonalDecor_Halloween2026_WIP)
-- ทุกชิ้น: Anchored, CanCollide/CanQuery/CanTouch = false (ไม่ขวางทางเดิน ไม่บังการคลิกปลูก/ปักหุ่น)
-- หน้าของชิ้นส่วนหันตาม face (องศา): 0 = -Z, 90 = -X, 180 = +Z, 270 = +X
-- ชิ้นที่มี float (ผี/ค้างคาว) ติดแท็ก "SeasonBob" ให้ StarterPlayerScripts.SeasonalDecorFx ขยับลอยขึ้นลงฝั่งผู้เล่น

local TO_WORKSPACE = false

local ServerStorage = game:GetService("ServerStorage")
local kit = ServerStorage.SeasonalDecorKit.Halloween2026

local SCALE = { Ghost = 1.2, PumpkinPile = 1.3, Cauldron = 1.2, Arch = 1.7, LanternPost = 2.0, CandyBucket = 0.8, Bat = 1.0, Tombstone = 1.0, Pumpkin = 1.0 }

-- { ชนิด, x, z, face, { float = ลอยเหนือพื้น, scale = ตัวคูณขนาด, roll = เอียงข้าง } }
local LAYOUT = {
	-- ร้านขายของ (พื้นอิฐ y = 4 หน้าร้านหัน -Z แผงอยู่ที่ x -137..-123, z 77..86)
	ShopArea = { ground = 4, items = {
		{ "Arch", -130, 57, 0 },
		{ "LanternPost", -142.5, 66, -20 },
		{ "LanternPost", -117.5, 66, 20 },
		{ "LanternPost", -147, 52, -30 },
		{ "LanternPost", -113, 52, 30 },
		{ "PumpkinPile", -142, 73.5, -25 },
		{ "PumpkinPile", -116.5, 77, 30, { scale = 0.9 } },
		{ "Cauldron", -147.5, 69, -40 },
		{ "CandyBucket", -128.5, 71.8, 10 },
		{ "CandyBucket", -134.5, 72.4, -15, { scale = 0.85 } },
		{ "Tombstone", -113, 82, 40 },
		{ "Tombstone", -110, 78.5, 55, { scale = 0.85, roll = 6 } },
		{ "Tombstone", -115.5, 85.5, 25, { scale = 0.9, roll = -5 } },
		{ "Ghost", -140.5, 79, -15, { float = 6.2 } },
		{ "Ghost", -119.5, 80, 20, { float = 7 } },
		{ "Ghost", -149.5, 71.5, -40, { float = 3.6, scale = 0.85 } },
		{ "Ghost", -111.5, 80.5, 45, { float = 3.4, scale = 0.8 } },
		{ "Ghost", -124, 57, 0, { float = 13.5, scale = 0.9 } },
		{ "Bat", -130, 79, 0, { float = 16 } },
		{ "Bat", -136.5, 57, -10, { float = 14.5, scale = 1.2 } },
		{ "Bat", -145, 61, -25, { float = 9.5 } },
		{ "Bat", -115, 61, 25, { float = 10.5, scale = 1.1 } },
		{ "Bat", -121, 72, 15, { float = 12 } },
	}, bunting = {
		{ Vector3.new(-136.2, 13.2, 76.4), Vector3.new(-142.5, 11.6, 66), 7, 1.0 },
		{ Vector3.new(-124.2, 13.2, 76.4), Vector3.new(-117.5, 11.6, 66), 7, 1.0 },
	} },

	-- ร้านตกปลา (พื้นทราย y = 6 หน้าร้านหัน +Z ร้านอยู่ที่ -425, 2 นากยืนอยู่ x -439..-416, z 1..11 โต๊ะช่างนากที่ -445, -19)
	FishingArea = { ground = 6, items = {
		{ "Arch", -424, 27, 180 },
		{ "LanternPost", -436, 19, 200 },
		{ "LanternPost", -412, 19, 160 },
		{ "PumpkinPile", -434, 14, 195 },
		{ "PumpkinPile", -414, 13, 165, { scale = 0.9 } },
		{ "Cauldron", -437.5, -7, 225 },
		{ "CandyBucket", -419.5, 14, 170 },
		{ "CandyBucket", -429, 13.5, 190, { scale = 0.85 } },
		{ "Tombstone", -407.5, 15, 150 },
		{ "Tombstone", -405, 11.5, 140, { scale = 0.85, roll = 6 } },
		{ "Tombstone", -410, 18.5, 165, { scale = 0.9, roll = -5 } },
		{ "Ghost", -434.5, 4, 195, { float = 7 } },
		{ "Ghost", -415.5, 3, 165, { float = 6.5 } },
		{ "Ghost", -440, -9.5, 225, { float = 3.6, scale = 0.85 } },
		{ "Ghost", -406.5, 13.5, 150, { float = 3.4, scale = 0.8 } },
		{ "Ghost", -418, 27, 180, { float = 13.5, scale = 0.9 } },
		{ "Bat", -424, 3, 180, { float = 17 } },
		{ "Bat", -430.5, 27, 190, { float = 14.5, scale = 1.2 } },
		{ "Bat", -438, 15, 205, { float = 9.5 } },
		{ "Bat", -410, 15, 155, { float = 10.5, scale = 1.1 } },
		{ "Bat", -442, -14, 225, { float = 12 } },
	}, bunting = {
		{ Vector3.new(-436, 13.4, 19), Vector3.new(-429.5, 15.5, 27), 5, 0.8 },
		{ Vector3.new(-412, 13.4, 19), Vector3.new(-418.5, 15.5, 27), 5, 0.8 },
	} },

	-- จุดอื่นๆ ในฟาร์ม ตกแต่งเล็กน้อย (ground = ความสูงพื้นโดยประมาณของแต่ละชิ้น หาพื้นจริงด้วย Raycast)
	Scattered = { items = {
		{ "Pumpkin", -113.5, 46, 60, { ground = 4 } },                 -- ข้างตู้กาชา
		{ "Ghost", -108.5, 50.5, 55, { ground = 4, float = 10.8, scale = 0.8 } },
		{ "Pumpkin", -101.5, 45.5, 150, { ground = 2, scale = 0.9 } }, -- มุมจุดเกิด
		{ "Pumpkin", -86.5, 45.5, 200, { ground = 2 } },
		{ "Pumpkin", -83.5, 11.5, 90, { ground = 4, scale = 1.1 } },   -- ป้ายผู้สนับสนุน
		{ "Pumpkin", -83.5, 32.5, 90, { ground = 4, scale = 0.85 } },
		{ "Pumpkin", -100.5, 8, 270, { ground = 4, scale = 0.9 } },    -- ป้ายเวลาเล่น
		{ "Pumpkin", -100.5, 28, 270, { ground = 4, scale = 1.1 } },
		{ "Pumpkin", -156.5, 57, 300, { ground = 4 } },                -- เครื่องทำอาหารสัตว์
		{ "Bat", -160, 53, 300, { ground = 4, float = 10.5 } },
		{ "Pumpkin", -364.5, 51.5, 270, { ground = 4 } },              -- บ่อน้ำ
		{ "Ghost", -368.4, 48.4, 270, { ground = 4, float = 8.5, scale = 0.8 } },
		{ "CandyBucket", -351, 7, 180, { ground = 8.5, scale = 0.6 } }, -- บนโต๊ะยาว
		{ "Pumpkin", -339, 7, 180, { ground = 8.5, scale = 0.6 } },
	} },
}

-- ลบชุดที่วางดูไว้ใน Workspace ก่อน ไม่งั้น Raycast หาพื้นจะชนของเก่า
local oldWip = workspace:FindFirstChild("SeasonalDecor_Halloween2026_WIP")
if oldWip then oldWip:Destroy() end

local root = Instance.new("Model")
root.Name = "Halloween2026"

local params = RaycastParams.new()
params.FilterDescendantsInstances = { root }
params.FilterType = Enum.RaycastFilterType.Exclude

local function groundY(x, z, approx)
	local r = workspace:Raycast(Vector3.new(x, approx + 4, z), Vector3.new(0, -12, 0), params)
	return r and r.Position.Y
end

local skipped = {}

local function place(folder, item, defaultGround)
	local kind, x, z, face, opts = item[1], item[2], item[3], item[4], item[5] or {}
	local template = kit:FindFirstChild(kind)
	if not template then table.insert(skipped, kind .. " (ไม่มีในชุดชิ้นส่วน)") return end
	local gy = groundY(x, z, opts.ground or defaultGround)
	if not gy then table.insert(skipped, string.format("%s (%.0f, %.0f) หาพื้นไม่เจอ", kind, x, z)) return end

	local m = template:Clone()
	m:ScaleTo((opts.scale or 1) * SCALE[kind])
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = opts.float == nil -- ของลอยไม่ต้องมีเงา
			if opts.float then p:AddTag("SeasonBob") end
		end
	end
	m:PivotTo(CFrame.new())
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z) -- จุดหมุน = กึ่งกลางฐาน
	m:PivotTo(CFrame.new(x, gy + (opts.float or 0), z) * CFrame.Angles(0, math.rad(face or 0), 0) * CFrame.Angles(0, 0, math.rad(opts.roll or 0)))
	m.Parent = folder
end

-- ธงราวสามเหลี่ยมจากจุด a ถึง b หย่อนตรงกลาง sag สตัด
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

for areaName, area in pairs(LAYOUT) do
	local folder = Instance.new("Model")
	folder.Name = areaName
	folder.Parent = root
	for _, item in ipairs(area.items) do
		place(folder, item, area.ground)
	end
	for _, b in ipairs(area.bunting or {}) do
		bunting(folder, b[1], b[2], b[3], b[4])
	end
end

local parts = 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then parts += 1 end
end

if TO_WORKSPACE then
	root.Name = "SeasonalDecor_Halloween2026_WIP"
	root.Parent = workspace
else
	local sets = ServerStorage.SeasonalDecor
	local old = sets:FindFirstChild("Halloween2026")
	if old then old:Destroy() end
	root.Parent = sets
end

return string.format("ชิ้นส่วน %d ชิ้น | ข้าม: %s", parts, #skipped > 0 and table.concat(skipped, ", ") or "-")
