-- Backup of StarterPlayer.StarterPlayerScripts.BirthdayEventGui (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into StarterPlayer.StarterPlayerScripts.BirthdayEventGui.Source in Studio.
-- BirthdayEventGui: กิจกรรม "อรพรวันเกิด" ฝั่งผู้เล่น (2026-10-19) เซิร์ฟเวอร์ดู ServerScriptService.BirthdayEventService
-- ป้ายนับถอยหลังเหนือกล่อง workspace.BirthdayEventGift · คลิก/กด E ที่กล่อง = หน้าต่างรายละเอียด (ภารกิจ 3 ข้อ + รางวัล + เวลาที่เหลือ)
-- ปุ่ม "นำทางไปบึงบัว" (ผู้ใช้ขอ): เส้นแสงจากตัวไปบึงบัว + ลูกศรชี้ทางข้างตัว + หมุดบอกระยะทาง ถึงแล้วปิดเอง

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Config = require(ReplicatedStorage:WaitForChild("BirthdayEventConfig"))
local PondConfig = require(ReplicatedStorage:WaitForChild("WishingPondConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BirthdayEventRequest")

local LANG = Localization.GetLanguage(player)
local function tr(th, en) return Localization.Pick(LANG, th, en) end

local COLOR_BG = Color3.fromRGB(255, 248, 252)
local COLOR_BORDER = Color3.fromRGB(255, 140, 190)
local COLOR_TEXT = Color3.fromRGB(110, 50, 90)
local COLOR_SUB = Color3.fromRGB(160, 100, 140)
local COLOR_PINK = Color3.fromRGB(255, 110, 170)
local COLOR_GREEN = Color3.fromRGB(90, 190, 110)
local COLOR_BLUE = Color3.fromRGB(90, 160, 235)

local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o return c end
local function stroke(o, color, th) local s = Instance.new("UIStroke") s.Color = color s.Thickness = th or 2 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = o return s end

local function isActive()
	return workspace:GetAttribute("BirthdayEventActive") == true
end
local function secondsLeft()
	local endsAt = workspace:GetAttribute("BirthdayEventEndsAt")
	if type(endsAt) ~= "number" then return 0 end
	return math.max(0, math.floor(endsAt - workspace:GetServerTimeNow()))
end
local function fmt(sec)
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end
local function commas(n)
	local s = tostring(n)
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return s
end

-- ============ หน้าจอ ============
local gui = Instance.new("ScreenGui")
gui.Name = "BirthdayEventGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 11
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- แจ้งเตือนสั้นๆ (ไม่มีกล่องพื้นหลัง ตามกฎของเกม)
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 130)
toast.Size = UDim2.new(0.9, 0, 0, 30)
toast.BackgroundTransparency = 1
toast.Font = Enum.Font.GothamBold
toast.TextSize = 20
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextStrokeTransparency = 0.2
toast.TextWrapped = true
toast.Visible = false
toast.Parent = gui
local toastStamp = 0
local function showToast(text)
	toastStamp += 1
	local my = toastStamp
	toast.Text = text
	toast.Visible = true
	task.delay(4, function() if toastStamp == my then toast.Visible = false end end)
end

local dim = Instance.new("TextButton")
dim.Name = "Dim"
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.55
dim.Text = ""
dim.AutoButtonColor = false
dim.Selectable = false
dim.Visible = false
dim.Parent = gui

local WIDTH, HEIGHT = 440, 520
local main = Instance.new("Frame")
main.Name = "Window"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.Visible = false
main.Parent = gui
corner(main, 20)
stroke(main, COLOR_BORDER, 3)
local scale = Instance.new("UIScale")
scale.Parent = main
local function fitScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.min(1, (vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT)
end

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 74)
header.BackgroundColor3 = COLOR_PINK
header.Parent = main
corner(header, 20)
do
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 185)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 175, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 140, 255)),
	})
	g.Parent = header
	local fill = Instance.new("Frame") -- ปิดมุมมนด้านล่างของหัว
	fill.BorderSizePixel = 0
	fill.Position = UDim2.new(0, 0, 1, -20)
	fill.Size = UDim2.new(1, 0, 0, 20)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Parent = header
	local g2 = g:Clone() g2.Parent = fill
end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 18, 0, 8)
title.Size = UDim2.new(1, -70, 0, 34)
title.Font = Enum.Font.FredokaOne
title.TextSize = 28
title.TextColor3 = Color3.new(1, 1, 1)
title.TextStrokeTransparency = 0.6
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = tr(Config.Title, Config.TitleEn)
title.ZIndex = 2
title.Parent = header

local timeLabel = title:Clone()
timeLabel.Position = UDim2.new(0, 18, 0, 42)
timeLabel.Size = UDim2.new(1, -36, 0, 22)
timeLabel.Font = Enum.Font.GothamBold
timeLabel.TextSize = 15
timeLabel.TextStrokeTransparency = 0.7
timeLabel.Text = ""
timeLabel.Parent = header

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
closeButton.ZIndex = 3
closeButton.Parent = main
corner(closeButton, 17)

local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.new(0, 16, 0, 84)
body.Size = UDim2.new(1, -32, 1, -150)
body.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = body
end

local function textRow(order, text, size, color, bold, height)
	local l = Instance.new("TextLabel")
	l.LayoutOrder = order
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, height or (size + 8))
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Text = text
	l.Parent = body
	return l
end

textRow(1, tr("มาอวยพรวันเกิดให้" .. Config.HonoreeTitle .. " (" .. Config.HonoreeName .. ") กันเถอะ! ทำภารกิจครบรับของขวัญทันที 🎁",
	"Let's wish " .. Config.HonoreeName .. " a happy birthday! Finish the tasks to get gifts 🎁"), 14, COLOR_SUB, false, 38)
textRow(2, tr("📋 ภารกิจ", "📋 Tasks"), 16, COLOR_TEXT, true)

local stepLabels = {}
for i, s in ipairs(Config.Steps) do
	local row = Instance.new("Frame")
	row.LayoutOrder = 2 + i
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundColor3 = Color3.new(1, 1, 1)
	row.Parent = body
	corner(row, 10)
	stroke(row, Color3.fromRGB(255, 200, 225), 1.5)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.new(0, 10, 0, 0)
	t.Size = UDim2.new(1, -96, 1, 0)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 14
	t.TextColor3 = COLOR_TEXT
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.Text = i .. ". " .. s.Icon .. " " .. tr(s.Text, s.En)
	t.Parent = row
	local st = Instance.new("TextLabel")
	st.AnchorPoint = Vector2.new(1, 0.5)
	st.Position = UDim2.new(1, -8, 0.5, 0)
	st.Size = UDim2.new(0, 78, 0, 24)
	st.BackgroundColor3 = Color3.fromRGB(230, 220, 235)
	st.Font = Enum.Font.GothamBold
	st.TextSize = 13
	st.TextColor3 = Color3.new(1, 1, 1)
	st.Text = ""
	st.Parent = row
	corner(st, 12)
	stepLabels[i] = st
end

textRow(10, tr("🎁 รางวัล (บัญชีละ 1 ครั้ง)", "🎁 Rewards (once per account)"), 16, COLOR_TEXT, true)
local rewardGrid = Instance.new("Frame")
rewardGrid.LayoutOrder = 11
rewardGrid.BackgroundTransparency = 1
rewardGrid.Size = UDim2.new(1, 0, 0, 120)
rewardGrid.Parent = body
do
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -4, 0, 56)
	grid.CellPadding = UDim2.new(0, 8, 0, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = rewardGrid
end
local vipNote
local REWARDS = {
	{ Icon = "🎫", Text = tr("ตั๋วสุ่มพรีเมียม", "Premium gacha tickets"), Amount = "x" .. Config.PremiumTickets, Color = Color3.fromRGB(170, 120, 255) },
	{ Icon = "🌱", Text = tr("โควต้าปลูก +5", "Planting quota +5"), Amount = "x" .. Config.QuotaRewards, Color = COLOR_GREEN },
	{ Icon = "💰", Text = tr("เหรียญ", "Coins"), Amount = commas(Config.Coins), Color = Color3.fromRGB(235, 175, 40) },
	{ Icon = "👑", Text = "VIP " .. tr("ถาวร", "forever"), Amount = tr("มีแล้วไม่ได้", "not if owned"), Color = COLOR_PINK, Vip = true },
}
for i, r in ipairs(REWARDS) do
	local cell = Instance.new("Frame")
	cell.LayoutOrder = i
	cell.BackgroundColor3 = Color3.new(1, 1, 1)
	cell.Parent = rewardGrid
	corner(cell, 12)
	stroke(cell, r.Color, 2)
	local ic = Instance.new("TextLabel")
	ic.BackgroundTransparency = 1
	ic.Position = UDim2.new(0, 6, 0, 0)
	ic.Size = UDim2.new(0, 40, 1, 0)
	ic.Font = Enum.Font.GothamBold
	ic.TextSize = 28
	ic.Text = r.Icon
	ic.Parent = cell
	local tx = Instance.new("TextLabel")
	tx.BackgroundTransparency = 1
	tx.Position = UDim2.new(0, 48, 0, 6)
	tx.Size = UDim2.new(1, -54, 0, 22)
	tx.Font = Enum.Font.GothamBold
	tx.TextSize = 13
	tx.TextColor3 = COLOR_TEXT
	tx.TextXAlignment = Enum.TextXAlignment.Left
	tx.TextTruncate = Enum.TextTruncate.AtEnd
	tx.Text = r.Text
	tx.Parent = cell
	local am = tx:Clone()
	am.Position = UDim2.new(0, 48, 0, 28)
	am.TextColor3 = r.Color
	am.TextSize = r.Vip and 12 or 16
	am.Text = r.Amount
	am.Parent = cell
	if r.Vip then vipNote = am end
end

local statusLabel = textRow(12, "", 14, COLOR_PINK, true, 22)
statusLabel.TextXAlignment = Enum.TextXAlignment.Center

local selectionImage = Instance.new("Frame")
selectionImage.BackgroundTransparency = 1
do
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 200, 60) st.Thickness = 4 st.Parent = selectionImage
	corner(selectionImage, 18)
end
closeButton.SelectionImageObject = selectionImage

local function bigButton(text, color, x, w)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = UDim2.new(x, x == 0 and 16 or 4, 1, -14)
	b.Size = UDim2.new(w, x == 0 and -20 or -20, 0, 42)
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = text
	b.Selectable = true
	b.SelectionImageObject = selectionImage
	b.Parent = main
	corner(b, 21)
	return b
end
local navButton = bigButton("", COLOR_BLUE, 0, 0.5)
local claimButton = bigButton(tr("🎁 รับรางวัล", "🎁 Claim"), COLOR_PINK, 0.5, 0.5)

-- ============ นำทางไปบึงบัว ============
local nav = nil -- { folder, beam, a0, arrow, marker, distLabel, conn }
local navPill = Instance.new("TextButton")
navPill.Name = "NavPill"
navPill.AnchorPoint = Vector2.new(0.5, 0)
navPill.Position = UDim2.new(0.5, 0, 0, 84)
navPill.Size = UDim2.new(0, 300, 0, 36)
navPill.BackgroundColor3 = Color3.fromRGB(60, 130, 210)
navPill.BackgroundTransparency = 0.1
navPill.Font = Enum.Font.GothamBold
navPill.TextSize = 15
navPill.TextColor3 = Color3.new(1, 1, 1)
navPill.Visible = false
navPill.Parent = gui
corner(navPill, 18)
stroke(navPill, Color3.new(1, 1, 1), 2)

local refreshButtons -- ประกาศไว้ก่อน

local function stopNav(arrived)
	if not nav then return end
	if nav.conn then nav.conn:Disconnect() end
	if nav.folder then nav.folder:Destroy() end
	if nav.a0 then nav.a0:Destroy() end
	nav = nil
	navPill.Visible = false
	if arrived then
		showToast(tr("🌸 ถึงบึงบัวแล้ว! กด E ที่ปลายท่าเรือเพื่อโยนผลผลิต 8 ชิ้น", "🌸 You reached the Lotus Pond! Press E at the end of the dock to throw 8 produce"))
	end
	if refreshButtons then refreshButtons() end
end

local function arrowPart(parent, name, size, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function startNav()
	if nav then return end
	local folder = Instance.new("Folder")
	folder.Name = "BirthdayNav"
	folder.Parent = workspace
	local dest = Config.POND_POS
	-- จุดหมาย: เสาแสง + ป้ายบอกระยะ (เห็นทะลุกำแพง)
	local pillar = arrowPart(folder, "Pillar", Vector3.new(1.2, 40, 1.2), Color3.fromRGB(255, 150, 200))
	pillar.Transparency = 0.45
	pillar.CFrame = CFrame.new(dest + Vector3.new(0, 18, 0))
	local anchorDest = Instance.new("Attachment")
	anchorDest.Position = Vector3.new(0, -16, 0)
	anchorDest.Parent = pillar
	local marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	marker.Size = UDim2.new(0, 200, 0, 56)
	marker.StudsOffset = Vector3.new(0, 22, 0)
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.Adornee = pillar
	marker.Parent = folder
	local mText = Instance.new("TextLabel")
	mText.BackgroundTransparency = 1
	mText.Size = UDim2.fromScale(1, 1)
	mText.Font = Enum.Font.FredokaOne
	mText.TextSize = 22
	mText.TextColor3 = Color3.new(1, 1, 1)
	mText.TextStrokeColor3 = Color3.fromRGB(200, 60, 120)
	mText.TextStrokeTransparency = 0
	mText.Text = "🌸 " .. tr("บึงบัว", "Lotus Pond")
	mText.Parent = marker
	-- เส้นแสงจากตัวผู้เล่น
	local beam = Instance.new("Beam")
	beam.Attachment1 = anchorDest
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 120, 180))
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Width0 = 0.5
	beam.Width1 = 1.4
	beam.Segments = 30
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Parent = folder
	-- ลูกศรชี้ทางลอยข้างหน้าตัว
	local arrow = Instance.new("Model")
	arrow.Name = "Arrow"
	arrow.Parent = folder
	local shaft = arrowPart(arrow, "Shaft", Vector3.new(0.35, 0.35, 1.8), Color3.fromRGB(255, 200, 80))
	local headL = arrowPart(arrow, "HeadL", Vector3.new(0.35, 0.35, 1.2), Color3.fromRGB(255, 130, 180))
	local headR = arrowPart(arrow, "HeadR", Vector3.new(0.35, 0.35, 1.2), Color3.fromRGB(255, 130, 180))

	nav = { folder = folder, beam = beam }
	navPill.Visible = true
	local t0 = os.clock()
	nav.conn = RunService.RenderStepped:Connect(function()
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		if not (nav.a0 and nav.a0.Parent == hrp) then
			if nav.a0 then nav.a0:Destroy() end
			local a0 = Instance.new("Attachment")
			a0.Name = "BirthdayNavStart"
			a0.Position = Vector3.new(0, -1.5, 0)
			a0.Parent = hrp
			nav.a0 = a0
			beam.Attachment0 = a0
		end
		local flat = Vector3.new(dest.X - hrp.Position.X, 0, dest.Z - hrp.Position.Z)
		local dist = flat.Magnitude
		if dist <= Config.ARRIVE_DISTANCE then
			stopNav(true)
			return
		end
		local dir = flat.Unit
		local bob = math.sin((os.clock() - t0) * 4) * 0.25
		local at = hrp.Position + dir * 4.5 + Vector3.new(0, 0.6 + bob, 0)
		local cf = CFrame.lookAt(at, at + dir)
		shaft.CFrame = cf
		headL.CFrame = cf * CFrame.new(-0.35, 0, -0.55) * CFrame.Angles(0, math.rad(-40), 0)
		headR.CFrame = cf * CFrame.new(0.35, 0, -0.55) * CFrame.Angles(0, math.rad(40), 0)
		local meters = math.floor(dist / 3.57 + 0.5) -- 1 เมตร ≈ 3.57 สตั๊ด (ตามมาตรฐาน Roblox)
		mText.Text = "🌸 " .. tr("บึงบัว", "Lotus Pond") .. " · " .. meters .. " m"
		navPill.Text = "🧭 " .. tr("กำลังนำทางไปบึงบัว ", "Guiding to the Lotus Pond ") .. meters .. " m  X"
	end)
	if refreshButtons then refreshButtons() end
end
navPill.Activated:Connect(function() stopNav(false) end)

-- ============ สถานะภารกิจ ============
local info = nil -- คำตอบล่าสุดจากเซิร์ฟ
local visitedPond = false

local function setStep(i, done, text)
	local st = stepLabels[i]
	st.Text = done and "✓ " .. tr("เสร็จ", "Done") or (text or tr("ยังไม่เสร็จ", "To do"))
	st.BackgroundColor3 = done and COLOR_GREEN or Color3.fromRGB(210, 190, 215)
end

local function refresh()
	local done = player:GetAttribute("BirthdayEventDone") == true or (info and info.done)
	local pending = player:GetAttribute("WishPending") == true
	local throws = player:GetAttribute("WishThrows") or 0
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and (hrp.Position - PondConfig.PROMPT_POS).Magnitude < 40 then visitedPond = true end
	setStep(1, done or pending or throws > 0 or visitedPond)
	setStep(2, done or pending, throws .. "/" .. PondConfig.THROWS_NEEDED)
	setStep(3, done)
	if done then
		statusLabel.Text = tr("🎉 คุณทำกิจกรรมนี้สำเร็จแล้ว รับรางวัลแล้ว ✓", "🎉 Event complete, rewards received ✓")
		statusLabel.TextColor3 = COLOR_GREEN
	elseif pending then
		statusLabel.Text = tr("🧚 นางฟ้ารออยู่! เลือกพรวันเกิด → ", "🧚 The fairy is waiting! Pick Birthday Wish → ") .. Config.HonoreeName
		statusLabel.TextColor3 = COLOR_PINK
	else
		statusLabel.Text = tr("กด \"นำทาง\" แล้วเดินตามเส้นแสงไปบึงบัวได้เลย", "Press \"Guide me\" and follow the light to the Lotus Pond")
		statusLabel.TextColor3 = COLOR_SUB
	end
	if vipNote then
		local hasVip = player:GetAttribute("IsVip") == true or player:GetAttribute("IsSultan") == true
		vipNote.Text = hasVip and tr("มีแล้ว (ไม่ได้ซ้ำ)", "already owned") or tr("ได้ถาวร (มีแล้วไม่ได้)", "forever (not if owned)")
	end
	timeLabel.Text = "⏰ " .. tr("เหลือเวลา ", "Time left ") .. fmt(secondsLeft()) .. tr("  ·  ถึง 20/10/69 00:00", "  ·  until Oct 20, 00:00 (TH)")
end

refreshButtons = function()
	local done = player:GetAttribute("BirthdayEventDone") == true or (info and info.done)
	local canRetry = info and info.canRetry and not done
	claimButton.Visible = canRetry == true
	if canRetry then
		navButton.Size = UDim2.new(0.5, -20, 0, 42)
	else
		navButton.Size = UDim2.new(1, -32, 0, 42)
	end
	if nav then
		navButton.Text = "⏹ " .. tr("หยุดนำทาง", "Stop guiding")
		navButton.BackgroundColor3 = Color3.fromRGB(150, 150, 170)
	else
		navButton.Text = "🧭 " .. tr("นำทางไปบึงบัว", "Guide me to the Lotus Pond")
		navButton.BackgroundColor3 = COLOR_BLUE
	end
end

local function usingGamepad()
	return UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
end

local function close()
	main.Visible = false
	dim.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local opening = false
local function open()
	if not isActive() or opening then return end
	opening = true
	fitScale()
	refresh()
	refreshButtons()
	main.Visible = true
	dim.Visible = true
	main.Size = UDim2.new(0, WIDTH * 0.9, 0, HEIGHT * 0.9)
	TweenService:Create(main, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.new(0, WIDTH, 0, HEIGHT) }):Play()
	if usingGamepad() then GuiService.SelectedObject = navButton end
	task.spawn(function()
		local ok, res = pcall(function() return request:InvokeServer("get") end)
		if ok and type(res) == "table" then
			info = res
			refresh()
			refreshButtons()
		end
		opening = false
	end)
end

closeButton.Activated:Connect(close)
dim.Activated:Connect(close)
navButton.Activated:Connect(function()
	if nav then
		stopNav(false)
	else
		startNav()
		close()
		showToast(tr("🧭 เดินตามลูกศรและเส้นแสงไปบึงบัวได้เลย!", "🧭 Follow the arrow and the light to the Lotus Pond!"))
	end
end)
local claiming = false
claimButton.Activated:Connect(function()
	if claiming then return end
	claiming = true
	claimButton.Text = "..."
	local ok, res = pcall(function() return request:InvokeServer("claim") end)
	claiming = false
	claimButton.Text = tr("🎁 รับรางวัล", "🎁 Claim")
	if ok and type(res) == "table" and (res.ok or res.already) then
		info = info or {}
		info.done = true
		info.canRetry = false
	end
	refresh()
	refreshButtons()
end)

UserInputService.InputBegan:Connect(function(input)
	if main.Visible and input.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- ทำเสร็จ = ปิดการนำทาง และอัปเดตหน้าต่าง
player:GetAttributeChangedSignal("BirthdayEventDone"):Connect(function()
	if player:GetAttribute("BirthdayEventDone") == true then stopNav(false) end
	if main.Visible then refresh() refreshButtons() end
end)

-- ============ กล่องของขวัญ: ป้ายนับถอยหลัง + คลิกเปิดหน้าต่าง ============
local boxBillboard
local boxCountdown
local boxDone
local hooked = {}
local function hookBox(box)
	if hooked[box] then return end
	hooked[box] = true
	local bodyPart = box:WaitForChild("Body", 10)
	if not bodyPart then return end
	if boxBillboard then boxBillboard:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "BirthdayCountdown"
	bb.Size = UDim2.new(0, 260, 0, 92)
	bb.StudsOffset = Vector3.new(0, 6.5, 0)
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Adornee = bodyPart
	bb.Parent = gui
	boxBillboard = bb
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, 38)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeColor3 = Color3.fromRGB(200, 60, 120)
	t.TextStrokeTransparency = 0
	t.Text = tr(Config.Title, Config.TitleEn)
	t.Parent = bb
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 140, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 235, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 150, 255)),
	})
	g.Parent = t
	local c = Instance.new("TextLabel")
	c.BackgroundColor3 = Color3.fromRGB(255, 110, 170)
	c.BackgroundTransparency = 0.1
	c.AnchorPoint = Vector2.new(0.5, 0)
	c.Position = UDim2.new(0.5, 0, 0, 40)
	c.Size = UDim2.new(0, 190, 0, 26)
	c.Font = Enum.Font.GothamBold
	c.TextSize = 16
	c.TextColor3 = Color3.new(1, 1, 1)
	c.Parent = bb
	corner(c, 13)
	boxCountdown = c
	local d = Instance.new("TextLabel")
	d.BackgroundTransparency = 1
	d.Position = UDim2.new(0, 0, 0, 68)
	d.Size = UDim2.new(1, 0, 0, 20)
	d.Font = Enum.Font.GothamBold
	d.TextSize = 14
	d.TextColor3 = Color3.new(1, 1, 1)
	d.TextStrokeTransparency = 0.3
	d.Parent = bb
	boxDone = d
	local cd = box:FindFirstChildOfClass("ClickDetector")
	if cd then cd.MouseClick:Connect(open) end
	local prompt = bodyPart:FindFirstChild("BirthdayPrompt")
	if prompt then prompt.Triggered:Connect(open) end
	box.Destroying:Once(function()
		hooked[box] = nil
		if boxBillboard == bb then bb:Destroy() boxBillboard = nil end
	end)
end

workspace.ChildAdded:Connect(function(c)
	if c.Name == "BirthdayEventGift" then task.spawn(hookBox, c) end
end)
local existing = workspace:FindFirstChild("BirthdayEventGift")
if existing then task.spawn(hookBox, existing) end

local bounceT = 0
RunService.Heartbeat:Connect(function(dt)
	bounceT += dt
	if boxBillboard and boxBillboard.Parent then
		boxBillboard.StudsOffset = Vector3.new(0, 6.5 + math.abs(math.sin(bounceT * 2)) * 0.4, 0)
	end
end)

workspace:GetAttributeChangedSignal("BirthdayEventActive"):Connect(function()
	if not isActive() then
		close()
		stopNav(false)
	end
end)

task.spawn(function()
	while true do
		if boxCountdown and boxCountdown.Parent then
			boxCountdown.Text = "⏰ " .. fmt(secondsLeft())
			local done = player:GetAttribute("BirthdayEventDone") == true
			boxDone.Text = done and tr("✓ คุณทำกิจกรรมนี้แล้ว", "✓ You finished this event") or tr("คลิกที่กล่องเพื่อดูกิจกรรม 🎁", "Click the box to see the event 🎁")
		end
		if main.Visible then refresh() end
		task.wait(1)
	end
end)
