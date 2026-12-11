-- BACKUP 2026-12-11 of game.StarterPlayer.StarterPlayerScripts.TopButtonSkin (LocalScript) before Thai/English labels on all top buttons.
-- Restore: paste everything below this header into its Source.
-- TopButtonSkin: ปุ่มแถวบนเป็นวงกลมครีม + ไอคอนรูปจากรูป ref ธีมนาก (2026-12-10)
-- แต่งหน้าตาอย่างเดียว ไม่ได้แก้สคริปต์เจ้าของปุ่ม: การกด จุดแจ้งเตือน (NewDot / AlertDot) และการซ่อน/แสดงปุ่มยังเป็นของสคริปต์เดิม
-- เนื้อในเดิม (อีโมจิ / ขีดสามเส้น / รูปตู้) ถูกซ่อนและซ่อนซ้ำถ้าสคริปต์เดิมเปิดกลับ · ปิดธีม: ลบสคริปต์นี้
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage:WaitForChild("UiTheme"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local CIRCLE = Color3.fromRGB(255, 250, 240)
local RING = Color3.fromRGB(226, 196, 158)

-- { ScreenGui, ปุ่ม (ทางจากตัว ScreenGui), รูป (nil = เก็บเนื้อในเดิม), ชื่อลูกที่ต้องซ่อน, ป้ายทับขอบล่าง (ไม่ใส่ = ไม่มี) }
local BUTTONS = {
	{ "TopbarRowGui", "Row.MoreButton", "top_otter", { "Frame" }, "Menu" }, -- ☰ เมนู → หน้านาก + ป้าย "Menu" (ผู้ใช้ขอ 2026-12-11)
	{ "HowToPlayButtonGui", "HowToPlayButton", "top_help", {} },
	{ "DonationGui", "OpenDonationButton", "top_announce", { "Icon" } },
	{ "PetMenuGui", "OpenPetMenuButton", "top_pets", {} },
	{ "InventoryButtonGui", "DecorCabinetButton", "top_door", { "CabinetIcon" } },
	{ "InventoryButtonGui", "InventoryPrompt", "top_heart", {} },            -- กระเป๋า (รูป ref ใช้หัวใจ)
	{ "PlantLimitGui", "OpenQuickShopButton", "top_shop", {} },
}
local DOT_NAMES = { NewDot = true, AlertDot = true }

local function hideForever(obj)
	if not obj:IsA("GuiObject") then return end
	obj.Visible = false
	obj:GetPropertyChangedSignal("Visible"):Connect(function()
		if obj.Visible then obj.Visible = false end
	end)
end

-- ป้ายเล็กทับขอบล่างของปุ่ม (อยู่ในแถบบน ไม่ชนป้าย Help the otter ด้านล่าง) อยู่เหนือรูป ใต้จุดแจ้งเตือน
local function addLabel(button, text)
	local tag = Instance.new("TextLabel")
	tag.Name = "ThemeLabel"
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.new(0.5, 0, 1, -1)
	tag.Size = UDim2.fromOffset(40, 15)
	tag.BackgroundColor3 = CIRCLE
	tag.Text = text
	tag.TextColor3 = Color3.fromRGB(110, 66, 36)
	tag.Font = Enum.Font.FredokaOne
	tag.TextSize = 12
	tag.Active = false
	tag.ZIndex = button.ZIndex + 2
	tag.Parent = button
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = tag
	local s = Instance.new("UIStroke")
	s.Color = RING
	s.Thickness = 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = tag
end

local function skin(button, imageName, hideNames, label)
	if button:GetAttribute("ThemeSkinned") then return end
	button:SetAttribute("ThemeSkinned", true)
	button.BackgroundColor3 = CIRCLE
	button.BackgroundTransparency = 0
	local corner = button:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = RING
	stroke.Thickness = 2.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	if imageName then
		if button:IsA("TextButton") then
			button.TextTransparency = 1
			button:GetPropertyChangedSignal("TextTransparency"):Connect(function()
				if button.TextTransparency ~= 1 then button.TextTransparency = 1 end
			end)
		end
		local hide = {}
		for _, n in ipairs(hideNames) do hide[n] = true end
		local function check(c)
			if hide[c.Name] then hideForever(c) end
		end
		for _, c in ipairs(button:GetChildren()) do check(c) end
		button.ChildAdded:Connect(check)

		local icon = Instance.new("ImageLabel")
		icon.Name = "ThemeIcon"
		icon.BackgroundTransparency = 1
		icon.Image = Theme.Image[imageName]
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(imageName == "top_otter" and 0.92 or 0.72, imageName == "top_otter" and 0.92 or 0.72)
		icon.ZIndex = button.ZIndex + 1
		icon.Parent = button
	end
	if label then addLabel(button, label) end

	-- จุดแจ้งเตือน: วงกลมแดง "!" อยู่บนสุด (แบบรูป ref)
	local function dot(c)
		if DOT_NAMES[c.Name] and c:IsA("GuiObject") then
			c.ZIndex = button.ZIndex + 3
			c.BackgroundColor3 = Theme.Color.Red
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("GuiObject") then d.ZIndex = button.ZIndex + 3 end
			end
		end
	end
	for _, c in ipairs(button:GetChildren()) do dot(c) end
	button.ChildAdded:Connect(dot)
end

for _, b in ipairs(BUTTONS) do
	task.spawn(function()
		local obj = playerGui:WaitForChild(b[1], 120)
		if not obj then return end
		for part in string.gmatch(b[2], "[^%.]+") do
			obj = obj:WaitForChild(part, 120)
			if not obj then return end
		end
		skin(obj, b[3], b[4], b[5])
	end)
end
