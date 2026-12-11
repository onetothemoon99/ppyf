-- BACKUP 2026-12-11 before removing the otter head bob in the Warp menu.
-- Studio path: game.StarterPlayer.StarterPlayerScripts.WarpGui (LocalScript)
-- Restore: open that LocalScript in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- WarpGui: หน้าต่างวาป ธีมนาก (2026-12-11 ผู้ใช้ให้ทำตามรูป ref "Warp" พื้นใส: art/ui_warp/ref.png)
-- เปิดจากเมนู ☰ (MoreMenuGui ยิง WarpGui.OpenWarp) · จุดวาป/หมวด = ReplicatedStorage.WarpConfig
-- หน้าตา: กรอบไม้ + แท็บซ้าย 4 หมวด (เลือก = เหลือง + ลูกศร) + การ์ดขวา (ไอคอน ชื่อ คำอธิบาย ปุ่ม Go ›) + แถบเลื่อนเหลือง
--   รูปทั้งหมดอยู่ใน UiTheme.Image (warp_*) ตัดจาก ref ด้วย art/ui_warp/tools/cut.py · ยังไม่มีรูป = ใช้อีโมจิ/สีแทน
--   ขนาดออกแบบ DESIGN_W×DESIGN_H (= รูป ref ÷ 2) ย่อให้พอดีจอด้วย UIScale
-- กด "Go" -> ส่งรหัสจุดให้ WarpService (เซิร์ฟเวอร์พาไปเอง) แล้วปิดหน้าต่าง
-- จอย: เปิดแล้วเลือกปุ่ม Go แรก · LB/RB สลับแท็บ · ▲▼◀▶ เลื่อน · A กด · B ปิด
-- ของเดิมก่อนธีมนาก: backups/WarpGui_before_otterWarp_20261211.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local WarpConfig = require(ReplicatedStorage:WaitForChild("WarpConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local Theme = require(ReplicatedStorage:WaitForChild("UiTheme"))
local warpRequest = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("WarpRequest")

local player = Players.LocalPlayer
local lang = Localization.GetLanguage(player)
local function tr(th, en)
	return Localization.Pick(Localization.GetLanguage(player), th, en)
end
local playerGui = player:WaitForChild("PlayerGui")

-- ============ ขนาด/ตำแหน่ง (หน่วย = พิกเซลรูป ref ÷ 2) ============
local DESIGN_W, DESIGN_H = 765, 510
local FRAME = { x = 75, y = 98, w = 645, h = 392 }          -- กรอบไม้
local PANEL = { x = 210, y = 112, w = 490, h = 362 }        -- แผงครีมรายการ (ขวา)
local TAB = { x = 55, y = 126, w = 148, h = 62, gap = 5 }  -- แท็บซ้าย
local ROW_H, ROW_GAP = 62, 6
local SCROLL = { x = 680, y = 145, w = 12, h = 296 }

local C = {
	Wood = Color3.fromRGB(222, 170, 112),
	WoodLight = Color3.fromRGB(240, 200, 145),
	WoodDark = Color3.fromRGB(150, 98, 55),
	Side = Color3.fromRGB(238, 205, 160),      -- พื้นหลังแท็บซ้าย (ไม้อ่อน)
	Cream = Color3.fromRGB(253, 245, 232),
	PanelStroke = Color3.fromRGB(226, 196, 156),
	Card = Color3.fromRGB(255, 249, 240),
	CardStroke = Color3.fromRGB(238, 218, 192),
	CardHover = Color3.fromRGB(255, 240, 214),
	Name = Color3.fromRGB(88, 45, 25),
	Desc = Color3.fromRGB(140, 105, 80),
	TabText = Color3.fromRGB(95, 55, 30),
	TabIdle = Color3.fromRGB(253, 243, 228),
	TabIdleStroke = Color3.fromRGB(222, 186, 140),
	TabOnTop = Color3.fromRGB(255, 232, 110),
	TabOnBottom = Color3.fromRGB(250, 200, 60),
	TabOnStroke = Color3.fromRGB(226, 160, 45),
	GoTop = Color3.fromRGB(125, 218, 75),
	GoBottom = Color3.fromRGB(62, 172, 45),
	GoStroke = Color3.fromRGB(40, 128, 35),
	Red = Color3.fromRGB(236, 72, 78),
	Track = Color3.fromRGB(232, 206, 172),
	Thumb = Color3.fromRGB(255, 205, 60),
	ThumbStroke = Color3.fromRGB(226, 165, 40),
}

-- ============ ตัวช่วย ============
local function corner(obj, px) return Theme.Corner(obj, px) end
local function stroke(obj, color, t) return Theme.Stroke(obj, color, t) end
local function gradient(obj, top, bottom)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = obj
	return g
end
local function text(parent, str, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.Font
	l.Text = str
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function textOutline(l, color, t)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = color
	s.Thickness = t
	s.Parent = l
	return s
end
local function themeImage(key) return key and Theme.Image[key] or nil end
-- รูปจาก UiTheme ถ้ามี ไม่งั้นอีโมจิ (คืน GuiObject)
local function iconOrEmoji(parent, key, emoji, size, emojiSize)
	local id = themeImage(key)
	local obj
	if id then
		obj = Instance.new("ImageLabel")
		obj.Image = id
		obj.ScaleType = Enum.ScaleType.Fit
	else
		obj = Instance.new("TextLabel")
		obj.Text = emoji or ""
		obj.TextSize = emojiSize or math.floor(size * 0.7)
		obj.Font = Enum.Font.GothamBold
		obj.TextColor3 = C.Name
	end
	obj.BackgroundTransparency = 1
	obj.Size = UDim2.fromOffset(size, size)
	obj.Parent = parent
	return obj
end
local function deco(parent, key, x, y, w, h, z)
	local id = themeImage(key)
	if not id then return nil end
	local img = Instance.new("ImageLabel")
	img.Name = "Deco_" .. key
	img.BackgroundTransparency = 1
	img.Image = id
	img.ScaleType = Enum.ScaleType.Fit
	img.Position = UDim2.fromOffset(x, y)
	img.Size = UDim2.fromOffset(w, h)
	img.ZIndex = z or 6
	img.Parent = parent
	return img
end

-- ============ หน้าต่าง ============
local gui = Instance.new("ScreenGui")
gui.Name = "WarpGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui

-- กล่องขนาดออกแบบ (โปร่งใส) ทุกอย่างวางพิกัด ref ÷ 2 ในกล่องนี้
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(DESIGN_W, DESIGN_H)
main.BackgroundTransparency = 1
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = gui
local uiScale = Instance.new("UIScale")
uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 16) / DESIGN_W, (vp.Y - 24) / (DESIGN_H + 30)), 0.4, 1.15) -- +30 = หัวนากโผล่เหนือกล่อง
	main.Position = UDim2.new(0.5, 0, 0.5, 15 * uiScale.Scale)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

-- กรอบไม้ (ไม้ไล่สี + ขอบเข้ม + ขอบในสีอ่อน)
local frame = Instance.new("Frame")
frame.Name = "WoodFrame"
frame.Active = true -- กันคลิกทะลุไปโลก
frame.Position = UDim2.fromOffset(FRAME.x, FRAME.y)
frame.Size = UDim2.fromOffset(FRAME.w, FRAME.h)
frame.BackgroundColor3 = C.Wood
frame.ZIndex = 1
frame.Parent = main
corner(frame, 34)
stroke(frame, C.WoodDark, 3.5)
gradient(frame, C.WoodLight, C.Wood)
do -- ขอบในไม้อ่อน (ให้ดูหนาแบบไม้)
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.Position = UDim2.fromOffset(7, 7)
	rim.Size = UDim2.new(1, -14, 1, -14)
	rim.BackgroundColor3 = C.Side
	rim.ZIndex = 1
	rim.Parent = frame
	corner(rim, 28)
	stroke(rim, Color3.fromRGB(205, 150, 95), 1.5)
end

-- แผงครีมด้านขวา (พื้นรายการ)
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(PANEL.x, PANEL.y)
panel.Size = UDim2.fromOffset(PANEL.w, PANEL.h)
panel.BackgroundColor3 = C.Cream
panel.ZIndex = 2
panel.Parent = main
corner(panel, 26)
stroke(panel, C.PanelStroke, 2)

-- ของแต่ง (รูปจาก ref) วางก่อนให้อยู่ใต้ปุ่ม: ZIndex ตามที่ตั้ง
deco(main, "warp_leaves_tl", 72, 34, 100, 88, 3)       -- ใบไม้ + ดอกไม้ซ้ายบน หลังป้าย Warp
deco(main, "warp_leaves_title", 325, 18, 70, 42, 3)    -- ใบไม้ขวาของป้าย
deco(main, "warp_leaves_tr", 605, 45, 125, 70, 3)      -- ใบไม้หลังนากขวาบน
deco(main, "warp_flower_mid", 410, 62, 34, 34, 7)      -- ดอกไม้ข้างป้าย
deco(main, "warp_sign_bl", 36, 392, 180, 112, 8)       -- ป้ายใบไม้ + พุ่มซ้ายล่าง
deco(main, "warp_bush_br", 645, 418, 105, 76, 8)       -- พุ่มดอกไม้ขวาล่าง

-- ป้ายหัวเรื่อง "Warp" (ป้ายไม้ + หมุดแผนที่)
local titlePlank
if themeImage("warp_title_plank") then
	titlePlank = deco(main, "warp_title_plank", 135, 22, 262, 88, 5)
else
	titlePlank = Instance.new("Frame")
	titlePlank.Name = "TitlePlank"
	titlePlank.Position = UDim2.fromOffset(150, 40)
	titlePlank.Size = UDim2.fromOffset(240, 66)
	titlePlank.BackgroundColor3 = C.WoodLight
	titlePlank.ZIndex = 5
	titlePlank.Parent = main
	corner(titlePlank, 22)
	stroke(titlePlank, C.WoodDark, 3)
	gradient(titlePlank, Color3.fromRGB(250, 222, 175), C.Wood)
	local pin = iconOrEmoji(main, "warp_pin", "📍", 50, 38) -- หมุดเกาะมุมซ้ายบนของป้าย ไม่ทับตัวหนังสือ (2026-12-11)
	pin.Name = "Pin"
	pin.Position = UDim2.fromOffset(128, 18)
	pin.Rotation = -14
	pin.ZIndex = 8
end
-- ตัวหนังสือกว้างเท่าป้าย จัดกลางป้าย (2026-12-11 ผู้ใช้: ให้ Warp อยู่ตรงกลาง)
local title = text(main, tr("วาป", "Warp"), 46, Color3.fromRGB(92, 48, 22))
title.Name = "Title"
title.Position = titlePlank.Position + UDim2.fromOffset(16, 2)
title.Size = titlePlank.Size - UDim2.fromOffset(32, 4)
title.TextXAlignment = Enum.TextXAlignment.Center
title.TextScaled = true
title.ZIndex = 7
textOutline(title, Color3.fromRGB(255, 244, 222), 3)
do
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 50
	lim.Parent = title
end

-- นากโผล่ขวาบน: แบบเดียวกับเมนู ☰ (MoreMenuGui) และแถบรีสตาร์ท (2026-12-11 ผู้ใช้: "นากเหมือนกับเมนูทั้งหมด")
-- หัว 3D (ReplicatedStorage.AnnouncementOtterTemplate) ใน ViewportFrame อยู่หลังกรอบไม้ (คางหลบใต้ขอบบน) + อุ้งมือวาด 2 ข้างทับขอบ
-- ขนาด/กล้อง/แสง/โยกหัว = ค่าเดียวกับ MoreMenuGui (OTTER_S 2.2) ถ้าแก้ที่โน่น แก้ที่นี่ด้วย
local OTTER_S = 2.2
local OTTER_W = math.floor(110 * OTTER_S)
local OTTER_H = math.floor(82 * OTTER_S)
local OTTER_SINK = math.floor(15 * OTTER_S) -- เมนู ☰ ใช้ 25 แต่ที่นี่หน้าจมหลังขอบจนไม่เห็นตา (Play 2026-12-11) จึงยกหัวขึ้น
local OTTER_X = 525 -- กึ่งกลางหัว (พิกัดออกแบบ) ระหว่างป้าย Warp กับปุ่ม X
local otterView = Instance.new("ViewportFrame")
otterView.Name = "OtterHead"
otterView.AnchorPoint = Vector2.new(0.5, 0)
otterView.Position = UDim2.fromOffset(OTTER_X, FRAME.y + OTTER_SINK - OTTER_H)
otterView.Size = UDim2.fromOffset(OTTER_W, OTTER_H)
otterView.BackgroundTransparency = 1
otterView.Ambient = Color3.fromRGB(215, 215, 215)
otterView.LightColor = Color3.fromRGB(255, 244, 220)
otterView.LightDirection = Vector3.new(-1, -1, -1)
otterView.ZIndex = 0 -- หลังกรอบไม้ (ZIndex 1)
otterView.Parent = main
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
	local template = ReplicatedStorage:WaitForChild("AnnouncementOtterTemplate", 30)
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
game:GetService("RunService").RenderStepped:Connect(function()
	if gui.Enabled then aimOtter(math.sin(os.clock() * 2) * 0.05) end -- หัวโยกเบาๆ ตอนหน้าต่างเปิด
end)
for i, side in ipairs({ -1, 1 }) do
	local paw = Instance.new("Frame")
	paw.Name = "OtterPaw" .. i
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.fromOffset(OTTER_X + side * 26 * OTTER_S, FRAME.y + 2 * OTTER_S)
	paw.Size = UDim2.fromOffset(24 * OTTER_S, 16 * OTTER_S)
	paw.BackgroundColor3 = Color3.fromRGB(150, 95, 55)
	paw.ZIndex = 6
	paw.Parent = main
	corner(paw)
	stroke(paw, Color3.fromRGB(110, 68, 38), 1.5 * OTTER_S)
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

-- ปุ่มปิด X (วงแดง ขอบครีม)
local closeButton
if themeImage("warp_close") then
	closeButton = Instance.new("ImageButton")
	closeButton.Image = Theme.Image.warp_close
	closeButton.BackgroundTransparency = 1
	closeButton.ScaleType = Enum.ScaleType.Fit
else
	closeButton = Instance.new("TextButton")
	closeButton.BackgroundColor3 = C.Red
	closeButton.Font = Enum.Font.GothamBlack -- FredokaOne ไม่มีตัว ✕ (Play 2026-12-11 วงแดงว่าง)
	closeButton.Text = "X"
	closeButton.TextSize = 32
	closeButton.TextColor3 = Color3.new(1, 1, 1)
	corner(closeButton)
	stroke(closeButton, Color3.fromRGB(255, 240, 228), 5)
end
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(0.5, 0.5)
closeButton.Position = UDim2.fromOffset(681, 103)
closeButton.Size = UDim2.fromOffset(62, 62)
closeButton.AutoButtonColor = true
closeButton.Selectable = true
closeButton.ZIndex = 9
closeButton.Parent = main

-- ============ รายการ (ขวา) ============
local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(PANEL.x + 12, PANEL.y + 12)
list.Size = UDim2.fromOffset(SCROLL.x - (PANEL.x + 12) - 8, PANEL.h - 24)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 0 -- ใช้แถบเลื่อนทำเอง (เหลือง) ด้านขวา
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Selectable = false
list.ZIndex = 3
list.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, ROW_GAP)
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 2)
	pad.Parent = list
end

-- แถบเลื่อนทำเอง: ราง + แท่งเหลือง (ตามตำแหน่ง CanvasPosition)
local track = Instance.new("Frame")
track.Name = "ScrollTrack"
track.Position = UDim2.fromOffset(SCROLL.x, SCROLL.y)
track.Size = UDim2.fromOffset(SCROLL.w, SCROLL.h)
track.BackgroundColor3 = C.Track
track.ZIndex = 4
track.Parent = main
corner(track)
local thumb = Instance.new("Frame")
thumb.Name = "Thumb"
thumb.BackgroundColor3 = C.Thumb
thumb.Size = UDim2.new(1, 0, 0, 80)
thumb.ZIndex = 5
thumb.Parent = track
corner(thumb)
stroke(thumb, C.ThumbStroke, 1.5)
gradient(thumb, Color3.fromRGB(255, 225, 100), C.Thumb)
local function updateThumb()
	local view = list.AbsoluteWindowSize.Y
	local canvas = list.AbsoluteCanvasSize.Y
	if canvas <= view + 1 or view <= 0 then
		thumb.Size = UDim2.fromScale(1, 1)
		thumb.Position = UDim2.new()
		track.Visible = true
		return
	end
	local frac = view / canvas
	local h = math.max(SCROLL.h * frac, 36)
	local maxPos = canvas - view
	local t = math.clamp(list.CanvasPosition.Y / maxPos, 0, 1)
	thumb.Size = UDim2.new(1, 0, 0, h)
	thumb.Position = UDim2.fromOffset(0, (SCROLL.h - h) * t)
end
list:GetPropertyChangedSignal("CanvasPosition"):Connect(updateThumb)
list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(updateThumb)
list:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(updateThumb)

-- ปุ่ม Go (แคปซูลเขียว ไล่สี + เงาวาว + ขอบเขียวเข้ม)
local function makeGo(parent, destId)
	local go = Instance.new("TextButton")
	go.Name = "Go_" .. destId
	go.AnchorPoint = Vector2.new(1, 0.5)
	go.Position = UDim2.new(1, -8, 0.5, 0)
	go.Size = UDim2.fromOffset(104, 46)
	go.BackgroundColor3 = Color3.new(1, 1, 1)
	go.AutoButtonColor = false
	go.Text = ""
	go.Selectable = true
	go.ZIndex = 6
	go.Parent = parent
	corner(go)
	stroke(go, C.GoStroke, 2.5)
	gradient(go, C.GoTop, C.GoBottom)
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.6
	shine.Position = UDim2.new(0, 12, 0, 4)
	shine.Size = UDim2.new(1, -24, 0, 12)
	shine.ZIndex = 7
	shine.Parent = go
	corner(shine)
	local lbl = text(go, tr("ไป", "Go"), 24, Color3.new(1, 1, 1))
	lbl.Name = "Label"
	lbl.Position = UDim2.fromOffset(14, 0)
	lbl.Size = UDim2.new(1, -44, 1, 0)
	lbl.TextXAlignment = Enum.TextXAlignment.Center
	lbl.ZIndex = 8
	textOutline(lbl, Color3.fromRGB(45, 130, 35), 2)
	local arrow = text(go, "›", 34, Color3.new(1, 1, 1))
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(1, 0.5)
	arrow.Position = UDim2.new(1, -12, 0.5, -3)
	arrow.Size = UDim2.fromOffset(22, 40)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	arrow.ZIndex = 8
	textOutline(arrow, Color3.fromRGB(45, 130, 35), 2)
	local sc = Instance.new("UIScale")
	sc.Parent = go
	local function hover(on) TweenService:Create(sc, TweenInfo.new(0.12), { Scale = on and 1.06 or 1 }):Play() end
	go.MouseEnter:Connect(function() hover(true) end)
	go.MouseLeave:Connect(function() hover(false) end)
	go.SelectionGained:Connect(function() hover(true) end)
	go.SelectionLost:Connect(function() hover(false) end)
	return go, lbl
end

local rows = {} -- { dest, row, go, nameLabel, descLabel, goLabel }
local clickLock = 0
for i, dest in ipairs(WarpConfig.Destinations) do
	if dest.Cat then
		local row = Instance.new("Frame")
		row.Name = "Row_" .. dest.Id
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, ROW_H)
		row.BackgroundColor3 = C.Card
		row.ZIndex = 4
		row.Visible = false
		row.Parent = list
		corner(row, 20)
		stroke(row, C.CardStroke, 2)

		local icon = iconOrEmoji(row, dest.Image, dest.Icon, 62, 38)
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 14, 0.5, 0)
		icon.ZIndex = 5

		local descText = WarpConfig.DescOf(dest, lang) or ""
		local name = text(row, WarpConfig.NameOf(dest, lang), 22, C.Name)
		name.Name = "Name"
		name.Position = UDim2.fromOffset(92, descText ~= "" and 8 or 0)
		name.Size = UDim2.new(1, -92 - 122, 0, descText ~= "" and 26 or ROW_H)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.ZIndex = 5
		local desc = text(row, descText, 14, C.Desc)
		desc.Name = "Desc"
		desc.Position = UDim2.fromOffset(92, 34)
		desc.Size = UDim2.new(1, -92 - 118, 0, 26)
		desc.TextWrapped = true
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.LineHeight = 0.9
		desc.ZIndex = 5
		desc.Visible = descText ~= ""

		local go, goLabel = makeGo(row, dest.Id)
		go.Activated:Connect(function()
			if os.clock() - clickLock < 1.5 then return end
			clickLock = os.clock()
			warpRequest:FireServer(dest.Id)
			gui.Enabled = false
		end)
		go.MouseEnter:Connect(function() row.BackgroundColor3 = C.CardHover end)
		go.MouseLeave:Connect(function() row.BackgroundColor3 = C.Card end)
		table.insert(rows, { dest = dest, row = row, go = go, name = name, desc = desc, goLabel = goLabel })
	end
end

-- ============ แท็บ (ซ้าย) ============
local tabs = {} -- { cat, button, label, arrow, stroke, grad }
local currentCat = nil
local selectTab -- ประกาศก่อน

local function styleTab(t, on)
	t.button.BackgroundColor3 = on and Color3.new(1, 1, 1) or C.TabIdle
	t.grad.Enabled = on
	t.stroke.Color = on and C.TabOnStroke or C.TabIdleStroke
	t.stroke.Thickness = on and 3 or 2
	t.arrow.Visible = on
	t.shadow.BackgroundColor3 = on and Color3.fromRGB(230, 160, 40) or Color3.fromRGB(214, 176, 130)
end

for i, cat in ipairs(WarpConfig.Categories) do
	local holder = Instance.new("Frame")
	holder.Name = "TabHolder_" .. cat.id
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(TAB.w + 26, TAB.h)
	holder.ZIndex = 4
	holder.Parent = main
	-- เงาล่าง (ปุ่มดูนูนแบบในรูป)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Position = UDim2.fromOffset(0, 4)
	shadow.Size = UDim2.fromOffset(TAB.w, TAB.h)
	shadow.ZIndex = 4
	shadow.Parent = holder
	corner(shadow, 22)
	local b = Instance.new("TextButton")
	b.Name = "Tab_" .. cat.id
	b.Size = UDim2.fromOffset(TAB.w, TAB.h)
	b.AutoButtonColor = false
	b.Text = ""
	b.Selectable = true
	b.ZIndex = 5
	b.Parent = holder
	corner(b, 22)
	local st = stroke(b, C.TabIdleStroke, 2)
	local g = gradient(b, C.TabOnTop, C.TabOnBottom)
	local icon = iconOrEmoji(b, cat.Image, cat.Emoji, 46, 30)
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 10, 0.5, 0)
	icon.ZIndex = 6
	local lbl = text(b, WarpConfig.TabOf(cat, lang) or WarpConfig.TitleOf(cat, lang), 17, C.TabText)
	lbl.Name = "Label"
	lbl.Position = UDim2.fromOffset(60, 0)
	lbl.Size = UDim2.new(1, -66, 1, 0)
	lbl.TextXAlignment = Enum.TextXAlignment.Center
	lbl.LineHeight = 0.95
	lbl.ZIndex = 6
	-- ลูกศรเหลืองชี้ไปทางรายการ (แสดงเฉพาะแท็บที่เลือก)
	local arrow
	if themeImage("warp_tab_arrow") then
		arrow = deco(holder, "warp_tab_arrow", TAB.w - 12, TAB.h / 2 - 20, 30, 40, 7)
	else
		arrow = Instance.new("Frame")
		arrow.Name = "Arrow"
		arrow.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Position = UDim2.fromOffset(TAB.w + 2, TAB.h / 2)
		arrow.Size = UDim2.fromOffset(22, 22)
		arrow.Rotation = 45
		arrow.BackgroundColor3 = C.TabOnBottom
		arrow.ZIndex = 4 -- ใต้ปุ่ม: โผล่แค่ปลายแหลม
		arrow.Parent = holder
		corner(arrow, 5)
		stroke(arrow, C.TabOnStroke, 3)
	end
	local t = { cat = cat, holder = holder, button = b, label = lbl, arrow = arrow, stroke = st, grad = g, shadow = shadow }
	table.insert(tabs, t)
	styleTab(t, false)
	b.MouseEnter:Connect(function() if currentCat ~= cat.id then b.BackgroundColor3 = Color3.fromRGB(255, 236, 205) end end)
	b.MouseLeave:Connect(function() if currentCat ~= cat.id then b.BackgroundColor3 = C.TabIdle end end)
	b.Activated:Connect(function() selectTab(cat.id) end)
	b.SelectionGained:Connect(function() selectTab(cat.id) end) -- จอย: เลื่อนไปแท็บไหน = เปิดแท็บนั้น
end

-- แถวไหนแสดงได้ตอนนี้ (จุดเทศกาลเช็กทุกครั้งที่เปิด)
local function rowAvailable(r)
	return WarpConfig.SeasonOk == nil or WarpConfig.SeasonOk(r.dest)
end
local function visibleTabs()
	local out = {}
	for _, t in ipairs(tabs) do
		local any = false
		for _, r in ipairs(rows) do
			if r.dest.Cat == t.cat.id and rowAvailable(r) then any = true break end
		end
		t.holder.Visible = any
		if any then table.insert(out, t) end
	end
	-- จัดตำแหน่งแท็บที่เห็นต่อกันจากบนลงล่าง
	for i, t in ipairs(out) do
		t.holder.Position = UDim2.fromOffset(TAB.x, TAB.y + (i - 1) * (TAB.h + TAB.gap))
	end
	return out
end

local firstGoOfTab = nil
selectTab = function(catId)
	if currentCat == catId then return end
	currentCat = catId
	firstGoOfTab = nil
	for _, t in ipairs(tabs) do styleTab(t, t.cat.id == catId) end
	for _, r in ipairs(rows) do
		local show = r.dest.Cat == catId and rowAvailable(r)
		r.row.Visible = show
		if show and not firstGoOfTab then firstGoOfTab = r.go end
	end
	list.CanvasPosition = Vector2.zero
	task.defer(updateThumb)
end

-- ============ ภาษา ============
local function refreshLanguage()
	lang = Localization.GetLanguage(player)
	title.Text = tr("วาป", "Warp")
	for _, t in ipairs(tabs) do t.label.Text = WarpConfig.TabOf(t.cat, lang) or WarpConfig.TitleOf(t.cat, lang) end
	for _, r in ipairs(rows) do
		r.name.Text = WarpConfig.NameOf(r.dest, lang)
		local d = WarpConfig.DescOf(r.dest, lang) or ""
		r.desc.Text = d
		r.desc.Visible = d ~= ""
		r.goLabel.Text = tr("ไป", "Go")
	end
end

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
	refreshLanguage()
	local vis = visibleTabs()
	local keep = currentCat
	local stillThere = false
	for _, t in ipairs(vis) do if t.cat.id == keep then stillThere = true end end
	currentCat = nil -- บังคับรีเฟรชแถว (จุดเทศกาลอาจเปลี่ยน)
	selectTab(stillThere and keep or (vis[1] and vis[1].cat.id) or "shop")
	gui.Enabled = true
	task.defer(updateThumb)
	if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
		GuiService.SelectedObject = firstGoOfTab or closeButton
	end
end
local openWarpEvent = Instance.new("BindableEvent")
openWarpEvent.Name = "OpenWarp" -- MoreMenuGui เรียก
openWarpEvent.Parent = gui
openWarpEvent.Event:Connect(function()
	if gui.Enabled then close() else open() end
end)
closeButton.Activated:Connect(close)
UserInputService.InputBegan:Connect(function(input)
	if not gui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		close()
	elseif input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1 then
		local vis = visibleTabs()
		local idx = 1
		for i, t in ipairs(vis) do if t.cat.id == currentCat then idx = i end end
		idx += input.KeyCode == Enum.KeyCode.ButtonR1 and 1 or -1
		if idx < 1 then idx = #vis elseif idx > #vis then idx = 1 end
		if vis[idx] then
			selectTab(vis[idx].cat.id)
			GuiService.SelectedObject = firstGoOfTab or vis[idx].button
		end
	end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and selectionInside() then GuiService.SelectedObject = nil end
end)

-- กรอบทองตอนเลือก (เหมือนหน้าต่างอื่น)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 22)
stroke(selectBox, Theme.Color.Gold, 3.5)
for _, d in ipairs(main:GetDescendants()) do
	if d:IsA("GuiButton") then d.SelectionImageObject = selectBox end
end
