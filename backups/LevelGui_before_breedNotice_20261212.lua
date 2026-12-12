-- BACKUP 2026-12-12: StarterPlayer.StarterPlayerScripts.LevelGui (LocalScript) before the Lv20 breeding notice
-- Restore: paste everything below this header block into the LevelGui Source in Studio (place 102328261836626).
-- ===== original Source starts below =====
-- LevelGui: โชว์เลเวลปัจจุบัน + แถบความคืบหน้า XP ค้างอยู่บนหน้าจอตลอดเวลา

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local levelUpdate = remoteEvents:WaitForChild("LevelUpdate")

local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LANG = Localization.GetLanguage(player)

local LEVEL_UP_SOUND_ID = "rbxassetid://371274037"
local levelUpSound = Instance.new("Sound")
levelUpSound.Name = "LevelUpSound"
levelUpSound.SoundId = LEVEL_UP_SOUND_ID
levelUpSound.Volume = 0.7
levelUpSound.SoundGroup = SoundService:FindFirstChild("EffectSounds") -- ปรับ/ปิดได้ตามสไลเดอร์เสียงเอฟเฟกต์
levelUpSound.Parent = SoundService

local lastKnownLevel = nil -- ยังไม่รู้เลเวลตอนนี้ ใช้กันไม่ให้เล่นเสียงตอนโหลดครั้งแรกตอนเข้าเกม

local COLOR_CREAM = Color3.fromRGB(255, 250, 230)
local COLOR_BROWN = Color3.fromRGB(140, 100, 65)
local COLOR_TEXT_DARK = Color3.fromRGB(60, 45, 30)
local COLOR_XP_FILL = Color3.fromRGB(120, 200, 255)

-- แถวเลเวลอยู่ในกล่อง StatusPanel เดียวกับเหรียญ (CurrencyGui สร้างกล่องไว้ให้ ไม่มี ScreenGui ของตัวเองแล้ว)
local panel = playerGui:WaitForChild("CurrencyGui"):WaitForChild("StatusPanel")

local widget = Instance.new("Frame")
widget.Name = "LevelRow"
widget.LayoutOrder = 3
widget.Size = UDim2.new(1, 0, 0, 30)
widget.BackgroundTransparency = 1
widget.Parent = panel

local levelLabel = Instance.new("TextLabel")
levelLabel.Size = UDim2.new(1, 0, 0, 18)
levelLabel.BackgroundTransparency = 1
levelLabel.Text = LANG == "th" and "กำลังโหลดเลเวล..." or "Loading level..."
levelLabel.TextColor3 = COLOR_TEXT_DARK
levelLabel.TextXAlignment = Enum.TextXAlignment.Left
levelLabel.TextScaled = true
levelLabel.Font = Enum.Font.GothamBold
levelLabel.Parent = widget
local levelLabelSizeConstraint = Instance.new("UITextSizeConstraint")
levelLabelSizeConstraint.MaxTextSize = 15
levelLabelSizeConstraint.Parent = levelLabel

local xpBarBg = Instance.new("Frame")
xpBarBg.Size = UDim2.new(1, 0, 0, 8)
xpBarBg.Position = UDim2.new(0, 0, 0, 22)
xpBarBg.BackgroundColor3 = Color3.fromRGB(225, 210, 185)
xpBarBg.Parent = widget
xpBarBg.Visible = false
Instance.new("UICorner", xpBarBg).CornerRadius = UDim.new(1, 0)

local xpBarFill = Instance.new("Frame")
xpBarFill.Size = UDim2.new(0, 0, 1, 0)
xpBarFill.BackgroundColor3 = COLOR_XP_FILL
xpBarFill.BorderSizePixel = 0
xpBarFill.Parent = xpBarBg
Instance.new("UICorner", xpBarFill).CornerRadius = UDim.new(1, 0)

local function showLevel(level, xp, xpNeeded)
	if lastKnownLevel and level > lastKnownLevel then
		levelUpSound:Play()
	end
	lastKnownLevel = level

	levelLabel.Text = Localization.F("Level_Label", LANG, level)
	xpBarBg.Visible = true
	local ratio = (xpNeeded > 0) and math.clamp(xp / xpNeeded, 0, 1) or 0
	xpBarFill.Size = UDim2.new(ratio, 0, 1, 0)
end

levelUpdate.OnClientEvent:Connect(showLevel)

-- อีเวนต์อาจถูกส่งมาก่อน LocalScript ต่อ listener: เช็ก snapshot หลังเชื่อมต่อด้วย
local function syncLoadedLevel()
	if player:GetAttribute("LevelDataLoaded") ~= true then return end
	local leaderstats = player:FindFirstChild("leaderstats")
	local levelValue = leaderstats and leaderstats:FindFirstChild("เลเวล")
	if not levelValue then return end
	local level = levelValue.Value
	showLevel(level, player:GetAttribute("LevelXP") or 0, player:GetAttribute("LevelXPNeeded") or level * 100) -- เซิร์ฟเวอร์ส่งค่าจริง (Lv2000+ ใช้สูตรใหม่)
end
player:GetAttributeChangedSignal("LevelDataLoaded"):Connect(syncLoadedLevel)
syncLoadedLevel()
