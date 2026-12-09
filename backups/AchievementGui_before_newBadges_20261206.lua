-- BACKUP 20261206: game.StarterPlayer.StarterPlayerScripts.AchievementGui before 'newBadges' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- AchievementGui: หน้าต่างเหรียญตรา (2026-11-04) ข้อมูลจากเซิร์ฟเวอร์ AchievementService (RemoteFunction AchievementRequest)
-- เปิดจากเมนู ☰ (MoreMenuGui ยิง BindableEvent "OpenAchievement") · แสดงตราทุกอันตามหมวด พร้อมหลอดความคืบหน้า
-- จอย: การ์ดเลือกได้ (▲▼ เลื่อนรายการ) · B ปิด · เปิดด้วยจอย = เลือกการ์ดแรกให้
-- ทดสอบใน Studio: เซิร์ฟเวอร์ตั้ง Attribute DevOpenAchievement = true บนผู้เล่น = เปิดหน้าต่าง

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("AchievementConfig"))
if not Config.ENABLED then return end

local player = Players.LocalPlayer
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 255, 255)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(135, 110, 95)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_BAR_BG = Color3.fromRGB(238, 228, 216)
local COLOR_BAR = Color3.fromRGB(255, 190, 60)
local COLOR_DONE = Color3.fromRGB(105, 195, 95)
local COLOR_LOCKED = Color3.fromRGB(135, 135, 135)
local WHITE = Color3.fromRGB(255, 255, 255)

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
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local playerGui = player:WaitForChild("PlayerGui")
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AchievementGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 50 -- เหนือปุ่มในจอ เหมือน CropBookGui
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.Parent = playerGui
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenAchievement"
openEvent.Parent = screenGui

-- ============ หน้าต่าง ============
local WIDTH, HEIGHT = 540, 460
local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.Visible = false
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = screenGui
corner(main, 16)
do local s = Instance.new("UIStroke"); s.Color = COLOR_BORDER; s.Thickness = 2.5; s.Parent = main end
local uiScale = Instance.new("UIScale"); uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local area = screenGui.AbsoluteSize
	if area.X < 2 then area = camera.ViewportSize end
	if area.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((area.X - 16) / WIDTH, (area.Y - 12) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local title = label(main, tr("🏅 เหรียญตรา", "🏅 Badges"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(0, 180, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
local progressText = label(main, "", 14, COLOR_SUB, true)
progressText.Size = UDim2.new(0, 270, 0, 36)
progressText.Position = UDim2.new(0, 200, 0, 8)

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
corner(closeButton, 8)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Size = UDim2.new(1, -24, 1, -64)
list.Position = UDim2.new(0, 12, 0, 54)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Selectable = false
list.Parent = main
local LIST_PAD = 4
do
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, LIST_PAD), UDim.new(0, LIST_PAD)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, LIST_PAD), UDim.new(0, 12)
	pad.Parent = list
end
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 8)
layout.Parent = list

-- AbsoluteContentSize เป็นพิกเซลหลังย่อ ต้องหารด้วย UIScale ไม่งั้นจอเล็กเลื่อนไม่ถึงท้าย
local function syncCanvas()
	local scale = math.max(uiScale.Scale, 0.01)
	list.CanvasSize = UDim2.new(0, 0, 0, math.ceil(layout.AbsoluteContentSize.Y / scale) + LIST_PAD * 2)
end
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncCanvas)
uiScale:GetPropertyChangedSignal("Scale"):Connect(syncCanvas)

-- กรอบทองตอนเลือก (จอย)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 12)
do local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox end
closeButton.SelectionImageObject = selectBox

local function usingGamepad()
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2 or t == Enum.UserInputType.Gamepad3 or t == Enum.UserInputType.Gamepad4
end

-- ============ วาดเนื้อหา ============
local function sortedLines()
	local out = {}
	for id, line in pairs(Config.Lines) do table.insert(out, { id = id, line = line }) end
	table.sort(out, function(a, b) return a.line.order < b.line.order end)
	return out
end

local function clearList()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local function badgeCard(order, line, tier, count, got)
	local reached = count >= tier.need
	-- ปุ่มเปล่าเพื่อให้จอยเลือกแล้วเลื่อนรายการตามได้
	local card = Instance.new("TextButton")
	card.Name = "Badge_" .. tostring(tier.id)
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, 84)
	card.BackgroundColor3 = COLOR_CARD
	card.Text = ""
	card.AutoButtonColor = false
	card.Selectable = true
	card.SelectionImageObject = selectBox
	card.Parent = list
	corner(card, 12)
	do
		local s = Instance.new("UIStroke")
		s.Color = got and COLOR_DONE or Color3.fromRGB(230, 215, 200)
		s.Thickness = got and 2 or 1.5
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = card
	end

	local image = Instance.new("ImageLabel")
	image.Name = "BadgeImage"
	image.BackgroundTransparency = 1
	image.Size = UDim2.new(0, 68, 0, 68)
	image.Position = UDim2.new(0, 8, 0, 8)
	image.Image = "rbxassetid://" .. tostring(tier.image)
	image.ImageColor3 = got and WHITE or COLOR_LOCKED
	image.ImageTransparency = got and 0 or 0.25
	image.Parent = card
	corner(image, 34)

	local name = label(card, tr(tier.th, tier.en), 16, COLOR_TEXT, true)
	name.Size = UDim2.new(1, -196, 0, 24)
	name.Position = UDim2.new(0, 86, 0, 8)
	local descText = string.format(tr(line.descTh, line.descEn), commas(tier.need))
	if (tier.coins or 0) > 0 then descText ..= "  ·  💰 " .. commas(tier.coins) end
	local desc = label(card, descText, 13, COLOR_SUB, false)
	desc.Size = UDim2.new(1, -100, 0, 20)
	desc.Position = UDim2.new(0, 86, 0, 31)

	local status = label(card, "", 13, COLOR_SUB, true)
	status.Size = UDim2.new(0, 100, 0, 24)
	status.Position = UDim2.new(1, -110, 0, 8)
	status.TextXAlignment = Enum.TextXAlignment.Right
	if got then
		status.Text = tr("✅ ได้แล้ว", "✅ Earned")
		status.TextColor3 = Color3.fromRGB(60, 150, 60)
	elseif reached then
		status.Text = tr("⏳ กำลังมอบ", "⏳ Awarding")
	else
		status.Text = commas(count) .. " / " .. commas(tier.need)
	end

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -100, 0, 12)
	barBg.Position = UDim2.new(0, 86, 0, 58)
	barBg.BackgroundColor3 = COLOR_BAR_BG
	barBg.BorderSizePixel = 0
	barBg.Parent = card
	corner(barBg, 6)
	local ratio = math.clamp(count / tier.need, 0, 1)
	if ratio > 0 then
		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		fill.BackgroundColor3 = got and COLOR_DONE or COLOR_BAR
		fill.BorderSizePixel = 0
		fill.Parent = barBg
		corner(fill, 6)
	end
end

local function render(info)
	clearList()
	local gotCount, total = 0, 0
	local order = 0
	local firstCard = nil
	for _, item in ipairs(sortedLines()) do
		local line = item.line
		local count = tonumber(info.c[item.id]) or 0
		order += 1
		local headerText = line.icon .. " " .. tr(line.th, line.en)
		if not line.hideTotal then headerText ..= "  ·  " .. tr("ยอดสะสม ", "Total ") .. commas(count) end
		local header = label(list, headerText, 16, COLOR_TEXT, true)
		header.Name = "Header_" .. item.id
		header.LayoutOrder = order
		header.Size = UDim2.new(1, 0, 0, 26)
		for _, tier in ipairs(line.Tiers) do
			local got = info.got[tostring(tier.id)] == true
			total += 1
			if got then gotCount += 1 end
			order += 1
			badgeCard(order, line, tier, count, got)
			if not firstCard then firstCard = list:FindFirstChild("Badge_" .. tostring(tier.id)) end
		end
	end
	progressText.Text = tr("ได้แล้ว ", "Earned ") .. gotCount .. " / " .. total
	syncCanvas()
	return firstCard
end

local function showMessage(text)
	clearList()
	progressText.Text = ""
	local l = label(list, text, 15, COLOR_SUB, true)
	l.Size = UDim2.new(1, 0, 0, 60)
	l.TextXAlignment = Enum.TextXAlignment.Center
end

local loadToken = 0
local function refresh(selectFirst)
	loadToken += 1
	local my = loadToken
	local request = remoteEvents:WaitForChild("AchievementRequest", 10)
	local ok, info = false, nil
	if request then ok, info = pcall(function() return request:InvokeServer("info") end) end
	if my ~= loadToken or not main.Visible then return end
	if not (ok and type(info) == "table" and info.ok) then
		showMessage(tr("ยังโหลดข้อมูลไม่เสร็จ ลองเปิดใหม่อีกครั้ง", "Still loading, please try again"))
		if selectFirst and usingGamepad() then GuiService.SelectedObject = closeButton end
		return
	end
	local first = render(info)
	if selectFirst and usingGamepad() then GuiService.SelectedObject = first or closeButton end
end

-- ============ เปิด / ปิด ============
local function closeWindow()
	main.Visible = false
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then GuiService.SelectedObject = nil end
end
local function openWindow()
	fit()
	main.Visible = true
	list.CanvasPosition = Vector2.zero
	refresh(true)
end

openEvent.Event:Connect(function()
	if main.Visible then closeWindow() else openWindow() end
end)
closeButton.Activated:Connect(closeWindow)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and main.Visible then closeWindow() end
end)

-- ============ ป๊อปอัปได้เหรียญตรา (2026-11-04 ผู้ใช้: ให้เด่นขึ้น) ============
-- แยก ScreenGui ให้อยู่เหนือหน้าต่างเกม · ไม่รับการกด ไม่บังการเล่น · ได้หลายตราพร้อมกัน = ขึ้นทีละอัน
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local POPUP_WIDTH, POPUP_HEIGHT = 380, 112
local POPUP_SHOW = 4.5 -- วินาทีที่ค้างบนจอ
local POPUP_Y = 58 -- ใต้แถวปุ่มด้านบน
local POPUP_SIZE = 0.8 -- ขนาดจริงเทียบกับแบบ (2026-11-04 ผู้ใช้: ลด 20%)
local POPUP_MARGIN = 12 -- ระยะจากขอบขวา
-- มุมบนขวา ใต้แถวปุ่ม เลื่อนเข้าจากขอบขวา
local POPUP_OFF = UDim2.new(1, POPUP_WIDTH + 20, 0, POPUP_Y)
local POPUP_ON = UDim2.new(1, -POPUP_MARGIN, 0, POPUP_Y)

local popupGui = Instance.new("ScreenGui")
popupGui.Name = "AchievementPopupGui"
popupGui.ResetOnSpawn = false
popupGui.DisplayOrder = 70
popupGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
popupGui.Parent = playerGui

local popup = Instance.new("Frame")
popup.Name = "Popup"
popup.AnchorPoint = Vector2.new(1, 0)
popup.Size = UDim2.new(0, POPUP_WIDTH, 0, POPUP_HEIGHT)
popup.Position = POPUP_OFF
popup.BackgroundColor3 = Color3.fromRGB(255, 248, 225)
popup.Visible = false
popup.Parent = popupGui
corner(popup, 18)
do
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(245, 180, 40)
	s.Thickness = 4
	s.Parent = popup
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 232, 170))
	g.Rotation = 90
	g.Parent = popup
end
local popupScale = Instance.new("UIScale"); popupScale.Parent = popup
local function fitPopup()
	local area = popupGui.AbsoluteSize
	if area.X < 2 then return end
	popupScale.Scale = math.clamp((area.X - POPUP_MARGIN * 2) / (POPUP_WIDTH * POPUP_SIZE), 0.6, 1) * POPUP_SIZE
end
fitPopup()
popupGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPopup)

local popupImage = Instance.new("ImageLabel")
popupImage.Name = "BadgeImage"
popupImage.BackgroundTransparency = 1
popupImage.AnchorPoint = Vector2.new(0.5, 0.5)
popupImage.Size = UDim2.new(0, 92, 0, 92)
popupImage.Position = UDim2.new(0, 56, 0.5, 0)
popupImage.Parent = popup
corner(popupImage, 46)
local imageScale = Instance.new("UIScale"); imageScale.Parent = popupImage

local popupHead = label(popup, tr("🎉 ได้เหรียญตราใหม่!", "🎉 New badge earned!"), 15, Color3.fromRGB(205, 125, 15), true)
popupHead.Size = UDim2.new(1, -124, 0, 22)
popupHead.Position = UDim2.new(0, 112, 0, 14)
local popupName = label(popup, "", 22, COLOR_TEXT, true)
popupName.Name = "BadgeName"
popupName.Size = UDim2.new(1, -124, 0, 32)
popupName.Position = UDim2.new(0, 112, 0, 37)
local popupDesc = label(popup, "", 16, Color3.fromRGB(175, 105, 10), true) -- รางวัลเหรียญ
popupDesc.Size = UDim2.new(1, -124, 0, 20)
popupDesc.Position = UDim2.new(0, 112, 0, 72)

local popupSound = Instance.new("Sound")
popupSound.Name = "AchievementEarnedSound"
popupSound.SoundId = "rbxassetid://371274037" -- เสียงเดียวกับเลเวลอัป
popupSound.Volume = 1.4 -- กลุ่ม EffectSounds คูณ ~0.4
popupSound.SoundGroup = SoundService:FindFirstChild("EffectSounds") -- สไลเดอร์เสียงเอฟเฟกต์คุมได้
popupSound.Parent = popupGui

-- หาตราจาก Badge ID + โหลดรูปล่วงหน้า ป๊อปอัปจะได้เห็นรูปทันที
local tierById = {}
do
	local preload = {}
	for _, line in pairs(Config.Lines) do
		for _, tier in ipairs(line.Tiers) do
			tierById[tier.id] = { line = line, tier = tier }
			local holder = Instance.new("ImageLabel")
			holder.Image = "rbxassetid://" .. tostring(tier.image)
			table.insert(preload, holder)
		end
	end
	task.spawn(function() pcall(function() ContentProvider:PreloadAsync(preload) end) end)
end

local popupQueue = {}
local popupRunning = false
local function showPopup(entry)
	local tier, line = entry.tier, entry.line
	fitPopup()
	popupImage.Image = "rbxassetid://" .. tostring(tier.image)
	popupName.Text = tr(tier.th, tier.en)
	popupDesc.Text = (tier.coins or 0) > 0 and ("💰 +" .. commas(tier.coins)) or string.format(tr(line.descTh, line.descEn), commas(tier.need))
	imageScale.Scale = 0.4
	popup.Position = POPUP_OFF
	popup.Visible = true
	popupSound:Play()
	TweenService:Create(popup, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = POPUP_ON }):Play()
	task.delay(0.2, function()
		TweenService:Create(imageScale, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	task.wait(POPUP_SHOW)
	local out = TweenService:Create(popup, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = POPUP_OFF })
	out:Play()
	out.Completed:Wait()
	popup.Visible = false
end

local function onEarned(badgeId)
	local entry = tierById[tonumber(badgeId)]
	if not entry then return end
	table.insert(popupQueue, entry)
	if popupRunning then return end
	popupRunning = true
	while #popupQueue > 0 do
		showPopup(table.remove(popupQueue, 1))
		task.wait(0.25)
	end
	popupRunning = false
end

task.spawn(function()
	local earned = remoteEvents:WaitForChild("AchievementEarned", 60)
	if earned then earned.OnClientEvent:Connect(onEarned) end
end)

-- ยอด/ตราเปลี่ยนระหว่างเปิดหน้าต่าง = โหลดใหม่ (ยอดอัปเดตทุก 10 วิ) ไม่เลือกการ์ดใหม่ให้จอย
local function refreshIfOpen()
	if main.Visible then task.spawn(refresh, false) end
end
player:GetAttributeChangedSignal("AchGot"):Connect(refreshIfOpen)
for lineId in pairs(Config.Lines) do
	player:GetAttributeChangedSignal("AchCount_" .. lineId):Connect(refreshIfOpen)
end

if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevOpenAchievement"):Connect(function()
		if player:GetAttribute("DevOpenAchievement") then openWindow() else closeWindow() end
	end)
end
