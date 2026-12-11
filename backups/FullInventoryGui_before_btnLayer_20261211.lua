-- BACKUP of game.StarterPlayer.StarterPlayerScripts.FullInventoryGui (LocalScript) before InventoryButtonGui DisplayOrder 8 -> 5, 2026-12-11
-- Restore: paste everything below this header into the script's Source
-- FullInventoryGui: กระเป๋า เปิดด้วยปุ่ม B (คีย์บอร์ด) หรือ Y (จอย)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HotbarState = require(script.Parent:WaitForChild("HotbarState"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local RarityFrame = require(ReplicatedStorage:WaitForChild("RarityFrame")) -- กรอบสีตามระดับ (ปลา)
local MutationConfig = require(ReplicatedStorage:WaitForChild("MutationConfig")) -- ผักกลายพันธุ์ (แถบสี/ชื่อบนการ์ด)
local ItemPreview = require(ReplicatedStorage:WaitForChild("ItemPreview")) -- โมเดล 3D แทนไอคอน (เช่นหุ่นข้าวโพด)
local FishingConfig = require(ReplicatedStorage:WaitForChild("FishingConfig")) -- สี/ชื่อ/ไอคอนประจำรุ่นเบ็ด
local LANG = Localization.GetLanguage(player)
local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig")) -- แท็บสัตว์ขี่ / ของตกแต่ง (2026-10-16)
local KrathongConfig = require(ReplicatedStorage:WaitForChild("KrathongConfig")) -- กระทง (สีแถบ/ชื่อ) 2026-11-07

local COLOR_CREAM = Color3.fromRGB(255, 250, 230)
local COLOR_BROWN = Color3.fromRGB(140, 100, 65)
local COLOR_GREEN_DARK = Color3.fromRGB(85, 135, 65)
local COLOR_TEXT_DARK = Color3.fromRGB(60, 45, 30)
local COLOR_SEED_STRIP = Color3.fromRGB(120, 85, 55)
local COLOR_SEED_BG = Color3.fromRGB(222, 200, 165)
local COLOR_PRODUCE_STRIP = Color3.fromRGB(230, 165, 45)
local COLOR_PRODUCE_BG = Color3.fromRGB(195, 225, 165)
local COLOR_BOOSTER_STRIP = Color3.fromRGB(90, 160, 210)
local COLOR_BOOSTER_BG = Color3.fromRGB(210, 230, 245)
local COLOR_PETFOOD_BG = Color3.fromRGB(250, 218, 228) -- อาหารสัตว์ (ชมพูอ่อนเข้ากับถุง)
local COLOR_PETFOOD_STRIP = Color3.fromRGB(230, 140, 175)
local COLOR_FISH_BG = Color3.fromRGB(210, 240, 245) -- ปลา (ฟ้าอมเขียว เหมือนแถบในแถบ 6 ช่อง)
local COLOR_FISH_STRIP = Color3.fromRGB(70, 175, 185)
local COLOR_ROD_BG = Color3.fromRGB(215, 235, 250) -- เบ็ดตกปลา
local COLOR_ROD_STRIP = Color3.fromRGB(90, 160, 220)
local COLOR_BAIT_BG = Color3.fromRGB(245, 228, 210) -- เหยื่อตกปลา
local COLOR_BAIT_STRIP = Color3.fromRGB(190, 125, 80)
local COLOR_SLOT_EQUIPPED = Color3.fromRGB(255, 250, 240)
local COLOR_PENDING_HIGHLIGHT = Color3.fromRGB(255, 200, 60)

local CROP_ICON = {
	Strawberry = "🍓",
	Corn = "🌽",
	Wheat = "🌾",
	Onion = "🧅",
	Watermelon = "🍉",
	Pineapple = "🍍",
	Potato = "🥔",
	Cucumber = "🥒",
	Eggplant = "🍆",
	Pumpkin = "🎃", WitchBerry = "🍇",
	Carrot = "🥕",
	Sunflower = "🌻",
	Chili = "🌶️",
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FullInventoryGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 8 -- ต่ำกว่าร้านค้า (10) แต่สูงกว่า Hotbar (1)
screenGui.Parent = playerGui

-- ปุ่มวงกลมไอคอนกระเป๋า อยู่มุมขวาบน ทางซ้ายของวิดเจ็ตจำนวนต้นไม้ (PlantLimitGui กว้าง 190 ชิดขวา 16)
-- ระยะ -68 = 16 + 44 (ปุ่ม 🛒 ร้านค้าด่วน) + 8 ถ้าไปเปลี่ยนขนาด/ตำแหน่งปุ่มนั้น ต้องปรับเลขนี้ตาม; กดได้เลย รองรับมือถือ/แท็บเล็ต
-- พิกัด y เริ่มจากขอบบนของพื้นที่ปลอดภัยของอุปกรณ์ (ไม่ใช่ใต้แถบ Roblox) เพื่อวางให้กึ่งกลางเสมอกับปุ่มเมนู/ไมค์ของ Roblox
-- ปุ่มแถบบนของ Roblox สูง 44 เว้นจากขอบบน 12 => กึ่งกลางที่ y=34 คงที่ทุกอุปกรณ์
-- อยู่ใน ScreenGui แยก ห้ามย้าย ScreenInsets ของ screenGui หลัก: HotbarState เทียบจุดวางไอเทมกับกรอบกระเป๋า
-- ด้วยพิกัดชุดเดียวกับช่อง 6 ช่อง ถ้าพิกัดคนละชุดจุดปล่อยจะเพี้ยน
local buttonGui = Instance.new("ScreenGui")
buttonGui.Name = "InventoryButtonGui"
buttonGui.ResetOnSpawn = false
buttonGui.DisplayOrder = 8
buttonGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
buttonGui.Parent = playerGui

local promptLabel = Instance.new("TextButton")
promptLabel.Name = "InventoryPrompt"
promptLabel.AnchorPoint = Vector2.new(1, 0.5)
promptLabel.Position = UDim2.new(1, -68, 0, 34) -- ถัดจากปุ่ม 🛒 ร้านค้าด่วน (PlantLimitGui, -16 กว้าง 44 เว้น 8)
promptLabel.Size = UDim2.new(0, 44, 0, 44)
promptLabel.BackgroundColor3 = COLOR_CREAM
promptLabel.BackgroundTransparency = 0.1
promptLabel.AutoButtonColor = true
promptLabel.Text = "🎒"
promptLabel.TextColor3 = COLOR_TEXT_DARK
promptLabel.TextScaled = true
promptLabel.Font = Enum.Font.GothamBold
promptLabel.Parent = buttonGui
-- ปุ่มนี้กดด้วยเมาส์/สัมผัสเท่านั้น ส่วนจอยเปิดกระเป๋าด้วยปุ่ม Y จึงไม่ให้จอยเลือกโฟกัสมันได้
-- (เดิมเป็นปุ่มเดียวนอกเมนูอื่นที่จอยเลือกได้ โฟกัสจึงกระโดดมาที่นี่ตอนเปิดร้านแล้วเลื่อนสติ๊กออกนอกขอบ)
promptLabel.Selectable = false

Instance.new("UICorner", promptLabel).CornerRadius = UDim.new(1, 0) -- วงกลม
local promptStroke = Instance.new("UIStroke")
promptStroke.Color = COLOR_BROWN
promptStroke.Thickness = 2
promptStroke.Parent = promptLabel

local promptSizeConstraint = Instance.new("UITextSizeConstraint")
promptSizeConstraint.MaxTextSize = 26
promptSizeConstraint.Parent = promptLabel

-- ปุ่ม 🗄️ ตู้ตกแต่ง (2026-10-30 ผู้ใช้สั่ง): เปิดหน้าต่างเดียวกับกระเป๋าในโหมด "cabinet" (แท็บสัตว์ขี่ / ที่นั่ง)
-- -224 = ช่องว่างในแถวไอคอนมุมขวาบน (🛒 -16, 🎒 -68, 🐾 -120, ปุ่มบริจาค -172; ปุ่มสมุดปลาเดิมที่ -224 ซ่อนถาวรแล้ว)
local cabinetButton = promptLabel:Clone()
cabinetButton.Name = "DecorCabinetButton"
cabinetButton.Text = "" -- 2026-11-01 ผู้ใช้: ใช้รูปตู้ไม้ประตูเปิด แทนอีโมจิ (เดิม 🗄️ → 🛋️) · รูปต้นฉบับ product_icons/decor_cabinet_icon.png
local cabinetIcon = Instance.new("ImageLabel")
cabinetIcon.Name = "CabinetIcon"
cabinetIcon.AnchorPoint = Vector2.new(0.5, 0.5)
cabinetIcon.Position = UDim2.fromScale(0.5, 0.5)
cabinetIcon.Size = UDim2.fromScale(0.8, 0.8)
cabinetIcon.BackgroundTransparency = 1
cabinetIcon.Image = "rbxassetid://87089318365257"
cabinetIcon.ScaleType = Enum.ScaleType.Fit
cabinetIcon.Parent = cabinetButton
cabinetButton.Position = UDim2.new(1, -120, 0, 34) -- ติดกับปุ่มกระเป๋า (-68); 🐾 -172, บริจาค -224 (2026-10-30)
cabinetButton.Visible = MountConfig.IsEnabled()
cabinetButton.Parent = buttonGui
local cabinetStroke = cabinetButton:FindFirstChildOfClass("UIStroke")

-- ปุ่มเหลือแค่ไอคอน ไม่สลับข้อความตามอุปกรณ์แล้ว (กด B บนคีย์บอร์ด / Y บนจอย ยังเปิดกระเป๋าได้เหมือนเดิม)

-- ยึดจากขอบบนแทนกึ่งกลางจอ กันไม่ให้กรอบกระเป๋าไปทับพื้นที่คลิกของแถบ 6 ช่องที่ติดขอบล่างจอ
local mainFrame = Instance.new("Frame")
mainFrame.AnchorPoint = Vector2.new(0.5, 0)
mainFrame.Position = UDim2.new(0.5, 0, 0, 40)
mainFrame.Size = UDim2.new(0, 420, 0, 400)
mainFrame.BackgroundColor3 = COLOR_CREAM
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
mainFrame.Parent = screenGui

-- ตอนกระเป๋าเปิด ล็อกให้จอยเลือกได้เฉพาะในกรอบกระเป๋า (เหตุผลเดียวกับร้านค้า ดู ShopGui)
mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if mainFrame.Visible then
		pcall(function() GuiService:AddSelectionParent("InventoryGuiSelection", mainFrame) end)
	else
		pcall(function() GuiService:RemoveSelectionGroup("InventoryGuiSelection") end)
	end
end)

-- ปล่อยไอเทมที่ลากมาจากแถบ 6 ช่อง ลงตรงไหนในกรอบนี้ก็ได้ = ถอดออกจากช่อง
HotbarState.RegisterInventoryFrame(mainFrame)

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 18)
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = COLOR_BROWN
mainStroke.Thickness = 3
mainStroke.Parent = mainFrame

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 50)
titleBar.BackgroundColor3 = COLOR_GREEN_DARK
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame

Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 18)

local titleFix = Instance.new("Frame")
titleFix.Size = UDim2.new(1, 0, 0.5, 0)
titleFix.Position = UDim2.new(0, 0, 0.5, 0)
titleFix.BackgroundColor3 = COLOR_GREEN_DARK
titleFix.BorderSizePixel = 0
titleFix.ZIndex = 0
titleFix.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -56, 1, 0)
titleLabel.Position = UDim2.new(0, 16, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = Localization.T("Inventory_Title", LANG)
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Parent = titleBar
-- 2026-11-01 ผู้ใช้: หัวหน้าต่างตู้ตกแต่งใช้รูปตู้ไม้เดียวกับปุ่ม แทนอีโมจิ (ข้อความขยับขวาเฉพาะโหมดตู้)
local titleIcon = Instance.new("ImageLabel")
titleIcon.Name = "CabinetTitleIcon"
titleIcon.AnchorPoint = Vector2.new(0, 0.5)
titleIcon.Position = UDim2.new(0, 10, 0.5, 0)
titleIcon.Size = UDim2.fromScale(0.8, 0.8)
titleIcon.SizeConstraint = Enum.SizeConstraint.RelativeYY
titleIcon.BackgroundTransparency = 1
titleIcon.Image = "rbxassetid://87089318365257"
titleIcon.ScaleType = Enum.ScaleType.Fit
titleIcon.Visible = false
titleIcon.Parent = titleBar
local titleSizeConstraint = Instance.new("UITextSizeConstraint")
titleSizeConstraint.MaxTextSize = 22
titleSizeConstraint.Parent = titleLabel

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.new(0, 32, 0, 32)
closeButton.Position = UDim2.new(1, -42, 0.5, -16)
closeButton.BackgroundColor3 = Color3.fromRGB(215, 95, 85)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.TextScaled = true
closeButton.Font = Enum.Font.GothamBold
closeButton.Selectable = false
closeButton.Parent = titleBar
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 16)

local hintLabel = Instance.new("TextLabel")
hintLabel.Size = UDim2.new(1, -20, 0, 20)
hintLabel.Position = UDim2.new(0, 10, 0, 50)
hintLabel.BackgroundTransparency = 1
hintLabel.Text = Localization.T("Inventory_Hint", LANG)
hintLabel.TextColor3 = COLOR_TEXT_DARK
hintLabel.TextTransparency = 0.35
hintLabel.TextXAlignment = Enum.TextXAlignment.Left
hintLabel.TextScaled = true
hintLabel.Font = Enum.Font.Gotham
hintLabel.Parent = mainFrame
local hintSizeConstraint = Instance.new("UITextSizeConstraint")
hintSizeConstraint.MaxTextSize = 13
hintSizeConstraint.Parent = hintLabel

-- ============ แถบหมวดหมู่ (ทั้งหมด / เมล็ด / ผลผลิต / หุ่น) ============
-- เดิมทุกอย่างรวมกันในตารางเดียว ผลผลิตหลายชนิด x หลายดาวเยอะจนหาเมล็ด/หุ่นไม่เจอ
-- 2026-10-30 ผู้ใช้: เอาแท็บ "ทั้งหมด" ออก · สัตว์ขี่ / ที่นั่ง ย้ายไปหน้าต่าง 🗄️ ตู้ตกแต่ง (หน้าต่างเดียวกัน คนละโหมด)
local BAG_TABS = {
	{ id = "seed", key = "Inventory_TabSeed" },
	{ id = "produce", key = "Inventory_TabProduce" },
	{ id = "booster", key = "Inventory_TabBooster" },
	{ id = "petfood", key = "Inventory_TabPetFood" },
	{ id = "fish", key = "Inventory_TabFish" },
	{ id = "rod", key = "Inventory_TabRod" }, -- เบ็ดตกปลาแยกแท็บ (เดิมรวมอยู่แท็บหุ่น)
	{ id = "tool", th = "🧺 อุปกรณ์", en = "🧺 Tools" }, -- ตะกร้อขโมย / ตะกร้อจอมโจร / มือตบ (ผู้ใช้สั่ง 2026-11-02 เดิมอยู่หมวด other ที่ไม่มีแท็บ = หาไม่เจอ)
}
-- สัตว์ขี่ / ที่นั่ง (2026-10-16) วาดเองใน renderMountTab · อยู่ในโหมดตู้ตกแต่ง
local CABINET_TABS = {}
if MountConfig.IsEnabled() then
	table.insert(CABINET_TABS, { id = "mount", th = "🐴 สัตว์ขี่", en = "🐴 Mounts", cabinet = true })
	table.insert(CABINET_TABS, { id = "furn", th = "🪑 ที่นั่ง", en = "🪑 Seats", cabinet = true }) -- 2026-10-20 ผู้ใช้: เปลี่ยนชื่อแท็บเป็นที่นั่ง
end
-- ประดับหลังจากร้านแลกน้ำใจ (ผู้ใช้สั่ง 2026-11-03): ซื้อแล้วมาอยู่ในตู้ ใส่/ถอดผ่าน OrchardRequest "helpShopEquip" · สวนปิด (DEV_ONLY) = ไม่มีแท็บ
local BACK_ITEMS = {} -- [Id] = item จาก OrchardConfig.HelpShop (Grant "back")
do
	local okCfg, OrchardConfig = pcall(function() return require(ReplicatedStorage:WaitForChild("OrchardConfig", 10)) end)
	if okCfg and OrchardConfig and OrchardConfig.Enabled and OrchardConfig.HelpShop then
		for _, it in ipairs(OrchardConfig.HelpShop.Items or {}) do
			if it.Grant == "back" then BACK_ITEMS[it.Id] = it end
		 end
		if next(BACK_ITEMS) then table.insert(CABINET_TABS, { id = "back", th = "🎒 ประดับหลัง", en = "🎒 Back items", cabinet = true }) end
	end
end
local CATEGORY_TABS = {} -- ทุกแท็บ (สร้างปุ่ม/นับจำนวน) โชว์เฉพาะของโหมดที่เปิดอยู่
for _, t in ipairs(BAG_TABS) do table.insert(CATEGORY_TABS, t) end
for _, t in ipairs(CABINET_TABS) do table.insert(CATEGORY_TABS, t) end
local windowMode = "bag" -- "bag" = กระเป๋า / "cabinet" = ตู้ตกแต่ง
local function tabText(tab)
	if tab.th then return LANG == "th" and tab.th or tab.en end
	return Localization.T(tab.key, LANG)
end
local COLOR_TAB_ACTIVE = COLOR_GREEN_DARK
local COLOR_TAB_INACTIVE = Color3.fromRGB(235, 225, 200)

local activeCategory = "seed"
local categoryButtons = {} -- [id] = TextButton
local refreshInventory -- นิยามจริงด้านล่าง (แท็บเรียกตอนกด)

local categoryBar = Instance.new("Frame")
categoryBar.Name = "CategoryBar"
categoryBar.Size = UDim2.new(1, -20, 0, 28)
categoryBar.Position = UDim2.new(0, 10, 0, 72)
categoryBar.BackgroundTransparency = 1
categoryBar.Parent = mainFrame

local categoryLayout = Instance.new("UIListLayout")
categoryLayout.FillDirection = Enum.FillDirection.Horizontal
categoryLayout.Padding = UDim.new(0, 6)
categoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
categoryLayout.Parent = categoryBar

local function styleCategoryButtons()
	for id, button in pairs(categoryButtons) do
		local active = id == activeCategory
		button.BackgroundColor3 = active and COLOR_TAB_ACTIVE or COLOR_TAB_INACTIVE
		button.TextColor3 = active and Color3.fromRGB(255, 255, 255) or COLOR_TEXT_DARK
	end
end

for index, tab in ipairs(CATEGORY_TABS) do
	local button = Instance.new("TextButton")
	button.Name = "Tab_" .. tab.id
	button.LayoutOrder = index
	button.Size = UDim2.new(1 / math.max(1, #(tab.cabinet and CABINET_TABS or BAG_TABS)), -5, 1, 0)
	button.Visible = not tab.cabinet
	button.AutoButtonColor = false
	button.Text = tabText(tab)
	button.Font = Enum.Font.GothamBold
	button.TextScaled = true
	button.Parent = categoryBar
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = 13
	sizeLimit.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = button
	categoryButtons[tab.id] = button
	local tabMax = Instance.new("UISizeConstraint") -- กระเป๋ากว้างเต็มจอ แท็บไม่ยืดยาวเกินไป
	tabMax.MaxSize = Vector2.new(130, math.huge)
	tabMax.Parent = button

	button.MouseButton1Click:Connect(function()
		if activeCategory == tab.id then return end
		activeCategory = tab.id
		styleCategoryButtons()
		if refreshInventory then refreshInventory(true) end
	end)
end
styleCategoryButtons()

-- สลับโหมดหน้าต่าง: กระเป๋า (6 แท็บ) / ตู้ตกแต่ง (สัตว์ขี่ + ที่นั่ง)
local function setWindowMode(mode)
	windowMode = mode
	for _, tab in ipairs(CATEGORY_TABS) do
		categoryButtons[tab.id].Visible = (tab.cabinet == true) == (mode == "cabinet")
	end
	titleLabel.Text = mode == "cabinet" and (LANG == "th" and "ตู้ตกแต่ง" or "Decor Cabinet") or Localization.T("Inventory_Title", LANG)
	titleIcon.Visible = mode == "cabinet"
	titleLabel.Position = UDim2.new(0, mode == "cabinet" and 50 or 16, 0, 0)
	titleLabel.Size = UDim2.new(1, mode == "cabinet" and -90 or -56, 1, 0)
end

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -20, 1, -116)
scrollFrame.Position = UDim2.new(0, 10, 0, 106)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 6
scrollFrame.ScrollBarImageColor3 = COLOR_BROWN
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = mainFrame

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 72, 0, 100) -- สูงขึ้นให้มีที่ปุ่ม "ใช้" ใต้การ์ด
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = scrollFrame

-- ข้อความตอนหมวดที่เลือกไม่มีของ (อยู่นอกตาราง ไม่งั้นจะกลายเป็นช่องเล็กๆ ใน UIGridLayout)
local emptyLabel = Instance.new("TextLabel")
emptyLabel.Name = "EmptyLabel"
emptyLabel.Size = UDim2.new(1, -20, 0, 30)
emptyLabel.Position = UDim2.new(0, 10, 0, 120)
emptyLabel.BackgroundTransparency = 1
emptyLabel.Text = Localization.T("Inventory_Empty", LANG)
emptyLabel.Font = Enum.Font.Gotham
emptyLabel.TextSize = 14
emptyLabel.TextColor3 = COLOR_TEXT_DARK
emptyLabel.TextTransparency = 0.35
emptyLabel.Visible = false
emptyLabel.Parent = mainFrame

-- ประเภทของไอเทม (ตรงกับ id ของแท็บ)
local function getCategory(tool)
	if tool:GetAttribute("IsPetFood") then return "petfood" end
	if tool:GetAttribute("IsFishingRod") then return "rod" end -- เบ็ดตกปลามีแท็บของตัวเอง
	if tool:GetAttribute("IsPetRod") then return "rod" end -- เบ็ดนากอยู่แท็บเดียวกับเบ็ด (2026-10-10)
	if tool:GetAttribute("IsFish") then return "fish" end
	if tool:GetAttribute("IsBait") then return "rod" end -- เหยื่ออยู่แท็บเดียวกับเบ็ด (2026-10-02 ผู้เล่นขอ เดิมอยู่แท็บปลา)
	if tool:GetAttribute("IsBooster") then return "booster" end
	if tool:GetAttribute("IsProduce") then return "produce" end
	if tool:GetAttribute("IsOrchardFruit") then return "produce" end -- ผลไม้สวน (มะม่วง/ทุเรียน) 2026-10-26
	if tool:GetAttribute("IsOrchardSeed") then return "seed" end
	if tool:GetAttribute("IsStealHand") or tool:GetAttribute("IsSlapHand") or tool:GetAttribute("IsOrchardMat") or tool:GetAttribute("IsOrchardTool") or tool:GetAttribute("IsKrathong") or tool:GetAttribute("IsSign") then return "tool" end -- + ป้ายเขียนข้อความ 2026-11-14 + กระทง 2026-11-07 -- แท็บอุปกรณ์ (2026-11-02) + ท่อนไม้/ปุ๋ย + ขวาน/บัวรดน้ำ
	if tool:GetAttribute("CropType") then return "seed" end
	return "other"
end

-- ลำดับเรียง: หมวด -> ชนิดพืช (ตามลำดับในร้าน) -> ดาวน้อยไปมาก ของชนิดเดียวกันจะอยู่ติดกัน
local CATEGORY_ORDER = { seed = 1, produce = 2, booster = 3, petfood = 4, fish = 5, rod = 6, tool = 7, other = 8 }
local CROP_ORDER = { Wheat = 1, Corn = 2, Strawberry = 3, Potato = 4, Onion = 5, Cucumber = 6, Pineapple = 7, Eggplant = 8, Watermelon = 9, Pumpkin = 10, Carrot = 10.1, Sunflower = 10.2, Chili = 10.3, WitchBerry = 11 }

local function toolSortLess(a, b)
	-- หมวดที่ไม่อยู่ในรายการ = ท้ายสุด (กันเรียงพังทั้งกระเป๋าถ้าเพิ่มหมวดใหม่แล้วลืมใส่ลำดับ)
	local ca, cb = CATEGORY_ORDER[getCategory(a)] or 99, CATEGORY_ORDER[getCategory(b)] or 99
	if ca ~= cb then return ca < cb end
	local oa = CROP_ORDER[a:GetAttribute("CropType")] or 99
	local ob = CROP_ORDER[b:GetAttribute("CropType")] or 99
	if oa ~= ob then return oa < ob end
	local sa, sb = a:GetAttribute("Star") or 0, b:GetAttribute("Star") or 0
	if sa ~= sb then return sa < sb end
	return a.Name < b.Name
end

local function getToolIconText(tool)
	if tool:GetAttribute("IsPetFood") then return "🥫" end
	if tool:GetAttribute("IsFishingRod") then return "🎣" end
	if tool:GetAttribute("IsPetRod") then return "🦦" end
	if tool:GetAttribute("IsFish") then return "🐟" end
	if tool:GetAttribute("IsBait") then return "🐛" end
	if tool:GetAttribute("IsBooster") then return "🍀" end
	if tool:GetAttribute("IsDrink") then return tool:GetAttribute("DrinkIcon") or "🍹" end -- แก้วจากบาร์ริมหาด
	if tool:GetAttribute("IsHeldBroom") then return "🧹" end -- ไม้กวาดกวาดเล้าไก่ 2026-10-23
	if tool:GetAttribute("OrchardIcon") then return tool:GetAttribute("OrchardIcon") end -- เมล็ด/ผลไม้สวน 2026-10-26
	if tool:GetAttribute("IsKrathong") then return "🌸" end -- กระทง 2026-11-07
	if tool:GetAttribute("IsSign") then return "📝" end -- ป้ายเขียนข้อความ 2026-11-14
	if tool:GetAttribute("IsHeldChicken") then return "🐔" end -- ไก่ที่อุ้มอยู่ 2026-10-21
	local cropType = tool:GetAttribute("CropType")
	return CROP_ICON[cropType] or "🌱"
end

local function isCurrentlyEquipped(tool)
	local character = player.Character
	return character and tool.Parent == character
end

local function equipTool(tool)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if isCurrentlyEquipped(tool) then
		humanoid:UnequipTools()
	else
		humanoid:UnequipTools()
		humanoid:EquipTool(tool)
	end
end

local function clearGrid()
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if not child:IsA("UIGridLayout") then
			child:Destroy()
		end
	end
end

local cardCountLabels = {} -- [tool] = ป้าย "xN" บนการ์ด (อัปเดตจำนวนโดยไม่ต้องวาดใหม่)
local cardStarButtons = {} -- [tool] = ปุ่มดาว (ติดดาว = ไม่ขาย) เฉพาะผลผลิต/ปลา
local starRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("InventoryStar", 30)

local function paintStarButton(button, tool)
	local on = tool:GetAttribute("Starred") == true
	button.BackgroundColor3 = on and Color3.fromRGB(255, 205, 70) or Color3.fromRGB(255, 255, 255)
	button.BackgroundTransparency = on and 0 or 0.45
	button.TextTransparency = on and 0 or 0.55
end

-- แจ้งเตือนสั้นๆ ที่บรรทัดคำแนะนำใต้หัวกระเป๋า (สีแดง 2.5 วิ แล้วกลับเป็นข้อความเดิม)
local noticeToken = 0
local setHotbarMode -- (จอย) นิยามด้านล่าง
local defaultHint -- ข้อความคำแนะนำตามอุปกรณ์ นิยามด้านล่าง
local hotbarMode = false -- จอย: กำลังเลือกปุ่ม × ในแถบ 6 ช่อง
local function showNotice(text)
	noticeToken += 1
	local token = noticeToken
	hintLabel.Text = text
	hintLabel.TextColor3 = Color3.fromRGB(210, 60, 50)
	hintLabel.TextTransparency = 0
	task.delay(2.5, function()
		if noticeToken ~= token then return end
		hintLabel.Text = defaultHint and defaultHint() or Localization.T("Inventory_Hint", LANG)
		hintLabel.TextColor3 = COLOR_TEXT_DARK
		hintLabel.TextTransparency = 0.35
	end)
end

-- กด "ใช้": ลงแถบ 6 ช่อง / เต็ม = เตือน / เบ็ดแทนคันเดิมในช่อง 6 (ถ้าถือคันเดิมอยู่ ถือคันใหม่แทน)
local function useTool(tool)
	-- เบ็ดนาก (2026-10-10): กด "ใช้" = ใส่ช่องเบ็ดของน้องนาก (เมนูสัตว์ → ความสามารถ → ช่วยตกปลา) ไม่ลงแถบ 6 ช่อง
	if tool:GetAttribute("IsPetRod") then
		local rf = ReplicatedStorage:FindFirstChild("RemoteEvents") and ReplicatedStorage.RemoteEvents:FindFirstChild("CraftBenchRequest")
		local okCall, res = false, nil
		if rf then okCall, res = pcall(function() return rf:InvokeServer("equipPetRod", tool:GetAttribute("PetRodId")) end) end
		showNotice((okCall and type(res) == "table" and res.message) or (LANG == "th" and "ใส่เบ็ดนากไม่สำเร็จ ลองใหม่อีกครั้ง" or "Couldn't give the rod to your otter, try again"))
		if refreshInventory then refreshInventory() end
		return
	end
	local ok, slotOrReason, oldRod = HotbarState.UseTool(tool)
	if not ok and (tool:GetAttribute("IsHeldChicken") or tool:GetAttribute("IsHeldBroom") or tool:GetAttribute("IsDrink")) then
		-- ของชั่วคราว (ไก่ที่อุ้ม / ไม้กวาด / แก้วเครื่องดื่ม) แถบเต็ม = ถือในมือเลยไม่ต้องเข้าช่อง (2026-10-26 ผู้เล่นอุ้มไก่ไม่ได้เพราะช่อง 3-5 เต็ม)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and tool.Parent then
			humanoid:UnequipTools()
			humanoid:EquipTool(tool)
		end
		if refreshInventory then refreshInventory() end
		return
	end
	if not ok then
		showNotice(LANG == "th" and "⚠️ แถบเต็มทั้ง 12 ช่องแล้ว กด × ที่ช่องเพื่อเก็บของคืนกระเป๋าก่อน" or "⚠️ All 12 hotbar slots are full. Tap × on a slot to put an item back first.") -- 2026-11-15 เดิม "แถบ 6 ช่อง"
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if oldRod and oldRod ~= tool and humanoid and oldRod.Parent == character then
		humanoid:UnequipTools()
		humanoid:EquipTool(tool)
	end
	if oldRod and oldRod ~= tool then
		showNotice(LANG == "th" and "🎣 เปลี่ยนเบ็ดในช่อง 6 แล้ว เบ็ดเดิมกลับเข้ากระเป๋า" or "🎣 Rod swapped in slot 6, the old rod is back in your bag")
	end
	if refreshInventory then refreshInventory() end
end

-- ============ หน้าต่างรายละเอียดเบ็ด (2026-10-14 ผู้ใช้ขอ): คลิกการ์ดเบ็ดในกระเป๋า = เด้งรายละเอียดของคันนั้น ============
-- เบ็ดผู้เล่น: ตัวเลขจาก FishingConfig.Rods (ชุดเดียวกับร้านตกปลา) · เบ็ดสัตว์เลี้ยง: ความสามารถจาก CraftConfig.PetRods
-- ปิด: ปุ่ม X / คลิกนอกหน้าต่าง / ปิดกระเป๋า · ปุ่ม "ใช้" บนการ์ดทำงานเหมือนเดิม
local CraftConfig = require(ReplicatedStorage:WaitForChild("CraftConfig"))
local PetRarity = require(ReplicatedStorage:WaitForChild("PetRarity"))
local rodInfoOverlay = Instance.new("TextButton")
rodInfoOverlay.Name = "RodInfoOverlay"
rodInfoOverlay.Size = UDim2.fromScale(1, 1)
rodInfoOverlay.BackgroundColor3 = Color3.fromRGB(30, 22, 14)
rodInfoOverlay.BackgroundTransparency = 0.45
rodInfoOverlay.AutoButtonColor = false
rodInfoOverlay.Text = ""
rodInfoOverlay.Selectable = false
rodInfoOverlay.Visible = false
rodInfoOverlay.ZIndex = 50
rodInfoOverlay.Parent = mainFrame
local rodInfoPanel = Instance.new("TextButton") -- เป็นปุ่มเพื่อกันคลิกทะลุไปปิดที่ฉากหลัง
rodInfoPanel.Name = "Panel"
rodInfoPanel.AnchorPoint = Vector2.new(0.5, 0.5)
rodInfoPanel.Position = UDim2.fromScale(0.5, 0.5)
rodInfoPanel.Size = UDim2.new(0, 330, 0, 262)
rodInfoPanel.BackgroundColor3 = COLOR_CREAM
rodInfoPanel.AutoButtonColor = false
rodInfoPanel.Text = ""
rodInfoPanel.Selectable = false
rodInfoPanel.ZIndex = 51
rodInfoPanel.Parent = rodInfoOverlay
Instance.new("UICorner", rodInfoPanel).CornerRadius = UDim.new(0, 14)
do
	local s = Instance.new("UIStroke")
	s.Color = COLOR_BROWN
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = rodInfoPanel
	local limit = Instance.new("UISizeConstraint") -- จอแคบ: ไม่กว้าง/สูงเกินกรอบกระเป๋า
	limit.MaxSize = Vector2.new(330, 262)
	limit.Parent = rodInfoPanel
end
local function rodInfoLabel(name, pos, size, textSize, color, bold)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = textSize
	l.TextColor3 = color
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Text = ""
	l.ZIndex = 52
	l.Parent = rodInfoPanel
	return l
end
local rodInfoName = rodInfoLabel("RodName", UDim2.new(0, 110, 0, 12), UDim2.new(1, -156, 0, 40), 17, COLOR_TEXT_DARK, true)
local rodInfoKind = rodInfoLabel("RodKind", UDim2.new(0, 110, 0, 54), UDim2.new(1, -122, 0, 18), 12, Color3.fromRGB(170, 95, 130), true)
local rodInfoDesc = rodInfoLabel("RodDesc", UDim2.new(0, 110, 0, 74), UDim2.new(1, -122, 0, 34), 11, Color3.fromRGB(110, 90, 70), false)
local rodInfoStats = rodInfoLabel("RodStats", UDim2.new(0, 14, 0, 116), UDim2.new(1, -28, 1, -126), 13, COLOR_TEXT_DARK, true)
rodInfoStats.LineHeight = 1.15
local rodInfoClose = Instance.new("TextButton")
rodInfoClose.Name = "CloseButton"
rodInfoClose.AnchorPoint = Vector2.new(1, 0)
rodInfoClose.Position = UDim2.new(1, -8, 0, 8)
rodInfoClose.Size = UDim2.new(0, 30, 0, 30)
rodInfoClose.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
rodInfoClose.Text = "X"
rodInfoClose.TextColor3 = Color3.new(1, 1, 1)
rodInfoClose.TextSize = 15
rodInfoClose.Font = Enum.Font.GothamBold
rodInfoClose.Selectable = true
rodInfoClose.ZIndex = 53
rodInfoClose.Parent = rodInfoPanel
Instance.new("UICorner", rodInfoClose).CornerRadius = UDim.new(1, 0)
local rodInfoPic = nil -- กรอบรูปเบ็ด (สร้างใหม่ทุกครั้งที่เปิด กันรูปคันเก่าค้าง)

local function hideRodInfo()
	if not rodInfoOverlay.Visible then return end
	rodInfoOverlay.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(rodInfoOverlay) then GuiService.SelectedObject = nil end
end
rodInfoClose.Activated:Connect(hideRodInfo)
rodInfoOverlay.Activated:Connect(hideRodInfo)
mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if not mainFrame.Visible then hideRodInfo() end
end)

local function showRodInfo(tool)
	local th = LANG == "th"
	local name, kind, desc, lines = "", "", "", {}
	local accent = COLOR_ROD_STRIP
	if tool:GetAttribute("IsPetRod") then
		local def = CraftConfig.PetRods[tool:GetAttribute("PetRodId")]
		if not def then return end
		name = (def.Icon or "") .. " " .. (th and def.Name or (def.NameEn or def.Name))
		kind = th and "🐾 เบ็ดสำหรับสัตว์เลี้ยง" or "🐾 Rod for your pet"
		desc = th and "ให้น้องนากถือตอนช่วยตกปลา · กด \"ใช้\" เพื่อใส่ช่องเบ็ดของน้องนาก" or "Your otter holds it while fishing · tap \"Use\" to give it to your otter"
		accent = Color3.fromRGB(214, 110, 150)
		table.insert(lines, th and "🐟 ตกได้ถึงปลาระดับลับ" or "🐟 Can catch up to Secret fish")
		if def.LuckMult then
			table.insert(lines, string.format(th and "🍀 โชค x%s ของเบ็ดเจ้าของ" or "🍀 Luck x%s of the owner's rod", tostring(def.LuckMult)))
		end
		if def.HungerMult and def.HungerMult < 1 then
			table.insert(lines, string.format(th and "🍖 หิวช้าลง %d%%" or "🍖 Gets hungry %d%% slower", math.floor((1 - def.HungerMult) * 100 + 0.5)))
		end
		if def.DoubleChance then
			if def.DoubleChance >= 1 then
				table.insert(lines, th and "🎣 ได้ปลา 2 ตัวทุกครั้ง" or "🎣 Every catch gives 2 fish")
			else
				table.insert(lines, string.format(th and "🎣 โอกาส %d%% ได้ปลา 2 ตัว" or "🎣 %d%% chance of 2 fish", math.floor(def.DoubleChance * 100 + 0.5)))
			end
		end
		if def.BiteMult and def.BiteMult < 1 then
			table.insert(lines, string.format(th and "⏱️ ตกเร็วขึ้น %d%%" or "⏱️ Fishes %d%% faster", math.floor((1 / def.BiteMult - 1) * 100 + 0.5)))
		end
	else
		local rodId = tool:GetAttribute("RodId")
		local rod = FishingConfig.Rods[rodId]
		if not rod then return end
		name = (rod.Icon or "🎣") .. " " .. FishingConfig.RodName(rodId, LANG)
		kind = th and "🎣 เบ็ดของคุณ" or "🎣 Your rod"
		desc = FishingConfig.RodDesc(rodId, LANG) or ""
		accent = FishingConfig.GetRodStyle(rodId).Strip
		local base = FishingConfig.Rods.Bamboo
		local baseAvg = base and (base.BiteTime[1] + base.BiteTime[2]) / 2 or 10
		local faster = math.floor((1 - (rod.BiteTime[1] + rod.BiteTime[2]) / 2 / baseAvg) * 100 + 0.5)
		table.insert(lines, string.format(th and "🍀 โชค x%s" or "🍀 Luck x%s", tostring(rod.Luck)))
		table.insert(lines, string.format(th and "📏 ระยะเหวี่ยง %d" or "📏 Cast range %d", rod.CastDistance))
		table.insert(lines, string.format(th and "⏱️ ปลากินเร็วขึ้น %d%%" or "⏱️ Bites %d%% faster", faster))
		-- เวลาเกี่ยว / กรอบมินิเกม เอาออก 2026-10-18 (ตกปลาเหลือแต่ออโต้)
		-- ระดับปลาสูงสุดที่เบ็ดนี้ตกได้ (TierWeights ไม่มีระดับไหน = ตกไม่ได้)
		local top = nil
		for _, tier in ipairs({ "Common", "Rare", "Legendary", "Secret" }) do
			if rod.TierWeights and (rod.TierWeights[tier] or 0) > 0 then top = tier end
		end
		if top then
			table.insert(lines, (th and "🐟 ตกได้ถึงระดับ " or "🐟 Catches up to ") .. tostring(PetRarity.NameOf(top, LANG)))
		end
		if rod.MinStar and rod.MinStar > 1 then
			table.insert(lines, string.format(th and "⭐ ปลา %d ดาวขึ้นไปทุกตัว" or "⭐ Every fish is %d stars or better", rod.MinStar))
		end
	end
	rodInfoName.Text = name
	rodInfoKind.Text = kind
	rodInfoKind.TextColor3 = accent
	rodInfoDesc.Text = desc
	rodInfoStats.Text = table.concat(lines, "\n")
	if rodInfoPic then rodInfoPic:Destroy() end
	rodInfoPic = Instance.new("TextLabel")
	rodInfoPic.Name = "Picture"
	rodInfoPic.Position = UDim2.new(0, 12, 0, 12)
	rodInfoPic.Size = UDim2.new(0, 90, 0, 90)
	rodInfoPic.BackgroundColor3 = Color3.new(1, 1, 1)
	rodInfoPic.Text = getToolIconText(tool)
	rodInfoPic.TextScaled = true
	rodInfoPic.Font = Enum.Font.GothamBold
	rodInfoPic.ZIndex = 52
	rodInfoPic.Parent = rodInfoPanel
	Instance.new("UICorner", rodInfoPic).CornerRadius = UDim.new(0, 10)
	if ItemPreview.Create(rodInfoPic, ItemPreview.GetToolModelName(tool)) then rodInfoPic.Text = "" end
	for _, d in ipairs(rodInfoPic:GetDescendants()) do
		if d:IsA("GuiObject") then d.ZIndex = 53 end -- รูป 3D อยู่เหนือฉากหลังของหน้าต่าง
	end
	rodInfoOverlay.Visible = true
end

local function createItemCard(tool, order)
	local isOrchardFruit = tool:GetAttribute("IsOrchardFruit") -- ผลไม้สวน (สีแบบผลผลิต แต่ไม่มีดาว) 2026-10-26
	local isOrchardSeed = tool:GetAttribute("IsOrchardSeed")
	local isProduce = tool:GetAttribute("IsProduce") or isOrchardFruit
	local isBooster = tool:GetAttribute("IsBooster")
	local isPetFood = tool:GetAttribute("IsPetFood")
	local isFish = tool:GetAttribute("IsFish")
	local isRod = tool:GetAttribute("IsFishingRod")
	local isPetRod = tool:GetAttribute("IsPetRod")
	local isBait = tool:GetAttribute("IsBait")
	local isJunk = tool:GetAttribute("IsJunk")
	local count = tool:GetAttribute("Count") or 1
	local isPending = HotbarState.GetPending() == tool

	local baseColor = isCurrentlyEquipped(tool) and COLOR_SLOT_EQUIPPED
		or (isJunk and Color3.fromRGB(230, 220, 205)) or (isFish and COLOR_FISH_BG) or (isRod and COLOR_ROD_BG) or (isBait and COLOR_BAIT_BG)
		or (isPetFood and COLOR_PETFOOD_BG or (isProduce and COLOR_PRODUCE_BG or (isBooster and COLOR_BOOSTER_BG or COLOR_SEED_BG)))

	local card = Instance.new("TextButton")
	card.LayoutOrder = order
	card.BackgroundColor3 = baseColor
	card.AutoButtonColor = false
	card.Text = ""
	card.Selectable = false -- จอยเลือกที่ปุ่ม "ใช้" แทน (การ์ดกดแล้วไม่ทำอะไร)
	card.Parent = scrollFrame
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	if isRod or isPetRod then
		card.Activated:Connect(function() showRodInfo(tool) end) -- คลิกการ์ดเบ็ด = ดูรายละเอียด (ปุ่ม "ใช้" แยกต่างหาก)
	end

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = isPending and COLOR_PENDING_HIGHLIGHT or COLOR_BROWN
	cardStroke.Thickness = isPending and 4 or 2
	cardStroke.Parent = card
	RarityFrame.Apply(card, RarityFrame.GetToolRarity(tool), 10) -- กรอบสีตามระดับ (ปลา)


	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, 16)
	strip.BackgroundColor3 = (isJunk and Color3.fromRGB(150, 115, 80)) or (isFish and COLOR_FISH_STRIP) or (isRod and COLOR_ROD_STRIP) or (isBait and COLOR_BAIT_STRIP)
		or (isPetFood and COLOR_PETFOOD_STRIP or (isProduce and COLOR_PRODUCE_STRIP or (isBooster and COLOR_BOOSTER_STRIP or COLOR_SEED_STRIP)))
	strip.BorderSizePixel = 0
	strip.Parent = card

	local stripLabel = Instance.new("TextLabel")
	stripLabel.Size = UDim2.new(1, -18, 1, 0)
	stripLabel.BackgroundTransparency = 1
	stripLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	stripLabel.TextScaled = true
	stripLabel.Font = Enum.Font.GothamBold
	if tool:GetAttribute("IsStealHand") then
		-- ตะกร้อขโมย (สวนผลไม้ เฟส 3, เดิมมือขโมย) 2026-10-27
		local bandit = tool:GetAttribute("StealTier") == "Bandit" -- ตะกร้อจอมโจร 2026-11-02 (คราฟที่โต๊ะช่างนากน้อย ขโมยไวขึ้น)
		if bandit then
			stripLabel.Text = LANG == "th" and "🦝 ตะกร้อจอมโจร" or "🦝 Bandit picker"
			strip.BackgroundColor3 = Color3.fromRGB(45, 40, 50)
			if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = Color3.fromRGB(250, 236, 190) end
		else
			stripLabel.Text = LANG == "th" and "🧺 ตะกร้อขโมย" or "🧺 Fruit picker"
			strip.BackgroundColor3 = Color3.fromRGB(160, 120, 55)
			if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = Color3.fromRGB(245, 232, 200) end
		end
	elseif tool:GetAttribute("IsOrchardTool") then
		-- ขวาน / บัวรดน้ำ (สวนผลไม้ แจกฟรี) 2026-11-02
		local can = tool:GetAttribute("OrchardToolId") == "Can"
		stripLabel.Text = can and (LANG == "th" and "🚿 บัวรดน้ำ" or "🚿 Watering can") or (LANG == "th" and "🪓 ขวาน" or "🪓 Axe")
		strip.BackgroundColor3 = can and Color3.fromRGB(70, 160, 190) or Color3.fromRGB(120, 90, 60)
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = can and Color3.fromRGB(215, 240, 245) or Color3.fromRGB(238, 225, 210) end
	elseif tool:GetAttribute("IsKrathong") then
		-- กระทง (ลอยกระทง) 2026-11-07
		local kid = tool:GetAttribute("KrathongId")
		local kdef = KrathongConfig.Types[kid]
		stripLabel.Text = (kdef and kdef.Icon or "🌸") .. " " .. KrathongConfig.Name(kid, LANG == "th" and "th" or "en")
		strip.BackgroundColor3 = kdef and kdef.Strip or Color3.fromRGB(230, 110, 160)
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = kdef and kdef.Bg or Color3.fromRGB(255, 228, 240) end
	elseif tool:GetAttribute("IsSign") then
		-- ป้ายเขียนข้อความ (แท็บอุปกรณ์) 2026-11-14
		stripLabel.Text = LANG == "th" and "📝 ป้ายไม้" or "📝 Sign"
		strip.BackgroundColor3 = Color3.fromRGB(150, 105, 60)
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = Color3.fromRGB(240, 225, 200) end
	elseif tool:GetAttribute("IsOrchardMat") then
		-- ท่อนไม้ / ปุ๋ยไม้ผล (สวนผลไม้) 2026-11-02
		local fert = tool:GetAttribute("MatId") == "Fertilizer"
		stripLabel.Text = fert and (LANG == "th" and "🌱 ปุ๋ยไม้ผล" or "🌱 Fertilizer") or (LANG == "th" and "🌲 ท่อนไม้" or "🌲 Log") -- 🪵 ไม่มีในฟอนต์ Roblox (ขึ้นกล่อง)
		strip.BackgroundColor3 = fert and Color3.fromRGB(110, 170, 70) or Color3.fromRGB(140, 95, 55)
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = fert and Color3.fromRGB(228, 245, 210) or Color3.fromRGB(240, 225, 205) end
	elseif tool:GetAttribute("IsSlapHand") then
		-- มือตบ (สวนผลไม้) 2026-10-29
		stripLabel.Text = LANG == "th" and "🖐️ มือตบ" or "🖐️ Slap hand"
		strip.BackgroundColor3 = Color3.fromRGB(235, 110, 140)
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = Color3.fromRGB(255, 228, 234) end
	elseif isOrchardFruit or isOrchardSeed then
		stripLabel.Text = isOrchardFruit and (LANG == "th" and "🌳 ผลไม้" or "🌳 Fruit") or (LANG == "th" and "🌳 เมล็ดไม้" or "🌳 Tree seed")
	elseif isProduce or isPetFood or isFish or isBait then
		local star = tool:GetAttribute("Star") or 1
		stripLabel.Text = isJunk and (LANG == "th" and "🗑️ ขยะ" or "🗑️ Junk") or ((isBait and "🐛★" or "★") .. star)
		-- ผักกลายพันธุ์ (2026-10-30): แถบสีตามแบบ + ไอคอนนำหน้าดาว
		local mutation = MutationConfig.Get(tool:GetAttribute("Mutation"))
		if mutation then
			stripLabel.Text = MutationConfig.Label(tool:GetAttribute("Mutation"), LANG) .. " ★" .. star
			strip.BackgroundColor3 = mutation.color
		end
	elseif isRod then
		-- เบ็ด: ไอคอน + ชื่อรุ่น สีตามรุ่น (แยกคันได้ง่าย)
		local rodId = tool:GetAttribute("RodId")
		local rod = FishingConfig.Rods[rodId]
		local style = FishingConfig.GetRodStyle(rodId)
		stripLabel.Text = rod and (rod.Icon .. " " .. FishingConfig.RodShort(rodId, LANG)) or "🎣"
		strip.BackgroundColor3 = style.Strip
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = style.Bg end
	elseif isPetRod then
		-- เบ็ดนาก: แถบสีตามคัน ชื่อ + 🦦 (กด "ใช้" = ให้นากถือ)
		local petRodId = tool:GetAttribute("PetRodId")
		local strips = { Shell = Color3.fromRGB(110, 190, 220), Starfish = Color3.fromRGB(240, 140, 100) }
		local bgs = { Shell = Color3.fromRGB(215, 240, 250), Starfish = Color3.fromRGB(255, 225, 210) }
		strip.BackgroundColor3 = strips[petRodId] or COLOR_ROD_STRIP
		if not isCurrentlyEquipped(tool) then card.BackgroundColor3 = bgs[petRodId] or COLOR_ROD_BG end
		local short = petRodId == "Shell" and (LANG == "th" and "หอยน้อย" or "Shell") or petRodId == "Starfish" and (LANG == "th" and "ดาวทะเล" or "Starfish") or ""
		stripLabel.Text = "🦦 " .. short
	elseif isBooster then
		stripLabel.Text = "🍀"
	else
		stripLabel.Text = "🌱"
	end
	stripLabel.Parent = strip
	local stripSizeConstraint = Instance.new("UITextSizeConstraint")
	stripSizeConstraint.MaxTextSize = 11
	stripSizeConstraint.Parent = stripLabel

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, -58)
	iconLabel.Position = UDim2.new(0, 0, 0, 16)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = getToolIconText(tool)
	iconLabel.TextScaled = true
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.Parent = card
	if ItemPreview.Create(iconLabel, ItemPreview.GetToolModelName(tool)) then
		iconLabel.Text = ""
	end

	-- เบ็ดสำหรับสัตว์เลี้ยง: ป้ายอุ้งเท้า 🐾 มุมขวาบนของรูปเบ็ด ให้แยกจากเบ็ดของผู้เล่นได้ทันที (2026-10-14 ผู้ใช้ขอ)
	if isPetRod then
		local pawBadge = Instance.new("TextLabel")
		pawBadge.Name = "PetRodBadge"
		pawBadge.AnchorPoint = Vector2.new(1, 0)
		pawBadge.Position = UDim2.new(1, -4, 0, 20)
		pawBadge.Size = UDim2.new(0, 24, 0, 24)
		pawBadge.BackgroundColor3 = Color3.fromRGB(255, 221, 232)
		pawBadge.Text = "🐾"
		pawBadge.TextSize = 15
		pawBadge.Font = Enum.Font.GothamBold
		pawBadge.ZIndex = 4
		pawBadge.Parent = card
		Instance.new("UICorner", pawBadge).CornerRadius = UDim.new(1, 0)
		local pawStroke = Instance.new("UIStroke")
		pawStroke.Color = Color3.fromRGB(214, 110, 150)
		pawStroke.Thickness = 1.5
		pawStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- ขอบรอบป้าย ไม่ใช่รอบตัวอักษร
		pawStroke.Parent = pawBadge
	end

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(1, 0, 0, 16)
	countLabel.Position = UDim2.new(0, 0, 1, -42)
	countLabel.BackgroundTransparency = 1
	countLabel.Text = "x" .. count
	countLabel.TextColor3 = COLOR_TEXT_DARK
	countLabel.TextScaled = true
	countLabel.Font = Enum.Font.GothamBold
	countLabel.Parent = card
	cardCountLabels[tool] = countLabel
	local countSizeConstraint = Instance.new("UITextSizeConstraint")
	countSizeConstraint.MaxTextSize = 13
	countSizeConstraint.Parent = countLabel

	-- ปุ่ม "ใช้" ใต้การ์ด: เอาไอเทมลงแถบ 6 ช่อง (ผู้เล่นขอ 2026-10-01 แทนคลิกการ์ดแล้วถือในมือ + 🔀/ลากวาง)
	-- เบ็ด = ช่อง 6 (สลับกับเบ็ดเดิม) / เต็มทุกช่อง = แจ้งเตือน / เอาออกจากแถบ = ปุ่ม × บนช่องตอนเปิดกระเป๋า
	local useButton = Instance.new("TextButton")
	useButton.Name = "UseButton"
	useButton.AnchorPoint = Vector2.new(0.5, 1)
	useButton.Position = UDim2.new(0.5, 0, 1, -4)
	useButton.Size = UDim2.new(1, -8, 0, 22)
	useButton.BackgroundColor3 = Color3.fromRGB(110, 185, 90)
	useButton.Text = LANG == "th" and "ใช้" or "Use"
	useButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	useButton.TextSize = 14
	useButton.Font = Enum.Font.GothamBold
	useButton.AutoButtonColor = true
	useButton.Selectable = true
	useButton.ZIndex = 3
	useButton.Parent = card
	Instance.new("UICorner", useButton).CornerRadius = UDim.new(0, 8)
	useButton.SelectionGained:Connect(function()
		cardStroke.Color = Color3.fromRGB(60, 160, 255)
		cardStroke.Thickness = 4
	end)
	useButton.SelectionLost:Connect(function()
		cardStroke.Color = COLOR_BROWN
		cardStroke.Thickness = 2
	end)
	useButton.Activated:Connect(function()
		useTool(tool)
	end)

	-- ปุ่มดาวมุมขวาบน: ติดดาว = กันขาย (และกันใช้ทำอาหารสัตว์/เหยื่อสำหรับผลผลิต/ปลาที่รองรับ) กดซ้ำ = เอาดาวออก
	if (isProduce or isFish) and starRemote then
		local starButton = Instance.new("TextButton")
		starButton.Name = "StarButton"
		starButton.AnchorPoint = Vector2.new(1, 0)
		starButton.Position = UDim2.new(1, -4, 0, 20)
		starButton.Size = UDim2.new(0, 24, 0, 24)
		starButton.Text = "⭐"
		starButton.TextSize = 15
		starButton.Font = Enum.Font.GothamBold
		starButton.AutoButtonColor = false
		starButton.Selectable = true
		starButton.ZIndex = 4
		starButton.Parent = card
		Instance.new("UICorner", starButton).CornerRadius = UDim.new(1, 0)
		paintStarButton(starButton, tool)
		cardStarButtons[tool] = starButton
		starButton.SelectionGained:Connect(function()
			cardStroke.Color = Color3.fromRGB(60, 160, 255)
			cardStroke.Thickness = 4
		end)
		starButton.SelectionLost:Connect(function()
			cardStroke.Color = COLOR_BROWN
			cardStroke.Thickness = 2
		end)
		starButton.Activated:Connect(function()
			local newValue = tool:GetAttribute("Starred") ~= true
			starRemote:FireServer(tool, newValue)
			-- ไม่ตั้งค่าเองฝั่งเรา: รอเซิร์ฟเวอร์ตั้งแล้ว Attribute จะส่งกลับมาเอง ปุ่มจะไม่โชว์ว่าติดแล้วถ้าเซิร์ฟเวอร์ปฏิเสธ
			local message
			if isJunk then
				message = LANG == "th" and (newValue and "⭐ ติดดาวแล้ว ขยะกองนี้จะไม่ถูกขาย" or "เอาดาวออกแล้ว ขยะกองนี้ขายได้ปกติ")
					or (newValue and "⭐ Starred: this junk stack won't be sold" or "Star removed: this junk stack can be sold")
			else
				message = LANG == "th" and (newValue and "⭐ ติดดาวแล้ว ไม่ถูกขายหรือใช้ทำอาหาร/เหยื่อ" or "เอาดาวออกแล้ว ขายได้ปกติ")
					or (newValue and "⭐ Starred: it won't be sold or used for pet food/bait" or "Star removed, it can be sold normally")
			end
			showNotice(message)
		end)
		tool:GetAttributeChangedSignal("Starred"):Connect(function() paintStarButton(starButton, tool) end)
	end

	return card, useButton
end

-- เล่นด้วยจอยอยู่ไหม (ดูจากอินพุตล่าสุด) บนเมาส์/มือถือไม่ต้องตั้ง SelectedObject ไม่งั้นขึ้นกรอบฟ้าค้างที่การ์ดแรก
local function isUsingGamepad()
	return UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
end

-- isOpening = true ตอนเพิ่งเปิดกระเป๋า (ให้จอยเริ่มที่การ์ดแรก) ส่วนการรีเฟรชทุก 0.5 วินาทีจะคงการ์ดที่จอยเลือกอยู่ไว้
-- (เดิมเลือกการ์ดแรกทุกครั้งที่รีเฟรช เลื่อนจอยไปการ์ดอื่นแล้วโดนดีดกลับมาที่การ์ดแรก)
local cardTools = {} -- [card] = tool ของรอบที่วาดล่าสุด
-- วาดการ์ดใหม่เฉพาะตอนรายการเปลี่ยนจริง (เดิมลบ-สร้างใหม่ทุก 0.5 วิ รูป 3D ในการ์ดโหลดใหม่ทุกรอบ = กระพริบ/ช่องว่าง โดยเฉพาะแท็บปลา)
local lastLayoutKey = nil
local toolIds = setmetatable({}, { __mode = "k" }) -- [tool] = เลขประจำตัว (ไว้ทำ key)
local nextToolId = 0
local function toolId(tool)
	local id = toolIds[tool]
	if not id then
		nextToolId += 1
		id = nextToolId
		toolIds[tool] = id
	end
	return id
end

-- ============ แท็บสัตว์ขี่ / ของตกแต่ง (2026-10-16) ============
-- อ่านจาก Attribute ที่ MountOwnership ตั้ง (MountOwned_/MountAccOwned_/MountFurnOwned_, RidingMount, MountAccessory, PlacedFurniture)
-- สัตว์ขี่: ขี่ / ลง · ของแต่ง: ใส่ / ถอด (MountRequest) · ของตกแต่ง: วาง / เก็บ (FurnitureRequest)
local mountRequest = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("MountRequest", 10)
local furnRequest -- สร้างโดย FurnitureService
local mountBusy = false
local function mountCall(remoteName, action, arg)
	if mountBusy then return end
	local remote = remoteName == "furn" and (furnRequest or ReplicatedStorage.RemoteEvents:FindFirstChild("FurnitureRequest"))
		or remoteName == "orchard" and ReplicatedStorage.RemoteEvents:FindFirstChild("OrchardRequest") -- ประดับหลัง
		or mountRequest
	if remoteName == "furn" then furnRequest = remote end
	if not remote then return end
	mountBusy = true
	local ok, res = pcall(function() return remote:InvokeServer(action, arg) end)
	mountBusy = false
	if not ok or type(res) ~= "table" then
		showNotice(LANG == "th" and "เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง" or "Connection failed. Try again.")
	elseif not res.ok and res.message then
		showNotice(res.message)
	end
	lastLayoutKey = nil
	if refreshInventory then refreshInventory(false) end
end

-- ของตกแต่ง (2026-10-16 ผู้ใช้ขอ): ปุ่ม "ใช้" = ขอ Tool จากเซิร์ฟเวอร์ แล้วเอาลงแถบช่องด่วน · ถือ Tool = ไกด์วาง (FurniturePlacer)
local function findFurnTool(furnId)
	for _, where in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
		if where then
			for _, t in ipairs(where:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("IsFurniture") and t:GetAttribute("FurnId") == furnId then return t end
			end
		end
	end
	return nil
end

local function useFurniture(furnId)
	if mountBusy then return end
	local tool = findFurnTool(furnId)
	if not tool then
		local remote = furnRequest or ReplicatedStorage.RemoteEvents:FindFirstChild("FurnitureRequest")
		furnRequest = remote
		if not remote then return end
		mountBusy = true
		local ok, res = pcall(function() return remote:InvokeServer("tool", furnId) end)
		mountBusy = false
		if not ok or type(res) ~= "table" or not res.ok then
			showNotice((ok and type(res) == "table" and res.message) or (LANG == "th" and "เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง" or "Connection failed. Try again."))
			return
		end
		local deadline = os.clock() + 3
		repeat
			task.wait(0.05)
			tool = findFurnTool(furnId)
		until tool or os.clock() > deadline
		if not tool then return end
	end
	local okUse = HotbarState.UseTool(tool)
	if not okUse then
		showNotice(LANG == "th" and "⚠️ แถบเต็มทั้ง 12 ช่องแล้ว กด × ที่ช่องเพื่อเก็บของคืนกระเป๋าก่อน" or "⚠️ All 12 hotbar slots are full. Tap × on a slot to put an item back first.") -- 2026-11-15 เดิม "แถบ 6 ช่อง"
		return
	end
	showNotice(LANG == "th" and "🪑 อยู่ในแถบช่องด่วนแล้ว กดที่ช่องเพื่อถือ แล้วเลือกจุดวาง" or "🪑 It's in your hotbar. Tap the slot to hold it, then pick a spot.")
	lastLayoutKey = nil
	if refreshInventory then refreshInventory(false) end
end

local function mountTabEntries()
	local list = {}
	local function add(kind, tbl, attr)
		for id, def in pairs(tbl) do
			if player:GetAttribute(attr .. id) == true then table.insert(list, { id = id, def = def, kind = kind }) end
		end
	end
	if activeCategory == "mount" then
		add("mount", MountConfig.Mounts, "MountOwned_")
		add("acc", MountConfig.Accessories, "MountAccOwned_")
	elseif activeCategory == "back" then
		local order = 0
		for _, it in pairs(BACK_ITEMS) do
			if player:GetAttribute("HelpBackOwned_" .. it.Id) == true then
				order += 1
				table.insert(list, { id = it.Id, kind = "back", def = { Icon = it.Icon, DisplayName = it.NameTh, DisplayNameEn = it.NameEn, Rarity = "Kindness", Order = it.Price or order } })
			end
		end
	else
		add("furn", MountConfig.Furniture, "MountFurnOwned_")
	end
	table.sort(list, function(a, b)
		if a.kind ~= b.kind then return a.kind == "mount" end
		return (a.def.Order or 0) < (b.def.Order or 0)
	end)
	return list
end

local function createMountCard(entry, order)
	local def, id, kind = entry.def, entry.id, entry.kind
	local rarity = MountConfig.Rarities[def.Rarity] or MountConfig.Rarities.Common
	local active
	if kind == "mount" then active = player:GetAttribute("RidingMount") == id
	elseif kind == "acc" then active = player:GetAttribute("MountAccessory") == id
	elseif kind == "back" then active = player:GetAttribute("HelpBack") == id
	else active = player:GetAttribute("PlacedFurniture") == id end

	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = active and COLOR_SLOT_EQUIPPED or Color3.fromRGB(240, 232, 250)
	card.Parent = scrollFrame
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = active and COLOR_PENDING_HIGHLIGHT or rarity.Color
	cardStroke.Thickness = active and 3 or 2
	cardStroke.Parent = card

	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, 16)
	strip.BackgroundColor3 = rarity.Color
	strip.BorderSizePixel = 0
	strip.Parent = card
	local stripLabel = Instance.new("TextLabel")
	stripLabel.Size = UDim2.new(1, -4, 1, 0)
	stripLabel.Position = UDim2.new(0, 2, 0, 0)
	stripLabel.BackgroundTransparency = 1
	stripLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	stripLabel.TextStrokeTransparency = 0.6
	stripLabel.TextScaled = true
	stripLabel.Font = Enum.Font.GothamBold
	local kindText = kind == "acc" and (LANG == "th" and "🎀 ของแต่ง" or "🎀 Accessory")
		or kind == "back" and (LANG == "th" and "🎒 ประดับหลัง" or "🎒 Back")
		or (LANG == "th" and rarity.Name or rarity.NameEn)
	stripLabel.Text = kindText
	stripLabel.Parent = strip
	local stripMax = Instance.new("UITextSizeConstraint") stripMax.MaxTextSize = 11 stripMax.Parent = stripLabel

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, -58)
	iconLabel.Position = UDim2.new(0, 0, 0, 16)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = def.Icon or "?"
	iconLabel.TextScaled = true
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.Parent = card
	local previewFolder = kind == "back" and ReplicatedStorage:FindFirstChild("OrchardBackPreviews") or ReplicatedStorage:FindFirstChild("MountPreviewModels")
	if ItemPreview.Create(iconLabel, id, nil, previewFolder) then iconLabel.Text = "" end

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -4, 0, 16)
	nameLabel.Position = UDim2.new(0, 2, 1, -42)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = LANG == "th" and def.DisplayName or def.DisplayNameEn
	nameLabel.TextColor3 = COLOR_TEXT_DARK
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Parent = card
	local nameMax = Instance.new("UITextSizeConstraint") nameMax.MaxTextSize = 11 nameMax.Parent = nameLabel

	local text, color, handler
	if kind == "mount" then
		text = active and (LANG == "th" and "ลง" or "Get off") or (LANG == "th" and "ขี่" or "Ride")
		handler = function() if active then mountCall("mount", "dismount") else mountCall("mount", "ride", id) end end
	elseif kind == "acc" then
		text = active and (LANG == "th" and "ถอด" or "Remove") or (LANG == "th" and "ใส่" or "Wear")
		handler = function() mountCall("mount", "accessory", active and "" or id) end
	elseif kind == "back" then
		text = active and (LANG == "th" and "ถอด" or "Remove") or (LANG == "th" and "ใส่" or "Wear")
		handler = function() mountCall("orchard", "helpShopEquip", { back = (not active) and id or false }) end
	else
		-- วางอยู่ = เก็บ · อยู่ในแถบช่องด่วนแล้ว = "อยู่ช่อง N" (กดแล้วถือเลย) · ยังไม่อยู่ = ใช้
		local furnTool = findFurnTool(id)
		local slot = furnTool and HotbarState.FindSlotOf(furnTool)
		if active then
			text = LANG == "th" and "เก็บ" or "Pick up"
			handler = function() mountCall("furn", "pickup") end
		elseif slot then
			text = LANG == "th" and "ถือ" or "Hold" -- อยู่ช่องไหนดูได้จากแถบด้านล่าง (การ์ดแคบ ใส่เลขช่องแล้วล้น)
			handler = function()
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid and furnTool.Parent then humanoid:EquipTool(furnTool) end
				showNotice(LANG == "th" and "🪑 ถืออยู่ เลือกจุดวางได้เลย" or "🪑 Holding it, pick a spot")
			end
		else
			text = LANG == "th" and "ใช้" or "Use"
			handler = function() task.spawn(useFurniture, id) end
		end
	end
	color = active and Color3.fromRGB(215, 140, 80) or Color3.fromRGB(110, 185, 90)

	local useButton = Instance.new("TextButton")
	useButton.Name = "UseButton"
	useButton.AnchorPoint = Vector2.new(0.5, 1)
	useButton.Position = UDim2.new(0.5, 0, 1, -4)
	useButton.Size = UDim2.new(1, -8, 0, 22)
	useButton.BackgroundColor3 = color
	useButton.Text = text
	useButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	useButton.TextSize = 14
	useButton.Font = Enum.Font.GothamBold
	useButton.AutoButtonColor = true
	useButton.Selectable = true
	useButton.ZIndex = 3
	useButton.Parent = card
	Instance.new("UICorner", useButton).CornerRadius = UDim.new(0, 8)
	useButton.SelectionGained:Connect(function() cardStroke.Color = Color3.fromRGB(60, 160, 255) cardStroke.Thickness = 4 end)
	useButton.SelectionLost:Connect(function()
		cardStroke.Color = active and COLOR_PENDING_HIGHLIGHT or rarity.Color
		cardStroke.Thickness = active and 3 or 2
	end)
	useButton.Activated:Connect(handler)
	return card, useButton
end

function renderMountTab(isOpening)
	local entries = mountTabEntries()
	local keyParts = { activeCategory, tostring(player:GetAttribute("RidingMount")), tostring(player:GetAttribute("MountAccessory")), tostring(player:GetAttribute("PlacedFurniture")), tostring(player:GetAttribute("HelpBack")) }
	for _, e in ipairs(entries) do
		local slotPart = ""
		if e.kind == "furn" then
			local t = findFurnTool(e.id)
			slotPart = t and tostring(HotbarState.FindSlotOf(t) or "b") or ""
		end
		table.insert(keyParts, e.id .. slotPart)
	end
	local layoutKey = table.concat(keyParts, ",")
	if not isOpening and layoutKey == lastLayoutKey then return end
	local selectedName = GuiService.SelectedObject and GuiService.SelectedObject:GetAttribute("MountEntry")
	lastLayoutKey = layoutKey
	cardTools = {}
	cardCountLabels = {}
	cardStarButtons = {}
	clearGrid()
	local first, previous
	for i, e in ipairs(entries) do
		local _, button = createMountCard(e, i)
		button:SetAttribute("MountEntry", e.id)
		if i == 1 then first = button end
		if e.id == selectedName then previous = button end
	end
	emptyLabel.Visible = #entries == 0
	if #entries == 0 then
		emptyLabel.Text = activeCategory == "back"
			and (LANG == "th" and "ยังไม่มีประดับหลัง แลกได้ที่ร้านแลกน้ำใจ 💚" or "No back items yet. Get them at the Kindness Shop 💚")
			or activeCategory == "mount"
			and (LANG == "th" and "ยังไม่มีสัตว์ขี่ สุ่มได้ที่ตู้สุ่มสัตว์ขี่" or "No mounts yet. Roll at the mount machine.")
			or (LANG == "th" and "ยังไม่มีที่นั่ง สุ่มได้ที่ตู้สุ่มสัตว์ขี่" or "No seats yet. Roll at the mount machine.")
	end
	if isOpening then scrollFrame.CanvasPosition = Vector2.new(0, 0) end
	if not isUsingGamepad() then return end
	if previous then GuiService.SelectedObject = previous
	elseif first and isOpening then GuiService.SelectedObject = first end
end

function refreshInventory(isOpening)
	local selected = GuiService.SelectedObject
	local selectedTool = selected and cardTools[selected]

	local tools = {}
	-- ของตกแต่ง (IsFurniture) ไม่โชว์เป็นการ์ดทั่วไป อยู่ในแท็บ 🪑 ของตกแต่งอย่างเดียว
	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and not item:GetAttribute("IsFurniture") then table.insert(tools, item) end
		end
	end

	local character = player.Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") and not item:GetAttribute("IsFurniture") then table.insert(tools, item) end
		end
	end

	table.sort(tools, toolSortLess)

	-- นับจำนวนชิ้นแต่ละหมวดไปแสดงบนแท็บ (เฉพาะของที่แสดงในกระเป๋า ไม่นับที่อยู่ในแถบ 6 ช่อง)
	-- สร้างตัวนับจากรายชื่อแท็บ (เพิ่มแท็บใหม่แล้วไม่ต้องมาแก้ตรงนี้)
	local counts = {}
	for _, tab in ipairs(CATEGORY_TABS) do counts[tab.id] = 0 end
	for _, tool in ipairs(tools) do
		if not HotbarState.IsAssigned(tool) then
			local cat = getCategory(tool)
			if counts[cat] then counts[cat] += 1 end
		end
	end
	if counts.mount then
		for id in pairs(MountConfig.Mounts) do if player:GetAttribute("MountOwned_" .. id) == true then counts.mount += 1 end end
		for id in pairs(MountConfig.Accessories) do if player:GetAttribute("MountAccOwned_" .. id) == true then counts.mount += 1 end end
		for id in pairs(MountConfig.Furniture) do if player:GetAttribute("MountFurnOwned_" .. id) == true then counts.furn += 1 end end
	end
	if counts.back then
		for id in pairs(BACK_ITEMS) do if player:GetAttribute("HelpBackOwned_" .. id) == true then counts.back += 1 end end
	end
	for _, tab in ipairs(CATEGORY_TABS) do
		local button = categoryButtons[tab.id]
		if button then
			button.Text = tabText(tab) .. " (" .. counts[tab.id] .. ")"
		end
	end

	if activeCategory == "mount" or activeCategory == "furn" or activeCategory == "back" then
		renderMountTab(isOpening)
		return
	end

	-- รายการที่จะแสดง + key ของหน้าตา (ไม่รวมจำนวน) ถ้าเหมือนรอบก่อน = อัปเดตแค่ตัวเลขจำนวน ไม่วาดใหม่
	local shown = {}
	local keyParts = { activeCategory, tostring(HotbarState.GetPending() and toolId(HotbarState.GetPending()) or 0) }
	for _, tool in ipairs(tools) do
		if not HotbarState.IsAssigned(tool) and getCategory(tool) == activeCategory then
			table.insert(shown, tool)
			table.insert(keyParts, toolId(tool) .. (isCurrentlyEquipped(tool) and "e" or ""))
		end
	end
	local layoutKey = table.concat(keyParts, ",")
	if not isOpening and layoutKey == lastLayoutKey then
		for _, tool in ipairs(shown) do
			local label = cardCountLabels[tool]
			if label then label.Text = "x" .. (tool:GetAttribute("Count") or 1) end
		end
		return
	end
	lastLayoutKey = layoutKey
	cardTools = {}
	cardCountLabels = {}
	cardStarButtons = {}
	clearGrid()

	-- ไม่โชว์ไอเทมที่ถูกจัดอยู่ในแถบ 6 ช่องหลักแล้ว กันไม่ให้ซ้ำ/ล้น + กรองตามหมวดที่เลือก
	local firstCard = nil
	local previousCard = nil
	local order = 0
	for _, tool in ipairs(shown) do
		order += 1
		local _, useButton = createItemCard(tool, order)
		cardTools[useButton] = tool -- จอยเลือกที่ปุ่ม "ใช้"
		if useButton then useButton:SetAttribute("GuideTool", tool:GetAttribute("IsStealHand") and "Picker" or (tool:GetAttribute("IsOrchardSeed") and tool:GetAttribute("FruitKind") == "Mango" and "Seed") or tool:GetAttribute("OrchardToolId")) end -- "Seed" = เมล็ดมะม่วง (บทสวน ขั้นปลูก 2026-11-17) -- 2026-11-17 บทสวนมะม่วง: NewPlayerGuide ไฮไลต์ปุ่ม "ใช้" ตะกร้อ / บัวรดน้ำ
		if order == 1 then firstCard = useButton end
		if tool == selectedTool then previousCard = useButton end
	end

	emptyLabel.Visible = order == 0
	emptyLabel.Text = Localization.T("Inventory_Empty", LANG) -- แท็บสัตว์ขี่เปลี่ยนข้อความไว้ คืนค่าเดิม
	if isOpening then
		scrollFrame.CanvasPosition = Vector2.new(0, 0) -- เปิดกระเป๋า/เปลี่ยนหมวด เริ่มที่แถวบนสุด
	end

	if not isUsingGamepad() then return end
	if previousCard then
		GuiService.SelectedObject = previousCard -- คงการ์ดเดิมหลังวาดใหม่
	elseif firstCard and (isOpening or selectedTool) then
		-- เพิ่งเปิด หรือการ์ดที่เลือกอยู่หายไป (ย้ายลงแถบ 6 ช่อง/ใช้หมด) ให้ไปการ์ดแรก
		GuiService.SelectedObject = firstCard
	end
end

-- ============ จอย: เก็บของออกจากแถบ 6 ช่อง ============
-- ในกระเป๋าเลือกได้แค่ปุ่ม "ใช้" (กลุ่มเลือกของกระเป๋า) กด X = ย้ายไปเลือกปุ่ม × บนช่องในแถบ (◀▶ เลือกช่อง · A เก็บคืนกระเป๋า)
-- X / B = กลับมาที่การ์ด / เก็บจนแถบว่าง = กลับเอง
hotbarMode = false
local function hotbarFrameOf()
	local g = playerGui:FindFirstChild("CustomHotbar")
	return g and g:FindFirstChildWhichIsA("Frame")
end
local function firstRemoveButton()
	local frame = hotbarFrameOf()
	if not frame then return nil end
	for i = 1, 9 do
		local slot = frame:FindFirstChild("Slot" .. i)
		local b = slot and slot:FindFirstChild("RemoveButton")
		if b and b.Visible then return b end
	end
	return nil
end
local function padHintText()
	if hotbarMode then
		return LANG == "th" and "🎮 ◀▶ เลือกช่อง · A = เก็บคืนกระเป๋า · X/B = กลับไปที่การ์ด" or "🎮 ◀▶ pick slot · A = put back · X/B = back"
	end
	return LANG == "th" and "🎮 A = ใช้ (ลงแถบ 6 ช่อง) · X = เก็บของจากแถบ · B = ปิด · ช่อง 6 = เบ็ด" or "🎮 A = Use · X = remove from hotbar · B = close · Slot 6 = rod"
end
local function usingPad()
	return UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
end
defaultHint = function()
	if windowMode == "cabinet" and not usingPad() then
		return LANG == "th" and "กดปุ่มตู้ (หรือ N) อีกครั้งเพื่อปิด · สัตว์ขี่: กดขี่ / ลง · ที่นั่ง: กดใช้ = ลงแถบ 6 ช่อง แล้วเลือกจุดวาง"
			or "Tap the cabinet button (or N) again to close · Mounts: Ride / Get off · Seats: Use = add to hotbar, then pick a spot"
	end
	return usingPad() and padHintText() or Localization.T("Inventory_Hint", LANG)
end
setHotbarMode = function(on)
	local frame = hotbarFrameOf()
	if on and not (frame and firstRemoveButton()) then
		showNotice(LANG == "th" and "แถบ 6 ช่องว่างอยู่ ไม่มีของให้เก็บคืน" or "Hotbar is empty")
		return
	end
	hotbarMode = on
	if on then
		pcall(function() GuiService:RemoveSelectionGroup("InventoryGuiSelection") end)
		pcall(function() GuiService:AddSelectionParent("InventoryHotbarSelection", frame) end)
		GuiService.SelectedObject = firstRemoveButton()
	else
		pcall(function() GuiService:RemoveSelectionGroup("InventoryHotbarSelection") end)
		if mainFrame.Visible then
			pcall(function() GuiService:AddSelectionParent("InventoryGuiSelection", mainFrame) end)
			GuiService.SelectedObject = nil
			refreshInventory(true) -- เลือกการ์ดแรกให้
		end
	end
	hintLabel.Text = defaultHint()
end
-- กด × ไปแล้วปุ่มหาย = เลือกปุ่ม × ถัดไป / ไม่เหลือแล้ว = กลับไปที่การ์ด
game:GetService("RunService").Heartbeat:Connect(function()
	if not hotbarMode then return end
	if not mainFrame.Visible then setHotbarMode(false) return end
	local sel = GuiService.SelectedObject
	if not (sel and sel.Parent and sel.Visible and sel.Name == "RemoveButton") then
		local nextButton = firstRemoveButton()
		if nextButton then GuiService.SelectedObject = nextButton else setHotbarMode(false) end
	end
end)
UserInputService.LastInputTypeChanged:Connect(function()
	if hintLabel.TextColor3 ~= Color3.fromRGB(210, 60, 50) then hintLabel.Text = defaultHint() end
end)
mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if mainFrame.Visible then hintLabel.Text = defaultHint() end
end)

-- ร้านค้าเปิดอยู่ = ไม่เปิดกระเป๋าซ้อนข้างหลัง (กด B/Y ตอนอยู่ในร้าน กระเป๋าจะเปิดแล้วแย่งโฟกัสจอยไปที่การ์ดหลังร้าน)
-- กรอบร้านคือ Frame ตัวเดียวใน ShopGui
local function isShopOpen()
	local shopGui = playerGui:FindFirstChild("ShopGui")
	local shopFrame = shopGui and shopGui:FindFirstChildOfClass("Frame")
	return shopFrame ~= nil and shopFrame.Visible
end

-- ปุ่ม 🎒 ไม่ซ่อนตอนกระเป๋าเปิดแล้ว (เหมือนปุ่ม 🐾 เมนูสัตว์เลี้ยง) แถวไอคอนมุมขวาบนจะได้ไม่แหว่ง / กดซ้ำ = ปิดกระเป๋า
-- ตอนเปิดอยู่ ขอบปุ่มเป็นสีทองให้รู้ว่ากระเป๋าเปิดอยู่
local function setPromptOpen(open)
	promptLabel.Visible = true
	local bagOn = open and windowMode == "bag"
	local cabOn = open and windowMode == "cabinet"
	promptStroke.Color = bagOn and Color3.fromRGB(255, 190, 40) or COLOR_BROWN
	promptStroke.Thickness = bagOn and 3 or 2
	if cabinetStroke then
		cabinetStroke.Color = cabOn and Color3.fromRGB(255, 190, 40) or COLOR_BROWN
		cabinetStroke.Thickness = cabOn and 3 or 2
	end
end

-- mode: "bag" (ค่าเริ่มต้น ปุ่ม 🎒 / B / Y) หรือ "cabinet" (ปุ่ม 🗄️) · เปิดอยู่คนละโหมด = สลับโหมด ไม่ปิด
local function toggleInventory(mode)
	mode = mode or "bag"
	if not mainFrame.Visible and isShopOpen() then return end -- ปิดกระเป๋าได้เสมอ แต่ไม่เปิดตอนร้านเปิด
	if not mainFrame.Visible or windowMode ~= mode then
		setWindowMode(mode)
		-- กระเป๋าเริ่มแท็บเมล็ดทุกครั้ง (ผู้ใช้เลือก 2026-10-30) · ตู้ตกแต่งเริ่มแท็บสัตว์ขี่
		activeCategory = mode == "cabinet" and (CABINET_TABS[1] and CABINET_TABS[1].id or "seed") or "seed"
		styleCategoryButtons()
		hintLabel.Text = defaultHint()
		if mainFrame.Visible then
			setPromptOpen(true)
			lastLayoutKey = nil
			refreshInventory(true)
			return
		end
	end
	mainFrame.Visible = not mainFrame.Visible
	setPromptOpen(mainFrame.Visible)
	HotbarState.SetInventoryOpen(mainFrame.Visible) -- แจ้งให้ CustomHotbar รู้ว่ากระเป๋าเปิด/ปิดอยู่ (คุมปุ่ม x)

	if mainFrame.Visible then
		refreshInventory(true)
	else
		GuiService.SelectedObject = nil -- คืนการควบคุมกลับไปที่ตัวละคร
		HotbarState.ClearPending() -- ปิดกระเป๋าแล้วยกเลิกการเลือกไอเทมที่ค้างไว้
	end
end

local function closeInventory()
	if not mainFrame.Visible then return end
	mainFrame.Visible = false
	setPromptOpen(false)
	GuiService.SelectedObject = nil
	HotbarState.SetInventoryOpen(false)
	HotbarState.ClearPending()
end

-- เปิดกระเป๋าที่แท็บที่ต้องการจากสคริปต์อื่น (MountClient: เมนู ☰ → สัตว์ขี่ = แท็บ "mount") 2026-10-16
local openTabEvent = Instance.new("BindableEvent")
openTabEvent.Name = "OpenTab"
openTabEvent.Parent = screenGui
openTabEvent.Event:Connect(function(tabId)
	local isCabinet = false
	for _, t in ipairs(CABINET_TABS) do if t.id == tabId then isCabinet = true end end
	local mode = isCabinet and "cabinet" or "bag"
	if not mainFrame.Visible or windowMode ~= mode then toggleInventory(mode) end
	if categoryButtons[tabId] and mainFrame.Visible then
		activeCategory = tabId
		styleCategoryButtons()
		refreshInventory(true)
	end
end)

closeButton.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
	setPromptOpen(false)
	GuiService.SelectedObject = nil
	HotbarState.SetInventoryOpen(false)
	HotbarState.ClearPending()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if UserInputService:GetFocusedTextBox() then return end
	-- กำลังพิมพ์แชต (ช่องแชตของ Roblox ไม่ใช่ TextBox ของเกม GetFocusedTextBox มองไม่เห็น) = gameProcessed
	-- เดิมพิมพ์ตัว b ในแชตแล้วกระเป๋าเปิด
	if gameProcessed and input.UserInputType == Enum.UserInputType.Keyboard then return end

	if input.KeyCode == Enum.KeyCode.B then
		toggleInventory()
	elseif input.KeyCode == Enum.KeyCode.N and cabinetButton.Visible then
		toggleInventory("cabinet") -- 2026-11-01 ผู้ใช้สั่ง: N เปิด/ปิด 🗄️ ตู้ตกแต่ง (เหมือนกดปุ่ม)
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonY then
		toggleInventory()
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonX and mainFrame.Visible then
		setHotbarMode(not hotbarMode) -- จอย X: สลับไปเลือกปุ่ม × ในแถบ 6 ช่อง (เก็บของคืนกระเป๋า) / กลับมาที่การ์ด
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonB then
		if hotbarMode then
			setHotbarMode(false) -- อยู่ที่แถบ 6 ช่อง: B = กลับมาที่การ์ด
		else
			closeInventory() -- ปุ่ม B บนจอย ปิดกระเป๋าได้เลย (คุ้นเคยกว่า เพราะเกมส่วนใหญ่ใช้ B ปิดเมนู)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if mainFrame.Visible then
			refreshInventory()
		end
	end
end)


-- ============ ปรับตามขนาดจอ ============
-- กระเป๋าต้องจบเหนือแถบ 6 ช่องเสมอ ไม่งั้นบังช่องจนลาก/แตะวางไอเทมลงช่องไม่ได้ (บัคบนมือถือแนวนอน)
-- จอเตี้ย (มือถือแนวนอน) ขยายกระเป๋าออกด้านข้างแทน ให้แถวหนึ่งมีไอเทมมากขึ้น เลื่อนน้อยลง
local BASE_WIDTH, BASE_HEIGHT = 420, 400
local WIDE_MAX_WIDTH = 660
local SHORT_HEIGHT = 330 -- เตี้ยกว่านี้ถือว่าจอเตี้ย ใช้แบบกว้าง
local MIN_HEIGHT = 150
local HOTBAR_GAP = 8

local function getHotbarFrame()
	local hotbarGui = playerGui:FindFirstChild("CustomHotbar")
	local hotbarFrame = hotbarGui and hotbarGui:FindFirstChildWhichIsA("GuiObject")
	if hotbarFrame and hotbarFrame.Visible and hotbarGui.Enabled then return hotbarFrame end
	return nil
end

-- กว้างเต็มจอแนวนอนทุกอุปกรณ์ (ผู้เล่นขอ 2026-09-30 เดิมกว้างสุด 420/660 เห็นของทีละน้อย)
-- ขอบบนอยู่ใต้แถวไอคอนมุมขวาบน (ปุ่ม 🎒 ฯลฯ) ไม่บังปุ่มพวกนั้น / ขอบล่างจบเหนือแถบ 6 ช่องเหมือนเดิม
local SIDE_MARGIN = 12
local FULL_MAX_HEIGHT = 520

local function applyResponsiveLayout()
	local screen = screenGui.AbsoluteSize
	if screen.X < 2 or screen.Y < 2 then return end

	local guiTop = screenGui.AbsolutePosition.Y
	local top = math.min(40, math.floor(screen.Y * 0.04))
	if promptLabel.AbsoluteSize.Y > 0 then
		top = math.max(top, promptLabel.AbsolutePosition.Y + promptLabel.AbsoluteSize.Y + 6 - guiTop)
	end
	local bottom = screen.Y - 12
	local hotbarFrame = getHotbarFrame()
	if hotbarFrame then
		bottom = hotbarFrame.AbsolutePosition.Y - guiTop - HOTBAR_GAP
	end

	local height = math.clamp(bottom - top, MIN_HEIGHT, FULL_MAX_HEIGHT)
	local width = screen.X - SIDE_MARGIN * 2

	mainFrame.Position = UDim2.new(0.5, 0, 0, top)
	mainFrame.Size = UDim2.new(0, width, 0, height)
end

applyResponsiveLayout()
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout)
mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if mainFrame.Visible then applyResponsiveLayout() end
end)
task.spawn(function()
	-- CustomHotbar สร้างและย่อแถบทีหลัง จึงตามตำแหน่ง/ขนาดแถบเสมอ
	local hotbarGui = playerGui:WaitForChild("CustomHotbar", 10)
	local hotbarFrame = hotbarGui and hotbarGui:FindFirstChildWhichIsA("GuiObject")
	if hotbarFrame then
		hotbarFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(applyResponsiveLayout)
		applyResponsiveLayout()
	end
end)

-- กดที่ป้ายนี้ได้โดยตรง (สำคัญมากสำหรับมือถือ/แท็บเล็ตที่ไม่มีปุ่ม B)
promptLabel.Activated:Connect(function()
	toggleInventory("bag")
end)
cabinetButton.Activated:Connect(function()
	toggleInventory("cabinet")
end)