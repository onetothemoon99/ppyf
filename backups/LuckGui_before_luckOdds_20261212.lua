-- BACKUP of StarterPlayer.StarterPlayerScripts.LuckGui before 'luckOdds' (2026-12-12).
-- Restore: paste everything below this header into StarterPlayer.StarterPlayerScripts.LuckGui.Source in Studio.
-- LuckGui: แสดงค่าโชครวม ณ จุดที่ยืนอยู่ (หุ่นทุกตัวที่ครอบตัวเรา + สัตว์เลี้ยงนำโชค) ในกล่องสถานะมุมล่างซ้าย
-- โชว์เฉพาะตอนมีโชคมากกว่าปกติ (x1) ตัวเลขเดียวกับที่เซิร์ฟเวอร์ใช้สุ่มตอนปลูกตรงนั้น

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LuckConfig = require(ReplicatedStorage:WaitForChild("LuckConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LANG = Localization.GetLanguage(player)

local COLOR_LUCK = Color3.fromRGB(40, 150, 70)
local UPDATE_INTERVAL = 0.25

local panel = playerGui:WaitForChild("CurrencyGui"):WaitForChild("StatusPanel")

-- แถวในกล่องสถานะ (TopRow = 1, เส้นคั่น = 2, เลเวล = 3) ต่อท้ายเป็นแถวที่ 4
local luckRow = Instance.new("TextLabel")
luckRow.Name = "LuckRow"
luckRow.LayoutOrder = 4
luckRow.Size = UDim2.new(1, 0, 0, 20)
luckRow.BackgroundTransparency = 1
luckRow.Font = Enum.Font.GothamBold
luckRow.TextSize = 15
luckRow.TextColor3 = COLOR_LUCK
luckRow.TextXAlignment = Enum.TextXAlignment.Left
luckRow.Visible = false
luckRow.Parent = panel

-- เหรียญช่วยเหลือ 💚 ชิดขวาแถวเดียวกับโชค (ผู้ใช้สั่ง 2026-11-03) อ่าน Attribute HelpCoins (OrchardService ตั้งตอนโหลดสวน)
--   ไม่มี Attribute (สวนปิด/ยังโหลดไม่เสร็จ) = ไม่แสดง · มีเหรียญช่วยเหลือแต่ไม่มีโชค = แถวยังขึ้น (ซ้ายว่าง)
local helpLabel = Instance.new("TextLabel")
helpLabel.Name = "HelpCoins"
helpLabel.AnchorPoint = Vector2.new(1, 0)
helpLabel.Position = UDim2.new(1, 0, 0, 0)
helpLabel.Size = UDim2.new(0.45, 0, 1, 0)
helpLabel.BackgroundTransparency = 1
helpLabel.Font = Enum.Font.GothamBold
helpLabel.TextSize = 15
helpLabel.TextColor3 = Color3.fromRGB(30, 160, 110)
helpLabel.TextXAlignment = Enum.TextXAlignment.Right
helpLabel.Text = ""
helpLabel.Parent = luckRow

local lastText = nil

while true do
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local boosterLuck = hrp and LuckConfig.GetBoosterLuckAt(hrp.Position) or 0
	local luck = LuckConfig.Combine(boosterLuck, player:GetAttribute("PetLuck") or 0, player)

	local help = player:GetAttribute("HelpCoins")
	local helpText = type(help) == "number" and ("💚 " .. help) or ""
	if helpLabel.Text ~= helpText then helpLabel.Text = helpText end
	local text = luck > 1 and Localization.F("Luck_Label", LANG, LuckConfig.Format(luck)) or ""
	if text ~= lastText then
		luckRow.Text = text
		lastText = text
	end
	luckRow.Visible = luck > 1 or helpText ~= ""

	task.wait(UPDATE_INTERVAL)
end
