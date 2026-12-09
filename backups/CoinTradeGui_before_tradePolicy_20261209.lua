-- BACKUP of game.StarterPlayer.StarterPlayerScripts.CoinTradeGui (LocalScript) before the PaidItemTradingAllowed check for coin trades, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- CoinTradeGui: หน้าต่างเทรดเงินให้เพื่อน เปิดจากปุ่ม 💰 ในเมนูคลิกที่ตัวเพื่อน (PlayerClickMenu ยิง BindableEvent CoinTradeGui.Open พร้อม Player)
-- กรอกจำนวนได้แค่ตัวเลข (ใส่จุลภาคให้เอง) เห็นภาษี ยอดที่ถูกหัก เงินที่มี และโควต้าที่เหลือวันนี้ก่อนกดยืนยัน
-- เซิร์ฟเวอร์ (CoinTradeService) ตรวจทุกอย่างซ้ำเอง หน้านี้แค่ช่วยให้เห็นก่อน
-- จอย: เปิดแล้วเลือกช่องตัวเลข · ปุ่มลัด/ยืนยันเลื่อนด้วย D-pad · B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("CoinTradeConfig"))
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local tradeRemote = remotes:WaitForChild("CoinTrade")
local infoRemote = remotes:WaitForChild("CoinTradeInfo")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_LINE = Color3.fromRGB(230, 205, 175)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(130, 100, 90)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_GO = Color3.fromRGB(0, 176, 111)
local COLOR_OFF = Color3.fromRGB(200, 188, 176)
local COLOR_STOP = Color3.fromRGB(240, 120, 110)
local COLOR_GOLD = Color3.fromRGB(230, 160, 20)
local PANEL_W, PANEL_H = 340, 380

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0); c.Parent = obj; return c end
local function stroke(obj, color, th) local st = Instance.new("UIStroke"); st.Color = color; st.Thickness = th; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = obj; return st end
local function label(parent, text, pos, size, textSize, color, bold, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = pos, size
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = textSize
	l.TextColor3 = color
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = text
	l.Parent = parent
	return l
end
local function button(parent, text, pos, size, bg, fg, textSize)
	local b = Instance.new("TextButton")
	b.Position, b.Size = pos, size
	b.BackgroundColor3 = bg
	b.TextColor3 = fg
	b.Font = Enum.Font.GothamBold
	b.TextSize = textSize or 15
	b.Text = text
	b.AutoButtonColor = true
	b.Selectable = true
	b.Parent = parent
	corner(b, 10)
	return b
end

local gui = Instance.new("ScreenGui")
gui.Name = "CoinTradeGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Parent = gui

-- พื้นหลังมืด (กันคลิกโดนของข้างหลัง ไม่ปิดหน้าต่างเอง กันกดพลาด)
local dim = Instance.new("TextButton")
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.6
dim.Text = ""
dim.AutoButtonColor = false
dim.Selectable = false
dim.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.BackgroundColor3 = COLOR_BG
panel.Active = true
panel.SelectionGroup = true
panel.Parent = gui
corner(panel, 18)
stroke(panel, COLOR_BORDER, 3)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14), UDim.new(0, 16), UDim.new(0, 16)
	pad.Parent = panel
end
local scale = Instance.new("UIScale")
scale.Parent = panel
local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	scale.Scale = math.clamp(math.min((vp.Y - 40) / PANEL_H, (vp.X - 20) / PANEL_W), 0.5, 1)
end
fit()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

-- หัว: รูปเพื่อน + ชื่อ + ปิด
local avatar = Instance.new("ImageLabel")
avatar.Size = UDim2.fromOffset(44, 44)
avatar.BackgroundColor3 = Color3.fromRGB(255, 236, 215)
avatar.Parent = panel
corner(avatar)
label(panel, tr("💰 เทรดเงินให้", "💰 Trade coins to"), UDim2.fromOffset(52, 1), UDim2.new(1, -92, 0, 18), 13, COLOR_SUB, true)
local nameLabel = label(panel, "", UDim2.fromOffset(52, 20), UDim2.new(1, -92, 0, 22), 17, COLOR_TEXT, true)
local closeButton = button(panel, "X", UDim2.new(1, -30, 0, 0), UDim2.fromOffset(30, 30), COLOR_STOP, Color3.new(1, 1, 1), 14)
corner(closeButton)

-- ช่องกรอกจำนวน
local inputFrame = Instance.new("Frame")
inputFrame.Position = UDim2.fromOffset(0, 54)
inputFrame.Size = UDim2.new(1, 0, 0, 50)
inputFrame.BackgroundColor3 = Color3.new(1, 1, 1)
inputFrame.Parent = panel
corner(inputFrame, 12)
local inputStroke = stroke(inputFrame, COLOR_LINE, 2)
label(inputFrame, "💰", UDim2.fromOffset(10, 0), UDim2.new(0, 30, 1, 0), 22, COLOR_TEXT, true) -- 💰 ไม่ขึ้นใน Roblox (เป็นกล่อง)
local input = Instance.new("TextBox")
input.Name = "Amount"
input.BackgroundTransparency = 1
input.Position = UDim2.fromOffset(44, 0)
input.Size = UDim2.new(1, -54, 1, 0)
input.Font = Enum.Font.GothamBold
input.TextSize = 24
input.TextColor3 = COLOR_TEXT
input.PlaceholderText = tr("ใส่จำนวนเหรียญ", "Enter amount")
input.PlaceholderColor3 = Color3.fromRGB(190, 170, 155)
input.TextXAlignment = Enum.TextXAlignment.Left
input.ClearTextOnFocus = false
input.Text = ""
input.Selectable = true
input.Parent = inputFrame

-- ปุ่มลัด
local chips = {}
local CHIP_STEPS = { 1000, 10000, 50000 }
for i = 1, 4 do
	local text = i <= 3 and ("+" .. Config.Format(CHIP_STEPS[i])) or tr("สูงสุด", "Max")
	local b = button(panel, text, UDim2.new((i - 1) * 0.25, i == 1 and 0 or 3, 0, 112), UDim2.new(0.25, -4, 0, 30), COLOR_CARD, COLOR_TEXT, 13)
	stroke(b, COLOR_LINE, 1.5)
	chips[i] = b
end

-- สรุปยอด
local card = Instance.new("Frame")
card.Position = UDim2.fromOffset(0, 152)
card.Size = UDim2.new(1, 0, 0, 120)
card.BackgroundColor3 = COLOR_CARD
card.Parent = panel
corner(card, 12)
stroke(card, COLOR_LINE, 1.5)
local function row(y, name, bold, color)
	label(card, name, UDim2.fromOffset(12, y), UDim2.new(0.6, -12, 0, 18), 13, color or COLOR_SUB, bold)
	return label(card, "-", UDim2.new(0.4, 0, 0, y), UDim2.new(0.6, -12, 0, 18), 13, color or COLOR_TEXT, true, Enum.TextXAlignment.Right)
end
local receiveValue = row(8, tr("เพื่อนได้รับ", "Friend receives"))
local taxValue = row(28, tr(("ภาษี %d%%"):format(Config.TAX_PERCENT), ("Tax %d%%"):format(Config.TAX_PERCENT)))
local totalValue = row(48, tr("หักจากคุณ", "You pay"), true, COLOR_TEXT)
do
	local line = Instance.new("Frame")
	line.Position = UDim2.fromOffset(12, 72)
	line.Size = UDim2.new(1, -24, 0, 1)
	line.BackgroundColor3 = COLOR_LINE
	line.BorderSizePixel = 0
	line.Parent = card
end
local coinsValue = row(78, tr("เหรียญของคุณ", "Your coins"))
local quotaValue = row(97, tr("เทรดได้อีกวันนี้", "Left today"))

local statusLabel = label(panel, "", UDim2.fromOffset(0, 280), UDim2.new(1, 0, 0, 34), 12, COLOR_STOP, true, Enum.TextXAlignment.Center)
statusLabel.TextWrapped = true
statusLabel.TextTruncate = Enum.TextTruncate.None

local cancelButton = button(panel, tr("ยกเลิก", "Cancel"), UDim2.fromOffset(0, 312), UDim2.new(0.5, -5, 0, 40), COLOR_CARD, COLOR_TEXT)
stroke(cancelButton, COLOR_LINE, 1.5)
local confirmButton = button(panel, tr("ยืนยันเทรด", "Confirm"), UDim2.new(0.5, 5, 0, 312), UDim2.new(0.5, -5, 0, 40), COLOR_GO, Color3.new(1, 1, 1))

-- กรอบเลือก (จอย)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 10)
do local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox end
for _, b in ipairs({ input, closeButton, cancelButton, confirmButton, chips[1], chips[2], chips[3], chips[4] }) do b.SelectionImageObject = selectBox end
input.NextSelectionDown = chips[1]
for i, b in ipairs(chips) do
	b.NextSelectionUp = input
	b.NextSelectionDown = i <= 2 and cancelButton or confirmButton
end
cancelButton.NextSelectionUp = chips[1]
confirmButton.NextSelectionUp = chips[4]
cancelButton.NextSelectionRight = confirmButton
confirmButton.NextSelectionLeft = cancelButton

-- ============ สถานะ ============
local target = nil
local amount = 0
local info = { sent = 0, limit = Config.DAILY_LIMIT, unknown = true }
local sending = false
local valid = false
local openToken = 0

local function myCoins()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("เหรียญ")
	return c and c.Value or 0
end

local function remaining()
	return math.max(0, info.limit - info.sent)
end

local function update()
	local coins = myCoins()
	local tax = amount > 0 and Config.Tax(amount) or 0
	local total = amount + tax
	receiveValue.Text = Config.Format(amount)
	taxValue.Text = Config.Format(tax)
	totalValue.Text = Config.Format(total)
	coinsValue.Text = Config.Format(coins)
	quotaValue.Text = info.unknown and "..." or (Config.Format(remaining()) .. " / " .. Config.Format(info.limit))
	local problem = nil
	if not target or not target.Parent then
		problem = tr("เพื่อนออกจากเซิร์ฟเวอร์แล้ว", "That player has left")
	elseif amount > remaining() and not info.unknown then
		problem = tr(("เกินโควต้าวันนี้ (เทรดได้อีก %s)"):format(Config.Format(remaining())), ("Over today's limit (%s left)"):format(Config.Format(remaining())))
	elseif amount > 0 and total > coins then
		problem = tr("เหรียญไม่พอ (รวมภาษีแล้ว)", "Not enough coins (incl. tax)")
	end
	valid = problem == nil and amount >= Config.MIN_AMOUNT and not info.unknown and not sending
	if not sending then
		if problem then
			statusLabel.TextColor3 = COLOR_STOP
			statusLabel.Text = problem
		elseif info.unknown then
			statusLabel.Text = ""
		else
			-- สิทธิ์สุลต่าน (2026-10-13): เลเวลถึง SULTAN_LEVEL เทรดได้วันละ SULTAN_DAILY_LIMIT บอกไว้ในหน้าต่างเทรดด้วย
			statusLabel.TextColor3 = Color3.fromRGB(150, 110, 40)
			-- 2026-11-01: ขั้นสอง Lv1000 = SULTAN2_DAILY_LIMIT
			if info.limit >= Config.SULTAN2_DAILY_LIMIT then
				statusLabel.Text = tr(("👑 สิทธิ์สุลต่าน: เทรดได้วันละ %s"):format(Config.Format(Config.SULTAN2_DAILY_LIMIT)), ("👑 Sultan perk: %s a day"):format(Config.Format(Config.SULTAN2_DAILY_LIMIT)))
			elseif info.limit >= Config.SULTAN_DAILY_LIMIT then
				statusLabel.Text = tr(("👑 สิทธิ์สุลต่าน: เทรดได้วันละ %s · เลเวล %d ได้วันละ %s"):format(Config.Format(Config.SULTAN_DAILY_LIMIT), Config.SULTAN2_LEVEL, Config.Format(Config.SULTAN2_DAILY_LIMIT)),
					("👑 Sultan perk: %s a day · level %d: %s a day"):format(Config.Format(Config.SULTAN_DAILY_LIMIT), Config.SULTAN2_LEVEL, Config.Format(Config.SULTAN2_DAILY_LIMIT)))
			else
				statusLabel.Text = tr(("👑 สุลต่าน Lv%d เทรดได้วันละ %s · Lv%d วันละ %s"):format(Config.SULTAN_LEVEL, Config.Format(Config.SULTAN_DAILY_LIMIT), Config.SULTAN2_LEVEL, Config.Format(Config.SULTAN2_DAILY_LIMIT)),
					("👑 Sultans Lv%d: %s a day · Lv%d: %s a day"):format(Config.SULTAN_LEVEL, Config.Format(Config.SULTAN_DAILY_LIMIT), Config.SULTAN2_LEVEL, Config.Format(Config.SULTAN2_DAILY_LIMIT)))
			end
		end
	end
	confirmButton.BackgroundColor3 = valid and COLOR_GO or COLOR_OFF
	confirmButton.AutoButtonColor = valid
	inputStroke.Color = (problem and amount > 0) and COLOR_STOP or COLOR_LINE
end

local function setAmount(n)
	n = math.clamp(math.floor(n or 0), 0, 999999999)
	amount = n
	local text = n > 0 and Config.Format(n) or ""
	if input.Text ~= text then
		input.Text = text
		input.CursorPosition = #text + 1
	end
	update()
end

input:GetPropertyChangedSignal("Text"):Connect(function()
	local digits = input.Text:gsub("%D", ""):sub(1, 9)
	setAmount(tonumber(digits) or 0)
end)

local function maxAmount()
	return math.min(remaining(), Config.MaxAffordable(myCoins()))
end
for i, b in ipairs(chips) do
	b.Activated:Connect(function()
		if i <= 3 then
			setAmount(math.min(amount + CHIP_STEPS[i], math.max(maxAmount(), amount)))
		else
			setAmount(maxAmount())
		end
	end)
end

local function close()
	gui.Enabled = false
	target = nil
	openToken += 1
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local function refreshInfo()
	local myToken = openToken
	local ok, res = pcall(function() return infoRemote:InvokeServer() end)
	if myToken ~= openToken then return end
	if ok and type(res) == "table" and not res.unknown then
		info = { sent = tonumber(res.sent) or 0, limit = tonumber(res.limit) or Config.DAILY_LIMIT, unknown = false }
	else
		info.unknown = true
		statusLabel.Text = tr("โหลดโควต้าไม่ได้ ลองเปิดใหม่อีกครั้ง", "Couldn't load today's limit, try again")
	end
	update()
end

local function open(p)
	if typeof(p) ~= "Instance" or not p:IsA("Player") then return end
	openToken += 1
	local myToken = openToken
	target = p
	sending = false
	info = { sent = 0, limit = Config.DAILY_LIMIT, unknown = true }
	nameLabel.Text = p.DisplayName .. "  @" .. p.Name
	avatar.Image = ""
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
		end)
		if ok and openToken == myToken then avatar.Image = img end
	end)
	confirmButton.Text = tr("ยืนยันเทรด", "Confirm")
	setAmount(0)
	gui.Enabled = true
	fit()
	if UserInputService:GetLastInputType().Name:find("Gamepad") then
		task.defer(function() if gui.Enabled then GuiService.SelectedObject = input end end)
	end
	task.spawn(refreshInfo)
end
openEvent.Event:Connect(open)

closeButton.Activated:Connect(close)
cancelButton.Activated:Connect(close)
confirmButton.Activated:Connect(function()
	if not valid or sending or not target then return end
	sending = true
	local myToken = openToken
	confirmButton.Text = tr("กำลังส่ง...", "Sending...")
	update()
	local ok, res = pcall(function() return tradeRemote:InvokeServer(target.UserId, amount) end)
	if myToken ~= openToken then return end
	sending = false
	confirmButton.Text = tr("ยืนยันเทรด", "Confirm")
	if ok and type(res) == "table" and res.sent then info.sent = tonumber(res.sent) or info.sent end
	if ok and type(res) == "table" and res.ok then
		statusLabel.TextColor3 = COLOR_GO
		statusLabel.Text = res.msg or tr("เทรดสำเร็จ", "Sent!")
		valid = false
		confirmButton.BackgroundColor3 = COLOR_OFF
		task.delay(1.2, function() if openToken == myToken then close() end end)
	else
		update()
		statusLabel.TextColor3 = COLOR_STOP
		statusLabel.Text = (ok and type(res) == "table" and res.msg) or tr("เทรดไม่สำเร็จ ลองใหม่อีกครั้ง", "Trade failed, try again")
	end
end)

-- เงินเปลี่ยน / เพื่อนออก = อัปเดตตัวเลข
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 60)
	local c = ls and ls:WaitForChild("เหรียญ", 60)
	if c then c.Changed:Connect(function() if gui.Enabled and not sending then update() end end) end
end)
Players.PlayerRemoving:Connect(function(p)
	if p == target and gui.Enabled then task.defer(update) end
end)
UserInputService.InputBegan:Connect(function(io)
	if io.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then close() end
end)
