-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.GraphicsGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- GraphicsGui: หน้าต่าง "กราฟิก" (เปิดจากเมนูเพิ่มเติม ☰) เลือกระดับ สูง / กลาง / ต่ำ / ต่ำสุด พร้อม FPS สดให้เห็นผลบนเครื่องจริง
-- หน้านี้แค่ตั้ง Attribute "GraphicsQuality" + ส่งระดับไปให้เซิร์ฟเวอร์จำ (GraphicsPrefs) การใช้ค่าจริงทำที่ GraphicsQuality / CropAura / AmbientCritters
-- จอย: เปิดแล้วเลือกระดับที่ใช้อยู่ให้ · ▲▼ เลื่อน · A เลือก · B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local GraphicsConfig = require(ReplicatedStorage:WaitForChild("GraphicsConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local saveEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("GraphicsSave", 10) -- ไม่มี = ข้ามการบันทึก (ยังใช้ค่าได้ปกติ)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local lang = Localization.GetLanguage(player)
local function T(key) return Localization.T(key, lang) end

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(130, 100, 90)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_GOLD = Color3.fromRGB(255, 190, 40)
local COLOR_GOOD = Color3.fromRGB(0, 150, 95)
local COLOR_WARN = Color3.fromRGB(220, 150, 20)
local COLOR_BAD = Color3.fromRGB(220, 70, 60)

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = obj; return c end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local function detectDevice()
	if GuiService:IsTenFootInterface() then return "console" end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then return "mobile" end
	return "pc"
end

-- ============ หน้าต่าง ============
local gui = Instance.new("ScreenGui")
gui.Name = "GraphicsGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = playerGui

local WIDTH, HEIGHT = 400, 526 -- 2026-10-11 สูงขึ้น 56 ให้แถวปุ่มแสดง/ซ่อนชื่อ-สถานะบนหัว
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = gui
corner(main, 18)
do
	local st = Instance.new("UIStroke"); st.Color = COLOR_BORDER; st.Thickness = 3; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = main
end
local uiScale = Instance.new("UIScale")
uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, T("Graphics_Title"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(1, -70, 0, 36)
title.Position = UDim2.new(0, 16, 0, 10)

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Text = "X"
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 17)

-- FPS สด: ให้เห็นผลของแต่ละระดับบนเครื่องตัวเอง (อัปเดตทุกครึ่งวินาที เฉพาะตอนหน้าต่างเปิด)
local fpsLabel = label(main, T("Graphics_FPS") .. ": --", 17, COLOR_TEXT, true)
fpsLabel.Name = "FpsLabel"
fpsLabel.Position = UDim2.new(0, 16, 0, 48)
fpsLabel.Size = UDim2.new(1, -32, 0, 26)

local statusLabel = label(main, "", 12, COLOR_SUB, false)
statusLabel.Name = "StatusLabel"
statusLabel.Position = UDim2.new(0, 16, 0, 76)
statusLabel.Size = UDim2.new(1, -32, 0, 30)
statusLabel.TextYAlignment = Enum.TextYAlignment.Top

local listFrame = Instance.new("Frame")
listFrame.Name = "Levels"
listFrame.BackgroundTransparency = 1
listFrame.Position = UDim2.new(0, 14, 0, 110)
listFrame.Size = UDim2.new(1, -28, 0, 4 * 70 + 3 * 6)
listFrame.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = listFrame
end

local hintLabel = label(main, T("Graphics_Hint"), 12, COLOR_SUB, false)
hintLabel.Position = UDim2.new(0, 16, 0, 110 + 4 * 70 + 3 * 6 + 56)
hintLabel.Size = UDim2.new(1, -32, 0, 32)
hintLabel.TextYAlignment = Enum.TextYAlignment.Top
local noteLabel = label(main, T("Graphics_Note"), 12, COLOR_SUB, false)
noteLabel.Position = UDim2.new(0, 16, 0, 110 + 4 * 70 + 3 * 6 + 90)
noteLabel.Size = UDim2.new(1, -32, 0, 18)

-- ============ แสดง / ซ่อน ชื่อบนหัว และ สถานะบนหัว (2026-10-11 ผู้ใช้ขอ) ============
-- ตั้ง Attribute HideNameTags / HideStatusTags บนตัวผู้เล่น (NameTagPrefs เป็นคนซ่อนป้ายจริง มีผลเฉพาะเครื่องนี้) + ส่งให้ GraphicsPrefs จำ
local tagSaveEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("TagPrefsSave", 10)
local tagRow = Instance.new("Frame")
tagRow.Name = "TagToggles"
tagRow.BackgroundTransparency = 1
tagRow.Position = UDim2.new(0, 14, 0, 110 + 4 * 70 + 3 * 6 + 8)
tagRow.Size = UDim2.new(1, -28, 0, 40)
tagRow.Parent = main
local tagToggles = {} -- { { button, attribute, th, en } }
local function makeTagToggle(index, attribute, th, en)
	local b = Instance.new("TextButton")
	b.Name = attribute .. "Toggle"
	b.Position = UDim2.new((index - 1) / 2, index == 1 and 0 or 3, 0, 0)
	b.Size = UDim2.new(0.5, -3, 1, 0)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.Selectable = true
	b.Parent = tagRow
	corner(b, 10)
	table.insert(tagToggles, { button = b, attribute = attribute, th = th, en = en })
	b.Activated:Connect(function()
		player:SetAttribute(attribute, not (player:GetAttribute(attribute) == true))
		if tagSaveEvent then
			tagSaveEvent:FireServer(player:GetAttribute("HideNameTags") == true, player:GetAttribute("HideStatusTags") == true)
		end
	end)
end
makeTagToggle(1, "HideNameTags", "👤 ชื่อบนหัว", "👤 Names")
makeTagToggle(2, "HideStatusTags", "💬 สถานะบนหัว", "💬 Status")
local function refreshTagToggles()
	for _, t in ipairs(tagToggles) do
		local hidden = player:GetAttribute(t.attribute) == true
		t.button.Text = Localization.Pick(lang, t.th, t.en) .. ": " .. (hidden and Localization.Pick(lang, "ซ่อน", "Hidden") or Localization.Pick(lang, "แสดง", "Shown"))
		t.button.BackgroundColor3 = hidden and Color3.fromRGB(225, 215, 205) or Color3.fromRGB(196, 232, 205)
		t.button.TextColor3 = hidden and COLOR_SUB or Color3.fromRGB(30, 110, 70)
	end
end
player:GetAttributeChangedSignal("HideNameTags"):Connect(refreshTagToggles)
player:GetAttributeChangedSignal("HideStatusTags"):Connect(refreshTagToggles)
refreshTagToggles()

-- การ์ดระดับ (ปุ่มทั้งแถว)
local recommended = GraphicsConfig.DefaultFor(detectDevice())
local levelButtons = {}
local levelUi = {}

local statusMode = nil
local firstIntro = false -- เปิดเองครั้งแรกสำหรับผู้เล่นใหม่ = แสดงข้อความแนะนำตรง statusLabel (2026-11-17)
local function choose(id)
	player:SetAttribute(GraphicsConfig.CHOSEN_ATTRIBUTE, true)
	player:SetAttribute(GraphicsConfig.ATTRIBUTE, id)
	if saveEvent then saveEvent:FireServer(id) end
	statusMode = "saved"
	statusLabel.Text = T("Graphics_Saved")
end

for i, id in ipairs(GraphicsConfig.Order) do
	local level = GraphicsConfig.Levels[id]
	local b = Instance.new("TextButton")
	b.Name = "Level_" .. id
	b.LayoutOrder = i
	b.Size = UDim2.new(1, 0, 0, 70)
	b.BackgroundColor3 = COLOR_CARD
	b.Text = ""
	b.AutoButtonColor = true
	b.Selectable = true
	b.Parent = listFrame
	corner(b, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = COLOR_GOLD
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Enabled = false
	stroke.Parent = b

	local icon = label(b, level.Icon, 28, COLOR_TEXT, true)
	icon.Size = UDim2.new(0, 44, 1, 0)
	icon.Position = UDim2.new(0, 6, 0, 0)
	icon.TextXAlignment = Enum.TextXAlignment.Center

	local name = label(b, T("Graphics_" .. id .. "_Name"), 16, COLOR_TEXT, true)
	name.Position = UDim2.new(0, 56, 0, 6)
	name.Size = UDim2.new(1, -160, 0, 20)
	name.TextWrapped = false

	local desc = label(b, T("Graphics_" .. id .. "_Desc"), 12, COLOR_SUB, false)
	desc.Position = UDim2.new(0, 56, 0, 27)
	desc.Size = UDim2.new(1, -66, 0, 38)
	desc.TextYAlignment = Enum.TextYAlignment.Top

	-- สถานะมุมขวา: "✓ กำลังใช้" หรือ "แนะนำสำหรับเครื่องนี้"
	local tag = label(b, "", 11, COLOR_GOOD, true)
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -10, 0, 8)
	tag.Size = UDim2.new(0, 130, 0, 16)
	tag.TextXAlignment = Enum.TextXAlignment.Right
	tag.TextWrapped = false

	levelButtons[i] = b
	levelUi[id] = { button = b, stroke = stroke, tag = tag, name = name, desc = desc }
	b.Activated:Connect(function() choose(id) end)
end

local function refresh()
	title.Text = T("Graphics_Title")
	fpsLabel.Text = T("Graphics_FPS") .. ": --"
	hintLabel.Text = T("Graphics_Hint")
	noteLabel.Text = T("Graphics_Note")
	refreshTagToggles()
	for id, ui in pairs(levelUi) do
		ui.name.Text = T("Graphics_" .. id .. "_Name")
		ui.desc.Text = T("Graphics_" .. id .. "_Desc")
	end
	local current = player:GetAttribute(GraphicsConfig.ATTRIBUTE)
	if not GraphicsConfig.IsValid(current) then current = GraphicsConfig.DEFAULT_LEVEL end
	for id, ui in pairs(levelUi) do
		local isCurrent = id == current
		ui.stroke.Enabled = isCurrent
		if isCurrent then
			ui.tag.Text = T("Graphics_InUse")
			ui.tag.TextColor3 = COLOR_GOOD
		elseif id == recommended then
			ui.tag.Text = T("Graphics_Recommended")
			ui.tag.TextColor3 = COLOR_SUB
		else
			ui.tag.Text = ""
		end
	end
	if statusMode == "saved" then
		statusLabel.Text = T("Graphics_Saved")
	elseif firstIntro then
		statusLabel.Text = Localization.Pick(lang, "🎮 เลือกกราฟิกที่เหมาะกับเครื่องคุณ · ดู FPS ด้านบนได้เลย · เปลี่ยนทีหลังได้ที่เมนู ☰ → กราฟิก",
			"🎮 Pick the graphics that suit your device · watch the FPS above · change it later in the ☰ menu → Graphics")
	elseif player:GetAttribute(GraphicsConfig.CHOSEN_ATTRIBUTE) == false then
		statusLabel.Text = T("Graphics_Auto")
	else
		statusLabel.Text = ""
	end
end
player:GetAttributeChangedSignal(GraphicsConfig.ATTRIBUTE):Connect(refresh)
player:GetAttributeChangedSignal(GraphicsConfig.CHOSEN_ATTRIBUTE):Connect(refresh)
refresh()

-- ============ FPS สด ============
local acc, frames = 0, 0
RunService.RenderStepped:Connect(function(dt)
	if not gui.Enabled then acc, frames = 0, 0 return end
	acc += dt
	frames += 1
	if acc >= 0.5 then
		local fps = frames / acc
		fpsLabel.Text = string.format("%s: %d", T("Graphics_FPS"), math.floor(fps + 0.5))
		fpsLabel.TextColor3 = fps >= 45 and COLOR_GOOD or (fps >= 25 and COLOR_WARN or COLOR_BAD)
		acc, frames = 0, 0
	end
end)

-- ============ เปิด / ปิด (+ จอย) ============
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(main)
end
local function close()
	gui.Enabled = false
end
local function open()
	lang = Localization.GetLanguage(player)
	gui.Enabled = true
	refresh()
	if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
		local current = player:GetAttribute(GraphicsConfig.ATTRIBUTE)
		GuiService.SelectedObject = (levelUi[current] and levelUi[current].button) or levelButtons[1] or closeButton
	end
end
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenGraphics" -- MoreMenuGui เรีย
openEvent.Parent = gui
openEvent.Event:Connect(function()
	if gui.Enabled then close() else open() end
end)
closeButton.Activated:Connect(close)

-- เปิดเองครั้งแรกสำหรับผู้เล่นใหม่ (2026-11-17 ผู้ใช้เลือก "Brand-new only")
--   IsNewPlayer (LeaderstatsSetup) = บัญชีที่ยังไม่มีข้อมูลเหรียญ = มีแค่รอบแรกที่เข้าเกม → เข้าเกมครั้งต่อไปไม่เด้งอีก (ไม่ต้องเซฟอะไรเพิ่ม)
--   เลือกระดับ = เซฟตามปกติ (choose) · กดปิดเฉยๆ = ใช้ค่าตามอุปกรณ์ต่อ ไม่นับว่าเลือกเอง (ลดต่ำสุดอัตโนมัติยังทำงาน)
--   เปิดที่ ~1.5 วิ ก่อน NewPlayerGuide เริ่มนำทาง (4 วิ) · Studio: ตั้ง Attribute IsNewPlayer = true ฝั่ง Client ตอน Play = เด้ง
local FIRST_OPEN_DELAY = 1.5
task.spawn(function()
	local t0 = os.clock()
	while player.Parent and player:GetAttribute("IsNewPlayer") ~= true and os.clock() - t0 < 40 do task.wait(0.5) end
	if player:GetAttribute("IsNewPlayer") ~= true then return end
	-- รอ GraphicsQuality อ่านค่าที่เคยเซฟเสร็จ (ตั้ง GraphicsChosen) เคยเลือกแล้ว = ไม่เด้ง
	local t1 = os.clock()
	while player:GetAttribute(GraphicsConfig.CHOSEN_ATTRIBUTE) == nil and os.clock() - t1 < 10 do task.wait(0.25) end
	if player:GetAttribute(GraphicsConfig.CHOSEN_ATTRIBUTE) == true then return end
	task.wait(FIRST_OPEN_DELAY)
	if gui.Enabled or not player.Parent then return end
	firstIntro = true
	open()
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then firstIntro = false end -- ปิดแล้ว เปิดจากเมนูทีหลัง = ข้อความปกติ
end)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then close() end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and selectionInside() then GuiService.SelectedObject = nil end
end)

-- กรอบทองตอนเลือก (เหมือนหน้าต่างอื่น)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 10)
do
	local st = Instance.new("UIStroke"); st.Color = COLOR_GOLD; st.Thickness = 3.5; st.Parent = selectBox
end
for _, d in ipairs(main:GetDescendants()) do
	if d:IsA("GuiButton") then d.SelectionImageObject = selectBox end
end
