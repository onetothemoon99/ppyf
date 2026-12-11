-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.FishIndexGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- FishIndexGui: สมุดสะสมปลา (ปุ่ม 📖 มุมขวาบน) ข้อมูลจากเซิร์ฟเวอร์ FishIndex
-- ปลาที่เคยจับ = รูป 3D + ขนาด/ดาวสูงสุด + จำนวน / ยังไม่เคยจับ = เงาดำ "???" + บอกแหล่งน้ำ
-- แท็บแยกแหล่งน้ำ บอกรางวัลจับครบแหล่ง และโบนัสจับชนิดใหม่ครั้งแรก (FishingConfig.INDEX)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("FishingConfig"))
local PetRarity = require(ReplicatedStorage:WaitForChild("PetRarity"))
local ItemPreview = require(ReplicatedStorage:WaitForChild("ItemPreview"))
local RarityFrame = require(ReplicatedStorage:WaitForChild("RarityFrame"))
local tr, lang = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("FishIndexRequest")

local COLOR_BG = Color3.fromRGB(245, 251, 255)
local COLOR_TEXT = Color3.fromRGB(45, 60, 85)
local COLOR_SUB = Color3.fromRGB(100, 115, 140)
local COLOR_TAB_ON = Color3.fromRGB(120, 190, 240)
local COLOR_TAB_OFF = Color3.fromRGB(220, 230, 240)

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = obj; return c end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size or 14
	l.TextColor3 = color or COLOR_TEXT
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextWrapped = true
	l.Parent = parent
	return l
end
local JUNK_TIER = { DisplayName = Config.JUNK.Name, Color = Config.JUNK.Color }
local function tierColor(rarityId)
	if rarityId == "Junk" then return Config.JUNK.Color, JUNK_TIER end -- ขยะ
	local tier = PetRarity.Get(rarityId)
	return tier.Gradient and Color3.fromRGB(170, 90, 220) or tier.Color, tier
end

local playerGui = player:WaitForChild("PlayerGui")
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FishIndexGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 8
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Parent = playerGui

-- ============ ปุ่มเปิด (แถวปุ่มมุมขวาบน ถัดจากปุ่มบริจาค -172) ============
local openButton = Instance.new("TextButton")
openButton.Name = "OpenFishIndexButton"
openButton.Size = UDim2.new(0, 44, 0, 44)
openButton.AnchorPoint = Vector2.new(1, 0.5)
openButton.Position = UDim2.new(1, -224, 0, 34)
openButton.BackgroundColor3 = Color3.fromRGB(200, 232, 255)
openButton.Text = "📖"
openButton.TextSize = 24
openButton.Font = Enum.Font.GothamBold
openButton.Selectable = false
openButton.Parent = screenGui
openButton.Visible = false -- ย้ายไปอยู่ในเมนูเพิ่มเติม (MoreMenuGui) 2026-10-02 เปิดด้วย BindableEvent "OpenFishIndex" ด้านล่าง
corner(openButton, 22)
local openStroke = Instance.new("UIStroke"); openStroke.Color = Color3.fromRGB(140, 100, 65); openStroke.Thickness = 2; openStroke.Parent = openButton
-- จุดแดงเล็กๆ ตอนมีปลาใหม่ที่ยังไม่ได้เปิดดู
local newDot = Instance.new("Frame")
newDot.Size = UDim2.new(0, 12, 0, 12)
newDot.Position = UDim2.new(1, -10, 0, -2)
newDot.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
newDot.Visible = false
newDot.Parent = openButton
corner(newDot, 6)
-- ปุ่มเดิมซ่อนแล้ว: บอกสถานะ "มีปลาใหม่" ผ่าน Attribute HasNew บน ScreenGui ให้เมนูเพิ่มเติมขึ้นจุดแดงแทน
newDot:GetPropertyChangedSignal("Visible"):Connect(function()
	screenGui:SetAttribute("HasNew", newDot.Visible)
end)

-- ============ หน้าต่าง ============
local WIDTH, HEIGHT = 660, 450
local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 10)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.Visible = false
-- จอย: การเลือกวนอยู่ในหน้าต่าง ไม่หลุดไปปุ่มอื่นบนจอ
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = screenGui
corner(main, 16)
local mainStroke = Instance.new("UIStroke"); mainStroke.Color = Color3.fromRGB(70, 130, 190); mainStroke.Thickness = 2; mainStroke.Parent = main
local uiScale = Instance.new("UIScale"); uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 60) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, tr("📖 สมุดสะสมปลา", "📖 Fish Book"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(0, 220, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextXAlignment = Enum.TextXAlignment.Left
local progressText = label(main, "", 14, COLOR_TEXT, true)
progressText.Size = UDim2.new(0, 90, 0, 36)
progressText.Position = UDim2.new(0, 236, 0, 8)
progressText.TextXAlignment = Enum.TextXAlignment.Left
local barBack = Instance.new("Frame")
barBack.Size = UDim2.new(0, 120, 0, 14)
barBack.Position = UDim2.new(0, 326, 0, 19)
barBack.BackgroundColor3 = Color3.fromRGB(220, 230, 240)
barBack.Parent = main
corner(barBack, 7)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(90, 190, 230)
barFill.Parent = barBack
corner(barFill, 7)
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Text = "X"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = COLOR_TEXT
closeButton.BackgroundColor3 = Color3.fromRGB(255, 190, 190)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.Position = UDim2.new(1, -44, 0, 10)
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 10)

local rewardsButton = Instance.new("TextButton")
rewardsButton.Name = "RewardsButton"
rewardsButton.Text = tr("🏆 รางวัลนักสะสม", "🏆 Collector Rewards")
rewardsButton.Font = Enum.Font.GothamBlack
rewardsButton.TextSize = 14
rewardsButton.TextColor3 = Color3.fromRGB(110, 60, 0)
rewardsButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
rewardsButton.Size = UDim2.new(0, 160, 0, 34)
rewardsButton.Position = UDim2.new(1, -212, 0, 10)
rewardsButton.AutoButtonColor = true
rewardsButton.Selectable = true
rewardsButton.Parent = main
corner(rewardsButton, 17)
local rbGrad = Instance.new("UIGradient")
rbGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 205, 70)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 240, 160)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 250, 215)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 195, 60)),
})
rbGrad.Parent = rewardsButton
local rbStroke = Instance.new("UIStroke"); rbStroke.Thickness = 2.5; rbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; rbStroke.Color = Color3.fromRGB(230, 150, 20); rbStroke.Parent = rewardsButton
local rbScale = Instance.new("UIScale"); rbScale.Parent = rewardsButton

-- แท็บแหล่งน้ำ
local TABS = { { id = "all", icon = "📖", name = tr("ทั้งหมด", "All") } }
for _, z in ipairs(Config.ZONE_ORDER) do
	local zone = Config.Zones[z]
	table.insert(TABS, { id = z, icon = zone.Icon, name = Config.ZoneName(z, lang) })
end
table.insert(TABS, { id = "event", icon = "🎉", name = tr("อีเวนต์", "Event") }) -- ปลาอีเวนต์ (ไม่นับในสมุดครบเล่ม)
table.insert(TABS, { id = "junk", icon = "🗑️", name = tr("ขยะ", "Junk") }) -- ขยะจากน้ำ (ไม่นับในสมุด)

-- รายชื่อปลาของแต่ละแท็บ
local function listFor(tabId)
	if tabId == "event" then return Config.EventFishList() end
	if tabId == "junk" then return Config.JunkList() end
	return Config.IndexList(tabId ~= "all" and tabId or nil)
end
local tabButtons = {}
local currentTab = "all"
local tabBar = Instance.new("Frame")
tabBar.BackgroundTransparency = 1
tabBar.Size = UDim2.new(1, -32, 0, 34)
tabBar.Position = UDim2.new(0, 16, 0, 50)
tabBar.Parent = main
local tabLayout = Instance.new("UIListLayout"); tabLayout.FillDirection = Enum.FillDirection.Horizontal; tabLayout.Padding = UDim.new(0, 6); tabLayout.SortOrder = Enum.SortOrder.LayoutOrder; tabLayout.Parent = tabBar

local rewardText = label(main, "", 12, COLOR_SUB, true)
rewardText.Size = UDim2.new(1, -32, 0, 20)
rewardText.Position = UDim2.new(0, 16, 0, 88)
rewardText.TextXAlignment = Enum.TextXAlignment.Left

local grid = Instance.new("ScrollingFrame")
grid.BackgroundColor3 = Color3.fromRGB(232, 244, 252)
grid.Size = UDim2.new(1, -32, 1, -128)
grid.Position = UDim2.new(0, 16, 0, 112)
grid.ScrollBarThickness = 6
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.CanvasSize = UDim2.new()
grid.BorderSizePixel = 0
grid.Parent = main
corner(grid, 12)
local gridPad = Instance.new("UIPadding"); gridPad.PaddingTop = UDim.new(0, 8); gridPad.PaddingLeft = UDim.new(0, 8); gridPad.PaddingRight = UDim.new(0, 8); gridPad.PaddingBottom = UDim.new(0, 8); gridPad.Parent = grid
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 112, 0, 152)
gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

local rewardsPage = Instance.new("ScrollingFrame")
rewardsPage.Name = "RewardsPage"
rewardsPage.BackgroundColor3 = Color3.fromRGB(255, 248, 232)
rewardsPage.Size = grid.Size
rewardsPage.Position = grid.Position
rewardsPage.ScrollBarThickness = 6
rewardsPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
rewardsPage.CanvasSize = UDim2.new()
rewardsPage.BorderSizePixel = 0
rewardsPage.Visible = false
rewardsPage.Parent = main
corner(rewardsPage, 12)
local rpPad = Instance.new("UIPadding"); rpPad.PaddingTop = UDim.new(0, 10); rpPad.PaddingLeft = UDim.new(0, 10); rpPad.PaddingRight = UDim.new(0, 14); rpPad.PaddingBottom = UDim.new(0, 10); rpPad.Parent = rewardsPage
local rpLayout = Instance.new("UIListLayout"); rpLayout.Padding = UDim.new(0, 10); rpLayout.SortOrder = Enum.SortOrder.LayoutOrder; rpLayout.Parent = rewardsPage


-- ============ แสดงผล ============
local info -- { fish = { [id] = {n,size,star} }, zones = {}, all }
local seenCount = nil -- จำนวนปลาที่เห็นในสมุดตอนเปิดล่าสุด (ไว้โชว์จุดแดง)

local function caughtCount(tabId)
	local have, total = 0, 0
	for _, id in ipairs(listFor(tabId or "all")) do
		total += 1
		if info and info.fish[id] then have += 1 end
	end
	return have, total
end

local function makeCard(fishId, order)
	local fish = Config.Fish[fishId]
	local rec = info and info.fish[fishId]
	local color, tier = tierColor(fish.Rarity)
	local card = Instance.new("Frame")
	card.Name = fishId
	card.Selectable = true -- จอยเลือกการ์ดได้ (เลือกแล้วรายการเลื่อนตาม ดูปลาครบทุกตัว)
	card.LayoutOrder = order
	card.BackgroundColor3 = rec and Color3.new(1, 1, 1) or Color3.fromRGB(236, 238, 242)
	card.Parent = grid
	corner(card, 10)
	RarityFrame.Apply(card, fish.Rarity, 10)
	local pic = Instance.new("Frame")
	pic.Size = UDim2.new(1, -10, 0, 66)
	pic.Position = UDim2.new(0, 5, 0, 5)
	pic.BackgroundColor3 = rec and Color3.fromRGB(215, 238, 248) or Color3.fromRGB(205, 210, 220)
	pic.Parent = card
	corner(pic, 8)
	local vp = ItemPreview.Create(pic, "Fish_" .. fishId)
	if vp and not rec then
		vp.ImageColor3 = Color3.new(0, 0, 0) -- เงาดำ ยังไม่เคยจับ
		vp.ImageTransparency = 0.15
	elseif not vp then
		local icon = label(pic, rec and "🐟" or "❔", 30)
		icon.Size = UDim2.new(1, 0, 1, 0)
	end
	local zone = Config.Zones[fish.Zone]
	local name = label(card, rec and Config.FishName(fishId, lang) or "???", 13, COLOR_TEXT, true)
	name.Size = UDim2.new(1, -8, 0, 18)
	name.Position = UDim2.new(0, 4, 0, 72)
	local tierLabel = label(card, PetRarity.NameOf(fish.Rarity, lang), 11, color, true)
	tierLabel.Size = UDim2.new(1, -8, 0, 14)
	tierLabel.Position = UDim2.new(0, 4, 0, 89)
	local detail
	local festival = fish.EventOnly and Config.FestivalName(fishId, lang) or nil -- ปลาอีเวนต์บอกว่าเป็นของเทศกาลไหน
	if rec and (rec.n or 1) == 0 then
		-- ปลดล็อกด้วย Game Pass ผ่านทันที ยังไม่เคยตกเอง
		detail = tr("⚡ ปลดล็อกด้วยพาส\nยังไม่เคยตกเอง", "⚡ Unlocked by pass\nNot caught yet")
	elseif rec then
		detail = string.rep("⭐", rec.star or 1) .. (festival and ("\n" .. festival) or "") -- ไม่แสดงน้ำหนัก/จำนวนที่ตกได้แล้ว (ผู้ใช้สั่ง 2026-11-06)
	else
		if fish.Junk then
			detail = tr("🌊 ทุกแหล่งน้ำ\nยังไม่เคยเก็บ", "🌊 Any water\nNot collected yet")
		elseif fish.EventOnly then
			-- ปลาอีเวนต์ที่อยู่เฉพาะแหล่งน้ำ (เช่น หมึกผีน้อย = ทะเล) บอกแหล่งน้ำนั้น ไม่ใช่ "ทุกแหล่งน้ำ"
			detail = (zone and (zone.Icon .. " " .. Config.ZoneName(fish.Zone, lang)) or tr("🌊 ทุกแหล่งน้ำ", "🌊 Any water")) .. (festival and ("\n" .. festival) or tr("\n🎉 เฉพาะช่วงอีเวนต์", "\n🎉 Event time only"))
		else
			detail = (zone and (zone.Icon .. " " .. Config.ZoneName(fish.Zone, lang)) or "") .. (fish.Night and tr("\n🌙 ออกกลางคืน", "\n🌙 Night only") or tr("\nยังไม่เคยจับ", "\nNot caught yet"))
		end
	end
	local det = label(card, detail, 10, COLOR_SUB)
	det.Size = UDim2.new(1, -8, 0, 30)
	det.Position = UDim2.new(0, 4, 0, 105)
	det.TextYAlignment = Enum.TextYAlignment.Top
	if not rec and (Config.INDEX.FirstCatch[fish.Rarity] or 0) > 0 then
		local bonus = label(card, "🆕 +" .. commas(Config.INDEX.FirstCatch[fish.Rarity] or 0), 10, Color3.fromRGB(220, 80, 110), true)
		bonus.Size = UDim2.new(1, -8, 0, 14)
		bonus.Position = UDim2.new(0, 4, 0, 134)
	end
end

-- ============ หน้ารางวัลนักสะสม ============
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 150)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 90)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 160)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(110, 190, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 120, 150)),
})
local spinModels = {}    -- { model, baseCFrame }
local spinGradients = {} -- UIGradient ที่หมุนวน (ขอบรุ้ง)

local function bar(parent, frac, color, pos, size, text)
	local back = Instance.new("Frame")
	back.Position = pos
	back.Size = size
	back.BackgroundColor3 = Color3.fromRGB(230, 222, 210)
	back.Parent = parent
	corner(back, 8)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0)
	fill.BackgroundColor3 = color
	fill.Parent = back
	corner(fill, 8)
	if text then
		local t = label(back, text, 11, Color3.fromRGB(60, 45, 30), true)
		t.Size = UDim2.new(1, 0, 1, 0)
		t.ZIndex = 3
	end
	return back
end

local function pill(parent, text, bg, fg)
	local p = label(parent, text, 12, fg or Color3.new(1, 1, 1), true)
	p.BackgroundTransparency = 0
	p.BackgroundColor3 = bg
	p.AutomaticSize = Enum.AutomaticSize.X
	p.Size = UDim2.new(0, 0, 0, 24)
	p.TextWrapped = false
	corner(p, 12)
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10); pad.Parent = p
	return p
end

-- ปุ่ม "ผ่านทันที" (Game Pass, FishingConfig.INDEX.SkipPass): ราคาดึงจาก Roblox ครั้งเดียว
local skipPrice = nil
local skipFetching = false
local skipButton = nil
local function skipText()
	return tr("⚡ ผ่านทันที", "⚡ Skip now") .. (skipPrice and ("  " .. commas(skipPrice) .. " R$") or "")
end
-- ป้ายราคาในปุ่มใหญ่ (2026-10-11 ปุ่มย้ายไปมุมขวาบนของการ์ดนาก แยกเป็น หัวข้อ / ราคา / คำอธิบาย)
local function skipPriceText()
	return skipPrice and (commas(skipPrice) .. " R$") or "R$"
end
local function fetchSkipPrice(id)
	if skipPrice or skipFetching then return end
	skipFetching = true
	task.spawn(function()
		local ok, product = pcall(function() return MarketplaceService:GetProductInfo(id, Enum.InfoType.GamePass) end)
		skipFetching = false
		if ok and product and product.PriceInRobux then
			skipPrice = product.PriceInRobux
			local priceLabel = skipButton and skipButton.Parent and skipButton:FindFirstChild("Price")
			if priceLabel then priceLabel.Text = skipPriceText() end
		end
	end)
end

local function renderRewards()
	for _, c in ipairs(rewardsPage:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	spinModels, spinGradients = {}, {}
	local have, total = caughtCount(nil)
	local petCount = Config.INDEX.PetReward.Count
	local petDone = info and (info.petReward or have >= petCount)

	-- 1) รางวัลใหญ่: นากน้อยนักตกปลา
	local big = Instance.new("Frame")
	big.Name = "OtterReward"
	big.LayoutOrder = 1
	big.Size = UDim2.new(1, 0, 0, 176)
	big.BackgroundColor3 = Color3.new(1, 1, 1)
	big.Parent = rewardsPage
	corner(big, 16)
	local bg = Instance.new("UIGradient")
	bg.Rotation = 20
	bg.Color = ColorSequence.new(Color3.fromRGB(255, 244, 205), Color3.fromRGB(255, 222, 238))
	bg.Parent = big
	local bigStroke = Instance.new("UIStroke"); bigStroke.Thickness = 4; bigStroke.Color = Color3.new(1, 1, 1); bigStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; bigStroke.Parent = big
	local strokeGrad = Instance.new("UIGradient"); strokeGrad.Color = RAINBOW; strokeGrad.Parent = bigStroke
	table.insert(spinGradients, strokeGrad)
	-- วงแสงหลังตัวนาก
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.new(0, 92, 0.5, 4)
	glow.Size = UDim2.new(0, 150, 0, 150)
	glow.BackgroundColor3 = Color3.fromRGB(255, 225, 120)
	glow.BackgroundTransparency = 0.35
	glow.Parent = big
	corner(glow, 75)
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 230), Color3.fromRGB(255, 200, 90))
	glowGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) })
	glowGrad.Parent = glow
	table.insert(spinGradients, glowGrad)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = glow.Position
	vp.Size = UDim2.new(0, 160, 0, 160)
	vp.Ambient = Color3.fromRGB(210, 210, 210)
	vp.LightDirection = Vector3.new(-0.5, -1, -1)
	vp.ZIndex = 2
	vp.Parent = big
	local petFolder = ReplicatedStorage:FindFirstChild("PetPreviewModels")
	local petTemplate = petFolder and petFolder:FindFirstChild(Config.INDEX.PetReward.Pet)
	if petTemplate then
		local m = petTemplate:Clone()
		m.Parent = vp
		local cf, size = m:GetBoundingBox()
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.Parent = vp
		vp.CurrentCamera = cam
		local dist = size.Y / 2 / math.tan(math.rad(15)) * 1.25
		cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, size.Y * 0.1, dist), cf.Position)
		table.insert(spinModels, { m, m:GetPivot() })
		if not petDone then vp.ImageColor3 = Color3.fromRGB(255, 255, 255) end
	end
	local tag = pill(big, tr("⭐ รางวัลใหญ่", "⭐ Grand Prize"), Color3.fromRGB(255, 150, 40))
	tag.Position = UDim2.new(0, 10, 0, 8)
	tag.ZIndex = 3
	local legendColor = PetRarity.Get("Legendary").Color
	local name = label(big, tr("🦦 นากน้อยนักตกปลา", "🦦 Little Angler Otter"), 20, legendColor, true)
	name.Font = Enum.Font.GothamBlack
	name.Position = UDim2.new(0, 180, 0, 12)
	name.Size = UDim2.new(1, -196, 0, 26)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local sub = label(big, tr("สัตว์เลี้ยงระดับตำนาน · หาไม่ได้จากตู้สุ่ม!", "A Legendary pet · not available from the gacha!"), 12, Color3.fromRGB(170, 90, 40), true)
	sub.Position = UDim2.new(0, 180, 0, 38)
	sub.Size = UDim2.new(1, -196, 0, 16)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local perks = label(big, tr("🎣 เดินไปริมน้ำใกล้เรา ตกปลาเองได้เลย\n🐟 ไม่ต้องถือเบ็ด ปลาเข้ากระเป๋าเรา (AFK ได้)\n🍀 นำโชค x15 ตอนปลูกผัก", "🎣 Fishes on its own at the water near you\n🐟 No rod needed, fish go to your bag (AFK friendly)\n🍀 Luck x15 when planting"), 12, COLOR_TEXT)
	perks.Position = UDim2.new(0, 180, 0, 58)
	perks.Size = UDim2.new(1, -196, 0, 50)
	perks.TextXAlignment = Enum.TextXAlignment.Left
	perks.TextYAlignment = Enum.TextYAlignment.Top
	bar(big, petDone and 1 or have / petCount, petDone and Color3.fromRGB(110, 200, 90) or Color3.fromRGB(255, 170, 60),
		UDim2.new(0, 180, 0, 116), UDim2.new(1, -330, 0, 20), string.format(tr("สะสมปลา %d/%d ชนิด", "Collected %d/%d species"), math.min(have, petCount), petCount))
	local status = pill(big, petDone and tr("✅ ได้รับแล้ว!", "✅ Received!") or string.format(tr("อีก %d ชนิด!", "%d more to go!"), petCount - have),
		petDone and Color3.fromRGB(80, 180, 90) or Color3.fromRGB(235, 80, 110))
	status.AnchorPoint = Vector2.new(1, 0)
	status.Position = UDim2.new(1, -14, 0, 114)
	status.TextSize = 13
	local how = label(big, petDone and tr("เปิดเมนู 🐾 เพื่อพานากออกมาช่วยตกปลาได้เลย", "Open the 🐾 menu to bring the otter out to fish") or tr("จับปลาให้ครบทุกชนิดในสมุด แล้วนากจะเข้าเมนู 🐾 ให้อัตโนมัติ", "Catch every species in the book and the otter joins your 🐾 menu automatically"), 11, COLOR_SUB)
	how.Position = UDim2.new(0, 180, 0, 142)
	how.Size = UDim2.new(1, -196, 0, 18)
	how.TextXAlignment = Enum.TextXAlignment.Left
	-- ยังสะสมไม่ครบ + ยังไม่มีพาส = ปุ่ม "ผ่านทันที" (จ่าย Robux ปลดล็อกปลาทุกชนิด + รับรางวัลทั้งหมด)
	skipButton = nil
	local skip = info and info.skipPass
	-- ดูหน้าตาปุ่มใน Studio: ตั้ง Attribute "DevFishSkipPreview" = true บนตัวผู้เล่น (ฝั่งเครื่อง) ปุ่มขึ้นแม้สมุดครบ/ยังไม่มี id
	local preview = game:GetService("RunService"):IsStudio() and player:GetAttribute("DevFishSkipPreview") == true
	if skip and (preview or (skip.id > 0 and not skip.owned and not player:GetAttribute("FishSkipPass") and have < total)) then
		how.Text = tr("จับปลาให้ครบทุกชนิด หรือกดผ่านทันที ได้ปลาครบ + รางวัลทั้งหมดเลย", "Catch every species, or skip now to get all fish + every reward")
		-- 2026-10-11 (ผู้ใช้ขอ): ปุ่มย้ายจากมุมขวาล่าง (160x28) ไปมุมขวาบนของการ์ด ใหญ่และเด่นขึ้น (164x92 ไล่สีทอง-ส้ม ขอบขาว)
		-- ข้อความด้านซ้าย (ชื่อ/คำอธิบาย/ความสามารถ) หดความกว้างให้ไม่ทับปุ่ม
		local BUY_W, BUY_H = 164, 92
		for _, textLabel in ipairs({ name, sub, perks }) do
			textLabel.Size = UDim2.new(1, -196 - BUY_W - 10, 0, textLabel.Size.Y.Offset)
			textLabel.TextTruncate = Enum.TextTruncate.AtEnd
		end
		local buy = Instance.new("TextButton")
		buy.Name = "SkipPassButton"
		buy.Text = ""
		buy.BackgroundColor3 = Color3.new(1, 1, 1)
		buy.AnchorPoint = Vector2.new(1, 0)
		buy.Position = UDim2.new(1, -14, 0, 12)
		buy.Size = UDim2.new(0, BUY_W, 0, BUY_H)
		buy.AutoButtonColor = true
		buy.Selectable = true
		buy.ZIndex = 3
		buy.Parent = big
		corner(buy, 16)
		local buyGrad = Instance.new("UIGradient")
		buyGrad.Rotation = 90
		buyGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 70)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 132, 40)),
		})
		buyGrad.Parent = buy
		local bs = Instance.new("UIStroke"); bs.Thickness = 3; bs.Color = Color3.new(1, 1, 1); bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; bs.Parent = buy
		local function buyLine(lineName, text, y, height, size, color, font)
			local l = Instance.new("TextLabel")
			l.Name = lineName
			l.BackgroundTransparency = 1
			l.Position = UDim2.new(0, 4, 0, y)
			l.Size = UDim2.new(1, -8, 0, height)
			l.Font = font
			l.TextSize = size
			l.TextColor3 = color
			l.TextStrokeColor3 = Color3.fromRGB(150, 70, 10)
			l.Text = text
			l.ZIndex = 4
			l.Parent = buy
			return l
		end
		local buyTitle = buyLine("Title", tr("⚡ ผ่านทันที", "⚡ Skip now"), 8, 28, 22, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
		buyTitle.TextStrokeTransparency = 0.25
		local buyPrice = buyLine("Price", skipPriceText(), 38, 24, 18, Color3.fromRGB(110, 55, 0), Enum.Font.GothamBlack)
		buyPrice.TextStrokeTransparency = 1
		local buyNote = buyLine("Note", tr("ปลาครบ + รางวัลทั้งหมด", "All fish + every reward"), 64, 18, 11, Color3.fromRGB(110, 55, 0), Enum.Font.GothamBold)
		buyNote.TextStrokeTransparency = 1
		skipButton = buy
		if skip.id > 0 then fetchSkipPrice(skip.id) end
		buy.Activated:Connect(function()
			if skip.id > 0 then MarketplaceService:PromptGamePassPurchase(player, skip.id) end
		end)
	end

	-- 2) รางวัลจับครบแต่ละแหล่งน้ำ
	local head = label(rewardsPage, tr("💰 จับปลาให้ครบแต่ละแหล่งน้ำ", "💰 Catch every fish in each water"), 14, COLOR_TEXT, true)
	head.LayoutOrder = 2
	head.Size = UDim2.new(1, 0, 0, 20)
	head.TextXAlignment = Enum.TextXAlignment.Left
	local row = Instance.new("Frame")
	row.LayoutOrder = 3
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 118)
	row.Parent = rewardsPage
	local rowGrid = Instance.new("UIGridLayout")
	rowGrid.CellSize = UDim2.new(0.25, -8, 1, 0)
	rowGrid.CellPadding = UDim2.new(0, 10, 0, 0)
	rowGrid.SortOrder = Enum.SortOrder.LayoutOrder
	rowGrid.Parent = row
	for i, z in ipairs(Config.ZONE_ORDER) do
		local zone = Config.Zones[z]
		local h, t = caughtCount(z)
		local done = info and info.zones[z]
		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.BackgroundColor3 = done and Color3.fromRGB(225, 248, 225) or Color3.new(1, 1, 1)
		card.Parent = row
		corner(card, 12)
		local cs = Instance.new("UIStroke"); cs.Thickness = 2; cs.Color = done and Color3.fromRGB(90, 190, 100) or Color3.fromRGB(240, 190, 80); cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; cs.Parent = card
		local icon = label(card, zone.Icon, 26)
		icon.Size = UDim2.new(1, 0, 0, 30)
		icon.Position = UDim2.new(0, 0, 0, 6)
		local zn = label(card, Config.ZoneName(z, lang), 13, COLOR_TEXT, true)
		zn.Size = UDim2.new(1, 0, 0, 16)
		zn.Position = UDim2.new(0, 0, 0, 36)
		bar(card, h / math.max(1, t), done and Color3.fromRGB(110, 200, 90) or Color3.fromRGB(90, 190, 230), UDim2.new(0, 8, 0, 56), UDim2.new(1, -16, 0, 16), h .. "/" .. t)
		local rw = label(card, done and tr("✅ ได้แล้ว", "✅ Done") or ("💰 " .. commas(Config.INDEX.ZoneReward[z] or 0)), 15, done and Color3.fromRGB(60, 150, 70) or Color3.fromRGB(200, 130, 10), true)
		rw.Font = Enum.Font.GothamBlack
		rw.Size = UDim2.new(1, 0, 0, 22)
		rw.Position = UDim2.new(0, 0, 0, 82)
	end

	-- 3) ครบทั้งเล่ม
	local full = Instance.new("Frame")
	full.LayoutOrder = 4
	full.Size = UDim2.new(1, 0, 0, 74)
	full.BackgroundColor3 = Color3.new(1, 1, 1)
	full.Parent = rewardsPage
	corner(full, 14)
	local fg = Instance.new("UIGradient"); fg.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255), Color3.fromRGB(245, 235, 255)); fg.Parent = full
	local fs = Instance.new("UIStroke"); fs.Thickness = 2.5; fs.Color = Color3.fromRGB(150, 120, 240); fs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; fs.Parent = full
	local ft = label(full, tr("📖 สะสมครบทั้งเล่ม " .. total .. " ชนิด", "📖 Complete the whole book: " .. total .. " species"), 15, COLOR_TEXT, true)
	ft.Position = UDim2.new(0, 14, 0, 8)
	ft.Size = UDim2.new(1, -170, 0, 22)
	ft.TextXAlignment = Enum.TextXAlignment.Left
	bar(full, have / math.max(1, total), Color3.fromRGB(150, 120, 240), UDim2.new(0, 14, 0, 38), UDim2.new(1, -180, 0, 18), have .. "/" .. total)
	local fr = label(full, (info and info.all) and tr("✅ ได้แล้ว", "✅ Done") or ("💰 " .. commas(Config.INDEX.AllReward)), 22, (info and info.all) and Color3.fromRGB(60, 150, 70) or Color3.fromRGB(200, 130, 10), true)
	fr.Font = Enum.Font.GothamBlack
	fr.AnchorPoint = Vector2.new(1, 0.5)
	fr.Position = UDim2.new(1, -14, 0.5, 0)
	fr.Size = UDim2.new(0, 150, 0, 30)
	fr.TextXAlignment = Enum.TextXAlignment.Right

	-- 4) โบนัสชนิดใหม่
	local fc = Config.INDEX.FirstCatch
	local tip = label(rewardsPage, string.format(tr("🆕 จับชนิดใหม่ครั้งแรกได้โบนัสทันที: ธรรมดา +%s · หายาก +%s · ตำนาน +%s · ลับ +%s", "🆕 First catch of a new species gives a bonus: Common +%s · Rare +%s · Legendary +%s · Secret +%s"),
		commas(fc.Common), commas(fc.Rare), commas(fc.Legendary), commas(fc.Secret)), 12, COLOR_SUB, true)
	tip.LayoutOrder = 5
	tip.Size = UDim2.new(1, 0, 0, 20)
end

local function render()
	for _, c in ipairs(grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	grid.Visible = currentTab ~= "rewards"
	rewardsPage.Visible = currentTab == "rewards"
	local have, total = caughtCount(nil)
	progressText.Text = have .. "/" .. total
	barFill.Size = UDim2.new(total > 0 and have / total or 0, 0, 1, 0)
	for _, tab in ipairs(TABS) do
		local b = tabButtons[tab.id]
		local h, t = caughtCount(tab.id)
		local done = tab.id ~= "all" and info and info.zones[tab.id]
		b.Text = tab.icon .. " " .. tab.name .. " " .. h .. "/" .. t .. (done and " ✅" or "")
		b.BackgroundColor3 = tab.id == currentTab and COLOR_TAB_ON or COLOR_TAB_OFF
		b.TextColor3 = tab.id == currentTab and Color3.new(1, 1, 1) or COLOR_TEXT
	end
	if currentTab == "rewards" then
		rewardText.Text = tr("🏆 สะสมปลาให้ครบเพื่อรับรางวัลพิเศษ! ได้ครบเมื่อไหร่ รางวัลเข้าให้อัตโนมัติ", "🏆 Collect every fish for special rewards! They are given automatically when you finish")
		renderRewards()
		-- จอยเลือกแถวรางวัลได้ (เลื่อนดูรางวัลทั้งหมด)
		for _, row in ipairs(rewardsPage:GetChildren()) do
			if row:IsA("Frame") then row.Selectable = true end
		end
		return
	end
	if currentTab == "all" then
		local fc = Config.INDEX.FirstCatch
		local have = caughtCount(nil)
		local petCount = Config.INDEX.PetReward.Count
		rewardText.Text = string.format(tr("🆕 ชนิดใหม่ +%s~%s · 🦦 ครบทุกชนิดได้นาก%s · 🎁 ครบเล่ม +%s%s", "🆕 New species +%s~%s · 🦦 Collect all for the otter%s · 🎁 Full book +%s%s"),
			commas(fc.Common), commas(fc.Secret), ((info and info.petReward) or have >= petCount) and " ✅" or (" (" .. have .. "/" .. petCount .. ")"),
			commas(Config.INDEX.AllReward), (info and info.all) and " ✅" or "")
	elseif currentTab == "junk" then
		rewardText.Text = tr("🗑️ ขยะที่ตกได้จากน้ำ ขายได้นิดหน่อย · เบ็ด/เหยื่อดีขยะน้อยลง (ไม่นับในสมุด)", "🗑️ Junk fished out of the water, sells for a little · better rods/bait mean less junk (not counted in the book)")
	elseif currentTab == "event" then
		local _, event = Config.ActiveEventFish()
		rewardText.Text = event and (tr("🎉 ตอนนี้: ", "🎉 Now: ") .. (lang == "en" and (event.NameEn or event.Name) or event.Name) .. tr(" · ปลาอีเวนต์ตกได้เฉพาะช่วงเทศกาล (ไม่นับในสมุดครบเล่ม)", " · event fish only appear during their festival (not counted in the full book)"))
			or tr("🎉 ปลาอีเวนต์ออกเฉพาะช่วงอีเวนต์ (ไม่นับในสมุดครบเล่ม) · ตอนนี้ไม่มีอีเวนต์", "🎉 Event fish only appear during events (not counted in the full book) · no event right now")
	else
		local zone = Config.Zones[currentTab]
		local reward = Config.INDEX.ZoneReward[currentTab] or 0
		local zoneName = Config.ZoneName(currentTab, lang)
		rewardText.Text = (info and info.zones[currentTab]) and tr("✅ รับรางวัลจับครบ" .. zone.Name .. "แล้ว (+" .. commas(reward) .. " 💰)", "✅ Claimed the " .. zoneName .. " reward (+" .. commas(reward) .. " 💰)")
			or tr("🎁 จับปลา" .. zone.Name .. "ให้ครบทุกชนิด รับ +" .. commas(reward) .. " 💰", "🎁 Catch every fish in the " .. zoneName .. " for +" .. commas(reward) .. " 💰")
	end
	for i, id in ipairs(listFor(currentTab)) do makeCard(id, i) end
end

for i, tab in ipairs(TABS) do
	local b = Instance.new("TextButton")
	b.Name = "Tab_" .. tab.id
	b.LayoutOrder = i
	b.Size = UDim2.new(1 / #TABS, -5, 1, 0)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.Selectable = true
	b.Parent = tabBar
	corner(b, 10)
	tabButtons[tab.id] = b
	b.Activated:Connect(function()
		currentTab = tab.id
		render()
	end)
end

rewardsButton.Activated:Connect(function()
	currentTab = "rewards"
	render()
end)

-- ขยับของหน้ารางวัล: ปุ่มทองวิบวับ + ขอบรุ้งหมุน + นากส่ายตัว (เฉพาะตอนเปิดหน้าต่าง)
game:GetService("RunService").RenderStepped:Connect(function()
	if not main.Visible then return end
	local t = os.clock()
	rbGrad.Offset = Vector2.new(((t * 0.6) % 2) - 1, 0)
	rbScale.Scale = currentTab == "rewards" and 1 or (1 + math.abs(math.sin(t * 2.5)) * 0.05)
	if currentTab ~= "rewards" then return end
	for _, g in ipairs(spinGradients) do g.Rotation = (t * 60) % 360 end
	for _, entry in ipairs(spinModels) do
		if entry[1].Parent then entry[1]:PivotTo(entry[2] * CFrame.Angles(0, math.sin(t * 1.2) * 0.6, 0)) end
	end
end)

local loading = false
local function refresh()
	if loading then return end
	loading = true
	local ok, res = pcall(function() return request:InvokeServer("info") end)
	loading = false
	if ok and res and res.ok then
		info = res
		render()
	end
end

local function setOpen(open)
	main.Visible = open
	if open then
		newDot.Visible = false
		seenCount = player:GetAttribute("FishIndexCount")
		render()
		task.spawn(refresh)
	end
end
openButton.Activated:Connect(function() setOpen(not main.Visible) end)
local openFishIndexEvent = Instance.new("BindableEvent")
openFishIndexEvent.Name = "OpenFishIndex" -- MoreMenuGui เรียก
openFishIndexEvent.Parent = screenGui
openFishIndexEvent.Event:Connect(function() setOpen(not main.Visible) end)
closeButton.Activated:Connect(function() setOpen(false) end)

-- จุดแดงบนปุ่ม: จำนวนปลาในสมุดเพิ่มจากที่เห็นล่าสุด
player:GetAttributeChangedSignal("FishIndexCount"):Connect(function()
	local n = player:GetAttribute("FishIndexCount")
	if seenCount == nil then seenCount = n return end
	if main.Visible then
		seenCount = n
		task.spawn(refresh)
	elseif n and n > seenCount then
		newDot.Visible = true
	end
end)
seenCount = player:GetAttribute("FishIndexCount")

-- ซื้อ Game Pass ผ่านทันทีสำเร็จ (เซิร์ฟเวอร์ตั้ง Attribute FishSkipPass) = โหลดสมุดใหม่ ปุ่มหาย ปลา/รางวัลครบ
player:GetAttributeChangedSignal("FishSkipPass"):Connect(function()
	task.delay(1, function()
		if main.Visible then refresh() end
	end)
end)

-- ============ จอย ============
-- เปิดด้วยจอย = เลือกแท็บที่เปิดอยู่ · ⬆️⬇️◀▶ เลือกแท็บ/การ์ดปลา (รายการเลื่อนตาม) · LB/RB เปลี่ยนแท็บ · B ปิด
-- การ์ด/แถวรางวัลถูกสร้างใหม่ทุกครั้งที่วาดใหม่ จึงจำชื่อที่เลือกไว้แล้วเลือกคืนให้
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function usingGamepad() return GAMEPAD_INPUTS[UserInputService:GetLastInputType()] == true end
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(main)
end
local function currentTabButton()
	return currentTab == "rewards" and rewardsButton or tabButtons[currentTab]
end

-- เลื่อนรายการให้เห็นสิ่งที่เลือก (CanvasPosition เป็นหน่วยก่อนย่อด้วย UIScale)
local function scrollIntoView(obj)
	local scroller = obj:FindFirstAncestorWhichIsA("ScrollingFrame")
	if not scroller then return end
	local scale = uiScale.Scale
	local top = (obj.AbsolutePosition.Y - scroller.AbsolutePosition.Y) / scale
	local bottom = top + obj.AbsoluteSize.Y / scale
	local view = scroller.AbsoluteSize.Y / scale
	if top < 0 then
		scroller.CanvasPosition = Vector2.new(0, math.max(0, scroller.CanvasPosition.Y + top - 8))
	elseif bottom > view then
		scroller.CanvasPosition = Vector2.new(0, scroller.CanvasPosition.Y + bottom - view + 8)
	end
end

local lastName, lastParent = nil, nil
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then
		lastName, lastParent = sel.Name, sel.Parent
		scrollIntoView(sel)
	end
end)

local function switchTab(step)
	local ids = {}
	for _, tab in ipairs(TABS) do table.insert(ids, tab.id) end
	table.insert(ids, "rewards")
	local index = table.find(ids, currentTab) or 1
	currentTab = ids[(index - 1 + step) % #ids + 1]
	render()
	GuiService.SelectedObject = currentTabButton()
end

main:GetPropertyChangedSignal("Visible"):Connect(function()
	if main.Visible then
		if usingGamepad() then
			task.defer(function()
				if main.Visible and not selectionInside() then GuiService.SelectedObject = currentTabButton() end
			end)
		end
	else
		if selectionInside() then GuiService.SelectedObject = nil end
		lastName = nil
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if not main.Visible then return end
	if input.KeyCode == Enum.KeyCode.ButtonB and selectionInside() then
		setOpen(false)
	elseif (input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1) and selectionInside() then
		switchTab(input.KeyCode == Enum.KeyCode.ButtonL1 and -1 or 1)
	end
end)

-- สิ่งที่เลือกอยู่ถูกลบ (วาดใหม่) = เลือกชื่อเดิมคืน (การ์ดปลาตัวเดิม) หรือแท็บที่เปิดอยู่
game:GetService("RunService").Heartbeat:Connect(function()
	if not (main.Visible and lastName and usingGamepad()) then return end
	local sel = GuiService.SelectedObject
	if sel ~= nil then
		if not sel:IsDescendantOf(main) then lastName = nil end
		return
	end
	local target = lastParent and lastParent.Parent and lastParent:FindFirstChild(lastName)
	if not (target and target:IsA("GuiObject") and target.Selectable) then
		for _, scroller in ipairs({ grid, rewardsPage }) do
			local found = scroller:FindFirstChild(lastName)
			if found and found:IsA("GuiObject") and found.Selectable then target = found end
		end
	end
	GuiService.SelectedObject = target or currentTabButton()
end)

-- กรอบทองตอนเลือก (เหมือนหน้าต่างอื่น) ติดให้ปุ่ม การ์ดปลา และแถวรางวัล (รวมที่สร้างใหม่ทีหลัง)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = selectBox
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox
end
local function styleSelectable(obj)
	if obj:IsA("GuiObject") and (obj:IsA("GuiButton") or obj.Parent == grid or obj.Parent == rewardsPage) then
		obj.SelectionImageObject = selectBox
	end
end
for _, d in ipairs(main:GetDescendants()) do styleSelectable(d) end
main.DescendantAdded:Connect(styleSelectable)
