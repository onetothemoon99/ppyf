-- BACKUP of game.ReplicatedStorage.ChickenLooks before the Santa chicken keeps its own feather colour (2026-11-30).
-- Restore: open the script in Studio and replace its whole Source with everything below this header (2 comment lines + 1 blank).

-- ChickenLooks: สีขน + เอฟเฟกต์กลายพันธุ์ของโมเดลไก่ (ReplicatedStorage.ChickenTemplates.Chicken) ใช้ร่วมกัน 2026-10-20
--   ChickenYardClient (ไก่ของตัวเองในลาน) · ChickenShowYard (ไก่บนแท่นลานโชว์ ฝั่งเซิร์ฟ)
--   Paint(model, colorId, mut) · Rainbow(model, t) = เปลี่ยนสีสายรุ้งตามเวลา (เรียกทุกเฟรมฝั่งเครื่องผู้เล่น)
-- 2026-10-21 เคยใช้วงแหวนหิ่งห้อย (tag "FireflyRing") · 2026-10-25 เปลี่ยนเป็นสีตัวตามกลายพันธุ์ + เอฟเฟกต์เฉพาะแบบ (ดู MUT_LOOK / addFx ด้านล่าง)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("ChickenConfig"))

local ChickenLooks = {}

ChickenLooks.FEATHERS = { Body = true, Head = true, Tail = true, Wing = true }
ChickenLooks.RAINBOW = {
	Color3.fromRGB(255, 110, 120), Color3.fromRGB(255, 185, 90), Color3.fromRGB(255, 235, 110),
	Color3.fromRGB(120, 220, 140), Color3.fromRGB(110, 180, 255), Color3.fromRGB(190, 140, 255),
}
local FEATHERS, RAINBOW = ChickenLooks.FEATHERS, ChickenLooks.RAINBOW

-- ล้างเอฟเฟกต์กลายพันธุ์เก่าทั้งตัว (Body/Comb/Tail)
local function clearFx(model)
	for _, x in ipairs(model:GetDescendants()) do
		if x:GetAttribute("MutFx") then x:Destroy() end
	end
end

local CollectionService = game:GetService("CollectionService")

-- ============ หน้าตากลายพันธุ์ (ผู้ใช้ส่งรูปโปสเตอร์ 2026-10-25) ============
-- 2026-11-01 ย้อนการปรับสี 2026-10-31 กลับเป็นสีเดิม (ผู้ใช้สั่ง)
-- ตัว/หัว/หาง = สีกลายพันธุ์ · ปีก = สีขนเดิม (สมุดไก่ 25 ช่องยังแยกสีได้) · เอฟเฟกต์เฉพาะแบบแทนวงหิ่งห้อยเดิม
-- เอฟเฟกต์ = ParticleEmitter + PointLight ติด Attribute MutFx · กราฟิกต่ำ/ต่ำสุด GraphicsQuality ปิดให้เอง · ViewportFrame (การ์ด UI) เห็นแค่สี
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FLAME = "rbxasset://textures/particles/fire_main.dds"
local FLAME_TONGUE = "rbxassetid://80291556366556" -- รูปเปลวไฟทรงหยดน้ำ วาดเอง 2026-11-05 (fire_main จางเป็นหย่อม)
local SMOOTH, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Glass
local MUT_LOOK = {
	-- Glow ไม่มีสีตัว (ผู้ใช้สั่ง 2026-11-05): คงสีขนเดิมทั้งตัว มีแค่ออร่า + ประกายใน addFx
	-- Fire ไม่มีสีตัว (ผู้ใช้ส่งรูป 2026-11-05): คงสีขนเดิมทั้งตัว มีเปลวไฟรอบตัว + เส้นส้มใน addFx
	-- Crystal ไม่มีสีตัว (ผู้ใช้ส่งรูป 2026-11-05): คงสีขนเดิมทั้งตัว มีหงอนคริสตัล + คริสตัลหมุนรอบตัว + เส้นฟ้าใน addFx
	-- Rainbow ไม่มีสีตัว (ผู้ใช้ส่งรูป 2026-11-05): ตัว หัว หาง คงสีขนเดิม หงอนกับปีกไล่สีรุ้ง + วงแหวนรอบตัวใน addFx
	Pumpkin = { Body = Color3.fromRGB(255, 140, 40), Head = Color3.fromRGB(255, 170, 60), Tail = Color3.fromRGB(125, 70, 150) },
}
ChickenLooks.MUT_LOOK = MUT_LOOK

local function seq(...)
	local pts = { ... }
	local keys = {}
	for i = 1, #pts, 2 do table.insert(keys, NumberSequenceKeypoint.new(pts[i], pts[i + 1])) end
	return NumberSequence.new(keys)
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = "MutFx"
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in pairs(props) do e[k] = v end
	e:SetAttribute("MutFx", true)
	e.Parent = parent
	return e
end

local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Name = "MutLight"
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l:SetAttribute("MutFx", true)
	l.Parent = parent
	return l
end

local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, RAINBOW[1]), ColorSequenceKeypoint.new(0.2, RAINBOW[2]), ColorSequenceKeypoint.new(0.4, RAINBOW[3]),
	ColorSequenceKeypoint.new(0.6, RAINBOW[4]), ColorSequenceKeypoint.new(0.8, RAINBOW[5]), ColorSequenceKeypoint.new(1, RAINBOW[6]),
})

-- เส้นออร่ารอบตัว · KeepFx: GraphicsQuality ปิด Highlight ตอนกราฟิกต่ำ เว้นตัวที่ตั้งค่านี้ · ViewportFrame (การ์ด UI) ไม่แสดง Highlight
local function outline(model, color)
	local aura = Instance.new("Highlight")
	aura.Name = "MutAura"
	aura.Adornee = model
	aura.FillTransparency = 1
	aura.OutlineColor = color
	aura.OutlineTransparency = 0
	aura.DepthMode = Enum.HighlightDepthMode.Occluded
	aura:SetAttribute("MutFx", true)
	aura:SetAttribute("KeepFx", true)
	aura.Parent = model
end

-- เปลวไฟลุกจากผิวชิ้นนั้น (ทรงรีตามตัวไก่) ขนาดคูณ scale ของโมเดล (ลูกไก่)
local function flames(part, rate, size, scale)
	-- ZOffset ติดลบ = เปลวดันไปหลังตัวไก่จากมุมกล้อง ไม่ทับหน้า/ตา เห็นไฟล้อมรอบขอบตัว
	emitter(part, { Texture = FLAME_TONGUE, Rate = rate, ZOffset = -0.95 * scale, LightEmission = 0.6, Lifetime = NumberRange.new(0.35, 0.65), Speed = NumberRange.new(0.3, 0.8),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Acceleration = Vector3.new(0, 3, 0), Rotation = NumberRange.new(-14, 14),
		Size = seq(0, size * scale, 0.6, size * 0.75 * scale, 1, 0.04 * scale), Transparency = seq(0, 0.05, 0.7, 0.25, 1, 1),
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 205, 50)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 110, 15)), ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 35, 10)) }) })
end

-- 💎 คริสตัลหมุนรอบตัว (2026-11-05): 6 เม็ดใน Folder MutGems ยึดกับที่ (Anchored) ขยับบนเครื่องผู้เล่นด้วย ChickenLooks.Orbit (เรียกจาก ChickenYardClient)
-- R/H = รัศมี/ความสูงจากกลางตัว · เม็ดคี่มี Trail พาสเทลตามหลัง ดูเป็นวงออร่า · การ์ด UI ลบ MutGems ทิ้ง (กล้องคิดจากขนาดโมเดล)
-- โมเดลเม็ด = เศษเพชร (ขยะตกปลา DiamondShard) ผู้ใช้เลือก 2026-11-05 · S = ความสูงเม็ด (สตั๊ด)
local GEMS = {
	{ S = 0.7, R = 1.3, H = 0.55 },
	{ S = 0.45, R = 1.4, H = -0.15 },
	{ S = 0.6, R = 1.25, H = 0.2 },
	{ S = 0.4, R = 1.35, H = 0.8 },
	{ S = 0.75, R = 1.35, H = -0.3 },
	{ S = 0.5, R = 1.25, H = 0.45 },
}
local function gemCFrame(center, i, t, scale)
	local g = GEMS[i]
	local a = t * 0.7 + (i - 1) * (math.pi * 2 / #GEMS)
	local offset = Vector3.new(math.cos(a) * g.R, 0.4 + g.H + math.sin(t * 1.3 + i) * 0.1, math.sin(a) * g.R)
	return CFrame.new(center + offset * scale) * CFrame.Angles(0.3, t + i, 0)
end

local function addGems(model, body, scale)
	local previews = ReplicatedStorage:FindFirstChild("ItemPreviewModels")
	local source = previews and previews:FindFirstChild("Fish_DiamondShard")
	local template = source and source:FindFirstChildWhichIsA("MeshPart", true)
	if not template then return end
	local folder = Instance.new("Folder")
	folder.Name = "MutGems"
	folder:SetAttribute("MutFx", true)
	for i, g in ipairs(GEMS) do
		local p = template:Clone()
		p.Name = "Gem" .. i
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Massless = true
		p.Size = template.Size * (g.S * scale / template.Size.Y)
		p.CFrame = gemCFrame(body.Position, i, 0, scale)
		if i % 2 == 1 then
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, g.S * 0.4 * scale, 0)
			a0.Parent = p
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -g.S * 0.4 * scale, 0)
			a1.Parent = p
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 1.1
			tr.FaceCamera = true
			tr.LightEmission = 0.7
			tr.Transparency = seq(0, 0.45, 1, 1)
			tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 225, 255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 185, 235)), ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 245, 225)) })
			tr.Parent = p
		end
		p.Parent = folder
	end
	folder.Parent = model
end

-- 🌈 หงอน/ปีกไล่สีรุ้ง + วงแหวนรอบตัว (2026-11-05): รูปวาดเอง · วงแหวนอยู่ใน Folder MutGems การ์ด UI กับไก่ที่อุ้มจึงจัดการเหมือนเม็ดคริสตัล
local RAINBOW_GRADIENT = "rbxassetid://132332762850668"
local RAINBOW_RING = "rbxassetid://109208458449712"
local RAINBOW_TILE_V = 0.55 -- สตั๊ดต่อ 1 รอบสีรุ้ง ให้เห็นครบทุกสีบนปีก/หงอน
local RING_TILT = CFrame.Angles(-0.38, 0, 0) -- วงเอียง แล้วหมุนทิศการเอียงรอบตัวไก่ (ผู้ใช้สั่ง 2026-11-05: วงแหวนหมุนรอบตัว) ด้านสูงจะวนผ่านหน้าช่วงสั้นๆ
local function ringCFrame(body, t, scale)
	return CFrame.new(body.Position + Vector3.new(0, 0.1 * scale, 0)) * CFrame.Angles(0, t * 1.1, 0) * RING_TILT * CFrame.Angles(0, t * 1.6, 0) -- สีวงแหวนวิ่งรอบตัว + ทิศการเอียงหมุนรอบตัว
end

local RAINBOW_HEAD_TILE_V = 1.4 -- หัวใหญ่ ใช้ 1 รอบสีรุ้งต่อหัว ไม่ถี่เกิน · แก้มชมพูอยู่ในลายเดิม จึงแปะ Decal คืน
local RAINBOW_BLUSH = "rbxassetid://105109115427710"
local function rainbowPart(part, scale, tileV)
	if part:IsA("MeshPart") then part.TextureID = "" end
	part.Color = Color3.new(1, 1, 1)
	part.Material = SMOOTH
	part.Transparency = 0
	for _, x in ipairs(part:GetChildren()) do
		if x:IsA("Texture") and x:GetAttribute("ChickenBars") then x:Destroy() end
	end
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }) do
		local t = Instance.new("Texture")
		t.Name = "MutRainbow"
		t.Texture = RAINBOW_GRADIENT
		t.Face = face
		t.StudsPerTileU = 4 * scale
		t.StudsPerTileV = (tileV or RAINBOW_TILE_V) * scale
		t:SetAttribute("MutFx", true)
		t.Parent = part
	end
end

local function addRing(model, body, scale)
	local folder = Instance.new("Folder")
	folder.Name = "MutGems"
	folder:SetAttribute("MutFx", true)
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Massless = true
	ring.Transparency = 1
	ring.Size = Vector3.new(3.2, 0.05, 3.2) * scale
	ring.CFrame = ringCFrame(body, 0, scale)
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local d = Instance.new("Decal")
		d.Texture = RAINBOW_RING
		d.Face = face
		d.Parent = ring
	end
	ring.Parent = folder
	folder.Parent = model
end

local function addFx(model, mut)
	local body = model:FindFirstChild("Body")
	if not body then return end
	if mut == "Glow" then
		-- ประกายดาวขาวฟ้าลอยขึ้นช้าๆ + แสงฟ้าอ่อน
		emitter(body, { Texture = SPARKLE, Rate = 5, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.4, 0.9),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.6, 0), Size = seq(0, 0.35, 0.5, 0.25, 1, 0),
			Transparency = seq(0, 0.1, 1, 1), Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 245, 240)) })
		light(body, Color3.fromRGB(150, 245, 240), 7, 1.2)
		-- เส้นออร่าเขียวรอบตัว (ผู้ใช้ส่งรูป 2026-11-05)
		outline(model, Color3.fromRGB(70, 255, 130))
	elseif mut == "Fire" then
		-- เปลวไฟรอบตัว + เส้นส้ม + แสงส้ม (ผู้ใช้ส่งรูป 2026-11-05 ไฟหนากว่ารูป)
		local scale = model:IsA("Model") and model:GetScale() or 1
		local FLAME_PARTS = { Body = { 22, 0.75 }, Head = { 18, 0.7 }, Wing = { 10, 0.5 }, Tail = { 8, 0.55 }, Comb = { 8, 0.45 } }
		for name, v in pairs(FLAME_PARTS) do
			local p = model:FindFirstChild(name)
			if p then flames(p, v[1], v[2], scale) end
		end
		outline(model, Color3.fromRGB(255, 130, 40))
		light(body, Color3.fromRGB(255, 140, 60), 7, 1) -- ไม่สว่างเกิน กันสีขนเพี้ยน
	elseif mut == "Crystal" then
		-- ประกายแวววับเป็นจุดบนผิว + แสงฟ้า
		emitter(body, { Texture = SPARKLE, Rate = 3, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(0, 0),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rotation = NumberRange.new(0, 360), Size = seq(0, 0, 0.5, 0.5, 1, 0),
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 215, 255)) })
		light(body, Color3.fromRGB(140, 190, 255), 6, 1.1)
		outline(model, Color3.fromRGB(130, 215, 255))
		addGems(model, body, model:IsA("Model") and model:GetScale() or 1)
	elseif mut == "Rainbow" then
		-- ดาวหลากสี + แสงไล่สี (สีแสงเปลี่ยนใน ChickenLooks.Rainbow)
		emitter(body, { Texture = SPARKLE, Rate = 7, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(0.5, 1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.5, 0), Size = seq(0, 0.35, 1, 0),
			Transparency = seq(0, 0.05, 1, 1), Color = RAINBOW_SEQ })
		light(body, RAINBOW[1], 7, 1.3)
		local scale = model:IsA("Model") and model:GetScale() or 1
		for _, name in ipairs({ "Wing", "Comb" }) do
			local p = model:FindFirstChild(name)
			if p then rainbowPart(p, scale) end
		end
		local head = model:FindFirstChild("Head")
		if head then
			rainbowPart(head, scale, RAINBOW_HEAD_TILE_V)
			local blush = Instance.new("Decal")
			blush.Name = "MutBlush"
			blush.Texture = RAINBOW_BLUSH
			blush.Face = Enum.NormalId.Front
			blush:SetAttribute("MutFx", true)
			blush.Parent = head
		end
		outline(model, RAINBOW[1])
		addRing(model, body, scale)
	elseif mut == "Pumpkin" then
		emitter(body, { Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(0.4, 0.8),
			SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0.3, 1, 0), Transparency = seq(0, 0.1, 1, 1),
			Color = ColorSequence.new(Color3.fromRGB(255, 150, 50), Color3.fromRGB(170, 100, 220)) })
		light(body, Color3.fromRGB(255, 150, 60), 6, 1.1)
	elseif mut == "Christmas" then
		-- เกล็ดหิมะร่วงช้าๆ รอบตัว (2026-11-29)
		emitter(body, { Texture = SPARKLE, Rate = 5, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(0.2, 0.5),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -0.7, 0), Size = seq(0, 0.28, 1, 0.12),
			Transparency = seq(0, 0.05, 0.8, 0.2, 1, 1), Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 225, 255)) })
	end
end

-- 🎅 ไก่ซานต้า (2026-11-29): หมวก + ผ้าพันคอจาก ChickenTemplates.SantaOutfit (ตำแหน่งของแต่ละชิ้น = เทียบกับ Body ตอนขนาด 1)
--   ขนตัว/หัวเป็นขาวลายเดิมเสมอ ปีกกับหางแดง ซ่อนหงอน (หมวกแทน) · ชิ้นชุดติด Attribute SantaGear
local SANTA_RED = Color3.fromRGB(214, 44, 56)
local function clearSanta(model)
	for _, x in ipairs(model:GetDescendants()) do
		if x:GetAttribute("SantaGear") then x:Destroy() end
	end
end
local function addSanta(model)
	local body = model:FindFirstChild("Body")
	local templates = ReplicatedStorage:FindFirstChild("ChickenTemplates")
	local outfit = templates and templates:FindFirstChild("SantaOutfit")
	if not body or not outfit then return end
	local scale = model:IsA("Model") and model:GetScale() or 1
	for _, src in ipairs(outfit:GetChildren()) do
		local p = src:Clone()
		p.Size = src.Size * scale
		p.CFrame = body.CFrame * CFrame.new(src.Position * scale) * src.CFrame.Rotation
		p:SetAttribute("SantaGear", true)
		p.Parent = model
	end
end

-- 🦓 ไก่ลาย (2026-11-05): แปะแถบดำโปร่งใสคลุมชิ้นขน (Texture ฉายรอบตัว แถบจึงต่อกันรอบไก่) · ตัวเลขเป็นสตั๊ด จึงคูณขนาดโมเดล (ลูกไก่)
local BAR_FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }
local function clearBars(model)
	for _, x in ipairs(model:GetDescendants()) do
		if x:IsA("Texture") and x:GetAttribute("ChickenBars") then x:Destroy() end
	end
end
local function addBars(part, bars, scale)
	for _, face in ipairs(BAR_FACES) do
		local t = Instance.new("Texture")
		t.Name = "ChickenBars"
		t.Texture = bars.Image
		t.Face = face
		t.StudsPerTileU = bars.U * scale
		t.StudsPerTileV = bars.V * scale
		t.OffsetStudsV = (part.Name == "Head" and bars.HeadOffset or 0) * scale
		t:SetAttribute("ChickenBars", true)
		t.Parent = part
	end
end

function ChickenLooks.Paint(model, colorId, mut)
	local c = Config.Colors[colorId] or Config.Colors.White
	local look = mut and MUT_LOOK[mut] or nil
	local santa = mut == "Christmas"
	local bars = (not santa and c.Bars) or nil
	local whiteCoat = santa or colorId == "White" or not Config.Colors[colorId] or bars ~= nil -- ไก่ลาย = พื้นขาวลายเดิม + แถบดำ
	clearBars(model)
	clearSanta(model)
	local barScale = model:IsA("Model") and model:GetScale() or 1
	-- โมเดลจิบิ (mesh มีลาย): ขนขาว = ใช้ลายเดิม (OrigTexture) · สีอื่น = เอาลายออกใช้สีเรียบ · ส่วนที่เป็นสีกลายพันธุ์ = สีเรียบเสมอ
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and FEATHERS[p.Name] then
			local mutPart = look ~= nil and p.Name ~= "Wing"
			local redPart = santa and (p.Name == "Wing" or p.Name == "Tail")
			local useTexture = whiteCoat and not mutPart and not redPart
			if p:IsA("MeshPart") and p:GetAttribute("OrigTexture") ~= nil then
				p.TextureID = useTexture and p:GetAttribute("OrigTexture") or ""
			end
			if redPart then
				p.Color = SANTA_RED
				p.Material = SMOOTH
				p.Transparency = 0
			elseif mutPart then
				p.Color = look[p.Name] or look.Body
				p.Material = look.Material or SMOOTH
				p.Transparency = look.Alpha or 0
			else
				p.Color = useTexture and Color3.new(1, 1, 1) or (p.Name == "Wing" and c.Wing or c.Main)
				p.Material = SMOOTH
				p.Transparency = 0
				if bars then addBars(p, bars, barScale) end
			end
		end
	end
	-- 💎 หงอนคริสตัล · สายพันธุ์อื่น = หงอนแดงลายเดิม
	local comb = model:FindFirstChild("Comb")
	if comb and comb:IsA("MeshPart") and comb:GetAttribute("OrigTexture") ~= nil then
		local crystal = mut == "Crystal"
		comb.TextureID = crystal and "" or comb:GetAttribute("OrigTexture")
		comb.Color = crystal and Color3.fromRGB(120, 215, 255) or Color3.new(1, 1, 1)
		comb.Material = crystal and GLASS or SMOOTH
		comb.Transparency = santa and 1 or (crystal and 0.12 or 0)
	end
	if santa then addSanta(model) end
	model:SetAttribute("Mut", mut)
	clearFx(model)
	CollectionService:RemoveTag(model, "FireflyRing") -- วงหิ่งห้อยเดิม (ก่อน 2026-10-25) เลิกใช้
	addFx(model, mut)
end

-- สายรุ้ง: เลื่อนสีบนหงอน/ปีก หมุนวงแหวน เส้นและแสงไล่สีตามเวลา t (วินาที) · ไกลกล้องไม่ขยับ
local function hue(k)
	k = k % #RAINBOW
	local i = math.floor(k)
	return RAINBOW[i + 1]:Lerp(RAINBOW[(i + 1) % #RAINBOW + 1], k - i)
end
local RAINBOW_RANGE = 60 -- เท่า ChickenLooks.FX_RANGE (2026-11-07 เดิม 90)
function ChickenLooks.Rainbow(model, t)
	local base = t * 0.8
	local body = model:FindFirstChild("Body")
	if not body then return end
	local l = body:FindFirstChild("MutLight")
	if l then l.Color = hue(base + 2) end
	local aura = model:FindFirstChild("MutAura")
	if aura then aura.OutlineColor = hue(base) end
	local cam = workspace.CurrentCamera -- หมุนทุกระดับกราฟิก (ผู้ใช้สั่ง 2026-11-06)
	if cam and (cam.CFrame.Position - body.Position).Magnitude > RAINBOW_RANGE then return end
	local scale = model:IsA("Model") and model:GetScale() or 1
	for _, name in ipairs({ "Wing", "Comb", "Head" }) do
		local p = model:FindFirstChild(name)
		if p then
			for _, x in ipairs(p:GetChildren()) do
				if x:IsA("Texture") and x.Name == "MutRainbow" then x.OffsetStudsV = (t * 0.25 * scale) % x.StudsPerTileV end
			end
		end
	end
	local folder = model:FindFirstChild("MutGems")
	local ring = folder and folder:FindFirstChild("Ring")
	if ring and ring.Anchored then ring.CFrame = ringCFrame(body, t, scale) end
end

-- 💎 หมุนคริสตัลรอบตัว (เรียกบนเครื่องผู้เล่น) · กราฟิกต่ำสุดซ่อนเม็ด · ไกลกล้องไม่ขยับ
local ORBIT_RANGE = 60 -- เท่า ChickenLooks.FX_RANGE (2026-11-07 เดิม 90)
function ChickenLooks.Orbit(model, t)
	local folder = model:FindFirstChild("MutGems")
	local body = model:FindFirstChild("Body")
	if not folder or not body then return end
	local player = game:GetService("Players").LocalPlayer
	local hide = player ~= nil and player:GetAttribute("GraphicsQuality") == "lowest"
	if folder:GetAttribute("Hidden") ~= hide then
		folder:SetAttribute("Hidden", hide)
		for _, p in ipairs(folder:GetChildren()) do
			if p:IsA("BasePart") then p.Transparency = hide and 1 or 0 end
		end
	end
	if hide then return end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - body.Position).Magnitude > ORBIT_RANGE then return end
	local scale = model:IsA("Model") and model:GetScale() or 1
	for i in ipairs(GEMS) do
		local p = folder:FindFirstChild("Gem" .. i)
		if p and p.Anchored then p.CFrame = gemCFrame(body.Position, i, t, scale) end
	end
end

-- 📏 ระยะเห็นเอฟเฟกต์ (ผู้ใช้สั่ง 2026-11-07): Highlight ไม่มีระยะตัด เส้นออร่าไก่บนแท่นโชว์/ในเล้าเลยโผล่จากแปลงไกลๆ
-- ไกลกล้องเกิน FX_RANGE = ปิดของ MutFx (เส้น ประกาย ไฟ แสง) + ซ่อนวงแหวน/คริสตัล (MutGems) บนเครื่องนี้ · ใกล้ = เปิดคืน
-- เปิดคืนเฉพาะตัวที่ปิดเพราะไกล (_FarOff) ตัวที่ GraphicsQuality ปิดไว้ไม่แตะ · เรียกจาก ChickenYardClient
ChickenLooks.FX_RANGE = 60 -- เท่าป้ายชื่อบนแท่นโชว์ (BillboardGui MaxDistance 60)
local function setFar(x, far)
	if far then
		if x.Enabled then
			x:SetAttribute("_FarOff", true)
			x.Enabled = false
		end
	elseif x:GetAttribute("_FarOff") then
		x:SetAttribute("_FarOff", nil)
		x.Enabled = true
	end
end
function ChickenLooks.Cull(model, camPos)
	local body = model:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then return end
	local far = (body.Position - camPos).Magnitude > ChickenLooks.FX_RANGE
	for _, x in ipairs(model:GetDescendants()) do
		if x:GetAttribute("MutFx") and (x:IsA("ParticleEmitter") or x:IsA("Light") or x:IsA("Highlight")) then
			setFar(x, far)
		end
	end
	local gems = model:FindFirstChild("MutGems")
	if gems then
		for _, x in ipairs(gems:GetDescendants()) do
			if x:IsA("BasePart") or x:IsA("Decal") then
				x.LocalTransparencyModifier = far and 1 or 0
			elseif x:IsA("Trail") then
				setFar(x, far)
			end
		end
	end
end

return ChickenLooks
