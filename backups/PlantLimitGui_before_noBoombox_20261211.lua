-- BACKUP of game.StarterPlayer.StarterPlayerScripts.PlantLimitGui (LocalScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: paste everything below this header into its Source
-- PlantLimitGui: โชว์จำนวนต้นที่ปลูกอยู่ตอนนี้ / โควต้าสูงสุด + ปุ่ม 🛒 ร้านค้าด่วน (มีสินค้าเพิ่มโควต้าปลูกด้วย Robux)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TextService = game:GetService("TextService")

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local plantLimitUpdate = remoteEvents:WaitForChild("PlantLimitUpdate")
local promptPlantBoost = remoteEvents:WaitForChild("PromptPlantBoost")

local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LANG = Localization.GetLanguage(player)
local tr = Localization.Tr()

local COLOR_CREAM = Color3.fromRGB(255, 250, 230)
local COLOR_BROWN = Color3.fromRGB(140, 100, 65)
local COLOR_TEXT_DARK = Color3.fromRGB(60, 45, 30)
local COLOR_FULL = Color3.fromRGB(215, 120, 90)
local COLOR_ROBUX_GREEN = Color3.fromRGB(0, 176, 111)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PlantLimitGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 8 -- หน้าต่างใหญ่กลางจอ อยู่เหนือ HUD (กล่องเงิน/แผงสัตว์ = 2) ต่ำกว่าหน้าต่างแพ็กสุลต่าน (9)
-- พิกัด y เริ่มจากขอบบนของพื้นที่ปลอดภัยของอุปกรณ์ (ไม่ใช่ใต้แถบ Roblox) เพื่อวางให้กึ่งกลางเสมอกับปุ่มเมนู/ไมค์ของ Roblox
-- ปุ่มแถบบนของ Roblox สูง 44 เว้นจากขอบบน 12 => กึ่งกลางที่ y=34 คงที่ทุกอุปกรณ์
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Parent = playerGui

-- ปุ่มวงกลม 🛒 ขวาสุดของแถวปุ่มมุมขวาบน (แทนปุ่มยาว "ซื้อเพิ่มโควต้าปลูก" เดิมที่กว้าง 190)
-- เรียงจากขวา: ร้านค้าด่วน -16, กระเป๋า -68, สัตว์เลี้ยง -120, บริจาค -172 (กว้าง 44 เว้น 8)
-- ถ้าเปลี่ยนขนาด/ตำแหน่งปุ่มนี้ ต้องเลื่อนปุ่มใน FullInventoryGui / PetHelperToggleButton / DonationGui ตาม
local openButton = Instance.new("TextButton")
openButton.Name = "OpenQuickShopButton"
openButton.Size = UDim2.new(0, 44, 0, 44)
openButton.AnchorPoint = Vector2.new(1, 0.5)
openButton.Position = UDim2.new(1, -16, 0, 34)
openButton.BackgroundColor3 = COLOR_CREAM
openButton.Text = "🛒"
openButton.TextSize = 24
openButton.Font = Enum.Font.GothamBold
openButton.Selectable = false
openButton.Parent = screenGui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(1, 0)
local openStroke = Instance.new("UIStroke")
openStroke.Color = COLOR_BROWN
openStroke.Thickness = 2
openStroke.Parent = openButton

-- แผงร้านค้าด่วน เปิดใต้แถวปุ่ม ชิดขวา (ตำแหน่งเดียวกับเมนูสัตว์เลี้ยง/บริจาค เปิดทีละอัน)
local panel = Instance.new("Frame")
panel.Name = "QuickShopPanel"
-- หน้าต่างใหญ่กลางจอ (ใต้แถวปุ่มด้านบน) การ์ดเรียง 2 คอลัมน์ ขยาย/ย่อตามจอด้วย UIScale ดู fitPanel
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.5, 30)
panel.Size = UDim2.new(0, 720, 0, 400)
panel.BackgroundColor3 = COLOR_CREAM
panel.Visible = false
-- จอย: การเลือกวนอยู่ในแผง ไม่หลุดไปปุ่มอื่นบนจอ
panel.SelectionGroup = true
panel.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
panel.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
panel.Parent = screenGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLOR_BROWN
panelStroke.Thickness = 2
panelStroke.Parent = panel

local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop = UDim.new(0, 8)
panelPadding.PaddingBottom = UDim.new(0, 12)
panelPadding.PaddingLeft = UDim.new(0, 12)
panelPadding.PaddingRight = UDim.new(0, 12)
panelPadding.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.Padding = UDim.new(0, 8)
panelLayout.Parent = panel

local header = Instance.new("Frame")
header.Name = "Header"
header.LayoutOrder = 0 -- (การ์ดแพ็กสุลต่าน = 1 อยู่ใต้หัวข้อ)
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundTransparency = 1
header.Parent = panel

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -350, 1, 0) -- เว้นที่ให้แท็บ (300) + ปุ่มปิด
titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
titleLabel.BackgroundTransparency = 1
titleLabel.Text = Localization.T("QuickShop_Title", LANG)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 22
titleLabel.TextColor3 = COLOR_TEXT_DARK
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, 0, 0.5, 0)
closeButton.Size = UDim2.new(0, 36, 0, 36)
closeButton.BackgroundColor3 = Color3.fromRGB(215, 95, 85)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.Selectable = true
closeButton.Name = "Close"
closeButton.Parent = header
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(1, 0)

-- แผงเมนูอื่นที่เปิดตำแหน่งเดียวกัน (มุมขวาบน ใต้แถวปุ่ม) เปิดอันหนึ่งแล้วปิดอีกอันกันซ้อน
local OTHER_PANELS = {
	{ gui = "PetMenuGui", frame = "PetMenuFrame" },
	{ gui = "DonationGui", frame = "DonationPanel" },
}

local function setPanelOpen(isOpen)
	panel.Visible = isOpen
	if not isOpen then return end
	for _, other in ipairs(OTHER_PANELS) do
		local gui = playerGui:FindFirstChild(other.gui)
		local frame = gui and gui:FindFirstChild(other.frame)
		if frame then frame.Visible = false end
	end
end

openButton.Activated:Connect(function() setPanelOpen(not panel.Visible) end)
closeButton.Activated:Connect(function() setPanelOpen(false) end)

for _, other in ipairs(OTHER_PANELS) do
	task.spawn(function()
		local gui = playerGui:WaitForChild(other.gui, 15)
		local frame = gui and gui:WaitForChild(other.frame, 15)
		if not frame then return end
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible then panel.Visible = false end
		end)
	end)
end

-- ข้อมูลต้นกล้า (🌱 ปลูกอยู่/สูงสุด) ย้ายไปอยู่ขวาของแถวบนในกล่องสถานะ (StatusPanel ของ CurrencyGui)
-- ซ้ายเป็นเหรียญ ขวาเป็นต้นกล้า วิดเจ็ตนี้เหลือแค่ปุ่มซื้อโควต้า
-- สร้างใน task.spawn เพราะต้องรอกล่องสถานะ กันปุ่มซื้อไม่โผล่ถ้ากล่องนั้นมาช้า/ไม่มา
local countLabel
local lastCount, lastLimit

local function renderCount()
	if not countLabel or not lastCount then return end
	countLabel.Text = ("%d / %d"):format(lastCount, lastLimit)
	countLabel.TextColor3 = (lastCount >= lastLimit) and COLOR_FULL or COLOR_TEXT_DARK
end

task.spawn(function()
	local topRow = playerGui:WaitForChild("CurrencyGui"):WaitForChild("StatusPanel"):WaitForChild("TopRow")

	local plantRow = Instance.new("Frame")
	plantRow.Name = "PlantRow"
	plantRow.LayoutOrder = 2
	plantRow.Size = UDim2.new(0, 0, 1, 0)
	plantRow.AutomaticSize = Enum.AutomaticSize.X
	plantRow.BackgroundTransparency = 1
	plantRow.Parent = topRow

	local plantLayout = Instance.new("UIListLayout")
	plantLayout.FillDirection = Enum.FillDirection.Horizontal
	plantLayout.Padding = UDim.new(0, 4)
	plantLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	plantLayout.SortOrder = Enum.SortOrder.LayoutOrder
	plantLayout.Parent = plantRow

	local plantIcon = Instance.new("TextLabel")
	plantIcon.LayoutOrder = 1
	plantIcon.Size = UDim2.new(0, 22, 0, 22)
	plantIcon.BackgroundTransparency = 1
	plantIcon.Text = "🌱"
	plantIcon.TextScaled = true
	plantIcon.Parent = plantRow

	local label = Instance.new("TextLabel")
	label.LayoutOrder = 2
	label.Size = UDim2.new(0, 0, 0, 22)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.BackgroundTransparency = 1
	label.Text = "…"
	label.TextColor3 = COLOR_TEXT_DARK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextSize = 17
	label.Font = Enum.Font.GothamBold
	label.Parent = plantRow

	countLabel = label
	renderCount() -- เผื่อเซิร์ฟเวอร์ส่งตัวเลขมาก่อนที่แถวนี้จะสร้างเสร็จ
end)

local BOOST_ICON_ID = "rbxassetid://106940101667844" -- ไอคอน Game Pass "เพิ่มโควต้าปลูก +5" ที่อัปโหลดไว้

local ROBUX_ICON = "rbxasset://textures/ui/common/robux.png"
local boostAmount = promptPlantBoost:GetAttribute("BoostAmount") or 5

-- การ์ดสินค้า "เพิ่มโควต้าปลูก" (ย้ายมาจากปุ่มยาวเดิมมุมขวาบน)
local boostCard = Instance.new("Frame")
boostCard.Name = "BoostCard"
boostCard.LayoutOrder = 2
boostCard.Size = UDim2.new(1, 0, 0, 96)
boostCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
boostCard.Parent = panel
Instance.new("UICorner", boostCard).CornerRadius = UDim.new(0, 10)
local boostCardStroke = Instance.new("UIStroke")
boostCardStroke.Color = Color3.fromRGB(230, 220, 195)
boostCardStroke.Thickness = 2
boostCardStroke.Parent = boostCard

local boostIcon = Instance.new("ImageLabel")
boostIcon.Size = UDim2.new(0, 56, 0, 56)
boostIcon.Position = UDim2.new(0, 8, 0.5, -28)
boostIcon.BackgroundTransparency = 1
boostIcon.Image = BOOST_ICON_ID
boostIcon.Parent = boostCard
Instance.new("UICorner", boostIcon).CornerRadius = UDim.new(0, 8)

local boostName = Instance.new("TextLabel")
boostName.Size = UDim2.new(1, -170, 0, 22)
boostName.Position = UDim2.new(0, 72, 0, 10)
boostName.BackgroundTransparency = 1
boostName.Text = Localization.F("QuickShop_BoostName", LANG, boostAmount)
boostName.Font = Enum.Font.GothamBold
boostName.TextSize = 15
boostName.TextColor3 = COLOR_TEXT_DARK
boostName.TextXAlignment = Enum.TextXAlignment.Left
boostName.TextTruncate = Enum.TextTruncate.AtEnd
boostName.Parent = boostCard

local boostDesc = Instance.new("TextLabel")
boostDesc.Size = UDim2.new(1, -170, 0, 28)
boostDesc.Position = UDim2.new(0, 72, 0, 34)
boostDesc.BackgroundTransparency = 1
boostDesc.Text = ""
boostDesc.Font = Enum.Font.Gotham
boostDesc.TextSize = 12
boostDesc.TextColor3 = Color3.fromRGB(110, 90, 70)
boostDesc.TextWrapped = true
boostDesc.TextXAlignment = Enum.TextXAlignment.Left
boostDesc.TextYAlignment = Enum.TextYAlignment.Top
boostDesc.Parent = boostCard

local function renderBoostDesc()
	boostDesc.Text = Localization.F("QuickShop_BoostDesc", LANG, boostAmount, lastLimit or 0)
end
renderBoostDesc()

-- ปุ่มซื้อ แสดงราคา Robux จริงจาก Creator Dashboard
local buyButton = Instance.new("TextButton")
buyButton.Name = "BuyBoostButton"
buyButton.AnchorPoint = Vector2.new(1, 0)
buyButton.Position = UDim2.new(1, -10, 0, 6)
buyButton.Size = UDim2.new(0, 84, 0, 36)
buyButton.BackgroundColor3 = COLOR_ROBUX_GREEN
buyButton.Text = ""
buyButton.Selectable = true -- จอยเลือกได้ (การ์ดอื่นลอกปุ่มนี้ไปใช้ จึงเลือกได้ทุกใบ)
buyButton.Parent = boostCard
Instance.new("UICorner", buyButton).CornerRadius = UDim.new(0, 10)

local buyContent = Instance.new("Frame")
buyContent.AnchorPoint = Vector2.new(0.5, 0.5)
buyContent.Position = UDim2.new(0.5, 0, 0.5, 0)
buyContent.Size = UDim2.new(0, 0, 0, 22)
buyContent.AutomaticSize = Enum.AutomaticSize.X
buyContent.BackgroundTransparency = 1
buyContent.Parent = buyButton
local buyContentLayout = Instance.new("UIListLayout")
buyContentLayout.FillDirection = Enum.FillDirection.Horizontal
buyContentLayout.VerticalAlignment = Enum.VerticalAlignment.Center
buyContentLayout.Padding = UDim.new(0, 4)
buyContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
buyContentLayout.Parent = buyContent

local buyIcon = Instance.new("ImageLabel")
buyIcon.LayoutOrder = 1
buyIcon.Size = UDim2.new(0, 18, 0, 18)
buyIcon.BackgroundTransparency = 1
buyIcon.Image = ROBUX_ICON
buyIcon.Parent = buyContent

local buyPrice = Instance.new("TextLabel")
buyPrice.LayoutOrder = 2
buyPrice.Size = UDim2.new(0, 0, 1, 0)
buyPrice.AutomaticSize = Enum.AutomaticSize.X
buyPrice.BackgroundTransparency = 1
buyPrice.Text = "…"
buyPrice.Font = Enum.Font.GothamBold
buyPrice.TextSize = 18
buyPrice.TextColor3 = Color3.fromRGB(255, 255, 255)
buyPrice.Parent = buyContent

task.spawn(function()
	local productId = promptPlantBoost:GetAttribute("ProductId")
	if not productId then return end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(productId, Enum.InfoType.Product)
	end)
	if ok and info and info.PriceInRobux then
		buyPrice.Text = tostring(info.PriceInRobux)
	end
end)

buyButton.Activated:Connect(function()
	promptPlantBoost:FireServer()
end)

-- ซื้อด้วยเหรียญได้สูงสุด 3 ครั้ง ราคา 200,000 / 300,000 / 350,000
local COIN_BOOST_PRICES = { 200000, 300000, 350000 }
local coinBoostCount = 0
local coinBoostDataReady = false
local coinButton = Instance.new("TextButton")
coinButton.Name = "BuyBoostWithCoinsButton"
coinButton.AnchorPoint = Vector2.new(1, 0)
coinButton.Position = UDim2.new(1, -46, 1, -34) -- ชิดซ้ายปุ่มของขวัญ เว้นช่อง 6 px
coinButton.Size = UDim2.new(0, 56, 0, 28)
coinButton.BackgroundColor3 = Color3.fromRGB(72, 159, 94)
coinButton.TextColor3 = Color3.new(1, 1, 1)
coinButton.Font = Enum.Font.GothamBold
coinButton.TextSize = 12
coinButton.Selectable = true
coinButton.Parent = boostCard
Instance.new("UICorner", coinButton).CornerRadius = UDim.new(0, 7)

local function formatCoinPrice(value)
	local formatted = tostring(value):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local function fitCoinButtonToText()
	local bounds = TextService:GetTextSize(coinButton.Text, coinButton.TextSize, coinButton.Font, Vector2.new(240, 28))
	coinButton.Size = UDim2.new(0, math.ceil(bounds.X) + 18, 0, 28)
end

local coinFeedbackToken = 0
local function renderCoinBoostButton(status)
	coinBoostCount = math.max(0, math.floor(tonumber(coinBoostCount) or 0))
	if not coinBoostDataReady then
		coinButton.Visible = true
		coinButton.Text = tr("กำลังโหลดข้อมูล...", "Loading...")
		fitCoinButtonToText()
		coinButton.BackgroundColor3 = Color3.fromRGB(145, 145, 145)
		return
	end
	if coinBoostCount >= #COIN_BOOST_PRICES or status == "max" then
		coinButton.Visible = false
		return
	end
	coinButton.Visible = true

	local messages = {
		not_enough = { "เหรียญไม่พอ", "Not enough coins" },
		coins_loading = { "กำลังโหลดเหรียญ", "Loading coins" },
		coins_unavailable = { "ไม่พบข้อมูลเหรียญ", "Coins unavailable" },
		data_unavailable = { "โหลดข้อมูลไม่สำเร็จ", "Could not load data" },
		save_failed = { "บันทึกไม่สำเร็จ ลองอีกครั้ง", "Save failed; try again" },
		bought = { "ซื้อโควต้า +5 แล้ว!", "Quota +5 purchased!" },
	}
	local message = status and messages[status]
	if message then
		coinButton.Text = tr(message[1], message[2])
		fitCoinButtonToText()
		coinButton.BackgroundColor3 = status == "bought" and Color3.fromRGB(72, 159, 94) or Color3.fromRGB(190, 116, 65)
		coinFeedbackToken += 1
		local myToken = coinFeedbackToken
		task.delay(2.5, function()
			if coinButton.Parent and coinFeedbackToken == myToken then renderCoinBoostButton() end
		end)
		return
	end

	local price = COIN_BOOST_PRICES[coinBoostCount + 1]
	coinButton.Text = "💰 " .. formatCoinPrice(price)
	fitCoinButtonToText()
	coinButton.BackgroundColor3 = Color3.fromRGB(72, 159, 94)
end
renderCoinBoostButton()

coinButton.Activated:Connect(function()
	if not coinBoostDataReady or coinBoostCount >= #COIN_BOOST_PRICES then
		renderCoinBoostButton(coinBoostCount >= #COIN_BOOST_PRICES and "max" or nil)
		return
	end
	promptPlantBoost:FireServer("coins")
end)

-- ============ การ์ด "หุ่นทองคำนำโชค x100" (Robux) ============
-- ค่าโชค/รัศมี/เวลา/Product ID อยู่ใน ReplicatedStorage.LuckConfig ส่วนการให้ของหลังซื้ออยู่ใน ProcessReceipt ของ PlantingSystem
-- แสดงโอกาสคุณภาพต้นไว้บนการ์ด เพราะเป็นของเงินจริงที่ผลเป็นการสุ่ม
local LuckConfig = require(ReplicatedStorage:WaitForChild("LuckConfig"))
local ItemPreview = require(ReplicatedStorage:WaitForChild("ItemPreview"))
local x100Tier = LuckConfig.BoosterTiers.x100

local luckCard = Instance.new("Frame")
luckCard.Name = "LuckBoosterCard"
luckCard.LayoutOrder = 3
luckCard.Size = UDim2.new(1, 0, 0, 92)
luckCard.BackgroundColor3 = Color3.fromRGB(255, 240, 250)
luckCard.Parent = panel
Instance.new("UICorner", luckCard).CornerRadius = UDim.new(0, 10)
local luckCardStroke = Instance.new("UIStroke")
luckCardStroke.Color = x100Tier.AuraColor or Color3.fromRGB(255, 110, 220)
luckCardStroke.Thickness = 2
luckCardStroke.Parent = luckCard

local luckIconBox = Instance.new("Frame")
luckIconBox.Size = UDim2.new(0, 56, 0, 56)
luckIconBox.Position = UDim2.new(0, 8, 0, 8)
luckIconBox.BackgroundColor3 = Color3.fromRGB(255, 225, 245)
luckIconBox.Parent = luckCard
Instance.new("UICorner", luckIconBox).CornerRadius = UDim.new(0, 8)
-- รอโมเดลหุ่นโคลเวอร์จากเซิร์ฟเวอร์ก่อน (BoosterPlacementSystem สำเนามาให้ตอนเกมเริ่ม) มาไม่ทันค่อยใช้ไอคอน 🍀
task.spawn(function()
	local previewFolder = ReplicatedStorage:WaitForChild("ItemPreviewModels", 15)
	if previewFolder then previewFolder:WaitForChild(x100Tier.PreviewName, 15) end
	if not ItemPreview.Create(luckIconBox, x100Tier.PreviewName) then
		local fallbackIcon = Instance.new("TextLabel")
		fallbackIcon.Size = UDim2.new(1, 0, 1, 0)
		fallbackIcon.BackgroundTransparency = 1
		fallbackIcon.Text = "🍀"
		fallbackIcon.TextScaled = true
		fallbackIcon.Parent = luckIconBox
	end
end)

local luckName = Instance.new("TextLabel")
luckName.Size = UDim2.new(1, -170, 0, 20)
luckName.Position = UDim2.new(0, 72, 0, 8)
luckName.BackgroundTransparency = 1
luckName.Text = Localization.T("Item_BoosterX100", LANG)
luckName.Font = Enum.Font.GothamBold
luckName.TextSize = 15
luckName.TextColor3 = COLOR_TEXT_DARK
luckName.TextXAlignment = Enum.TextXAlignment.Left
luckName.TextTruncate = Enum.TextTruncate.AtEnd
luckName.Parent = luckCard

local luckDesc = Instance.new("TextLabel")
luckDesc.Size = UDim2.new(1, -170, 0, 32)
luckDesc.Position = UDim2.new(0, 72, 0, 30)
luckDesc.BackgroundTransparency = 1
luckDesc.Text = Localization.F("QuickShop_LuckDesc", LANG, x100Tier.Luck, x100Tier.Radius, math.floor(x100Tier.Lifetime / 60))
luckDesc.Font = Enum.Font.Gotham
luckDesc.TextSize = 12
luckDesc.TextColor3 = Color3.fromRGB(110, 90, 70)
luckDesc.TextWrapped = true
luckDesc.TextXAlignment = Enum.TextXAlignment.Left
luckDesc.TextYAlignment = Enum.TextYAlignment.Top
luckDesc.Parent = luckCard

-- โอกาสคุณภาพต้นที่ x100 (คำนวณจากสูตรเดียวกับที่เซิร์ฟเวอร์สุ่มจริง)
local chances = LuckConfig.GetChances(x100Tier.Luck)
local function pct(i) return math.floor(chances[i] * 100 + 0.5) end
local luckOdds = Instance.new("TextLabel")
luckOdds.Size = UDim2.new(1, -16, 0, 18)
luckOdds.Position = UDim2.new(0, 8, 1, -22)
luckOdds.BackgroundTransparency = 1
luckOdds.Text = Localization.F("QuickShop_LuckOdds", LANG, pct(5), pct(4), pct(3), pct(2), pct(1))
luckOdds.Font = Enum.Font.Gotham
luckOdds.TextSize = 11
luckOdds.TextColor3 = Color3.fromRGB(140, 100, 130)
luckOdds.TextXAlignment = Enum.TextXAlignment.Left
luckOdds.TextScaled = false
luckOdds.TextTruncate = Enum.TextTruncate.AtEnd
luckOdds.Parent = luckCard

local luckBuyButton = buyButton:Clone() -- ปุ่มเขียวไอคอน Robux แบบเดียวกับการ์ดโควต้าปลูก
luckBuyButton.Name = "BuyLuckBoosterButton"
luckBuyButton.AnchorPoint = Vector2.new(1, 0)
luckBuyButton.Position = UDim2.new(1, -10, 0, 14)
luckBuyButton.Parent = luckCard
local luckPrice = luckBuyButton:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("TextLabel")
luckPrice.Text = "…"

task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(x100Tier.ProductId, Enum.InfoType.Product)
	end)
	if ok and info and info.PriceInRobux then
		luckPrice.Text = tostring(info.PriceInRobux)
	end
end)

luckBuyButton.Activated:Connect(function()
	local PRP = require(game:GetService("ReplicatedStorage"):WaitForChild("PaidRandomPolicy")) -- PolicyService (2026-12-09)
	if PRP.IsRestricted(player) then luckDesc.Text = PRP.Message(player) return end
	MarketplaceService:PromptProductPurchase(player, x100Tier.ProductId)
end)

-- ============ การ์ด "ชามอาหารอัตโนมัติ" (Game Pass) ============
-- ระบบจริงอยู่ที่ AutoFeeder (เซิร์ฟเวอร์) + AutoFeederGui (หน้าต่างชาม) การ์ดนี้แค่ให้คนที่ยังไม่มีเห็นและกดซื้อได้
-- มีแล้ว: ปุ่มเป็น "มีแล้ว ✓" กดแล้วเปิดหน้าต่างจัดการชาม
local AutoFeederConfig = require(ReplicatedStorage:WaitForChild("AutoFeederConfig"))

local feederCard = Instance.new("Frame")
feederCard.Name = "AutoFeederCard"
feederCard.LayoutOrder = 4
feederCard.Size = UDim2.new(1, 0, 0, 84)
feederCard.BackgroundColor3 = Color3.fromRGB(255, 244, 248)
feederCard.Parent = panel
Instance.new("UICorner", feederCard).CornerRadius = UDim.new(0, 10)
local feederCardStroke = Instance.new("UIStroke")
feederCardStroke.Color = Color3.fromRGB(235, 150, 185)
feederCardStroke.Thickness = 2
feederCardStroke.Parent = feederCard

local feederIconBox = Instance.new("Frame")
feederIconBox.Size = UDim2.new(0, 56, 0, 56)
feederIconBox.Position = UDim2.new(0, 8, 0.5, -28)
feederIconBox.BackgroundColor3 = Color3.fromRGB(255, 225, 238)
feederIconBox.Parent = feederCard
Instance.new("UICorner", feederIconBox).CornerRadius = UDim.new(0, 8)
local feederIcon = Instance.new("TextLabel")
feederIcon.Size = UDim2.new(1, 0, 1, 0)
feederIcon.BackgroundTransparency = 1
feederIcon.Text = "🥣"
feederIcon.TextScaled = true
feederIcon.Parent = feederIconBox

local feederName = Instance.new("TextLabel")
feederName.Size = UDim2.new(1, -170, 0, 20)
feederName.Position = UDim2.new(0, 72, 0, 8)
feederName.BackgroundTransparency = 1
feederName.Text = tr("ชามอาหารอัตโนมัติ", "Auto Feeder Bowl")
feederName.Font = Enum.Font.GothamBold
feederName.TextSize = 15
feederName.TextColor3 = COLOR_TEXT_DARK
feederName.TextXAlignment = Enum.TextXAlignment.Left
feederName.TextTruncate = Enum.TextTruncate.AtEnd
feederName.Parent = feederCard

local feederDesc = Instance.new("TextLabel")
feederDesc.Size = UDim2.new(1, -170, 0, 46)
feederDesc.Position = UDim2.new(0, 72, 0, 30)
feederDesc.BackgroundTransparency = 1
feederDesc.Text = tr("สัตว์เลี้ยงกินอาหารเองเมื่อหิว ใช้ได้ทุกที่ แม่เปิดเกมทิ้งไว้ · ซื้อครั้งเดียวใช้ตลอด", "Pets eat automatically when hungry. Works anywhere, even when idle · Buy once, keep forever")
feederDesc.Font = Enum.Font.Gotham
feederDesc.TextSize = 12
feederDesc.TextColor3 = Color3.fromRGB(110, 90, 70)
feederDesc.TextWrapped = true
feederDesc.TextXAlignment = Enum.TextXAlignment.Left
feederDesc.TextYAlignment = Enum.TextYAlignment.Top
feederDesc.Parent = feederCard

local feederBuyButton = buyButton:Clone() -- ปุ่มเขียวไอคอน Robux แบบเดียวกับการ์ดอื่น
feederBuyButton.Name = "BuyAutoFeederButton"
feederBuyButton.AnchorPoint = Vector2.new(1, 0.5)
feederBuyButton.Position = UDim2.new(1, -10, 0.5, 0)
feederBuyButton.Parent = feederCard
local feederBuyContent = feederBuyButton:FindFirstChildWhichIsA("Frame")
local feederPrice = feederBuyContent:FindFirstChildWhichIsA("TextLabel")
local feederRobuxIcon = feederBuyContent:FindFirstChildWhichIsA("ImageLabel")
feederPrice.Text = "…"
local feederPriceText = "…"

local function renderFeederCard()
	local owned = player:GetAttribute("HasAutoFeeder") == true
	feederRobuxIcon.Visible = not owned
	feederPrice.Text = owned and tr("มีแล้ว ✓", "Owned ✓") or feederPriceText
	feederPrice.TextSize = owned and 14 or 18
	feederBuyButton.BackgroundColor3 = owned and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
end
player:GetAttributeChangedSignal("HasAutoFeeder"):Connect(renderFeederCard)
renderFeederCard()

task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(AutoFeederConfig.GAMEPASS_ID, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux then
		feederPriceText = tostring(info.PriceInRobux)
		renderFeederCard()
	end
end)

feederBuyButton.Activated:Connect(function()
	if player:GetAttribute("HasAutoFeeder") then
		-- มีแล้ว: เปิดหน้าต่างจัดการชาม
		local g = playerGui:FindFirstChild("AutoFeederGui")
		local open = g and g:FindFirstChild("OpenAutoFeeder")
		if open then
			setPanelOpen(false)
			open:Fire()
		end
	else
		MarketplaceService:PromptGamePassPurchase(player, AutoFeederConfig.GAMEPASS_ID)
	end
end)

-- ============ การ์ด "ช่องสัตว์ +1" (Game Pass) ============
-- ระบบจริงอยู่ที่ PetManager (Attribute "PetSlots") การ์ดนี้ให้คนที่ยังไม่มีเห็นและกดซื้อได้ (ทำจากการ์ดชามอาหารแบบเดียวกัน)
local PetSlotConfig = require(ReplicatedStorage:WaitForChild("PetSlotConfig"))
local slotCard = feederCard:Clone()
slotCard.Name = "PetSlotCard"
slotCard.LayoutOrder = 5
slotCard.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
slotCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(150, 170, 235)
slotCard.Parent = panel
local slotIconBox = slotCard:FindFirstChildWhichIsA("Frame")
slotIconBox.BackgroundColor3 = Color3.fromRGB(225, 232, 255)
slotIconBox:FindFirstChildWhichIsA("TextLabel").Text = "🐾"
local slotTexts = {}
for _, c in ipairs(slotCard:GetChildren()) do if c:IsA("TextLabel") then table.insert(slotTexts, c) end end
table.sort(slotTexts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
slotTexts[1].Text = tr("ช่องสัตว์ +1", "Pet Slot +1")
slotTexts[2].Text = tr("พาสัตว์เลี้ยงออกมาพร้อมกัน 3 ตัว (ปกติ 2) ช่วยปลูก เก็บ ตกปลา และนำโชคพร้อมกัน · ซื้อครั้งเดียวใช้ตลอด", "Bring out 3 pets at once (default 2). They help plant, harvest, fish, and share luck together · Buy once, keep forever")
local slotBuyButton = slotCard:FindFirstChildWhichIsA("TextButton") or slotCard:FindFirstChild("BuyAutoFeederButton")
slotBuyButton.Name = "BuyPetSlotButton"
local slotBuyContent = slotBuyButton:FindFirstChildWhichIsA("Frame")
local slotPrice = slotBuyContent:FindFirstChildWhichIsA("TextLabel")
local slotRobuxIcon = slotBuyContent:FindFirstChildWhichIsA("ImageLabel")
local slotPriceText = "…"
local function ownsSlotPass()
	return (player:GetAttribute("PetSlots") or PetSlotConfig.BASE_SLOTS) > PetSlotConfig.BASE_SLOTS
end
local function renderSlotCard()
	local owned = ownsSlotPass()
	slotRobuxIcon.Visible = not owned
	slotPrice.Text = owned and tr("มีแล้ว ✓", "Owned ✓") or slotPriceText
	slotPrice.TextSize = owned and 14 or 18
	slotBuyButton.BackgroundColor3 = owned and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
end
player:GetAttributeChangedSignal("PetSlots"):Connect(renderSlotCard)
renderSlotCard()
task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(PetSlotConfig.GAMEPASS_ID, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux then
		slotPriceText = tostring(info.PriceInRobux)
		renderSlotCard()
	end
end)
slotBuyButton.Activated:Connect(function()
	if ownsSlotPass() then return end
	MarketplaceService:PromptGamePassPurchase(player, PetSlotConfig.GAMEPASS_ID)
end)

-- ปุ่มเล็ก 🎁 ใต้ปุ่มของการ์ดช่องสัตว์: ส่งช่องสัตว์ +1 ให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "petslot") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
if (PetSlotConfig.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
	slotBuyButton.AnchorPoint = Vector2.new(1, 0)
	slotBuyButton.Position = UDim2.new(1, -10, 0, 8)
	local slotGiftPill = Instance.new("TextButton")
	slotGiftPill.Name = "GiftPetSlotButton"
	slotGiftPill.AnchorPoint = Vector2.new(1, 0)
	slotGiftPill.Position = UDim2.new(1, -10, 0, 54)
	slotGiftPill.Size = UDim2.new(slotBuyButton.Size.X.Scale, slotBuyButton.Size.X.Offset, 0, 26)
	slotGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
	slotGiftPill.Text = "🎁"
	slotGiftPill.Font = Enum.Font.GothamBold
	slotGiftPill.TextSize = 22
	slotGiftPill.TextColor3 = Color3.new(1, 1, 1)
	slotGiftPill.AutoButtonColor = true
	slotGiftPill.Selectable = true
	slotGiftPill.Parent = slotCard
	Instance.new("UICorner", slotGiftPill).CornerRadius = UDim.new(0, 8)
	slotGiftPill.Activated:Connect(function()
		local g = playerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenPetSlotGift")
		if open then
			open:Fire()
		end
	end)
end

-- ============ การ์ด "แม่มดน้อย" (สัตว์พรีเมียม Developer Product) 2026-10-14 ============
-- ยังไม่มี = ปุ่มราคา · มีแล้ว = ปุ่มราคาเดิม (ซื้อ +1 เลเวล) · Lv.15 = "เลเวลเต็ม ✓" กดไม่ได้
-- กดซื้อ = RemoteEvents.PremiumPetBuy (เซิร์ฟเวอร์ PremiumPetService เช็กเลเวลแล้วเปิดหน้าซื้อ) ค่าตั้งอยู่ที่ ReplicatedStorage.PremiumPetConfig
do
	local PremiumPetConfig = require(ReplicatedStorage:WaitForChild("PremiumPetConfig"))
	local WITCH_ID = "LittleWitch"
	local witchCfg = PremiumPetConfig.Get(WITCH_ID)
	-- ปล่อยพร้อมเทศกาลฮาโลวีน: เทศกาลยังไม่เริ่ม = ไม่มีการ์ดในร้าน (เซิร์ฟเวอร์ก็ไม่รู้จักสัตว์ตัวนี้ ซื้อไม่ได้อยู่แล้ว)
	if witchCfg and PremiumPetConfig.IsReleased(WITCH_ID) then
		local witchCard = feederCard:Clone()
		witchCard.Name = "LittleWitchCard"
		witchCard.LayoutOrder = 2 -- แท็บสัตว์เลี้ยง ใบแรก
		witchCard.BackgroundColor3 = Color3.fromRGB(246, 236, 255)
		witchCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(170, 110, 235)
		witchCard.Parent = panel
		local iconBox = witchCard:FindFirstChildWhichIsA("Frame")
		iconBox.BackgroundColor3 = Color3.fromRGB(225, 205, 255)
		local iconText = iconBox:FindFirstChildWhichIsA("TextLabel")
		iconText.Text = "🔮"
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("PetPreviewModels", 30)
			local template = folder and folder:WaitForChild(WITCH_ID, 30)
			if not template then return end
			local vp = Instance.new("ViewportFrame")
			vp.Size = UDim2.new(1, 0, 1, 0)
			vp.BackgroundTransparency = 1
			vp.Ambient = Color3.fromRGB(230, 220, 240) -- สว่างกว่าการ์ดอื่น ชุดม่วงเข้มดูมืด
			vp.LightDirection = Vector3.new(-1, -1, -1)
			vp.Parent = iconBox
			local model = template:Clone()
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
				if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Highlight") then d:Destroy() end
			end
			model.Parent = vp
			local cf, size = model:GetBoundingBox()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			-- หน้าแม่มดหันไปทาง +Z ของโมเดล (ด้านหลัง pivot) → กล้องอยู่ฝั่ง +Z ให้เห็นหน้าตรง (ผู้ใช้ขอ 2026-10-19)
			local look = -model:GetPivot().LookVector
			cam.CFrame = CFrame.lookAt(cf.Position + look * (size.Magnitude / 2 / math.sin(math.rad(15)) * 0.55), cf.Position) -- ซูมใกล้กว่ามังกร (ไม้กวาดยาวทำให้ตัวเล็ก)
			cam.Parent = vp
			vp.CurrentCamera = cam
			iconText.Visible = false
		end)
		local texts = {}
		for _, c in ipairs(witchCard:GetChildren()) do if c:IsA("TextLabel") then table.insert(texts, c) end end
		table.sort(texts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
		texts[1].Text = tr("🔮 แม่มดน้อย · พรีเมียม", "🔮 Little Witch · Premium")
		texts[1].TextColor3 = Color3.fromRGB(120, 60, 190)
		local desc = texts[2]
		local button = witchCard:FindFirstChildWhichIsA("TextButton")
		button.Name = "BuyLittleWitchButton"
		local content = button:FindFirstChildWhichIsA("Frame")
		local priceLabel = content:FindFirstChildWhichIsA("TextLabel")
		local robuxIcon = content:FindFirstChildWhichIsA("ImageLabel")
		local priceText = "…"
		local function level()
			return player:GetAttribute("PetLevel_" .. WITCH_ID) -- nil = ยังไม่มี
		end
		local function render()
			local lv = level()
			local maxed = lv ~= nil and lv >= witchCfg.MaxLevel
			if lv == nil then
				desc.Text = tr("ขี่ไม้กวาดร่ายเวทปลูกผักให้ทีละ 2 ต้น · นำโชค x30 · ซื้อซ้ำ = +1 เลเวล (สูงสุด Lv.15) ทำงานเร็วขึ้นทุกเลเวล", "Rides a broom and casts magic to plant 2 crops at once · Luck x30 · Buy again = +1 level (max Lv.15), faster every level")
			elseif maxed then
				desc.Text = tr("มีแล้ว Lv." .. lv .. " (เต็ม) · ร่ายเวทปลูกผักทีละ 2 ต้น", "Owned Lv." .. lv .. " (max) · Plants 2 crops per cast")
			else
				desc.Text = tr("มีแล้ว Lv." .. lv .. "/" .. witchCfg.MaxLevel .. " · ซื้อเพิ่ม = +1 เลเวล ทำงานเร็วขึ้น", "Owned Lv." .. lv .. "/" .. witchCfg.MaxLevel .. " · Buy again = +1 level, works faster")
			end
			robuxIcon.Visible = not maxed
			priceLabel.Text = maxed and tr("เต็ม ✓", "Max ✓") or priceText
			priceLabel.TextSize = maxed and 14 or 18
			button.BackgroundColor3 = maxed and Color3.fromRGB(120, 190, 120) or (lv and Color3.fromRGB(150, 90, 220) or COLOR_ROBUX_GREEN)
		end
		player:GetAttributeChangedSignal("PetLevel_" .. WITCH_ID):Connect(render)
		render()
		task.spawn(function()
			if (witchCfg.ProductId or 0) <= 0 then return end
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(witchCfg.ProductId, Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				priceText = tostring(info.PriceInRobux)
				render()
			end
		end)
		button.Activated:Connect(function()
			local lv = level()
			if lv and lv >= witchCfg.MaxLevel then return end
			local ev = ReplicatedStorage:WaitForChild("RemoteEvents"):FindFirstChild("PremiumPetBuy")
			if ev then ev:FireServer(WITCH_ID) end
		end)
		-- ปุ่มเล็ก 🎁 ใต้ปุ่มราคา: ส่งแม่มดน้อยให้เพื่อน (VipGui ชนิด "witch") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio) 2026-10-15
		if (witchCfg.GiftProductId or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
			button.AnchorPoint = Vector2.new(1, 0)
			button.Position = UDim2.new(1, -10, 0, 8)
			local witchGiftPill = Instance.new("TextButton")
			witchGiftPill.Name = "GiftWitchButton"
			witchGiftPill.AnchorPoint = Vector2.new(1, 0)
			witchGiftPill.Position = UDim2.new(1, -10, 0, 54)
			witchGiftPill.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 26)
			witchGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
			witchGiftPill.Text = "🎁"
			witchGiftPill.Font = Enum.Font.GothamBold
			witchGiftPill.TextSize = 22
			witchGiftPill.TextColor3 = Color3.new(1, 1, 1)
			witchGiftPill.AutoButtonColor = true
			witchGiftPill.Selectable = true
			witchGiftPill.Parent = witchCard
			Instance.new("UICorner", witchGiftPill).CornerRadius = UDim.new(0, 8)
			witchGiftPill.Activated:Connect(function()
				local g = playerGui:FindFirstChild("VipGui")
				local open = g and g:FindFirstChild("OpenWitchGift")
				if open then open:Fire() end
			end)
		end
	end
end

-- ============ การ์ดสัตว์ระดับลับที่ขายในร้าน (จิ้งจอกเก้าหาง / ผีน้อยนักปักหุ่น Developer Product) 2026-11-04 ============
-- เพิ่มตัวใหม่: ใส่ใน SHOP_PETS + PET_TAB_CARDS + PremiumPetConfig (ShopOnly) + สคริปต์ของขวัญ + VipGui
-- ยังไม่มี = ปุ่มราคา · มีแล้ว = ซื้อ +1 เลเวล · Lv.15 = "เต็ม ✓" · กดซื้อ = RemoteEvents.PremiumPetBuy · ยังอัปเลเวลด้วยเศษในตู้สุ่มได้เหมือนเดิม
do
	local PremiumPetConfig = require(ReplicatedStorage:WaitForChild("PremiumPetConfig"))
	local SHOP_PETS = {
		{
			Id = "NineTailFox", Card = "NineTailFoxCard", Order = 4, Icon = "🦊",
			Bg = Color3.fromRGB(255, 244, 228), Stroke = Color3.fromRGB(240, 150, 50), IconBg = Color3.fromRGB(255, 225, 185),
			TitleColor = Color3.fromRGB(205, 100, 20), Accent = Color3.fromRGB(235, 140, 40),
			FaceSign = -1, -- หน้าหัน +Z ของโมเดล
			Title = { "🦊 จิ้งจอกเก้าหาง · ระดับลับ", "🦊 Nine-Tailed Fox · Secret" },
			Desc = { "เก็บเกี่ยวได้ผลผลิต x2 · นำโชค x30 · หิวช้าครึ่งหนึ่ง · ซื้อซ้ำ = +1 เลเวล (สูงสุด Lv.15)", "Harvest yield x2 · Luck x30 · Half hunger · Buy again = +1 level (max Lv.15)" },
			Perk = { "เก็บเกี่ยวได้ผลผลิต x2", "Harvest yield x2" },
			LevelUp = { "ซื้อเพิ่ม = +1 เลเวล ทำงานเร็วขึ้น", "Buy again = +1 level, works faster" },
			GiftButton = "GiftFoxButton", GiftEvent = "OpenFoxGift",
		},
		{
			Id = "ScarecrowGhost", Card = "ScarecrowGhostCard", Order = 5, Icon = "👻",
			Bg = Color3.fromRGB(240, 246, 255), Stroke = Color3.fromRGB(120, 160, 235), IconBg = Color3.fromRGB(215, 228, 255),
			TitleColor = Color3.fromRGB(70, 100, 190), Accent = Color3.fromRGB(95, 130, 225),
			FaceSign = -1, -- กล้องอยู่หลัง pivot ถึงเห็นหน้า (ค่า 1 เห็นด้านหลัง ผู้ใช้แจ้ง 2026-11-04)
			Title = { "👻 ผีน้อยนักปักหุ่น · ระดับลับ", "👻 Scarecrow Ghost · Secret" },
			Desc = { "ช่วยปักหุ่นดวงดีให้ · เก็บเกี่ยวในรัศมีหุ่นฟางได้ผลผลิต x1.5 · นำโชค x30 · ซื้อซ้ำ = +1 เลเวล (สูงสุด Lv.15)", "Plants lucky scarecrows for you · Yield x1.5 in straw radius · Luck x30 · Buy again = +1 level (max Lv.15)" },
			Perk = { "ผลผลิตในรัศมีหุ่นฟาง x1.8", "Straw-radius yield x1.8" },
			LevelUp = { "ซื้อเพิ่ม = +1 เลเวล ผลผลิตในรัศมีหุ่นฟางเพิ่มขึ้น", "Buy again = +1 level, more straw-radius yield" },
			GiftButton = "GiftGhostButton", GiftEvent = "OpenGhostGift",
		},
	}
	for _, pet in ipairs(SHOP_PETS) do
		local cfg = PremiumPetConfig.Get(pet.Id)
		if not cfg then continue end
		local card = feederCard:Clone()
		card.Name = pet.Card
		card.LayoutOrder = pet.Order -- แท็บสัตว์เลี้ยง ต่อจากลามะ
		card.BackgroundColor3 = pet.Bg
		card:FindFirstChildOfClass("UIStroke").Color = pet.Stroke
		card.Parent = panel
		local iconBox = card:FindFirstChildWhichIsA("Frame")
		iconBox.BackgroundColor3 = pet.IconBg
		local iconText = iconBox:FindFirstChildWhichIsA("TextLabel")
		iconText.Text = pet.Icon
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("PetPreviewModels", 30)
			local template = folder and folder:WaitForChild(pet.Id, 30)
			if not template then return end
			local vp = Instance.new("ViewportFrame")
			vp.Size = UDim2.new(1, 0, 1, 0)
			vp.BackgroundTransparency = 1
			vp.Ambient = Color3.fromRGB(215, 205, 200)
			vp.LightDirection = Vector3.new(-1, -1, -1)
			vp.Parent = iconBox
			local model = template:Clone()
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
				if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Highlight") then d:Destroy() end
			end
			model.Parent = vp
			local cf, size = model:GetBoundingBox()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			cam.CFrame = CFrame.lookAt(cf.Position + model:GetPivot().LookVector * pet.FaceSign * (size.Magnitude / 2 / math.sin(math.rad(15)) * 0.8), cf.Position)
			cam.Parent = vp
			vp.CurrentCamera = cam
			iconText.Visible = false
		end)
		local texts = {}
		for _, c in ipairs(card:GetChildren()) do if c:IsA("TextLabel") then table.insert(texts, c) end end
		table.sort(texts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
		texts[1].Text = tr(pet.Title[1], pet.Title[2])
		texts[1].TextColor3 = pet.TitleColor
		local desc = texts[2]
		local button = card:FindFirstChildWhichIsA("TextButton")
		button.Name = "Buy" .. pet.Id .. "Button"
		local content = button:FindFirstChildWhichIsA("Frame")
		local priceLabel = content:FindFirstChildWhichIsA("TextLabel")
		local robuxIcon = content:FindFirstChildWhichIsA("ImageLabel")
		local priceText = "…"
		local function level()
			return player:GetAttribute("PetLevel_" .. pet.Id) -- nil = ยังไม่มี
		end
		local function render()
			local lv = level()
			local maxed = lv ~= nil and lv >= cfg.MaxLevel
			if lv == nil then
				desc.Text = tr(pet.Desc[1], pet.Desc[2])
			elseif maxed then
				desc.Text = tr("มีแล้ว Lv." .. lv .. " (เต็ม) · " .. pet.Perk[1], "Owned Lv." .. lv .. " (max) · " .. pet.Perk[2])
			else
				desc.Text = tr("มีแล้ว Lv." .. lv .. "/" .. cfg.MaxLevel .. " · " .. pet.LevelUp[1], "Owned Lv." .. lv .. "/" .. cfg.MaxLevel .. " · " .. pet.LevelUp[2])
			end
			robuxIcon.Visible = not maxed
			priceLabel.Text = maxed and tr("เต็ม ✓", "Max ✓") or priceText
			priceLabel.TextSize = maxed and 14 or 18
			button.BackgroundColor3 = maxed and Color3.fromRGB(120, 190, 120) or (lv and pet.Accent or COLOR_ROBUX_GREEN)
		end
		player:GetAttributeChangedSignal("PetLevel_" .. pet.Id):Connect(render)
		render()
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(cfg.ProductId, Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				priceText = tostring(info.PriceInRobux)
				render()
			end
		end)
		button.Activated:Connect(function()
			local lv = level()
			if lv and lv >= cfg.MaxLevel then return end
			local ev = ReplicatedStorage:WaitForChild("RemoteEvents"):FindFirstChild("PremiumPetBuy")
			if ev then ev:FireServer(pet.Id) end
		end)
		-- ปุ่มเล็ก 🎁 ใต้ปุ่มราคา: ส่งจิ้งจอกให้เพื่อน (VipGui ชนิด "fox")
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -10, 0, 8)
		local giftPill = Instance.new("TextButton")
		giftPill.Name = pet.GiftButton
		giftPill.AnchorPoint = Vector2.new(1, 0)
		giftPill.Position = UDim2.new(1, -10, 0, 54)
		giftPill.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 26)
		giftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
		giftPill.Text = "🎁"
		giftPill.Font = Enum.Font.GothamBold
		giftPill.TextSize = 22
		giftPill.TextColor3 = Color3.new(1, 1, 1)
		giftPill.AutoButtonColor = true
		giftPill.Selectable = true
		giftPill.Parent = card
		Instance.new("UICorner", giftPill).CornerRadius = UDim.new(0, 8)
		giftPill.Activated:Connect(function()
			local g = playerGui:FindFirstChild("VipGui")
			local open = g and g:FindFirstChild(pet.GiftEvent)
			if open then open:Fire() end
		end)
	end
end

-- ============ การ์ดแพ็ก "ไม้กวาดแมวเหมียวแม่มด + หมวกฟักทองแม่มด" (Developer Product) 2026-11-04 ============
-- ยังขาดชิ้นใดชิ้นหนึ่ง = ปุ่มราคา (ได้ชิ้นที่ขาด) · มีครบ = "มีแล้ว ✓" กดแล้วเปิดหน้าต่างสัตว์ขี่ · กดซื้อ = RemoteEvents.MountBundleBuy (MountSystem.MountBundleShop)
do
	local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
	local BUNDLE_ID = "WitchBroomBundle"
	local BROOM_ID, HAT_ID = "WitchCatBroom", "PumpkinWitchHat"
	local bundle = MountConfig.Bundles[BUNDLE_ID]
	if bundle and MountConfig.IsEnabled() then
		local card = feederCard:Clone()
		card.Name = "WitchBroomCard"
		card.LayoutOrder = 6 -- แท็บสัตว์เลี้ยง ต่อจากผีน้อย
		card.BackgroundColor3 = Color3.fromRGB(245, 238, 255)
		card:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(235, 130, 50)
		card.Parent = panel
		local iconBox = card:FindFirstChildWhichIsA("Frame")
		iconBox.BackgroundColor3 = Color3.fromRGB(230, 215, 250)
		local iconText = iconBox:FindFirstChildWhichIsA("TextLabel")
		iconText.Text = "🧹"
		local hatBadge = Instance.new("TextLabel") -- บอกว่าได้หมวกด้วย มุมล่างขวาของรูป
		hatBadge.Name = "HatBadge"
		hatBadge.AnchorPoint = Vector2.new(1, 1)
		hatBadge.Position = UDim2.new(1, 2, 1, 2)
		hatBadge.Size = UDim2.new(0, 22, 0, 22)
		hatBadge.BackgroundTransparency = 1
		hatBadge.Text = "🎃"
		hatBadge.TextScaled = true
		hatBadge.ZIndex = iconBox.ZIndex + 2
		hatBadge.Parent = iconBox
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("MountPreviewModels", 30)
			local template = folder and folder:WaitForChild(BROOM_ID, 30)
			if not template then return end
			local vp = Instance.new("ViewportFrame")
			vp.Size = UDim2.new(1, 0, 1, 0)
			vp.BackgroundTransparency = 1
			vp.Ambient = Color3.fromRGB(245, 240, 250) -- แมวสีเข้ม สว่างกว่าการ์ดอื่น
			vp.LightDirection = Vector3.new(-1, -1, -1)
			vp.Parent = iconBox
			local model = template:Clone()
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
				if d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
			end
			model.Parent = vp
			local cf, size = model:GetBoundingBox()
			local pivot = model:GetPivot()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			-- 0.55 = ซูมใกล้กว่าลามะ (ไม้กวาดยาวทำให้ตัวแมวเล็ก)
			cam.CFrame = CFrame.lookAt(cf.Position + (pivot.LookVector + pivot.RightVector * 0.7).Unit * (size.Magnitude / 2 / math.sin(math.rad(15)) * 0.55), cf.Position)
			cam.Parent = vp
			vp.CurrentCamera = cam
			iconText.Visible = false
		end)
		local texts = {}
		for _, c in ipairs(card:GetChildren()) do if c:IsA("TextLabel") then table.insert(texts, c) end end
		table.sort(texts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
		texts[1].Text = tr("🧹 ไม้กวาดแมว + หมวกฟักทอง", "🧹 Witch Broom + Hat")
		texts[1].TextColor3 = Color3.fromRGB(190, 90, 30)
		local desc = texts[2]
		local button = card:FindFirstChildWhichIsA("TextButton")
		button.Name = "BuyWitchBroomButton"
		local content = button:FindFirstChildWhichIsA("Frame")
		local priceLabel = content:FindFirstChildWhichIsA("TextLabel")
		local robuxIcon = content:FindFirstChildWhichIsA("ImageLabel")
		local priceText = "…"
		local function hasBroom() return player:GetAttribute("MountOwned_" .. BROOM_ID) == true end
		local function hasHat() return player:GetAttribute("MountAccOwned_" .. HAT_ID) == true end
		local function render()
			local broom, hat = hasBroom(), hasHat()
			local both = broom and hat
			if both then
				desc.Text = tr("มีครบแล้ว · ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่ · กด 🎁 ส่งให้เพื่อนได้", "Owned · Find it in the 🗄️ Decor Cabinet, 🐴 Mounts tab · tap 🎁 to gift a friend")
			elseif broom then
				desc.Text = tr("มีไม้กวาดแล้ว · ซื้อเพื่อรับหมวกฟักทองแม่มด", "You own the broom · Buy to get the Pumpkin Witch Hat")
			elseif hat then
				desc.Text = tr("มีหมวกแล้ว · ซื้อเพื่อรับไม้กวาดแมวเหมียวแม่มด", "You own the hat · Buy to get the Witch Cat Broom")
			else
				desc.Text = tr("ได้ 2 ชิ้น: ไม้กวาดแมวเหมียวแม่มด (บินได้) + หมวกฟักทองแม่มด · ใช้ได้ตลอด", "2 items: flying Witch Cat Broom + Pumpkin Witch Hat · Keep forever")
			end
			robuxIcon.Visible = not both
			priceLabel.Text = both and tr("มีแล้ว ✓", "Owned ✓") or priceText
			priceLabel.TextSize = both and 14 or 18
			button.BackgroundColor3 = both and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
		end
		player:GetAttributeChangedSignal("MountOwned_" .. BROOM_ID):Connect(render)
		player:GetAttributeChangedSignal("MountAccOwned_" .. HAT_ID):Connect(render)
		render()
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(bundle.ProductId, Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				priceText = tostring(info.PriceInRobux)
				render()
			end
		end)
		button.Activated:Connect(function()
			if hasBroom() and hasHat() then
				setPanelOpen(false)
				local mg = playerGui:FindFirstChild("MountGui")
				local open = mg and mg:FindFirstChild("OpenMount")
				if open then open:Fire() end
				return
			end
			local ev = ReplicatedStorage:WaitForChild("RemoteEvents"):FindFirstChild("MountBundleBuy")
			if ev then ev:FireServer(BUNDLE_ID) end
		end)
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -10, 0, 8)
		local giftPill = Instance.new("TextButton")
		giftPill.Name = "GiftBroomButton"
		giftPill.AnchorPoint = Vector2.new(1, 0)
		giftPill.Position = UDim2.new(1, -10, 0, 54)
		giftPill.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 26)
		giftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
		giftPill.Text = "🎁"
		giftPill.Font = Enum.Font.GothamBold
		giftPill.TextSize = 22
		giftPill.TextColor3 = Color3.new(1, 1, 1)
		giftPill.AutoButtonColor = true
		giftPill.Selectable = true
		giftPill.Parent = card
		Instance.new("UICorner", giftPill).CornerRadius = UDim.new(0, 8)
		giftPill.Activated:Connect(function()
			local g = playerGui:FindFirstChild("VipGui")
			local open = g and g:FindFirstChild("OpenBroomGift")
			if open then open:Fire() end
		end)
	end
end

-- ============ การ์ด "ลามะไม่ลานะ" (สัตว์ขี่ Game Pass ซื้อครั้งเดียว) 2026-10-16 ============
-- ยังไม่มี = ปุ่มราคา Robux · มีแล้ว = "มีแล้ว ✓" กดแล้วเปิดหน้าต่างสัตว์ขี่ · ค่าตั้ง ReplicatedStorage.MountConfig.Mounts.MagicLlama.Shop
-- กดซื้อ = RemoteEvents.MountShopBuy (MountShopService เช็กว่ายังไม่มีแล้วเปิดหน้าซื้อ) · ระบบสัตว์ขี่ปิด (MountConfig.Enabled) = ไม่มีการ์ด
do
	local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
	local LLAMA_ID = "MagicLlama"
	local llamaDef = MountConfig.Mounts[LLAMA_ID]
	if llamaDef and llamaDef.Shop and MountConfig.IsEnabled() then
		local llamaCard = feederCard:Clone()
		llamaCard.Name = "MagicLlamaCard"
		llamaCard.LayoutOrder = 3 -- แท็บสัตว์เลี้ยง ต่อจากแม่มดน้อย
		llamaCard.BackgroundColor3 = Color3.fromRGB(255, 246, 232)
		llamaCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(190, 130, 235)
		llamaCard.Parent = panel
		local iconBox = llamaCard:FindFirstChildWhichIsA("Frame")
		iconBox.BackgroundColor3 = Color3.fromRGB(240, 225, 255)
		local iconText = iconBox:FindFirstChildWhichIsA("TextLabel")
		iconText.Text = "🦙"
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("MountPreviewModels", 30)
			local template = folder and folder:WaitForChild(LLAMA_ID, 30)
			if not template then return end
			local vp = Instance.new("ViewportFrame")
			vp.Size = UDim2.new(1, 0, 1, 0)
			vp.BackgroundTransparency = 1
			vp.Ambient = Color3.fromRGB(225, 220, 230)
			vp.LightDirection = Vector3.new(-1, -1, -1)
			vp.Parent = iconBox
			local model = template:Clone()
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
				if d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
			end
			model.Parent = vp
			local cf, size = model:GetBoundingBox()
			local pivot = model:GetPivot()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			-- 0.85 = เห็นทั้งตัวตั้งแต่หูถึงเท้า (เดิม 0.6 ใกล้เกิน หัวลามะตกกรอบ ผู้ใช้แจ้ง 2026-10-19)
			cam.CFrame = CFrame.lookAt(cf.Position + (pivot.LookVector + pivot.RightVector * 0.7).Unit * (size.Magnitude / 2 / math.sin(math.rad(15)) * 0.85), cf.Position)
			cam.Parent = vp
			vp.CurrentCamera = cam
			iconText.Visible = false
		end)
		local texts = {}
		for _, c in ipairs(llamaCard:GetChildren()) do if c:IsA("TextLabel") then table.insert(texts, c) end end
		table.sort(texts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
		texts[1].Text = tr("🦙 " .. llamaDef.DisplayName .. " · สัตว์ขี่", "🦙 " .. llamaDef.DisplayNameEn .. " · Mount")
		texts[1].TextColor3 = Color3.fromRGB(130, 70, 190)
		local desc = texts[2]
		local button = llamaCard:FindFirstChildWhichIsA("TextButton")
		button.Name = "BuyMagicLlamaButton"
		local content = button:FindFirstChildWhichIsA("Frame")
		local priceLabel = content:FindFirstChildWhichIsA("TextLabel")
		local robuxIcon = content:FindFirstChildWhichIsA("ImageLabel")
		local priceText = tostring(llamaDef.Shop.PriceRobux or "…")
		local function owned() return player:GetAttribute("MountOwned_" .. LLAMA_ID) == true end
		local function render()
			local has = owned()
			desc.Text = has and tr("มีแล้ว · ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่ (กด H ขึ้น/ลง) · กด 🎁 ส่งให้เพื่อนได้", "Owned · Ride it from the 🗄️ Decor Cabinet, 🐴 Mounts tab (H to ride) · tap 🎁 to gift a friend")
				or tr("เร็ว x1.8 เท่ายูนิคอร์น · เดินแล้วมีดาวกับต้นอ่อนผุดตามทาง · โคมม่วงส่องแสง · ซื้อครั้งเดียวขี่ได้ตลอด",
					"x1.8 speed like the unicorn · stars and sprouts pop up as you walk · glowing lantern · buy once, ride forever")
			robuxIcon.Visible = not has
			priceLabel.Text = has and tr("มีแล้ว ✓", "Owned ✓") or priceText
			priceLabel.TextSize = has and 14 or 18
			button.BackgroundColor3 = has and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
		end
		player:GetAttributeChangedSignal("MountOwned_" .. LLAMA_ID):Connect(render)
		render()
		-- ปุ่มเล็ก 🎁 ใต้ปุ่มราคา: ส่งลามะให้เพื่อน (VipGui ชนิด "llama" → MountGift) 2026-10-19
		if (llamaDef.Shop.GiftProductId or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
			button.AnchorPoint = Vector2.new(1, 0)
			button.Position = UDim2.new(1, -10, 0, 8)
			local llamaGiftPill = Instance.new("TextButton")
			llamaGiftPill.Name = "GiftLlamaButton"
			llamaGiftPill.AnchorPoint = Vector2.new(1, 0)
			llamaGiftPill.Position = UDim2.new(1, -10, 0, 54)
			llamaGiftPill.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 26)
			llamaGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
			llamaGiftPill.Text = "🎁"
			llamaGiftPill.Font = Enum.Font.GothamBold
			llamaGiftPill.TextSize = 22
			llamaGiftPill.TextColor3 = Color3.new(1, 1, 1)
			llamaGiftPill.AutoButtonColor = true
			llamaGiftPill.Selectable = true
			llamaGiftPill.Parent = llamaCard
			Instance.new("UICorner", llamaGiftPill).CornerRadius = UDim.new(0, 8)
			llamaGiftPill.Activated:Connect(function()
				local g = playerGui:FindFirstChild("VipGui")
				local open = g and g:FindFirstChild("OpenLlamaGift")
				if open then open:Fire() end
			end)
		end
		task.spawn(function()
			local passId = tonumber(llamaDef.Shop.GamePassId) or 0
			if passId <= 0 then return end
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				priceText = tostring(info.PriceInRobux)
				render()
			end
		end)
		button.Activated:Connect(function()
			if owned() then
				setPanelOpen(false)
				local mg = playerGui:FindFirstChild("MountGui")
				local open = mg and mg:FindFirstChild("OpenMount")
				if open then open:Fire() end
				return
			end
			local ev = ReplicatedStorage:WaitForChild("RemoteEvents"):FindFirstChild("MountShopBuy")
			if ev then ev:FireServer(LLAMA_ID) end
		end)
	end
end

-- ============ การ์ด "แพ็กสุลต่าน" (Game Pass) บนสุด ============
-- กดแล้วเปิดหน้าต่างแพ็กสุลต่าน (SultanShopGui) ดูของในแพ็กครบ + มังกรหมุนโชว์ + ปุ่มซื้อ
local sultanCard = feederCard:Clone()
sultanCard.Name = "SultanCard"
sultanCard.LayoutOrder = 1 -- ใต้หัวข้อ (0) เหนือการ์ดอื่นทั้งหมด
sultanCard.BackgroundColor3 = Color3.fromRGB(62, 26, 88)
sultanCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(255, 205, 80)
sultanCard.Parent = panel
local sultanIconBox = sultanCard:FindFirstChildWhichIsA("Frame")
sultanIconBox.BackgroundColor3 = Color3.fromRGB(255, 214, 120)
local sultanIconText = sultanIconBox:FindFirstChildWhichIsA("TextLabel")
sultanIconText.Text = "👑"
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("PetPreviewModels", 30)
	local template = folder and folder:WaitForChild("SultanDragon", 30)
	if not template then return end
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.new(1, 0, 1, 0)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 170, 170)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Parent = sultanIconBox
	local model = template:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
		if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Highlight") then d:Destroy() end
	end
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(cf.Position - model:GetPivot().LookVector * (size.Magnitude / 2 / math.sin(math.rad(15)) * 0.8), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	sultanIconText.Visible = false
end)
local sultanTexts = {}
for _, c in ipairs(sultanCard:GetChildren()) do if c:IsA("TextLabel") then table.insert(sultanTexts, c) end end
table.sort(sultanTexts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
sultanTexts[1].Text = tr("👑 แพ็กสุลต่าน", "👑 Sultan Pack")
sultanTexts[1].TextColor3 = Color3.fromRGB(255, 214, 90)
sultanTexts[2].Text = tr("มังกรแดงช่วยปลูก + VIP + เงินขาย +30% + ได้โชค2เท่า + ปลูกผักได้ ⭐4 ขึ้นไป + เทรดเหรียญได้วันละ 1 ล้าน (Lv300) / 5 ล้าน (Lv1000)", "Red dragon helps plant + VIP + 30% sell bonus + 2x luck + guaranteed ⭐4+ crops + trade 1M coins a day at level 300 / 5M at level 1000")
-- ข้อความยาวเกิน 3 บรรทัดของช่อง (ท้ายประโยคโดนตัด อ่านเป็น "ได้เลเวล 300") จึงให้ย่อตัวหนังสือเองให้พอดีช่อง (2026-10-13)
sultanTexts[2].TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 12
	limit.MinTextSize = 8
	limit.Parent = sultanTexts[2]
end
sultanTexts[2].TextColor3 = Color3.fromRGB(225, 200, 240)
local sultanButton = sultanCard:FindFirstChildWhichIsA("TextButton")
sultanButton.Name = "OpenSultanButton"
local sultanContent = sultanButton:FindFirstChildWhichIsA("Frame")
local sultanPrice = sultanContent:FindFirstChildWhichIsA("TextLabel")
local sultanRobux = sultanContent:FindFirstChildWhichIsA("ImageLabel")
local function renderSultanCard()
	local owned = player:GetAttribute("IsSultan") == true
	sultanRobux.Visible = false
	sultanPrice.Text = owned and tr("มีแล้ว ✓", "Owned ✓") or tr("ดูแพ็ก", "View Pack")
	sultanPrice.TextSize = 15
	sultanButton.BackgroundColor3 = owned and Color3.fromRGB(120, 190, 120) or Color3.fromRGB(235, 165, 40)
end
player:GetAttributeChangedSignal("IsSultan"):Connect(renderSultanCard)
renderSultanCard()
sultanButton.Activated:Connect(function()
	local g = playerGui:FindFirstChild("SultanShopGui")
	local open = g and g:FindFirstChild("OpenSultanShop")
	if open then
		setPanelOpen(false)
		open:Fire()
	end
end)

-- ปุ่มเล็ก 🎁 ใต้ปุ่มของการ์ดสุลต่าน: ส่งแพ็กสุลต่านให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "sultan") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
do
	local SultanConfigGift = require(ReplicatedStorage:WaitForChild("SultanConfig"))
	if (SultanConfigGift.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
		sultanButton.AnchorPoint = Vector2.new(1, 0)
		sultanButton.Position = UDim2.new(1, -10, 0, 8)
		local giftPill = Instance.new("TextButton")
		giftPill.Name = "GiftSultanButton"
		giftPill.AnchorPoint = Vector2.new(1, 0)
		giftPill.Position = UDim2.new(1, -10, 0, 54)
		giftPill.Size = UDim2.new(sultanButton.Size.X.Scale, sultanButton.Size.X.Offset, 0, 26)
		giftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
		giftPill.Text = "🎁"
		giftPill.Font = Enum.Font.GothamBold
		giftPill.TextSize = 22
		giftPill.TextColor3 = Color3.new(1, 1, 1)
		giftPill.AutoButtonColor = true
		giftPill.Selectable = true
		giftPill.Parent = sultanCard
		Instance.new("UICorner", giftPill).CornerRadius = UDim.new(0, 8)
		giftPill.Activated:Connect(function()
			local g = playerGui:FindFirstChild("VipGui")
			local open = g and g:FindFirstChild("OpenSultanGift")
			if open then
				open:Fire()
			end
		end)
	end
end

-- ============ การ์ด "VIP" (Game Pass) ถัดจากแพ็กสุลต่าน ============
-- ยังไม่มี = ปุ่มราคา Robux กดแล้วขึ้นหน้าซื้อ / มีแล้ว (VIP หรือสุลต่าน) = "มีแล้ว ✓" กดแล้วเปิดหน้าต่างตั้งสถานะ (VipGui)
local VipConfig = require(ReplicatedStorage:WaitForChild("VipConfig"))
for _, card in ipairs({ boostCard, luckCard, feederCard, slotCard }) do card.LayoutOrder += 1 end -- เว้นลำดับ 2 ให้การ์ด VIP
local vipCard = feederCard:Clone()
vipCard.Name = "VipCard"
vipCard.LayoutOrder = 2
vipCard.BackgroundColor3 = Color3.fromRGB(255, 238, 248)
vipCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(235, 120, 180)
vipCard.Parent = panel
local vipIconBox = vipCard:FindFirstChildWhichIsA("Frame")
vipIconBox.BackgroundColor3 = Color3.fromRGB(255, 214, 235)
do
	local vipIconLabel = vipIconBox:FindFirstChildWhichIsA("TextLabel")
	vipIconLabel.Text = "VIP" -- ไม่มีไอคอน เหลือแค่คำว่า VIP (ผู้เล่นขอ 2026-10-02)
	vipIconLabel.Font = Enum.Font.GothamBlack
	vipIconLabel.TextColor3 = Color3.fromRGB(215, 60, 140)
end
local vipColorCount = 0
for _, def in ipairs(VipConfig.COLORS) do
	if not def.sultan then vipColorCount += 1 end
end
local vipTexts = {}
for _, c in ipairs(vipCard:GetChildren()) do if c:IsA("TextLabel") then table.insert(vipTexts, c) end end
table.sort(vipTexts, function(x, y) return x.Position.Y.Offset < y.Position.Y.Offset end)
vipTexts[1].Text = "VIP"
vipTexts[1].TextColor3 = Color3.fromRGB(215, 60, 140)
vipTexts[2].Text = tr("ตั้งสถานะเหนือหัวเอง เลือกสีได้ ", "Set custom status, choose from ") .. vipColorCount .. tr(" สี (รวมสีรุ้ง) + ชื่อสีทอง + แท็ก [VIP] ในแชต · ซื้อครั้งเดียวใช้ตลอด", " colors (incl. rainbow) + golden name + [VIP] chat tag · Buy once, keep forever")
local vipButton = vipCard:FindFirstChildWhichIsA("TextButton")
vipButton.Name = "BuyVipButton"
local vipContent = vipButton:FindFirstChildWhichIsA("Frame")
local vipPrice = vipContent:FindFirstChildWhichIsA("TextLabel")
local vipRobux = vipContent:FindFirstChildWhichIsA("ImageLabel")
local vipPriceText = VipConfig.PRICE_HINT and tostring(VipConfig.PRICE_HINT) or "…"
local function ownsVip()
	return player:GetAttribute("IsVip") == true or player:GetAttribute("IsSultan") == true
end
local function renderVipCard()
	local owned = ownsVip()
	vipRobux.Visible = not owned
	vipPrice.Text = owned and tr("มีแล้ว ✓", "Owned ✓") or vipPriceText
	vipPrice.TextSize = owned and 14 or 18
	vipButton.BackgroundColor3 = owned and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
end
player:GetAttributeChangedSignal("IsVip"):Connect(renderVipCard)
player:GetAttributeChangedSignal("IsSultan"):Connect(renderVipCard)
renderVipCard()
task.spawn(function()
	if (VipConfig.GAMEPASS_ID or 0) == 0 then return end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(VipConfig.GAMEPASS_ID, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux then
		vipPriceText = tostring(info.PriceInRobux)
		renderVipCard()
	end
end)
vipButton.Activated:Connect(function()
	if ownsVip() then
		-- มีแล้ว: เปิดหน้าต่างตั้งสถานะ
		local g = playerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenVip")
		if open then
			setPanelOpen(false)
			open:Fire()
		end
	else
		MarketplaceService:PromptGamePassPurchase(player, VipConfig.GAMEPASS_ID)
	end
end)
-- ============ การ์ด Boombox (Game Pass ถาวร) ============
local BoomboxConfig = require(ReplicatedStorage:WaitForChild("BoomboxConfig"))
if BoomboxConfig.SALE_ENABLED == true and (tonumber(BoomboxConfig.GAMEPASS_ID) or 0) > 0 then
	local boomboxCard = feederCard:Clone()
	boomboxCard.Name = "BoomboxCard"
	boomboxCard.LayoutOrder = 7
	boomboxCard.BackgroundColor3 = Color3.fromRGB(237, 248, 255)
	boomboxCard:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(125, 194, 232)
	boomboxCard.Parent = panel
	local boomboxIconBox = boomboxCard:FindFirstChildWhichIsA("Frame")
	boomboxIconBox.BackgroundColor3 = Color3.fromRGB(213, 239, 255)
	boomboxIconBox:FindFirstChildWhichIsA("TextLabel").Text = "🐧"
	-- 2026-10-11 ไอคอน = โมเดลเพนกวินจริง (เหมือนปุ่ม Music Box บนจอ ใน BoomboxBackClient) โมเดลยังไม่มา = อีโมจิเดิม
	task.spawn(function()
		local source = ReplicatedStorage:WaitForChild("BoomboxIconModel", 30)
		local sourceHandle = source and source:WaitForChild("Handle", 10)
		if not sourceHandle then return end
		local emoji = boomboxIconBox:FindFirstChildWhichIsA("TextLabel")
		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "PenguinIcon"
		viewport.AnchorPoint = Vector2.new(0.5, 0.5)
		viewport.Position = UDim2.fromScale(0.5, 0.5)
		viewport.Size = UDim2.fromScale(1.1, 1.1)
		viewport.BackgroundTransparency = 1
		viewport.Ambient = Color3.fromRGB(210, 215, 225)
		viewport.LightColor = Color3.fromRGB(255, 255, 255)
		viewport.LightDirection = Vector3.new(0.4, -1, 0.8)
		viewport.ZIndex = emoji and emoji.ZIndex or boomboxIconBox.ZIndex
		local model = source:Clone()
		model.Parent = viewport
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		local center = model.Handle.CFrame * CFrame.new(0, 0.03, 0) -- หน้าเพนกวินหันไปทาง -Z ของ Handle
		camera.CFrame = CFrame.lookAt((center * CFrame.new(0.55, 0.15, -2.95)).Position, center.Position)
		camera.Parent = viewport
		viewport.CurrentCamera = camera
		viewport.Parent = boomboxIconBox
		if emoji then emoji.Visible = false end
	end)

	local boomboxTexts = {}
	for _, child in ipairs(boomboxCard:GetChildren()) do
		if child:IsA("TextLabel") then table.insert(boomboxTexts, child) end
	end
	table.sort(boomboxTexts, function(a, b) return a.Position.Y.Offset < b.Position.Y.Offset end)
	boomboxTexts[1].Text = tr("มิวสิกบ็อกซ์เพนกวิน", "Penguin Music Box")
	boomboxTexts[2].Text = tr("เพลงเริ่มต้นและใส่รหัสเพลงเองได้ · ซื้อครั้งเดียวใช้ถาวร", "Default music and custom audio IDs · Buy once, keep forever")

	local boomboxButton = boomboxCard:FindFirstChildWhichIsA("TextButton")
	boomboxButton.Name = "BuyBoomboxButton"
	local boomboxContent = boomboxButton:FindFirstChildWhichIsA("Frame")
	local boomboxPrice = boomboxContent:FindFirstChildWhichIsA("TextLabel")
	local boomboxRobux = boomboxContent:FindFirstChildWhichIsA("ImageLabel")
	local boomboxPriceText = tostring(BoomboxConfig.PRICE_ROBUX or "…")
	local function renderBoomboxCard()
		local owned = player:GetAttribute("HasBoombox") == true
		boomboxRobux.Visible = not owned
		boomboxPrice.Text = owned and tr("มีแล้ว ✓", "Owned ✓") or boomboxPriceText
		boomboxPrice.TextSize = owned and 14 or 18
		boomboxButton.BackgroundColor3 = owned and Color3.fromRGB(120, 190, 120) or COLOR_ROBUX_GREEN
	end
	player:GetAttributeChangedSignal("HasBoombox"):Connect(renderBoomboxCard)
	renderBoomboxCard()

	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(BoomboxConfig.GAMEPASS_ID, Enum.InfoType.GamePass)
		end)
		if ok and info and info.PriceInRobux then
			boomboxPriceText = tostring(info.PriceInRobux)
			renderBoomboxCard()
		end
	end)

	boomboxButton.Activated:Connect(function()
		if player:GetAttribute("HasBoombox") == true then
			setPanelOpen(false)
			local openControls = playerGui:WaitForChild("OpenBoomboxControls", 5)
			if openControls then openControls:Fire() end
		else
			MarketplaceService:PromptGamePassPurchase(player, BoomboxConfig.GAMEPASS_ID)
		end
	end)

	-- ปุ่มเล็ก 🎁 ใต้ปุ่มราคา: ส่งมิวสิกบ็อกซ์ให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "boombox") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio) เพิ่ม 2026-10-08
	if (BoomboxConfig.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
		boomboxButton.AnchorPoint = Vector2.new(1, 0)
		boomboxButton.Position = UDim2.new(1, -10, 0, 8)
		local boomboxGiftPill = Instance.new("TextButton")
		boomboxGiftPill.Name = "GiftBoomboxButton"
		boomboxGiftPill.AnchorPoint = Vector2.new(1, 0)
		boomboxGiftPill.Position = UDim2.new(1, -10, 0, 54)
		boomboxGiftPill.Size = UDim2.new(boomboxButton.Size.X.Scale, boomboxButton.Size.X.Offset, 0, 26)
		boomboxGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
		boomboxGiftPill.Text = "🎁"
		boomboxGiftPill.Font = Enum.Font.GothamBold
		boomboxGiftPill.TextSize = 22
		boomboxGiftPill.TextColor3 = Color3.new(1, 1, 1)
		boomboxGiftPill.AutoButtonColor = true
		boomboxGiftPill.Selectable = true
		boomboxGiftPill.Parent = boomboxCard
		Instance.new("UICorner", boomboxGiftPill).CornerRadius = UDim.new(0, 8)
		boomboxGiftPill.Activated:Connect(function()
			local g = playerGui:FindFirstChild("VipGui")
			local open = g and g:FindFirstChild("OpenBoomboxGift")
			if open then
				open:Fire()
			end
		end)
	end
end

-- ปุ่มเล็ก "🎁 ส่งให้เพื่อน" ใต้ปุ่มราคา VIP: เปิดหน้าส่ง VIP เป็นของขวัญใน VipGui (OpenVipGift) เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
if (VipConfig.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
	vipButton.AnchorPoint = Vector2.new(1, 0)
	vipButton.Position = UDim2.new(1, -10, 0, 8)
	local giftPill = Instance.new("TextButton")
	giftPill.Name = "GiftVipButton"
	giftPill.AnchorPoint = Vector2.new(1, 0)
	giftPill.Position = UDim2.new(1, -10, 0, 54)
	giftPill.Size = vipButton.Size
	giftPill.Size = UDim2.new(vipButton.Size.X.Scale, vipButton.Size.X.Offset, 0, 26)
	giftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
	giftPill.Text = "🎁" -- เฉพาะไอคอน (ไม่มีข้อความ) ใหญ่ขึ้น
	giftPill.Font = Enum.Font.GothamBold
	giftPill.TextSize = 22
	giftPill.TextColor3 = Color3.new(1, 1, 1)
	giftPill.AutoButtonColor = true
	giftPill.Selectable = true
	giftPill.Parent = vipCard
	Instance.new("UICorner", giftPill).CornerRadius = UDim.new(0, 8)
	giftPill.Activated:Connect(function()
		local g = playerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenVipGift")
		if open then
			open:Fire()
		end
	end)
end
-- ปุ่มเล็ก 🎁 ใต้ปุ่มของการ์ดหุ่นทองคำนำโชค: ส่งหุ่นทองคำให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "luck") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
if (x100Tier.GiftProductId or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
	local luckGiftPill = Instance.new("TextButton")
	luckGiftPill.Name = "GiftLuckButton"
	luckGiftPill.AnchorPoint = Vector2.new(1, 0)
	luckGiftPill.Position = UDim2.new(1, -10, 0, 58)
	luckGiftPill.Size = UDim2.new(luckBuyButton.Size.X.Scale, luckBuyButton.Size.X.Offset, 0, 26)
	luckGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
	luckGiftPill.Text = "🎁"
	luckGiftPill.Font = Enum.Font.GothamBold
	luckGiftPill.TextSize = 22
	luckGiftPill.TextColor3 = Color3.new(1, 1, 1)
	luckGiftPill.AutoButtonColor = true
	luckGiftPill.Selectable = true
	luckGiftPill.Parent = luckCard
	Instance.new("UICorner", luckGiftPill).CornerRadius = UDim.new(0, 8)
	luckGiftPill.Activated:Connect(function()
		local g = playerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenLuckGift")
		if open then
			open:Fire()
		end
	end)
end

-- ปุ่มเล็ก 🎁 ใต้ปุ่มของการ์ดโควต้าปลูก: ส่งโควต้า +5 ให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "quota") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
do
	local quotaRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PromptPlantBoost")
	local function showQuotaGift() return (quotaRemote:GetAttribute("GiftProductId") or 0) ~= 0 or game:GetService("RunService"):IsStudio() end
	if showQuotaGift() then
		local quotaGiftPill = Instance.new("TextButton")
		quotaGiftPill.Name = "GiftQuotaButton"
		quotaGiftPill.AnchorPoint = Vector2.new(1, 0)
		quotaGiftPill.Position = UDim2.new(1, -10, 1, -34)
		quotaGiftPill.Size = UDim2.new(0, 30, 0, 28)
		quotaGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
		quotaGiftPill.Text = "🎁"
		quotaGiftPill.Font = Enum.Font.GothamBold
		quotaGiftPill.TextSize = 18
		quotaGiftPill.TextColor3 = Color3.new(1, 1, 1)
		quotaGiftPill.AutoButtonColor = true
		quotaGiftPill.Selectable = true
		quotaGiftPill.Parent = boostCard
		Instance.new("UICorner", quotaGiftPill).CornerRadius = UDim.new(0, 8)
		local function updateQuotaGiftLayout()
			if not quotaGiftPill.Parent then return end
			if coinButton.Visible then
				quotaGiftPill.Position = UDim2.new(1, -10, 1, -34)
				quotaGiftPill.Size = UDim2.new(0, 30, 0, 28)
				quotaGiftPill.TextSize = 18
			else
				quotaGiftPill.Position = UDim2.new(1, -10, 0, 54)
				quotaGiftPill.Size = UDim2.new(buyButton.Size.X.Scale, buyButton.Size.X.Offset, 0, 26)
				quotaGiftPill.TextSize = 22
			end
		end
		coinButton:GetPropertyChangedSignal("Visible"):Connect(updateQuotaGiftLayout)
		updateQuotaGiftLayout()
		quotaGiftPill.Activated:Connect(function()
			local g = playerGui:FindFirstChild("VipGui")
			local open = g and g:FindFirstChild("OpenQuotaGift")
			if open then
				open:Fire()
			end
		end)
	end
end

-- ปุ่มเล็ก 🎁 ใต้ปุ่มของการ์ดชามอาหารอัตโนมัติ: ส่งชามให้เพื่อน (หน้าเลือกเพื่อนใน VipGui ชนิด "autofeeder") เฉพาะตอนมีสินค้าของขวัญ (หรือใน Studio)
-- (ทำหลังการ์ดอื่นที่ลอกจากการ์ดชาม ไม่งั้นปุ่มนี้จะติดไปกับสำเนาด้วย)
if (AutoFeederConfig.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio() then
	feederBuyButton.AnchorPoint = Vector2.new(1, 0)
	feederBuyButton.Position = UDim2.new(1, -10, 0, 8)
	local feederGiftPill = Instance.new("TextButton")
	feederGiftPill.Name = "GiftAutoFeederButton"
	feederGiftPill.AnchorPoint = Vector2.new(1, 0)
	feederGiftPill.Position = UDim2.new(1, -10, 0, 54)
	feederGiftPill.Size = UDim2.new(feederBuyButton.Size.X.Scale, feederBuyButton.Size.X.Offset, 0, 26)
	feederGiftPill.BackgroundColor3 = Color3.fromRGB(235, 95, 160)
	feederGiftPill.Text = "🎁"
	feederGiftPill.Font = Enum.Font.GothamBold
	feederGiftPill.TextSize = 22
	feederGiftPill.TextColor3 = Color3.new(1, 1, 1)
	feederGiftPill.AutoButtonColor = true
	feederGiftPill.Selectable = true
	feederGiftPill.Parent = feederCard
	Instance.new("UICorner", feederGiftPill).CornerRadius = UDim.new(0, 8)
	feederGiftPill.Activated:Connect(function()
		local g = playerGui:FindFirstChild("VipGui")
		local open = g and g:FindFirstChild("OpenAutoFeederGift")
		if open then
			open:Fire()
		end
	end)
end

-- การ์ดทั้งหมดอยู่ในตารางเลื่อนได้ 2 คอลัมน์ (หัวข้ออยู่กับที่)
local cardList = Instance.new("ScrollingFrame")
cardList.Name = "CardList"
cardList.LayoutOrder = 1
cardList.BackgroundTransparency = 1
cardList.BorderSizePixel = 0
cardList.Size = UDim2.new(1, 0, 1, -48) -- เต็มแผงใต้หัวข้อ (40 + ระยะห่าง 8)
cardList.CanvasSize = UDim2.new()
cardList.AutomaticCanvasSize = Enum.AutomaticSize.Y
cardList.ScrollingDirection = Enum.ScrollingDirection.Y
cardList.ScrollBarThickness = 6
cardList.ScrollBarImageColor3 = COLOR_BROWN
cardList.Selectable = false
cardList.Parent = panel
local cardLayout = Instance.new("UIGridLayout")
cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardLayout.CellSize = UDim2.new(0.5, -6, 0, 100)
cardLayout.CellPadding = UDim2.new(0, 10, 0, 10)
cardLayout.Parent = cardList
local cardPad = Instance.new("UIPadding")
cardPad.PaddingTop = UDim.new(0, 3)
cardPad.PaddingBottom = UDim.new(0, 3)
cardPad.PaddingLeft = UDim.new(0, 2)
cardPad.PaddingRight = UDim.new(0, 10) -- เว้นที่ให้แถบเลื่อน
cardPad.Parent = cardList
-- แท็บ 🐾 สัตว์เลี้ยง ใช้รายการแบบเดียวกัน แค่สลับกันแสดง (ผู้ใช้สั่ง 2026-11-04) การ์ดที่ขึ้นแท็บนี้กำหนดที่ PET_TAB_KIND
-- 2026-11-05 ผู้ใช้ขอ: คอลัมน์ซ้าย = สัตว์เลี้ยง · คอลัมน์ขวา = สัตว์ขี่ · ทุกการ์ดมีแท็กบอกประเภทใต้รูป
local PET_TAB_KIND = { LittleWitchCard = "pet", NineTailFoxCard = "pet", ScarecrowGhostCard = "pet", MagicLlamaCard = "mount", WitchBroomCard = "mount" }
local petCardList = cardList:Clone()
petCardList.Name = "PetCardList"
petCardList.Visible = false
petCardList.Parent = panel
local petColumns = { pet = {}, mount = {} }
for _, child in ipairs(panel:GetChildren()) do
	if child:IsA("Frame") and child.Name ~= "Header" then
		local kind = PET_TAB_KIND[child.Name]
		child.Parent = kind and petCardList or cardList
		if kind then table.insert(petColumns[kind], child) end
	end
end

local PET_TAB_TAGS = {
	pet = { text = tr("🐾 สัตว์เลี้ยง", "🐾 Pet"), bg = Color3.fromRGB(222, 245, 226), ink = Color3.fromRGB(35, 110, 60) },
	mount = { text = tr("🐎 สัตว์ขี่", "🐎 Mount"), bg = Color3.fromRGB(222, 233, 255), ink = Color3.fromRGB(40, 85, 175) },
}
local function addKindTag(card, kind)
	-- ขยับรูปขึ้นนิดเพื่อเว้นที่ให้แท็ก (การ์ดสูง 100: รูป y 16-72 · แท็ก y 76-96)
	card:FindFirstChildWhichIsA("Frame").Position = UDim2.new(0, 8, 0.5, -34)
	local def = PET_TAB_TAGS[kind]
	local tag = Instance.new("TextLabel") -- ไม่ใช้ปุ่ม จอยจะได้ไม่เลือกโดน
	tag.Name = "KindTag"
	tag.AutomaticSize = Enum.AutomaticSize.X
	tag.Position = UDim2.new(0, 8, 0, 76)
	tag.Size = UDim2.new(0, 0, 0, 20)
	tag.BackgroundColor3 = def.bg -- พื้นอ่อน อีโมจิจะได้ไม่กลืนกับพื้
	tag.Text = def.text
	tag.Font = Enum.Font.GothamBold
	tag.TextSize = 12
	tag.TextColor3 = def.ink
	tag.Parent = card
	Instance.new("UICorner", tag).CornerRadius = UDim.new(1, 0)
	local tagStroke = Instance.new("UIStroke")
	tagStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tagStroke.Color = def.ink
	tagStroke.Thickness = 1.5
	tagStroke.Parent = tag
	local tagPad = Instance.new("UIPadding")
	tagPad.PaddingLeft = UDim.new(0, 8)
	tagPad.PaddingRight = UDim.new(0, 8)
	tagPad.Parent = tag
end

-- กริดเรียงซ้าย-ขวาทีละแถว: วางสลับสองคอลัมน์ ฝั่งไหนการ์ดหมดก่อนใส่ช่องว่าง การ์ดจะไม่ไหลข้ามฝั่ง (เช่น ระบบสัตว์ขี่ปิด / สัตว์ตัวไหนยังไม่ปล่อย)
local function byLayoutOrder(a, b) return a.LayoutOrder < b.LayoutOrder end
table.sort(petColumns.pet, byLayoutOrder)
table.sort(petColumns.mount, byLayoutOrder)
for row = 1, math.max(#petColumns.pet, #petColumns.mount) do
	for side, kind in ipairs({ "pet", "mount" }) do
		local order = row * 2 + side
		local card = petColumns[kind][row]
		if card then
			card.LayoutOrder = order
			addKindTag(card, kind)
		else
			local spacer = Instance.new("Frame")
			spacer.Name = "ColumnSpacer"
			spacer.BackgroundTransparency = 1
			spacer.LayoutOrder = order
			spacer.Parent = petCardList
		end
	end
end

-- ฉากหลังมืดทั้งจอ (แตะเพื่อปิด) อยู่ใต้แผง
local dim = Instance.new("TextButton")
dim.Name = "QuickShopDim"
dim.Size = UDim2.new(1, 0, 1, 0)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.Text = ""
dim.AutoButtonColor = false
dim.Selectable = false
dim.ZIndex = 0
dim.Visible = false
dim.Parent = screenGui
dim.Activated:Connect(function()
	-- หน้าต่างของขวัญ/VIP ซ้อนอยู่บนร้าน: แตะนอกหน้าต่างไม่ปิดร้านสุดพิเศษ (ปิดร้านด้วยปุ่ม X หรือแตะนอกตอนไม่มีหน้าต่างซ้อน)
	local vg = playerGui:FindFirstChild("VipGui")
	local vw = vg and vg:FindFirstChild("VipWindow")
	if vw and vw.Visible then return end
	setPanelOpen(false)
end)
panel:GetPropertyChangedSignal("Visible"):Connect(function() dim.Visible = panel.Visible end)

-- ขนาดตามจอ: ออกแบบไว้ 720 x 400 (พอดีการ์ด 3 แถว) ขยายได้ถึง 1.25 เท่า (คอม) ย่อได้ถึง 0.5 (มือถือเล็ก) ใช้พื้นที่ใต้แถวปุ่มด้านบนเต็มที่
local DESIGN_W, DESIGN_H = 720, 400
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function fitPanel()
	local size = screenGui.AbsoluteSize
	if size.X < 2 or size.Y < 2 then return end
	local scale = math.clamp(math.min((size.X - 24) / DESIGN_W, (size.Y - 84) / DESIGN_H), 0.5, 1.25)
	if math.abs(scale - panelScale.Scale) > 0.005 then panelScale.Scale = scale end
end
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
task.defer(fitPanel)

plantLimitUpdate.OnClientEvent:Connect(function(count, limit, coinCount, dataReady, coinStatus)
	lastCount, lastLimit = count, limit
	if coinCount ~= nil then coinBoostCount = coinCount end
	if dataReady ~= nil then coinBoostDataReady = dataReady == true end
	renderCount()
	renderBoostDesc()
	renderCoinBoostButton(coinStatus)
end)
-- ============ จอย ============
-- เปิดแผงด้วยจอย (เช่น ⬆️ เข้าแถวเมนูแล้วกด A ที่ 🛒) = เลือกปุ่มของการ์ดบนสุดให้เลย · ⬆️⬇️ เลื่อนการ์ด · A กด · B ปิด
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(panel)
end
local activeList = cardList -- รายการของแท็บที่เปิดอยู่
-- ปุ่มของการ์ดบนสุด (เรียงตาม LayoutOrder ของการ์ด)
local function firstCardButton()
	local best, bestOrder
	for _, card in ipairs(activeList:GetChildren()) do
		if card:IsA("Frame") and card.Visible then
			local b = card:FindFirstChildWhichIsA("TextButton", true)
			if b and b.Visible and (not bestOrder or card.LayoutOrder < bestOrder) then best, bestOrder = b, card.LayoutOrder end
		end
	end
	return best or closeButton
end

-- ============ แท็บ ⭐ สินค้าพิเศษ / 🐾 สัตว์เลี้ยง ============
-- อยู่ในแถวหัวข้อ ไม่กินความสูงการ์ด · ไม่มีการ์ดสัตว์เลี้ยงเลย = ไม่แสดงแท็บ · เปิดร้านใหม่กลับแท็บแรกเสมอ · จอย LB/RB สลับแท็บ
local COLOR_TAB_ON = Color3.fromRGB(72, 159, 94) -- เขียว ไม่ใช้สีน้ำตาล เพราะอีโมจิ 🐾 จะกลืนกับพื้น
local COLOR_TAB_OFF = Color3.fromRGB(240, 230, 205)
local tabs = {}
local hasPetCards = petCardList:FindFirstChildWhichIsA("Frame") ~= nil

local function setTab(list)
	local previous = activeList
	activeList = list
	cardList.Visible = list == cardList
	petCardList.Visible = list == petCardList
	for _, tab in ipairs(tabs) do
		local on = tab.list == list
		tab.button.BackgroundColor3 = on and COLOR_TAB_ON or COLOR_TAB_OFF
		tab.button.TextColor3 = on and Color3.new(1, 1, 1) or COLOR_TEXT_DARK
	end
	-- จอยเลือกปุ่มในแท็บที่เพิ่งซ่อนอยู่ = ย้ายไปการ์ดแรกของแท็บใหม่
	local sel = GuiService.SelectedObject
	if list ~= previous and sel and sel:IsDescendantOf(previous) then
		GuiService.SelectedObject = firstCardButton()
	end
end

if hasPetCards then
	local tabRow = Instance.new("Frame")
	tabRow.Name = "Tabs"
	tabRow.AnchorPoint = Vector2.new(1, 0.5)
	tabRow.Position = UDim2.new(1, -44, 0.5, 0)
	tabRow.Size = UDim2.new(0, 300, 0, 34)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = header
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabRow
	for i, def in ipairs({
		{ name = "TabSpecial", text = tr("⭐ สินค้าพิเศษ", "⭐ Special"), list = cardList },
		{ name = "TabPets", text = tr("🐾 สัตว์เลี้ยง", "🐾 Pets"), list = petCardList },
	}) do
		local button = Instance.new("TextButton")
		button.Name = def.name
		button.LayoutOrder = i
		button.Size = UDim2.new(0.5, -3, 1, 0)
		button.Text = def.text
		button.Font = Enum.Font.GothamBold
		button.TextSize = 15
		button.Selectable = true
		button.Parent = tabRow
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)
		table.insert(tabs, { button = button, list = def.list })
		button.Activated:Connect(function() setTab(def.list) end)
	end
end
setTab(cardList)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		setTab(cardList)
		if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
			task.defer(function()
				if panel.Visible and not selectionInside() then GuiService.SelectedObject = firstCardButton() end
			end)
		end
	elseif selectionInside() then
		GuiService.SelectedObject = nil
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and panel.Visible and selectionInside() then
		setPanelOpen(false)
	elseif (input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1) and hasPetCards and panel.Visible and selectionInside() then
		setTab(activeList == cardList and petCardList or cardList)
	end
end)
-- กรอบทองตอนเลือก (เหมือนหน้าต่างอื่น)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = selectBox
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox
end
for _, d in ipairs(panel:GetDescendants()) do
	if d:IsA("GuiButton") then d.SelectionImageObject = selectBox end
end
panel.DescendantAdded:Connect(function(d)
	if d:IsA("GuiButton") then d.SelectionImageObject = selectBox end
end)

-- จอย: เลือกการ์ดที่อยู่นอกจอ = เลื่อนรายการให้เห็น (CanvasPosition เป็นหน่วยก่อนย่อด้วย UIScale)
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local sel = GuiService.SelectedObject
	if not (sel and sel:IsDescendantOf(activeList)) then return end
	local card = sel
	while card.Parent ~= activeList do card = card.Parent end
	local scale = panelScale.Scale
	local top = (card.AbsolutePosition.Y - activeList.AbsolutePosition.Y) / scale
	local bottom = top + card.AbsoluteSize.Y / scale
	local view = activeList.AbsoluteSize.Y / scale
	if top < 0 then
		activeList.CanvasPosition = Vector2.new(0, math.max(0, activeList.CanvasPosition.Y + top - 4))
	elseif bottom > view then
		activeList.CanvasPosition = Vector2.new(0, activeList.CanvasPosition.Y + bottom - view + 4)
	end
end)
