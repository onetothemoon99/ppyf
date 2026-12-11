-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.BarGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- BarGui: เมนูเครื่องดื่มของบาร์ริมหาด (ผู้ใช้ขอ 2026-10-13)
-- กดป้ายที่เคาน์เตอร์บาร์ (ProximityPrompt ติดแท็ก BarConfig.PROMPT_TAG) → เปิดรายการเครื่องดื่ม → กด "เลือก" ส่งรหัสให้ BarService
-- จอย: เปิดแล้วเลือกปุ่ม "เลือก" แรกให้ · ▲▼ เลื่อน · A เลือก · B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")

local BarConfig = require(ReplicatedStorage:WaitForChild("BarConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local orderEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BarOrder")
local ItemPreview = require(ReplicatedStorage:WaitForChild("ItemPreview")) -- รูปโมเดลแก้วในแต่ละแถวของเมนู (2026-10-14)
local HotbarState = require(script.Parent:WaitForChild("HotbarState")) -- แถบ 6 ช่อง: แก้วต้องเป็นไอเทมในช่อง (ผู้ใช้แจ้ง 2026-10-13)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function tr(th, en)
	return Localization.Pick(Localization.GetLanguage(player), th, en)
end

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_GO = Color3.fromRGB(0, 176, 111)
local COLOR_RETURN = Color3.fromRGB(150, 150, 160)

local function corner(obj, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 10) c.Parent = obj return c end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local gui = Instance.new("ScreenGui")
gui.Name = "BarGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = playerGui

local WIDTH, HEIGHT = 380, 470
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = gui
corner(main, 18)
do
	local st = Instance.new("UIStroke") st.Color = COLOR_BORDER st.Thickness = 3 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = main
end
local uiScale = Instance.new("UIScale")
uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, "", 20, COLOR_TEXT, true)
title.Size = UDim2.new(1, -70, 0, 36)
title.Position = UDim2.new(0, 16, 0, 10)

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Text = "X"
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 17)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.new(0, 12, 0, 54)
list.Size = UDim2.new(1, -24, 1, -66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = COLOR_BORDER
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Selectable = false
list.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = list
end

-- แก้วที่เซิร์ฟเวอร์เพิ่งให้ (Tool ที่มี IsDrink ใน Backpack): วางลงช่องว่างในแถบ 6 ช่องแล้วถือให้เลย · แถบเต็ม = อยู่ในกระเป๋า (กด "ใช้" เองได้)
local function placeDrink()
	local deadline = os.clock() + 5
	while os.clock() < deadline do
		local found
		for _, container in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("IsDrink") and not t:GetAttribute("_BarPlaced") then found = t end
			end
		end
		if found then
			found:SetAttribute("_BarPlaced", true)
			local ok = HotbarState.UseTool(found)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if ok and humanoid and found.Parent then
				humanoid:UnequipTools()
				humanoid:EquipTool(found)
			end
			return
		end
		task.wait(0.1)
	end
end

-- ดื่ม: ถือแก้วอยู่แล้วคลิก/แตะ (Tool.Activated) → คำนวณว่าแก้วต้องเลื่อน/เอียงจากมือไปที่ปากเท่าไร (ตามท่าจริงของตัวละครเรา) ส่งให้ BarService ทำท่าจิบให้ทุกคนเห็น
local lastSipSent = 0
local function hookDrink(tool)
	if not tool:IsA("Tool") or not tool:GetAttribute("IsDrink") or tool:GetAttribute("_SipHooked") then return end
	tool:SetAttribute("_SipHooked", true)
	tool.Activated:Connect(function()
		if os.clock() - lastSipSent < BarConfig.SIP_COOLDOWN then return end
		lastSipSent = os.clock()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local head = character and character:FindFirstChild("Head")
		local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
		local offset
		if root and head and hand then
			local grip = hand:FindFirstChild("RightGripAttachment")
			local gripFrame = hand.CFrame * (grip and grip.CFrame or (CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)))
			local headLocal = root.CFrame:PointToObjectSpace(head.Position)
			local tilt = CFrame.Angles(math.rad(38), 0, 0) -- เอียงปากแก้วเข้าหาหน้า
			local rim = Vector3.new(headLocal.X, headLocal.Y - 0.25, headLocal.Z - head.Size.Z * 0.52) -- ปากแก้วอยู่หน้าปาก
			local handleLocal = rim - tilt:VectorToWorldSpace(Vector3.new(0, 1.3, 0)) -- แก้วสูง 1.3 จากจุดจับ
			offset = gripFrame:ToObjectSpace(root.CFrame * CFrame.new(handleLocal) * tilt)
		end
		orderEvent:FireServer("sip", offset)
	end)
end
local function watchContainer(container)
	if not container then return end
	container.ChildAdded:Connect(hookDrink)
	for _, c in ipairs(container:GetChildren()) do hookDrink(c) end
end
watchContainer(player:WaitForChild("Backpack"))
watchContainer(player.Character)
player.CharacterAdded:Connect(function(character)
	watchContainer(character)
	watchContainer(player:WaitForChild("Backpack"))
end)

local pickButtons = {}
local nameLabels = {}
local clickLock = 0
local function send(id)
	if os.clock() - clickLock < 1 then return end
	clickLock = os.clock()
	orderEvent:FireServer(id)
	gui.Enabled = false
	if id ~= "none" then task.spawn(placeDrink) end
end

-- 2026-10-14 ผู้ใช้ขอ: แถวเครื่องดื่มแสดงโมเดลแก้วจริง (ItemPreviewModels.Drink_<Id> ที่ BarService สร้าง) แทนอีโมจิ + จุดสี
--   โมเดลยังมาไม่ถึง = แสดงอีโมจิไปก่อน แล้วเปลี่ยนเป็นโมเดลเอง · isDrink = false (แถวคืนแก้ว) = ไอคอนอย่างเดียว
local function row(order, id, icon, isDrink)
	local r = Instance.new("Frame")
	r.Name = "Row_" .. id
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, isDrink and 64 or 50)
	r.BackgroundColor3 = COLOR_CARD
	r.Parent = list
	corner(r, 12)
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.AnchorPoint = Vector2.new(0, 0.5)
	picture.Position = UDim2.new(0, 8, 0.5, 0)
	picture.Size = isDrink and UDim2.new(0, 52, 0, 58) or UDim2.new(0, 40, 0, 40)
	picture.BackgroundTransparency = isDrink and 0 or 1
	picture.BackgroundColor3 = Color3.fromRGB(255, 252, 246)
	picture.Parent = r
	corner(picture, 10)
	local ic = label(picture, icon, 26, COLOR_TEXT, true)
	ic.Size = UDim2.fromScale(1, 1)
	ic.TextXAlignment = Enum.TextXAlignment.Center
	if isDrink then
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("ItemPreviewModels", 30)
			if folder and folder:WaitForChild("Drink_" .. id, 30) and picture.Parent then
				if ItemPreview.Create(picture, "Drink_" .. id) then ic.Visible = false end
			end
		end)
	end
	local name = label(r, "", 16, COLOR_TEXT, true)
	name.Position = UDim2.new(0, isDrink and 70 or 54, 0, 0)
	name.Size = UDim2.new(1, isDrink and -166 or -150, 1, 0)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabels[id] = name
	local b = Instance.new("TextButton")
	b.Name = "Pick_" .. id
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -8, 0.5, 0)
	b.Size = UDim2.new(0, 78, 0, 34)
	b.BackgroundColor3 = id == "none" and COLOR_RETURN or COLOR_GO
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Selectable = true
	b.Parent = r
	corner(b, 10)
	table.insert(pickButtons, b)
	b.Activated:Connect(function() send(id) end)
	return r
end

for i, drink in ipairs(BarConfig.Drinks) do row(i, drink.Id, drink.Icon, true) end
row(#BarConfig.Drinks + 1, "none", "🧺", false)

local function refreshLanguage()
	local lang = Localization.GetLanguage(player)
	title.Text = tr("🍹 บาร์ริมหาด", "🍹 Beach Bar")
	for _, drink in ipairs(BarConfig.Drinks) do
		nameLabels[drink.Id].Text = BarConfig.NameOf(drink, lang)
	end
	nameLabels.none.Text = tr("คืนแก้ว", "Return cup")
	for _, b in ipairs(pickButtons) do
		b.Text = b.Name == "Pick_none" and tr("คืน", "Return") or tr("เลือก", "Pick")
	end
end

local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(main)
end
local function close() gui.Enabled = false end
local function open()
	refreshLanguage()
	gui.Enabled = true
	list.CanvasPosition = Vector2.zero
	if GAMEPAD_INPUTS[UserInputService:GetLastInputType()] then
		GuiService.SelectedObject = pickButtons[1] or closeButton
	end
end
closeButton.Activated:Connect(close)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then close() end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and selectionInside() then GuiService.SelectedObject = nil end
end)
-- เลื่อนรายการตามปุ่มที่เลือกด้วยจอย (หารด้วยสเกลของหน้าต่าง)
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local sel = GuiService.SelectedObject
	if not (sel and sel:IsDescendantOf(list)) then return end
	local rowFrame = sel.Parent
	local scale = uiScale.Scale
	local top = (rowFrame.AbsolutePosition.Y - list.AbsolutePosition.Y) / scale + list.CanvasPosition.Y
	local bottom = top + rowFrame.AbsoluteSize.Y / scale
	local viewH = list.AbsoluteSize.Y / scale
	if top < list.CanvasPosition.Y then
		list.CanvasPosition = Vector2.new(0, math.max(top - 6, 0))
	elseif bottom > list.CanvasPosition.Y + viewH then
		list.CanvasPosition = Vector2.new(0, bottom - viewH + 6)
	end
end)

-- เปิดจากป้ายที่เคาน์เตอร์ (แมพโหลดทีละส่วน: ป้ายอาจมาทีหลัง) + ปุ่มทดสอบใน Studio
local function hook(prompt)
	if not prompt:IsA("ProximityPrompt") then return end
	prompt.Triggered:Connect(function(who)
		if who == player then open() end
	end)
end
for _, p in ipairs(CollectionService:GetTagged(BarConfig.PROMPT_TAG)) do hook(p) end
CollectionService:GetInstanceAddedSignal(BarConfig.PROMPT_TAG):Connect(hook)
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenBar"
openEvent.Parent = gui
openEvent.Event:Connect(function() if gui.Enabled then close() else open() end end)

-- เดินออกจากบาร์ = ปิดหน้าต่างเอง
task.spawn(function()
	while true do
		task.wait(1)
		if gui.Enabled then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local nearest = math.huge
			for _, p in ipairs(CollectionService:GetTagged(BarConfig.PROMPT_TAG)) do
				local part = p.Parent
				if root and part and part:IsA("BasePart") then nearest = math.min(nearest, (part.Position - root.Position).Magnitude) end
			end
			if nearest > BarConfig.MAX_DISTANCE then close() end
		end
	end
end)

-- กรอบทองตอนเลือก (เหมือนหน้าต่างอื่น)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 10)
do
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 190, 40) st.Thickness = 3.5 st.Parent = selectBox
end
for _, d in ipairs(main:GetDescendants()) do
	if d:IsA("GuiButton") then d.SelectionImageObject = selectBox end
end
