-- Backup of StarterPlayer.StarterPlayerScripts.CropContestGui (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into StarterPlayer.StarterPlayerScripts.CropContestGui.Source in Studio.
-- CropContestGui: หน้าต่างประกวดผักยักษ์ (2026-10-31) ข้อมูลจาก CropContest (RemoteFunction CropContestRequest)
-- เปิด: กดป้ายประกวด (RemoteEvent CropContestOpen) หรือเมนู ☰ (BindableEvent OpenCropContest)
-- ซ้าย = 10 อันดับสัปดาห์นี้ · ขวา = สถิติของเรา + รางวัล + รับรางวัลสัปดาห์ก่อน · จอย: Selectable + Activated, SelectionGroup, B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("CropContestConfig"))
if not Config.IsEnabled() then return end
local CropBookConfig = require(ReplicatedStorage:WaitForChild("CropBookConfig"))

local player = Players.LocalPlayer
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local request = remoteEvents:WaitForChild("CropContestRequest")
local openRemote = remoteEvents:WaitForChild("CropContestOpen")

local COLOR_BG = Color3.fromRGB(255, 250, 235)
local COLOR_TEXT = Color3.fromRGB(85, 60, 30)
local COLOR_SUB = Color3.fromRGB(135, 110, 80)
local COLOR_CARD = Color3.fromRGB(255, 255, 250)
local COLOR_GOLD = Color3.fromRGB(235, 185, 60)
local COLOR_CLAIM = Color3.fromRGB(255, 200, 70)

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
local function cropName(crop)
	local c = CropBookConfig.ById[crop]
	return c and (c.icon .. tr(c.th, c.en)) or crop
end
local function kg(grams) return Config.FormatKg(grams) .. tr(" กก.", " kg") end
local function rewardText(r)
	local parts = {}
	if (r.premium or 0) > 0 then table.insert(parts, "💎 x" .. r.premium) end
	if (r.coins or 0) > 0 then table.insert(parts, "💰 " .. commas(r.coins)) end
	if r.title then table.insert(parts, tr("ฉายา", "title")) end
	return table.concat(parts, " + ")
end
local function fmtLeft(s)
	s = math.max(0, math.floor(s))
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	if d > 0 then return string.format(tr("%d วัน %d ชม.", "%dd %dh"), d, h) end
	return string.format(tr("%d ชม. %d นาที", "%dh %dm"), h, m)
end

local playerGui = player:WaitForChild("PlayerGui")
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CropContestGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 50
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.Parent = playerGui
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenCropContest"
openEvent.Parent = screenGui

local WIDTH, HEIGHT = 640, 440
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
do local s = Instance.new("UIStroke"); s.Color = COLOR_GOLD; s.Thickness = 2.5; s.Parent = main end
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

local title = label(main, tr("🏆 ประกวดผักยักษ์", "🏆 Giant Crop Contest"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(0, 260, 0, 30)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextXAlignment = Enum.TextXAlignment.Left
local themeL = label(main, "", 15, Color3.fromRGB(160, 100, 20), true)
themeL.Size = UDim2.new(1, -80, 0, 22)
themeL.Position = UDim2.new(0, 16, 0, 38)
themeL.TextXAlignment = Enum.TextXAlignment.Left
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Text = "X"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = COLOR_TEXT
closeButton.BackgroundColor3 = Color3.fromRGB(255, 190, 190)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.Position = UDim2.new(1, -44, 0, 10)
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 8)

-- ซ้าย: อันดับ
local left = Instance.new("Frame")
left.BackgroundColor3 = COLOR_CARD
left.Size = UDim2.new(0, 300, 1, -82)
left.Position = UDim2.new(0, 14, 0, 68)
left.Parent = main
corner(left, 12)
do local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(225, 205, 160); s.Thickness = 1.5; s.Parent = left end
local topHead = label(left, tr("🏅 10 อันดับ (ทุกเซิร์ฟ)", "🏅 Top 10 (all servers)"), 14, COLOR_TEXT, true)
topHead.Size = UDim2.new(1, -16, 0, 22)
topHead.Position = UDim2.new(0, 8, 0, 6)
local rowLabels = {}
for i = 1, Config.TOP_N do
	local row = Instance.new("Frame")
	row.BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(250, 245, 232) or COLOR_CARD
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -16, 0, 29)
	row.Position = UDim2.new(0, 8, 0, 30 + (i - 1) * 30)
	row.Parent = left
	corner(row, 6)
	local n = label(row, "", 14, COLOR_TEXT, true)
	n.Size = UDim2.new(1, -110, 1, 0)
	n.Position = UDim2.new(0, 6, 0, 0)
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.TextTruncate = Enum.TextTruncate.AtEnd
	n.TextWrapped = false
	local w = label(row, "", 14, Color3.fromRGB(150, 95, 20), true)
	w.Size = UDim2.new(0, 100, 1, 0)
	w.Position = UDim2.new(1, -104, 0, 0)
	w.TextXAlignment = Enum.TextXAlignment.Right
	rowLabels[i] = { row = row, name = n, weight = w }
end

-- ขวา: ของเรา + รางวัล
local right = Instance.new("Frame")
right.BackgroundTransparency = 1
right.Size = UDim2.new(0, 300, 1, -82)
right.Position = UDim2.new(0, 326, 0, 68)
right.Parent = main
local myL = label(right, "", 15, COLOR_TEXT, true)
myL.Size = UDim2.new(1, 0, 0, 44)
myL.Position = UDim2.new(0, 0, 0, 0)
myL.TextXAlignment = Enum.TextXAlignment.Left
local rulesL = label(right, "", 12, COLOR_SUB)
rulesL.Size = UDim2.new(1, 0, 0, 52)
rulesL.Position = UDim2.new(0, 0, 0, 46)
rulesL.TextXAlignment = Enum.TextXAlignment.Left
rulesL.TextYAlignment = Enum.TextYAlignment.Top
local rewardsL = label(right, "", 13, COLOR_TEXT)
rewardsL.Size = UDim2.new(1, 0, 0, 74)
rewardsL.Position = UDim2.new(0, 0, 0, 100)
rewardsL.TextXAlignment = Enum.TextXAlignment.Left
rewardsL.TextYAlignment = Enum.TextYAlignment.Top
local winnerL = label(right, "", 12, COLOR_SUB, true)
winnerL.Size = UDim2.new(1, 0, 0, 36)
winnerL.Position = UDim2.new(0, 0, 0, 176)
winnerL.TextXAlignment = Enum.TextXAlignment.Left
local claimBox = Instance.new("Frame")
claimBox.BackgroundColor3 = Color3.fromRGB(255, 243, 205)
claimBox.Size = UDim2.new(1, 0, 0, 120)
claimBox.Position = UDim2.new(0, 0, 1, -120)
claimBox.Parent = right
corner(claimBox, 12)
local claimL = label(claimBox, "", 13, COLOR_TEXT, true)
claimL.Size = UDim2.new(1, -16, 0, 60)
claimL.Position = UDim2.new(0, 8, 0, 6)
local claimButton = Instance.new("TextButton")
claimButton.Name = "ClaimButton"
claimButton.Text = tr("🎁 รับรางวัล", "🎁 Claim")
claimButton.Font = Enum.Font.GothamBold
claimButton.TextSize = 16
claimButton.TextColor3 = COLOR_TEXT
claimButton.BackgroundColor3 = COLOR_CLAIM
claimButton.Size = UDim2.new(1, -16, 0, 40)
claimButton.Position = UDim2.new(0, 8, 1, -48)
claimButton.Selectable = true
claimButton.Parent = claimBox
corner(claimButton, 8)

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
claimButton.SelectionImageObject = selectBox
closeButton.SelectionImageObject = selectBox
local function usingGamepad()
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2 or t == Enum.UserInputType.Gamepad3 or t == Enum.UserInputType.Gamepad4
end

-- ============ วาด ============
local info
local endsAt = 0
local function render()
	if not info then return end
	endsAt = os.clock() + (info.endsIn or 0)
	themeL.Text = tr("สัปดาห์นี้: ", "This week: ") .. cropName(info.crop) .. tr("ยักษ์หนักที่สุด", " — heaviest giant") .. "   ⏰ " .. fmtLeft(info.endsIn)
	for i, r in ipairs(rowLabels) do
		local e = info.top[i]
		local medal = i == 1 and "🥇" or i == 2 and "🥈" or i == 3 and "🥉" or (i .. ".")
		r.name.Text = medal .. "  " .. (e and e.name or "-")
		r.weight.Text = e and kg(e.grams) or ""
		r.row.BackgroundColor3 = (e and e.me) and Color3.fromRGB(255, 235, 170) or (i % 2 == 0 and Color3.fromRGB(250, 245, 232) or COLOR_CARD)
	end
	myL.Text = info.myBest and (tr("สถิติของคุณ: ", "Your best: ") .. kg(info.myBest) .. (info.myRank and (tr("  ·  อันดับ ", "  ·  rank ") .. info.myRank) or tr("  ·  นอก 10 อันดับ", "  ·  outside top 10")))
		or tr("ยังไม่ได้ส่งเข้าประกวดสัปดาห์นี้", "No entry this week yet")
	rulesL.Text = tr("ปลูก", "Grow ") .. cropName(info.crop) .. tr(" เก็บได้ 🍉 ยักษ์ = ชั่งและส่งเข้าประกวดให้เอง ดาวสูงยิ่งหนัก · สัปดาห์หน้า: ", ": every 🍉 Giant harvest is weighed and entered for you, higher stars weigh more · Next week: ") .. cropName(info.nextCrop)
	local lines = {}
	for _, r in ipairs(info.rewards) do
		local rank = r.maxRank == 1 and "🥇 1" or (r.maxRank == 3 and "🥈 2–3" or ("4–" .. r.maxRank))
		table.insert(lines, rank .. ":  " .. rewardText(r))
	end
	table.insert(lines, tr("ส่งแต่ไม่ติด:  ", "Entered:  ") .. rewardText(info.participation))
	rewardsL.Text = table.concat(lines, "\n")
	winnerL.Text = info.winner and (tr("🏆 แชมป์สัปดาห์ที่แล้ว: ", "🏆 Last week's champion: ") .. info.winner.name .. " · " .. cropName(info.winner.crop) .. " " .. kg(info.winner.grams)) or ""
	if #info.claimable > 0 then
		local parts = {}
		for _, c in ipairs(info.claimable) do
			table.insert(parts, (c.rank and (tr("อันดับ ", "Rank ") .. c.rank) or tr("ไม่ติด 10", "Not top 10")) .. " (" .. cropName(c.crop) .. " " .. kg(c.grams) .. ") → " .. rewardText(c.reward))
		end
		claimL.Text = tr("🎁 รางวัลรอรับ\n", "🎁 Rewards waiting\n") .. table.concat(parts, "\n")
		claimButton.Visible = true
	else
		claimL.Text = tr("รางวัลประกาศตอนจบสัปดาห์ (เที่ยงคืนคืนวันอาทิตย์) แล้วกดรับได้ที่นี่", "Rewards are given when the week ends (Sunday midnight) — claim them here")
		claimButton.Visible = false
	end
end

local function refresh()
	local ok, result = pcall(function() return request:InvokeServer("info") end)
	if ok and type(result) == "table" and result.ok then
		info = result
		render()
	elseif ok and type(result) == "table" and result.message then
		showToast(result.message, true)
	end
end

local busy = false
claimButton.Activated:Connect(function()
	if busy then return end
	busy = true
	local ok, result = pcall(function() return request:InvokeServer("claim") end)
	busy = false
	if not ok or type(result) ~= "table" then showToast(tr("เชื่อมต่อไม่ได้ ลองใหม่", "Connection error, try again"), true) return end
	if result.ok then info = result render() end
	if result.message then showToast(result.message, not result.claimedOk) end
	if result.claimedOk then player:SetAttribute("CropContestClaimable", nil) end
end)

local function close()
	main.Visible = false
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then GuiService.SelectedObject = nil end
end
closeButton.Activated:Connect(close)
local function open()
	main.Visible = true
	task.spawn(function()
		refresh()
		if usingGamepad() and main.Visible then GuiService.SelectedObject = claimButton.Visible and claimButton or closeButton end
	end)
end
openEvent.Event:Connect(function() if main.Visible then close() else open() end end)
openRemote.OnClientEvent:Connect(function() if not main.Visible then open() end end)
UserInputService.InputBegan:Connect(function(input)
	if main.Visible and input.KeyCode == Enum.KeyCode.ButtonB then close() end
end)

-- นับถอยหลัง + โหลดอันดับใหม่ทุก 30 วิตอนเปิดอยู่ · จอยหลุดการเลือก = เลือกปุ่มใหม่
local t1, t2 = 0, 0
RunService.Heartbeat:Connect(function(dt)
	if not main.Visible then return end
	t1 += dt
	t2 += dt
	if t1 >= 1 and info then
		t1 = 0
		themeL.Text = tr("สัปดาห์นี้: ", "This week: ") .. cropName(info.crop) .. tr("ยักษ์หนักที่สุด", " — heaviest giant") .. "   ⏰ " .. fmtLeft(endsAt - os.clock())
	end
	if t2 >= 30 then t2 = 0 task.spawn(refresh) end
	if usingGamepad() then
		local sel = GuiService.SelectedObject
		if not (sel and sel.Parent and sel:IsDescendantOf(main) and sel.Visible) then
			GuiService.SelectedObject = claimButton.Visible and claimButton or closeButton
		end
	end
end)
