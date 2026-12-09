-- BACKUP 20261206: game.ReplicatedStorage.DonationConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- DonationConfig: ราคาบริจาค + Developer Product ID ของแต่ละราคา (ใช้ทั้ง DonationGui ฝั่งผู้เล่น และ ProcessReceipt ใน PlantingSystem)
-- วิธีตั้งค่า: สร้าง Developer Product ใน Creator Dashboard ราคาละ 1 ชิ้น แล้วเอา ID มาใส่แทน 0 ด้านล่าง
-- ราคาที่ตั้งใน Dashboard ต้องตรงกับ Amount (เลข Amount ใช้แค่แสดงบนปุ่ม ราคาจริงที่ถูกหักมาจาก Dashboard)
-- ProductId = 0 คือยังไม่ได้ตั้ง ปุ่มนั้นจะขึ้นว่ายังไม่พร้อมแทนการเปิดหน้าจ่ายเงิน

local DonationConfig = {}

DonationConfig.Tiers = {
	{ Amount = 10, ProductId = 3714135993 },
	{ Amount = 30, ProductId = 3714136060 },
	{ Amount = 50, ProductId = 3714136133 },
	{ Amount = 100, ProductId = 3714136162 },
	{ Amount = 300, ProductId = 3714136183 },
	{ Amount = 500, ProductId = 3714136215 },
	{ Amount = 1000, ProductId = 3714136249 },
}

-- คืน tier ของ ProductId นี้ ถ้าเป็นสินค้าบริจาค (ไม่ใช่ = nil)
function DonationConfig.GetTierByProductId(productId)
	if not productId or productId == 0 then return nil end
	for _, tier in ipairs(DonationConfig.Tiers) do
		if tier.ProductId == productId then return tier end
	end
	return nil
end

return DonationConfig
