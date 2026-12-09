-- Backup of ReplicatedStorage.VipConfig (Studio place 102328261836626) before adding 5 Sultan name tag styles, 2026-12-08.
-- Restore: paste everything below this header block into ReplicatedStorage.VipConfig.Source in Studio.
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
