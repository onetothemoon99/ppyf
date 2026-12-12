-- BACKUP 2026-12-11: StarterPlayer.StarterPlayerScripts.StatusPanelSkin (LocalScript), before removing the thick inner wood band.
-- Restore: paste everything below this header into that LocalScript's Source.
-- StatusPanelSkin: แผงสถานะซ้ายล่าง (CurrencyGui.StatusPanel) เป็นป้ายไม้ธีมนาก ตามรูป ref (2026-12-10)
-- แต่งหน้าตาอย่างเดียว ไม่แก้สคริปต์ที่สร้างแถว (CurrencyGui / PlantLimitGui / LevelGui / LuckGui / PlaytimeGui)
-- - กรอบไม้ด้านหลัง (2026-12-10 ผู้ใช้: ไม่เอาปลากับใบไม้ มีแค่กรอบน้ำตาล) (อยู่นอกแผง เพราะแผงตัดส่วนเกินและมี UIListLayout) ตามตำแหน่ง/ขนาดแผงเอง
-- - ตัวหนังสือในแผงเป็นฟอนต์ธีม · อีโมจิ 💰 🌱 🍀 🎟️ ⏱️ เป็นไอคอนรูป (ตัวหนังสือที่มีอีโมจินำหน้า: ตัดอีโมจิออกทุกครั้งที่สคริปต์เดิมเขียนใหม่)
-- ปิดธีม: ลบสคริปต์นี้
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage:WaitForChild("UiTheme"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = playerGui:WaitForChild("CurrencyGui")
local panel = gui:WaitForChild("StatusPanel")

local BORDER = 7
local ICON_FOR_LABEL = { ["💰"] = "hud_coins", ["🌱"] = "hud_sprout" } -- ป้ายที่มีแต่อีโมจิอย่างเดียว
local ICON_PREFIX = { -- อีโมจินำหน้าข้อความ
	{ "🍀", "hud_luck" },
	{ "🎟️", "hud_ticket" },
	{ "🎟", "hud_ticket" },
	{ "⏱️", "icon_time" },
	{ "⏱", "icon_time" },
}

-- ============ แผง ============
panel.BackgroundColor3 = Theme.Color.Cream
local corner = panel:FindFirstChildOfClass("UICorner")
if corner then corner.CornerRadius = UDim.new(0, 14) end
local stroke = panel:FindFirstChildOfClass("UIStroke")
if stroke then stroke.Color = Color3.fromRGB(205, 160, 115); stroke.Thickness = 1.5 end
local divider = panel:FindFirstChild("Divider")
if divider then divider.BackgroundColor3 = Color3.fromRGB(232, 212, 185) end

-- กรอบไม้ด้านหลัง
local wood = Instance.new("Frame")
wood.Name = "ThemeWoodBack"
wood.BackgroundColor3 = Theme.Color.Wood
wood.BorderSizePixel = 0
wood.ZIndex = 0
wood.Parent = gui
Theme.Corner(wood, 14 + BORDER)
Theme.Stroke(wood, Theme.Color.WoodDark, 3)
do
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Theme.Color.WoodLight, Theme.Color.Wood)
	g.Parent = wood
end

local function sync()
	local rel = panel.AbsolutePosition - gui.AbsolutePosition
	local size = panel.AbsoluteSize
	wood.Position = UDim2.fromOffset(rel.X - BORDER, rel.Y - BORDER)
	wood.Size = UDim2.fromOffset(size.X + BORDER * 2, size.Y + BORDER * 2)
	wood.Visible = panel.Visible
end
panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync)
panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
panel:GetPropertyChangedSignal("Visible"):Connect(sync)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
sync()

-- ปุ่มลูกศรย่อ/ขยายกลางขอบล่าง (CurrencyGui สร้างและคอยวางตำแหน่ง) ทำให้ใหญ่และเด่นขึ้น ไม่กลืนกับขอบไม้
-- (2026-12-10 ผู้ใช้: ปุ่มย่อขยายหายไป = เดิมเล็ก 40x18 สีครีมขอบน้ำตาลทับขอบไม้พอดี มองแทบไม่เห็น)
task.spawn(function()
	local chevron = gui:WaitForChild("StatusChevron", 30)
	if not chevron then return end
	chevron.Size = UDim2.fromOffset(52, 24)
	chevron.BackgroundColor3 = Theme.Color.Card
	chevron.ZIndex = 11
	local cs = chevron:FindFirstChildOfClass("UIStroke")
	if cs then cs.Color = Theme.Color.WoodDark; cs.Thickness = 2.5 end
	for _, c in ipairs(chevron:GetChildren()) do
		if c:IsA("TextLabel") then
			c.TextColor3 = Theme.Color.Title
			c.TextSize = 26
			c.Size = UDim2.fromOffset(24, 24)
			c.ZIndex = 12
		end
	end
end)

-- ============ ตัวหนังสือ + ไอคอน ============
local function addIcon(parent, imageName, size, pos, anchor)
	local icon = parent:FindFirstChild("ThemeIcon")
	if not icon then
		icon = Instance.new("ImageLabel")
		icon.Name = "ThemeIcon"
		icon.BackgroundTransparency = 1
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = parent
	end
	icon.Image = Theme.Image[imageName]
	icon.Size = size
	icon.Position = pos
	icon.AnchorPoint = anchor
	icon.ZIndex = parent.ZIndex + 1
	return icon
end

local function skinLabel(l)
	if not (l:IsA("TextLabel") or l:IsA("TextButton")) or l:GetAttribute("ThemeSkinned") then return end
	l:SetAttribute("ThemeSkinned", true)
	l.FontFace = Theme.Font
	if l.TextColor3 == Color3.fromRGB(60, 45, 30) then l.TextColor3 = Theme.Color.Text end

	-- ป้ายอีโมจิล้วน (💰 / 🌱): ซ่อนตัวหนังสือ วางรูปแทน
	local whole = ICON_FOR_LABEL[l.Text]
	if whole then
		l.TextTransparency = 1
		addIcon(l, whole, UDim2.fromScale(1.15, 1.15), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		return
	end

	-- อีโมจินำหน้าข้อความ: ตัดออก + รูปทางซ้าย + เว้นที่ด้วย UIPadding
	local current -- รูปที่ใช้อยู่
	local function strip()
		local t = l.Text
		for _, p in ipairs(ICON_PREFIX) do
			local e = p[1]
			if t:sub(1, #e) == e then
				current = p[2]
				local rest = t:sub(#e + 1):gsub("^[\u{FE0F}%s]+", "")
				l.Text = rest
				break
			end
		end
		if current then
			local h = math.max(14, math.min(l.AbsoluteSize.Y, 20))
			if l.TextXAlignment == Enum.TextXAlignment.Right then
				-- ข้อความชิดขวา (เช่น ⏱️ ชั่วโมงเล่น): รูปเกาะหน้าตัวเลข ตามความกว้างตัวหนังสือ
				addIcon(l, current, UDim2.fromOffset(h, h), UDim2.new(1, -(l.TextBounds.X + 3), 0.5, 0), Vector2.new(1, 0.5))
			else
				local pad = l:FindFirstChild("ThemeIconPad") or Instance.new("UIPadding")
				pad.Name = "ThemeIconPad"
				pad.PaddingLeft = UDim.new(0, h + 4)
				pad.Parent = l
				-- รูปอยู่ในพื้นที่ที่เว้นไว้ (ตำแหน่งลูกคิดจากขอบในหลัง padding = ติดลบ)
				addIcon(l, current, UDim2.fromOffset(h, h), UDim2.new(0, -(h + 3), 0.5, 0), Vector2.new(0, 0.5))
			end
		end
	end
	strip()
	l:GetPropertyChangedSignal("Text"):Connect(strip)
	if l.TextXAlignment == Enum.TextXAlignment.Right then
		l:GetPropertyChangedSignal("TextBounds"):Connect(strip)
	end
end

for _, d in ipairs(panel:GetDescendants()) do skinLabel(d) end
panel.DescendantAdded:Connect(function(d)
	task.defer(skinLabel, d) -- รอให้สคริปต์เจ้าของตั้งข้อความก่อน
end)
