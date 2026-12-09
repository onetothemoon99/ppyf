-- Backup of StarterPlayer.StarterPlayerScripts.OrderBoardGui (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into StarterPlayer.StarterPlayerScripts.OrderBoardGui.Source in Studio.
-- OrderBoardGui: หน้าต่างกระดานออเดอร์ (2026-10-31) ข้อมูลจาก OrderBoardService (RemoteFunction OrderBoardRequest)
-- เปิด: กดป้ายข้างร้านเมล็ดพันธุ์ (RemoteEvent OrderBoardOpen) หรือเมนู ☰ (BindableEvent OpenOrderBoard)
-- ออเดอร์รายวัน 3 ใบ (ส่ง / เปลี่ยน) + โบนัสครบ 3 ใบ + ออเดอร์ใหญ่รายสัปดาห์ · จอย: ปุ่ม Selectable + Activated, SelectionGroup, B ปิด
-- ระบบปิด (OrderBoardConfig.IsEnabled = false) = ไม่สร้างหน้าต่าง

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("OrderBoardConfig"))
if not Config.IsEnabled() then return end
local CropBookConfig = require(ReplicatedStorage:WaitForChild("CropBookConfig"))
local MutationConfig = require(ReplicatedStorage:WaitForChild("MutationConfig"))

local player = Players.LocalPlayer
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local request = remoteEvents:WaitForChild("OrderBoardRequest")
local openRemote = remoteEvents:WaitForChild("OrderBoardOpen")

local COLOR_BG = Color3.fromRGB(255, 249, 238)
local COLOR_TEXT = Color3.fromRGB(80, 55, 35)
local COLOR_SUB = Color3.fromRGB(130, 105, 80)
local COLOR_CARD = Color3.fromRGB(255, 255, 250)
local COLOR_GO = Color3.fromRGB(140, 200, 100)
local COLOR_CLAIM = Color3.fromRGB(255, 200, 70)
local COLOR_SOFT = Color3.fromRGB(235, 225, 205)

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
local function button(parent, name, text, color, size)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = size or 14
	b.TextColor3 = COLOR_TEXT
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.BackgroundColor3 = color
	b.Selectable = true
	b.Parent = parent
	corner(b, 8)
	return b
end
local function bar(parent, y, pct, color)
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, -20, 0, 10)
	back.Position = UDim2.new(0, 10, 0, y)
	back.BackgroundColor3 = COLOR_SOFT
	back.Parent = parent
	corner(back, 5)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(math.clamp(pct, 0, 1), 0, 1, 0)
	fill.BackgroundColor3 = color
	fill.Parent = back
	corner(fill, 5)
	return back
end
local function rewardText(r)
	local parts = {}
	if (r.tickets or 0) > 0 then table.insert(parts, "🎟️ x" .. r.tickets) end
	if (r.premium or 0) > 0 then table.insert(parts, "💎 x" .. r.premium) end
	if (r.coins or 0) > 0 then table.insert(parts, "💰 " .. commas(r.coins)) end
	return table.concat(parts, " + ")
end

local playerGui = player:WaitForChild("PlayerGui")
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OrderBoardGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 50 -- เหนือปุ่มเกมทั้งหมด (เท่าสมุดพืช)
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- ใต้แถบปุ่ม Roblox ด้านบน
screenGui.Parent = playerGui
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenOrderBoard"
openEvent.Parent = screenGui

local WIDTH, HEIGHT = 680, 460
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
do local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(160, 110, 60); s.Thickness = 2; s.Parent = main end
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

local title = label(main, tr("📋 กระดานออเดอร์", "📋 Order Board"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(0, 220, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextXAlignment = Enum.TextXAlignment.Left
local headInfo = label(main, "", 13, COLOR_SUB, true)
headInfo.Size = UDim2.new(0, 360, 0, 36)
headInfo.Position = UDim2.new(0, 236, 0, 8)
headInfo.TextXAlignment = Enum.TextXAlignment.Left
local closeButton = button(main, "CloseButton", "X", Color3.fromRGB(255, 190, 190), 16)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.Position = UDim2.new(1, -44, 0, 10)

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Size = UDim2.new(1, -24, 1, -60)
content.Position = UDim2.new(0, 12, 0, 52)
content.Parent = main

local toast = label(main, "", 15, Color3.fromRGB(255, 255, 255), true)
toast.Size = UDim2.new(0, 520, 0, 44)
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -10)
toast.BackgroundTransparency = 0.1
toast.Visible = false
toast.ZIndex = 10
corner(toast, 10)
local toastToken = 0
local function showToast(text, bad)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.BackgroundColor3 = bad and Color3.fromRGB(190, 80, 80) or Color3.fromRGB(70, 140, 60)
	toast.Visible = true
	task.delay(3, function() if toastToken == my then toast.Visible = false end end)
end

-- กรอบทองตอนเลือก (จอย)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 10)
do local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox end
local function applySelectBox(obj) if obj:IsA("GuiButton") then obj.SelectionImageObject = selectBox end end
for _, d in ipairs(main:GetDescendants()) do applySelectBox(d) end
main.DescendantAdded:Connect(applySelectBox)
local function usingGamepad()
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2 or t == Enum.UserInputType.Gamepad3 or t == Enum.UserInputType.Gamepad4
end

-- ============ วาด ============
local info = nil
local busy = false
local render
local lastSelectedName

local function doAction(action, arg)
	if busy then return end
	busy = true
	local ok, result = pcall(function() return request:InvokeServer(action, arg) end)
	busy = false
	if not ok or type(result) ~= "table" then showToast(tr("เชื่อมต่อไม่ได้ ลองใหม่", "Connection error, try again"), true) return end
	if result.info then info = result.info end
	if result.message then showToast(result.message, not result.ok) end
	render()
end

local function orderTitle(o)
	if o.kind == "mutation" then
		return MutationConfig.Label(o.mutation, tr("th", "en")) .. tr(" ชนิดไหนก็ได้", " (any crop)"), (MutationConfig.Get(o.mutation) or {}).icon or "✨"
	end
	local c = CropBookConfig.ById[o.crop]
	return (c and tr(c.th, c.en) or o.crop) .. " ★" .. o.minStar .. tr(" ขึ้นไป", "+"), c and c.icon or "🌱"
end

local function orderCard(i, o)
	local card = Instance.new("Frame")
	card.Name = "Order" .. i
	card.Size = UDim2.new(0, 210, 0, 220)
	card.Position = UDim2.new(0, 4 + (i - 1) * 218, 0, 4)
	card.BackgroundColor3 = COLOR_CARD
	card.Parent = content
	corner(card, 12)
	local done = o.have >= o.need
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = o.paid and COLOR_GO or (o.kind == "mutation" and Color3.fromRGB(230, 175, 30) or Color3.fromRGB(200, 170, 130))
	stroke.Parent = card
	local name, icon = orderTitle(o)
	local kindText = label(card, o.kind == "mutation" and tr("✨ ออเดอร์พิเศษ", "✨ Special order") or tr("📄 ออเดอร์", "📄 Order"), 12, COLOR_SUB, true)
	kindText.Size = UDim2.new(1, -12, 0, 18)
	kindText.Position = UDim2.new(0, 6, 0, 4)
	local iconL = label(card, icon, 34, COLOR_TEXT, true)
	iconL.Size = UDim2.new(1, 0, 0, 40)
	iconL.Position = UDim2.new(0, 0, 0, 22)
	local nameL = label(card, name, 15, COLOR_TEXT, true)
	nameL.Size = UDim2.new(1, -12, 0, 20)
	nameL.Position = UDim2.new(0, 6, 0, 64)
	local countL = label(card, commas(math.min(o.have, o.need)) .. " / " .. commas(o.need), 13, COLOR_SUB, true)
	countL.Size = UDim2.new(1, -12, 0, 18)
	countL.Position = UDim2.new(0, 6, 0, 86)
	bar(card, 106, o.have / math.max(o.need, 1), o.paid and COLOR_GO or Color3.fromRGB(240, 180, 70))
	local rewardL = label(card, tr("รางวัล ", "Reward ") .. rewardText(o.reward), 13, Color3.fromRGB(90, 140, 60), true)
	rewardL.Size = UDim2.new(1, -12, 0, 18)
	rewardL.Position = UDim2.new(0, 6, 0, 122)
	if o.paid then
		local d = label(card, tr("✅ ส่งครบแล้ว", "✅ Completed"), 16, Color3.fromRGB(80, 150, 60), true)
		d.Size = UDim2.new(1, -12, 0, 36)
		d.Position = UDim2.new(0, 6, 1, -50)
	elseif done then
		local b = button(card, "Claim" .. i, tr("🎁 รับรางวัล", "🎁 Claim"), COLOR_CLAIM, 15)
		b.Size = UDim2.new(1, -16, 0, 38)
		b.Position = UDim2.new(0, 8, 1, -48)
		b.Activated:Connect(function() doAction("claim") end)
	else
		local b = button(card, "Deliver" .. i, tr("📦 ส่งของ", "📦 Deliver"), COLOR_GO, 15)
		b.Size = UDim2.new(1, -16, 0, 36)
		b.Position = UDim2.new(0, 8, 1, -82)
		b.Activated:Connect(function() doAction("deliver", i) end)
		if o.have == 0 and info.rerollsLeft > 0 then
			local price = info.rerollPrice > 0 and ("💰 " .. commas(info.rerollPrice)) or tr("ฟรี", "free")
			local r = button(card, "Reroll" .. i, tr("🔄 เปลี่ยน (", "🔄 Change (") .. price .. ")", COLOR_SOFT, 12)
			r.Size = UDim2.new(1, -16, 0, 30)
			r.Position = UDim2.new(0, 8, 1, -40)
			r.Activated:Connect(function() doAction("reroll", i) end)
		else
			local hint = label(card, o.have > 0 and tr("ส่งทีละส่วนได้ ส่งครบได้รางวัล", "Deliver bit by bit") or tr("วันนี้เปลี่ยนครบแล้ว", "No changes left today"), 11, COLOR_SUB)
			hint.Size = UDim2.new(1, -12, 0, 30)
			hint.Position = UDim2.new(0, 6, 1, -40)
		end
	end
end

local function weeklyCard()
	local w = info.weekly
	local card = Instance.new("Frame")
	card.Name = "Weekly"
	card.Size = UDim2.new(1, -8, 0, 110)
	card.Position = UDim2.new(0, 4, 0, 262)
	card.BackgroundColor3 = Color3.fromRGB(245, 240, 255)
	card.Parent = content
	corner(card, 12)
	local stroke = Instance.new("UIStroke"); stroke.Thickness = 2; stroke.Color = w.paid and COLOR_GO or Color3.fromRGB(170, 120, 230); stroke.Parent = card
	local t = label(card, tr("📦 ออเดอร์ใหญ่ประจำสัปดาห์", "📦 Weekly big order"), 16, COLOR_TEXT, true)
	t.Size = UDim2.new(0, 300, 0, 22)
	t.Position = UDim2.new(0, 12, 0, 6)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local reward = label(card, tr("รางวัล 💎 ตั๋ว Premium x", "Reward 💎 Premium ticket x") .. w.premium, 14, Color3.fromRGB(130, 80, 200), true)
	reward.Size = UDim2.new(0, 260, 0, 22)
	reward.Position = UDim2.new(0, 320, 0, 6)
	reward.TextXAlignment = Enum.TextXAlignment.Left
	local rows = {
		{ tr("ผัก ★5 ชนิดไหนก็ได้", "★5 produce, any crop"), w.have5, w.need5 },
		{ tr("🌈 ผักรุ้ง", "🌈 Rainbow produce"), w.haveRainbow, w.needRainbow },
	}
	for r, row in ipairs(rows) do
		local y = 34 + (r - 1) * 34
		local l = label(card, row[1] .. "  " .. commas(math.min(row[2], row[3])) .. " / " .. commas(row[3]), 13, COLOR_SUB, true)
		l.Size = UDim2.new(0, 400, 0, 16)
		l.Position = UDim2.new(0, 12, 0, y)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local b = bar(card, y + 18, row[2] / math.max(row[3], 1), w.paid and COLOR_GO or Color3.fromRGB(170, 120, 230))
		b.Size = UDim2.new(0, 440, 0, 8)
	end
	if w.paid then
		local d = label(card, tr("✅ ส่งครบแล้ว", "✅ Completed"), 16, Color3.fromRGB(80, 150, 60), true)
		d.Size = UDim2.new(0, 170, 0, 40)
		d.Position = UDim2.new(1, -182, 0, 50)
	elseif w.have5 >= w.need5 and w.haveRainbow >= w.needRainbow then
		local b = button(card, "WeeklyClaim", tr("🎁 รับรางวัล", "🎁 Claim"), COLOR_CLAIM, 15)
		b.Size = UDim2.new(0, 170, 0, 40)
		b.Position = UDim2.new(1, -182, 0, 50)
		b.Activated:Connect(function() doAction("claim") end)
	else
		local b = button(card, "WeeklyDeliver", tr("📦 ส่งของ", "📦 Deliver"), Color3.fromRGB(200, 170, 240), 15)
		b.Size = UDim2.new(0, 170, 0, 40)
		b.Position = UDim2.new(1, -182, 0, 50)
		b.Activated:Connect(function() doAction("weekly") end)
	end
end

local function fmtTime(s)
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", s // 3600, (s % 3600) // 60)
end

local resetAt = 0
render = function()
	for _, c in ipairs(content:GetChildren()) do c:Destroy() end
	if not info then return end
	resetAt = os.clock() + (info.resetIn or 0)
	for i, o in ipairs(info.orders) do orderCard(i, o) end
	-- โบนัสครบ 3 ใบ
	local paidCount = 0
	for _, o in ipairs(info.orders) do if o.paid then paidCount += 1 end end
	local bonus = label(content, (info.allPaid and "✅ " or "🎁 ") .. tr("ส่งครบทั้ง 3 ใบ ได้โบนัส ", "Complete all 3 for a bonus ") .. rewardText(info.allReward)
		.. "  (" .. paidCount .. "/" .. #info.orders .. ")"
		.. tr("   ·   🔥 ส่งครบติดกัน ", "   ·   🔥 Streak ") .. info.streak .. "/" .. info.streakDays
		.. (info.streakTitle and tr(" (ได้ฉายาแล้ว)", " (title earned)") or tr(" วัน = ฉายา 🧺 พ่อค้าผักขยัน", " days = title 🧺 Busy Veggie Trader")),
		13, info.allPaid and Color3.fromRGB(80, 150, 60) or COLOR_TEXT, true)
	bonus.Size = UDim2.new(1, -8, 0, 30)
	bonus.Position = UDim2.new(0, 4, 0, 228)
	weeklyCard()
end

-- หัวหน้าต่าง: นับถอยหลังรีเซ็ต + จำนวนครั้งเปลี่ยนที่เหลือ
local function refreshHead()
	if not info then headInfo.Text = "" return end
	headInfo.Text = tr("⏰ ออเดอร์ใหม่ใน ", "⏰ New orders in ") .. fmtTime(resetAt - os.clock())
		.. tr("   ·   🔄 เปลี่ยนได้อีก ", "   ·   🔄 Changes left ") .. info.rerollsLeft
end

local function refresh()
	local ok, result = pcall(function() return request:InvokeServer("info") end)
	if ok and type(result) == "table" and result.ok then
		info = result
		render()
		refreshHead()
	elseif ok and type(result) == "table" and result.message then
		showToast(result.message, true)
	end
end

local function close()
	main.Visible = false
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then GuiService.SelectedObject = nil end
end
closeButton.Activated:Connect(close)

local function firstButton()
	for _, name in ipairs({ "Deliver1", "Claim1", "Deliver2", "Claim2", "Deliver3", "Claim3", "WeeklyDeliver", "WeeklyClaim" }) do
		local b = content:FindFirstChild(name, true)
		if b then return b end
	end
	return closeButton
end

local function open()
	main.Visible = true
	render()
	task.spawn(function()
		refresh()
		if usingGamepad() and main.Visible then GuiService.SelectedObject = firstButton() end
	end)
end
openEvent.Event:Connect(function() if main.Visible then close() else open() end end)
openRemote.OnClientEvent:Connect(function() if not main.Visible then open() end end)

UserInputService.InputBegan:Connect(function(input)
	if main.Visible and input.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- จอย: วาดใหม่แล้วปุ่มหาย = เลือกปุ่มชื่อเดิม (หรือปุ่มแรก)
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then lastSelectedName = sel.Name end
end)
local headTimer = 0
RunService.Heartbeat:Connect(function(dt)
	if not main.Visible then return end
	headTimer += dt
	if headTimer >= 1 then
		headTimer = 0
		refreshHead()
		if info and resetAt - os.clock() <= 0 then info.resetIn = 999999 task.spawn(refresh) end -- เที่ยงคืน = โหลดออเดอร์ใหม่
	end
	if not usingGamepad() then return end
	local sel = GuiService.SelectedObject
	if sel and sel.Parent and sel:IsDescendantOf(main) then return end
	local found = lastSelectedName and main:FindFirstChild(lastSelectedName, true)
	GuiService.SelectedObject = (found and found:IsA("GuiButton")) and found or firstButton()
end)
