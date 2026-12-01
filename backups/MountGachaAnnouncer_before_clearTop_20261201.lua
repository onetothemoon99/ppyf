-- BACKUP 2026-12-01: StarterPlayer.StarterPlayerScripts.MountGachaAnnouncer (LocalScript) before clear background + move to top.
-- Restore: paste everything below this header into the script's Source in Studio.
-- MountGachaAnnouncer: มีคนสุ่มได้สัตว์ขี่ระดับมหากาพย์ขึ้นไป (MountGachaService ส่ง MountGachaAnnounce มา) 2026-10-15
--   แบนเนอร์เลื่อนลงจากบนจอ + ข้อความในแชท + ประกายพุ่งจากตู้ (ถ้าอยู่เซิร์ฟเดียวกัน)
--   ของตัวเอง: รอแคปซูลแตกจบก่อน (MountGachaGui ตั้ง Attribute "MountGachaRevealing" ไว้ระหว่างเล่น)
--   แบนเนอร์อยู่ต่ำกว่าแบนเนอร์ตู้สัตว์เลี้ยง (GachaAnnouncer) จะได้ไม่ทับกัน

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer
local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr, lang = Localization.Tr()
local announceEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("MountGachaAnnounce")

local BANNER_TIME = 4.5
local BANNER_Y = 80

local GRADIENTS = {
	Legendary = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 150, 200)),
	Secret = ColorSequence.new(Color3.fromRGB(190, 120, 255), Color3.fromRGB(255, 150, 60)),
}

local function toHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function tierOf(id) return MountConfig.Rarities[id] or MountConfig.Rarities.Common end
local function tierName(id) local t = tierOf(id) return lang == "th" and t.Name or t.NameEn end
local function mountName(id)
	local def = MountConfig.Entry(id) -- สัตว์ขี่ / ของแต่ง / ของตกแต่ง (2026-10-16)
	if not def then return tostring(id) end
	return (def.Icon or "") .. " " .. (lang == "th" and def.DisplayName or def.DisplayNameEn)
end

local gui = Instance.new("ScreenGui")
gui.Name = "MountGachaAnnounceGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Size = UDim2.new(0, 460, 0, 60)
banner.Position = UDim2.new(0.5, 0, 0, -90)
banner.BackgroundColor3 = Color3.fromRGB(25, 45, 55)
banner.BackgroundTransparency = 0.1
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
headLabel.TextColor3 = Color3.fromRGB(170, 240, 220)
headLabel.Parent = banner

local mainLabel = Instance.new("TextLabel")
mainLabel.BackgroundTransparency = 1
mainLabel.Size = UDim2.new(1, -20, 0, 28)
mainLabel.Position = UDim2.new(0, 10, 0, 24)
mainLabel.Font = Enum.Font.GothamBlack
mainLabel.TextScaled = true
mainLabel.RichText = true
mainLabel.TextColor3 = Color3.new(1, 1, 1)
mainLabel.Parent = banner
local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = 20
sizeLimit.Parent = mainLabel

local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X > 2 then bannerScale.Scale = math.clamp((vp.X - 24) / 460, 0.6, 1) end
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local queue, showing = {}, false

local function showNext()
	if showing or #queue == 0 then return end
	showing = true
	local data = table.remove(queue, 1)
	local tier = tierOf(data.Rarity)
	local isMe = data.UserId == player.UserId and not data.OtherServer
	headLabel.Text = data.OtherServer and tr("🌏 ข่าวจากเซิร์ฟเวอร์อื่น!", "🌏 News from another server!")
		or tr("🐴 ข่าวดีจากตู้สัตว์ขี่!", "🐴 Great pull from the mount machine!")
	local who = isMe and tr("คุณสุ่มได้", "You got") or (escape(data.Name) .. tr(" สุ่มได้", " got"))
	mainLabel.Text = string.format('%s <font color="%s">%s %s</font>!', who, toHex(tier.Color), escape(tierName(data.Rarity)), escape(mountName(data.MountId)))
	strokeGradient.Color = GRADIENTS[data.Rarity] or ColorSequence.new(tier.Color)
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, -90)
	TweenService:Create(banner, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, BANNER_Y) }):Play()
	task.delay(BANNER_TIME, function()
		local t = TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -90) })
		t:Play()
		t.Completed:Wait()
		banner.Visible = false
		showing = false
		showNext()
	end)
end

task.spawn(function()
	while true do
		if banner.Visible then strokeGradient.Rotation = (strokeGradient.Rotation + 4) % 360 end
		task.wait(1 / 30)
	end
end)

local function chatMessage(data)
	local tier = tierOf(data.Rarity)
	local otherServer = data.OtherServer and tr(" (เซิร์ฟเวอร์อื่น)", " (other server)") or ""
	local text = string.format(tr('<font color="%s"><b>🐴 %s สุ่มได้สัตว์ขี่ %s %s!%s</b></font>', '<font color="%s"><b>🐴 %s got the %s mount %s!%s</b></font>'),
		toHex(tier.Color), escape(data.Name), escape(tierName(data.Rarity)), escape(mountName(data.MountId)), otherServer)
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then general:DisplaySystemMessage(text) end
	end)
end

local function burstAtMachine(data)
	local machine = workspace:FindFirstChild("MountGachaMachine")
	local part = machine and machine:FindFirstChildWhichIsA("BasePart", true)
	if not part then return end
	local tier = tierOf(data.Rarity)
	local emitter = part:FindFirstChild("MountGachaBurst")
	if not emitter then
		emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MountGachaBurst"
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
	emitter.Color = GRADIENTS[data.Rarity] or ColorSequence.new(tier.Color)
	emitter:Emit(GRADIENTS[data.Rarity] and 120 or 60)
end

announceEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or type(data.MountId) ~= "string" or not MountConfig.Entry(data.MountId) then return end
	local isMe = data.UserId == player.UserId and not data.OtherServer
	if isMe then
		local waited = 0
		task.wait(0.2)
		while player:GetAttribute("MountGachaRevealing") and waited < 10 do
			waited += task.wait(0.1)
		end
		task.wait(0.3)
	end
	chatMessage(data)
	if not data.OtherServer then burstAtMachine(data) end
	table.insert(queue, data)
	showNext()
end)
