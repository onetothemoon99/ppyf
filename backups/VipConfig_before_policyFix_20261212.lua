-- BACKUP of ReplicatedStorage.VipConfig before 'policyFix' (2026-12-12).
-- Restore: paste everything below this header into ReplicatedStorage.VipConfig.Source in Studio.
-- VipConfig: VIP (Game Pass) ตั้งฉายาเหนือหัว + มงกุฎ + ชื่อสีทอง + แท็ก [VIP] ในแชต ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ

local VipConfig = {}

VipConfig.GAMEPASS_ID = 2111327026            -- ID ของ Game Pass "VIP" (ตอนนี้ตั้งราคา 10 R$ ไว้ดึงผู้เล่น ราคาจริงดึงจาก Roblox)
VipConfig.PRICE_HINT = 10            -- ราคาที่แสดงถ้ายังดึงราคาจริงไม่ได้
-- ของขวัญ VIP: Game Pass ซื้อให้คนอื่นไม่ได้ จึงขายเป็น Developer Product (ตั้งราคาเท่าบัตร VIP) แล้วเกมมอบ VIP ให้เพื่อนที่เลือก
-- 0 = ยังไม่ได้สร้างสินค้า (ปุ่มของขวัญจะไม่ขึ้นในเกมจริง / ใน Studio ขึ้นและจำลองการซื้อให้ทดสอบ)
VipConfig.GIFT_PRODUCT_ID = 3740588054 -- Developer Product "ของขวัญ VIP"
VipConfig.MAX_TITLE_LENGTH = 20      -- ตัวอักษร (นับอีโมจิเป็น 1 ตัวต่อ codepoint)
VipConfig.EDIT_COOLDOWN = 10         -- วินาที ระหว่างการบันทึกแต่ละครั้ง
VipConfig.DEFAULT_COLOR = "gold"

VipConfig.NAME_COLOR = Color3.fromRGB(255, 214, 90) -- ชื่อของ VIP
VipConfig.CROWN = "👑"

-- สีฉายาที่เลือกได้ (ลำดับตามที่แสดงในหน้าต่าง) rainbow = ไล่สีรุ้งเคลื่อนไหว
VipConfig.COLORS = {
	{ id = "gold", name = "ทอง", color = Color3.fromRGB(255, 209, 72) },
	{ id = "pink", name = "ชมพู", color = Color3.fromRGB(255, 128, 186) },
	{ id = "red", name = "แดง", color = Color3.fromRGB(255, 96, 96) },
	{ id = "orange", name = "ส้ม", color = Color3.fromRGB(255, 160, 70) },
	{ id = "mint", name = "เขียวมิ้นต์", color = Color3.fromRGB(110, 230, 160) },
	{ id = "sky", name = "ฟ้า", color = Color3.fromRGB(110, 200, 255) },
	{ id = "purple", name = "ม่วง", color = Color3.fromRGB(190, 145, 255) },
	{ id = "white", name = "ขาว", color = Color3.fromRGB(255, 255, 255) },
	{ id = "rainbow", name = "สีรุ้ง", rainbow = true, color = Color3.fromRGB(255, 255, 255) },
	-- เฉพาะแพ็กสุลต่าน (sultan = true): ไล่สีแบบเคลื่อนไหว (gradient) ฝั่งผู้เล่นทำให้ประกายวิ่ง (แท็ก "VipShimmer")
	{ id = "goldshine", name = "ทองประกาย", sultan = true, color = Color3.fromRGB(255, 255, 255),
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(230, 150, 30)),
			ColorSequenceKeypoint.new(0.40, Color3.fromRGB(255, 215, 90)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 252, 225)),
			ColorSequenceKeypoint.new(0.60, Color3.fromRGB(255, 215, 90)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(230, 150, 30)),
		}) },
	{ id = "galaxy", name = "กาแล็กซี่", sultan = true, color = Color3.fromRGB(255, 255, 255),
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(120, 90, 255)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(230, 110, 255)),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(110, 200, 255)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(120, 90, 255)),
		}) },
}

-- ป้ายสุลต่านเหนือหัว (แทนป้าย VIP) ทอง -> ส้ม -> ม่วง
VipConfig.SULTAN_BADGE = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 240, 160)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 190, 50)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(200, 90, 255)),
})
VipConfig.SULTAN_TEXT = "SULTAN"

-- ============ รูปแบบป้ายสุลต่านเหนือหัว (2026-12-08 ผู้ใช้สั่ง: สุลต่านเลือกได้ 5 แบบ) ============
-- PlayerNameTags วาดตาม Attribute "SultanTagStyle" (VipService ตั้งจาก DataStore VipTitle_v1 ช่อง style) · เลือกในหน้า VIP (VipGui)
-- text = คำว่า SULTAN (ฟอนต์/ขนาด/ไล่สี/สีขอบ) · name = ชื่อผู้เล่น · title = กรอบบรรทัดสถานะ (สีตัวหนังสือยังเป็นสีที่ผู้เล่นเลือก)
-- deco = รูปตกแต่ง (วาดด้วย tools/sultan_tag_art.py ไฟล์อยู่ art/sultan_tags/) x,y = ระยะจากกลางคำ SULTAN (px) · w,h = ขนาด · front = อยู่หน้าตัวหนังสือ
local IMG = {
	crown = "rbxassetid://116684052440747", -- สีขาว ย้อมสีด้วย tint
	sparkle = "rbxassetid://70641671867745", -- สีขาว
	cat = "rbxassetid://139103247591452",
	orbit = "rbxassetid://75935090825750", -- สีขาว
	neon = "rbxassetid://131454687519668",
	ink = "rbxassetid://96505107297239",
}
-- 2026-12-09 แบบเหมือนรูป ref: ตัดจากรูปที่ผู้ใช้ส่ง (tools/sultan_tag_cutout.py + sultan_tag_parts.py ไฟล์อยู่ art/sultan_tags/ref_cut/)
-- head = รูปหัวป้าย (คำ SULTAN + ของตกแต่ง) w,h = ขนาดรูปเป็น px ของ ref · overlap = ชื่อผู้เล่นซ้อนบนขอบล่างของแผ่นกี่ px (0 = ชื่ออยู่ใต้รูป)
-- frame = กรอบบรรทัดสถานะ (9-slice) l,r = ความกว้างหัว/ท้ายที่ห้ามยืด · ในเกมย่อ 0.5 เท่า (PlayerNameTags REF_SCALE)
local function REF(head, hw, hh, overlap, frame, fw, fh, l, r)
	return { img = "rbxassetid://" .. head, w = hw, h = hh, overlap = overlap }, { img = "rbxassetid://" .. frame, w = fw, h = fh, l = l, r = r }
end
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local function G(...)
	local pts, args = {}, { ... }
	for i, c in ipairs(args) do table.insert(pts, ColorSequenceKeypoint.new((i - 1) / (#args - 1), c)) end
	return ColorSequence.new(pts)
end
-- 2026-12-09 เพิ่ม "classic" = ป้ายสุลต่านแบบเดิม (👑 + SULTAN ไล่สีทอง-ม่วง ไม่มีรูปตกแต่ง) เป็นค่าเริ่มต้น คนที่ยังไม่เลือกได้ป้ายเดิม
-- classic = true: PlayerNameTags / พรีวิว VipGui ถือว่าไม่มีแบบ (วาดป้ายสุลต่านเดิม)
VipConfig.DEFAULT_SULTAN_STYLE = "classic"
VipConfig.SULTAN_STYLES = {
	{ id = "classic", name = "มาตรฐาน", nameEn = "Classic", icon = "🌟", classic = true },
	{ id = "gold", name = "ทองหรู", nameEn = "Royal Gold", icon = "👑",
		ref = { REF(123764734792078, 423, 141, 0, 78266758224911, 365, 52, 48, 49) },
		text = { font = Enum.Font.LuckiestGuy, size = 34, grad = G(C(255, 250, 215), C(255, 205, 70), C(200, 120, 20)), rot = 90, stroke = C(80, 40, 5) },
		name = { color = C(255, 245, 225), font = Enum.Font.FredokaOne, stroke = C(90, 50, 10) },
		title = { bg = G(C(60, 34, 8), C(105, 66, 18)), stroke = C(255, 205, 80), left = "✨", right = "✨", color = C(255, 244, 215) }, -- color = สีตัวหนังสือตาม ref ใช้ตอนผู้เล่นยังใช้สีเริ่มต้น (ทอง) -- ✦ ขึ้นเป็นกล่องในฟอนต์ Gotham
		deco = {
			{ img = IMG.crown, x = 0, y = -36, w = 54, h = 34, tint = C(255, 205, 60), front = true },
			{ img = IMG.sparkle, x = -92, y = 0, w = 28, h = 28, tint = C(255, 230, 140) },
			{ img = IMG.sparkle, x = 92, y = 0, w = 28, h = 28, tint = C(255, 230, 140) },
			{ img = IMG.sparkle, x = -70, y = -22, w = 14, h = 14, tint = C(255, 240, 190) },
			{ img = IMG.sparkle, x = 72, y = 20, w = 14, h = 14, tint = C(255, 240, 190) },
		},
	},
	{ id = "cat", name = "แมวน่ารัก", nameEn = "Cute Cat", icon = "🐱",
		ref = { REF(106043202794412, 334, 150, 0, 86397044929664, 322, 48, 62, 58) },
		text = { font = Enum.Font.FredokaOne, size = 34, grad = G(C(255, 255, 255), C(215, 195, 255), C(160, 130, 245)), rot = 90, stroke = C(95, 60, 170) },
		name = { color = C(240, 232, 255), font = Enum.Font.FredokaOne, stroke = C(95, 60, 170) },
		title = { bg = G(C(255, 245, 252), C(232, 220, 255)), stroke = C(205, 175, 255), left = "💗", right = "💙", ts = C(255, 255, 255), color = C(125, 85, 210) }, -- ts = สีขอบตัวหนังสือ (พื้นอ่อน อ่านง่ายขึ้น)
		deco = {
			{ img = IMG.cat, x = 0, y = -36, w = 150, h = 71 },
			{ img = IMG.sparkle, x = -88, y = 2, w = 20, h = 20, tint = C(170, 220, 255) },
			{ img = IMG.sparkle, x = 88, y = 2, w = 20, h = 20, tint = C(255, 170, 215) },
		},
	},
	{ id = "neon", name = "นีออนฟ้า", nameEn = "Neon Blue", icon = "💠",
		ref = { REF(94771911290185, 470, 172, 44, 140312486729173, 312, 54, 66, 40) },
		text = { font = Enum.Font.Sarpanch, size = 34, grad = G(C(255, 255, 255), C(150, 230, 255), C(60, 170, 255)), rot = 90, stroke = C(5, 30, 90) },
		name = { color = C(235, 250, 255), font = Enum.Font.GothamBold, stroke = C(5, 30, 90) },
		title = { bg = G(C(6, 24, 70), C(14, 58, 130)), stroke = C(90, 220, 255), left = "»", right = "»", color = C(235, 250, 255) },
		deco = {
			{ img = IMG.neon, x = 0, y = 2, w = 196, h = 56 },
			{ img = IMG.crown, x = 0, y = -36, w = 44, h = 28, tint = C(110, 225, 255), front = true },
		},
	},
	{ id = "star", name = "ดาวม่วง", nameEn = "Stardust", icon = "✨",
		ref = { REF(112135724949957, 421, 178, 44, 111757469458861, 302, 49, 54, 50) },
		text = { font = Enum.Font.Fantasy, size = 34, grad = G(C(255, 255, 255), C(225, 210, 255), C(170, 140, 240)), rot = 90, stroke = C(70, 40, 140) },
		name = { color = C(240, 232, 255), font = Enum.Font.GothamBold, stroke = C(70, 40, 140) },
		title = { bg = G(C(118, 88, 214), C(168, 138, 240)), stroke = C(232, 215, 255), left = "★", right = "★", color = C(255, 255, 255) },
		deco = {
			{ img = IMG.orbit, x = 0, y = -10, w = 210, h = 85, tint = C(220, 200, 255) },
		},
	},
	{ id = "ink", name = "หมึกสายฟ้า", nameEn = "Ink Bolt", icon = "⚡",
		ref = { REF(115870293244644, 447, 188, 50, 111540382499666, 302, 49, 36, 36) },
		text = { font = Enum.Font.PermanentMarker, size = 34, grad = G(C(255, 255, 255), C(235, 235, 235)), rot = 90, stroke = C(10, 10, 10) },
		name = { color = C(255, 214, 40), font = Enum.Font.Bangers, stroke = C(20, 20, 20) },
		title = { bg = G(C(12, 12, 14), C(40, 40, 44)), stroke = C(255, 214, 40), left = "⚡", right = "⚡", color = C(255, 255, 255) },
		deco = {
			{ img = IMG.ink, x = 0, y = 2, w = 214, h = 63 },
			{ img = IMG.crown, x = -62, y = -30, w = 42, h = 26, tint = C(255, 214, 40), rotation = -15, front = true },
		},
	},
}

for _, s in ipairs(VipConfig.SULTAN_STYLES) do -- ref = { head, frame } (classic ไม่มี) (REF คืนค่า 2 ตัว)
	if s.ref then s.head, s.frame = s.ref[1], s.ref[2]; s.ref = nil end
end

function VipConfig.GetSultanStyle(id)
	for _, s in ipairs(VipConfig.SULTAN_STYLES) do
		if s.id == id then return s end
	end
	return nil
end

VipConfig.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 170, 60)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 235, 80)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(110, 230, 120)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(90, 190, 255)),
	ColorSequenceKeypoint.new(0.83, Color3.fromRGB(170, 120, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 90, 90)),
})

-- นับความยาวฉายาแบบที่ตาเห็น: สระบน/ล่าง วรรณยุกต์ไทย และตัวต่ออีโมจิ (ZWJ / variation selector / สีผิว) ไม่นับ
-- คืน nil ถ้าไม่ใช่ UTF-8 ที่ถูกต้อง
function VipConfig.CountChars(text)
	if utf8.len(text) == nil then return nil end
	local n = 0
	for _, cp in utf8.codes(text) do
		local combining = cp == 0x0E31 or (cp >= 0x0E34 and cp <= 0x0E3A) or (cp >= 0x0E47 and cp <= 0x0E4E)
			or cp == 0x200D or (cp >= 0xFE00 and cp <= 0xFE0F) or (cp >= 0x1F3FB and cp <= 0x1F3FF)
		if not combining then n += 1 end
	end
	return n
end

-- ทำความสะอาดข้อความที่พิมพ์มา: ตัดตัวควบคุม/ขึ้นบรรทัด ยุบช่องว่างซ้ำ ตัดช่องว่างหัวท้าย
function VipConfig.Clean(text)
	if type(text) ~= "string" then return "" end
	text = text:gsub("[%c]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return text
end

function VipConfig.GetColor(id)
	for _, c in ipairs(VipConfig.COLORS) do
		if c.id == id then return c end
	end
	return nil
end

return VipConfig
