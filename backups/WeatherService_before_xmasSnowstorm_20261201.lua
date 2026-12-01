-- BACKUP 2026-12-01 of ServerScriptService.WeatherService (Script), before showing the rain event as heavy snow during Christmas2026.
-- Restore: paste everything below this header block into WeatherService.Source.
-- ===== original source starts on the next line =====
-- WeatherService: สุ่มสลับฟ้าใส / ฝนตก ทั้งเซิร์ฟเวอร์เหมือนกัน (ค่าต่างๆ ดู ReplicatedStorage.WeatherConfig)
-- ภาพ/เสียงฝนทำฝั่งผู้เล่น (WeatherClient) โบนัสพืชโต/ปลากินอ่านจาก WeatherConfig.IsRaining() ใน PlantingSystem / FishingSystem
-- ทดสอบใน Studio: ตั้ง Attribute "DevRain" ของ workspace = true (ฝนตกทันที) / false (หยุดทันที)

local dprint = require(game:GetService("ReplicatedStorage"):WaitForChild("DevLog")) -- per-action logs: Studio only / DevLog attr (2026-11-21)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("WeatherConfig"))
local harvestNotify = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HarvestNotify")

local rng = Random.new()

local function setWeather(kind, seconds, announce)
	workspace:SetAttribute("Weather", kind)
	workspace:SetAttribute("WeatherEndsAt", os.time() + math.floor(seconds))
	if announce then
		-- ไทย/อังกฤษตามภาษาผู้เล่นแต่ละคน (2026-11-25)
		local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
		for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
			local lang = Localization.GetLanguage(p)
			if kind == "Rain" then
				harvestNotify:FireClient(p, nil, nil, nil, Localization.Pick(lang, "🌧️ ฝนตกแล้ว! พืชโตเร็วขึ้น 25% · ปลากินเร็วขึ้น 20%", "🌧️ It's raining! Crops grow 25% faster · fish bite 20% faster"))
			else
				harvestNotify:FireClient(p, nil, nil, nil, Localization.Pick(lang, "☀️ ฝนหยุดแล้ว ฟ้าใสอีกครั้ง", "☀️ The rain stopped, clear skies again"))
			end
		end
	end
	dprint(string.format("🌦️ Weather: %s %d วินาที", kind, seconds))
end

local function minutes(range) return rng:NextNumber(range[1], range[2]) * 60 end

setWeather("Clear", minutes(Config.CLEAR_MINUTES), false)

if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevRain"):Connect(function()
		local v = workspace:GetAttribute("DevRain")
		if v == true then
			setWeather("Rain", minutes(Config.RAIN_MINUTES), true)
		elseif v == false then
			setWeather("Clear", minutes(Config.CLEAR_MINUTES), true)
		end
		workspace:SetAttribute("DevRain", nil)
	end)
end

while true do
	task.wait(1)
	if os.time() >= (workspace:GetAttribute("WeatherEndsAt") or 0) then
		if Config.IsRaining() then
			setWeather("Clear", minutes(Config.CLEAR_MINUTES), true)
		else
			setWeather("Rain", minutes(Config.RAIN_MINUTES), true)
		end
	end
end
