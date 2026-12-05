-- BACKUP 2026-12-02: game.StarterPlayer.StarterPlayerScripts.GachaAnnouncer (LocalScript) before removing the fish banner border
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- GachaAnnouncer: มีคนสุ่มได้ตำนาน/ลับ (GachaService ส่ง GachaAnnounce มา)
--   แบนเนอร์เลื่อนลงจากบนจอ + ข้อความในแชท + ประกายพุ่งจากตู้สุ่ม (ถ้าอยู่เซิร์ฟเวอร์เดียวกัน)
--   ของตัวเอง: รอแอนิเมชันแคปซูลแตกจบก่อน (GachaGui ตั้ง Attribute "GachaRevealing" ไว้ระหว่างเล่น) จะได้ไม่เฉลยก่อน

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer
local PetRarity = require(ReplicatedStorage:WaitForChild("PetRarity"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr, lang = Localization.Tr()
local gachaAnnounce = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("GachaAnnounce")

local BANNER_TIME = 4.5
local BANNER_Y = 12 -- ชิดบน
local BANNER_Y_LOW = 80 -- หลบลงเมื่อแบนเนอร์ตู้สัตว์ขี่อยู่บน (2026-12-01)

-- สีที่อ่านออกบนพื้นเข้ม (ระดับลับสีหลักเป็นม่วงดำ ใช้สีแรกของสีรุ้งแทน)
local function brightColor(tier)
	if tier.Gradient then return tier.Gradient.Keypoints[1].Value end
	return tier.Color
end

local function toHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- ============ แบนเนอร์ ============
local gui = Instance.new("ScreenGui")
gui.Name = "GachaAnnounceGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Size = UDim2.new(0, 460, 0, 60)
banner.Position = UDim2.new(0.5, 0, 0, -90)
banner.BackgroundColor3 = Color3.fromRGB(40, 25, 55)
banner.BackgroundTransparency = 1 -- โปร่งใส (2026-12-01)
banner.Visible = false
banner.Parent = gui
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 14)
local bannerStroke = Instance.new("UIStroke")
bannerStroke.Thickness = 3
bannerStroke.Parent = banner
local strokeGradient = Instance.new("UIGradient")
strokeGradient.Parent = bannerStroke
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner

local headLabel = Instance.new("TextLabel")
headLabel.BackgroundTransparency = 1
headLabel.Size = UDim2.new(1, -20, 0, 18)
headLabel.Position = UDim2.new(0, 10, 0, 6)
headLabel.Font = Enum.Font.GothamBold
headLabel.TextSize = 12
headLabel.TextColor3 = Color3.fromRGB(255, 225, 150)
headLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
headLabel.TextStrokeTransparency = 0.2
headLabel.Parent = banner

local mainLabel = Instance.new("TextLabel")
mainLabel.BackgroundTransparency = 1
mainLabel.Size = UDim2.new(1, -20, 0, 28)
mainLabel.Position = UDim2.new(0, 10, 0, 24)
mainLabel.Font = Enum.Font.GothamBlack
mainLabel.TextScaled = true
mainLabel.RichText = true
mainLabel.TextColor3 = Color3.new(1, 1, 1)
mainLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
mainLabel.TextStrokeTransparency = 0.2
mainLabel.Parent = banner
local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = 20
sizeLimit.Parent = mainLabel

-- ขนาดแบนเนอร์: ปลาใช้ป้ายเล็กกว่า (2026-12-02) อย่างอื่นขนาดเดิม
local LAYOUT_NORMAL = { w = 460, h = 60, stroke = 3, headY = 6, headH = 18, headSize = 12, mainY = 24, mainH = 28, mainMax = 20 }
local LAYOUT_FISH = { w = 340, h = 44, stroke = 1.5, headY = 4, headH = 14, headSize = 10, mainY = 18, mainH = 22, mainMax = 15 }
local currentWidth = LAYOUT_NORMAL.w

-- ย่อให้พอดีจอมือถือ
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X > 2 then bannerScale.Scale = math.clamp((vp.X - 24) / currentWidth, 0.6, 1) end
end

local function applyLayout(L)
	currentWidth = L.w
	banner.Size = UDim2.new(0, L.w, 0, L.h)
	bannerStroke.Thickness = L.stroke
	headLabel.Position = UDim2.new(0, 10, 0, L.headY)
	headLabel.Size = UDim2.new(1, -20, 0, L.headH)
	headLabel.TextSize = L.headSize
	mainLabel.Position = UDim2.new(0, 10, 0, L.mainY)
	mainLabel.Size = UDim2.new(1, -20, 0, L.mainH)
	sizeLimit.MaxTextSize = L.mainMax
	fit()
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local queue, showing = {}, false

-- แบนเนอร์ตู้สัตว์ขี่กำลังอยู่ที่ช่องบนไหม
local function mountBannerAtTop()
	local g = player.PlayerGui:FindFirstChild("MountGachaAnnounceGui")
	local b = g and g:FindFirstChild("Banner")
	return b and b.Visible and b.Position.Y.Offset < 50
end

local function showNext()
	if showing or #queue == 0 then return end
	showing = true
	local data = table.remove(queue, 1)
	local tier = PetRarity.Get(data.Rarity)
	local color = brightColor(tier)
	local isMe = data.UserId == player.UserId and not data.OtherServer
	local isFish = data.Kind == "Fish"
	local isGift = data.Kind == "Gift" -- ผู้สร้างมอบสัตว์ลึกลับ (ZukzonService 2026-10-22)
	local isCrop = data.Kind == "Crop" -- ผักกลายพันธุ์รุ้ง (PlantingSystem 2026-10-30) ไม่มีคำระดับ ชื่อของมีไอคอนกลายพันธุ์อยู่แล้ว
	headLabel.Text = data.OtherServer and tr("🌏 ข่าวจากเซิร์ฟเวอร์อื่น!", "🌏 News from another server!")
		or (isGift and tr("🎁 ของขวัญจากผู้สร้างเกม!", "🎁 A gift from the game creator!"))
		or (isCrop and tr("🌾 ข่าวดีจากไร่!", "🌾 Great harvest from the fields!"))
		or (isFish and tr("🎣 ข่าวดีจากริมน้ำ!", "🎣 Great catch from the waters!") or tr("🎉 ข่าวดีจากตู้สุ่ม!", "🎉 Great pull from the gacha!"))
	local verb = isGift and tr("ได้รับ", "received") or (isCrop and tr("เก็บได้", "harvested")) or (isFish and tr("ตกได้", "caught") or tr("สุ่มได้", "got"))
	local youOrName = isMe and (tr("คุณ", "You ") .. verb) or (escape(data.Name) .. " " .. verb)
	local rarityLabel = isCrop and "" or (isFish and (tr("ปลา", "") .. escape(tier.DisplayName)) or escape(tier.DisplayName))
	local detailSuffix = ((isFish or isCrop) and data.Detail) and (" (" .. escape(data.Detail) .. ")") or "!"
	mainLabel.Text = string.format('%s <font color="%s">%s %s</font>%s',
		youOrName, toHex(color), rarityLabel, escape(data.PetName), detailSuffix)
	strokeGradient.Color = tier.Gradient or ColorSequence.new(color)
	applyLayout(isFish and LAYOUT_FISH or LAYOUT_NORMAL)
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, -90)
	TweenService:Create(banner, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, mountBannerAtTop() and BANNER_Y_LOW or BANNER_Y) }):Play()
	task.delay(BANNER_TIME, function()
		local t = TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -90) })
		t:Play()
		t.Completed:Wait()
		banner.Visible = false
		showing = false
		showNext()
	end)
end

-- ขอบสีรุ้งวิ่ง (ระดับลับ)
task.spawn(function()
	while true do
		if banner.Visible then strokeGradient.Rotation = (strokeGradient.Rotation + 4) % 360 end
		task.wait(1 / 30)
	end
end)

-- ============ แชท ============
local function chatMessage(data)
	local tier = PetRarity.Get(data.Rarity)
	local otherServer = data.OtherServer and tr(" (เซิร์ฟเวอร์อื่น)", " (other server)") or ""
	local detail = data.Detail and (" (" .. escape(data.Detail) .. ")") or ""
	local text
	if data.Kind == "Gift" then
		text = string.format('<font color="%s"><b>🎁 %s %s %s %s %s!%s</b></font>',
			toHex(brightColor(tier)), escape(data.Name), tr("ได้รับ", "received"), escape(tier.DisplayName), escape(data.PetName),
			tr("จากผู้สร้างเกม", "from the game creator"), otherServer)
	elseif data.Kind == "Crop" then
		text = string.format('<font color="%s"><b>🌾 %s %s %s%s!%s</b></font>',
			toHex(brightColor(tier)), escape(data.Name), tr("เก็บได้", "harvested"), escape(data.PetName), detail, otherServer)
	elseif data.Kind == "Fish" then
		if lang == "th" then
			text = string.format('<font color="%s"><b>🎣 %s ตกได้ปลา%s %s%s!%s</b></font>',
				toHex(brightColor(tier)), escape(data.Name), escape(tier.DisplayName), escape(data.PetName),
				detail, otherServer)
		else
			text = string.format('<font color="%s"><b>🎣 %s caught %s %s%s!%s</b></font>',
				toHex(brightColor(tier)), escape(data.Name), escape(tier.DisplayName), escape(data.PetName),
				detail, otherServer)
		end
	else
		if lang == "th" then
			text = string.format('<font color="%s"><b>🎉 %s สุ่มได้ %s %s จากตู้สุ่ม!%s</b></font>',
				toHex(brightColor(tier)), escape(data.Name), escape(tier.DisplayName), escape(data.PetName),
				otherServer)
		else
			text = string.format('<font color="%s"><b>🎉 %s got %s %s from the gacha!%s</b></font>',
				toHex(brightColor(tier)), escape(data.Name), escape(tier.DisplayName), escape(data.PetName),
				otherServer)
		end
	end
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then general:DisplaySystemMessage(text) end
	end)
end

-- ============ ประกายพุ่งจากตู้ ============
local function burstAtMachine(data)
	local machine = workspace:FindFirstChild("GachaMachine")
	local part = machine and machine:FindFirstChildWhichIsA("BasePart", true)
	if not part then return end
	local tier = PetRarity.Get(data.Rarity)
	local emitter = part:FindFirstChild("GachaBurst")
	if not emitter then
		emitter = Instance.new("ParticleEmitter")
		emitter.Name = "GachaBurst"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Enabled = false
		emitter.Lifetime = NumberRange.new(1, 1.8)
		emitter.Speed = NumberRange.new(10, 18)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Acceleration = Vector3.new(0, -12, 0)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-180, 180)
		emitter.Parent = part
	end
	emitter.Color = tier.Gradient or ColorSequence.new(brightColor(tier))
	emitter:Emit(tier.Gradient and 120 or 60)
end

gachaAnnounce.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then return end
	local isMe = data.UserId == player.UserId and not data.OtherServer
	if isMe then
		-- รอแคปซูลแตกเสร็จก่อน (สูงสุด 10 วิ กันค้าง)
		local waited = 0
		task.wait(0.2)
		while player:GetAttribute("GachaRevealing") and waited < 10 do
			waited += task.wait(0.1)
		end
		task.wait(0.3)
	end
	-- ปลาระดับตำนานยังคงมีแบนเนอร์ส่วนตัว แต่ไม่ส่งข้อความซ้ำรัวๆ ลงแชท
	if not (data.Kind == "Fish" and data.Rarity == "Legendary") then chatMessage(data) end
	if not data.OtherServer and data.Kind ~= "Fish" and data.Kind ~= "Gift" and data.Kind ~= "Crop" then burstAtMachine(data) end
	table.insert(queue, data)
	showNext()
end)
