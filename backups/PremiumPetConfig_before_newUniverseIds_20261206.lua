-- BACKUP 20261206: game.ReplicatedStorage.PremiumPetConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- PremiumPetConfig: สัตว์เลี้ยงระดับพรีเมียม ซื้อด้วย Robux เท่านั้น (2026-10-14 ผู้ใช้ขอ: แม่มดน้อย)
--   ซื้อครั้งแรก = ได้สัตว์ (Lv.1) · ซื้อซ้ำ = +1 เลเวล · ครบ MaxLevel (15) ซื้อไม่ได้แล้ว (ปุ่มปิด + เซิร์ฟเวอร์ไม่เปิดหน้าซื้อ)
--   ไม่อยู่ในตู้สุ่ม แลก/อัปเลเวลด้วยเศษวิญญาณไม่ได้ (ระดับ Premium ไม่มีราคาใน PetLevelConfig)
-- ProductId = Developer Product ที่สร้างใน Creator Dashboard (ราคาตั้งที่นั่น หน้าจออ่านราคาจริงมาแสดงเอง) 0 = ยังไม่ได้สร้าง ปุ่มซื้อในเกมจริงจะปิด
--   ทดสอบใน Studio ตอน ProductId = 0: ตั้ง workspace Attribute "DevPremiumPetSim" = true กดซื้อแล้วได้ของทันที (เขียนข้อมูลจริงของบัญชีที่เล่น!)

local PremiumPetConfig = {}

PremiumPetConfig.Pets = {
	LittleWitch = {
		ProductId = 3718537123, -- 2026-10-14 ผู้ใช้สร้างแล้ว · เลข Developer Product ของ "แม่มดน้อย" (ชิ้นเดียวใช้ทั้งซื้อครั้งแรกและซื้อเพิ่ม +1 เลเวล)
		MaxLevel = 15,
		GiftProductId = 3718617176, -- "ของขวัญแม่มดน้อย" 450 R$ (ผู้ใช้สร้าง 2026-10-15) · 2026-10-15 ส่งแม่มดน้อยให้เพื่อน (Developer Product แยกจาก ProductId) 0 = ยังไม่ได้สร้าง: เกมจริงซ่อนปุ่ม 🎁 / Studio จำลองการซื้อ (ดู ServerScriptService.PremiumPetGift)
		Season = "Halloween2026", -- เปิดขายพร้อมเทศกาลฮาโลวีน (ต้องตรงกับ PetDefinitions.LittleWitch.Season)
		NameEn = "Little Witch", Icon = "🔮",
	},
	-- จิ้งจอกเก้าหาง (2026-11-04 ผู้ใช้สั่ง) ยังเป็นระดับลับ ออกจากตู้อีเวนต์ได้เหมือนเดิม ซื้อในร้านสุดพิเศษแท็บสัตว์เลี้ยง (ซื้อซ้ำ = +1 เลเวล)
	NineTailFox = {
		ProductId = 3728205309, -- "จิ้งจอกเก้าหาง" 299 R$
		MaxLevel = 15,
		GiftProductId = 3728205419, -- "ของขวัญจิ้งจอกเก้าหาง" 299 R$ (เซิร์ฟเวอร์ ServerScriptService.NineTailFoxGift)
		ShopOnly = true, -- แท็บ 💠 ในตู้สุ่มไม่ขึ้นปุ่มซื้อ Robux ยังใช้เศษวิญญาณอัปเลเวลได้เหมือนเดิม
		NameEn = "Nine-Tailed Fox", Icon = "🦊",
	},
	-- ผีน้อยนักปักหุ่น (2026-11-04 ผู้ใช้สั่ง) แบบเดียวกับจิ้งจอกเก้าหาง
	ScarecrowGhost = {
		ProductId = 3728208330, -- "ผีน้อยนักปักหุ่น" 299 R$
		MaxLevel = 15,
		GiftProductId = 3728208498, -- "ของขวัญผีน้อยนักปักหุ่น" 299 R$ (เซิร์ฟเวอร์ ServerScriptService.ScarecrowGhostGift)
		ShopOnly = true,
		NameEn = "Scarecrow Ghost", Icon = "👻",
	},
}

-- เปิดขายอยู่ตอนนี้ไหม (มี Season = เทศกาลนั้นต้องเริ่มแล้ว ใน Studio ตาม DevForceSeason) ใช้ได้ทั้งเซิร์ฟเวอร์และหน้าจอ
function PremiumPetConfig.IsReleased(petId)
	local cfg = PremiumPetConfig.Pets[petId]
	if not cfg then return false end
	if not cfg.Season then return true end
	local SeasonConfig = require(script.Parent:WaitForChild("SeasonConfig"))
	return SeasonConfig.HasStarted(cfg.Season)
end

function PremiumPetConfig.Get(petId)
	return PremiumPetConfig.Pets[petId]
end

function PremiumPetConfig.ByProduct(productId)
	if type(productId) ~= "number" or productId <= 0 then return nil end
	for petId, cfg in pairs(PremiumPetConfig.Pets) do
		if cfg.ProductId == productId then return petId, cfg end
	end
	return nil
end

return PremiumPetConfig
