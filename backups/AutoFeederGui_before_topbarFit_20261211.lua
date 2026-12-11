-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.AutoFeederGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- AutoFeederGui: หน้าต่างชามอาหารอัตโนมัติ (Game Pass)
-- เปิดด้วย BindableEvent "OpenAutoFeeder" ใน ScreenGui นี้ (ปุ่ม 🥣 ในแผงสัตว์ที่ใช้อยู่ ActivePetsHud เรียกใช้)
-- ยังไม่มี Game Pass: โชว์คำอธิบาย + ราคาจริง + ปุ่มซื้อ / มีแล้ว: อาหารในชาม เติม/นำออก ตั้งค่า เปิด-ปิดรายตัว
-- ทุกอย่างทำที่เซิร์ฟเวอร์ (AutoFeeder)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("AutoFeederConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr = Localization.Tr()
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("AutoFeederRequest")

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(130, 100, 90)
local COLOR_PINK = Color3.fromRGB(255, 200, 220)
local COLOR_GREEN = Color3.fromRGB(160, 230, 160)
local COLOR_GOLD = Color3.fromRGB(255, 215, 120)
local COLOR_DISABLED = Color3.fromRGB(215, 208, 205)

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
local function button(parent, text, color)
	local b = Instance.new("TextButton")
	b.Text = text
	b.TextSize = 13
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = COLOR_TEXT
	b.BackgroundColor3 = color or COLOR_PINK
	b.AutoButtonColor = true
	b.Selectable = true -- จอยเลือกได้
	b.TextWrapped = true
	b.Parent = parent
	corner(b, 10)
	return b
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoFeederGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 8
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Enabled = false
screenGui.Parent = player:WaitForChild("PlayerGui")
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenAutoFeeder"
openEvent.Parent = screenGui

local WIDTH, HEIGHT = 540, 380
local main = Instance.new("Frame")
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.BackgroundColor3 = COLOR_BG
main.Active = true
-- จอย: เลื่อนเลือกอยู่แค่ในหน้าต่างนี้ ไม่หลุดไปปุ่มอื่นบนจอ
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = screenGui
corner(main, 16)
local mainStroke = Instance.new("UIStroke"); mainStroke.Color = Color3.fromRGB(140, 100, 65); mainStroke.Thickness = 2; mainStroke.Parent = main
local uiScale = Instance.new("UIScale"); uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X > 2 then uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.5, 1) end
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, tr("🥣 ชามอาหารอัตโนมัติ", "🥣 Auto Feeder Bowl"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(1, -60, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextXAlignment = Enum.TextXAlignment.Left
local closeButton = button(main, "X", Color3.fromRGB(255, 190, 190))
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.Position = UDim2.new(1, -44, 0, 10)
closeButton.TextSize = 16
closeButton.Name = "Close"
closeButton.Activated:Connect(function() screenGui.Enabled = false end)

local statusLabel = label(main, "", 12, Color3.fromRGB(40, 150, 60), true)
statusLabel.Size = UDim2.new(1, -32, 0, 18)
statusLabel.Position = UDim2.new(0, 16, 1, -26)

-- ============ หน้าขาย (ยังไม่มี Game Pass) ============
local sellPage = Instance.new("Frame")
sellPage.BackgroundTransparency = 1
sellPage.Size = UDim2.new(1, -32, 1, -80)
sellPage.Position = UDim2.new(0, 16, 0, 48)
sellPage.Parent = main
local bowlIcon = label(sellPage, "🥣", 64)
bowlIcon.Size = UDim2.new(0, 110, 0, 110)
bowlIcon.Position = UDim2.new(0, 0, 0, 10)
local pitch = label(sellPage, table.concat({
	tr("สัตว์เลี้ยงกินอาหารเองเมื่อหิว ไม่ต้องป้อนเองอีกต่อไป!", "Pets eat automatically when hungry — no more manual feeding!"),
	"",
	tr("• เติมอาหารจากกระเป๋าหรือไอเท็มที่ถืออยู่ เก็บได้ไม่จำกัด", "• Add food from your bag or held item. Unlimited storage."),
	tr("• กินเองเมื่อหิวต่ำกว่าที่ตั้ง ใช้ได้ทุกที่ แม้เปิดเกมทิ้งไว้ (AFK)", "• Auto-eats when hunger drops below threshold. Works anywhere, even when idle (AFK)"),
	tr("• ตั้งได้ว่ากินเมื่อหิวกี่ % ใช้อาหารดาวต่ำหรือสูงก่อน เปิด/ปิดรายตัว", "• Set hunger %, choose low/high-star food priority, toggle per pet"),
	tr("• ซื้อครั้งเดียว ใช้ได้ตลอดไป", "• Buy once, keep forever"),
}, "\n"), 14, COLOR_TEXT)
pitch.Size = UDim2.new(1, -120, 0, 150)
pitch.Position = UDim2.new(0, 120, 0, 10)
pitch.TextXAlignment = Enum.TextXAlignment.Left
pitch.TextYAlignment = Enum.TextYAlignment.Top
local hint = label(sellPage, tr("อาหารสัตว์ทำได้ที่ 🥫 เครื่องทำอาหารสัตว์ ข้างร้านเมล็ดพันธุ์", "Pet food can be crafted at the 🥫 Pet Food Machine next to the seed shop"), 12, COLOR_SUB)
hint.Size = UDim2.new(1, 0, 0, 18)
hint.Position = UDim2.new(0, 0, 0, 176)
local buyButton = button(sellPage, tr("ซื้อ (Robux)", "Buy (Robux)"), COLOR_GREEN)
buyButton.Size = UDim2.new(0, 186, 0, 50) -- เหลือที่ด้านขวาให้ปุ่ม 🎁
buyButton.Position = UDim2.new(0.5, -120, 0, 210)
buyButton.TextSize = 17
buyButton.Name = "Buy"
buyButton.Activated:Connect(function()
	MarketplaceService:PromptGamePassPurchase(player, Config.GAMEPASS_ID)
end)
task.spawn(function()
	local ok, info = pcall(function() return MarketplaceService:GetProductInfo(Config.GAMEPASS_ID, Enum.InfoType.GamePass) end)
	if ok and info and info.PriceInRobux then buyButton.Text = tr("ซื้อเลย  R$ ", "Buy now  R$ ") .. info.PriceInRobux end
end)
-- ปุ่ม 🎁 ส่งชามให้เพื่อน (เปิดหน้าเลือกเพื่อนใน VipGui ชนิด "autofeeder")
if (Config.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
	local giftButton = button(sellPage, "🎁", Color3.fromRGB(235, 95, 160))
	giftButton.Name = "GiftAutoFeeder"
	giftButton.Size = UDim2.new(0, 50, 0, 50)
	giftButton.Position = UDim2.new(0.5, 74, 0, 210)
	giftButton.TextSize = 26
	giftButton.TextColor3 = Color3.new(1, 1, 1)
	giftButton.Activated:Connect(function()
		local g = player.PlayerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenAutoFeederGift")
		if open then
			open:Fire() -- ไม่ปิดหน้าต่างชาม: หน้าต่างของขวัญเปิดซ้อนบน
		end
	end)
end

-- ============ หน้าชาม (มีแล้ว) ============
local ownPage = Instance.new("Frame")
ownPage.BackgroundTransparency = 1
ownPage.Size = UDim2.new(1, -32, 1, -80)
ownPage.Position = UDim2.new(0, 16, 0, 48)
ownPage.Visible = false
ownPage.Parent = main

local left = Instance.new("Frame")
left.BackgroundColor3 = Color3.fromRGB(255, 240, 235)
left.Size = UDim2.new(0.5, -6, 1, 0)
left.Parent = ownPage
corner(left, 12)
local foodTitle = label(left, "", 15, COLOR_TEXT, true)
foodTitle.Size = UDim2.new(1, -20, 0, 22)
foodTitle.Position = UDim2.new(0, 10, 0, 8)
foodTitle.TextXAlignment = Enum.TextXAlignment.Left
local capBack = Instance.new("Frame")
capBack.Size = UDim2.new(1, -20, 0, 12)
capBack.Position = UDim2.new(0, 10, 0, 34)
capBack.BackgroundColor3 = Color3.fromRGB(225, 215, 210)
capBack.BorderSizePixel = 0
capBack.Parent = left
corner(capBack, 6)
local capFill = Instance.new("Frame")
capFill.BackgroundColor3 = Color3.fromRGB(240, 140, 180)
capFill.BorderSizePixel = 0
capFill.Size = UDim2.new(0, 0, 1, 0)
capFill.Parent = capBack
corner(capFill, 6)
local foodList = label(left, "", 13, COLOR_TEXT)
foodList.Size = UDim2.new(1, -20, 0, 90)
foodList.Position = UDim2.new(0, 10, 0, 52)
foodList.TextXAlignment = Enum.TextXAlignment.Left
foodList.TextYAlignment = Enum.TextYAlignment.Top
local depositButton = button(left, "", COLOR_GREEN)
depositButton.Size = UDim2.new(1, -20, 0, 40)
depositButton.Position = UDim2.new(0, 10, 0, 150)
depositButton.Name = "Deposit"
local withdrawButton = button(left, tr("นำอาหารออกจากชามทั้งหมด", "Take all food out of bowl"), COLOR_PINK)
withdrawButton.Size = UDim2.new(1, -20, 0, 32)
withdrawButton.Position = UDim2.new(0, 10, 0, 198)
withdrawButton.TextSize = 12
withdrawButton.Name = "Withdraw"
local tip = label(left, tr("อาหารสัตว์ทำได้ที่ 🥫 เครื่องทำอาหารสัตว์", "Pet food can be crafted at the 🥫 Pet Food Machine"), 11, COLOR_SUB)
tip.Size = UDim2.new(1, -20, 0, 30)
tip.Position = UDim2.new(0, 10, 0, 236)

local right = Instance.new("ScrollingFrame")
right.BackgroundColor3 = Color3.fromRGB(245, 244, 255)
right.Size = UDim2.new(0.5, -6, 1, 0)
right.Position = UDim2.new(0.5, 6, 0, 0)
right.ScrollBarThickness = 6
right.AutomaticCanvasSize = Enum.AutomaticSize.Y
right.CanvasSize = UDim2.new()
right.BorderSizePixel = 0
right.Parent = ownPage
corner(right, 12)
local rpad = Instance.new("UIPadding"); rpad.PaddingTop = UDim.new(0, 8); rpad.PaddingLeft = UDim.new(0, 8); rpad.PaddingRight = UDim.new(0, 12); rpad.PaddingBottom = UDim.new(0, 8); rpad.Parent = right
local rlayout = Instance.new("UIListLayout"); rlayout.Padding = UDim.new(0, 6); rlayout.SortOrder = Enum.SortOrder.LayoutOrder; rlayout.Parent = right

-- ============ แสดงผล ============
local info
local working = false
local doRequest

local function setStatus(text, good)
	statusLabel.Text = text or ""
	statusLabel.TextColor3 = good and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(200, 80, 80)
end

local function row(order, height)
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, height)
	f.Parent = right
	return f
end

local function renderSettings()
	for _, c in ipairs(right:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	-- เปิด/ปิดทั้งชาม
	local r1 = row(1, 36)
	local toggle = button(r1, info.Enabled and tr("✅ ชามทำงานอยู่ (กดเพื่อปิด)", "✅ Bowl active (tap to turn off)") or tr("⛔ ปิดชามอยู่ (กดเพื่อเปิด)", "⛔ Bowl off (tap to turn on)"), info.Enabled and COLOR_GREEN or COLOR_DISABLED)
	toggle.Size = UDim2.new(1, 0, 1, 0)
	toggle.Name = "Toggle"
	toggle.Activated:Connect(function() doRequest("setting", "enabled", not info.Enabled) end)
	-- ดึงอาหารจากเครื่องทำอาหารสัตว์เข้าชามเอง
	local rAuto = row(1.5, 30)
	local autoFill = button(rAuto, info.AutoFill and tr("🔄 ดึงอาหารจากเครื่องทำอาหารเข้าชามเอง: เปิด", "🔄 Auto-pull food from machine: On") or tr("🔄 ดึงอาหารจากเครื่องทำอาหารเข้าชามเอง: ปิด", "🔄 Auto-pull food from machine: Off"), info.AutoFill and COLOR_GREEN or COLOR_DISABLED)
	autoFill.Size = UDim2.new(1, 0, 1, 0)
	autoFill.TextSize = 11
	autoFill.Name = "AutoFill"
	autoFill.Activated:Connect(function() doRequest("setting", "autoFill", not info.AutoFill) end)
	-- กินเมื่อหิวต่ำกว่า
	local t = label(row(2, 18), tr("กินเมื่อหิวต่ำกว่า", "Eat when hunger below"), 13, COLOR_TEXT, true)
	t.Size = UDim2.new(1, 0, 1, 0)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local r3 = row(3, 30)
	local r3layout = Instance.new("UIListLayout"); r3layout.FillDirection = Enum.FillDirection.Horizontal; r3layout.Padding = UDim.new(0, 4); r3layout.Parent = r3
	for _, v in ipairs(info.Thresholds) do
		local b = button(r3, v .. "%", v == info.Threshold and COLOR_GOLD or COLOR_DISABLED)
		b.Size = UDim2.new(1 / #info.Thresholds, -4, 1, 0)
		b.Name = "Threshold_" .. v
		b.Activated:Connect(function() doRequest("setting", "threshold", v) end)
	end
	-- ลำดับการใช้อาหาร
	local o = label(row(4, 18), tr("ใช้อาหาร", "Food priority"), 13, COLOR_TEXT, true)
	o.Size = UDim2.new(1, 0, 1, 0)
	o.TextXAlignment = Enum.TextXAlignment.Left
	local r5 = row(5, 30)
	local low = button(r5, tr("⭐ ดาวต่ำก่อน", "⭐ Low star first"), info.Order == "low" and COLOR_GOLD or COLOR_DISABLED)
	low.Size = UDim2.new(0.5, -2, 1, 0)
	low.Name = "OrderLow"
	low.Activated:Connect(function() doRequest("setting", "order", "low") end)
	local high = button(r5, tr("⭐⭐⭐⭐⭐ ดาวสูงก่อน", "⭐⭐⭐⭐⭐ High star first"), info.Order == "high" and COLOR_GOLD or COLOR_DISABLED)
	high.Size = UDim2.new(0.5, -2, 1, 0)
	high.Position = UDim2.new(0.5, 2, 0, 0)
	high.TextSize = 11
	high.Name = "OrderHigh"
	high.Activated:Connect(function() doRequest("setting", "order", "high") end)
	-- รายตัว
	local p = label(row(6, 18), tr("สัตว์ที่ใช้อยู่", "Active pets"), 13, COLOR_TEXT, true)
	p.Size = UDim2.new(1, 0, 1, 0)
	p.TextXAlignment = Enum.TextXAlignment.Left
	if #info.Pets == 0 then
		local e = label(row(7, 18), tr("ยังไม่ได้พาสัตว์ออกมา", "No pets summoned"), 12, COLOR_SUB)
		e.Size = UDim2.new(1, 0, 1, 0)
	end
	for i, pet in ipairs(info.Pets) do
		local b = button(row(7 + i, 30), (pet.Off and "⛔ " or "🥣 ") .. pet.DisplayName .. (pet.Off and tr(" (ไม่ให้กิน)", " (no eating)") or tr(" (กินจากชาม)", " (eating from bowl)")), pet.Off and COLOR_DISABLED or COLOR_GREEN)
		b.Size = UDim2.new(1, 0, 1, 0)
		b.TextSize = 12
		b.Name = "Pet_" .. pet.Id
		b.Activated:Connect(function() doRequest("setting", "pet", pet.Id) end)
	end
end

local function render()
	if not info then return end
	sellPage.Visible = not info.Owned
	ownPage.Visible = info.Owned
	if not info.Owned then return end
	-- เซิร์ฟเวอร์ยังโหลดชามไม่เสร็จ (ลองใหม่เองอยู่) อย่าโชว์ 0 ให้คนตกใจ · โหลดเสร็จ AutoFeederFood เปลี่ยน หน้าต่างขอข้อมูลใหม่เอง
	if info.Loaded == false then
		foodTitle.Text = tr("⏳ กำลังโหลดข้อมูลชาม...", "⏳ Loading bowl...")
		capBack.Visible = false
		foodList.Text = tr("อาหารในชามไม่หาย รอสักครู่นะ", "Your food is safe, please wait a moment")
		depositButton.BackgroundColor3 = COLOR_DISABLED
		withdrawButton.BackgroundColor3 = COLOR_DISABLED
		return
	end
	foodTitle.Text = info.Unlimited and string.format(tr("🥣 อาหารในชาม %d ถุง", "🥣 Bowl food: %d bags"), info.Total)
		or string.format(tr("🥣 อาหารในชาม %d/%d ถุง", "🥣 Bowl food %d/%d bags"), info.Total, info.Capacity)
	capBack.Visible = not info.Unlimited
	capFill.Size = UDim2.new(info.Unlimited and 0 or math.clamp(info.Total / info.Capacity, 0, 1), 0, 1, 0)
	local lines, inBag = {}, 0
	for star = 5, 1, -1 do
		if info.Food[star] > 0 then table.insert(lines, string.rep("⭐", star) .. "  x" .. info.Food[star]) end
		inBag += info.InBag[star]
	end
	foodList.Text = #lines > 0 and table.concat(lines, "\n") or tr("ชามว่างอยู่", "Bowl is empty")
	depositButton.Text = inBag > 0 and (tr("เติมอาหารในกระเป๋า/ที่ถืออยู่ (", "Add bag/held food (") .. inBag .. tr(" ถุง)", " bags)")) or tr("ไม่มีอาหารสัตว์ในกระเป๋าหรือที่ถืออยู่", "No pet food in bag or held")
	depositButton.BackgroundColor3 = (inBag > 0 and (info.Unlimited or info.Total < info.Capacity)) and COLOR_GREEN or COLOR_DISABLED
	withdrawButton.BackgroundColor3 = info.Total > 0 and COLOR_PINK or COLOR_DISABLED
	-- ปุ่มฝั่งขวาถูกสร้างใหม่ทุกครั้ง จอยเลือกปุ่มไหนอยู่ เลือกปุ่มชื่อเดิมกลับให้หลังวาดใหม่ (ไม่เด้งกลับไปปุ่มแรก)
	local prev = GuiService.SelectedObject
	local prevName = prev and prev:IsDescendantOf(main) and prev.Name
	renderSettings()
	if prevName then
		local target = main:FindFirstChild(prevName, true)
		if target and target:IsA("GuiButton") then GuiService.SelectedObject = target end
	end
end

doRequest = function(action, a, b)
	if working then return end
	working = true
	local ok, res = pcall(function() return request:InvokeServer(action, a, b) end)
	working = false
	if not ok or not res then
		setStatus(tr("เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง", "Connection failed. Try again."))
		return
	end
	if res.info then info = res.info; render() end
	if action ~= "info" and action ~= "setting" then setStatus(res.message, res.ok)
	elseif not res.ok then setStatus(res.message) end
end

depositButton.Activated:Connect(function() doRequest("deposit") end)
withdrawButton.Activated:Connect(function() if info and info.Total > 0 then doRequest("withdraw") end end)

local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function selectionInside()
	local s = GuiService.SelectedObject
	return s ~= nil and s:IsDescendantOf(main)
end

openEvent.Event:Connect(function()
	screenGui.Enabled = true
	main.Visible = true -- กันกรณีสคริปต์อื่นเคยซ่อนกรอบไว้ (หน้าต่างนี้เปิด/ปิดด้วย screenGui.Enabled)
	setStatus("")
	doRequest("info")
	-- เปิดด้วยจอย = เลือกปุ่มหลักให้เลย (มีชามแล้ว = เติมอาหาร / ยังไม่มี = ปุ่มซื้อ)
	if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] and screenGui.Enabled and not selectionInside() then
		GuiService.SelectedObject = (info and info.Owned) and depositButton or buyButton
	end
end)

-- จอย: B = ปิดหน้าต่าง / ปิดแล้วปล่อยการเลือก (แผงสัตว์เลี้ยงที่เปิดมาจะรับการเลือกคืนเอง)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and screenGui.Enabled then
		screenGui.Enabled = false
	end
end)
screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not screenGui.Enabled and selectionInside() then GuiService.SelectedObject = nil end
end)

-- กรอบทองตอนเลือก (เหมือนแผงสัตว์เลี้ยง) ติดให้ทุกปุ่มในหน้าต่าง (รวมปุ่มที่สร้างใหม่ทีหลัง)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = selectBox
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255, 190, 40); s.Thickness = 3.5; s.Parent = selectBox
end
local function styleSelectable(obj)
	if obj:IsA("GuiButton") then obj.SelectionImageObject = selectBox end
end
for _, d in ipairs(main:GetDescendants()) do styleSelectable(d) end
main.DescendantAdded:Connect(styleSelectable)

-- ซื้อสำเร็จ / อาหารในชามเปลี่ยน (สัตว์กิน) ขณะเปิดหน้าต่าง = อัปเดต
for _, attr in ipairs({ "HasAutoFeeder", "AutoFeederFood" }) do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if screenGui.Enabled then doRequest("info") end
	end)
end
