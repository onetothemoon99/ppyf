-- BACKUP 20261206: game.ReplicatedStorage.PetSlotConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- PetSlotConfig: จำนวนสัตว์เลี้ยงที่พาออกมาพร้อมกันได้
-- ปกติ BASE_SLOTS ตัว ซื้อ Game Pass "ช่องสัตว์ +1" ได้เพิ่ม BONUS_SLOTS (เช็กที่ PetManager ตั้ง Attribute "PetSlots" บนตัวผู้เล่น)
local PetSlotConfig = {}

PetSlotConfig.GAMEPASS_ID = 2001134393
PetSlotConfig.BASE_SLOTS = 2
PetSlotConfig.BONUS_SLOTS = 1
-- ของขวัญ "ช่องสัตว์ +1": Game Pass ซื้อให้คนอื่นไม่ได้ จึงขายเป็น Developer Product (ServerScriptService.PetSlotGift) 0 = ยังไม่ได้สร้างสินค้า
PetSlotConfig.GIFT_PRODUCT_ID = 3715828318 -- Developer Product "ของขวัญช่องสัตว์ +1"

return PetSlotConfig
