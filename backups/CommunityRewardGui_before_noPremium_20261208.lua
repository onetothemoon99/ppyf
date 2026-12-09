-- Backup of StarterPlayer.StarterPlayerScripts.CommunityRewardGui (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into StarterPlayer.StarterPlayerScripts.CommunityRewardGui.Source in Studio.
-- CommunityRewardGui: ปุ่ม 👥 "เข้าร่วมชุมชน" ในแถวซ้ายบน (ต่อจาก ☰ 💃) มีป้าย 💎5 บอกรางวัล (2026-10-15 ผู้ใช้ขอ)
-- กด = เปิดหน้าเข้ากลุ่มของ Roblox (GroupService:PromptJoinAsync) แล้วขอรับรางวัลจากเซิร์ฟเวอร์ (ServerScriptService.CommunityReward เช็กสมาชิกเอง)
-- เป็นสมาชิกอยู่แล้วก็กดรับได้ · รับแล้ว (Attribute CommunityRewardClaimed) = ซ่อนปุ่ม

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GroupService = game:GetService("GroupService")
local TweenService = game:GetService("TweenService")

local TopbarRow = require(script.Parent:WaitForChild("TopbarRow"))
local tr = require(ReplicatedStorage:WaitForChild("Localization")).Tr()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CommunityReward", 30)
if not remote then return end
local GROUP_ID = remote:GetAttribute("GroupId") or 642396060
local TICKETS = remote:GetAttribute("Tickets") or 5

-- ============ ปุ่มในแถวซ้ายบน ============
local button = Instance.new("TextButton")
button.Name = "CommunityButton"
button.Size = UDim2.new(0, 44, 0, 44)
button.BackgroundColor3 = Color3.fromRGB(255, 250, 230)
button.Text = "👥"
button.TextSize = 24
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = true
button.Selectable = true
button.LayoutOrder = 3
button.Visible = false -- รอเซิร์ฟเวอร์บอกว่ารับแล้วหรือยัง
button.Parent = TopbarRow.Get()
Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
do
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(140, 100, 65)
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = button
end
-- ป้ายรางวัลมุมล่างขวา
local badge = Instance.new("TextLabel")
badge.Name = "RewardBadge"
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.new(1, -4, 1, -4)
badge.Size = UDim2.new(0, 30, 0, 16)
badge.BackgroundColor3 = Color3.fromRGB(150, 90, 220)
badge.Text = "💎" .. TICKETS
badge.TextSize = 11
badge.Font = Enum.Font.GothamBold
badge.TextColor3 = Color3.new(1, 1, 1)
badge.ZIndex = 3
badge.Parent = button
Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

-- ============ ข้อความสั้น ๆ ใต้แถบบน ============
-- พื้นหลังโปร่งใส ตัวอักษรขาวขอบเข้ม แบบเดียวกับแจ้งเตือนอื่นในเกม (HarvestNotifyGui) 2026-10-15 ผู้ใช้ขอ
local gui = Instance.new("ScreenGui")
gui.Name = "CommunityRewardGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = playerGui
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 70)
toast.Size = UDim2.new(0, 420, 0, 0)
toast.AutomaticSize = Enum.AutomaticSize.Y
toast.BackgroundTransparency = 1
toast.TextColor3 = Color3.fromRGB(255, 255, 255)
toast.TextStrokeColor3 = Color3.fromRGB(60, 40, 25)
toast.TextStrokeTransparency = 0.2
toast.Font = Enum.Font.GothamBold
toast.TextSize = 20
toast.TextWrapped = true
toast.Visible = false
toast.Parent = gui
do
	local maxW = Instance.new("UISizeConstraint")
	maxW.MaxSize = Vector2.new(460, 200)
	maxW.Parent = toast
end
local toastToken = 0
local function showToast(text, seconds)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.Size = UDim2.new(0.9, 0, 0, 0)
	toast.Visible = true
	task.delay(seconds or 5, function()
		if toastToken == my then toast.Visible = false end
	end)
end

local function refresh()
	button.Visible = player:GetAttribute("CommunityRewardClaimed") == false
end
player:GetAttributeChangedSignal("CommunityRewardClaimed"):Connect(refresh)
refresh()

-- ป้ายรางวัลเต้นเบา ๆ เรียกความสนใจ
task.spawn(function()
	while button.Parent do
		if button.Visible then
			local up = TweenService:Create(badge, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(1, -4, 1, -8) })
			up:Play()
			up.Completed:Wait()
			TweenService:Create(badge, TweenInfo.new(0.35, Enum.EasingStyle.Bounce), { Position = UDim2.new(1, -4, 1, -4) }):Play()
		end
		task.wait(3)
	end
end)

local busy = false
button.Activated:Connect(function()
	if busy then return end
	busy = true
	showToast(string.format(tr("👥 เข้าร่วมชุมชนของเกม รับตั๋วพรีเมียมฟรี %d ใบ!", "👥 Join our community and get %d free Premium tickets!"), TICKETS), 6)
	pcall(function() GroupService:PromptJoinAsync(GROUP_ID) end) -- รอจนผู้เล่นกดเข้าร่วม/ปิด (เป็นสมาชิกอยู่แล้วก็คืนค่าเลย)
	showToast(tr("⏳ กำลังตรวจสอบ...", "⏳ Checking..."), 10)
	local ok, res = pcall(function() return remote:InvokeServer("claim") end)
	if ok and type(res) == "table" then
		showToast(res.message or "", res.ok and 7 or 5)
	else
		showToast(tr("เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง", "Connection failed, try again"), 4)
	end
	busy = false
end)
