-- BACKUP of game.StarterPlayer.StarterPlayerScripts.MoreMenuGui (LocalScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: paste everything below this header into its Source
-- MoreMenuGui: ปุ่ม "เมนูเพิ่มเติม" (ขีดสามเส้น) แถวซ้ายบนข้างปุ่ม Roblox เปิดรายการ: เพลงและเสียง / วาปไปจุดต่างๆ / สมุดสะสมปลา / ตั้งสถานะ (VIP)
-- (2026-10-02 ผู้เล่นขอ: ย้ายปุ่มพวกนี้เข้าเมนูเดียว ปุ่มเดิมถูกซ่อนในสคริปต์ของแต่ละตัว หน้าต่างยังเป็นของเดิม)
-- แต่ละรายการ = ยิง BindableEvent ของหน้าต่างนั้น: MusicPlayerGui.OpenMusic / WarpGui.OpenWarp / FishIndexGui.OpenFishIndex / VipGui.OpenVip
-- ปุ่มมีจุดแดงเมื่อมีปลาใหม่ในสมุด (FishIndexGui ตั้ง Attribute HasNew)
-- จอย: ปุ่มอยู่ในแถว TopbarRow (TopMenuGamepad เลือกให้) เปิดแล้วเลือกรายการแรกให้ · ▲▼ เลือก · A เปิด · B ปิด

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local TopbarRow = require(script.Parent:WaitForChild("TopbarRow"))
local Localization = require(game:GetService("ReplicatedStorage"):WaitForChild("Localization"))
local player = Players.LocalPlayer
local function tr(th, en)
	return Localization.Pick(Localization.GetLanguage(player), th, en)
end -- อ่านภาษาปัจจุบันของผู้เล่นทุกครั้งที่เรียก
local playerGui = player:WaitForChild("PlayerGui")

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)

local ENTRIES = {
	{ id = "music", icon = "🎵", th = "เสียง", en = "Sound", gui = "MusicPlayerGui", event = "OpenMusic" },
	{ id = "warp", icon = "🧭", th = "วาป", en = "Warp", gui = "WarpGui", event = "OpenWarp" },
	-- "สัตว์ขี่" เอาออกจากเมนูแล้ว 2026-10-16 (ผู้ใช้: เมนูเพิ่มเติมไม่เอาสัตว์ขี่แล้ว) อยู่ในกระเป๋าแท็บ 🐴 สัตว์ขี่ + ปุ่ม H / ปุ่ม 🐴 แทน
	{ id = "servers", icon = "🌐", th = "เซิร์ฟเวอร์", en = "Servers", gui = "ServerBrowserGui", event = "OpenServerBrowser" },
	{ id = "fish", icon = "📖", th = "สมุดปลา", en = "Fish Book", gui = "FishIndexGui", event = "OpenFishIndex" },
	-- เมนูเรียง 2 คอลัมน์ ซ้าย→ขวา ออเดอร์ก่อนสมุดพืช = สมุดพืชอยู่ใต้สมุดปลาพอดี (2026-10-31 ผู้ใช้ขอ)
	{ id = "orders", icon = "📋", th = "ออเดอร์", en = "Orders", gui = "OrderBoardGui", event = "OpenOrderBoard" }, -- 2026-10-31 กระดานออเดอร์ สวิตช์เดียวกับสมุดพืช
	{ id = "cropbook", icon = "🌱", th = "สมุดพืช", en = "Crop Book", gui = "CropBookGui", event = "OpenCropBook" }, -- 2026-10-30 สวิตช์ CropBookConfig.IsEnabled (FarmEndgame2026 แพตช์หน้า)
	{ id = "contest", icon = "🏆", th = "ประกวดผัก", en = "Crop Contest", gui = "CropContestGui", event = "OpenCropContest" }, -- 2026-10-31 ประกวดผักยักษ์ สวิตช์เดียวกับสมุดพืช
	{ id = "badges", icon = "🏅", th = "เหรียญตรา", en = "Badges", gui = "AchievementGui", event = "OpenAchievement" }, -- 2026-11-04 สวิตช์ AchievementConfig.ENABLED
	{ id = "vip", icon = "👑", th = "ตั้งสถานะ", en = "VIP Status", gui = "VipGui", event = "OpenVip" },
	-- 📘 "บทเรียน" เอาออกแล้ว 2026-10-27 (ปิดบทเรียนผู้เล่นใหม่) · เปิดคืน: { id = "tutorial", icon = "📘", th = "บทเรียน", en = "Tutorial", gui = "TutorialGui", event = "OpenTutorial" } (updateTutorialEntry ยังอยู่ ไม่มีรายการนี้ = ไม่ทำอะไร)
	{ id = "graphics", icon = "⚙️", th = "กราฟิก", en = "Graphics", gui = "GraphicsGui", event = "OpenGraphics" },

	{ id = "time", icon = "🕒", th = "เวลาในเกม", en = "Time of day", gui = "PersonalTimeGui", event = "OpenPersonalTime" },	{ id = "photo", icon = "📷", th = "โหมดถ่ายภาพ", en = "Photo Mode", gui = "PhotoModeGui", event = "OpenPhoto" }, -- ซ่อน UI ทั้งหมด (2026-10-03) -- เลือกระดับกราฟิกตามเครื่อง (2026-10-03)
	{ id = "redeem", icon = "🎟️", th = "แลกโค้ด", en = "Redeem Code", gui = "SultanRedeemGui", event = "OpenRedeemCodeMenu" },
	-- 2026-11-13 ผู้ใช้ขอ: ย้ายปุ่ม 💃 ท่าเต้นจากแถวบนมาอยู่ในเมนูนี้ (ปุ่มเดิมถูกซ่อนท้ายสคริปต์นี้ หัวข้อ "ปุ่มเดิมบนแถวบน") อยู่ท้ายรายการ เพื่อไม่ให้ตำแหน่ง 2 คอลัมน์ของรายการเดิมเลื่อน
	-- (Music Box เคยเป็นรายการในเมนูนี้ช่วงสั้นๆ วันเดียวกัน แล้วผู้ใช้ให้ย้ายปุ่มเพนกวินมาอยู่ข้างปุ่ม ☰ แทน)
	{ id = "emote", icon = "💃", th = "ท่าเต้น", en = "Dance", gui = "EmoteGui", event = "OpenEmotes" },
}
-- สัตว์ขี่ยังไม่เปิด (MountConfig.Enabled = false) = ไม่มีปุ่ม "สัตว์ขี่" ในเมนู (2026-10-16)
do
	local MountConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("MountConfig"))
	if not MountConfig.IsEnabled() then
		for i = #ENTRIES, 1, -1 do
			if ENTRIES[i].id == "mount" then table.remove(ENTRIES, i) end
		end
	end
	if not require(game:GetService("ReplicatedStorage"):WaitForChild("AchievementConfig")).ENABLED then
		for i = #ENTRIES, 1, -1 do
			if ENTRIES[i].id == "badges" then table.remove(ENTRIES, i) end
		end
	end
	-- สมุดพืชยังไม่ปล่อย = ไม่มีปุ่ม (2026-10-30)
	local CropBookConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("CropBookConfig"))
	if not CropBookConfig.IsEnabled() then
		for i = #ENTRIES, 1, -1 do
			if ENTRIES[i].id == "cropbook" or ENTRIES[i].id == "orders" or ENTRIES[i].id == "contest" then table.remove(ENTRIES, i) end
		end
	end
end

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0); c.Parent = obj; return c end

-- ============ ปุ่มในแถวซ้ายบน ============
local row = TopbarRow.Get()
local topGui = row.Parent -- TopbarRowGui (ใช้ระบบพิกัดเดียวกับแถว วางเมนูใต้ปุ่มได้ตรง)

local moreButton = Instance.new("TextButton")
moreButton.Name = "MoreButton"
moreButton.Size = UDim2.new(0, 44, 0, 44)
moreButton.BackgroundColor3 = Color3.fromRGB(255, 250, 230)
moreButton.Text = ""
moreButton.AutoButtonColor = true
moreButton.Selectable = true
moreButton.LayoutOrder = 1
moreButton.Parent = row
corner(moreButton)
do
	local st = Instance.new("UIStroke")
	st.Color = COLOR_BORDER
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = moreButton
	-- ขีดสามเส้น (วาดด้วยกรอบ ไม่พึ่งฟอนต์)
	for i = 0, 2 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0.5, 0, 0.5, (i - 1) * 7)
		bar.Size = UDim2.new(0, 20, 0, 3)
		bar.BackgroundColor3 = COLOR_TEXT
		bar.BorderSizePixel = 0
		bar.Parent = moreButton
		corner(bar)
	end
end
local moreDot = Instance.new("Frame")
moreDot.Name = "NewDot"
moreDot.Size = UDim2.new(0, 12, 0, 12)
moreDot.Position = UDim2.new(1, -10, 0, -2)
moreDot.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
moreDot.Visible = false
moreDot.ZIndex = 3
moreDot.Parent = moreButton
corner(moreDot)

-- ============ ฉากหลังจับการแตะนอกเมนู (ต่ำกว่าแถวปุ่ม จึงกดปุ่มเมนูได้ตามปกติ) ============
local dimGui = Instance.new("ScreenGui")
dimGui.Name = "MoreMenuDim"
dimGui.ResetOnSpawn = false
dimGui.DisplayOrder = 4
dimGui.IgnoreGuiInset = true
dimGui.Enabled = false
dimGui.Parent = playerGui
local dim = Instance.new("TextButton")
dim.Size = UDim2.new(1, 0, 1, 0)
dim.BackgroundTransparency = 1
dim.Text = ""
dim.AutoButtonColor = false
dim.Selectable = false
dim.Parent = dimGui

-- ============ รายการเมนู (ธีมนากน้อย 2026-12-10 ตามรูป ref: กรอบไม้กลางจอ หัวนากโผล่ด้านบน หัวข้อ "Menu" การ์ด 2 คอลัมน์ ไอคอนรูป) ============
-- ขนาดออกแบบคงที่ แล้วย่อด้วย UIScale ให้พอดีจอ · จอเตี้ย (มือถือแนวนอน) ใช้ 3 คอลัมน์
-- คืนแบบเดิม: backups/MoreMenuGui_before_otterTheme_20261210.lua
local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("UiTheme"))
local ICON_IMAGE = {
	music = "icon_sound", warp = "icon_warp", servers = "icon_servers", fish = "icon_fishbook",
	badges = "icon_badges", vip = "icon_vip", graphics = "icon_graphics", time = "icon_time",
	photo = "icon_photo", redeem = "icon_redeem", emote = "icon_dance",
}
local CELL_W, CELL_H, GAP = 250, 56, 10
local PAD, HEADER, BORDER = 20, 66, 9
-- 2026-12-11 ผู้ใช้ขอ: นากแบบเดียวกับแถบรีสตาร์ท (RestartNoticeGui) = หัว 3D (AnnouncementOtterTemplate ใน ViewportFrame) + มือวาด 2 ข้าง ขยาย OTTER_S เท่า
-- คืนแบบรูปภาพ otter_peek: backups/MoreMenuGui_before_3dOtter_20261211.lua
local OTTER_S = 2.2
local OTTER_W = math.floor(110 * OTTER_S)
local OTTER_H = math.floor(82 * OTTER_S)
-- ส่วนของรูปนากที่ต่ำกว่าขอบบนกรอบ (อุ้งเท้า) · 2026-12-10: คางทึบถึงแถว 107 (108 โปร่งครึ่ง) เดิมคิดจาก 109 แบบปัดลง = มีช่องใสใต้คาง → ใช้ 108 ปัดขึ้น (คางเกยหลังเส้นขอบกรอบ)
-- รอบสุดท้าย: นากอยู่บนกรอบทั้งตัว ให้คาง (จบแถว 107) วางบนเส้นขอบเข้มพอดี (เส้น = UIStroke หนา 3 นอกกรอบ) ค่าเป็นทศนิยมได้
local OTTER_SINK = math.floor(25 * OTTER_S) -- ส่วนของหัวที่หลบหลังกรอบ (เหมือน HEAD_OVERLAP ของแถบรีสตาร์ท)

local panelGui = Instance.new("ScreenGui")
panelGui.Name = "MoreMenuPanelGui"
panelGui.ResetOnSpawn = false
panelGui.DisplayOrder = 6 -- เหนือฉากหลังจับการแตะ (4) และแถวปุ่มบน (5)
panelGui.IgnoreGuiInset = true
panelGui.Parent = playerGui

-- panel = กล่องใส (กรอบไม้ + หัวนาก) อยู่กลางจอ
local panel = Instance.new("Frame")
panel.Name = "MoreMenuPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.BackgroundTransparency = 1
panel.Visible = false
panel.SelectionGroup = true
panel.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
panel.Parent = panelGui
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

local wood, inner = Theme.WoodFrame(panel, 30, BORDER)
wood.ZIndex = 1
inner.ZIndex = 2

-- หัวข้อ "Menu" + รอยเท้าสองข้าง
local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.AnchorPoint = Vector2.new(0.5, 0)
title.Position = UDim2.new(0.5, 0, 0, 10)
title.Size = UDim2.new(0, 220, 0, HEADER - 14)
title.FontFace = Theme.Font
title.TextSize = 40
title.TextColor3 = Theme.Color.Title
title.Text = tr("เมนู", "Menu")
title.ZIndex = 3
title.Parent = inner
for _, side in ipairs({ -1, 1 }) do
	local paw = Instance.new("ImageLabel")
	paw.Name = "TitlePaw"
	paw.BackgroundTransparency = 1
	paw.Image = Theme.Image.deco_paw
	paw.ImageColor3 = Color3.fromRGB(215, 160, 120)
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.new(0.5, side * 190, 0, 10 + (HEADER - 14) / 2) -- 150 → 190 (2026-12-10) ห่างจากอุ้งเท้านาก ไม่เบียดกัน
	paw.Size = UDim2.fromOffset(28, 28)
	paw.Rotation = side * 15
	paw.ZIndex = 3
	paw.Parent = inner
end

-- ตารางการ์ด
local grid = Instance.new("Frame")
grid.Name = "Grid"
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(PAD, HEADER)
grid.Size = UDim2.new(1, -PAD * 2, 1, -HEADER - PAD)
grid.ZIndex = 3
grid.Parent = inner
local gridLayout = Instance.new("UIGridLayout")
gridLayout.Name = "EntryGrid"
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.CellPadding = UDim2.fromOffset(GAP, GAP)
gridLayout.CellSize = UDim2.fromOffset(CELL_W, CELL_H)
gridLayout.FillDirectionMaxCells = 2
gridLayout.Parent = grid

-- หัวนากโผล่จากขอบบน (2026-12-11 แบบเดียวกับแถบรีสตาร์ท RestartNoticeGui): หัว 3D ใน ViewportFrame อยู่หลังกรอบไม้ (คางหลบใต้ขอบ)
-- + อุ้งมือวาดด้วย Frame 2 ข้าง (สีขน ขอบเข้ม นิ้วชมพู 3 นิ้ว) ทับขอบบนกรอบ · ขนาด = ของแถบรีสตาร์ท × OTTER_S
local otterView = Instance.new("ViewportFrame")
otterView.Name = "OtterHead"
otterView.AnchorPoint = Vector2.new(0.5, 0)
otterView.Position = UDim2.new(0.5, 0, 0, OTTER_SINK - OTTER_H)
otterView.Size = UDim2.fromOffset(OTTER_W, OTTER_H)
otterView.BackgroundTransparency = 1
otterView.Ambient = Color3.fromRGB(215, 215, 215)
otterView.LightColor = Color3.fromRGB(255, 244, 220)
otterView.LightDirection = Vector3.new(-1, -1, -1)
otterView.ZIndex = 0 -- หลังกรอบไม้ (ZIndex 1)
otterView.Parent = panel
local otterWorld = Instance.new("WorldModel")
otterWorld.Parent = otterView
local otterCam = Instance.new("Camera")
otterCam.FieldOfView = 30
otterCam.Parent = otterView
otterView.CurrentCamera = otterCam
local otterFocus = Vector3.zero
local function aimOtter(bob)
	otterCam.CFrame = CFrame.lookAt(otterFocus + Vector3.new(0, 0.12 + bob, -2.75), otterFocus + Vector3.new(0, 0.05 + bob, 0))
end
task.spawn(function()
	local template = game:GetService("ReplicatedStorage"):WaitForChild("AnnouncementOtterTemplate", 30)
	if not template then return end
	local mascot = template:Clone()
	mascot.Name = "OtterMascot"
	mascot.Parent = otterWorld
	mascot:PivotTo(CFrame.Angles(0, math.rad(180), 0))
	local head = mascot:FindFirstChild("Head", true)
	for _, item in ipairs(mascot:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			if item ~= head then item.Transparency = 1 end -- เหลือแค่หัว
		end
	end
	otterFocus = head and head.Position or Vector3.zero
	aimOtter(0)
end)
aimOtter(0)
-- หัวโยกเบาๆ ตอนเมนูเปิด (เหมือนแถบรีสตาร์ท)
game:GetService("RunService").RenderStepped:Connect(function()
	if panel.Visible then aimOtter(math.sin(os.clock() * 2) * 0.05) end
end)

for i, side in ipairs({ -1, 1 }) do
	local paw = Instance.new("Frame")
	paw.Name = "OtterPaw" .. i
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.new(0.5, side * 26 * OTTER_S, 0, 2 * OTTER_S)
	paw.Size = UDim2.fromOffset(24 * OTTER_S, 16 * OTTER_S)
	paw.BackgroundColor3 = Color3.fromRGB(150, 95, 55)
	paw.ZIndex = 6
	paw.Parent = panel
	corner(paw)
	do local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(110, 68, 38) st.Thickness = 1.5 * OTTER_S st.Parent = paw end
	for k = -1, 1 do
		local toe = Instance.new("Frame")
		toe.AnchorPoint = Vector2.new(0.5, 0.5)
		toe.Position = UDim2.new(0.5, k * 6 * OTTER_S, 0.62, 0)
		toe.Size = UDim2.fromOffset(5 * OTTER_S, 5 * OTTER_S)
		toe.BackgroundColor3 = Color3.fromRGB(255, 190, 190)
		toe.BorderSizePixel = 0
		toe.ZIndex = 7
		toe.Parent = paw
		corner(toe)
	end
end

-- รอยเท้าชมพูนอกกรอบ (ตกแต่ง)
for _, d in ipairs({ { 0, -26, 0.30, -12 }, { 1, 26, 0.62, 14 } }) do
	local paw = Instance.new("ImageLabel")
	paw.Name = "SidePaw"
	paw.BackgroundTransparency = 1
	paw.Image = Theme.Image.deco_paw
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.new(d[1], d[2], d[3], 0)
	paw.Size = UDim2.fromOffset(44, 44)
	paw.Rotation = d[4]
	paw.ZIndex = 1
	paw.Parent = panel
end

local entryButtons = {}
local entryLabels = {}
local entryDots = {}
local closeMenu
local updateTutorialEntry
for i, entry in ipairs(ENTRIES) do
	local b = Instance.new("TextButton")
	b.Name = "Entry_" .. entry.id
	b.LayoutOrder = i
	b.BackgroundColor3 = Theme.Color.Card
	b.Text = ""
	b.AutoButtonColor = false
	b.Selectable = true
	b.ZIndex = 4
	b.Parent = grid
	Theme.Corner(b, 16)
	Theme.Stroke(b, Theme.Color.CardStroke, 2)

	local iconName = ICON_IMAGE[entry.id]
	if iconName then
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Image = Theme.Image[iconName]
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 14, 0.5, 0)
		icon.Size = UDim2.fromOffset(40, 40)
		icon.ZIndex = 5
		icon.Parent = b
	else
		local icon = Instance.new("TextLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 14, 0.5, 0)
		icon.Size = UDim2.fromOffset(40, 40)
		icon.Text = entry.icon
		icon.TextSize = 28
		icon.Font = Enum.Font.GothamBold
		icon.TextColor3 = Theme.Color.Text
		icon.ZIndex = 5
		icon.Parent = b
	end

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -86, 1, 0)
	label.Position = UDim2.new(0, 66, 0, 0)
	label.Text = tr(entry.th, entry.en)
	label.TextSize = 21
	label.FontFace = Theme.Font
	label.TextColor3 = Theme.Color.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.ZIndex = 5
	label.Parent = b

	local dot = Instance.new("Frame")
	dot.Name = "NewDot"
	dot.AnchorPoint = Vector2.new(1, 0.5)
	dot.Position = UDim2.new(1, -12, 0.5, 0)
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.BackgroundColor3 = Theme.Color.Red
	dot.Visible = false
	dot.ZIndex = 6
	dot.Parent = b
	Theme.Corner(dot)
	entryDots[entry.id] = dot

	-- สีการ์ดตอนชี้ / เลือกด้วยจอย / กด
	local hovered, selected = false, false
	local function paint()
		b.BackgroundColor3 = (hovered or selected) and Theme.Color.CardHover or Theme.Color.Card
	end
	b.MouseEnter:Connect(function() hovered = true; paint() end)
	b.MouseLeave:Connect(function() hovered = false; paint() end)
	b.SelectionGained:Connect(function() selected = true; paint() end)
	b.SelectionLost:Connect(function() selected = false; paint() end)

	entryButtons[i] = b
	entryLabels[entry.id] = label
	b.Activated:Connect(function()
		hovered = false; paint()
		closeMenu()
		local g = playerGui:FindFirstChild(entry.gui)
		local ev = g and g:FindFirstChild(entry.event)
		if ev then ev:Fire() end
	end)
end

-- กรอบทองตอนเลือก (จอย)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 10)
do
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox
end
for _, b in ipairs(entryButtons) do b.SelectionImageObject = selectBox end

-- ============ เปิด / ปิด ============
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(panel)
end
closeMenu = function()
	panel.Visible = false
	dimGui.Enabled = false
	if selectionInside() then GuiService.SelectedObject = nil end
end
-- จัดขนาด: 2 คอลัมน์ (เหมือนรูป ref) · จอเตี้ยที่ 2 คอลัมน์ต้องย่อมาก = 3 คอลัมน์ · แล้วย่อทั้งก้อนด้วย UIScale ให้พอดีจอ
local function applyColumns()
	local vp = panelGui.AbsoluteSize
	local function sizeFor(cols)
		local rows = math.ceil(#entryButtons / cols)
		local w = cols * CELL_W + (cols - 1) * GAP + PAD * 2 + BORDER * 2
		local h = HEADER + rows * CELL_H + (rows - 1) * GAP + PAD + BORDER * 2
		local fit = math.min(1, (vp.X - 24) / (w + 60), (vp.Y - 16) / (h + OTTER_H - OTTER_SINK))
		return w, h, fit
	end
	local cols = 2
	local w, h, fit = sizeFor(2)
	if fit < 0.8 then
		local w3, h3, fit3 = sizeFor(3)
		if fit3 > fit then cols, w, h, fit = 3, w3, h3, fit3 end
	end
	gridLayout.FillDirectionMaxCells = cols
	panel.Size = UDim2.fromOffset(w, h)
	wood.Size = UDim2.fromScale(1, 1)
	panelScale.Scale = math.max(fit, 0.4)
	-- กล่องกลางจอ แต่ดันลงครึ่งหนึ่งของส่วนหัวนากที่ยื่นขึ้นไป
	panel.Position = UDim2.new(0.5, 0, 0.5, (OTTER_H - OTTER_SINK) * panelScale.Scale / 2)
end

local function openMenu()
	-- รีเฟรชคำแปลทุกครั้งที่เปิด เผื่อผู้เล่นเปลี่ยนภาษา Roblox ระหว่างเล่น
	for _, entry in ipairs(ENTRIES) do
		local label = entryLabels[entry.id]
		if label then label.Text = tr(entry.th, entry.en) end
	end
	updateTutorialEntry()
	title.Text = tr("เมนู", "Menu")
	applyColumns()
	panel.Visible = true
	dimGui.Enabled = true
	if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
		GuiService.SelectedObject = entryButtons[1]
	end
end
moreButton.Activated:Connect(function()
	if panel.Visible then closeMenu() else openMenu() end
end)
-- ทดสอบใน Studio: เซิร์ฟเวอร์ตั้ง Attribute DevOpenMoreMenu = true บนผู้เล่น = เปิดเมนู
if game:GetService("RunService"):IsStudio() then
	player:GetAttributeChangedSignal("DevOpenMoreMenu"):Connect(function()
		if player:GetAttribute("DevOpenMoreMenu") then openMenu() end
	end)
end
dim.Activated:Connect(closeMenu)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and panel.Visible then closeMenu() end
end)

-- ============ รายการ "บทเรียน": ข้อความตามสถานะ ============
-- กำลังทำ (TutorialStep > 0) = ซ่อน/แสดงภารกิจ / จบหรือข้ามแล้วแต่ยังไม่เคยได้รางวัล = ทำบทเรียน · รับ 100,000 / ได้รางวัลแล้ว = เรียนวิธีเล่นอีกครั้ง
updateTutorialEntry = function()
	local label = entryLabels.tutorial
	if not label then return end
	local step = player:GetAttribute("TutorialStep") or 0
	if step > 0 then
		label.Text = tr("ซ่อน/แสดงภารกิจ", "Show/Hide Quests")
	elseif player:GetAttribute("TutorialRewarded") == false then
		label.Text = tr("ทำบทเรียน · รับ 100,000", "Tutorial · Get 100,000")
	else
		label.Text = tr("เรียนวิธีเล่นอีกครั้ง", "Replay Tutorial")
	end
end
player:GetAttributeChangedSignal("TutorialStep"):Connect(updateTutorialEntry)
player:GetAttributeChangedSignal("TutorialRewarded"):Connect(updateTutorialEntry)
updateTutorialEntry()

-- ============ จุดแดง: มีปลาใหม่ในสมุดสะสมปลา / ฟาร์มไก่ใหม่ (ยังไม่เคยเปิดหน้าต่างไก่ 2026-10-25) ============
local fishHasNew = false
local function refreshMoreDot()
	-- 2026-11-18 ผู้ใช้สั่ง: ไม่แสดงจุดแดงฟาร์มไก่ใหม่ (ChickenNew) ที่ ☰ และรายการวาปแล้ว · คืน: backups/MoreMenuGui_before_noChickenNew_20261118.lua
	local chickenNew = false
	-- สมุดพืช: มีรางวัลรอกดรับ (Attribute CropBookClaimable จาก CropBook) 2026-10-30
	local cropClaim = (tonumber(player:GetAttribute("CropBookClaimable")) or 0) > 0 and entryDots.cropbook ~= nil
	moreDot.Visible = fishHasNew or chickenNew or cropClaim
	if entryDots.warp then entryDots.warp.Visible = chickenNew end
	if entryDots.cropbook then entryDots.cropbook.Visible = cropClaim end
end
player:GetAttributeChangedSignal("ChickenNew"):Connect(refreshMoreDot)
player:GetAttributeChangedSignal("CropBookClaimable"):Connect(refreshMoreDot)
refreshMoreDot()
local function watchFishIndex(g)
	local function refresh()
		local has = g:GetAttribute("HasNew") == true
		fishHasNew = has
		entryDots.fish.Visible = has
		refreshMoreDot()
	end
	g:GetAttributeChangedSignal("HasNew"):Connect(refresh)
	refresh()
end
task.spawn(function()
	local g = playerGui:WaitForChild("FishIndexGui", 60)
	if g then watchFishIndex(g) end
end)

-- ============ ปุ่มเดิมบนแถวบน (2026-11-13 ผู้ใช้ขอ) ============
-- ทำจากสคริปต์นี้ ไม่ได้แก้ EmoteGui / BoomboxBackClient
-- 1) ปุ่ม 💃 ของ EmoteGui (TopbarRowGui.Row.EmoteButton): ซ่อน เพราะย้ายเข้าเมนูนี้แล้ว (ปุ่ม G ยังเปิดท่าเต้นได้)
--    เอาปุ่มกลับ: ลบข้อ 1 + ลบรายการ emote ใน ENTRIES
-- 2) ปุ่มเพนกวิน Music Box ของ BoomboxBackClient (BoomboxControlGui.OpenBoomboxButton เดิมอยู่กึ่งกลางบนจอ):
--    ย้ายตัวปุ่มมาอยู่ในแถวนี้ต่อจาก ☰ (LayoutOrder 2) · การกดและการแสดงเฉพาะคนที่มี Music Box (HasBoombox) ยังเป็นของ BoomboxBackClient ตามเดิม
--    กึ่งกลางบนจอตอนนี้เป็นปุ่ม "?" วิธีเล่น (HowToPlayGui) · คืนที่เดิม: ลบข้อ 2 แล้วย้ายปุ่ม "?" ไปที่อื่น
task.spawn(function()
	local b = row:WaitForChild("EmoteButton", 60)
	if not b then return end
	b.Visible = false
end)
task.spawn(function()
	local g = playerGui:WaitForChild("BoomboxControlGui", 60)
	local b = g and g:WaitForChild("OpenBoomboxButton", 30)
	if not b then return end
	b.LayoutOrder = 2
	b.Parent = row
end)
