-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.TrashEventGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- TrashEventGui: หน้าจออีเวนต์ "ทะเลสาบวิกฤต! ช่วยน้องนากเก็บขยะ" (สร้าง 2026-10-12) ค่าต่างๆ ดู ReplicatedStorage.TrashEventConfig
-- อ่านสถานะจาก workspace Attribute (TrashEventActive / EndsAt / Round / Collected / Goal / Cleared) ที่ TrashEventService ตั้ง
--   + Attribute บนตัวผู้เล่น TrashCount (ขยะที่เก็บวันนี้) / TrashClaimed (รับรางวัลภารกิจไปกี่ขั้น)
-- 1) การ์ดรายละเอียดกลางจอ (น้องนากถือกระชอน + ภารกิจ + ปุ่มวาปไปทะเลสาบ) ไม่เด้งเอง: กดป้ายเล็ก / คุยกับน้องนาก = เปิด
-- 2) ป้ายเล็กมุมซ้ายบน: เวลาที่เหลือ + ความคืบหน้าภารกิจ
-- 3) ขยะลอยน้ำ (แท็ก TrashFloat) ลอยโยกเบาๆ + ป้ายเหนือหัวน้องนาก (แท็ก TrashOtterNpc) ทำฝั่งผู้เล่น (แยกภาษาได้)
-- จอย: เปิดการ์ดแล้วเลือกปุ่มวาปให้ · B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("TrashEventConfig"))
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local assets = ReplicatedStorage:WaitForChild("TrashEventAssets")

local CREAM = Color3.fromRGB(255, 250, 237)
local BORDER = Color3.fromRGB(207, 161, 87)
local TEXT = Color3.fromRGB(88, 58, 35)
local SUB = Color3.fromRGB(105, 91, 76)
local GOLD = Color3.fromRGB(255, 214, 110)
local GREEN = Color3.fromRGB(63, 163, 116)
local TEAL = Color3.fromRGB(58, 150, 160)

local function corner(obj, r) local c = Instance.new("UICorner") c.CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0) c.Parent = obj return c end
local function stroke(obj, color, thickness) local s = Instance.new("UIStroke") s.Color = color s.Thickness = thickness s.Parent = obj return s end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = size
	l.TextColor3 = color
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text
	l.Parent = parent
	return l
end
local function comma(n)
	local out = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function timeLeft()
	local left = math.max(0, math.floor((workspace:GetAttribute("TrashEventEndsAt") or 0) - workspace:GetServerTimeNow()))
	return string.format("%d:%02d", left // 60, left % 60)
end
local function isActive() return workspace:GetAttribute("TrashEventActive") == true end
local function isCleared() return workspace:GetAttribute("TrashEventCleared") == true end
local function myCount() return player:GetAttribute("TrashCount") or 0 end

local gui = Instance.new("ScreenGui")
gui.Name = "TrashEventGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 24
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

-- ============ ป้ายเล็กมุมซ้ายบน ============
local pill = Instance.new("TextButton")
pill.Name = "Pill"
-- 2026-10-12 ผู้ใช้ขอ: หน้าตาเดียวกับป้ายฝนตก (WeatherClient RainPill ที่ y 64) = พื้นหลังโปร่งใส ไม่มีขอบ ตัวหนังสือขาวขอบน้ำเงินเข้ม
--   วางต่อใต้ป้ายฝนพอดี (y 92) ฝนตกพร้อมอีเวนต์จะไม่ทับกัน
pill.Position = UDim2.fromOffset(12, 92)
pill.Size = UDim2.fromOffset(0, 30)
pill.AutomaticSize = Enum.AutomaticSize.X
pill.BackgroundTransparency = 1
pill.Font = Enum.Font.GothamBold
pill.TextSize = 14
pill.TextColor3 = Color3.new(1, 1, 1)
pill.TextStrokeColor3 = Color3.fromRGB(25, 45, 80)
pill.TextStrokeTransparency = 0.2
pill.Text = ""
pill.AutoButtonColor = false
pill.Selectable = false
pill.Visible = false
pill.Parent = gui

-- ============ การ์ดประกาศ ============
local W, H = 590, 344
local overlay = Instance.new("TextButton")
overlay.Name = "Overlay"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.fromRGB(21, 28, 39)
overlay.BackgroundTransparency = 0.4
overlay.AutoButtonColor = false
overlay.Text = ""
overlay.Selectable = false
overlay.Visible = false
overlay.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(W, H)
panel.BackgroundColor3 = CREAM
panel.BorderSizePixel = 0
panel.Active = true
panel.SelectionGroup = true
panel.SelectionBehaviorUp, panel.SelectionBehaviorDown = Enum.SelectionBehavior.Stop, Enum.SelectionBehavior.Stop
panel.SelectionBehaviorLeft, panel.SelectionBehaviorRight = Enum.SelectionBehavior.Stop, Enum.SelectionBehavior.Stop
panel.Parent = overlay
corner(panel, 20)
stroke(panel, BORDER, 2.5)
local scale = Instance.new("UIScale")
scale.Parent = panel

-- น้องนากถือกระชอน (โมเดลเดียวกับตัวที่ยืนที่ทะเลสาบ)
local viewport = Instance.new("ViewportFrame")
viewport.Name = "Otter"
viewport.Position = UDim2.fromOffset(10, 22)
viewport.Size = UDim2.fromOffset(222, 300)
viewport.BackgroundColor3 = Color3.fromRGB(214, 240, 236)
viewport.Ambient = Color3.fromRGB(215, 215, 215)
viewport.LightColor = Color3.fromRGB(255, 244, 220)
viewport.LightDirection = Vector3.new(-1, -1, -1)
viewport.Parent = panel
corner(viewport, 16)
local world = Instance.new("WorldModel")
world.Parent = viewport
local camera = Instance.new("Camera")
camera.FieldOfView = 30
camera.Parent = viewport
viewport.CurrentCamera = camera
local mascot = assets:FindFirstChild("OtterCleaner")
if mascot then
	mascot = mascot:Clone()
	mascot:PivotTo(CFrame.new())
	mascot.Parent = world
end
local function aimCamera(t)
	local sway = math.sin(t * 0.8) * 0.22
	local focus = Vector3.new(-0.5, 4.3, 0)
	camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.sin(sway) * 20, 0.6, math.cos(sway) * 20), focus)
end
aimCamera(0)

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Text = "X"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.Selectable = true
closeButton.Parent = panel
corner(closeButton)

local RX, RW = 246, W - 246 - 18
local title = label(panel, "", 20, TEXT, true)
title.Name = "Title"
title.Position = UDim2.fromOffset(RX, 16)
title.Size = UDim2.fromOffset(RW - 40, 26)
local body = label(panel, "", 14, SUB, false)
body.Name = "Body"
body.TextYAlignment = Enum.TextYAlignment.Top
body.Position = UDim2.fromOffset(RX, 46)
body.Size = UDim2.fromOffset(RW, 54)
local infoLine = label(panel, "", 13, TEAL, true)
infoLine.Name = "Info"
infoLine.Position = UDim2.fromOffset(RX, 102)
infoLine.Size = UDim2.fromOffset(RW, 18)
infoLine.TextWrapped = false
infoLine.TextScaled = true -- ข้อความยาวขึ้น (เพิ่มปลากินเร็ว) ย่อให้พอดีบรรทัดเดียว ไม่เกินขนาด 13
do local limit = Instance.new("UITextSizeConstraint") limit.MaxTextSize = 13 limit.MinTextSize = 8 limit.Parent = infoLine end

local missions = Instance.new("Frame")
missions.Name = "Missions"
missions.Position = UDim2.fromOffset(RX, 126)
missions.Size = UDim2.fromOffset(RW, 130)
missions.BackgroundColor3 = Color3.new(1, 1, 1)
missions.Parent = panel
corner(missions, 12)
local missionTitle = label(missions, "", 13, TEXT, true)
missionTitle.Position = UDim2.fromOffset(10, 6)
missionTitle.Size = UDim2.new(1, -20, 0, 18)
local missionRows = {}
for i, m in ipairs(Config.MILESTONES) do
	local row = Instance.new("Frame")
	row.Name = "Mission" .. i
	row.Position = UDim2.fromOffset(8, 26 + (i - 1) * 25)
	row.Size = UDim2.new(1, -16, 0, 22)
	row.BackgroundColor3 = GOLD
	row.BackgroundTransparency = 0.45
	row.Parent = missions
	corner(row, 8)
	local l = label(row, "", 13, TEXT, true)
	l.Position = UDim2.fromOffset(8, 0)
	l.Size = UDim2.new(1, -16, 1, 0)
	missionRows[i] = { row = row, label = l, def = m }
end
local goalBack = Instance.new("Frame")
goalBack.Name = "GoalBar"
goalBack.Position = UDim2.new(0, 8, 1, -24)
goalBack.Size = UDim2.new(1, -16, 0, 18)
goalBack.BackgroundColor3 = Color3.fromRGB(226, 232, 226)
goalBack.Parent = missions
corner(goalBack, 9)
local goalFill = Instance.new("Frame")
goalFill.Size = UDim2.fromScale(0, 1)
goalFill.BackgroundColor3 = Color3.fromRGB(120, 200, 215)
goalFill.BorderSizePixel = 0
goalFill.Parent = goalBack
corner(goalFill, 9)
local goalText = label(goalBack, "", 12, TEXT, true)
goalText.Size = UDim2.fromScale(1, 1)
goalText.TextXAlignment = Enum.TextXAlignment.Center
goalText.ZIndex = 2

local warpButton = Instance.new("TextButton")
warpButton.Name = "WarpButton"
warpButton.Position = UDim2.fromOffset(RX, 270)
warpButton.Size = UDim2.fromOffset(RW - 104, 52)
warpButton.BackgroundColor3 = GREEN
warpButton.TextColor3 = Color3.new(1, 1, 1)
warpButton.Font = Enum.Font.GothamBold
warpButton.TextSize = 17
warpButton.TextWrapped = true
warpButton.Text = tr("🌫️ วาปไปทะเลสาบ", "🌫️ Warp to the lake")
warpButton.Selectable = true
warpButton.Parent = panel
corner(warpButton, 12)
local laterButton = Instance.new("TextButton")
laterButton.Name = "LaterButton"
laterButton.Position = UDim2.fromOffset(RX + RW - 96, 270)
laterButton.Size = UDim2.fromOffset(96, 52)
laterButton.BackgroundColor3 = Color3.fromRGB(196, 188, 176)
laterButton.TextColor3 = Color3.new(1, 1, 1)
laterButton.Font = Enum.Font.GothamBold
laterButton.TextSize = 15
laterButton.Text = tr("ไว้ก่อน", "Later")
laterButton.Selectable = true
laterButton.Parent = panel
corner(laterButton, 12)

local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
stroke(selectBox, Color3.fromRGB(255, 190, 40), 3.5)
corner(selectBox, 12)
for _, b in ipairs({ warpButton, laterButton, closeButton }) do b.SelectionImageObject = selectBox end

local function fit()
	local size = gui.AbsoluteSize
	if size.X < 10 or size.Y < 10 then size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600) end
	scale.Scale = math.clamp(math.min((size.X - 24) / W, (size.Y - 24) / H), 0.5, 1.2)
end
fit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

-- ============ อัปเดตข้อความ ============
local function refresh()
	local active, cleared = isActive(), isCleared()
	local count, claimed = myCount(), player:GetAttribute("TrashClaimed") or 0
	pill.Visible = active
	if not active then return end
	local nextGoal
	for _, m in ipairs(Config.MILESTONES) do
		if count < m.Count then nextGoal = m.Count break end
	end
	pill.Text = (cleared and tr("✨ ทะเลสาบสะอาดแล้ว", "✨ Lake is clean") or tr("🦦 ช่วยนากเก็บขยะ", "🦦 Help the otter"))
		.. " · ⏳ " .. timeLeft() .. " · 🗑️ " .. (nextGoal and (count .. "/" .. nextGoal) or ("✅ " .. count))
	if not overlay.Visible then return end
	if cleared then
		title.Text = tr("✨ ทะเลสาบสะอาดแล้ว!", "✨ The lake is clean!")
		body.Text = tr("ขอบคุณน้า~ น้ำใสแจ๋วเลย แต่ยังมีขยะตกค้างใต้น้ำ มาช่วยตกต่อได้จนหมดเวลาเลย",
			"Thank you! The water is sparkling, but there is still trash below. Keep fishing it out until time runs out.")
	else
		title.Text = tr("🦦 ช่วยด้วยย! ขยะเต็มทะเลสาบ", "🦦 Help! The lake is full of trash")
		body.Text = tr("ขยะลอยมาเต็มทะเลสาบหมอกเช้า นากเก็บคนเดียวไม่ไหวแล้ว มาช่วยกันตกขยะขึ้นจากน้ำหน่อยน้า~",
			"Trash has drifted all over Misty Lake and the otter can't keep up alone. Come fish the trash out of the water!")
	end
	-- (2026-10-12 ผู้ใช้ขอ: ไม่แสดง "เศษเพชร/ทับทิมเพิ่ม" แล้ว ตัวคูณ VALUABLE_MULT ยังทำงานเหมือนเดิม)
	infoLine.Text = string.format(tr("🗑️ ขยะ +%d%% · 🎣 ปลากินเร็ว +%d%% · ⏳ %s", "🗑️ Junk +%d%% · 🎣 bites +%d%% · ⏳ %s"),
		math.floor(Config.JUNK_BONUS * 100 + 0.5), math.floor((Config.BITE_BONUS or 0) * 100 + 0.5), timeLeft())
	missionTitle.Text = string.format(tr("ภารกิจวันนี้ · เก็บแล้ว %d ชิ้น", "Today's missions · %d collected"), count)
	for i, r in ipairs(missionRows) do
		local done = i <= claimed
		r.label.Text = string.format(tr("%s เก็บขยะ %d ชิ้น   💰 %s", "%s Collect %d junk   💰 %s"), done and "✅" or "⬜", r.def.Count, comma(r.def.Coins))
		r.row.BackgroundColor3 = done and Color3.fromRGB(150, 215, 170) or GOLD
	end
	local collected, goal = workspace:GetAttribute("TrashEventCollected") or 0, workspace:GetAttribute("TrashEventGoal") or 0
	if goal <= 0 then
		-- ไม่มีเป้ารวม (TrashEventConfig.GOAL_ENABLED = false 2026-10-13): บอกแค่ยอดที่ทุกคนเก็บได้ในรอบนี้
		goalFill.Size = UDim2.fromScale(1, 1)
		goalText.Text = string.format(tr("รอบนี้ทุกคนช่วยกันเก็บแล้ว %d ชิ้น", "This round: %d collected together"), collected)
		return
	end
	goalFill.Size = UDim2.fromScale(cleared and 1 or math.clamp(collected / goal, 0, 1), 1)
	-- (2026-10-12 ผู้ใช้ขอ: ไม่แจกเหรียญยกเซิร์ฟแล้ว แถบนี้บอกแค่ความคืบหน้าการช่วยกันเก็บ)
	goalText.Text = cleared and tr("✨ ช่วยกันเก็บครบแล้ว ทะเลสาบสะอาด!", "✨ All cleaned up. The lake is clean!")
		or string.format(tr("ทุกคนช่วยกันเก็บแล้ว %d/%d ชิ้น", "Everyone together: %d/%d"), collected, goal)
end

-- ============ เปิด/ปิดการ์ด ============
local GAMEPAD = { [Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true, [Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true }
local function closeCard()
	if not overlay.Visible then return end
	overlay.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end
local function openCard()
	if not isActive() or overlay.Visible then return end
	overlay.Visible = true
	refresh()
	local target = scale.Scale
	scale.Scale = target * 0.8
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
	task.delay(0.35, fit)
	if GAMEPAD[UserInputService:GetLastInputType()] then
		task.defer(function() if overlay.Visible then GuiService.SelectedObject = warpButton end end)
	end
end
closeButton.Activated:Connect(closeCard)
laterButton.Activated:Connect(closeCard)
overlay.Activated:Connect(closeCard)
pill.Activated:Connect(openCard)
warpButton.Activated:Connect(function()
	local warp = remoteEvents:FindFirstChild("WarpRequest")
	if warp then warp:FireServer(Config.WARP_ID) end
	closeCard()
end)
UserInputService.InputBegan:Connect(function(input)
	if not overlay.Visible then return end
	if input.KeyCode == Enum.KeyCode.ButtonB then closeCard() return end
	if GAMEPAD[input.UserInputType] and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui)) then
		GuiService.SelectedObject = warpButton
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if prompt.Name == "TrashOtterPrompt" and who == player then openCard() end
end)

-- 2026-10-12 ผู้ใช้ขอ: ตอนอีเวนต์เริ่มแค่ประกาศ (น้องนากโผล่มาพูด ดูส่วน "ประกาศตอนอีเวนต์เริ่ม" ด้านล่าง) การ์ดไม่เด้งเองแล้ว
--   เปิดการ์ดได้จากป้ายเล็กมุมซ้ายบน หรือคุยกับน้องนากที่ทะเลสาบเท่านั้น
workspace:GetAttributeChangedSignal("TrashEventActive"):Connect(function()
	if not isActive() then closeCard() end
	refresh()
end)
for _, name in ipairs({ "TrashEventCleared", "TrashEventCollected", "TrashEventGoal" }) do
	workspace:GetAttributeChangedSignal(name):Connect(refresh)
end
player:GetAttributeChangedSignal("TrashCount"):Connect(refresh)
player:GetAttributeChangedSignal("TrashClaimed"):Connect(refresh)
task.spawn(function()
	while true do
		if isActive() then refresh() end
		task.wait(1)
	end
end)
refresh()

-- ============ ประกาศตอนอีเวนต์เริ่ม: น้องนากโผล่ออกมาก่อน แล้วค่อยขึ้นข้อความในกรอบคำพูด (2026-10-12 ผู้ใช้ขอ) ============
-- ขึ้นกลางจอด้านบน ค้าง ANNOUNCE_SECONDS วินาทีแล้วหายเอง · แตะกรอบคำพูด = เปิดการ์ดรายละเอียด · เข้าเกมกลางรอบ = ขึ้นหลังเข้ามาสักครู่
local ANNOUNCE_SECONDS = 9
local AW, AH = 470, 150
local OTTER_SIZE = UDim2.fromOffset(126, 150)
local announce = Instance.new("Frame")
announce.Name = "Announce"
announce.AnchorPoint = Vector2.new(0.5, 0)
announce.Position = UDim2.new(0.5, 0, 0, 58)
announce.Size = UDim2.fromOffset(AW, AH)
announce.BackgroundTransparency = 1
announce.Visible = false
announce.Parent = gui
local announceScale = Instance.new("UIScale")
announceScale.Parent = announce

local aOtter = Instance.new("ViewportFrame")
aOtter.Name = "Otter"
aOtter.AnchorPoint = Vector2.new(0.5, 1)
aOtter.Position = UDim2.fromOffset(64, AH)
aOtter.Size = UDim2.fromOffset(0, 0)
aOtter.BackgroundTransparency = 1
aOtter.Ambient = Color3.fromRGB(215, 215, 215)
aOtter.LightColor = Color3.fromRGB(255, 244, 220)
aOtter.LightDirection = Vector3.new(-1, -1, -1)
aOtter.ZIndex = 3
aOtter.Parent = announce
do
	local aWorld = Instance.new("WorldModel")
	aWorld.Parent = aOtter
	local aCamera = Instance.new("Camera")
	aCamera.FieldOfView = 30
	local focus = Vector3.new(-0.5, 4.3, 0)
	aCamera.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0.6, 20), focus)
	aCamera.Parent = aOtter
	aOtter.CurrentCamera = aCamera
	local template = assets:FindFirstChild("OtterCleaner")
	if template then
		local m = template:Clone()
		m:PivotTo(CFrame.new())
		m.Parent = aWorld
	end
end

local tail = Instance.new("Frame")
tail.Name = "Tail"
tail.AnchorPoint = Vector2.new(0.5, 0.5)
tail.Position = UDim2.fromOffset(124, 88)
tail.Size = UDim2.fromOffset(18, 18)
tail.Rotation = 45
tail.BackgroundColor3 = CREAM
tail.BorderSizePixel = 0
tail.Visible = false
tail.Parent = announce
stroke(tail, BORDER, 2.5)

local bubble = Instance.new("TextButton")
bubble.Name = "Bubble"
bubble.AnchorPoint = Vector2.new(0, 0.5)
bubble.Position = UDim2.fromOffset(124, 88)
bubble.Size = UDim2.fromOffset(AW - 128, 98)
bubble.BackgroundColor3 = CREAM
bubble.AutoButtonColor = false
bubble.Text = ""
bubble.Selectable = false
bubble.Visible = false
bubble.ZIndex = 2
bubble.Parent = announce
corner(bubble, 16)
stroke(bubble, BORDER, 2.5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local bubbleScale = Instance.new("UIScale")
bubbleScale.Parent = bubble
local bubbleName = label(bubble, tr("น้องนากเก็บขยะ", "Cleanup Otter"), 13, TEAL, true)
bubbleName.Position = UDim2.fromOffset(16, 8)
bubbleName.Size = UDim2.new(1, -32, 0, 18)
bubbleName.ZIndex = 3
local bubbleText = label(bubble, tr("ช่วยด้วยย! ขยะเต็มทะเลสาบหมอกเช้า นากเก็บไม่ไหวแล้ว มาช่วยกันตกขยะหน่อยน้า~",
	"Help! Misty Lake is full of trash and I can't keep up. Come fish it out with me!"), 15, TEXT, true)
bubbleText.TextYAlignment = Enum.TextYAlignment.Top
bubbleText.Position = UDim2.fromOffset(16, 28)
bubbleText.Size = UDim2.new(1, -32, 0, 44)
bubbleText.ZIndex = 3
local bubbleHint = label(bubble, tr("แตะเพื่อดูภารกิจและวาปไปทะเลสาบ", "Tap for missions and a warp to the lake"), 12, SUB, false)
bubbleHint.Position = UDim2.new(0, 16, 1, -22)
bubbleHint.Size = UDim2.new(1, -32, 0, 16)
bubbleHint.ZIndex = 3

-- เสียงประกาศ (2026-10-12 ผู้ใช้ขอ): นากโผล่ = เสียงน้ำกระเซ็น · กรอบคำพูดขึ้น = เสียงติ๊ง 2 โน้ต (เสียงที่มากับ Roblox โหลดได้เสมอ)
-- อยู่กลุ่ม EffectSounds แถบเสียงเอฟเฟกต์ในเมนูเพลงและเสียงจึงคุมได้
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local SPLASH_SOUND = "rbxasset://sounds/impact_water.mp3"
local PING_SOUND = "rbxasset://sounds/electronicpingshort.wav"
local function playSfx(id, volume, speed)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.SoundGroup = SoundService:FindFirstChild("EffectSounds")
	sound.Parent = gui
	sound:Play()
	Debris:AddItem(sound, 4)
end

local announceToken = 0
local function hideAnnounce()
	announceToken += 1
	local my = announceToken
	if not announce.Visible then return end
	bubble.Visible, tail.Visible = false, false
	TweenService:Create(aOtter, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 0) }):Play()
	task.delay(0.3, function()
		if my == announceToken then announce.Visible = false end
	end)
end
local function showAnnounce()
	announceToken += 1
	local my = announceToken
	local size = gui.AbsoluteSize
	announceScale.Scale = math.clamp((size.X - 24) / AW, 0.55, 1)
	aOtter.Size = UDim2.fromOffset(0, 0)
	bubble.Visible, tail.Visible = false, false
	bubbleText.MaxVisibleGraphemes = 0
	announce.Visible = true
	-- 1) น้องนากโผล่ออกมา
	playSfx(SPLASH_SOUND, 1, 1.35)
	TweenService:Create(aOtter, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = OTTER_SIZE }):Play()
	-- 2) กรอบคำพูดเด้งตาม ข้อความค่อยๆ พิมพ์ออกมา
	task.delay(0.55, function()
		if my ~= announceToken then return end
		bubble.Visible, tail.Visible = true, true
		playSfx(PING_SOUND, 1, 1)
		task.delay(0.14, function()
			if my == announceToken then playSfx(PING_SOUND, 1, 1.26) end
		end)
		bubbleScale.Scale = 0.6
		TweenService:Create(bubbleScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local n = utf8.len(bubbleText.Text) or #bubbleText.Text
		for i = 1, n do
			if my ~= announceToken then return end
			bubbleText.MaxVisibleGraphemes = i
			task.wait(0.025)
		end
		bubbleText.MaxVisibleGraphemes = -1
	end)
	task.delay(ANNOUNCE_SECONDS, function()
		if my == announceToken then hideAnnounce() end
	end)
end
bubble.Activated:Connect(function()
	hideAnnounce()
	openCard()
end)
workspace:GetAttributeChangedSignal("TrashEventActive"):Connect(function()
	if isActive() then showAnnounce() else hideAnnounce() end
end)
if isActive() then
	task.delay(10, function()
		if isActive() then showAnnounce() end
	end)
end

-- ============ ป้ายเหนือหัวน้องนากที่ทะเลสาบ ============
-- BillboardGui ที่สร้างฝั่งผู้เล่นต้องอยู่ใน PlayerGui + ตั้ง Adornee (อยู่ใต้ชิ้นส่วนใน workspace แล้วไม่ขึ้น) และไม่ใช้ AlwaysOnTop
local npcBoards = {}
local function addNpc(npc)
	if npcBoards[npc] then return end
	local anchor = npc:WaitForChild("PromptPart", 10)
	if not anchor or not npc.Parent then return end
	local board = Instance.new("BillboardGui")
	board.Name = "TrashOtterBoard"
	board.Adornee = anchor
	board.Size = UDim2.fromOffset(250, 62)
	board.StudsOffset = Vector3.new(0, 8.2, 0)
	board.MaxDistance = 140
	board.ResetOnSpawn = false
	board.Parent = player.PlayerGui
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = CREAM
	back.Parent = board
	corner(back, 14)
	stroke(back, BORDER, 2)
	local l = label(back, "", 15, TEXT, true)
	l.Name = "Text"
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.Position = UDim2.fromOffset(6, 2)
	l.Size = UDim2.new(1, -12, 1, -4)
	npcBoards[npc] = { board = board, label = l }
end
local function removeNpc(npc)
	local b = npcBoards[npc]
	npcBoards[npc] = nil
	if b then b.board:Destroy() end
end
for _, npc in ipairs(CollectionService:GetTagged("TrashOtterNpc")) do task.spawn(addNpc, npc) end
CollectionService:GetInstanceAddedSignal("TrashOtterNpc"):Connect(function(npc) task.spawn(addNpc, npc) end)
CollectionService:GetInstanceRemovedSignal("TrashOtterNpc"):Connect(removeNpc)
task.spawn(function()
	while true do
		for npc, b in pairs(npcBoards) do
			if not npc.Parent then
				removeNpc(npc)
			elseif isCleared() then
				b.label.Text = tr("✨ ขอบคุณน้า~ น้ำใสแล้ว!\nยังตกขยะต่อได้จนหมดเวลา", "✨ Thank you! The lake is clean!\nKeep fishing until time runs out")
			elseif (workspace:GetAttribute("TrashEventGoal") or 0) <= 0 then
				b.label.Text = string.format(tr("🦦 ช่วยนากเก็บขยะหน่อย!\nเก็บแล้ว %d ชิ้น", "🦦 Help me clean the lake!\n%d collected"),
					workspace:GetAttribute("TrashEventCollected") or 0)
			else
				b.label.Text = string.format(tr("🦦 ช่วยนากเก็บขยะหน่อย!\nเก็บแล้ว %d/%d ชิ้น", "🦦 Help me clean the lake!\n%d/%d collected"),
					workspace:GetAttribute("TrashEventCollected") or 0, workspace:GetAttribute("TrashEventGoal") or 0)
			end
		end
		task.wait(1)
	end
end)

-- ============ ป้ายอีเวนต์ในแมพ (workspace.TrashEventSign แท็ก TrashEventSign สร้าง 2026-10-12) ============
-- ป้ายไม้ถาวร มีน้องนากยืนบอกรายละเอียดอีเวนต์ ข้อความในไฟล์เกมเป็นไทย (เผื่อสคริปต์นี้ไม่ทำงาน)
--   ที่นี่เติมข้อความจาก TrashEventConfig ตามภาษาของผู้เล่น (แก้เวลา/รางวัลใน Config แล้วป้ายเปลี่ยนตามเอง) + แถบสถานะนับเวลาสด
local signStatus = {} -- [sign] = TextLabel แถบสถานะ
local function fillSign(sign)
	if signStatus[sign] then return end
	local board = sign:WaitForChild("Board", 15)
	local face = board and board:WaitForChild("Face", 15)
	local paper = face and face:WaitForChild("Paper", 15)
	if not paper then return end
	local bubble = paper:FindFirstChild("Bubble")
	local function set(parent, name, text)
		local l = parent and parent:FindFirstChild(name)
		if l then l.Text = text end
		return l
	end
	local times, counts, coins = {}, {}, {}
	for _, hm in ipairs(Config.TIMES) do table.insert(times, string.format("%d:%02d", hm[1], hm[2])) end
	for _, m in ipairs(Config.MILESTONES) do
		table.insert(counts, tostring(m.Count))
		table.insert(coins, comma(m.Coins))
	end
	set(paper:FindFirstChild("HeaderBar"), "Header", tr("🦦 ทะเลสาบวิกฤต! ช่วยนากเก็บขยะ", "🦦 Lake Rescue! Help the otter"))
	set(bubble, "Intro", tr("ขยะลอยมาเต็มทะเลสาบหมอกเช้า นากเก็บคนเดียวไม่ไหว มาช่วยกันตกขยะหน่อยน้า~",
		"Trash is drifting all over Misty Lake and I can't keep up alone. Come fish it out with me!"))
	set(bubble, "Times", tr("⏰ ทุกวัน " .. table.concat(times, " · ") .. " น.", "⏰ Daily (Thai time) " .. table.concat(times, " · ")))
	set(bubble, "Bonus", string.format(tr("🗑️ ขยะ +%d%%  ·  🎣 ปลากินเร็ว +%d%%", "🗑️ Junk +%d%%  ·  🎣 bites +%d%%"),
		math.floor(Config.JUNK_BONUS * 100 + 0.5), math.floor((Config.BITE_BONUS or 0) * 100 + 0.5)))
	set(bubble, "Reward", string.format(tr("🎁 เก็บ %s ชิ้น\nรับ %s เหรียญ", "🎁 Collect %s junk\nfor %s coins"),
		table.concat(counts, " / "), table.concat(coins, " / ")))
	set(bubble, "Note", string.format(tr("(รอบละ %d นาที · นับสะสมทั้งวัน)", "(%d min each · counts all day)"), Config.DURATION // 60))
	signStatus[sign] = set(paper:FindFirstChild("StatusBar"), "Status", "")
end
for _, sign in ipairs(CollectionService:GetTagged("TrashEventSign")) do task.spawn(fillSign, sign) end
CollectionService:GetInstanceAddedSignal("TrashEventSign"):Connect(function(sign) task.spawn(fillSign, sign) end)
CollectionService:GetInstanceRemovedSignal("TrashEventSign"):Connect(function(sign) signStatus[sign] = nil end)
task.spawn(function()
	while true do
		if next(signStatus) ~= nil then
			local text
			if isActive() then
				text = string.format(tr("🔥 กำลังจัดอยู่! เหลือ %s · ไปทะเลสาบหมอกเช้าเลย", "🔥 Happening now! %s left · go to Misty Lake"), timeLeft())
			else
				local left = Config.NextStartIn(math.floor(workspace:GetServerTimeNow()))
				local hours, minutes = left // 3600, math.ceil((left % 3600) / 60)
				if minutes == 60 then hours, minutes = hours + 1, 0 end
				if hours > 0 then
					text = string.format(tr("⏳ รอบถัดไปในอีก %d ชม. %d นาที", "⏳ Next round in %d h %d min"), hours, minutes)
				else
					text = string.format(tr("⏳ รอบถัดไปในอีก %d นาที", "⏳ Next round in %d min"), math.max(1, minutes))
				end
			end
			for sign, l in pairs(signStatus) do
				if sign.Parent and l.Parent then l.Text = text else signStatus[sign] = nil end
			end
		end
		task.wait(1)
	end
end)

-- ============ ขยะลอยน้ำ: ลอยขึ้นลง + หมุนช้าๆ (เฉพาะชิ้นที่อยู่ใกล้กล้อง) ============
local FLOAT_DISTANCE = 260
local floats = {} -- [part] = { base, phase }
local function addFloat(part)
	if not part:IsA("BasePart") or floats[part] then return end
	local p = part.Position
	floats[part] = { base = part.CFrame, phase = (p.X * 0.37 + p.Z * 0.61) % (math.pi * 2) }
end
for _, part in ipairs(CollectionService:GetTagged("TrashFloat")) do addFloat(part) end
CollectionService:GetInstanceAddedSignal("TrashFloat"):Connect(addFloat)
CollectionService:GetInstanceRemovedSignal("TrashFloat"):Connect(function(part) floats[part] = nil end)

local floatGate = require(game:GetService("ReplicatedStorage"):WaitForChild("FxThrottle")).Gate() -- ขยะลอยน้ำ: ต่ำ = น้อยครั้งลง / ต่ำสุด = หยุด (2026-10-24)
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if overlay.Visible then aimCamera(now) end
	if next(floats) == nil then return end
	if not floatGate(dt) then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position
	for part, data in pairs(floats) do
		if not part.Parent then
			floats[part] = nil
		elseif (data.base.Position - camPos).Magnitude <= FLOAT_DISTANCE then
			local t = now * 1.3 + data.phase
			part.CFrame = CFrame.new(0, math.sin(t) * 0.18, 0) * data.base * CFrame.Angles(math.sin(t * 0.8) * 0.12, now * 0.15, math.cos(t * 0.6) * 0.12)
		end
	end
end)
