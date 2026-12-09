-- BACKUP 2026-12-09 before top notify on redeem. Studio path: game.StarterPlayer.StarterPlayerScripts.CodeBoardClient (LocalScript)
-- Restore: paste everything below this header block into that script's Source.
-- CodeBoardClient (2026-12-09): ป้ายรวมโค้ดข้างนากไปรษณีย์ (workspace.RedeemCodeBoard.Screen)
-- แสดงเฉพาะโค้ดที่ผู้เล่นคนนี้ยังไม่ได้ใช้ (เซิร์ฟเวอร์คัดให้: SultanRequest "codeBoard") กด "ใช้โค้ด" = แลกผ่าน "redeemCode" เดิม
-- โค้ดที่ขึ้นป้าย = ใส่ board = "..." ใน ServerScriptService.PromoCodes / TicketPromoCodes / RewardPromoCodes
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr = Localization.Tr()
local player = Players.LocalPlayer
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SultanRequest")

local BG = Color3.fromRGB(255, 249, 235)
local TEXT = Color3.fromRGB(83, 54, 35)
local SUB = Color3.fromRGB(125, 95, 66)
local GOLD = Color3.fromRGB(255, 215, 115)
local GREEN = Color3.fromRGB(45, 145, 70)
local RED = Color3.fromRGB(190, 70, 60)
local ROW = Color3.fromRGB(255, 238, 205)

local THAI_MONTHS = { "ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.", "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค." }
local EN_MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

local function round(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = obj
end

-- หน้าจอบนป้าย (อยู่ใน PlayerGui แต่ละคนเห็นของตัวเอง กดปุ่มได้)
local sg = Instance.new("SurfaceGui")
sg.Name = "CodeBoardGui"
sg.ResetOnSpawn = false
sg.Face = Enum.NormalId.Front
sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
sg.PixelsPerStud = 60
sg.LightInfluence = 0
sg.MaxDistance = 60
sg.Enabled = false
sg.Parent = player:WaitForChild("PlayerGui")

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = BG
root.BorderSizePixel = 0
root.Parent = sg

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 8)
title.Size = UDim2.new(1, -28, 0, 30)
title.Text = tr("โค้ดที่คุณยังไม่ได้ใช้", "Codes you haven't used")
title.TextColor3 = TEXT
title.TextSize = 22
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = root

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 10, 0, 42)
list.Size = UDim2.new(1, -20, 1, -80)
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = SUB
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = root
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 1, -36)
status.Size = UDim2.new(1, -28, 0, 30)
status.Text = ""
status.TextColor3 = SUB
status.TextSize = 15
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.Parent = root

local function expiryText(expires)
	if type(expires) ~= "number" then return nil end
	local t = os.date("!*t", expires + 7 * 3600 - 1) -- เวลาไทย หัก 1 วิ = วันสุดท้ายที่ยังใช้ได้
	return tr("ใช้ได้ถึง " .. t.day .. " " .. THAI_MONTHS[t.month] .. " " .. (t.year + 543), "Until " .. EN_MONTHS[t.month] .. " " .. t.day .. ", " .. t.year)
end

local busy = false
local refresh -- forward

local function setStatus(text, color)
	status.Text = text or ""
	status.TextColor3 = color or SUB
end

local function useCode(code, button)
	if busy then return end
	busy = true
	button.Text = tr("กำลังแลก...", "Redeeming...")
	button.BackgroundColor3 = Color3.fromRGB(220, 205, 175)
	setStatus("")
	local ok, result = pcall(function() return request:InvokeServer("redeemCode", code) end)
	busy = false
	if not ok or type(result) ~= "table" then
		setStatus(tr("เชื่อมต่อไม่สำเร็จ ลองอีกครั้ง", "Connection failed. Try again."), RED)
	else
		setStatus(result.message, result.ok and GREEN or RED)
	end
	if button.Parent then
		button.Text = tr("ใช้โค้ด", "Use")
		button.BackgroundColor3 = GOLD
	end
	task.delay(2.1, function() refresh() end)
end

local function render(codes)
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end
	if #codes == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 150)
		empty.Text = tr("✨ ใช้ครบทุกโค้ดแล้ว\nรอโค้ดใหม่เร็ว ๆ นี้", "✨ You've used every code!\nNew codes coming soon")
		empty.TextColor3 = SUB
		empty.TextSize = 20
		empty.Font = Enum.Font.GothamBold
		empty.TextWrapped = true
		empty.Parent = list
		return
	end
	for i, info in ipairs(codes) do
		local row = Instance.new("Frame")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, 62)
		row.BackgroundColor3 = ROW
		row.Parent = list
		round(row, 10)

		local codeLabel = Instance.new("TextLabel")
		codeLabel.BackgroundTransparency = 1
		codeLabel.Position = UDim2.new(0, 10, 0, 4)
		codeLabel.Size = UDim2.new(1, -116, 0, 26)
		codeLabel.Text = tostring(info.code)
		codeLabel.TextColor3 = TEXT
		codeLabel.TextSize = 22
		codeLabel.Font = Enum.Font.GothamBlack
		codeLabel.TextXAlignment = Enum.TextXAlignment.Left
		codeLabel.Parent = row

		local reward = Instance.new("TextLabel")
		reward.BackgroundTransparency = 1
		reward.Position = UDim2.new(0, 10, 0, 31)
		reward.Size = UDim2.new(1, -116, 0, 27)
		local ex = expiryText(info.expires)
		reward.Text = tostring(info.text or "") .. (ex and ("  ·  ⏰ " .. ex) or "")
		reward.TextColor3 = SUB
		reward.TextSize = 17
		reward.Font = Enum.Font.Gotham
		reward.TextXAlignment = Enum.TextXAlignment.Left
		reward.TextTruncate = Enum.TextTruncate.AtEnd
		reward.Parent = row

		local use = Instance.new("TextButton")
		use.Name = "Use"
		use.AnchorPoint = Vector2.new(1, 0.5)
		use.Position = UDim2.new(1, -8, 0.5, 0)
		use.Size = UDim2.new(0, 96, 0, 42)
		use.BackgroundColor3 = GOLD
		use.Text = tr("ใช้โค้ด", "Use")
		use.TextColor3 = TEXT
		use.TextSize = 18
		use.Font = Enum.Font.GothamBold
		use.Parent = row
		round(use, 10)
		use.Activated:Connect(function() useCode(info.code, use) end)
	end
end

local fetching = false
refresh = function()
	if fetching then return end
	fetching = true
	local result
	for _ = 1, 3 do
		local ok, r = pcall(function() return request:InvokeServer("codeBoard") end)
		if ok and type(r) == "table" and r.ok and type(r.codes) == "table" then result = r break end
		task.wait(2.5) -- เซิร์ฟเวอร์จำกัดขอได้ทุก 2 วิ
	end
	fetching = false
	if result then render(result.codes) end
end

-- ป้ายอาจหลุดสตรีมแล้วกลับมาเป็นชิ้นใหม่ = ผูก Adornee ใหม่ทุกครั้ง
local function attach(model)
	if model.Name ~= "RedeemCodeBoard" then return end
	local screen = model:WaitForChild("Screen", 10)
	if not screen or not model.Parent then return end
	sg.Adornee = screen
	sg.Enabled = true
end
workspace.ChildAdded:Connect(attach)
workspace.ChildRemoved:Connect(function(child)
	if child.Name == "RedeemCodeBoard" and sg.Adornee and not sg.Adornee:IsDescendantOf(workspace) then
		sg.Adornee = nil
		sg.Enabled = false
	end
end)
local existing = workspace:FindFirstChild("RedeemCodeBoard")
if existing then task.spawn(attach, existing) end

-- แลกจากหน้าต่างพิมพ์โค้ด (SultanRedeemGui) แล้วปิดหน้าต่าง = โหลดป้ายใหม่
task.spawn(function()
	local redeemGui = player.PlayerGui:WaitForChild("SultanRedeemGui", 60)
	local overlay = redeemGui and redeemGui:WaitForChild("Overlay", 10)
	if overlay then
		overlay:GetPropertyChangedSignal("Visible"):Connect(function()
			if not overlay.Visible then task.delay(2.1, refresh) end
		end)
	end
end)

task.wait(3) -- รอเซิร์ฟเวอร์โหลดข้อมูลผู้เล่นก่อน
refresh()
while true do
	task.wait(180)
	refresh() -- มีโค้ดหมดอายุระหว่างเล่น = หายเอง
end
