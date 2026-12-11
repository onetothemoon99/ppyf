-- BACKUP of game.StarterPlayer.StarterPlayerScripts.BoomboxBackClient (LocalScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: re-create the LocalScript at that path and paste everything below this header into its Source
-- Back-mounted Boombox controls: an on-screen toggle opens music controls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local BoomboxConfig = require(ReplicatedStorage:WaitForChild("BoomboxConfig"))
local tr = Localization.Tr()
local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local remote = remoteFolder:WaitForChild("BoomboxControl")
local savePreferences = remoteFolder:WaitForChild("BoomboxSettingsSave")

local gui = Instance.new("ScreenGui")
gui.Name = "BoomboxControlGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

local openButton = Instance.new("TextButton")
openButton.Name = "OpenBoomboxButton"
openButton.Size = UDim2.fromOffset(44, 44)
openButton.AnchorPoint = Vector2.new(0.5, 0.5)
openButton.Position = UDim2.new(0.5, 0, 0, 34) -- กึ่งกลางบนจอ แนวเดียวกับปุ่มแถวบน (y=34) (เดิมมุมซ้าย ใต้ไอคอนเมนู Roblox, ย้าย 2026-10-08)
openButton.BackgroundColor3 = Color3.fromRGB(232, 246, 255)
openButton.Text = "🐧"
openButton.TextSize = 24
openButton.Font = Enum.Font.GothamBold
openButton.Selectable = true
openButton.Visible = false
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(1, 0)
local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(107, 190, 235)
openStroke.Thickness = 2
openStroke.Parent = openButton
-- 2026-10-11 ไอคอนปุ่ม = โมเดลเพนกวินจริง (ผู้ใช้ขอ แทนอีโมจิ 🐧) เซิร์ฟเวอร์วาง ReplicatedStorage.BoomboxIconModel (BoomboxService)
-- โมเดลยังไม่มา = ใช้อีโมจิเดิมไปก่อน
task.spawn(function()
	local source = ReplicatedStorage:WaitForChild("BoomboxIconModel", 30)
	local sourceHandle = source and source:WaitForChild("Handle", 10)
	if not sourceHandle then return end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "PenguinIcon"
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position = UDim2.fromScale(0.5, 0.5)
	viewport.Size = UDim2.fromScale(1.12, 1.12) -- หูลำโพงล้นขอบวงกลมนิดๆ ให้ตัวดูใหญ่
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(210, 215, 225)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(0.4, -1, 0.8)
	viewport.ZIndex = openButton.ZIndex
	viewport.Active = false
	local model = source:Clone()
	model.Parent = viewport
	local handle = model:FindFirstChild("Handle")
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- หน้าเพนกวินหันไปทาง -Z ของ Handle: กล้องอยู่ด้านหน้า เอียงขวานิด มองกลางตัว
	local center = handle.CFrame * CFrame.new(0, 0.03, 0)
	camera.CFrame = CFrame.lookAt((center * CFrame.new(0.55, 0.15, -2.95)).Position, center.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = openButton
	openButton.Text = ""
end)
-- โน้ตเพลงบนตัวเพนกวิน ให้รู้ว่าเป็นปุ่มตั้งค่า Music Box
local noteBadge = Instance.new("TextLabel")
noteBadge.Name = "MusicNote"
noteBadge.AnchorPoint = Vector2.new(0.5, 0.5)
noteBadge.Position = UDim2.new(0.5, 9, 0.5, 8)
noteBadge.Size = UDim2.fromOffset(20, 20)
noteBadge.BackgroundColor3 = Color3.fromRGB(255, 236, 140)
noteBadge.Text = "🎵"
noteBadge.TextSize = 13
noteBadge.Font = Enum.Font.GothamBold
noteBadge.ZIndex = openButton.ZIndex + 1
noteBadge.Parent = openButton
Instance.new("UICorner", noteBadge).CornerRadius = UDim.new(1, 0)
local noteStroke = Instance.new("UIStroke")
noteStroke.Color = Color3.fromRGB(107, 190, 235)
noteStroke.Thickness = 1.5
noteStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
noteStroke.Parent = noteBadge

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(380, 518) -- 2026-10-11 สูงขึ้น 94 (เดิม 424) ให้รายการเพลงเห็น 4 แถว (ผู้ใช้ขอ) จอเตี้ย = ย่อทั้งแผงตาม updatePanelScale
panel.BackgroundColor3 = Color3.fromRGB(232, 246, 255)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(107, 190, 235)
panelStroke.Thickness = 2
panelStroke.Parent = panel

local panelScale = Instance.new("UIScale")
panelScale.Name = "ResponsiveScale"
panelScale.Parent = panel

local function updatePanelScale()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local topLeftInset, bottomRightInset = GuiService:GetGuiInset()
	local viewport = camera.ViewportSize
	local availableWidth = math.max(1, viewport.X - topLeftInset.X - bottomRightInset.X - 16)
	local availableHeight = math.max(1, viewport.Y - topLeftInset.Y - bottomRightInset.Y - 16)
	panelScale.Scale = math.min(1, availableWidth / 380, availableHeight / 518)
	panel.Position = UDim2.new(
		0.5, (3 * topLeftInset.X - bottomRightInset.X) / 2,
		0.5, 0
	)
end

local function watchCamera(camera)
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updatePanelScale)
	end
	updatePanelScale()
end
watchCamera(workspace.CurrentCamera)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	watchCamera(workspace.CurrentCamera)
end)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(updatePanelScale)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 6)
title.Size = UDim2.new(1, -54, 0, 26)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextColor3 = Color3.fromRGB(28, 67, 91)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = tr("🐧 Music Box", "🐧 Music Box")
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -40, 0, 6)
close.Size = UDim2.fromOffset(30, 28)
close.Text = "×"
close.TextSize = 22
close.Font = Enum.Font.GothamBold
close.TextColor3 = Color3.fromRGB(45, 75, 94)
close.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local input = Instance.new("TextBox")
input.Name = "AudioId"
input.Position = UDim2.fromOffset(14, 38)
input.Size = UDim2.new(1, -120, 0, 38)
input.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
input.PlaceholderColor3 = Color3.fromRGB(105, 132, 149)
input.TextColor3 = Color3.fromRGB(28, 54, 70)
input.PlaceholderText = tr("ใส่ Audio ID เพื่อเพิ่มเพลง", "Enter an Audio ID to add a song")
input.Text = ""
input.ClearTextOnFocus = false
input.Font = Enum.Font.Gotham
input.TextSize = 14
input.Parent = panel
Instance.new("UICorner", input).CornerRadius = UDim.new(0, 10)

local addButton = Instance.new("TextButton")
addButton.Name = "AddSong"
addButton.Position = UDim2.new(1, -100, 0, 38)
addButton.Size = UDim2.fromOffset(86, 38)
addButton.Text = tr("＋ เพิ่มเพลง", "＋ Add")
addButton.Font = Enum.Font.GothamBold
addButton.TextSize = 13
addButton.TextColor3 = Color3.new(1, 1, 1)
addButton.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
addButton.Parent = panel
Instance.new("UICorner", addButton).CornerRadius = UDim.new(0, 10)

-- 2026-10-08: ปุ่มสลับปุ่มเดียว "Play": ตอนเก็บไว้แสดง "▶ ใช้งาน" (กด = แสดงเพนกวิน + เริ่มใช้งาน) / ตอนใช้งานอยู่แสดง "📦 เก็บ" (กด = ซ่อนเพนกวิน + หยุดเพลง) คู่กับปุ่ม "หยุด" (หยุดเพลงเท่านั้น)
local play = Instance.new("TextButton")
play.Name = "Play"
play.Position = UDim2.fromOffset(14, 82)
play.Size = UDim2.fromOffset(170, 34)
play.Text = tr("📦 เก็บ", "📦 Stow")
play.Font = Enum.Font.GothamBold
play.TextSize = 15
play.TextColor3 = Color3.new(1, 1, 1)
play.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
play.Parent = panel
Instance.new("UICorner", play).CornerRadius = UDim.new(0, 10)

local stop = Instance.new("TextButton")
stop.Name = "Stop"
stop.Position = UDim2.fromOffset(196, 82)
stop.Size = UDim2.fromOffset(170, 34)
stop.Text = tr("■ หยุด", "■ Stop")
stop.Font = Enum.Font.GothamBold
stop.TextSize = 15
stop.TextColor3 = Color3.fromRGB(45, 75, 94)
stop.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
stop.Parent = panel
Instance.new("UICorner", stop).CornerRadius = UDim.new(0, 10)

-- 2026-10-11 แท็บหมวดหมู่เพลง (ผู้ใช้ขอ แทนหัวข้อ "รายการเพลง"): หน้าแรก = เพลงที่ผู้เล่นเพิ่มเอง / ทั่วไป = BoomboxConfig.DEFAULT_PLAYLIST / Remix = REMIX_PLAYLIST
-- เซิร์ฟเวอร์ส่ง category มากับแต่ละเพลง ("home" / "general" / "remix") ฝั่งนี้แค่กรองแถวตามแท็บที่เลือก
local CATEGORIES = {
	{ id = "home", text = tr("🏠 หน้าแรก", "🏠 Home"), empty = tr("หน้าแรกยังว่าง · กด ☆ ที่เพลงในหมวดอื่น หรือใส่ Audio ID แล้วกด \"เพิ่มเพลง\"", "Home is empty. Tap ☆ on a song in another tab, or enter an Audio ID and press Add") },
	{ id = "general", text = tr("🎵 ทั่วไป", "🎵 General"), empty = tr("ยังไม่มีเพลงในหมวดนี้", "No songs in this category yet") },
	{ id = "remix", text = "🎧 Remix", empty = tr("เพลง Remix เร็วๆ นี้", "Remix songs coming soon") },
}
-- 2026-12-01 แท็บเพลงคริสต์มาส-ปีใหม่ เฉพาะช่วงเทศกาล (BoomboxConfig.XMAS_SEASON) เซิร์ฟเวอร์ส่งเพลงหมวด "xmas" มาเอง (BoomboxService)
do
	local okCfg, BoomboxCfg = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("BoomboxConfig", 10)) end)
	local okSeason, SeasonCfg = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SeasonConfig", 10)) end)
	if okCfg and okSeason and BoomboxCfg and SeasonCfg and BoomboxCfg.XMAS_SEASON and SeasonCfg.IsActive(BoomboxCfg.XMAS_SEASON) then
		table.insert(CATEGORIES, { id = "xmas", text = tr("🎄 คริสต์มาส", "🎄 Xmas"), empty = tr("ยังไม่มีเพลงเทศกาล", "No holiday songs yet") })
	end
end
local selectedCategory = "home"
local categoryButtons = {} -- [id] = TextButton
local lastPlaylistItems, lastPlaylistIndex = {}, nil
local renderPlaylist -- ประกาศก่อน นิยามด้านล่าง

local categoryTabs = Instance.new("Frame")
categoryTabs.Name = "CategoryTabs"
categoryTabs.BackgroundTransparency = 1
categoryTabs.Position = UDim2.fromOffset(14, 120)
categoryTabs.Size = UDim2.new(1, -28, 0, 26)
categoryTabs.Parent = panel
for i, category in ipairs(CATEGORIES) do
	local tab = Instance.new("TextButton")
	tab.Name = "Tab_" .. category.id
	tab.Position = UDim2.new((i - 1) / #CATEGORIES, i == 1 and 0 or 3, 0, 0)
	tab.Size = UDim2.new(1 / #CATEGORIES, i == 1 and -3 or (i == #CATEGORIES and -3 or -6), 1, 0)
	tab.Text = category.text
	tab.Font = Enum.Font.GothamBold
	tab.TextSize = 12
	tab.AutoButtonColor = false
	tab.Parent = categoryTabs
	Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 8)
	categoryButtons[category.id] = tab
	tab.Activated:Connect(function()
		selectedCategory = category.id
		-- บอกเซิร์ฟเวอร์ว่าเลือกหมวดไหน: เพลงถัดไป/สุ่ม/เล่นต่อเมื่อเพลงจบ จะเล่นเฉพาะหมวดนี้ (ผู้ใช้ขอ 2026-10-11)
		remote:FireServer("playlistCategory", selectedCategory)
		renderPlaylist(lastPlaylistItems, lastPlaylistIndex)
	end)
end
local function styleCategoryTabs()
	for id, tab in pairs(categoryButtons) do
		local on = id == selectedCategory
		tab.BackgroundColor3 = on and Color3.fromRGB(53, 153, 208) or Color3.fromRGB(211, 234, 248)
		tab.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(45, 75, 94)
	end
end

local playlistList = Instance.new("ScrollingFrame")
playlistList.Name = "Playlist"
playlistList.Position = UDim2.fromOffset(14, 152)
playlistList.Size = UDim2.new(1, -28, 0, 244) -- 2026-10-11 ยืดลงมาอีก 66 (ผู้ใช้ขอ): ข้อความสถานะเตี้ยลง ปุ่ม/แถบความดังเลื่อนลงไปชิดล่าง
playlistList.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
playlistList.BorderSizePixel = 0
playlistList.ScrollBarThickness = 6
playlistList.CanvasSize = UDim2.new(0, 0, 0, 0)
playlistList.ScrollingDirection = Enum.ScrollingDirection.Y
playlistList.Parent = panel
Instance.new("UICorner", playlistList).CornerRadius = UDim.new(0, 10)
local playlistLayout = Instance.new("UIListLayout")
playlistLayout.Padding = UDim.new(0, 4)
playlistLayout.SortOrder = Enum.SortOrder.LayoutOrder
playlistLayout.Parent = playlistList
-- พื้นที่เลื่อนของรายการเพลง (2026-10-12 ผู้ใช้แจ้ง: มือถือเลื่อนไม่ถึงเพลงท้ายๆ)
-- AbsoluteContentSize เป็นขนาด "หลังย่อ" ตาม UIScale ของแผง แต่ CanvasSize เป็นหน่วย "ก่อนย่อ" จอเล็ก (แผงย่อ 0.59) พื้นที่เลื่อนจึงสั้นไป 40%
-- = หารด้วยสเกล และคำนวณใหม่ทุกครั้งที่เนื้อหาหรือสเกลเปลี่ยน (หมุนจอ/เปลี่ยนหมวด)
local function updatePlaylistCanvas()
	local scale = math.max(panelScale.Scale, 0.05)
	playlistList.CanvasSize = UDim2.new(0, 0, 0, math.ceil(playlistLayout.AbsoluteContentSize.Y / scale) + 8)
end
playlistLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updatePlaylistCanvas)
panelScale:GetPropertyChangedSignal("Scale"):Connect(updatePlaylistCanvas)
local playlistPadding = Instance.new("UIPadding")
playlistPadding.PaddingTop = UDim.new(0, 4)
playlistPadding.PaddingBottom = UDim.new(0, 4)
playlistPadding.PaddingLeft = UDim.new(0, 4)
playlistPadding.PaddingRight = UDim.new(0, 4)
playlistPadding.Parent = playlistList

local nextButton = Instance.new("TextButton")
nextButton.Name = "NextTrack"
nextButton.Position = UDim2.fromOffset(14, 404)
nextButton.Size = UDim2.new(0.5, -20, 0, 32)
nextButton.Text = tr("⏭ เพลงถัดไป", "⏭ Next")
nextButton.Font = Enum.Font.GothamBold
nextButton.TextSize = 13
nextButton.TextColor3 = Color3.fromRGB(45, 75, 94)
nextButton.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
nextButton.Parent = panel
Instance.new("UICorner", nextButton).CornerRadius = UDim.new(0, 10)

local shuffleButton = Instance.new("TextButton")
shuffleButton.Name = "ShuffleTrack"
shuffleButton.Position = UDim2.new(0.5, 6, 0, 404)
shuffleButton.Size = UDim2.new(0.5, -20, 0, 32)
shuffleButton.Text = tr("🔀 สุ่มเพลง", "🔀 Shuffle")
shuffleButton.Font = Enum.Font.GothamBold
shuffleButton.TextSize = 13
shuffleButton.TextColor3 = Color3.fromRGB(45, 75, 94)
shuffleButton.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
shuffleButton.Parent = panel
Instance.new("UICorner", shuffleButton).CornerRadius = UDim.new(0, 10)

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 470)
status.Size = UDim2.new(1, -28, 0, 40) -- พอดีข้อความ 2-3 บรรทัด (เดิมสูง 68 มีที่ว่างเยอะ)
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(68, 101, 122)
status.TextWrapped = true
status.Text = tr("เพิ่มเพลงในรายการ หรือใส่ Audio ID เพื่อเริ่มเล่น", "Add a playlist track or enter an Audio ID to play")
status.Parent = panel

local boomboxSoundGroup = SoundService:FindFirstChild("BoomboxLocalSounds")
if not boomboxSoundGroup then
	boomboxSoundGroup = Instance.new("SoundGroup")
	boomboxSoundGroup.Name = "BoomboxLocalSounds"
	boomboxSoundGroup.Parent = SoundService
end

local boomboxVolume = player:GetAttribute("SavedBoomboxVolume") or 1
local watchedCharacters = setmetatable({}, { __mode = "k" })
local function applySoundPreferences(descendant)
	if descendant:IsA("Sound") and descendant.Name == "BoomboxSound" then
		descendant.SoundGroup = boomboxSoundGroup
		descendant.RollOffMaxDistance = BoomboxConfig.MAX_DISTANCE
	end
end
local function watchCharacter(character)
	if watchedCharacters[character] then return end
	watchedCharacters[character] = true
	for _, descendant in ipairs(character:GetDescendants()) do applySoundPreferences(descendant) end
	character.DescendantAdded:Connect(applySoundPreferences)
end
local function watchPlayer(targetPlayer)
	if targetPlayer.Character then watchCharacter(targetPlayer.Character) end
	targetPlayer.CharacterAdded:Connect(watchCharacter)
end
for _, targetPlayer in ipairs(Players:GetPlayers()) do watchPlayer(targetPlayer) end
Players.PlayerAdded:Connect(watchPlayer)

local preferenceSaveToken = 0
local function schedulePreferenceSave()
	preferenceSaveToken += 1
	local token = preferenceSaveToken
	task.delay(0.6, function()
		if preferenceSaveToken == token then
			savePreferences:FireServer(boomboxVolume)
		end
	end)
end

local function createPreferenceSlider(name, labelText, y, minimum, maximum, initialValue, formatter, onChanged)
	local row = Instance.new("Frame")
	row.Name = name .. "Row"
	row.Position = UDim2.fromOffset(14, y)
	row.Size = UDim2.new(1, -28, 0, 26)
	row.BackgroundTransparency = 1
	row.Parent = panel

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(0, 105, 1, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextColor3 = Color3.fromRGB(45, 75, 94)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = labelText
	label.Parent = row

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.AnchorPoint = Vector2.new(1, 0)
	valueLabel.Position = UDim2.new(1, 0, 0, 0)
	valueLabel.Size = UDim2.new(0, 58, 1, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.Gotham
	valueLabel.TextSize = 11
	valueLabel.TextColor3 = Color3.fromRGB(68, 101, 122)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = row

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.new(0, 108, 0.5, -3)
	track.Size = UDim2.new(1, -174, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(196, 220, 235)
	track.BorderSizePixel = 0
	track.Active = true
	track.Parent = row
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("TextButton")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local value = math.clamp(initialValue, minimum, maximum)
	local dragging = false
	local function setValue(nextValue, shouldSave)
		value = math.clamp(nextValue, minimum, maximum)
		local alpha = (value - minimum) / (maximum - minimum)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = formatter(value)
		onChanged(value)
		if shouldSave then schedulePreferenceSave() end
	end
	local function setFromInput(input)
		local width = track.AbsoluteSize.X
		if width <= 0 then return end
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
		setValue(minimum + alpha * (maximum - minimum), true)
	end
	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromInput(input)
		end
	end)
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromInput(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setFromInput(input) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			schedulePreferenceSave()
		end
	end)
	setValue(value, false)
	return setValue
end

local setVolumeSlider = createPreferenceSlider("Volume", tr("ความดัง", "Volume"), 440, 0, 1, boomboxVolume, function(value)
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end, function(value)
	boomboxVolume = value
	boomboxSoundGroup.Volume = value
end)
player:GetAttributeChangedSignal("SavedBoomboxVolume"):Connect(function()
	setVolumeSlider(player:GetAttribute("SavedBoomboxVolume") or 1, false)
end)

-- 2026-10-11 ปุ่มในแถว: เพลงที่กำลังเล่น = ปุ่มหยุด ■ (กด = หยุดเพลง) เพลงอื่น = ปุ่มเล่น ▶ (ผู้ใช้ขอ)
-- ดูว่าเพลงไหนเล่นอยู่จากเพนกวินของตัวเองโดยตรง (เสียง BoomboxSound กำลังเล่น + Attribute BoomboxCurrentAudioId) จึงตรงเสมอ
-- แม้เพลงจบ/ถูกหยุด/ข้ามเพลงเอง โดยไม่ต้องรอเซิร์ฟเวอร์ส่งรายการมาใหม่
local rowPlayButtons = {} -- { { button = TextButton, row = Frame, audioId = string, index = number } }
local function currentPlayingAudioId()
	local character = player.Character
	local accessory = character and character:FindFirstChild("PenguinBoomboxOnBack")
	local handle = accessory and accessory:FindFirstChild("Handle")
	local sound = handle and handle:FindFirstChild("BoomboxSound")
	if sound and sound.Playing then return accessory:GetAttribute("BoomboxCurrentAudioId") end
	return nil
end
local function refreshRowButtons()
	local playingId = currentPlayingAudioId()
	for _, entry in ipairs(rowPlayButtons) do
		local isPlaying = playingId ~= nil and tostring(playingId) == entry.audioId
		if entry.playing ~= isPlaying then
			entry.playing = isPlaying
			entry.button.Text = isPlaying and "■" or "▶"
			entry.button.BackgroundColor3 = isPlaying and Color3.fromRGB(226, 96, 96) or Color3.fromRGB(53, 153, 208)
			entry.row.BackgroundColor3 = isPlaying and Color3.fromRGB(218, 242, 255) or Color3.fromRGB(246, 250, 253)
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.25)
		if panel.Visible and #rowPlayButtons > 0 then refreshRowButtons() end
	end
end)

function renderPlaylist(items, currentIndex)
	lastPlaylistItems, lastPlaylistIndex = items, currentIndex
	styleCategoryTabs()
	table.clear(rowPlayButtons)
	for _, child in ipairs(playlistList:GetChildren()) do
		if child ~= playlistLayout and child ~= playlistPadding then child:Destroy() end
	end
	-- แสดงเฉพาะเพลงของหมวดที่เลือก (ลำดับแถวที่ส่งให้เซิร์ฟเวอร์ยังเป็นลำดับในรายการเต็ม)
	local function categoryOfItem(trackInfo)
		local c = type(trackInfo) == "table" and trackInfo.category or nil
		return (c == "general" or c == "remix") and c or "home"
	end
	-- หน้าแรก = เพลงที่เพิ่มเอง + เพลงที่ติดดาว (เพลงติดดาวยังแสดงในหมวดเดิมด้วย)
	local function showInSelected(trackInfo)
		if selectedCategory == "home" then
			return categoryOfItem(trackInfo) == "home" or (type(trackInfo) == "table" and trackInfo.starred == true)
		end
		return categoryOfItem(trackInfo) == selectedCategory
	end
	local visibleCount = 0
	for _, trackInfo in ipairs(items) do
		if showInSelected(trackInfo) then visibleCount += 1 end
	end
	if visibleCount == 0 then
		local empty = Instance.new("TextLabel")
		empty.Name = "EmptyPlaylist"
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, -8, 0, 44)
		empty.TextWrapped = true
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 12
		empty.TextColor3 = Color3.fromRGB(105, 132, 149)
		empty.Text = tr("ยังไม่มีเพลงในรายการ", "No songs in the playlist yet")
		for _, category in ipairs(CATEGORIES) do
			if category.id == selectedCategory then empty.Text = category.empty end
		end
		empty.Parent = playlistList
	else
		for index, trackInfo in ipairs(items) do
			if not showInSelected(trackInfo) then continue end
			local rowIndex = index
			local audioId = type(trackInfo) == "table" and tostring(trackInfo.id or "") or tostring(trackInfo)
			local row = Instance.new("Frame")
			row.Name = "TrackRow" .. rowIndex
			row.LayoutOrder = rowIndex
			row.Size = UDim2.new(1, -6, 0, 42)
			row.BorderSizePixel = 0
			row.BackgroundColor3 = Color3.fromRGB(246, 250, 253) -- แถวที่กำลังเล่นถูกไฮไลต์โดย refreshRowButtons (เดิมไฮไลต์ตาม currentIndex แม้เพลงหยุดแล้ว)
			row.Parent = playlistList
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

			-- 2026-10-11 แสดงชื่อเพลง (ผู้ใช้ขอ): เซิร์ฟเวอร์ส่ง title / artist / loading มากับรายการอยู่แล้ว (เดิมแสดงแต่รหัส)
			-- บรรทัดบน = ชื่อเพลง (ยังไม่รู้ชื่อ = รหัส) / บรรทัดล่าง = ศิลปิน · รหัส
			local info = type(trackInfo) == "table" and trackInfo or {}
			local songTitle = type(info.title) == "string" and info.title ~= "" and info.title or nil
			local songArtist = type(info.artist) == "string" and info.artist ~= "" and info.artist or nil
			local trackLabel = Instance.new("TextLabel")
			trackLabel.Name = "Title"
			trackLabel.BackgroundTransparency = 1
			trackLabel.Position = UDim2.fromOffset(8, 4)
			trackLabel.Size = UDim2.new(1, -116, 0, 19)
			trackLabel.Font = Enum.Font.GothamBold
			trackLabel.TextSize = 12
			trackLabel.TextColor3 = Color3.fromRGB(28, 54, 70)
			trackLabel.TextXAlignment = Enum.TextXAlignment.Left
			trackLabel.TextTruncate = Enum.TextTruncate.AtEnd
			-- เพลงเริ่มต้น (info.hideId จากเซิร์ฟเวอร์) ไม่แสดงรหัสในแถว (ผู้ใช้ขอ 2026-10-11) เพลงที่ผู้เล่นเพิ่มเองยังแสดง
			local hideId = info.hideId == true
			trackLabel.Text = songTitle or (hideId and tr("เพลงเริ่มต้น", "Default song") or audioId)
			trackLabel.Parent = row

			local subLabel = Instance.new("TextLabel")
			subLabel.Name = "Sub"
			subLabel.BackgroundTransparency = 1
			subLabel.Position = UDim2.fromOffset(8, 22)
			subLabel.Size = UDim2.new(1, -116, 0, 15)
			subLabel.Font = Enum.Font.Gotham
			subLabel.TextSize = 10
			subLabel.TextColor3 = Color3.fromRGB(105, 132, 149)
			subLabel.TextXAlignment = Enum.TextXAlignment.Left
			subLabel.TextTruncate = Enum.TextTruncate.AtEnd
			if songTitle then
				if hideId then
					subLabel.Text = songArtist or ""
				else
					subLabel.Text = (songArtist and (songArtist .. " · ") or "") .. "ID " .. audioId
				end
			elseif info.loading then
				subLabel.Text = tr("กำลังโหลดชื่อเพลง...", "Loading song name...")
			else
				subLabel.Text = tr("ไม่พบชื่อเพลง", "Song name unavailable")
			end
			subLabel.Parent = row

			local playTrack = Instance.new("TextButton")
			playTrack.Name = "PlayTrack"
			playTrack.Position = UDim2.new(1, -104, 0, 7)
			playTrack.Size = UDim2.fromOffset(46, 28)
			playTrack.Text = "▶"
			playTrack.Font = Enum.Font.GothamBold
			playTrack.TextSize = 12
			playTrack.TextColor3 = Color3.new(1, 1, 1)
			playTrack.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
			playTrack.Parent = row
			Instance.new("UICorner", playTrack).CornerRadius = UDim.new(0, 6)
			local rowEntry = { button = playTrack, row = row, audioId = audioId, index = rowIndex, playing = false }
			table.insert(rowPlayButtons, rowEntry)
			playTrack.Activated:Connect(function()
				if rowEntry.playing then
					remote:FireServer("stop")
				else
					remote:FireServer("playlistPlay", rowIndex)
				end
			end)

			-- 2026-10-11 เพลงเริ่มต้น (info.preset) ไม่มีปุ่มลบ (ผู้ใช้ขอ) เซิร์ฟเวอร์ก็ไม่รับคำสั่งลบเพลงพวกนี้ · ปุ่มเล่นเลื่อนไปชิดขวาแทน
			-- เพลงของเกมมีปุ่มติดดาวแทนปุ่มลบ: ☆ = ยังไม่ติด / ★ = ติดแล้ว (เพลงจะมาอยู่หน้าแรกด้วย) เซิร์ฟเวอร์จำข้ามการเข้าเกม
			if info.preset == true then
				local isStarred = info.starred == true
				local starButton = Instance.new("TextButton")
				starButton.Name = "StarTrack"
				starButton.Position = UDim2.new(1, -52, 0, 7)
				starButton.Size = UDim2.fromOffset(44, 28)
				starButton.Text = isStarred and "★" or "☆"
				starButton.Font = Enum.Font.GothamBold
				starButton.TextSize = 18
				starButton.TextColor3 = isStarred and Color3.fromRGB(150, 100, 0) or Color3.fromRGB(120, 140, 155)
				starButton.BackgroundColor3 = isStarred and Color3.fromRGB(255, 226, 120) or Color3.fromRGB(232, 240, 246)
				starButton.Parent = row
				Instance.new("UICorner", starButton).CornerRadius = UDim.new(0, 6)
				starButton.Activated:Connect(function() remote:FireServer("playlistStar", rowIndex) end)
				continue
			end

			local removeTrack = Instance.new("TextButton")
			removeTrack.Name = "RemoveTrack"
			removeTrack.Position = UDim2.new(1, -52, 0, 7)
			removeTrack.Size = UDim2.fromOffset(44, 28)
			removeTrack.Text = "×"
			removeTrack.Font = Enum.Font.GothamBold
			removeTrack.TextSize = 17
			removeTrack.TextColor3 = Color3.fromRGB(111, 55, 55)
			removeTrack.BackgroundColor3 = Color3.fromRGB(255, 228, 224)
			removeTrack.Parent = row
			Instance.new("UICorner", removeTrack).CornerRadius = UDim.new(0, 6)
			removeTrack.Activated:Connect(function() remote:FireServer("playlistRemove", rowIndex) end)
		end
	end
	refreshRowButtons()
	task.defer(function()
		if playlistList.Parent then updatePlaylistCanvas() end
	end)
end

renderPlaylist({}, nil)

close.Activated:Connect(function() panel.Visible = false end)
openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		remote:FireServer("playlistCategory", selectedCategory)
		remote:FireServer("playlistGet")
	end
end)
-- ปุ่มสลับ: เก็บไว้อยู่ = กด "ใช้งาน" (ส่ง Audio ID ที่พิมพ์ไว้ไปด้วย ว่าง = เล่นเพลงในรายการ) / ใช้งานอยู่ = กด "เก็บ"
-- ข้อความปุ่มอ่านจาก Attribute BoomboxStowed (เซิร์ฟเวอร์เป็นคนตั้ง) เลยสลับหลังเซิร์ฟเวอร์ตอบรับจริง
-- เช็กว่าเพลงนี้ "โหลดได้จริง" บนเครื่องผู้เล่นก่อนส่งคำสั่งเล่น/เพิ่มเพลง (เพิ่ม 2026-10-08)
-- เหตุผล: ContentProvider:PreloadAsync คืน Success แม้เสียงไม่ได้รับสิทธิ์ (ทดสอบแล้ว) แต่ Sound.IsLoaded จะไม่เป็น true เลย จึงใช้อันนี้แทน
-- (เช็กฝั่งเครื่องผู้เล่นเพื่อบอกผลให้ผู้เล่นเท่านั้น การบังคับจริงเป็นของ Roblox ที่ไม่ยอมให้โหลดเสียงที่ไม่มีสิทธิ์อยู่แล้ว)
local loadableCache = {}
local checkingAudio = false
local function extractAudioId(text)
	return text:match("^%s*(%d+)%s*$") or text:match("^%s*rbxassetid://(%d+)%s*$")
		or text:match("roblox%.com/library/(%d+)") or text:match("roblox%.com/asset/%?id=(%d+)")
		or text:match("create%.roblox%.com/store/asset/(%d+)")
end
local function audioLoadsHere(text)
	local id = extractAudioId(text)
	if not id then return true end -- รูปแบบรหัสผิด: ให้เซิร์ฟเวอร์บอกเอง
	if loadableCache[id] then return true end
	if checkingAudio then return false end
	checkingAudio = true
	status.Text = tr("กำลังตรวจสอบว่าเพลงเล่นได้...", "Checking whether this audio can play...")
	local probe = Instance.new("Sound")
	probe.Name = "BoomboxLoadProbe"
	probe.Volume = 0
	probe.SoundId = "rbxassetid://" .. id
	probe.Parent = workspace
	local t0 = os.clock()
	while not probe.IsLoaded and os.clock() - t0 < 6 do task.wait(0.1) end
	local ok = probe.IsLoaded
	probe:Destroy()
	checkingAudio = false
	if ok then
		loadableCache[id] = true
		return true
	end
	status.Text = tr(
		"เพลงนี้เล่นไม่ได้: ไม่ใช่ไฟล์เสียง หรือเจ้าของเสียงยังไม่เปิดสิทธิ์ให้เกมนี้ใช้ ลองเลือกเพลงอื่น (เช่นเสียงฟรีจาก Creator Store)",
		"This song can't play: it isn't an audio file, or its owner hasn't allowed this experience to use it. Try another song (e.g. free audio from the Creator Store)")
	return false
end

play.Activated:Connect(function()
	if player:GetAttribute("BoomboxStowed") == true then
		if input.Text ~= "" and not audioLoadsHere(input.Text) then return end
		remote:FireServer("use", input.Text)
	else
		remote:FireServer("stow")
	end
end)
-- พิมพ์ Audio ID แล้วกด Enter = เล่นรหัสนั้นทันที (แทนที่ปุ่มเล่นเพลงเดิมที่เปลี่ยนเป็นปุ่มเก็บ) ถ้าเก็บไว้จะแสดงเพนกวินกลับมาด้วย
input.FocusLost:Connect(function(enterPressed)
	if enterPressed and input.Text ~= "" then
		if not audioLoadsHere(input.Text) then return end
		remote:FireServer("use", input.Text)
	end
end)

local function renderStowState()
	local isStowed = player:GetAttribute("BoomboxStowed") == true
	play.Text = isStowed and tr("▶ ใช้งาน", "▶ Use") or tr("📦 เก็บ", "📦 Stow")
	play.TextColor3 = Color3.new(1, 1, 1)
	play.BackgroundColor3 = isStowed and Color3.fromRGB(35, 170, 105) or Color3.fromRGB(53, 153, 208)
	for _, b in ipairs({ stop, nextButton, shuffleButton }) do
		b.TextTransparency = isStowed and 0.5 or 0
	end
end
player:GetAttributeChangedSignal("BoomboxStowed"):Connect(renderStowState)
renderStowState()
stop.Activated:Connect(function() remote:FireServer("stop") end)
addButton.Activated:Connect(function()
	if input.Text == "" then
		status.Text = tr("ใส่ Audio ID ก่อนเพิ่มเพลง", "Enter an Audio ID before adding a song")
		return
	end
	if not audioLoadsHere(input.Text) then return end
	remote:FireServer("playlistAdd", input.Text)
end)
-- ส่งหมวดที่เปิดอยู่ไปด้วย: ยังไม่เคยเล่นอะไร = เริ่มจากเพลงในหมวดนี้ (เล่นอยู่แล้ว = วนในหมวดของเพลงที่เล่น)
nextButton.Activated:Connect(function() remote:FireServer("playlistNext", selectedCategory) end)
shuffleButton.Activated:Connect(function() remote:FireServer("playlistShuffle", selectedCategory) end)

local openEvent = playerGui:FindFirstChild("OpenBoomboxControls")
if not openEvent then
	openEvent = Instance.new("BindableEvent")
	openEvent.Name = "OpenBoomboxControls"
	openEvent.Parent = playerGui
end
openEvent.Event:Connect(function()
	if player:GetAttribute("HasBoombox") == true then
		panel.Visible = true
		remote:FireServer("playlistCategory", selectedCategory)
		remote:FireServer("playlistGet")
	end
end)

local function updateOwnership()
	local owned = player:GetAttribute("HasBoombox") == true
	openButton.Visible = owned
	if not owned then panel.Visible = false end
end
player:GetAttributeChangedSignal("HasBoombox"):Connect(updateOwnership)
updateOwnership()

remote.OnClientEvent:Connect(function(kind, message, extra)
	if kind == "status" and type(message) == "string" then
		status.Text = message
	elseif kind == "playlist" and type(message) == "table" then
		renderPlaylist(message, extra)
	elseif kind == "playlistAdded" then
		input.Text = ""
		remote:FireServer("playlistCategory", "home")
		selectedCategory = "home" -- เพลงที่เพิ่มเองอยู่หน้าแรก รายการที่เซิร์ฟเวอร์ส่งตามมาจะวาดหน้านี้
	end
end)
