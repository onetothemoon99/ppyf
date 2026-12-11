-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.SultanRedeemGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- SultanRedeemGui: redeem one-use Sultan promo codes through the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr = Localization.Tr()
local player = Players.LocalPlayer
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SultanRequest")

local BG = Color3.fromRGB(255, 249, 235)
local TEXT = Color3.fromRGB(83, 54, 35)
local GOLD = Color3.fromRGB(255, 215, 115)
local GREEN = Color3.fromRGB(45, 145, 70)
local RED = Color3.fromRGB(190, 70, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "SultanRedeemGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

local function round(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = obj
end

local open = Instance.new("TextButton")
open.Name = "OpenRedeemCode"
open.Size = UDim2.new(0, 132, 0, 38)
open.AnchorPoint = Vector2.new(1, 0)
open.Position = UDim2.new(1, -16, 0, 82)
open.BackgroundColor3 = GOLD
open.TextColor3 = TEXT
open.Text = tr("🎟️ แลกโค้ด", "🎟️ Redeem Code")
open.TextSize = 13
open.Font = Enum.Font.GothamBold
open.AutoButtonColor = true
open.Selectable = true
open.Parent = gui
open.Visible = false -- เปิดหน้าต่างแลกโค้ดจากเมนูเพิ่มเติม
round(open, 12)

local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.fromRGB(25, 18, 12)
overlay.BackgroundTransparency = 0.35
overlay.Visible = false
overlay.Active = true
overlay.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 440, 0, 250)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.BackgroundColor3 = BG
panel.Parent = overlay
round(panel, 16)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(183, 135, 58)
stroke.Thickness = 2
stroke.Parent = panel
local scale = Instance.new("UIScale")
scale.Parent = panel

local camera = workspace.CurrentCamera
local function fit()
	if not camera then return end
	local size = camera.ViewportSize
	scale.Scale = math.clamp(math.min((size.X - 28) / 440, (size.Y - 40) / 250), 0.65, 1)
end
fit()
if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 18, 0, 14)
title.Size = UDim2.new(1, -68, 0, 32)
title.Text = tr("แลกโค้ด", "Redeem Code")
title.TextColor3 = TEXT
title.TextSize = 19
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.new(0, 34, 0, 34)
close.Position = UDim2.new(1, -46, 0, 12)
close.BackgroundColor3 = Color3.fromRGB(255, 210, 200)
close.Text = "×"
close.TextColor3 = TEXT
close.TextSize = 22
close.Font = Enum.Font.GothamBold
close.Parent = panel
round(close, 10)

local detail = Instance.new("TextLabel")
detail.BackgroundTransparency = 1
detail.Position = UDim2.new(0, 20, 0, 56)
detail.Size = UDim2.new(1, -40, 0, 45)
detail.Text = tr("กรอกโค้ดเพื่อรับของรางวัล\nจำนวนสิทธิ์และวันหมดอายุขึ้นอยู่กับแต่ละโค้ด", "Enter a code to claim a reward.\nUse limits and expiration vary by code.")
detail.TextWrapped = true
detail.TextColor3 = Color3.fromRGB(125, 95, 66)
detail.TextSize = 13
detail.Font = Enum.Font.Gotham
detail.Parent = panel

local input = Instance.new("TextBox")
input.Name = "CodeInput"
input.Position = UDim2.new(0, 20, 0, 112)
input.Size = UDim2.new(1, -40, 0, 42)
input.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
input.TextColor3 = TEXT
input.PlaceholderColor3 = Color3.fromRGB(150, 130, 110)
input.PlaceholderText = "XX-XXXXXX"
input.Text = ""
input.TextSize = 15
input.Font = Enum.Font.GothamBold
input.ClearTextOnFocus = false
input.TextEditable = true
input.MaxVisibleGraphemes = 40
input.Parent = panel
round(input, 10)

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 20, 0, 158)
status.Size = UDim2.new(1, -40, 0, 30)
status.Text = ""
status.TextColor3 = TEXT
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.Parent = panel

local redeem = Instance.new("TextButton")
redeem.Name = "Redeem"
redeem.Position = UDim2.new(0, 20, 1, -52)
redeem.Size = UDim2.new(1, -40, 0, 38)
redeem.BackgroundColor3 = GOLD
redeem.TextColor3 = TEXT
redeem.Text = tr("ยืนยันแลกโค้ด", "Redeem Code")
redeem.TextSize = 14
redeem.Font = Enum.Font.GothamBold
redeem.Selectable = true
redeem.Parent = panel
round(redeem, 10)

local busy = false
local function submit()
	if busy then return end
	if input.Text:gsub("%s", "") == "" then
		status.Text = tr("กรุณากรอกโค้ดก่อน", "Enter a code first.")
		status.TextColor3 = RED
		return
	end
	busy = true
	redeem.Active = false
	redeem.AutoButtonColor = false
	redeem.BackgroundColor3 = Color3.fromRGB(220, 205, 175)
	redeem.Text = tr("กำลังตรวจสอบ...", "Checking...")
	status.Text = ""
	local ok, result = pcall(function()
		return request:InvokeServer("redeemCode", input.Text)
	end)
	busy = false
	redeem.Active = true
	redeem.AutoButtonColor = true
	redeem.BackgroundColor3 = GOLD
	redeem.Text = tr("ยืนยันแลกโค้ด", "Redeem Code")
	if not ok or type(result) ~= "table" then
		status.Text = tr("เชื่อมต่อไม่สำเร็จ ลองอีกครั้ง", "Connection failed. Try again.")
		status.TextColor3 = RED
		return
	end
	status.Text = result.message or ""
	status.TextColor3 = result.ok and GREEN or RED
	if result.ok then input.Text = "" end
end

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenRedeemCodeMenu"
openEvent.Parent = gui
openEvent.Event:Connect(function() overlay.Visible = true end)
-- NPC แลกโค้ด (workspace.RedeemCodeNPC ป้าย E "RedeemPrompt") ข้างจุดเกิด 2026-10-18 · ฟังทุกป้ายผ่าน ProximityPromptService (NPC หลุดสตรีมแล้วกลับมาก็ยังใช้ได้)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	if prompt.Name == "RedeemPrompt" and prompt:FindFirstAncestor("RedeemCodeNPC") then overlay.Visible = true end
end)
open.Activated:Connect(function() overlay.Visible = true end)
close.Activated:Connect(function() overlay.Visible = false end)
redeem.Activated:Connect(submit)
input.FocusLost:Connect(function(enterPressed)
	if enterPressed then submit() end
end)
