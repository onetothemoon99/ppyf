-- BACKUP 20261210: game.StarterPlayer.StarterPlayerScripts.ActivePetsHud before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- ActivePetsHud: แผงชิดขวากลางจอ บอกว่าตอนนี้พาสัตว์เลี้ยงตัวไหนออกมาอยู่
-- การ์ดละตัว: ภาพ 3D, ชื่อ, ระดับ + เลเวล, แถบความหิว (+ ชีวิตของแมวเก้าชีวิต) ขอบสีตามระดับ (ลับ = สีรุ้ง)
-- ดูจากตัวสัตว์ในฉากที่เป็นของเรา (Attribute OwnerUserId / PetId / PetRarity จาก PetController) ไม่ต้องถามเซิร์ฟเวอร์
-- กดการ์ด = เปิดเมนูสัตว์เลี้ยงไปที่แถวของตัวนั้น (BindableEvent "OpenPetMenu" ที่ PetHelperToggleButton สร้างไว้)
-- แถวล่างของการ์ด: ปุ่มเปิด/ปิดความสามารถ (ส่ง PetAbilityToggle เหมือนเมนู = สลับให้ทุกตัวที่มีความสามารถนั้น)
--   สถานะอ่านจาก Attribute "AbilityOn_<id>" ที่ PetManager ตั้งไว้บนตัวผู้เล่น

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- มือถือ (จอสัมผัสล้วน): หัวข้อแผงเป็นปุ่ม กดซ่อน/แสดงการ์ดสัตว์ + ชามอาหาร (จอเล็ก แผงนี้บังฉากเยอะ) เริ่มแบบซ่อน
-- ตอนซ่อนอยู่ ถ้ามีสัตว์หิวมาก หรือชามอาหารใกล้หมด หัวข้อจะขึ้น ⚠️ เตือน / คอมแสดงเต็มเหมือนเดิม
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local collapsed = IS_MOBILE
local HUNGRY_WARN = 20

local PetRarity = require(ReplicatedStorage:WaitForChild("PetRarity"))
local player = Players.LocalPlayer
local previewFolder = ReplicatedStorage:WaitForChild("PetPreviewModels", 10)

local CARD_W, CARD_H = 196, 88
local petAbilityToggle = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PetAbilityToggle")

-- ชื่อสั้นบนปุ่ม (การ์ดแคบ)
local ABILITY_LABELS = {
	Harvester = "🌾 เก็บ",
	Planter = "🌱 ปลูก",
	Lucky = "🍀 โชค",
	Fisher = "🎣 ตกปลา",
	ScarecrowPlacer = "👻 ปักหุ่น",
	TreasureDigger = "🐾 ขุด",
	KrathongCollector = "🌸 กระทง",
}
local ABILITY_ON = Color3.fromRGB(190, 238, 185)
local ABILITY_ON_STROKE = Color3.fromRGB(80, 170, 80)
local ABILITY_OFF = Color3.fromRGB(230, 224, 222)
local ABILITY_OFF_STROKE = Color3.fromRGB(190, 180, 176)
local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(130, 100, 90)

local gui = Instance.new("ScreenGui")
gui.Name = "ActivePetsHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -12, 0.55, 0)
panel.Size = UDim2.new(0, CARD_W, 0, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundTransparency = 1
panel.Visible = false
panel.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.Parent = panel
local scale = Instance.new("UIScale")
scale.Parent = panel

local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.Y > 2 then scale.Scale = math.clamp(vp.Y / 800, 0.7, 1) end
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local header = Instance.new(IS_MOBILE and "TextButton" or "TextLabel") -- มือถือ: หัวข้อคือปุ่มซ่อน/แสดง
header.Name = "Header"
header.LayoutOrder = 0
header.BackgroundTransparency = 1
header.Size = UDim2.new(1, 0, 0, 18)
header.Font = Enum.Font.GothamBold
header.TextSize = 13
header.TextColor3 = Color3.new(1, 1, 1)
header.TextXAlignment = Enum.TextXAlignment.Right
header.Parent = panel
local headerStroke = Instance.new("UIStroke")
headerStroke.Color = Color3.fromRGB(70, 45, 35)
headerStroke.Thickness = 1.5
headerStroke.Parent = header

local headerGlyph = nil
local headerButton = nil
if IS_MOBILE then
	-- หัวข้อเป็นปุ่มทรงแคปซูล (สีเดียวกับการ์ด) กว้างตามข้อความ ชิดขวา + ลูกศรบอกว่ากดได้
	header.Size = UDim2.new(0, 0, 0, 30)
	header.AutomaticSize = Enum.AutomaticSize.X
	header.TextSize = 17 -- แผงทั้งแผงถูก UIScale ย่อเหลือ ~0.7 บนจอเล็ก
	header.AutoButtonColor = false
	header.Selectable = false
	header.BackgroundColor3 = COLOR_BG
	header.BackgroundTransparency = 0.05
	header.TextColor3 = COLOR_TEXT
	header.TextXAlignment = Enum.TextXAlignment.Left
	headerStroke.Enabled = false
	local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(1, 0); hc.Parent = header
	local hs = Instance.new("UIStroke"); hs.Color = Color3.fromRGB(190, 160, 140); hs.Thickness = 1.5; hs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; hs.Parent = header
	local hp = Instance.new("UIPadding"); hp.PaddingLeft = UDim.new(0, 10); hp.PaddingRight = UDim.new(0, 26); hp.Parent = header
	-- ลูกศรใช้ "›" หมุนเอา (Gotham ไม่มี ▲▼)
	headerGlyph = Instance.new("TextLabel")
	headerGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
	headerGlyph.Position = UDim2.new(1, 13, 0.5, 0)
	headerGlyph.Size = UDim2.new(0, 16, 0, 16)
	headerGlyph.BackgroundTransparency = 1
	headerGlyph.Font = Enum.Font.GothamBold
	headerGlyph.TextSize = 18
	headerGlyph.TextColor3 = COLOR_SUB
	headerGlyph.Text = "›"
	headerGlyph.Parent = header
	headerButton = header

	-- ย้ายแผงขึ้นแถบบน ซ้ายของแถวปุ่มเมนูมุมขวาบน (📖 ⚙ 🐾 🎒 🛒 สูง 44 อยู่ที่ y 12-56 ของ DeviceSafeInsets)
	-- หัวข้ออยู่แนวเดียวกับปุ่ม การ์ดห้อยลงมาด้านล่าง หาปุ่มซ้ายสุดของแถวเอง (ปุ่มมาช้า/เพิ่มลดได้)
	local ROW_CENTER_Y = 34
	local function leftmostTopRightButton()
		local best = nil
		local half = gui.AbsoluteSize.X / 2
		for _, sg in ipairs(player.PlayerGui:GetChildren()) do
			if sg:IsA("ScreenGui") and sg ~= gui and sg.Enabled then
				for _, b in ipairs(sg:GetChildren()) do
					if b:IsA("GuiButton") and b.Visible and b.AbsoluteSize.Y >= 36 and b.AbsoluteSize.Y <= 52
						and b.AbsolutePosition.Y <= 20 and b.AbsolutePosition.X > half then
						best = math.min(best or math.huge, b.AbsolutePosition.X)
					end
				end
			end
		end
		return best
	end
	local function placeTopRight()
		local left = leftmostTopRightButton()
		local rightEdge = (left and (left - gui.AbsolutePosition.X) or (gui.AbsoluteSize.X - 280)) - 8
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Position = UDim2.new(0, rightEdge, 0, ROW_CENTER_Y - 15 * scale.Scale)
	end
	placeTopRight()
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			placeTopRight()
		end
	end)
end

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = obj; return c end
local function text(parent, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

-- ภาพ 3D ของสัตว์ (ใช้สำเนาที่ PetManager เตรียมไว้ให้เมนู) หันหน้ามาทางจอ
local function addPreview(parent, petId)
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.new(0, 54, 0, 54)
	vp.Position = UDim2.new(0, 4, 0, 4)
	vp.BackgroundColor3 = Color3.fromRGB(245, 238, 232)
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Parent = parent
	corner(vp, 10)
	local template = previewFolder and previewFolder:FindFirstChild(petId)
	if not template then
		local t = text(vp, 26, COLOR_TEXT)
		t.Text = "🐾"
		t.Size = UDim2.new(1, 0, 1, 0)
		t.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	local model = template:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
		if d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
	end
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local front = -model:GetPivot().LookVector
	local radius = size.Magnitude / 2
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(cf.Position + front * (radius / math.sin(math.rad(15)) * 0.8) + Vector3.new(0, radius * 0.35, 0), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

local cards = {} -- [petModel] = { frame, fill, hungerText, sub, petId }
local order = 0

local function hungerColor(v)
	return (v > 50 and Color3.fromRGB(110, 200, 90)) or (v > 20 and Color3.fromRGB(240, 190, 60)) or Color3.fromRGB(230, 80, 70)
end

local function refreshCard(card)
	local petId = card.petId
	local tier = PetRarity.Get(card.rarity)
	local hunger = player:GetAttribute("PetHunger_" .. petId) or 100
	card.fill.Size = UDim2.new(math.clamp(hunger / 100, 0, 1), 0, 1, 0)
	card.fill.BackgroundColor3 = hungerColor(hunger)
	card.hungerText.Text = "🍖 " .. math.floor(hunger + 0.5) .. "%"
	local level = player:GetAttribute("PetLevel_" .. petId) or 1
	local extra = ""
	local lives = player:GetAttribute("PetLives_" .. petId)
	if card.maxLives then extra = "  🔮" .. (lives or card.maxLives) .. "/" .. card.maxLives end
	card.sub.Text = tier.DisplayName .. " · Lv." .. level .. extra
	for abilityId, pill in pairs(card.abilityPills) do
		local on = player:GetAttribute("AbilityOn_" .. abilityId) == true
		pill.BackgroundColor3 = on and ABILITY_ON or ABILITY_OFF
		pill.TextColor3 = on and Color3.fromRGB(40, 110, 40) or COLOR_SUB
		pill:FindFirstChildOfClass("UIStroke").Color = on and ABILITY_ON_STROKE or ABILITY_OFF_STROKE
		pill.Text = (ABILITY_LABELS[abilityId] or abilityId) .. (on and " ✓" or "")
	end
end

-- การ์ดชามอาหารอัตโนมัติ (ใต้การ์ดสัตว์) กดแล้วเปิดหน้าต่างชาม (AutoFeederGui) ยังไม่มี Game Pass ก็กดดูได้ (มีปุ่มซื้อในหน้าต่าง)
-- หน้าตาแบบเดียวกับการ์ดสัตว์: ไอคอนชามในวงกลม + ชื่อ + ป้ายสถานะ + แถบปริมาณอาหารในชาม
local AutoFeederConfig = require(ReplicatedStorage:WaitForChild("AutoFeederConfig"))
local FEEDER_ACCENT = Color3.fromRGB(236, 132, 170)

local feederButton = Instance.new("TextButton")
feederButton.Name = "AutoFeeder"
feederButton.LayoutOrder = 10000
feederButton.Size = UDim2.new(0, CARD_W, 0, 50)
feederButton.BackgroundColor3 = COLOR_BG
feederButton.BackgroundTransparency = 0.05
feederButton.Text = ""
feederButton.AutoButtonColor = false
feederButton.Selectable = true -- จอยเลือกได้ (ดูหัวข้อ "จอย" ท้ายไฟล์)
feederButton.Parent = panel
corner(feederButton, 12)
local feederStroke = Instance.new("UIStroke"); feederStroke.Thickness = 2; feederStroke.Color = FEEDER_ACCENT; feederStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; feederStroke.Parent = feederButton
local feederPop = Instance.new("UIScale"); feederPop.Parent = feederButton

-- ไอคอนชามในวงกลมพื้นชมพูอ่อน (ขนาด/ตำแหน่งตรงกับภาพสัตว์ในการ์ดด้านบน)
local feederIcon = Instance.new("Frame")
feederIcon.Size = UDim2.new(0, 40, 0, 40)
feederIcon.Position = UDim2.new(0, 5, 0.5, -20)
feederIcon.BackgroundColor3 = Color3.fromRGB(255, 228, 238)
feederIcon.Parent = feederButton
corner(feederIcon, 20)
local feederEmoji = text(feederIcon, 24, COLOR_TEXT)
feederEmoji.Text = "🥣"
feederEmoji.Size = UDim2.new(1, 0, 1, 0)
feederEmoji.TextXAlignment = Enum.TextXAlignment.Center

local feederTitle = text(feederButton, 13, COLOR_TEXT, true)
feederTitle.Position = UDim2.new(0, 52, 0, 6)
feederTitle.Size = UDim2.new(1, -110, 0, 16)

-- ป้ายสถานะมุมขวาบน (เปิดอยู่ / ปิดอยู่ / ใกล้หมด / ดูเลย)
local feederBadge = Instance.new("TextLabel")
feederBadge.AnchorPoint = Vector2.new(1, 0)
feederBadge.Position = UDim2.new(1, -7, 0, 6)
feederBadge.Size = UDim2.new(0, 52, 0, 16)
feederBadge.Font = Enum.Font.GothamBold
feederBadge.TextSize = 10
feederBadge.Parent = feederButton
corner(feederBadge, 8)

-- แถบปริมาณอาหารในชาม (เต็ม = CAPACITY ถุง)
local feederBar = Instance.new("Frame")
feederBar.Position = UDim2.new(0, 52, 0, 27)
feederBar.Size = UDim2.new(1, -59, 0, 15)
feederBar.BackgroundColor3 = Color3.fromRGB(235, 222, 226)
feederBar.BorderSizePixel = 0
feederBar.Parent = feederButton
corner(feederBar, 8)
local feederFill = Instance.new("Frame")
feederFill.BorderSizePixel = 0
feederFill.Parent = feederBar
corner(feederFill, 8)
local feederFillGrad = Instance.new("UIGradient")
feederFillGrad.Rotation = 90
feederFillGrad.Transparency = NumberSequence.new(0, 0.15)
feederFillGrad.Parent = feederFill
local feederBarText = text(feederBar, 10, Color3.fromRGB(60, 40, 35), true)
feederBarText.Size = UDim2.new(1, 0, 1, 0)
feederBarText.TextXAlignment = Enum.TextXAlignment.Center
feederBarText.ZIndex = 2

local function setBadge(label, bg, fg)
	feederBadge.Text = label
	feederBadge.BackgroundColor3 = bg
	feederBadge.TextColor3 = fg
end

local function updateFeederButton()
	if not player:GetAttribute("HasAutoFeeder") then
		feederTitle.Text = "ชามอาหารอัตโนมัติ"
		setBadge("ดูเลย ›", FEEDER_ACCENT, Color3.new(1, 1, 1))
		feederFill.Size = UDim2.new(0, 0, 1, 0)
		feederBarText.Text = "สัตว์กินเองเมื่อหิว"
		feederStroke.Color = FEEDER_ACCENT
		return
	end
	local food = player:GetAttribute("AutoFeederFood") or 0
	local cap = AutoFeederConfig.CAPACITY
	local on = player:GetAttribute("AutoFeederOn") ~= false
	local low = food <= AutoFeederConfig.LOW_WARNING
	local ratio = AutoFeederConfig.UNLIMITED_CAPACITY and 0 or math.clamp(food / cap, 0, 1)
	feederTitle.Text = "ชามอาหาร"
	feederFill.Size = UDim2.new(ratio, 0, 1, 0)
	feederFill.Visible = food > 0 and not AutoFeederConfig.UNLIMITED_CAPACITY
	feederFill.BackgroundColor3 = not on and Color3.fromRGB(180, 172, 170)
		or (ratio > 0.3 and Color3.fromRGB(110, 200, 90))
		or (low and Color3.fromRGB(230, 80, 70))
		or Color3.fromRGB(240, 190, 60)
	feederBarText.Text = AutoFeederConfig.UNLIMITED_CAPACITY and string.format("🍖 %d ถุง", food) or string.format("🍖 %d / %d ถุง", food, cap)
	if not on then
		setBadge("ปิดอยู่", Color3.fromRGB(230, 224, 222), COLOR_SUB)
		feederStroke.Color = Color3.fromRGB(190, 180, 176)
	elseif low then
		setBadge(food == 0 and "หมดแล้ว!" or "ใกล้หมด!", Color3.fromRGB(255, 225, 222), Color3.fromRGB(200, 60, 55))
		feederStroke.Color = Color3.fromRGB(230, 90, 80)
	else
		setBadge("✓ เปิดอยู่", Color3.fromRGB(205, 240, 198), Color3.fromRGB(40, 110, 40))
		feederStroke.Color = FEEDER_ACCENT
	end
end
feederButton.MouseEnter:Connect(function() TweenService:Create(feederPop, TweenInfo.new(0.12), { Scale = 1.04 }):Play() end)
feederButton.MouseLeave:Connect(function() TweenService:Create(feederPop, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
for _, attr in ipairs({ "HasAutoFeeder", "AutoFeederFood", "AutoFeederOn" }) do
	player:GetAttributeChangedSignal(attr):Connect(updateFeederButton)
end
updateFeederButton()
feederButton.Activated:Connect(function()
	feederPop.Scale = 0.95
	TweenService:Create(feederPop, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local g = player.PlayerGui:FindFirstChild("AutoFeederGui")
	local open = g and g:FindFirstChild("OpenAutoFeeder")
	if open then open:Fire() end
end)

-- แผงมุมขวาบนเปิดอยู่ (เมนูสัตว์เลี้ยง / ร้านค้าสุดพิเศษ / บริจาค) = ซ่อนแผงนี้ไว้ก่อน (อยู่ฝั่งขวาเหมือนกัน บังกันครึ่งๆ ดูรก)
local RIGHT_PANELS = {
	{ gui = "PetMenuGui", frame = "PetMenuFrame" },
	{ gui = "PlantLimitGui", frame = "QuickShopPanel" },
	{ gui = "DonationGui", frame = "DonationPanel" },
}
local rightFrames = {}
local function menuOpen()
	for _, f in ipairs(rightFrames) do
		if f.Visible then return true end
	end
	return false
end

-- ตอนซ่อนแผงอยู่ มีอะไรควรดูไหม (สัตว์หิวมาก / ชามใกล้หมด)
local function needsAttention()
	for _, card in pairs(cards) do
		if (player:GetAttribute("PetHunger_" .. card.petId) or 100) <= HUNGRY_WARN then return true end
	end
	if player:GetAttribute("HasAutoFeeder") and player:GetAttribute("AutoFeederOn") ~= false
		and (player:GetAttribute("AutoFeederFood") or 0) <= AutoFeederConfig.LOW_WARNING then
		return true
	end
	return false
end

local padSuffix = "" -- คำแนะนำปุ่มจอยท้ายหัวข้อ (ตั้งจากส่วนจอยท้ายไฟล์)

local function updateHeader()
	local n = 0
	for _ in pairs(cards) do n += 1 end
	panel.Visible = n > 0 and not menuOpen()
	if IS_MOBILE then
		local warn = collapsed and needsAttention()
		header.Text = (warn and "⚠️ " or "") .. "🐾 สัตว์เลี้ยง (" .. n .. ")" .. padSuffix
		header.TextColor3 = warn and Color3.fromRGB(200, 60, 55) or COLOR_TEXT
		headerGlyph.Rotation = collapsed and 90 or -90
	else
		header.Text = "🐾 สัตว์เลี้ยงที่ใช้อยู่ (" .. n .. ")" .. padSuffix
	end
end

-- ซ่อน/แสดงการ์ดทั้งหมด + ชามอาหาร (หัวข้อยังอยู่เสมอ)
local function applyCollapsed()
	for _, card in pairs(cards) do card.frame.Visible = not collapsed end
	feederButton.Visible = not collapsed
	updateHeader()
end
if headerButton then
	headerButton.Activated:Connect(function()
		collapsed = not collapsed
		applyCollapsed()
	end)
end
for _, attr in ipairs({ "HasAutoFeeder", "AutoFeederFood", "AutoFeederOn" }) do
	player:GetAttributeChangedSignal(attr):Connect(function() if collapsed then updateHeader() end end)
end

local function addCard(model)
	if cards[model] then return end
	local petId = model:GetAttribute("PetId")
	if not petId then return end
	local rarity = model:GetAttribute("PetRarity") or "Common"
	local tier = PetRarity.Get(rarity)
	order += 1

	local frame = Instance.new("Frame")
	frame.Name = "Card_" .. petId
	frame.LayoutOrder = order
	frame.Size = UDim2.new(0, CARD_W, 0, CARD_H)
	frame.BackgroundColor3 = COLOR_BG
	frame.BackgroundTransparency = 0.05
	frame.Visible = not collapsed
	frame.Parent = panel
	corner(frame, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = tier.Order > 1 and 2.5 or 1.5
	stroke.Color = tier.Gradient and Color3.new(1, 1, 1) or tier.Color
	stroke.Parent = frame
	if tier.Gradient then
		local g = Instance.new("UIGradient")
		g.Name = "Rainbow"
		g.Color = tier.Gradient
		g.Parent = stroke
	end

	addPreview(frame, petId)

	local name = text(frame, 14, COLOR_TEXT, true)
	name.Text = model:GetAttribute("PetDisplayName") or petId
	name.Position = UDim2.new(0, 64, 0, 5)
	name.Size = UDim2.new(1, -70, 0, 18)

	local sub = text(frame, 11, tier.Gradient and Color3.fromRGB(150, 70, 190) or tier.Color, true)
	sub.Position = UDim2.new(0, 64, 0, 23)
	sub.Size = UDim2.new(1, -70, 0, 14)

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.new(0, 64, 0, 41)
	barBack.Size = UDim2.new(1, -72, 0, 14)
	barBack.BackgroundColor3 = Color3.fromRGB(225, 215, 210)
	barBack.BorderSizePixel = 0
	barBack.Parent = frame
	corner(barBack, 7)
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.Parent = barBack
	corner(fill, 7)
	local hungerText = text(barBack, 10, Color3.fromRGB(60, 40, 35), true)
	hungerText.Size = UDim2.new(1, 0, 1, 0)
	hungerText.TextXAlignment = Enum.TextXAlignment.Center
	hungerText.ZIndex = 2

	-- ปุ่มใสทับทั้งการ์ด: กดแล้วเปิดเมนูสัตว์เลี้ยง, ชี้แล้วการ์ดขยายนิดๆ
	local click = Instance.new("TextButton")
	click.Name = "Open"
	click.Size = UDim2.new(1, 0, 1, 0)
	click.BackgroundTransparency = 1
	click.Text = ""
	click.ZIndex = 5
	click.Selectable = true
	click.Parent = frame
	local pop = Instance.new("UIScale")
	pop.Parent = frame
	click.MouseEnter:Connect(function() TweenService:Create(pop, TweenInfo.new(0.12), { Scale = 1.04 }):Play() end)
	click.MouseLeave:Connect(function() TweenService:Create(pop, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	click.Activated:Connect(function()
		pop.Scale = 0.95
		TweenService:Create(pop, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local menu = player.PlayerGui:FindFirstChild("PetMenuGui")
		local open = menu and menu:FindFirstChild("OpenPetMenu")
		if open then open:Fire(petId) end
	end)

	-- แถวปุ่มความสามารถ (อยู่เหนือปุ่มใสของการ์ด กดแล้วสลับความสามารถ ไม่เปิดเมนู)
	local abilityPills = {}
	local abilityRow = Instance.new("Frame")
	abilityRow.Name = "Abilities"
	abilityRow.BackgroundTransparency = 1
	abilityRow.Position = UDim2.new(0, 6, 0, 63)
	abilityRow.Size = UDim2.new(1, -12, 0, 20)
	abilityRow.ZIndex = 6
	abilityRow.Parent = frame
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.Padding = UDim.new(0, 4)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = abilityRow
	local abilityIds = string.split(model:GetAttribute("PetAbilities") or "", ",")
	local count = 0
	for _, id in ipairs(abilityIds) do if id ~= "" then count += 1 end end
	for i, abilityId in ipairs(abilityIds) do
		if abilityId ~= "" then
			local pill = Instance.new("TextButton")
			pill.Name = "Ability_" .. abilityId
			pill.LayoutOrder = i + (abilityId == "Lucky" and 100 or 0) -- นำโชคอยู่ท้ายสุดเสมอ
			pill.Size = UDim2.new(1 / math.max(count, 1), -4 * (count - 1) / math.max(count, 1), 1, 0)
			pill.Font = Enum.Font.GothamBold
			pill.TextSize = 11
			pill.AutoButtonColor = true
			pill.Selectable = true
			pill.ZIndex = 7
			pill.Parent = abilityRow
			corner(pill, 10)
			local ps = Instance.new("UIStroke")
			ps.Thickness = 1
			ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			ps.Parent = pill
			if abilityId == "Lucky" then pill.AutoButtonColor = false end -- นำโชคบังคับเปิดตลอด กดไม่ทำอะไร (เซิร์ฟเวอร์ไม่ยอมปิดอยู่แล้ว)
			pill.Activated:Connect(function()
				if abilityId == "Lucky" then return end
				petAbilityToggle:FireServer(abilityId)
			end)
			abilityPills[abilityId] = pill
		end
	end

	cards[model] = {
		abilityPills = abilityPills,
		frame = frame, fill = fill, hungerText = hungerText, sub = sub,
		petId = petId, rarity = rarity, maxLives = model:GetAttribute("NineLives"),
		open = click,
	}
	refreshCard(cards[model])
	updateHeader()
end

local function removeCard(model)
	local card = cards[model]
	if not card then return end
	card.frame:Destroy()
	cards[model] = nil
	updateHeader()
end

local function isMine(obj)
	return obj:IsA("Model") and obj:GetAttribute("OwnerUserId") == player.UserId and obj:GetAttribute("PetId") ~= nil
end

local function check(obj)
	if isMine(obj) then addCard(obj) end
end

for _, obj in ipairs(workspace:GetChildren()) do check(obj) end
workspace.ChildAdded:Connect(function(obj)
	check(obj)
	task.delay(0.5, check, obj) -- เผื่อ Attribute มาถึงช้ากว่าตัวโมเดล
end)
workspace.ChildRemoved:Connect(removeCard)

player.AttributeChanged:Connect(function(attr)
	if attr:match("^AbilityOn_") then -- สถานะความสามารถเปลี่ยน: ทุกการ์ดที่มีความสามารถนั้น
		for _, card in pairs(cards) do refreshCard(card) end
		return
	end
	local petId = attr:match("^PetHunger_(.+)$") or attr:match("^PetLevel_(.+)$") or attr:match("^PetLives_(.+)$")
	if not petId then return end
	if collapsed and attr:match("^PetHunger_") then updateHeader() end
	for _, card in pairs(cards) do
		if card.petId == petId then refreshCard(card) end
	end
end)

-- ขอบสีรุ้งหมุน (ระดับลับ)
local rainbowGate = require(game:GetService("ReplicatedStorage"):WaitForChild("FxThrottle")).Gate() -- ขอบรุ้งหมุน: ต่ำ = น้อยครั้งลง / ต่ำสุด = หยุด (2026-10-24)
RunService.Heartbeat:Connect(function(dt)
	dt = rainbowGate(dt)
	if not dt then return end
	for _, card in pairs(cards) do
		local stroke = card.frame:FindFirstChildOfClass("UIStroke")
		local g = stroke and stroke:FindFirstChild("Rainbow")
		if g then g.Rotation = (g.Rotation + dt * 90) % 360 end
	end
end)

for _, info in ipairs(RIGHT_PANELS) do
	task.spawn(function()
		local g = player.PlayerGui:WaitForChild(info.gui, 30)
		local f = g and g:WaitForChild(info.frame, 30)
		if f then
			table.insert(rightFrames, f)
			f:GetPropertyChangedSignal("Visible"):Connect(updateHeader)
			updateHeader()
		end
	end)
end

applyCollapsed()

-- ============ จอย ============
-- กดลูกศรขวา (D-pad ➡️) = เข้ามาเลือกในแผงนี้ / D-pad หรือสติ๊กซ้าย = เลื่อน / A = กด / B = ออก
-- ลำดับ: การ์ดสัตว์ (เปิดเมนู) -> แถวปุ่มความสามารถ (ซ้าย/ขวา) -> การ์ดถัดไป ... -> ชามอาหาร (กำหนด NextSelection เอง ไม่ให้หลุดออกจากแผง)
-- เมนูสัตว์/หน้าต่างชามที่เปิดจากแผงนี้ด้วยจอย: กด B ปิดแล้วกลับมาเลือกที่เดิม (สองหน้าต่างนั้นยังไม่รองรับจอย กันติดอยู่ข้างใน)
local GuiService = game:GetService("GuiService")
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}

-- กรอบทองตอนเลือก (แทนกรอบเหลี่ยมของ Roblox)
local function makeSelectionBox(radius)
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	local c = Instance.new("UICorner"); c.CornerRadius = radius; c.Parent = box
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255, 190, 40); s.Thickness = 3.5; s.Parent = box
	return box
end
local selectCard = makeSelectionBox(UDim.new(0, 12))
local selectPill = makeSelectionBox(UDim.new(0, 10))

local function selectionInPanel()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(panel)
end

-- แถวของปุ่มที่เลือกได้ เรียงตามที่เห็นบนจอ แล้วตั้งทางเดิน ขึ้น/ลง/ซ้าย/ขวา (ขอบแผง = ชี้ตัวเอง ไม่หลุดออก)
local function relink()
	local list = {}
	for _, card in pairs(cards) do table.insert(list, card) end
	table.sort(list, function(a, b) return a.frame.LayoutOrder < b.frame.LayoutOrder end)
	local rows = {}
	for _, card in ipairs(list) do
		if card.frame.Visible then
			card.open.SelectionImageObject = selectCard
			table.insert(rows, { card.open })
			local pills = {}
			for _, pill in pairs(card.abilityPills) do
				pill.SelectionImageObject = selectPill
				table.insert(pills, pill)
			end
			table.sort(pills, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
			if #pills > 0 then table.insert(rows, pills) end
		end
	end
	if feederButton.Visible then
		feederButton.SelectionImageObject = selectCard
		table.insert(rows, { feederButton })
	end
	for r, row in ipairs(rows) do
		for i, b in ipairs(row) do
			b.NextSelectionLeft = row[i - 1] or b
			b.NextSelectionRight = row[i + 1] or b
			local up, down = rows[r - 1], rows[r + 1]
			b.NextSelectionUp = up and up[math.min(i, #up)] or b
			b.NextSelectionDown = down and down[math.min(i, #down)] or b
		end
	end
	return rows
end

local function updatePadHint()
	local suffix = ""
	if selectionInPanel() then
		suffix = "  ·  A กด · B ออก"
	elseif GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
		suffix = "  ·  ➡️ เลือก"
	end
	if suffix ~= padSuffix then
		padSuffix = suffix
		updateHeader()
	end
end

local function enterPanel()
	if not panel.Visible then return end
	if collapsed then
		collapsed = false
		applyCollapsed()
	end
	local rows = relink()
	if rows[1] then GuiService.SelectedObject = rows[1][1] end
end

-- หน้าต่างที่เปิดจากแผงนี้ด้วยจอย (จำไว้ กด B แล้วปิดให้ และกลับมาเลือกปุ่มเดิม)
-- openedWindow = { isOpen = fn, close = fn|nil } (close = nil แปลว่าหน้าต่างนั้นรองรับจอย ปิดด้วย B เอง)
local openedWindow, returnTo = nil, nil
-- เมนูสัตว์เลี้ยง: เปิด/ปิดด้วย PetMenuFrame.Visible (รองรับจอยและปิดด้วย B เอง ใน PetHelperToggleButton)
local function petMenuWindow()
	local g = player.PlayerGui:FindFirstChild("PetMenuGui")
	local f = g and g:FindFirstChild("PetMenuFrame")
	return {
		isOpen = function() return f ~= nil and f.Parent ~= nil and f.Visible end,
		close = nil,
	}
end
-- หน้าต่างชามอาหาร: เปิด/ปิดด้วย AutoFeederGui.Enabled (รองรับจอยและปิดด้วย B เอง)
local function feederWindow()
	local g = player.PlayerGui:FindFirstChild("AutoFeederGui")
	return {
		isOpen = function() return g ~= nil and g.Parent ~= nil and g.Enabled end,
		close = nil,
	}
end
local function rememberOpened(button, window)
	task.defer(function()
		if window.isOpen() then
			openedWindow, returnTo = window, button
			if selectionInPanel() then GuiService.SelectedObject = nil end
		end
	end)
end

feederButton.Activated:Connect(function()
	if selectionInPanel() then rememberOpened(feederButton, feederWindow()) end
end)

local hookedOpen = {}
local function hookCards()
	for _, card in pairs(cards) do
		if not hookedOpen[card.open] then
			hookedOpen[card.open] = true
			card.open.Activated:Connect(function()
				if selectionInPanel() then rememberOpened(card.open, petMenuWindow()) end
			end)
		end
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.DPadRight and not gameProcessed and not selectionInPanel() and not openedWindow then
		hookCards()
		enterPanel()
	elseif input.KeyCode == Enum.KeyCode.ButtonB then
		if openedWindow then
			-- หน้าต่างที่ไม่รองรับจอย ปิดให้ (หน้าต่างที่รองรับปิดเอง) การเลือกกลับมาปุ่มเดิมทำใน Heartbeat ด้านล่าง
			if openedWindow.close then openedWindow.close() end
		elseif selectionInPanel() then
			GuiService.SelectedObject = nil
		end
	end
end)

-- หน้าต่างที่เปิดไว้ถูกปิดเอง (กดปุ่มปิดด้วยเมาส์ฯลฯ) = ลืมที่จำไว้ / แผงหาย = ปล่อยการเลือก
RunService.Heartbeat:Connect(function()
	if openedWindow and not openedWindow.isOpen() then
		-- หน้าต่างที่เปิดจากแผงนี้ปิดแล้ว ใช้จอยอยู่ = กลับมาเลือกปุ่มที่เปิด
		local back = returnTo
		openedWindow, returnTo = nil, nil
		if back and back.Parent and panel.Visible and GuiService.SelectedObject == nil
			and GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
			relink()
			GuiService.SelectedObject = back
		end
	end
	if selectionInPanel() and not GuiService.SelectedObject.Visible then GuiService.SelectedObject = nil end
	if selectionInPanel() and not panel.Visible then GuiService.SelectedObject = nil end
end)

-- การ์ดเพิ่ม/ลดระหว่างเลือกอยู่ = ต่อทางเดินใหม่
panel.ChildAdded:Connect(function() task.defer(function() hookCards(); if selectionInPanel() then relink() end end) end)
panel.ChildRemoved:Connect(function() task.defer(function() if selectionInPanel() then relink() end end) end)

UserInputService.LastInputTypeChanged:Connect(updatePadHint)
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(updatePadHint)
hookCards()
updatePadHint()
