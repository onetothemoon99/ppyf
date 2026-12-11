-- BACKUP 20261210: game.ServerStorage.PumpkinVineGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- PumpkinVineGen: เครื่องมือสร้างโมเดลฟักทองแบบเถาเลื้อยขึ้นไม้ค้าง + ผลฟักทองฮาโลวีน (แจ็คโอแลนเทิร์น) เพียงลูกเดียว
-- ใช้ใน Studio เท่านั้น (ไม่ได้รันในเกม): loadstring(ModuleScript.Source)() คืน table { Stage = fn, Fruit = fn }
-- สร้างทับ ServerStorage.CropTemplates.Pumpkin.Stage1..Stage5 และ HeldFruit (ต้นฉบับเดิมสำรองไว้ใน _Backup_20261009)
-- หน้าผลหันไปทาง +Z ของโมเดล จุดกำเนิดอยู่ที่พื้น (y = 0) กลางผล; ไม้ค้างอยู่ด้านหลัง (z = -1.5)

local Builder = {}

local C = {
	WOOD = Color3.fromRGB(196, 146, 92),
	WOOD_DARK = Color3.fromRGB(172, 122, 74),
	VINE = Color3.fromRGB(86, 150, 56),
	VINE_DARK = Color3.fromRGB(58, 112, 42),
	LEAF_A = Color3.fromRGB(60, 148, 54),
	LEAF_B = Color3.fromRGB(52, 132, 50),
	ORANGE = Color3.fromRGB(255, 124, 22),
	ORANGE_RIB = Color3.fromRGB(238, 102, 14),
	STEM = Color3.fromRGB(96, 116, 48),
	GLOW = Color3.fromRGB(255, 208, 70),
	FLOWER = Color3.fromRGB(255, 204, 48),
	FLOWER_CORE = Color3.fromRGB(255, 150, 30),
	BABY = Color3.fromRGB(116, 164, 62),
}
Builder.Colors = C

local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder

local function part(parent, name, shape, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == BALL then
		-- ทรงรี: ใช้กล่อง + SpecialMesh Sphere (Shape Ball จะเป็นทรงกลมขนาดเท่ากันทุกแกน)
		p.Shape = BLOCK
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

-- ทรงกระบอกต่อจุด a -> b (แกนยาวของ Cylinder คือ X)
local function seg(parent, name, a, b, radius, color)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.pi / 2, 0)
	return part(parent, name, CYL, Vector3.new(len, radius * 2, radius * 2), cf, color)
end

-- ใบฟักทอง: 3 แฉกแบนๆ กางออกจากจุดยึด (outDir = ทิศที่ใบชี้ออก)
local function leaf(parent, attach, outDir, scale, color)
	local base = CFrame.lookAt(attach, attach + outDir.Unit * 1 + Vector3.new(0, 0.28, 0))
	-- ม้วนตามแกนใบให้ผิวบนหันไปทางหน้า (+Z) ใบไม้ค้างหันออกมาให้เห็น ไม่นอนราบจนมองข้างเป็นเส้น
	local roll = base * CFrame.Angles(0, 0, 0.75)
	if roll.UpVector.Z < (base * CFrame.Angles(0, 0, -0.75)).UpVector.Z then roll = base * CFrame.Angles(0, 0, -0.75) end
	base = roll
	for i, yaw in ipairs({ 0, math.rad(40), math.rad(-40) }) do
		local len = (i == 1 and 1.6 or 1.3) * scale
		local wid = (i == 1 and 1.3 or 1.05) * scale
		part(parent, "Leaf", BALL, Vector3.new(wid, 0.07, len),
			base * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -len * 0.5), color)
	end
end

local function flower(parent, pos, dir, s)
	s = s or 1
	local tip = pos + dir.Unit * 0.5 * s
	seg(parent, "FlowerTube", pos, tip, 0.13 * s, C.FLOWER)
	part(parent, "FlowerPetals", BALL, Vector3.new(0.8 * s, 0.12 * s, 0.8 * s), CFrame.lookAt(tip, tip + dir.Unit) * CFrame.Angles(math.pi / 2, 0, 0), C.FLOWER)
	part(parent, "FlowerCore", BALL, Vector3.new(0.26 * s, 0.26 * s, 0.26 * s), CFrame.new(tip + dir.Unit * 0.05 * s), C.FLOWER_CORE)
end

-- สามเหลี่ยมหน้าชี้ขึ้น (แสงในตา/จมูก) ประกอบจากลิ่ม 2 ชิ้น พื้นผิวหันตามเวกเตอร์ normal
local function triangle(parent, name, pos, normal, w, h, depth, color)
	local n = normal.Unit
	local up = Vector3.new(0, 1, 0)
	local right = (-n):Cross(up).Unit -- ขวามือของคนที่มองหน้านี้ตรงๆ
	local up2 = right:Cross(-n).Unit
	local function wedge(centerOffset, flip)
		local zAxis = flip and -right or right
		local xAxis = up2:Cross(zAxis)
		local cf = CFrame.fromMatrix(pos + right * centerOffset, xAxis, up2, zAxis)
		return part(parent, name, Enum.PartType.Wedge, Vector3.new(depth, h, w / 2), cf, color, Enum.Material.Neon)
	end
	wedge(-w / 4, false) -- ครึ่งซ้าย: ขอบตั้งอยู่ด้านขวา (ชิดกลาง)
	wedge(w / 4, true)   -- ครึ่งขวา
end

-- ผลฟักทองฮาโลวีน: center = จุดกลางผล (CFrame หน้าผลหัน +Z) s = สเกล (1 = กว้าง 2.5 studs)
function Builder.Fruit(parent, center, s, withFace)
	local a, b, c = 1.25 * s, 1.02 * s, 1.2 * s
	local pos = center.Position
	part(parent, "PumpkinBody", BALL, Vector3.new(a * 2, b * 2, c * 2), center, C.ORANGE)
	-- ซี่ผล (ด้านข้าง/หลัง ไม่ทับหน้า)
	for i, deg in ipairs({ 62, -62, 112, -112, 180 }) do
		local ang = math.rad(deg) -- มุมจากหน้าผล (+Z)
		local off = center:VectorToWorldSpace(Vector3.new(math.sin(ang), 0, math.cos(ang)) * 0.78 * s)
		local p = pos + off
		part(parent, "PumpkinRib" .. i, BALL, Vector3.new(0.95 * s, 1.95 * s, 1.0 * s), CFrame.lookAt(p, p + off), C.ORANGE_RIB)
	end
	-- ก้านและกลีบรอง
	local top = pos + Vector3.new(0, b * 0.96, 0)
	part(parent, "PumpkinCalyx", BALL, Vector3.new(0.95 * s, 0.16 * s, 0.95 * s), CFrame.new(top), C.VINE_DARK)
	part(parent, "PumpkinStem", CYL, Vector3.new(0.62 * s, 0.34 * s, 0.34 * s), CFrame.new(top + Vector3.new(0.02 * s, 0.28 * s, 0)) * CFrame.Angles(0, 0, math.rad(82)), C.STEM)
	if withFace == false then return end

	-- ใบหน้า: ตำแหน่งบนผิวทรงรี (a,b,c) หันตามเส้นตั้งฉาก
	local function onSurface(x, y)
		local inside = 1 - (x / a) ^ 2 - (y / b) ^ 2
		local z = c * math.sqrt(math.max(inside, 0.04))
		local n = Vector3.new(x / (a * a), y / (b * b), z / (c * c)).Unit
		return pos + Vector3.new(x, y, z) + n * 0.03 * s, n
	end
	local function inFrame(p, n) -- ปรับให้ใบหน้าอยู่ในกรอบของ center (center อาจหมุนได้)
		return center.Position + center:VectorToWorldSpace(p - center.Position), center:VectorToWorldSpace(n)
	end
	local function tri(name, x, y, w, h)
		local p, n = onSurface(x * s, y * s)
		p, n = inFrame(p, n)
		triangle(parent, name, p, n, w * s, h * s, 0.16 * s, C.GLOW)
	end
	tri("EyeLeft", -0.52, 0.30, 0.64, 0.58)
	tri("EyeRight", 0.52, 0.30, 0.64, 0.58)
	tri("Nose", 0, -0.02, 0.32, 0.30)
	-- ปากยิ้มหยัก 7 ช่อง
	for i = 1, 7 do
		local t = (i - 4) / 3
		local x = t * 0.80
		local y = -0.42 + 0.30 * t * t + ((i % 2 == 0) and -0.06 or 0.05)
		local p, n = onSurface(x * s, y * s)
		p, n = inFrame(p, n)
		local up = Vector3.new(0, 1, 0)
		local frame = CFrame.lookAt(p, p + n, up) * CFrame.Angles(0, 0, math.atan(0.72 * t))
		part(parent, "Mouth" .. i, BLOCK, Vector3.new(0.24 * s, ((i % 2 == 0) and 0.36 or 0.26) * s, 0.14 * s), frame, C.GLOW, Enum.Material.Neon)
	end
end

local TRELLIS_Z = -2.6 -- ไม้ค้างอยู่หลังผล (ผลกว้างขึ้นจึงถอยหลังเพิ่ม)
local FRUIT_S = 1.55 -- สเกลผลสุกในแปลง (1 = กว้าง 2.5 studs)

local function trellis(parent, h)
	local z = TRELLIS_Z
	for _, x in ipairs({ -0.85, 0.85 }) do
		part(parent, "TrellisPost", BLOCK, Vector3.new(0.14, h, 0.14), CFrame.new(x, h / 2, z), C.WOOD_DARK, Enum.Material.SmoothPlastic)
	end
	for _, f in ipairs({ 0.26, 0.55, 0.84 }) do
		part(parent, "TrellisSlat", BLOCK, Vector3.new(1.95, 0.1, 0.1), CFrame.new(0, h * f, z + 0.02), C.WOOD, Enum.Material.SmoothPlastic)
	end
end

-- เถาเลื้อยขึ้นไม้ค้าง: จุดไต่ขึ้นสลับหน้า-หลังไม้ค้าง
local WAYPOINTS = {}
local SAMPLES = 36 -- จุดเล็กๆ ตามเถา (ใช้ใบ/ดอกจับจุดหลักด้านล่าง) เถาพันรอบไม้ค้างสลับหน้า-หลัง
local MAIN = { 1, 8, 15, 22, 29, 36 } -- ดัชนีจุดหลัก (ผูกใบ/ดอก) ตรงกับ LEAF_SPOTS / flowers
for i = 1, SAMPLES do
	local t = (i - 1) / (SAMPLES - 1)
	WAYPOINTS[i] = Vector3.new(0.62 * math.sin(t * math.pi * 5), 0.05 + t * 5.95, TRELLIS_Z + 0.26 * math.cos(t * math.pi * 5))
end
local LEAF_SPOTS = { -- { ดัชนีจุดบนเถาที่ผูกใบ, ทิศใบ, สเกล, สี }
	{ 5, Vector3.new(1.0, 0, 0.55), 1.0, "LEAF_A" },
	{ 10, Vector3.new(-1.0, 0, 0.5), 1.05, "LEAF_B" },
	{ 15, Vector3.new(1.0, 0, 0.45), 1.0, "LEAF_A" },
	{ 20, Vector3.new(-1.0, 0, 0.45), 0.95, "LEAF_B" },
	{ 25, Vector3.new(0.9, 0, 0.5), 0.9, "LEAF_A" },
	{ 31, Vector3.new(-0.7, 0, 0.55), 0.8, "LEAF_B" },
}

-- stage 1..5: ความสูงไม้ค้าง / ถึงจุดไต่ที่เท่าไร / มีดอก / มีผลเล็ก / ผลสุก
local STAGES = {
	{ H = 2.4, upTo = 1, flowers = 0 },   -- ต้นอ่อน
	{ H = 3.8, upTo = 12, flowers = 0 },
	{ H = 5.0, upTo = 22, flowers = 0 },
	{ H = 6.2, upTo = 30, flowers = 2, baby = true },
	{ H = 6.2, upTo = 36, flowers = 2, ripe = true },
}

function Builder.Stage(parent, stage)
	local spec = STAGES[stage]
	trellis(parent, spec.H)
	-- เถา
	local last = 1
	for i = 3, spec.upTo, 2 do
		seg(parent, "Vine", WAYPOINTS[last], WAYPOINTS[i], 0.085, C.VINE)
		last = i
	end
	if last < spec.upTo then seg(parent, "Vine", WAYPOINTS[last], WAYPOINTS[spec.upTo], 0.085, C.VINE) end
	if spec.upTo == 1 then -- ต้นอ่อน: ใบเลี้ยง 2 ใบ
		local p = WAYPOINTS[1]
		seg(parent, "Sprout", p, p + Vector3.new(0.05, 0.55, 0), 0.07, C.VINE)
		for _, sgn in ipairs({ -1, 1 }) do
			part(parent, "Cotyledon", BALL, Vector3.new(0.5, 0.06, 0.34), CFrame.new(p + Vector3.new(0.05 + sgn * 0.26, 0.58, 0)) * CFrame.Angles(0, 0, math.rad(sgn * -18)), C.LEAF_A)
		end
	end
	-- ใบ
	for _, spot in ipairs(LEAF_SPOTS) do
		if spot[1] <= spec.upTo and spot[1] >= 2 then
			local attach = WAYPOINTS[spot[1]]
			local out = spot[2]
			local leafPos = attach + out.Unit * 0.35 + Vector3.new(0, 0.05, 0)
			seg(parent, "Petiole", attach, leafPos, 0.045, C.VINE_DARK)
			leaf(parent, leafPos, out, spot[3], C[spot[4]])
		end
	end
	if spec.upTo >= 2 and spec.upTo < 15 then -- ต้นเล็ก: ใบแรกใกล้โคน
		leaf(parent, WAYPOINTS[1] + Vector3.new(0.3, 0.5, 0.1), Vector3.new(1, 0, 0.6), 0.7, C.LEAF_A)
	end
	-- ดอกสีเหลือง
	if spec.flowers >= 1 then flower(parent, WAYPOINTS[13] + Vector3.new(0.1, 0.15, 0.2), Vector3.new(0.5, 0.3, 1), 1) end
	if spec.flowers >= 2 then flower(parent, WAYPOINTS[24] + Vector3.new(-0.1, 0.1, 0.2), Vector3.new(-0.5, 0.35, 1), 0.9) end
	-- ผลเล็กสีเขียว (สเตจ 4) / ผลสุกฮาโลวีน (สเตจ 5) ลูกเดียว วางที่พื้นหน้าไม้ค้าง
	if spec.baby then
		part(parent, "BabyPumpkin", BALL, Vector3.new(0.95, 0.8, 0.95), CFrame.new(0, 0.4, 0), C.BABY)
		part(parent, "BabyStem", CYL, Vector3.new(0.22, 0.12, 0.12), CFrame.new(0, 0.84, 0) * CFrame.Angles(0, 0, math.rad(90)), C.STEM)
		seg(parent, "BabyVine", WAYPOINTS[1], Vector3.new(0, 0.82, -0.05), 0.06, C.VINE)
	end
	if spec.ripe then
		Builder.Fruit(parent, CFrame.new(0, 1.02 * FRUIT_S + 0.03, 0), FRUIT_S, true)
		-- เถาต่อจากโคนไปก้านผล อ้อมด้านหลังผล
		local cy = 1.02 * FRUIT_S + 0.03
		local pts = {
			WAYPOINTS[1],
			Vector3.new(-0.3, 1.2, TRELLIS_Z),
			Vector3.new(-0.2, cy + 1.0 * FRUIT_S, -1.3 * FRUIT_S),
			Vector3.new(0.05, cy + 1.02 * FRUIT_S * 0.96 + 0.3 * FRUIT_S, -0.2 * FRUIT_S),
		}
		for i = 1, #pts - 1 do seg(parent, "FruitVine", pts[i], pts[i + 1], 0.07, C.VINE) end
	end
end

return Builder
