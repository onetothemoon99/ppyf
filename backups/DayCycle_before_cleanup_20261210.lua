-- BACKUP 20261210: game.Workspace.DayCycle before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
--// Day/Night Cycle, @Shyfoox
--// Put this script in ServerScriptService

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

--// Easy settings
local DayTime = 800
local NightTime = DayTime / 2

local DuskTime = DayTime * 0.15
local DawnTime = DayTime * 0.15
local FadeTime = math.max(1, DayTime * 0.03)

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

local function makeDusk()
	tween(Lighting, FadeTime, {
		Ambient = NormalAmbient,
		OutdoorAmbient = NormalAmbient,
		Brightness = 2,
		ExposureCompensation = 0,
		ColorShift_Top = Color3.fromRGB(255, 190, 125),
		ColorShift_Bottom = Color3.fromRGB(255, 135, 90)
	})

	tween(Atmosphere, FadeTime, {
		Color = Color3.fromRGB(255, 180, 140),
		Decay = Color3.fromRGB(255, 130, 95),
		Density = 0.3,
		Haze = 2,
		Glare = 0.35
	})

	tween(Bloom, FadeTime, {
		Intensity = 0.15,
		Size = 45,
		Threshold = 0.95
	})

	tween(SunRays, FadeTime, {
		Intensity = 0.12,
		Spread = 0.9
	})

	tween(ColorCorrection, FadeTime, {
		Brightness = 0,
		Contrast = 0.1,
		Saturation = 0.18
	})
end

local function makeNight()
	tween(Lighting, FadeTime, {
		Ambient = NormalAmbient,
		OutdoorAmbient = NormalAmbient,
		Brightness = 1.35,
		ExposureCompensation = -0.15,
		ColorShift_Top = Color3.fromRGB(55, 75, 135),
		ColorShift_Bottom = Color3.fromRGB(25, 35, 75)
	})

	tween(Atmosphere, FadeTime, {
		Color = Color3.fromRGB(75, 95, 150),
		Decay = Color3.fromRGB(25, 35, 65),
		Density = 0.5,
		Haze = 3.2,
		Glare = 0
	})

	tween(Bloom, FadeTime, {
		Intensity = 0.08,
		Size = 34,
		Threshold = 1.1
	})

	tween(SunRays, FadeTime, {
		Intensity = 0.02,
		Spread = 1
	})

	tween(ColorCorrection, FadeTime, {
		Brightness = -0.02,
		Contrast = 0.1,
		Saturation = -0.05
	})
end

local function makeDawn()
	tween(Lighting, FadeTime, {
		Ambient = NormalAmbient,
		OutdoorAmbient = NormalAmbient,
		Brightness = 1.8,
		ExposureCompensation = 0,
		ColorShift_Top = Color3.fromRGB(255, 200, 150),
		ColorShift_Bottom = Color3.fromRGB(255, 160, 120)
	})

	tween(Atmosphere, FadeTime, {
		Color = Color3.fromRGB(255, 205, 170),
		Decay = Color3.fromRGB(255, 150, 110),
		Density = 0.32,
		Haze = 2.2,
		Glare = 0.25
	})

	tween(Bloom, FadeTime, {
		Intensity = 0.13,
		Size = 42,
		Threshold = 1
	})

	tween(SunRays, FadeTime, {
		Intensity = 0.1,
		Spread = 0.95
	})

	tween(ColorCorrection, FadeTime, {
		Brightness = 0,
		Contrast = 0.09,
		Saturation = 0.15
	})
end

-- กลางคืนต้องเดิน 19 -> 24 -> 5 (ผ่านเที่ยงคืน) แต่ tween ClockTime ตรงๆ จาก 19 ไป 5 จะย้อนกลับผ่านกลางวัน
-- และ ClockTime รับค่าเกิน 24 ไม่ได้ เลย tween ตัวเลขแยก (19 -> 29) แล้วเอาไป mod 24 เอง
local nightClock = Instance.new("NumberValue")
nightClock.Changed:Connect(function(v)
	Lighting.ClockTime = v % 24
end)

-- 2026-10-03: เกมมีแต่กลางวัน (ผู้เล่นสั่ง) ไม่มีเย็น/กลางคืน/รุ่งเช้า ดวงอาทิตย์ไล่ไป-กลับช้าๆ ระหว่าง 9 โมงถึงบ่าย 3
-- ช่วงนี้อยู่ในเวลากลางวันของไฟโคม (NightLights) / เสียงกลางคืน (AmbientSounds) / หิ่งห้อย (AmbientCritters) ทั้งหมด
-- ลูปเดิม (วนครบวัน-เย็น-คืน-รุ่งเช้า) ยังอยู่ด้านล่างแต่ไม่ถูกรัน: ถ้าจะให้มีกลางคืนกลับมา ลบบล็อกนี้ทิ้ง
local DAY_ONLY_SWING_TIME = 600 -- วินาทีต่อหนึ่งขา (9 -> 15 หรือ 15 -> 9)
makeDay()
Lighting.ClockTime = 9
while true do
	tween(Lighting, DAY_ONLY_SWING_TIME, { ClockTime = 15 })
	task.wait(DAY_ONLY_SWING_TIME)
	tween(Lighting, DAY_ONLY_SWING_TIME, { ClockTime = 9 })
	task.wait(DAY_ONLY_SWING_TIME)
end

while true do
	-- Day
	makeDay()
	tween(Lighting, DayTime, {
		ClockTime = 17
	})
	task.wait(DayTime)

	-- Dusk / sunset
	makeDusk()
	tween(Lighting, DuskTime, {
		ClockTime = 19
	})
	task.wait(DuskTime)

	-- Night
	makeNight()
	nightClock.Value = 19
	tween(nightClock, NightTime, {
		Value = 29
	})
	task.wait(NightTime)

	-- Dawn / sunrise
	makeDawn()
	tween(Lighting, DawnTime, {
		ClockTime = 7
	})
	task.wait(DawnTime)
end