-- BACKUP SnowLeopardFx before snow leopard -> polar bear rename 2026-11-28
-- Studio path: game.StarterPlayer.StarterPlayerScripts.SnowLeopardFx (LocalScript)
-- Restore: paste everything below this header into that script's Source (replace all).
-- SnowLeopardFx: เอฟเฟกต์เสือดาวหิมะ (2026-11-27, แผน SNOW_LEOPARD_PET.md) ทำฝั่งผู้เล่นล้วน
--   1) หิมะ + ดาวพาสเทลลอยรอบตัว: เปิด ParticleEmitter SnowAura / StarAura (อยู่ใน AuraAttachment ของ template) ตอนอยู่ใกล้กล้อง
--   2) ปลูกต้นใหม่ (Attribute PlantedFx = "พืช;x,y,z;เวลาเซิร์ฟ" จาก Abilities.Planter): ละอองน้ำ + ละอองม่วง + โน้ตดนตรีจากปากบัว (CanSpout)
--      และรอยเท้าน้ำแข็งเรืองแสงบนแปลง จางหายใน 3 วิ (= แปลงนี้โตเร็วขึ้น 10%)
--   ผลผลิตบนมือซ้ายทำฝั่งเซิร์ฟเวอร์ (Abilities.Planter holdCrop) ไม่ใช่ที่นี่
-- กราฟิก FxOff / โหมดถ่ายภาพซ่อนสัตว์ = ปิด · ไกลกล้องเกิน MAX_DISTANCE ไม่วาด

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local GraphicsConfig = require(ReplicatedStorage:WaitForChild("GraphicsConfig"))

local player = Players.LocalPlayer

local MAX_DISTANCE = 120
local FX_MAX_AGE = 3      -- PlantedFx เก่ากว่านี้ (เพิ่งเข้าเกม/เน็ตช้า) ไม่ต้องเล่น
local PRINT_TIME = 3      -- รอยเท้าอยู่กี่วิ
local PAW = "rbxassetid://84809451380488"
local ICE = Color3.fromRGB(150, 215, 255)

local pets = {} -- [model] = { aura = {emitters}, spout = {name = emitter}, conn, on }

local function hidden()
	return player:GetAttribute("PhotoHidePets") == true
		or GraphicsConfig.Get(player:GetAttribute(GraphicsConfig.ATTRIBUTE)).FxOff == true
end

-- ============ 2) ตอนปลูก ============
local function footprints(pos, facing)
	local holder = Instance.new("Part")
	holder.Name = "SnowLeopardPrints"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1.4, 0.05, 1.4)
	holder.CFrame = CFrame.lookAt(pos, pos + facing) * CFrame.new(0, 0.08, 0)
	holder.Parent = workspace
	Debris:AddItem(holder, PRINT_TIME + 0.5)
	-- 2 รอยเท้าเหลื่อมกันเหมือนเดินผ่าน (Decal บนแผ่นใส ตัวแผ่นหมุนตามทิศที่สัตว์หัน)
	for i, off in ipairs({ Vector3.new(-0.3, 0, 0.25), Vector3.new(0.3, 0, -0.25) }) do
		local pad = Instance.new("Part")
		pad.Anchored = true
		pad.CanCollide = false
		pad.CanQuery = false
		pad.CanTouch = false
		pad.CastShadow = false
		pad.Transparency = 1
		pad.Size = Vector3.new(0.55, 0.05, 0.55)
		pad.CFrame = holder.CFrame * CFrame.new(off)
		pad.Parent = holder
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Texture = PAW
		d.Color3 = ICE
		d.Transparency = 1
		d.Parent = pad
		task.delay((i - 1) * 0.15, function()
			if not d.Parent then return end
			TweenService:Create(d, TweenInfo.new(0.2), { Transparency = 0.15 }):Play()
			task.delay(PRINT_TIME - 1, function()
				if d.Parent then TweenService:Create(d, TweenInfo.new(1), { Transparency = 1 }):Play() end
			end)
		end)
	end
	local glint = Instance.new("ParticleEmitter")
	glint.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glint.Color = ColorSequence.new(Color3.fromRGB(230, 248, 255), ICE)
	glint.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0) })
	glint.Transparency = NumberSequence.new(0.1, 1)
	glint.Lifetime = NumberRange.new(0.5, 0.9)
	glint.Speed = NumberRange.new(0.3, 0.8)
	glint.SpreadAngle = Vector2.new(60, 60)
	glint.EmissionDirection = Enum.NormalId.Top
	glint.LightEmission = 1
	glint.LightInfluence = 0
	glint.Rate = 0
	glint.Parent = holder
	glint:Emit(8)
end

local function onPlanted(model, rec)
	local value = model:GetAttribute("PlantedFx")
	if type(value) ~= "string" or hidden() then return end
	local _, x, y, z, startAt = value:match("^([^;]*);([%-%d%.]+),([%-%d%.]+),([%-%d%.]+);([%d%.]+)$")
	if not x then return end
	if workspace:GetServerTimeNow() - tonumber(startAt) > FX_MAX_AGE then return end
	local pos = Vector3.new(tonumber(x), tonumber(y), tonumber(z))
	if (pos - workspace.CurrentCamera.CFrame.Position).Magnitude > MAX_DISTANCE then return end
	if rec.spout.WaterSpray then rec.spout.WaterSpray:Emit(14) end
	if rec.spout.MagicMotes then rec.spout.MagicMotes:Emit(10) end
	if rec.spout.Notes then rec.spout.Notes:Emit(3) end
	local look = model:GetPivot().LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	footprints(pos, flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1))
end

-- ============ ลงทะเบียนสัตว์ ============
local function setAura(rec, on)
	if rec.on == on then return end
	rec.on = on
	for _, e in ipairs(rec.aura) do e.Enabled = on end
end

local function add(model)
	if pets[model] or not model:GetAttribute("PetId") or not model:GetAttribute("SnowLeopardFx") then return end
	local rec = { aura = {}, spout = {}, on = nil }
	for _, name in ipairs({ "SnowAura", "StarAura" }) do
		local e = model:FindFirstChild(name, true)
		if e then table.insert(rec.aura, e) end
	end
	local spout = model:FindFirstChild("CanSpout", true)
	if spout then
		for _, e in ipairs(spout:GetChildren()) do
			if e:IsA("ParticleEmitter") then rec.spout[e.Name] = e end
		end
	end
	setAura(rec, false)
	rec.conn = model:GetAttributeChangedSignal("PlantedFx"):Connect(function() onPlanted(model, rec) end)
	pets[model] = rec
end

local function remove(model)
	local rec = pets[model]
	if not rec then return end
	if rec.conn then rec.conn:Disconnect() end
	pets[model] = nil
end

-- สัตว์ = Model ลูกตรงของ workspace (PetController.Spawn) Attribute ตามมาทีหลังได้ เลยรอสักครู่
local function consider(obj)
	if obj:IsA("Model") then
		task.delay(0.5, function()
			if obj.Parent == workspace then add(obj) end
		end)
	end
end
for _, obj in ipairs(workspace:GetChildren()) do consider(obj) end
workspace.ChildAdded:Connect(consider)
workspace.ChildRemoved:Connect(remove)

-- ============ 1) หิมะรอบตัว เปิดเฉพาะตอนใกล้กล้อง (เช็กทุก 0.5 วิ) ============
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then return end
	acc = 0
	local camPos = workspace.CurrentCamera.CFrame.Position
	local isHidden = hidden()
	for model, rec in pairs(pets) do
		if not model.Parent then
			remove(model)
		else
			setAura(rec, not isHidden and (model:GetPivot().Position - camPos).Magnitude < MAX_DISTANCE)
		end
	end
end)
