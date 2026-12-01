-- BACKUP 2026-12-01: ReplicatedStorage.LuckConfig (ModuleScript) before opening the EXP scarecrow for real players (XP_BOOSTER_DEV_ONLY true -> false)
-- Restore: in Studio open ReplicatedStorage.LuckConfig, replace its whole Source with everything below the "-- ==== SOURCE ====" line.
-- ==== SOURCE ====
-- LuckConfig: ค่าโชค (ใช้ร่วมกันทั้งเซิร์ฟเวอร์และฝั่งผู้เล่น)
-- ค่าโชครวม = หุ่นทุกตัวที่ต้นอยู่ในรัศมี (ของใครปักก็ได้) + สัตว์เลี้ยง "นำโชค" ของคนปลูก บวกกันทั้งหมด
-- เช่น หุ่นฟาง (โชค 20) สองตัว + หุ่นทองคำ (โชค 100) อีกตัว = x140 (ไม่มีแหล่งไหนเลย = x1)
-- ชื่อระดับ "x50"/"x100" เป็นแค่รหัสภายใน (บันทึกอยู่ในกระเป๋าผู้เล่นแล้ว ห้ามเปลี่ยน) ค่าโชคจริงดูที่ Luck
-- หุ่นฟาง x50 ใช้ค่าโชค 20, หุ่นทองคำ x100 ใช้ค่าโชค 100

local LuckConfig = {}

-- น้ำหนักสุ่ม "คุณภาพต้น" 1-5 ตอนปลูก (x1 = ไม่มีโชค) ดาวผลผลิตสุ่มต่อจากคุณภาพต้นอีกที (HARVEST_ODDS ใน PlantingSystem)
LuckConfig.BASE_WEIGHTS = { 50, 25, 15, 7, 3 }

-- หุ่นแต่ละระดับ (ค่า Tier ตั้งอยู่บน Tool เป็น Attribute "BoosterTier" ไม่มี = x50)
-- แต่ละคนปักได้พร้อมกันระดับละ MaxActive ตัว (นับแยกระดับ)
LuckConfig.DEFAULT_BOOSTER_TIER = "x50"
LuckConfig.BoosterTiers = {
	-- Template = ชื่อโมเดลใน ServerStorage.BoosterTemplates, PreviewName = ชื่อโมเดลใน ReplicatedStorage.ItemPreviewModels (รูปในร้าน/ช่องไอเทม)
	x50 = { Luck = 20, Radius = 15, Lifetime = 300, MaxActive = 1,   -- ซื้อด้วยเหรียญ (หุ่นข้าวโพดดวงดีเดิม)
		Template = "QualityBoosterTemplate", PreviewName = "QualityBooster" },
	-- Robux เท่านั้น รัศมี 2 เท่า อยู่ 15 นาที หุ่นโคลเวอร์สี่แฉก + ออร่าสีรุ้ง (x50 ใช้สีทองเดิม) ซื้อผ่าน Developer Product นี้
	-- AuraColor = สีหลักของเอฟเฟกต์ตอนถือ/กรอบการ์ด (ตอนปักจะไล่สีรุ้งเพราะ Rainbow = true)
	x100 = { Luck = 100, Radius = 30, Lifetime = 900, MaxActive = 1, ProductId = 3714157810,
		-- ของขวัญ: ซื้อให้เพื่อน (สินค้าแยกจาก ProductId) ServerScriptService.LuckBoosterGift 0 = ยังไม่ได้สร้างสินค้า ใส่ ID แล้วปุ่ม 🎁 จะขึ้นในเกมจริง
		GiftProductId = 3715868092,
		AuraColor = Color3.fromRGB(120, 230, 120), Rainbow = true,
		Template = "LuckyCloverTemplate", PreviewName = "QualityBoosterX100" },
	-- หุ่น EXP (2026-11-19 ผู้ใช้สั่ง ดู EXP_SCARECROW.md): Kind = "Xp" = ไม่ให้โชค/ดาวขั้นต่ำ (ทุกที่ที่นับหุ่นโชคต้องข้ามด้วย LuckConfig.IsXpBooster)
	-- ยืนในวงตอนได้ XP (เก็บผัก/ตกปลา/นาก/ขายไข่/กวาดดิน) = เจ้าของหุ่น x XpMult / คนอื่น x XpMultOther · อยู่หลายวง = ค่าสูงสุดค่าเดียว (GetXpMultAt)
	-- Price = ราคาในร้านเมล็ด (ShopSystem) ขายคืนได้ครึ่งราคา
	xp = { Kind = "Xp", Luck = 0, XpMult = 1.5, XpMultOther = 1.25, Radius = 15, Lifetime = 300, MaxActive = 1, Price = 40000,
		AuraColor = Color3.fromRGB(255, 110, 70),
		Template = "XpScarecrowTemplate", PreviewName = "XpBooster" },
}
-- หุ่น EXP เปิดเฉพาะ dev (2026-11-19 ผู้ใช้สั่ง "เปิดใช้แค่ dev ก่อน"): true = มีเฉพาะใน Studio · เซิร์ฟจริงไม่มีระดับ xp เลย
--   (ร้านไม่ขาย/รับซื้อคืน · ผีน้อยไม่ปัก · ป้ายบัฟไม่ขึ้น · XP ปกติ · หุ่น EXP ที่ค้างในกระเป๋าจากการทดสอบยังเก็บไว้แต่ปักไม่ได้ ดู BoosterPlacementSystem.getToolTierId)
--   เปิดให้ผู้เล่นจริง = ตั้ง false แล้ว Publish
LuckConfig.XP_BOOSTER_DEV_ONLY = true
if LuckConfig.XP_BOOSTER_DEV_ONLY and not game:GetService("RunService"):IsStudio() then
	LuckConfig.BoosterTiers.xp = nil
end
-- (rest of the module unchanged by this edit — only the XP_BOOSTER_DEV_ONLY line above was changed.
--  To restore, open ReplicatedStorage.LuckConfig and set LuckConfig.XP_BOOSTER_DEV_ONLY = true again.
--  Full source at backup time: 17079 bytes, hash (h*31+byte mod 2147483647) = 144529999.)
