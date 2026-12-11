-- BACKUP 20261210: game.ServerScriptService.DayCycle before 'rewrite' (place 102328261836626 / universe 10781483581).
-- Third-party version (@Shyfoox), already trimmed on 2026-12-10. Full original with night: backups/DayCycle_before_cleanup_20261210.lua
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
--// Day/Night Cycle, @Shyfoox (สคริปต์ฟรีจากภายนอก ตรวจแล้วไม่มีโค้ดอันตราย)
--// 2026-12-10 ย้ายจาก Workspace มา ServerScriptService + ตัดส่วนที่ไม่ถูกรัน (เย็น/กลางคืน/รุ่งเช้า และลูปวนครบวัน) · เกมมีแต่กลางวัน
--// backup ตัวเต็มก่อนตัด: backups/DayCycle_before_cleanup_20261210.lua (อยากได้กลางคืนคืน = ใช้ไฟล์นั้น)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local FadeTime = 24 -- เวลาเปลี่ยนแสง (วินาที) เดิมคำนวณ math.max(1, DayTime * 0.03) โดย DayTime = 800
local NormalAmbient = Color3.fromRGB(140, 140, 140)

--// Find or create effects
local Atmosphere = Lighting:FindFirstChild("Atmosphere") or Instance.new("Atmosphere")
Atmosphere.Parent = Lighting

local Bloom = Lighting:FindFirstChild("Bloom") or Instance.new("BloomEffect")
Bloom.Name = "Bloom"
Bloom.Parent = Lighting

local SunRays = Lighting:FindFirstChild("SunRays") or Instance.new("SunRaysEffect")
SunRays.Name = "SunRays"
SunRays.Parent = Lighting

local ColorCorrection = Lighting:FindFirstChild("ColorCorrection") or Instance.new("ColorCorrectionEffect")
ColorCorrection.Name = "ColorCorrection"
ColorCorrection.Parent = Lighting

--// Starting lighting
Lighting.ClockTime = 7

local function tween(obj, time, info)
	local newTween = TweenService:Create(
		obj,
		TweenInfo.new(time, Enum.EasingStyle.Linear),
		info
	)

	newTween:Play()
	return newTween
end

local function makeDay()
	tween(Lighting, FadeTime, {
		Ambient = NormalAmbient,
		OutdoorAmbient = NormalAmbient,
		Brightness = 2.4,
		ExposureCompensation = 0.05,
		-- 2026-10-18 ผู้ใช้แจ้งสีผิวตัวละครเปลี่ยน: แสงที่ตกกระทบตัวเป็นสีขาวกลาง (เดิม Top 255,245,230 / Bottom 255,250,240 อุ่นนิดๆ)
		ColorShift_Top = Color3.fromRGB(255, 255, 255),
		ColorShift_Bottom = Color3.fromRGB(255, 255, 255),
		ShadowSoftness = 0.3
	})

	tween(Atmosphere, FadeTime, {
		Color = Color3.fromRGB(220, 235, 255),
		Decay = Color3.fromRGB(120, 170, 255),
		Density = 0.22,
		Haze = 1.15,
		Glare = 0.2
	})

	tween(Bloom, FadeTime, {
		Intensity = 0.12,
		Size = 38,
		Threshold = 1
	})

	tween(SunRays, FadeTime, {
		Intensity = 0.08,
		Spread = 0.9
	})

	tween(ColorCorrection, FadeTime, {
		Brightness = 0,
		Contrast = 0, -- เดิม 0.07 · 2026-10-18 ไม่เร่งความสด/คอนทราสต์ทั้งจอ (ทำให้สีผิวดูส้มกว่าอวาตาร์จริง)
		Saturation = 0, -- เดิม 0.1
		TintColor = Color3.fromRGB(255, 255, 255)
	})
end

-- 2026-10-03: เกมมีแต่กลางวัน (ผู้เล่นสั่ง) ไม่มีเย็น/กลางคืน/รุ่งเช้า ดวงอาทิตย์ไล่ไป-กลับช้าๆ ระหว่าง 9 โมงถึงบ่าย 3
-- ช่วงนี้อยู่ในเวลากลางวันของไฟโคม (NightLights) / เสียงกลางคืน (AmbientSounds) / หิ่งห้อย (AmbientCritters) ทั้งหมด
local DAY_ONLY_SWING_TIME = 600 -- วินาทีต่อหนึ่งขา (9 -> 15 หรือ 15 -> 9)
makeDay()
Lighting.ClockTime = 9
while true do
	tween(Lighting, DAY_ONLY_SWING_TIME, { ClockTime = 15 })
	task.wait(DAY_ONLY_SWING_TIME)
	tween(Lighting, DAY_ONLY_SWING_TIME, { ClockTime = 9 })
	task.wait(DAY_ONLY_SWING_TIME)
end

