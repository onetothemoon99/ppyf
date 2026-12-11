-- BACKUP 20261210: game.ServerStorage.ToolVisualHelper before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- ToolVisualHelper: สร้าง Handle ที่ถือโมเดลพืชจริง แทนก้อนสี่เหลี่ยม

local ToolVisualHelper = {}

function ToolVisualHelper.BuildHandle(sourceModel, scaleFactor)
	scaleFactor = scaleFactor or 0.35

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.5, 0.5, 0.5)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true

	local visual = sourceModel:Clone()
	visual.Parent = handle

	-- ย่อขนาดเอง (แทน Model:ScaleTo() ที่ไม่ย่อขนาดจริงกับบางโมเดล ขึ้นอยู่กับโครงสร้างภายใน)
	-- ใช้ "ฐานล่างสุดกึ่งกลาง" ของโมเดลเป็นจุดอ้างอิง (แทนจุด pivot เดิม) เพื่อให้จุดที่ถือ (มือ)
	-- ตรงกับโคนก้าน/ฐานโมเดลพอดี ไม่ใช่กึ่งกลางลำต้นซึ่งทำให้ดูลอยเยื้องออกมา
	local boundsCFrame, boundsSize = visual:GetBoundingBox()
	local origin = boundsCFrame * CFrame.new(0, -boundsSize.Y / 2, 0)

	for _, part in ipairs(visual:GetDescendants()) do
		if part:IsA("BasePart") then
			local relative = origin:ToObjectSpace(part.CFrame)
			local scaledRelative = CFrame.new(relative.Position * scaleFactor) * (relative - relative.Position)
			part.Size = part.Size * scaleFactor
			part.CFrame = origin * scaledRelative
		end
	end

	-- ย้ายทั้งโมเดล (แบบแข็งเกร็งเป็นก้อนเดียว) ให้จุดฐานที่คำนวณไว้ไปอยู่ตรงตำแหน่ง handle พอดี
	local moveDelta = handle.CFrame * origin:Inverse()
	for _, part in ipairs(visual:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CFrame = moveDelta * part.CFrame
		end
	end

	for _, part in ipairs(visual:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false  -- สำคัญมาก: ต้องปลดล็อกก่อนเอาไปถือ
			part.CanCollide = false
			part.Massless = true

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end

	return handle
end

-- ออร่าตอนถือผลผลิต: ละอองแสงลอยขึ้นแล้วจางหาย ชุดเดียวกับออร่าหางจิ้งจอก (TailAura) และออร่าต้นในแปลง (CropAura)
-- เดิมใช้ Sparkles + PointLight รัศมี 6 ซึ่งฟุ้งจ้าบังของที่ถืออยู่
-- dim = ตัวคูณลดแสงของที่ถือ (ปกติ 1; ฟักทอง 0.5 ผู้เล่นบอกสว่างเกินไป) ลดรัศมีไฟ ความสว่างไฟ และความสว่างละออง
function ToolVisualHelper.AttachAura(handle, colorA, colorB, withLight, withGlow, dim)
	dim = dim or 1
	-- จุดปล่อยละอองต้องครอบตัวโมเดลผลไม้ ไม่ใช่ตัว handle (กล่อง 0.5 ซ่อนอยู่ในโมเดล) ไม่งั้นละอองจะโดนผลไม้บังจนไม่เห็น
	local source = handle
	local visual = handle:FindFirstChildWhichIsA("Model")
	if visual then
		local boundsCFrame, boundsSize = visual:GetBoundingBox()
		local emitterPart = Instance.new("Part")
		emitterPart.Name = "AuraEmitter"
		emitterPart.Size = boundsSize
		emitterPart.CFrame = boundsCFrame
		emitterPart.Transparency = 1
		emitterPart.CanCollide = false
		emitterPart.CanQuery = false
		emitterPart.CanTouch = false
		emitterPart.CastShadow = false
		emitterPart.Massless = true
		emitterPart.Parent = handle

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = emitterPart
		weld.Parent = emitterPart

		source = emitterPart
	end

	local aura = Instance.new("ParticleEmitter")
	aura.Name = "HeldAura"
	aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	aura.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, colorA),
		ColorSequenceKeypoint.new(1, colorB or colorA),
	})
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.4, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	aura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.3, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	aura.Lifetime = NumberRange.new(0.7, 1.2)
	aura.Rate = 6
	aura.Speed = NumberRange.new(0.15, 0.4)
	aura.Acceleration = Vector3.new(0, 0.6, 0)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.LightEmission = 1
	aura.LightInfluence = 0
	aura.Brightness = (require(game:GetService("ReplicatedStorage"):WaitForChild("CropAuraConfig")).ParticleBrightness or 1) * dim -- หรี่ตามต้นในแปลง (2026-10-09)
	aura.Shape = Enum.ParticleEmitterShape.Box
	aura.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	aura.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	aura.Parent = source
	-- ผู้เล่นที่ตั้งกราฟิกต่ำสุด ปิดละออง/ไฟนวลของที่ถือบนเครื่องตัวเอง (CropAura หาจาก tag นี้)
	local heldFxTag = require(game:GetService("ReplicatedStorage"):WaitForChild("CropAuraConfig")).HeldFxTag or "HeldAuraFx"
	game:GetService("CollectionService"):AddTag(aura, heldFxTag)

	-- ดาว 4-5: เรืองแสงทั้งลูกตอนถือ เหมือนตอนอยู่ในแปลง
	-- 2026-11-07 ไม่สร้าง Highlight ที่นี่แล้ว: ของในกระเป๋าทุกคนส่งไปทุกเครื่อง Highlight เลยเกินโควตา 255 ของ Roblox
	-- (ปิดอยู่ก็กินโควตา) ออร่าที่สร้างทีหลัง เช่น ไก่บนแท่นโชว์ จึงไม่แสดง → ติด tag + สีไว้ที่ handle
	-- แล้ว CropAura ฝั่งผู้เล่นสร้าง Highlight เฉพาะตอนถืออยู่ในมือ ลบทิ้งตอนเก็บเข้ากระเป๋า
	if withGlow then
		local CropAuraConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("CropAuraConfig"))
		handle:SetAttribute("HeldGlowA", colorA)
		handle:SetAttribute("HeldGlowB", colorB or colorA)
		game:GetService("CollectionService"):AddTag(handle, CropAuraConfig.HeldGlowSourceTag or "HeldGlowSource")
	end

	-- ดาวสูงมีไฟนวลเบาๆ เหมือน TailAuraLight ที่หาง (ดาวต่ำเอาแค่ละอองพอ)
	if withLight then
		local light = Instance.new("PointLight")
		light.Color = colorA
		light.Range = 5 * dim
		light.Brightness = (require(game:GetService("ReplicatedStorage"):WaitForChild("CropAuraConfig")).LightBrightness or 0.9) * dim -- เท่าต้นในแปลง
		light.Shadows = false
		light.Parent = handle
		game:GetService("CollectionService"):AddTag(light, heldFxTag)
	end
end

-- สร้างกล่องแบนสี่เหลี่ยม สีตามชนิดพืช พร้อม emoji ติดหน้า-หลัง (ใช้ก่อนมีรูปจริง)
function ToolVisualHelper.BuildColorBox(color, emojiText)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1, 0.25)
	handle.Color = color
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true

	local corner = Instance.new("SpecialMesh")
	corner.MeshType = Enum.MeshType.Brick
	corner.Parent = handle

	for _, faceName in ipairs({ "Front", "Back" }) do
		local surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Face = Enum.NormalId[faceName]
		surfaceGui.Parent = handle

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = emojiText
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Parent = surfaceGui
	end

	return handle
end

return ToolVisualHelper