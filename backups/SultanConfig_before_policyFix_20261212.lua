-- BACKUP of ReplicatedStorage.SultanConfig before 'policyFix' (2026-12-12).
-- Restore: paste everything below this header into ReplicatedStorage.SultanConfig.Source in Studio.
-- SultanConfig: แพ็กสุลต่าน (Game Pass ระดับบนสุด เหนือ VIP) ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ
-- ได้สิทธิ์ VIP ทั้งหมดอัตโนมัติ + ของครั้งเดียวตอนซื้อ + สิทธิ์ถาวร + สัตว์เลี้ยงสุลต่าน (ตั๋วพรีเมียมรายวันตัดออก 2026-12-08)

local SultanConfig = {}

SultanConfig.GAMEPASS_ID = 2109841831      -- ใส่ ID ของ Game Pass "แพ็กสุลต่าน" (1999 R$) หลังสร้างใน Creator Dashboard
SultanConfig.PRICE_HINT = 1999
-- ของขวัญแพ็กสุลต่าน: Game Pass ซื้อให้คนอื่นไม่ได้ จึงขายเป็น Developer Product (ตั้งราคาเท่าแพ็ก) แล้วเกมมอบสุลต่านให้เพื่อนที่เลือก
-- 0 = ยังไม่ได้สร้างสินค้า
SultanConfig.GIFT_PRODUCT_ID = 3740588063 -- Developer Product "ของขวัญแพ็กสุลต่าน"

-- ของครั้งเดียวตอนได้แพ็ก (จำไว้ใน DataStore ไม่ได้ซ้ำ)
SultanConfig.BUNDLE = {
	PremiumTickets = 10,
	Coins = 500000,
	X100Scarecrows = 3,
}

-- สิทธิ์ถาวร
SultanConfig.SELL_BONUS = 0.20          -- ขายผลผลิต/ปลาได้เงินเพิ่ม 20%
SultanConfig.LUCK_MULT = 2              -- โชคถาวร x2
SultanConfig.MACHINE_TIME_MULT = 0.7    -- เครื่องทำอาหารสัตว์ใช้เวลาต่อถุง x0.7 (เร็วขึ้น 30%)
SultanConfig.DAILY_PREMIUM_TICKETS = 0  -- ตั๋วพรีเมียมฟรีวันละ · 0 = ปิด (ตัดสิทธิ์นี้ 2026-12-08 ผู้ใช้สั่ง)
SultanConfig.MIN_PLANT_QUALITY = 4      -- คุณภาพต้นตอนปลูกขั้นต่ำ (ดาว) ต้นที่สุ่มได้ต่ำกว่านี้ถูกยกขึ้นเป็นเท่านี้ (3 -> 4 วันที่ 2026-10-02)
-- ดาวผลผลิตขั้นต่ำตอนเก็บเกี่ยว — การันตีว่าสุลต่านไม่ได้ 1-2 ดาว (2026-10-02)
-- จำเป็นต้องมีแยกจาก MIN_PLANT_QUALITY เพราะตอนเก็บเกี่ยวมีการสุ่มอีกรอบ (HARVEST_ODDS) ต้นดาวสูงยังร่วงเป็นผลดาวต่ำได้
SultanConfig.MIN_PRODUCE_STAR = 4
SultanConfig.DAY_OFFSET_HOURS = 7       -- ขึ้นวันใหม่ตอนเที่ยงคืนเวลาไทย

-- เลขวัน (เวลาไทย) ใช้เช็กว่าวันนี้รับตั๋วรายวันไปแล้วหรือยัง
function SultanConfig.DayIndex(t)
	return ((t or os.time()) + SultanConfig.DAY_OFFSET_HOURS * 3600) // 86400
end

-- คุณภาพต้นขั้นต่ำตอนปลูกของผู้เล่นคนนี้: สุลต่าน = MIN_PLANT_QUALITY, คนอื่น = 1 (ไม่มีขั้นต่ำ)
function SultanConfig.MinPlantQuality(player)
	-- PolicyService (2026-12-09): ประเทศที่ห้ามของเพิ่มโชคแบบจ่ายเงิน ไม่ได้ขั้นต่ำนี้
	if player and player:GetAttribute("IsSultan") == true and player:GetAttribute("PaidRandomRestricted") ~= true then return SultanConfig.MIN_PLANT_QUALITY end
	return 1
end

-- ดาวผลผลิตขั้นต่ำตอนเก็บของผู้เล่นคนนี้: สุลต่าน = MIN_PRODUCE_STAR, คนอื่น = 1 (ไม่มีขั้นต่ำ)
function SultanConfig.MinProduceStar(player)
	if player and player:GetAttribute("IsSultan") == true and player:GetAttribute("PaidRandomRestricted") ~= true then return SultanConfig.MIN_PRODUCE_STAR end
	return 1
end

-- ตัวคูณเงินขายผลผลิต/ปลาของผู้เล่นคนนี้: สุลต่าน +SELL_BONUS และ Attribute "PetSellBonus" (สัตว์เลี้ยงที่พาออกมา เช่น มังกรสุลต่าน +0.1)
function SultanConfig.SellMultiplier(player)
	local m = 1
	if player and player:GetAttribute("IsSultan") == true then m += SultanConfig.SELL_BONUS end
	m += (player and tonumber(player:GetAttribute("PetSellBonus")) or 0)
	return m
end
-- ราคาต่อชิ้นหลังคูณโบนัส (ปัดเป็นจำนวนเต็ม ใช้ทั้งราคาที่แสดงและเงินที่ได้จริง ให้ตรงกัน)
function SultanConfig.ApplySell(player, unitPrice)
	return math.floor(unitPrice * SultanConfig.SellMultiplier(player) + 0.5)
end

-- หน้าตา
SultanConfig.TITLE = "สุลต่าน"
SultanConfig.NAME_COLOR = Color3.fromRGB(255, 215, 80)

return SultanConfig
