-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.ReplicatedStorage.UiTheme (ModuleScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- UiTheme: ธีม UI นากน้อย (2026-12-10 ผู้ใช้ให้แก้ UI ตามรูป ref "Otter Theme")
-- สี ฟอนต์ รูป (ตัดจากรูป ref: art/ui_otter/tools/cut.py, id ใน art/ui_otter/asset_ids.json, อัปโหลดกลุ่ม 642396060)
-- ใช้: local Theme = require(ReplicatedStorage.UiTheme)

local Theme = {}

Theme.Color = {
	Wood = Color3.fromRGB(226, 182, 132),      -- กรอบไม้ด้านนอก
	WoodLight = Color3.fromRGB(240, 206, 160),
	WoodDark = Color3.fromRGB(150, 102, 62),   -- เส้นขอบนอกสุด
	Cream = Color3.fromRGB(253, 244, 230),     -- พื้นแผงด้านใน
	Card = Color3.fromRGB(255, 250, 243),      -- การ์ดรายการ
	CardHover = Color3.fromRGB(240, 215, 180), -- การ์ดตอนชี้/เลือก
	CardStroke = Color3.fromRGB(236, 216, 190),
	Text = Color3.fromRGB(92, 60, 40),
	Title = Color3.fromRGB(125, 80, 50),
	Red = Color3.fromRGB(240, 70, 80),
	Gold = Color3.fromRGB(255, 190, 40),
}

-- ฟอนต์มนตัวหนา · ตัวไทยไม่มีใน Fredoka = Roblox ใช้ฟอนต์สำรองเอง (ขอ Bold ไว้ ตัวไทยจะได้ไม่บางเกิน)
Theme.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)

local function img(id) return "rbxassetid://" .. id end
Theme.Image = {
	otter_peek = img(79931235285020), -- v5 (2026-12-11): มือขวา = มือซ้ายกลับด้าน (art/ui_otter/tools/mirror_paw.py) · v4 เดิม 137490934468304
	btn_ride = img(128913590111858),
	btn_run = img(133110027097911),
	deco_fish = img(97331934869944),
	deco_leaves_l = img(138993333982714),
	deco_leaves_r = img(121370716644282),
	deco_paw = img(125523497564587),
	hud_coins = img(113748213135513),
	hud_luck = img(124790657057670),
	hud_sprout = img(89344221526271),
	hud_star = img(127523704955755),
	hud_ticket = img(76518740577501),
	icon_badges = img(115351517798543),
	icon_dance = img(75149411977080),
	icon_fishbook = img(86568650620275),
	icon_graphics = img(89425774428145),
	icon_photo = img(80216411999617),
	icon_redeem = img(80827005352030),
	icon_servers = img(107043182101172),
	icon_sound = img(118249203798276),
	icon_time = img(88555519013892),
	icon_vip = img(79659535059284),
	icon_warp = img(113214037071722),
	top_announce = img(87896429020555),
	top_crown = img(116939747399021),
	top_door = img(128827531983207),
	top_heart = img(120220566309943),
	top_help = img(113613326761135),
	top_otter = img(88472562871466),
	top_pets = img(84903960119927),
	top_shop = img(72540669205884),
}
-- ขนาดจริงของรูป (กว้าง, สูง) ใช้รักษาสัดส่วน
Theme.ImageSize = {
	otter_peek = Vector2.new(368, 160),
	deco_paw = Vector2.new(72, 72),
}

function Theme.Corner(obj, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = px and UDim.new(0, px) or UDim.new(1, 0)
	c.Parent = obj
	return c
end

function Theme.Stroke(obj, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

-- กรอบไม้: Frame ไม้ (ขอบเข้ม) + แผงครีมด้านใน คืนค่า (outer, inner)
function Theme.WoodFrame(parent, radius, border)
	radius = radius or 26
	border = border or 9
	local outer = Instance.new("Frame")
	outer.Name = "WoodFrame"
	outer.BackgroundColor3 = Theme.Color.Wood
	outer.BorderSizePixel = 0
	Theme.Corner(outer, radius)
	Theme.Stroke(outer, Theme.Color.WoodDark, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Theme.Color.WoodLight, Theme.Color.Wood)
	g.Parent = outer
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundColor3 = Theme.Color.Cream
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(border, border)
	inner.Size = UDim2.new(1, -border * 2, 1, -border * 2)
	Theme.Corner(inner, radius - border + 4)
	Theme.Stroke(inner, Color3.fromRGB(205, 160, 115), 1.5)
	inner.Parent = outer
	outer.Parent = parent
	return outer, inner
end

-- 2026-12-11 หน้าต่างกลางจอโดนแถบปุ่ม Roblox ด้านบน (ปุ่ม Roblox ☰ แชต ไมค์) บัง เมื่อจอเตี้ย (มือถือแนวนอน / หน้าต่าง Studio)
-- FitBelowTopbar: ย่อ frame (AnchorPoint 0.5,0.5) ให้พอดีพื้นที่ใต้แถบบน (GuiService.TopbarInset) แล้ววางกลางพื้นที่นั้น
--   w, h = ขนาดออกแบบ · opts.minScale (0.5) / maxScale (1) / margin (8 = ห่างแถบบนและขอบจอ)
--   จัดใหม่เองเมื่อขนาดจอ/แถบบนเปลี่ยน · คืนฟังก์ชัน fit (เรียกซ้ำได้ เช่นตอนเปิดหน้าต่าง)
function Theme.FitBelowTopbar(frame, uiScale, w, h, opts)
	opts = opts or {}
	local GuiService = game:GetService("GuiService")
	local minScale, maxScale, margin = opts.minScale or 0.5, opts.maxScale or 1, opts.margin or 8
	local gui = frame:FindFirstAncestorWhichIsA("LayerCollector")
	local function fit()
		if not gui then gui = frame:FindFirstAncestorWhichIsA("LayerCollector") end
		if not gui then return end
		local size = gui.AbsoluteSize
		if size.X < 2 or size.Y < 2 then return end
		-- ความสูงแถบบนที่ทับพื้นที่ของ ScreenGui นี้ (ScreenGui ที่หลบแถบบนอยู่แล้ว = 0)
		-- TopbarInset = พิกัดจอจริง · AbsolutePosition เริ่มนับใต้ GuiInset → บวก GuiInset ก่อนเทียบ
		local insetY = GuiService:GetGuiInset().Y
		local top = math.max(0, GuiService.TopbarInset.Max.Y - (gui.AbsolutePosition.Y + insetY))
		local availW = size.X - margin * 2
		local availH = size.Y - top - margin * 2
		uiScale.Scale = math.clamp(math.min(availW / w, availH / h), minScale, maxScale)
		frame.Position = UDim2.new(0.5, 0, 0.5, top / 2)
	end
	if gui then gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
	task.defer(fit) -- ขนาดจอ/แถบบนอาจยังไม่พร้อมตอนสร้าง
	return fit
end

return Theme
