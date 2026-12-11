-- BACKUP 20261210: game.ServerScriptService.NightLights before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- NightLights: เปิดไฟโคม/ไฟทางเดินตอนกลางคืน ปิดตอนกลางวัน ตาม Lighting.ClockTime (DayCycle เป็นคนหมุนเวลา)
-- ชิ้นส่วนที่เป็นแก้วไฟ ติด tag "NightLight" ไว้ (มี PointLight อยู่ข้างใน)

local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local ON_AT = 18.2 -- เริ่มมืด (ช่วงพระอาทิตย์ตก)
local OFF_AT = 6.3 -- เช้าสว่างแล้ว

local ON_COLOR = Color3.fromRGB(255, 196, 110)
local OFF_COLOR = Color3.fromRGB(210, 190, 150)

local function isNight()
	local t = Lighting.ClockTime
	return t >= ON_AT or t < OFF_AT
end

local lightDefaults = {}

local function apply(glass, on)
	glass.Material = on and Enum.Material.Neon or Enum.Material.Glass
	glass.Color = on and ON_COLOR or OFF_COLOR
	glass.Transparency = on and 0 or 0.35
	for _, light in ipairs(glass:GetChildren()) do
		if light:IsA("Light") then
			if not light:GetAttribute("NightLightBaseBrightness") then
				light:SetAttribute("NightLightBaseBrightness", light.Brightness)
			end
			if not light:GetAttribute("NightLightBaseRange") then
				light:SetAttribute("NightLightBaseRange", light.Range)
			end
			if not lightDefaults[light] then
				lightDefaults[light] = {
					Brightness = light:GetAttribute("NightLightBaseBrightness"),
					Range = light:GetAttribute("NightLightBaseRange"),
				}
			end
			local defaults = lightDefaults[light]
			light.Enabled = on
			light.Brightness = on and defaults.Brightness * 2 or defaults.Brightness
			light.Range = on and defaults.Range * 1.5 or defaults.Range
		end
	end
end

local state = nil
local function refresh(force)
	local on = isNight()
	if on == state and not force then return end
	state = on
	for _, glass in ipairs(CollectionService:GetTagged("NightLight")) do
		apply(glass, on)
	end
end

CollectionService:GetInstanceAddedSignal("NightLight"):Connect(function(glass)
	apply(glass, state == true)
end)

refresh(true)
while true do
	task.wait(2)
	refresh(false)
end
