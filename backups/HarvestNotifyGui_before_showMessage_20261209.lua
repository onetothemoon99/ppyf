-- BACKUP 2026-12-09 before ShowMessage hook. Studio path: game.StarterPlayer.StarterPlayerScripts.HarvestNotifyGui (LocalScript)
-- Restore: paste everything below this header block into that script's Source.
-- HarvestNotifyGui: ป้ายแจ้งเตือนตอนเก็บเกี่ยวสำเร็จ

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local harvestNotify = remoteEvents:WaitForChild("HarvestNotify")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ไอคอนพืช (ต้องตรงกับ CROP_ICON ใน CustomHotbar/ShopGui)
local CROP_ICON = {
	Strawberry = "🍓",
	Corn = "🌽",
	Wheat = "🌾",
	Onion = "🧅",
	Watermelon = "🍉",
	Pineapple = "🍍",
	Potato = "🥔",
	Cucumber = "🥒",
	Eggplant = "🍆",
	Pumpkin = "🎃", WitchBerry = "🍇",
	Carrot = "🥕",
	Sunflower = "🌻",
	Chili = "🌶️",
	Coins = "💰", -- เหรียญจากตุ่นนักอนุรักษ์ star 0 = ไม่มีดาว (ผู้ใช้สั่ง 2026-11-06)
}

local COLOR_TEXT_LIGHT = Color3.fromRGB(255, 255, 255)
local COLOR_TEXT_OUTLINE = Color3.fromRGB(60, 40, 25)

local HARVEST_TOAST_WIDTH = 220
local HARVEST_TOAST_HEIGHT = 34
local HARVEST_TOAST_DURATION = 2.5

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HarvestNotifyGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- แจ้งเตือนเก็บเกี่ยวอยู่มุมขวาบน พื้นหลังโปร่งใส เก็บหลายต้นติดกันจะเรียงลงมาเป็นแถว (อันใหม่สุดอยู่บน)
local harvestStack = Instance.new("Frame")
harvestStack.Name = "HarvestStack"
harvestStack.AnchorPoint = Vector2.new(1, 0)
harvestStack.Position = UDim2.new(1, -16, 0, 12)
harvestStack.Size = UDim2.new(0, HARVEST_TOAST_WIDTH, 0, 0)
harvestStack.AutomaticSize = Enum.AutomaticSize.Y
harvestStack.BackgroundTransparency = 1
harvestStack.Parent = screenGui

local harvestStackLayout = Instance.new("UIListLayout")
harvestStackLayout.SortOrder = Enum.SortOrder.LayoutOrder
harvestStackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
harvestStackLayout.Padding = UDim.new(0, 2)
harvestStackLayout.Parent = harvestStack

local harvestToastCount = 0

local function showNotification(cropType, star, yieldAmount)
	harvestToastCount += 1

	-- กรอบจองที่ในแถว ข้อความจริงเลื่อนเข้ามาจากขวาข้างใน
	local slot = Instance.new("Frame")
	slot.LayoutOrder = -harvestToastCount -- อันใหม่สุดอยู่บนสุด
	slot.Size = UDim2.new(1, 0, 0, HARVEST_TOAST_HEIGHT)
	slot.BackgroundTransparency = 1
	slot.ClipsDescendants = true
	slot.Parent = harvestStack

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Position = UDim2.new(1, 0, 0, 0)
	label.BackgroundTransparency = 1
	-- ผลไม้สวน (cropType "Orchard:<ชนิด>" star 0 = ไม่มีดาว) ขึ้นมุมขวาบนแบบผัก (ผู้ใช้สั่ง 2026-11-02)
	local icon = CROP_ICON[cropType]
	local iconImage
	local orchardKind = type(cropType) == "string" and cropType:match("^Orchard:(.+)$")
	if orchardKind then
		local ok, OrchardConfig = pcall(require, ReplicatedStorage:FindFirstChild("OrchardConfig"))
		local def = ok and OrchardConfig and OrchardConfig.Trees[orchardKind]
		icon = def and def.Icon or (orchardKind == "HelpCoin" and "💚") or "🌳" -- HelpCoin = เหรียญช่วยเหลือจากรดน้ำช่วย (2026-11-03)
		iconImage = def and def.IconImage -- มะม่วง: รูปสีเหลืองแทนอีโมจิสีแดง (2026-11-03)
	end
	local stars = (star == 0) and "" or (" " .. string.rep("⭐", star or 1))
	label.Text = "+" .. yieldAmount .. " " .. (icon or "🌱") .. stars
	if iconImage then
		label.Text = "+" .. yieldAmount .. stars
		label.Size = UDim2.new(1, -(HARVEST_TOAST_HEIGHT + 2), 1, 0) -- เว้นที่ให้รูปท้ายตัวเลข ไม่ให้ slot (ClipsDescendants) ตัดรูปทิ้ง
		local img = Instance.new("ImageLabel")
		img.Name = "Icon"
		img.BackgroundTransparency = 1
		img.Image = iconImage
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.Size = UDim2.fromOffset(HARVEST_TOAST_HEIGHT, HARVEST_TOAST_HEIGHT)
		img.Position = UDim2.new(1, 2, 0.5, 0) -- ต่อท้ายตัวเลข อยู่ในช่องที่เว้นไว้
		img.Parent = label
		local function fade(v) img.ImageTransparency = v end
		label:GetPropertyChangedSignal("TextTransparency"):Connect(function() fade(label.TextTransparency) end)
	end
	label.TextColor3 = COLOR_TEXT_LIGHT
	-- พื้นหลังโปร่งใส ใส่ขอบตัวอักษรสีเข้มให้อ่านออกทั้งบนท้องฟ้าและพื้นหญ้า
	label.TextStrokeColor3 = COLOR_TEXT_OUTLINE
	label.TextStrokeTransparency = 0.2
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.TextSize = 24
	label.Font = Enum.Font.GothamBold
	label.Parent = slot

	TweenService:Create(
		label,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0, 0, 0, 0) }
	):Play()

	task.delay(HARVEST_TOAST_DURATION, function()
		local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local hideTween = TweenService:Create(label, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 })
		hideTween:Play()
		hideTween.Completed:Wait()
		slot:Destroy()
	end)
end
-- แจ้งเตือนข้อความทั่วไปทุกอย่าง (2026-10-02 ผู้เล่นขอ "พื้นหลังโปร่งใสทั้งหมด"): ไม่มีกล่องพื้นหลัง ตัวอักษรสีขาวขอบเข้ม
-- (แบบเดียวกับแจ้งเตือนเก็บเกี่ยว) หลายข้อความเรียงลงมาไม่ทับกัน ข้อความที่ขึ้นต้นด้วยตัวอักษร (ไม่มีอีโมจิ) เติม "⚠️ " ให้ เหมือนกล่องแดงเดิม
local function withWarnIcon(text)
	local ok, cp = pcall(utf8.codepoint, text, 1)
	if ok and cp == 0x200B then return text:sub(4) end -- ขึ้นต้นด้วยตัวอักษรกว้างศูนย์ = ข้อความดีใจ/ต้อนรับ ไม่ต้องมีไอคอนเตือน (ตัด 3 ไบต์ของมันออก)
	if ok and cp and (cp < 0x2000) then return "⚠️ " .. text end -- ตัวอักษรไทย/ละติน/ตัวเลข = ไม่มีไอคอนนำหน้า
	return text
end

local softStack = Instance.new("Frame")
softStack.Name = "SoftStack"
softStack.AnchorPoint = Vector2.new(0.5, 0)
softStack.Position = UDim2.new(0.5, 0, 0, 20)
softStack.Size = UDim2.new(0, 420, 0, 0)
softStack.AutomaticSize = Enum.AutomaticSize.Y
softStack.BackgroundTransparency = 1
softStack.Parent = screenGui
-- ป้ายประกาศโดเนท (DonationAnnounceGui) อยู่บนกลางจอที่เดียวกัน: ตอนป้ายขึ้น เลื่อนกองข้อความลงไปใต้ป้าย ไม่ให้ตัวหนังสือซ้อนกัน (2026-10-24)
local SOFT_Y = 20
local function placeSoftStack()
	local bottom = player:GetAttribute("TopBannerBottom") or 0
	local y = SOFT_Y
	if bottom > 0 then y = math.max(SOFT_Y, bottom - screenGui.AbsolutePosition.Y + 6) end
	softStack.Position = UDim2.new(0.5, 0, 0, y)
end
player:GetAttributeChangedSignal("TopBannerBottom"):Connect(placeSoftStack)

local softLayout = Instance.new("UIListLayout")
softLayout.SortOrder = Enum.SortOrder.LayoutOrder
softLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
softLayout.Padding = UDim.new(0, 2)
softLayout.Parent = softStack
local softCount = 0

-- ไอคอนต้นไม้สวน → รูป (OrchardConfig.Trees[*].Icon → IconImage) โหลดครั้งแรกที่ใช้
local orchardIconCache
local function orchardIconImages()
	if orchardIconCache then return orchardIconCache end
	orchardIconCache = {}
	local ok, OrchardConfig = pcall(require, ReplicatedStorage:FindFirstChild("OrchardConfig"))
	if ok and type(OrchardConfig) == "table" and type(OrchardConfig.Trees) == "table" then
		for _, d in pairs(OrchardConfig.Trees) do
			if type(d.Icon) == "string" and d.Icon ~= "" and type(d.IconImage) == "string" then orchardIconCache[d.Icon] = d.IconImage end
		end
	end
	return orchardIconCache
end

local function showSoftMessage(text)
	softCount += 1
	local label = Instance.new("TextLabel")
	label.LayoutOrder = softCount
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y -- ข้อความยาวขึ้นบรรทัดใหม่ ไม่ทับอันถัดไป
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLOR_TEXT_LIGHT
	label.TextStrokeColor3 = COLOR_TEXT_OUTLINE
	label.TextStrokeTransparency = 0.2
	label.TextSize = 20
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	-- 2026-11-16 ผู้ใช้สั่ง: อีโมจิ 🥭 Roblox วาดเป็นสีแดง → ข้อความที่ขึ้นต้นด้วยไอคอนต้นไม้ที่มี IconImage ตัดอีโมจิ วางรูปมะม่วงเหลืองหน้าข้อความแทน
	local yellowImage
	for icon, image in pairs(orchardIconImages()) do
		if text:sub(1, #icon) == icon then
			yellowImage = image
			label.Text = (text:sub(#icon + 1):gsub("^%s+", ""))
			break
		end
	end
	if yellowImage then
		local sz = label.TextSize + 6
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, sz + 4)
		pad.Parent = label
		local img = Instance.new("ImageLabel")
		img.Name = "YellowIcon"
		img.BackgroundTransparency = 1
		img.Image = yellowImage
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.Size = UDim2.fromOffset(sz, sz)
		img.ImageTransparency = 1
		img.Parent = label
		local function place() img.Position = UDim2.new(0.5, -label.TextBounds.X / 2 - sz - 4, 0.5, 0) end
		place()
		label:GetPropertyChangedSignal("TextBounds"):Connect(place)
		label:GetPropertyChangedSignal("TextTransparency"):Connect(function() img.ImageTransparency = label.TextTransparency end)
	end
	label.Parent = softStack
	TweenService:Create(label, TweenInfo.new(0.2), { TextTransparency = 0, TextStrokeTransparency = 0.2 }):Play()
	task.delay(2.2, function()
		local hide = TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 })
		hide:Play()
		hide.Completed:Wait()
		label:Destroy()
	end)
end

local function onNotify(cropType, star, yieldAmount, customMessage)
	if customMessage then
		showSoftMessage(withWarnIcon(customMessage))
	else
		showNotification(cropType, star, yieldAmount)
	end
end

harvestNotify.OnClientEvent:Connect(onNotify)
