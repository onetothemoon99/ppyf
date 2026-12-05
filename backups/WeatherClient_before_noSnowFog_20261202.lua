-- BACKUP 2026-12-02: game.StarterPlayer.StarterPlayerScripts.WeatherClient (LocalScript) ก่อนตัดหมอกขาว + ฟิลเตอร์สีตอนหิมะตกหนัก
-- คืนค่า: เปิดสคริปต์ WeatherClient ใน Studio แล้ววางทุกบรรทัดด้านล่างเส้นนี้แทน Source เดิม
-- ===== BEGIN SOURCE =====
-- WeatherClient: ภาพ/เสียงฝนตก (เซิร์ฟเวอร์ WeatherService ตั้ง Attribute "Weather" ของ workspace)
--   เม็ดฝนตกรอบกล้อง + ฟ้าหม่น/เมฆครึ้ม (ColorCorrection + Clouds เฉพาะเครื่องเรา) + เสียงฝน + ฟ้าร้องฟ้าแลบเป็นระยะ
--   ป้าย 🌧️ มุมซ้ายบนบอกโบนัสและเวลาที่เหลือ / ทุกอย่างค่อยๆ เฟดเข้า-ออก ไม่เปลี่ยนกะทันหัน
-- 2026-12-01 ช่วงคริสต์มาส (SeasonConfig.IsDecorActive "Christmas2026") ฝน = "หิมะตกหนัก": เกล็ดกลมตกช้าปลิวตามลม + หมอกขาว + เสียงลม ไม่มีฟ้าร้อง (CHRISTMAS_SNOWSTORM.md)
--   เซิร์ฟยังตั้ง Weather = "Rain" เหมือนเดิม โบนัสพืช/ปลา/มิวเทชันไม่เปลี่ยน · สลับโหมดเฉพาะตอนฟ้าใสสนิท (level = 0)
--   Atmosphere ถูก DayCycle / PersonalTimeGui ตั้งด้วย จึงจำค่าที่สคริปต์อื่นตั้งล่าสุดเป็นฐาน แล้วผสมหมอกทับทุกเฟรม หมดหิมะคืนฐานนั้น

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RAIN_SOUND = "rbxassetid://1516791621" -- Rain Effect (Roblox)
local THUNDER_SOUNDS = { "rbxassetid://139319051979882", "rbxassetid://136909414800877" }
local RAIN_VOLUME = 0.35
local FADE_TIME = 4 -- วินาทีที่ใช้เฟดเข้า/ออก

-- ============ หิมะตกหนัก (ช่วงคริสต์มาส) ============
local SeasonConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("SeasonConfig"))
local UserInputService = game:GetService("UserInputService")
local SNOW_SEASON = "Christmas2026"
local WIND_SOUND = "rbxassetid://81404060588532" -- Howling Wind (Sound) Creator Store ฟรี
local WIND_VOLUME = 0.4
local SNOW_SPEED = { 8, 14 }          -- studs/วิ (ฝน 60-75)
local SNOW_WIND = Vector3.new(7, 0, 3) -- ลมพัดเกล็ดไปทางเดียวกัน studs/วิ
local SNOW_MOBILE = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and 0.55 or 1 -- มือถือเกล็ดน้อยลง
local SNOW_FOG = { Density = 0.5, Haze = 2.5, Color = Color3.fromRGB(220, 228, 240) } -- หมอกตอนหิมะเต็มที่
local snowMode = false
local function seasonSnow()
	local ok, on = pcall(SeasonConfig.IsDecorActive, SNOW_SEASON)
	return ok and on == true
end

-- ============ เม็ดฝน: เส้นบางๆ ตกรอบกล้อง (ขยับทีเดียวทั้งชุดด้วย BulkMoveTo) ============
-- (ลอง ParticleEmitter แล้ว เส้นฝนแนวนอน/มองไม่เห็นแล้วแต่มุมกล้อง จึงใช้ชิ้นส่วนบางๆ แทน)
local DROP_COUNT = 380
local DROP_RADIUS = 38     -- ตกในวงรอบกล้อง
local DROP_TOP = 26        -- เกิดสูงกว่ากล้องเท่านี้
local DROP_BOTTOM = -18    -- ตกต่ำกว่ากล้องเท่านี้แล้ววนกลับขึ้นไป
local DROP_SPEED = { 60, 75 }
local DROP_TILT = CFrame.Angles(math.rad(6), 0, math.rad(3)) -- เอียงนิดๆ เหมือนลมพัด
local dropFolder = Instance.new("Folder")
dropFolder.Name = "RainDrops"
dropFolder.Parent = workspace
local drops, dropCFs, speeds = {}, {}, {}
local hidden = CFrame.new(0, -10000, 0)
for i = 1, DROP_COUNT do
	local d = Instance.new("Part")
	d.Name = "Drop"
	d.Anchored = true
	d.CanCollide = false
	d.CanQuery = false
	d.CanTouch = false
	d.CastShadow = false
	d.Material = Enum.Material.SmoothPlastic
	d.Color = Color3.fromRGB(215, 228, 248)
	d.Transparency = 0.3
	d.Size = Vector3.new(0.08, 2.6, 0.08)
	d.CFrame = hidden
	d.Parent = dropFolder
	drops[i] = d
	dropCFs[i] = hidden
	speeds[i] = math.random(DROP_SPEED[1], DROP_SPEED[2])
end
local dropY = {}  -- ความสูงสัมพัทธ์กับกล้อง
local dropXZ = {} -- ตำแหน่งแนวนอน (โลก)
local function respawn(i, camPos, anywhere)
	local a = math.random() * math.pi * 2
	local r = math.sqrt(math.random()) * DROP_RADIUS
	dropXZ[i] = Vector3.new(camPos.X + math.cos(a) * r, 0, camPos.Z + math.sin(a) * r)
	dropY[i] = anywhere and (DROP_BOTTOM + math.random() * (DROP_TOP - DROP_BOTTOM)) or (DROP_TOP + math.random() * 4)
end
local dropsActive = 0

-- สลับหน้าตาเม็ด: เส้นฝน ↔ เกล็ดหิมะกลม (เรียกตอน level = 0 เท่านั้น)
local function applyLook(snow)
	for i, d in ipairs(drops) do
		if snow then
			local s = 0.3 + math.random() * 0.22 -- ทดสอบแล้ว 0.22-0.4 ดูบางไป ไม่เหมือนหิมะหนัก
			d.Shape = Enum.PartType.Ball
			d.Size = Vector3.new(s, s, s)
			d.Color = Color3.fromRGB(250, 252, 255)
			d.Transparency = 0.05
			speeds[i] = SNOW_SPEED[1] + math.random() * (SNOW_SPEED[2] - SNOW_SPEED[1])
		else
			d.Shape = Enum.PartType.Block
			d.Size = Vector3.new(0.08, 2.6, 0.08)
			d.Color = Color3.fromRGB(215, 228, 248)
			d.Transparency = 0.3
			speeds[i] = math.random(DROP_SPEED[1], DROP_SPEED[2])
		end
		dropY[i] = nil
	end
	dropsActive = 0
end

-- จำนวนเม็ดฝนตามระดับกราฟิก (GraphicsConfig RainDrops: ต่ำ 40% / ต่ำสุด 0 = เหลือแค่เสียงกับฟ้าหม่น) 2026-10-24
local GraphicsConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("GraphicsConfig"))
local dropFactor = 1
local function refreshDropFactor()
	local f = tonumber(GraphicsConfig.Get(player:GetAttribute(GraphicsConfig.ATTRIBUTE)).RainDrops)
	dropFactor = f and math.clamp(f, 0, 1) or 1
end
player:GetAttributeChangedSignal(GraphicsConfig.ATTRIBUTE):Connect(refreshDropFactor)
refreshDropFactor()

-- ============ ฟ้าหม่น + เมฆครึ้ม ============
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "RainTint"
tint.Parent = Lighting
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
local baseCover, baseDensity, baseColor = 0.58, 0.62, Color3.new(1, 1, 1)
if clouds then baseCover, baseDensity, baseColor = clouds.Cover, clouds.Density, clouds.Color end

-- ============ เสียง ============
local rainSound = Instance.new("Sound")
rainSound.Name = "RainSound"
rainSound.SoundId = RAIN_SOUND
rainSound.Looped = true
rainSound.Volume = 0
rainSound.SoundGroup = SoundService:FindFirstChild("NatureSounds") or SoundService:FindFirstChild("EffectSounds") -- สไลเดอร์ "เสียงธรรมชาติ"
rainSound.Parent = SoundService
local soundVolume = RAIN_VOLUME

-- หมอกขาวตอนหิมะ (ดูหัวไฟล์: เคารพค่าที่ DayCycle / PersonalTimeGui ตั้ง)
local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
local atmoBase, atmoMine = nil, nil
local function readAtmo()
	return { Density = atmo.Density, Haze = atmo.Haze, Color = atmo.Color }
end
local function snowFog(lv)
	if not atmo or not atmo.Parent then return end
	local cur = readAtmo()
	if not atmoMine or cur.Density ~= atmoMine.Density or cur.Haze ~= atmoMine.Haze or cur.Color ~= atmoMine.Color then
		atmoBase = cur -- สคริปต์อื่นเพิ่งตั้งค่าใหม่
	end
	if lv <= 0 then
		if atmoMine then
			atmo.Density, atmo.Haze, atmo.Color = atmoBase.Density, atmoBase.Haze, atmoBase.Color
			atmoMine = nil
		end
		return
	end
	atmo.Density = atmoBase.Density + math.max(0, SNOW_FOG.Density - atmoBase.Density) * lv
	atmo.Haze = atmoBase.Haze + math.max(0, SNOW_FOG.Haze - atmoBase.Haze) * lv
	atmo.Color = atmoBase.Color:Lerp(SNOW_FOG.Color, lv)
	atmoMine = readAtmo()
end

-- ============ ป้าย 🌧️ ============
local gui = Instance.new("ScreenGui")
gui.Name = "WeatherGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")
local pill = Instance.new("TextLabel")
pill.Name = "RainPill"
pill.AnchorPoint = Vector2.new(0, 0)
pill.Position = UDim2.new(0, 12, 0, 64)
pill.Size = UDim2.new(0, 0, 0, 30)
pill.AutomaticSize = Enum.AutomaticSize.X
-- ไม่มีพื้นหลัง/กรอบ (ผู้เล่นขอให้โปร่งใส 2026-10-01) ใช้เส้นขอบตัวอักษรสีเข้มแทน อ่านออกบนฉากสว่าง
pill.BackgroundTransparency = 1
pill.TextColor3 = Color3.new(1, 1, 1)
pill.TextStrokeColor3 = Color3.fromRGB(25, 45, 80)
pill.TextStrokeTransparency = 0.2
pill.Font = Enum.Font.GothamBold
pill.TextSize = 14
pill.Visible = false
pill.Parent = gui

-- ============ ฟ้าแลบ + ฟ้าร้อง ============
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "LightningFlash"
flash.Parent = Lighting
local function lightning()
	-- แลบ 2 ที ติดกัน แล้วฟ้าร้องตามมา (ช้ากว่านิดหน่อยเหมือนจริง)
	for _, b in ipairs({ 0.45, 0.25 }) do
		flash.Brightness = b
		TweenService:Create(flash, TweenInfo.new(0.18), { Brightness = 0 }):Play()
		task.wait(0.22)
	end
	task.wait(0.4 + math.random() * 1.2)
	local t = Instance.new("Sound")
	t.SoundId = THUNDER_SOUNDS[math.random(1, #THUNDER_SOUNDS)]
	t.Volume = 0.35 + math.random() * 0.2
	t.PlaybackSpeed = 0.9 + math.random() * 0.2
	t.SoundGroup = SoundService:FindFirstChild("NatureSounds") or SoundService:FindFirstChild("EffectSounds")
	t.Parent = SoundService
	t:Play()
	t.Ended:Once(function() t:Destroy() end)
end

-- ============ เฟดเข้า/ออก ============
local level = 0 -- 0 = ฟ้าใส, 1 = ฝนเต็มที่
local nextThunder = os.clock() + 20

local IS_TH = require(game:GetService("ReplicatedStorage"):WaitForChild("Localization")).GetLanguage(game:GetService("Players").LocalPlayer) == "th" -- ไทย/อังกฤษ (2026-11-25)
local function fmtTime(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local nextSnowCheck = 0
RunService.RenderStepped:Connect(function(dt)
	local raining = workspace:GetAttribute("Weather") == "Rain"
	local target = raining and 1 or 0
	-- เทศกาลเปิด/ปิด: สลับฝน ↔ หิมะ เฉพาะตอนไม่มีอะไรตกอยู่
	if level == 0 and os.clock() >= nextSnowCheck then
		nextSnowCheck = os.clock() + 5
		local want = seasonSnow()
		if want ~= snowMode then
			snowMode = want
			applyLook(want)
			rainSound.SoundId = want and WIND_SOUND or RAIN_SOUND
			soundVolume = want and WIND_VOLUME or RAIN_VOLUME
		end
	end
	if level ~= target then
		local step = dt / FADE_TIME
		level = math.clamp(level + (target > level and step or -step), 0, 1)
		rainSound.Volume = soundVolume * level
		if level > 0 and not rainSound.IsPlaying then rainSound:Play() end
		if level == 0 and rainSound.IsPlaying then rainSound:Stop() end
		if snowMode then
			-- หิมะ: สว่างขึ้นนิด สีจาง อมฟ้า · เมฆหนาสีขาวเทา
			tint.Brightness = 0.02 * level
			tint.Saturation = -0.25 * level
			tint.Contrast = -0.08 * level
			tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(228, 238, 255), level)
		else
			tint.Brightness = -0.06 * level
			tint.Saturation = -0.3 * level
			tint.Contrast = -0.05 * level
			tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(205, 215, 232), level)
		end
		if clouds then
			clouds.Cover = baseCover + (0.9 - baseCover) * level
			clouds.Density = baseDensity + (0.85 - baseDensity) * level
			clouds.Color = baseColor:Lerp(snowMode and Color3.fromRGB(205, 210, 220) or Color3.fromRGB(150, 155, 168), level)
		end
	end
	if snowMode and (level > 0 or atmoMine) then snowFog(level) end
	-- ขยับเม็ดฝน / เกล็ดหิมะ
	local want = math.floor(DROP_COUNT * level * dropFactor * (snowMode and SNOW_MOBILE or 1) + 0.5)
	if want > 0 or dropsActive > 0 then
		local camPos = camera.CFrame.Position
		local now = os.clock()
		for i = 1, DROP_COUNT do
			if i <= want then
				if i > dropsActive or not dropY[i] then respawn(i, camPos, true) end
				dropY[i] -= speeds[i] * dt
				local xz = dropXZ[i]
				if snowMode then
					-- ลมพัดเกล็ด หลุดออกขอบวงแล้ววนกลับอีกฝั่ง (ไม่กองอยู่ด้านท้ายลม)
					local x, z = xz.X + SNOW_WIND.X * dt, xz.Z + SNOW_WIND.Z * dt
					if x - camPos.X > DROP_RADIUS then x -= DROP_RADIUS * 2 elseif camPos.X - x > DROP_RADIUS then x += DROP_RADIUS * 2 end
					if z - camPos.Z > DROP_RADIUS then z -= DROP_RADIUS * 2 elseif camPos.Z - z > DROP_RADIUS then z += DROP_RADIUS * 2 end
					xz = Vector3.new(x, 0, z)
					dropXZ[i] = xz
					if dropY[i] < DROP_BOTTOM then
						respawn(i, camPos, false)
						xz = dropXZ[i]
					end
					dropCFs[i] = CFrame.new(xz.X + math.sin(now * 1.3 + i) * 0.6, camPos.Y + dropY[i], xz.Z + math.cos(now * 1.1 + i * 0.7) * 0.4)
				else
					-- ไกลจากกล้องเกิน (เดินไปไกล) หรือตกต่ำเกิน = เกิดใหม่ด้านบน
					if dropY[i] < DROP_BOTTOM or math.abs(xz.X - camPos.X) > DROP_RADIUS or math.abs(xz.Z - camPos.Z) > DROP_RADIUS then
						respawn(i, camPos, false)
						xz = dropXZ[i]
					end
					dropCFs[i] = CFrame.new(xz.X, camPos.Y + dropY[i], xz.Z) * DROP_TILT
				end
			else
				dropCFs[i] = hidden
			end
		end
		workspace:BulkMoveTo(drops, dropCFs, Enum.BulkMoveMode.FireCFrameChanged)
		dropsActive = want
	end
	-- ป้าย + ฟ้าร้อง (เฉพาะตอนฝนตกเต็มที่)
	pill.Visible = raining
	if raining then
		local left = (workspace:GetAttribute("WeatherEndsAt") or os.time()) - os.time()
		if snowMode then
			pill.Text = (IS_TH and "❄️ หิมะตกหนัก · พืชโต +25% · ปลากิน +20% · " or "❄️ Heavy snow · crops +25% · bites +20% · ") .. fmtTime(left)
		else
			pill.Text = (IS_TH and "🌧️ ฝนตก · พืชโต +25% · ปลากิน +20% · " or "🌧️ Rain · crops +25% · bites +20% · ") .. fmtTime(left)
		end
		if not snowMode and level >= 1 and os.clock() >= nextThunder then
			nextThunder = os.clock() + 25 + math.random() * 30
			task.spawn(lightning)
		end
	end
end)
