-- Backup of ReplicatedStorage.CropBookConfig (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into ReplicatedStorage.CropBookConfig.Source in Studio.
-- CropBookConfig: สมุดพืช + ความชำนาญรายพืช (2026-10-30 ผู้ใช้เลือกจาก FARMING_ENDGAME.md ระบบที่ 1) ใช้ร่วมกันทั้งเซิร์ฟเวอร์ (CropBook) และหน้าจอ (CropBookGui)
-- นับ "จำนวนผลผลิต" ที่เก็บได้ต่อชนิด (เก็บเองหรือสัตว์เก็บให้ก็นับ) ถึงขั้นไหน = ได้โบนัสถาวรของพืชชนิดนั้นทันที + กดรับรางวัลในสมุดได้ครั้งเดียว
-- ปล่อย: สวิตช์ของตัวเอง SeasonConfig "FarmEndgame2026" (2026-10-31 ผู้ใช้สั่งแยกเป็นแพตช์หน้า เดิมผูกกับจริงใจจิงโจ้ "JingjaiGacha2026") · HasStarted: เริ่มแล้วอยู่ตลอด
--   ยังไม่เริ่ม = ไม่บันทึก ไม่มีปุ่มในเมนู ☰ ไม่มีโบนัส · ลองใน Studio: DevForceSeason ใส่ "FarmEndgame2026"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SeasonConfig = require(ReplicatedStorage:WaitForChild("SeasonConfig"))

local CropBookConfig = {}

CropBookConfig.RELEASE_SEASON = "FarmEndgame2026"

-- 2026-11-01 ผู้ใช้สั่งยกเลิก end-game ปลูกผัก "ทุกอย่าง" ยังไม่ทำ: ปิดสวิตช์หลักตัวนี้ = ปิดทั้ง 4 ระบบทั้งใน Studio และเกมจริง (DevForceSeason ก็เปิดไม่ได้)
--   สมุดพืช / ผักกลายพันธุ์ (MutationConfig) / กระดานออเดอร์ (OrderBoardConfig) / ประกวดผักยักษ์ (CropContestConfig) ทุกตัวอ่านสวิตช์นี้
--   ปิดอยู่ = ไม่บันทึก ไม่สุ่มกลายพันธุ์ ไม่มีป้ายในแมพ (อยู่ใน ServerStorage) ไม่มีปุ่มในเมนู ☰ ไม่มีหน้าต่าง ไม่มีโบนัส · โค้ดยังเก็บไว้ เปิดคืน = ENABLED = true
CropBookConfig.ENABLED = false

function CropBookConfig.IsEnabled()
	return CropBookConfig.ENABLED == true and SeasonConfig.HasStarted(CropBookConfig.RELEASE_SEASON)
end

-- ลำดับในสมุด (ตามเลเวลที่ซื้อเมล็ดได้) Event = พืชกิจกรรม อยู่แท็บกิจกรรม ไม่นับในรางวัลสะสมครบเล่ม
CropBookConfig.Crops = {
	{ id = "Wheat", icon = "🌾", th = "ข้าวสาลี", en = "Wheat" },
	{ id = "Corn", icon = "🌽", th = "ข้าวโพด", en = "Corn" },
	{ id = "Strawberry", icon = "🍓", th = "สตรอว์เบอร์รี่", en = "Strawberry" },
	{ id = "Potato", icon = "🥔", th = "มันฝรั่ง", en = "Potato" },
	{ id = "Onion", icon = "🧅", th = "หัวหอม", en = "Onion" },
	{ id = "Cucumber", icon = "🥒", th = "แตงกวา", en = "Cucumber" },
	{ id = "Pineapple", icon = "🍍", th = "สับปะรด", en = "Pineapple" },
	{ id = "Eggplant", icon = "🍆", th = "มะเขือยาว", en = "Eggplant" },
	{ id = "Watermelon", icon = "🍉", th = "แตงโม", en = "Watermelon" },
	{ id = "Pumpkin", icon = "🎃", th = "ฟักทอง", en = "Pumpkin" },
	{ id = "Carrot", icon = "🥕", th = "แครอท", en = "Carrot" },
	{ id = "Sunflower", icon = "🌻", th = "ดอกทานตะวัน", en = "Sunflower" },
	{ id = "Chili", icon = "🌶️", th = "พริกขี้หนู", en = "Bird's Eye Chili" },
	{ id = "WitchBerry", icon = "🍇", th = "เบอร์รี่แม่มด", en = "Witch Berry", Event = true },
}
CropBookConfig.ById = {}
for _, c in ipairs(CropBookConfig.Crops) do CropBookConfig.ById[c.id] = c end

-- ขั้นความชำนาญ (ตัวเลขผู้ใช้ OK 2026-10-30: เริ่มต้น 20,000 / ทองแดง 50,000 ผู้ใช้ปรับเอง ที่เหลือตามร่าง)
-- need = จำนวนผลผลิตสะสม · โบนัสสะสมกันทุกขั้นที่ถึง: sell = ราคาขาย +%, grow = เวลาโต -%, star = โอกาสดาวผลผลิต +1 (ไม่เกิน ★5)
-- รางวัล: coins = เหรียญ, tickets = ตั๋วสุ่ม Premium, title = ได้ฉายา "ราชา<พืช>" เลือกโชว์บนหัวได้
CropBookConfig.Tiers = {
	{ id = "Seed", icon = "🌱", th = "เริ่มต้น", en = "Starter", need = 1, coins = 20000 },
	{ id = "Bronze", icon = "🥉", th = "ทองแดง", en = "Bronze", need = 1000, coins = 50000, sell = 0.05 },
	{ id = "Silver", icon = "🥈", th = "เงิน", en = "Silver", need = 10000, tickets = 1, grow = 0.05 },
	{ id = "Gold", icon = "🥇", th = "ทอง", en = "Gold", need = 100000, tickets = 3, star = 0.10 },
	{ id = "Diamond", icon = "💎", th = "เพชร", en = "Diamond", need = 1000000, tickets = 10, sell = 0.10, title = true },
}
CropBookConfig.TICKET_TYPE = "Premium"

-- รางวัลสะสมครบเล่ม (พืชที่ไม่ใช่ Event ทุกชนิด) tier = ทุกชนิดถึงขั้นนี้ / s5 = ทุกชนิดเคยได้ ★5
-- aura = ออร่าเท้า (ชื่อใน CropBookConfig.Auras วาดที่ StarterPlayerScripts.CropAuraFx จาก Attribute CropAura บนตัวผู้เล่น)
CropBookConfig.Sets = {
	{ id = "AllSeed", th = "เก็บครบทุกชนิด", en = "Harvest every crop", tier = 1, coins = 50000 },
	{ id = "AllStar5", th = "★5 ครบทุกชนิด", en = "★5 of every crop", s5 = true, tickets = 2 },
	{ id = "AllBronze", th = "ทองแดงครบทุกชนิด", en = "Bronze in every crop", tier = 2, titleTh = "ชาวไร่ชำนาญ", titleEn = "Skilled Farmer" },
	-- 2026-10-31 ผู้ใช้สั่งเอาออร่าใต้เท้าออก: "ทองครบทุกชนิด" (AllGold) มีแต่ออร่า จึงเอาออกทั้งแถว / "เพชรครบ" เหลือแค่ฉายา
	{ id = "AllDiamond", th = "เพชรครบทุกชนิด", en = "Diamond in every crop", tier = 5, titleTh = "เทพเจ้าแห่งไร่", titleEn = "God of the Fields" },
}

-- ออร่าเท้าจากรางวัลชุด (2026-10-30) ชื่อที่แสดงในแท็บฉายา · หน้าตาอยู่ใน CropAuraFx (STYLES)
-- ว่าง = ไม่มีออร่า (2026-10-31 ผู้ใช้ไม่เอาแล้ว สคริปต์วาด CropAuraFx ย้ายไป ServerStorage._Backup_20261030.CropAuraFx_removed)
-- เปิดคืน: ใส่ GoldenField / FarmGod กลับมา + aura = ... ใน Sets + ย้ายสคริปต์คืน StarterPlayerScripts (ดู CropBookConfig_before_noaura)
CropBookConfig.Auras = {}

-- ขั้นปัจจุบันจากจำนวน (0 = ยังไม่เคยเก็บ)
function CropBookConfig.TierOf(n)
	local idx = 0
	for i, t in ipairs(CropBookConfig.Tiers) do
		if (n or 0) >= t.need then idx = i end
	end
	return idx
end

-- โบนัสรวมของขั้นที่ถึงแล้ว: sell, grow, star
function CropBookConfig.BonusAt(tierIdx)
	local sell, grow, star = 0, 0, 0
	for i = 1, math.min(tierIdx or 0, #CropBookConfig.Tiers) do
		local t = CropBookConfig.Tiers[i]
		sell += t.sell or 0
		grow += t.grow or 0
		star += t.star or 0
	end
	return sell, grow, star
end

-- ฉายาของพืช (ขั้นเพชร)
function CropBookConfig.CropTitle(cropId, lang)
	local c = CropBookConfig.ById[cropId]
	if not c then return nil end
	return lang == "en" and (c.en .. " King") or ("ราชา" .. c.th)
end

-- ชื่อ Attribute โบนัสบนตัวผู้เล่น (เซิร์ฟเวอร์ตั้ง ShopSystem/PlantingSystem อ่าน)
function CropBookConfig.AttrSell(cropId) return "CB_Sell_" .. cropId end
function CropBookConfig.AttrGrow(cropId) return "CB_Grow_" .. cropId end
function CropBookConfig.AttrStar(cropId) return "CB_Star_" .. cropId end

return CropBookConfig
