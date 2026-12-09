-- BACKUP 20261206: game.ReplicatedStorage.AutoFeederConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- AutoFeederConfig: ชามอาหารอัตโนมัติ (Game Pass) ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ
--   เติมอาหารสัตว์ (จากเครื่องทำอาหารสัตว์) ลงชาม สัตว์ที่พาออกมากินเองเมื่อหิวต่ำกว่าที่ตั้ง ใช้ได้ทุกที่ (พกติดตัว)

local AutoFeederConfig = {}

AutoFeederConfig.GAMEPASS_ID = 1998260629
-- ของขวัญชามอาหารอัตโนมัติ: Game Pass ซื้อให้คนอื่นไม่ได้ จึงขายเป็น Developer Product (AutoFeeder ฝั่งเซิร์ฟเวอร์) 0 = ยังไม่ได้สร้างสินค้า
AutoFeederConfig.GIFT_PRODUCT_ID = 3715846020 -- Developer Product "ของขวัญชามอาหารอัตโนมัติ"
AutoFeederConfig.UNLIMITED_CAPACITY = true   -- true = เก็บอาหารในชามได้ไม่จำกัด
AutoFeederConfig.CAPACITY = 100                 -- ใช้เป็นเพดานสำรองเมื่อปิด UNLIMITED_CAPACITY
-- เครื่องทำอาหารสัตว์ย้ายอาหารที่ทำเสร็จเข้าชามเองก็ต่อเมื่อในชามมีต่ำกว่านี้ (ถุง) ตั้งแต่เท่านี้ขึ้นไป = ค้างไว้ให้กดรับที่เครื่อง
-- (ผู้เล่นเติมลงชามเองได้ไม่จำกัดตามเดิม จำนวนในชามยังนับรวมอาหารที่ไหลเข้ามาทุกถุง) กลับมาต่ำกว่านี้เมื่อไหร่ ไหลเข้าชามต่ออัตโนมัติ
AutoFeederConfig.AUTO_FILL_BELOW = 3000
AutoFeederConfig.THRESHOLDS = { 30, 50, 70, 90 } -- ให้กินเมื่อหิวต่ำกว่า (%) ให้ผู้เล่นเลือก
AutoFeederConfig.DEFAULT_THRESHOLD = 50
AutoFeederConfig.FEED_COOLDOWN = 2.5            -- วินาที ระหว่างคำต่อตัว (กินทีละถุงจนเกินที่ตั้ง)
AutoFeederConfig.LOW_WARNING = 5                -- เหลือเท่านี้แจ้งเตือนใกล้หมด

return AutoFeederConfig
