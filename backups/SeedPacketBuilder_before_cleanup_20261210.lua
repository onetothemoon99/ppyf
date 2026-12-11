-- BACKUP 20261210: game.ServerStorage.SeedPacketBuilder before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- SeedPacketBuilder: ซองเมล็ด 3D (ซองกระดาษสีน้ำตาล + ป้าย SEED + ผลไม้ 3D จิ๋วโผล่หน้าซอง) 2026-10-31 ผู้ใช้ขอ
-- ใช้ทั้งตอนถือ (Handle ของ Tool เมล็ด) และรูปในร้าน/กระเป๋า/แถบ 6 ช่อง (ItemPreviewModels "SeedPacket_<ชื่อพืช>")
-- หน้าซองเป็น Decal (SurfaceGui ไม่ขึ้นใน ViewportFrame) รูปต้นฉบับ art/seed_packet/seed_packet_face.png

local SeedPacketBuilder = {}

local FACE_IMAGE = "rbxassetid://134090049487914"
local KRAFT = Color3.fromRGB(205, 158, 98)
local KRAFT_DARK = Color3.fromRGB(150, 105, 58)
local BODY_SIZE = Vector3.new(1, 1.16, 0.16)
local FRUIT_MAX = 0.55 -- ด้านที่ยาวที่สุดของผลไม้ (ช่องหน้าต่างกว้างราว 0.77)
local WINDOW_Y = 0.14 -- กลางช่องหน้าต่างสูงกว่ากลางซอง (ตามรูปหน้าซอง)

local function newPart(name, size, color, cf, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- เอาเฉพาะรูปทรงของผลไม้ (ไม่เอาไฟ/ละออง/สคริปต์ที่ติดมากับ HeldFruit) ย่อให้ด้านยาวสุด = FRUIT_MAX
local function addFruit(source, handle, boost)
	local fruit = source:Clone()
	for _, d in ipairs(fruit:GetDescendants()) do
		if d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Sparkles") or d:IsA("LuaSourceContainer")
			or d:IsA("Sound") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	local model = fruit
	if fruit:IsA("BasePart") then
		model = Instance.new("Model")
		fruit.Parent = model
	end
	model.Name = "Fruit"
	local boxCf, boxSize = model:GetBoundingBox()
	local scale = FRUIT_MAX * (boost or 1) / math.max(boxSize.X, boxSize.Y, boxSize.Z, 0.01)
	local target = handle.CFrame * CFrame.new(0, WINDOW_Y, -(BODY_SIZE.Z / 2 + boxSize.Z * scale * 0.35))
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			local rel = boxCf:ToObjectSpace(part.CFrame)
			part.Size = part.Size * scale
			part.CFrame = target * CFrame.new(rel.Position * scale) * (rel - rel.Position)
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			part.CastShadow = false
			local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
			-- เฉพาะเมชไฟล์ (Scale เทียบขนาดเมชจริง) ทรงกลม/กล่อง Scale เทียบขนาด part อยู่แล้ว คูณซ้ำ = เล็กสองเท่า
			if mesh and mesh.MeshType == Enum.MeshType.FileMesh then mesh.Scale = mesh.Scale * scale end
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
	model.Parent = handle
end

-- fruitSource = Model/Part ผลไม้ (HeldFruit ของพืช) หรือ nil = ซองเปล่า
-- boost = ตัวคูณขนาดผลไม้ (ไม่ใส่ = 1) สำหรับโมเดลที่กล่องครอบใหญ่เกินตัวผล (เช่นฟักทองมีเถา)
-- คืน Part ชื่อ "Handle" (ตัวซอง) ชิ้นอื่นเชื่อม WeldConstraint ไว้แล้ว ไม่ parent ให้เอง
function SeedPacketBuilder.BuildHandle(fruitSource, boost)
	local handle = newPart("Handle", BODY_SIZE, KRAFT, CFrame.new(), nil)
	handle.CanQuery = true -- ค่าเดิมของ Handle เมล็ด (BuildColorBox)
	local face = Instance.new("Decal")
	face.Name = "PacketFace"
	face.Texture = FACE_IMAGE
	face.Face = Enum.NormalId.Front
	face.Parent = handle

	-- หัวซองพับจีบ (แถบสีเข้ม + ฟันเลื่อยด้านบน)
	local topY = BODY_SIZE.Y / 2
	newPart("Crimp", Vector3.new(BODY_SIZE.X, 0.16, 0.1), KRAFT_DARK, CFrame.new(0, topY + 0.08, 0), handle)
	local teeth = 9
	local step = BODY_SIZE.X / teeth
	for i = 1, teeth do
		local x = -BODY_SIZE.X / 2 + step * (i - 0.5)
		newPart("Tooth", Vector3.new(step * 0.72, step * 0.72, 0.1), KRAFT_DARK,
			CFrame.new(x, topY + 0.16, 0) * CFrame.Angles(0, 0, math.rad(45)), handle)
	end
	-- ขอบล่างพับทบ (แถบบางสีเข้มกว่าตัวซองนิดหน่อย)
	newPart("Fold", Vector3.new(BODY_SIZE.X * 0.98, 0.05, BODY_SIZE.Z * 1.1), KRAFT_DARK:Lerp(KRAFT, 0.5), CFrame.new(0, -BODY_SIZE.Y / 2 + 0.02, 0), handle)
	for _, part in ipairs(handle:GetChildren()) do
		if part:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
	if fruitSource then addFruit(fruitSource, handle, boost) end
	return handle
end

-- ผลไม้สวน (ไม่มีโมเดลผลเดี่ยว) = ลูกทรงรีสีสุก + ใบเล็กๆ แบบผลไม้สวนที่ถือ
function SeedPacketBuilder.MakeRoundFruit(size, color, material)
	local model = Instance.new("Model")
	local ball = newPart("Fruit", size, color, CFrame.new(), model)
	ball.Material = material or Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = ball
	local leaf = newPart("Leaf", Vector3.new(size.X * 0.45, size.Y * 0.08, size.Z * 0.25), Color3.fromRGB(90, 160, 60),
		CFrame.new(size.X * 0.15, size.Y * 0.5, 0) * CFrame.Angles(0, 0, math.rad(-20)), model)
	local leafMesh = Instance.new("SpecialMesh")
	leafMesh.MeshType = Enum.MeshType.Sphere
	leafMesh.Parent = leaf
	return model
end

-- โมเดลรูปใน UI (ItemPreview): Model ที่มีซองเป็น PrimaryPart หน้าซองหันหากล้อง (LookVector)
function SeedPacketBuilder.BuildPreviewModel(name, fruitSource, boost)
	local model = Instance.new("Model")
	model.Name = name
	local handle = SeedPacketBuilder.BuildHandle(fruitSource, boost)
	handle.Parent = model
	model.PrimaryPart = handle
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then part.Anchored = true end
	end
	return model
end

return SeedPacketBuilder
