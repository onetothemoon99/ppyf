-- BACKUP 20261206: game.ReplicatedStorage.ChickenConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- ChickenConfig: ระบบเลี้ยงไก่ (บ้านไก่หลังเดียว แต่ละคนเห็นแค่ไก่ของตัวเอง) ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ (2026-10-20)
-- แผนทั้งหมดดู CHICKEN_FARM.md ในโฟลเดอร์โปรเจกต์ · ช่วงที่ 1 = ซื้อไก่ ซื้อช่อง เติมอาหาร ไข่ออกตามเวลา ขายไข่ ขายไก่
-- อาหารไก่ = ถุงอาหารสัตว์เดิม (IsPetFood ดาว 1-5) · ไข่อยู่ในตะกร้าที่บ้านไก่ ไม่เข้ากระเป๋า
-- ราคาเทียบจากผัก: ถุงอาหาร 1 ถุง = ผัก 2 ชิ้น (ถุง ⭐1 ราว 8-24 เหรียญ, ⭐5 ราว 20-60) → ไข่ 5 ฟองต้องได้มากกว่านั้นหลายเท่า

local ChickenConfig = {}

-- false = ซ่อนทั้งระบบ (ผู้ใช้สั่งซ่อนไว้ก่อน 2026-10-21): ตอนเกมเริ่ม ChickenService ย้าย FarmProps.ChickenYard + FarmProps.ChickenCoop
--   ไป ServerStorage.ChickenFarmHidden (ผู้เล่นไม่เห็น) ไม่โหลด/เซฟข้อมูลไก่ ลานโชว์/ป้ายอันดับไม่ทำงาน · ใน Studio (Edit) ของทุกชิ้นยังอยู่ที่เดิม เปิดคืน = true
-- DEV_ONLY = true: เปิดเฉพาะใน Studio (Play / Team Test) เซิร์ฟจริงซ่อนทั้งระบบ รวมวาปฟาร์มไก่ (ผู้ใช้สั่ง 2026-10-23) · เปิดให้ผู้เล่นจริง = DEV_ONLY = false
ChickenConfig.DEV_ONLY = false -- ผู้ใช้สั่งเอาฟาร์มไก่เข้าเกมก่อนสวนผลไม้ 2026-10-25
ChickenConfig.Enabled = (not ChickenConfig.DEV_ONLY) or game:GetService("RunService"):IsStudio()

ChickenConfig.UNLOCK_LEVEL = 2 -- ระบบพื้นฐาน
ChickenConfig.BREED_LEVEL = 20 -- ผสมพันธุ์ (ช่วงที่ 3)

-- ร้าน
ChickenConfig.CHICKEN_PRICE = 300 -- เหรียญต่อตัว
ChickenConfig.CHICKEN_SELL_PRICE = 100 -- ขายไก่คืนร้าน
ChickenConfig.START_SLOTS = 3 -- (2026-10-20 เคยลอง 1 ช่อง ผู้ใช้สั่งกลับเป็น 3)
ChickenConfig.MAX_SLOTS = 10 -- เดิม 20 (ผู้ใช้สั่งลดเหลือ 10 ตัว 2026-10-20)
-- ราคาช่องที่ 4, 5, ... (ช่องละ x1.6 จาก 2,000) ช่อง 4–10 = 2,000 / 3,200 / 5,100 / 8,200 / 13,100 / 21,000 / 33,600
-- (2026-10-20 เคยลอง 100,000 + 100,000 ต่อช่อง ผู้ใช้สั่งกลับเป็นแบบเดิม)
ChickenConfig.SLOT_PRICE_BASE = 2000
ChickenConfig.SLOT_PRICE_GROWTH = 1.6
function ChickenConfig.SlotPrice(currentSlots)
	if currentSlots >= ChickenConfig.MAX_SLOTS then return nil end
	local n = currentSlots - ChickenConfig.START_SLOTS -- ซื้อไปแล้วกี่ช่อง
	local raw = ChickenConfig.SLOT_PRICE_BASE * ChickenConfig.SLOT_PRICE_GROWTH ^ math.max(0, n)
	return math.floor(raw / 100 + 0.5) * 100
end

-- ไข่
ChickenConfig.EGG_MINUTES = { 10, 9, 8, 7, 6 } -- ตามดาว "ไข่เร็ว"
ChickenConfig.SIZE_MULT = { 1.0, 1.25, 1.5, 1.75, 2.0 } -- ตามดาว "ไข่ใหญ่"
ChickenConfig.GOLD_CHANCE = { 0.01, 0.02, 0.03, 0.04, 0.05 } -- ตามดาว "ไข่ทอง"
-- 2026-10-20 ผู้ใช้สั่งขึ้นราคา ~3 เท่า (เดิม 8/12/18/28/45 ไข่ทอง 500) ให้ผู้เล่นทั่วไปที่ขยันเก็บได้เงินดี (ไข่ไม่ใช้โบนัสขายของสุลต่าน)
ChickenConfig.EGG_PRICE = { 25, 40, 60, 90, 140 } -- ตามดาวอาหารที่กิน
ChickenConfig.GOLD_EGG_PRICE = 1500
ChickenConfig.EGGS_PER_BAG = 5 -- อาหาร 1 ถุง = ไข่กี่ฟอง
ChickenConfig.TROUGH_CAP = 100 -- ถุงในรางได้สูงสุด
ChickenConfig.BASKET_CAP = 500 -- ไข่ในตะกร้าสูงสุด (เต็ม = ไก่หยุดออกไข่)

-- 🧹 เล้าสกปรก (ผู้ใช้เลือกแบบอ่อน + กวาดฟรีกด E ค้าง 2026-10-23): ความสกปรก 0-100% เพิ่มตามเวลาเฉพาะตอนไก่กำลังออกไข่ (มีไก่ + มีอาหาร + แผงไม่เต็ม) รวมตอนออฟไลน์
--   ไม่เกิน DIRT_FREE = ไข่ปกติ · เกินนั้นไข่ช้าลงเรื่อยๆ ถึง x DIRT_MAX_SLOW ตอน 100% (ไม่หยุด) · กวาด = กลับ 0% ได้เหรียญ CLEAN_COINS_PER_PCT ต่อ 1%
ChickenConfig.DIRT_FULL_HOURS = 24 -- สกปรก 0 -> 100% ในกี่ชั่วโมงที่ไก่ออกไข่
ChickenConfig.DIRT_FREE = 50 -- สกปรกไม่เกินนี้ ไข่ไม่ช้าลง
ChickenConfig.DIRT_MAX_SLOW = 1.5 -- สกปรก 100% = เวลาออกไข่ x1.5
ChickenConfig.CLEAN_MIN = 5 -- สกปรกน้อยกว่านี้ = สะอาดอยู่แล้ว กวาดไม่ได้
ChickenConfig.CLEAN_COINS_PER_PCT = 5 -- กวาดตอนสกปรก 100% = 500 เหรียญ (สูงสุดราว 500/วัน)
ChickenConfig.CLEAN_HOLD_SECONDS = 3 -- (เลิกใช้ 2026-10-23 เปลี่ยนเป็นถือไม้กวาดเดินกวาด)
ChickenConfig.DIRT_PER_PILE = 12.5 -- กองดินในลาน 1 กอง = สกปรกเท่านี้ % (100% = 8 กอง) กวาดทีละกอง 2026-10-23
ChickenConfig.SWEEP_RANGE = 7 -- ถือไม้กวาดคลิก = กวาดกองที่ใกล้สุดในระยะนี้ (สตั๊ด)

function ChickenConfig.DirtSlow(dirt)
	dirt = math.clamp(tonumber(dirt) or 0, 0, 100)
	if dirt <= ChickenConfig.DIRT_FREE then return 1 end
	return 1 + (dirt - ChickenConfig.DIRT_FREE) / (100 - ChickenConfig.DIRT_FREE) * (ChickenConfig.DIRT_MAX_SLOW - 1)
end

-- สีขน (Body/Head/Tail = Main, Wing = Wing) · 2026-11-01 ย้อนการปรับสี 2026-10-31 กลับเป็นสีเดิม (ผู้ใช้สั่ง)
ChickenConfig.Colors = {
	White = { Order = 1, Th = "ขาว", En = "White", Main = Color3.fromRGB(255, 252, 245), Wing = Color3.fromRGB(255, 248, 232) },
	Brown = { Order = 2, Th = "น้ำตาล", En = "Brown", Main = Color3.fromRGB(176, 112, 64), Wing = Color3.fromRGB(140, 84, 44) },
	Black = { Order = 3, Th = "ดำ", En = "Black", Main = Color3.fromRGB(58, 56, 62), Wing = Color3.fromRGB(36, 36, 44) },
	-- Bars = แถบดำโปร่งใสแปะคลุมตัวไก่ขาว = ไก่ลายขาวสลับดำ (ผู้ใช้สั่ง 2026-11-05) · Main/Wing = สีขาวดำแทนตัวกรณีไม่มี Texture
	Striped = { Order = 4, Th = "ลาย", En = "Striped", Main = Color3.fromRGB(235, 235, 235), Wing = Color3.fromRGB(70, 70, 76),
		Bars = { Image = "rbxassetid://78737828982098", U = 1.2, V = 0.62, HeadOffset = 0.05 } },
	Gold = { Order = 5, Th = "ทอง", En = "Gold", Main = Color3.fromRGB(255, 205, 60), Wing = Color3.fromRGB(240, 170, 30), Rare = true },
}
ChickenConfig.SHOP_COLORS = { "White", "Brown", "Black" } -- ไก่จากร้าน
ChickenConfig.SHOP_STAR_MAX = 2 -- ไก่จากร้าน ดาวสุ่ม 1-2 ทุกค่า

-- ลานไก่ (ฝั่งเครื่องผู้เล่นใช้วาดไก่) อ่านขอบจาก workspace.FarmProps.ChickenYard.YardArea
ChickenConfig.YARD_PATH = { "FarmProps", "ChickenYard" }

-- ============ ช่วงที่ 3: ผสมพันธุ์ + กลายพันธุ์ (ตัวเลขผู้ใช้ OK 2026-10-20) ============
-- ผสม: ไก่โต 2 ตัว (ไม่พักอยู่) + เหรียญ + ถุงอาหารจากราง -> ไข่ผสม 1 ใบเข้าตู้ฟัก (ลูกสุ่มไว้ตอนผสม กดซ้ำไม่ได้ผลใหม่)
ChickenConfig.BREED_COST = 1000
ChickenConfig.BREED_FOOD_BAGS = 2 -- ใช้ถุงดาวสูงสุดในรางก่อน ถ้าเป็น ⭐5 ทั้งหมด = "อาหารพิเศษ" โอกาสกลายพันธุ์ x PREMIUM_MULT
ChickenConfig.PREMIUM_MULT = 1.5
ChickenConfig.HATCH_SECONDS = 30 * 60 -- ไข่ผสมในตู้ฟัก
ChickenConfig.GROW_SECONDS = 60 * 60 -- ลูกไก่ -> ไก่โต (ลูกไก่ไม่ออกไข่ ไม่ผสม)
ChickenConfig.REST_SECONDS = 2 * 60 * 60 -- พ่อแม่พักหลังผสม (ยังออกไข่ได้ปกติ)
ChickenConfig.STAR_UP = 0.20 -- ลูกได้ดาวพ่อหรือแม่อย่างละครึ่ง แล้ว +1 ดาว 20%
ChickenConfig.STAR_DOWN = 0.10 -- -1 ดาว 10%
ChickenConfig.NEW_COLOR_CHANCE = 0.03 -- ได้สีที่พ่อแม่ไม่มี (รวมสีทอง)
ChickenConfig.GOLD_COLOR_CHANCE = 0.01 -- สีทอง (อยู่ใน 3% ข้างบน)
ChickenConfig.INHERIT_ONE = 0.25 -- พ่อหรือแม่กลายพันธุ์ = ลูกได้แบบเดียวกัน 25%
ChickenConfig.INHERIT_BOTH = 0.50 -- ทั้งคู่แบบเดียวกัน = 50%
-- ฟักไข่จากแผงเก็บไข่ (ผู้ใช้ขอ 2026-10-22): ใช้ไข่ธรรมดา EGG_HATCH_COST ฟอง (ดาวอาหารต่ำก่อน ไม่แตะไข่ทอง) ใส่ตู้ฟัก เวลาเท่าไข่ผสม
--   ได้ลูกไก่แบบไก่ร้าน (สีร้าน ดาว 1-2 ไม่กลายพันธุ์) เป็นทางได้ไก่ตัวใหม่โดยไม่ต้องซื้อ · ใช้ได้ตั้งแต่ UNLOCK_LEVEL (ไม่ต้องรอ Lv 20 แบบผสมพันธุ์)
ChickenConfig.EGG_HATCH_COST = 5
ChickenConfig.EGG_HATCH_ENABLED = false -- ผู้ใช้สั่งปิด 2026-10-29: false = ฟักไข่จากแผงไม่ได้ ซ่อนการ์ด (ไข่ที่ฟักค้างอยู่ยังรับลูกได้) · โค้ดยังอยู่ เปิดกลับด้วย true
ChickenConfig.PITY = 50 -- ผสมครบเท่านี้ไม่ได้กลายพันธุ์ = ครั้งนั้นได้ "เรืองแสง" แน่นอน
ChickenConfig.PITY_MUTATION = "Glow"
ChickenConfig.ANNOUNCE_MUTATIONS = { Crystal = true, Rainbow = true } -- ฟักได้ = ประกาศทั้งเซิร์ฟ

-- กลายพันธุ์ (ไก่ 1 ตัวมีได้ 1 แบบ) Order = หายากน้อย -> มาก · Season = ออกเฉพาะตอนเทศกาลนั้นเปิด (SeasonConfig)
ChickenConfig.Mutations = {
	Glow = { Order = 1, Chance = 0.03, Mult = 1.5, Th = "เรืองแสง", En = "Glow", Icon = "✨" },
	Fire = { Order = 2, Chance = 0.01, Mult = 2, Th = "ไฟ", En = "Fire", Icon = "🔥" },
	Crystal = { Order = 3, Chance = 0.005, Mult = 3, Th = "คริสตัล", En = "Crystal", Icon = "💎" },
	Rainbow = { Order = 4, Chance = 0.001, Mult = 5, Th = "สายรุ้ง", En = "Rainbow", Icon = "🌈" },
	Pumpkin = { Order = 2, Chance = 0.02, Mult = 2, Th = "ฟักทองฮาโลวีน", En = "Halloween Pumpkin", Icon = "🎃", Season = "Halloween2026" },
	-- ไก่ซานต้า (2026-11-29) ตัวเลขเท่าฟักทองฮาโลวีน · หน้าตาใน ChickenLooks (ชุด ChickenTemplates.SantaOutfit)
	-- 2026-12-02 ผู้ใช้สั่งให้ได้ง่ายขึ้น: Chance 0.02 → 0.10 (ผสมปกติ ~9.5%)
	Christmas = { Order = 2, Chance = 0.10, Mult = 2, Th = "ซานต้าคริสต์มาส", En = "Christmas Santa", Icon = "🎅", Season = "ChristmasPlay2026" },
}

-- สีกรอบการ์ดไก่กลายพันธุ์ (ผู้ใช้ขอ 2026-10-26: กรอบตามสีกลายพันธุ์ แทนสีระดับ) เข้มกว่าสีตัวใน ChickenLooks ให้เห็นเส้นชัด · "rainbow" = กรอบไล่สีรุ้ง
-- ไม่กลายพันธุ์ = กรอบสีระดับเดิม (TIERS) · ป้ายชื่อระดับใต้รูปยังเป็นสีระดับ
ChickenConfig.MUT_FRAME = {
	Glow = Color3.fromRGB(70, 210, 200), -- ฟ้าอมเขียว
	Fire = Color3.fromRGB(255, 95, 40), -- ส้มแดง
	Crystal = Color3.fromRGB(55, 115, 245), -- น้ำเงิน
	Pumpkin = Color3.fromRGB(255, 140, 30), -- ส้มฟักทอง
	Christmas = Color3.fromRGB(215, 45, 55), -- แดงคริสต์มาส
	Rainbow = "rainbow",
}

-- ============ ช่วงที่ 4: สมุดไก่ + ลานโชว์ + ป้ายอันดับ (2026-10-20) ============
-- สมุด = สีขน 5 × (ไม่กลายพันธุ์ + กลายพันธุ์ปกติ 4) = 25 ช่อง · พันธุ์เทศกาลเก็บได้แต่ไม่นับใน 25 (ช่องพิเศษ)
-- ได้ไก่ (ซื้อ/ฟัก) แบบไหน = บันทึกถาวร (ขายไก่ไปแล้วก็ยังอยู่)
ChickenConfig.BOOK_MUTS = { "none", "Glow", "Fire", "Crystal", "Rainbow" }
ChickenConfig.BOOK_REWARDS = { -- เก็บครบกี่ช่อง -> รับเหรียญ (กดรับในสมุด)
	-- 2026-10-25 ผู้ใช้สั่งให้รวมครบทุกขั้น = 1,000,000 (เดิม 3k/10k/30k/80k/200k/500k รวม 823,000)
	{ Count = 3, Coins = 5000 },
	{ Count = 6, Coins = 15000 },
	{ Count = 10, Coins = 40000 },
	{ Count = 15, Coins = 100000 },
	{ Count = 20, Coins = 240000 },
	{ Count = 25, Coins = 600000 },
}
ChickenConfig.SHOWCASE_SLOTS = 8 -- แท่นในลานโชว์ (เก่งสุดในเซิร์ฟได้ขึ้นก่อน)

function ChickenConfig.BookKey(colorId, mut)
	return tostring(colorId) .. "|" .. tostring(mut or "none")
end

-- รายการ 25 ช่อง ตามลำดับสี (Order) แล้วกลายพันธุ์
function ChickenConfig.BookEntries()
	local colors = {}
	for id in pairs(ChickenConfig.Colors) do table.insert(colors, id) end
	table.sort(colors, function(a, b) return ChickenConfig.Colors[a].Order < ChickenConfig.Colors[b].Order end)
	local list = {}
	for _, c in ipairs(colors) do
		for _, m in ipairs(ChickenConfig.BOOK_MUTS) do
			table.insert(list, { Color = c, Mut = m ~= "none" and m or nil, Key = ChickenConfig.BookKey(c, m ~= "none" and m or nil) })
		end
	end
	return list
end

-- ระดับไก่ (กรอบสีการ์ด ผู้ใช้ขอ 2026-10-22) = สูงกว่าระหว่าง ดาวรวม 3 ค่า กับ กลายพันธุ์
--   ดาวรวม 3-5 ธรรมดา · 6-8 ดี · 9-11 หายาก · 12-14 ยอดเยี่ยม · 15 ตำนาน
--   กลายพันธุ์: เรืองแสง = หายาก · ไฟ/ฟักทอง = ยอดเยี่ยม · คริสตัล = ตำนาน · สายรุ้ง = เทพ
ChickenConfig.TIERS = {
	{ Id = "common", Th = "ธรรมดา", En = "Common", Color = Color3.fromRGB(170, 170, 170) },
	{ Id = "uncommon", Th = "ดี", En = "Uncommon", Color = Color3.fromRGB(95, 190, 95) },
	{ Id = "rare", Th = "หายาก", En = "Rare", Color = Color3.fromRGB(70, 150, 245) },
	{ Id = "epic", Th = "ยอดเยี่ยม", En = "Epic", Color = Color3.fromRGB(165, 95, 235) },
	{ Id = "legendary", Th = "ตำนาน", En = "Legendary", Color = Color3.fromRGB(245, 170, 30) },
	{ Id = "mythic", Th = "เทพ", En = "Mythic", Color = Color3.fromRGB(255, 90, 170), Rainbow = true },
}
local MUT_TIER = { Glow = 3, Fire = 4, Pumpkin = 4, Christmas = 4, Crystal = 5, Rainbow = 6 }

-- c = { speed, size, gold, mut } (ตัวเล็ก) คืน (เลขระดับ 1-6, ข้อมูลระดับ)
function ChickenConfig.ChickenTier(c)
	local total = (c.speed or 1) + (c.size or 1) + (c.gold or 1)
	local byStars = total >= 15 and 5 or total >= 12 and 4 or total >= 9 and 3 or total >= 6 and 2 or 1
	local tier = math.max(byStars, c.mut and MUT_TIER[c.mut] or 1)
	return tier, ChickenConfig.TIERS[tier]
end

-- ราคาขายไก่ตามระดับ (ผู้ใช้ OK 2026-10-25 เดิม 100 เท่ากันทุกตัว) ใช้ทั้งขายไก่ในเล้าและขายลูกไก่ที่ตู้ฟัก
--   ตั้งต่ำกว่าต้นทุนกันปั๊มเงิน: ไก่ร้าน 300 สูงสุดระดับ "ดี" = 150 · ผสม 1,000 พ่อแม่ 5 ดาวครบได้ลูก "ตำนาน" ~73% = กำไรเล็กน้อยที่ 2,000
ChickenConfig.SELL_BY_TIER = { 100, 150, 400, 800, 2000, 20000 } -- ธรรมดา / ดี / หายาก / ยอดเยี่ยม / ตำนาน / เทพ
ChickenConfig.SELL_GOLD_COAT_MULT = 1.5 -- ขนสีทอง (ได้จากผสมเท่านั้น 1%)

-- c = { color, speed, size, gold, mut } (ตัวเล็ก) คืนราคาขายเป็นเหรียญ
function ChickenConfig.SellPrice(c)
	local tier = ChickenConfig.ChickenTier(c)
	local base = ChickenConfig.SELL_BY_TIER[tier] or ChickenConfig.CHICKEN_SELL_PRICE
	return math.floor(base * (c.color == "Gold" and ChickenConfig.SELL_GOLD_COAT_MULT or 1) + 0.5)
end

-- คะแนนไก่ตัวหนึ่ง (ลำดับบนลานโชว์): กลายพันธุ์หายากก่อน แล้วดาวรวม สีทองบวกเพิ่ม
function ChickenConfig.ChickenScore(c)
	local m = c.mut and ChickenConfig.Mutations[c.mut]
	return (m and m.Order or 0) * 100 + (c.speed + c.size + c.gold) * 5 + (c.color == "Gold" and 20 or 0)
end

-- ============ ช่วงที่ 5: อัปเกรดด้วยเหรียญ + ของ Robux (2026-10-20) ============
-- อัปเกรด (ซื้อที่ลุงไข่ขายไก่) Levels[1] = ค่าเริ่ม ฟรี · Cost = ราคาอัปเกรดมาขั้นนั้น (เผาเหรียญผู้เล่นที่ตันแล้ว)
ChickenConfig.UPGRADES = {
	hatch = { Order = 1, Icon = "⏱", Th = "ตู้ฟักเร็ว", En = "Faster incubator", Unit = "min",
		Levels = { { Value = 30 * 60 }, { Value = 20 * 60, Cost = 20000 }, { Value = 12 * 60, Cost = 80000 }, { Value = 6 * 60, Cost = 250000 } } },
	-- แผงเก็บไข่ (เดิม "ตะกร้าใหญ่") ขยายด้วย Robux เท่านั้น (ผู้ใช้สั่ง 2026-10-20): ซื้อ EGG_TRAY_PRODUCT_ID 1 ครั้ง = +1 ขั้น (ชื่อ id คง "basket" ให้ข้อมูลเดิมใช้ได้)
	-- 2026-10-20 ผู้ใช้สั่งกลับมาซื้อด้วยเหรียญ (ไม่ขาย Robux แล้ว) ราคาเดิม 15k/60k/200k · EGG_TRAY_PRODUCT_ID ไม่ใช้แล้ว
	basket = { Order = 2, Icon = "🥚", Th = "แผงเก็บไข่", En = "Egg tray", Unit = "eggs",
		Levels = { { Value = 500 }, { Value = 1000, Cost = 15000 }, { Value = 2000, Cost = 60000 }, { Value = 5000, Cost = 200000 } } },
	trough = { Order = 3, Icon = "🥣", Th = "รางใหญ่", En = "Bigger trough", Unit = "bags",
		Levels = { { Value = 100 }, { Value = 250, Cost = 15000 }, { Value = 500, Cost = 60000 }, { Value = 1000, Cost = 200000 } } },
}

function ChickenConfig.UpgradeValue(id, level)
	local u = ChickenConfig.UPGRADES[id]
	return u.Levels[math.clamp(level or 1, 1, #u.Levels)].Value
end

-- ของ Robux (0 = ยังไม่ได้สร้างใน Creator Dashboard -> ร้านขึ้น "เร็วๆ นี้" กดไม่ได้) · ราคาเสนอ (ตั้งจริงใน Dashboard)
ChickenConfig.AUTO_FEED_PASS_ID = 2039699230 -- (ผู้ใช้ให้ ID 2026-10-20) Game Pass "🤖 ให้อาหารไก่อัตโนมัติ" เสนอ 199 R$: รางเหลือน้อยกว่า 20% เทถุงอาหารจากกระเป๋าให้เอง กระเป๋าไม่มี = ดึงจากเครื่องทำอาหารสัตว์ (ตอนออนไลน์)
ChickenConfig.AUTO_SELL_ENABLED = false -- ผู้ใช้สั่งเอาออกไปก่อน 2026-10-20: false = ไม่ขายอัตโนมัติ และซ่อนการ์ดในร้าน (โค้ดยังอยู่ เปิดกลับได้ด้วย true)
ChickenConfig.AUTO_SELL_PASS_ID = 0 -- Game Pass "💰 ขายไข่อัตโนมัติ" เสนอ 149 R$: ตะกร้าเกิน 90% ขายให้เอง ไก่ไม่หยุดออกไข่
ChickenConfig.INSTANT_HATCH_PRODUCT_ID = 3720361557 -- (ผู้ใช้ให้ ID 2026-10-20: "สำเร็จทันที" 23 R$) Developer Product "⚡ ฟักทันที" เสนอ 25 R$: ได้คูปอง 1 ใบ ไข่ในตู้ฟักเสร็จทันที (ไม่มีไข่ = เก็บคูปองไว้ใช้ครั้งหน้า)
ChickenConfig.SPEEDUP_PRODUCT_ID = 3723285965 -- (ผู้ใช้ให้ ID 2026-10-28) Developer Product "⏩ เร่งเวลาไก่": ไก่ 1 ตัว ลูกไก่ = โตทันที / พ่อแม่ที่พักหลังผสม = หายพักทันที · ใบเสร็จมาตอนตัวนั้นไม่ต้องเร่งแล้ว = ได้คูปอง 1 ใบ
ChickenConfig.SPEEDUP_COIN_PRICE = 10000000 -- (ผู้ใช้ขอ 2026-11-02) ⏩ เร่งเวลาไก่ด้วยเหรียญ 10M ต่อไก่ 1 ตัว (ปุ่มที่สองในป๊อปอัป ข้างปุ่ม Robux)
ChickenConfig.EGG_TRAY_PRODUCT_ID = 0 -- Developer Product "🥚 ขยายแผงเก็บไข่ +1 ขั้น" เสนอ 49 R$ (500 -> 1,000 -> 2,000 -> 5,000 ฟอง ซื้อได้ 3 ครั้ง)
-- ส่งให้เพื่อนเป็นของขวัญ (ผู้ใช้ขอ 2026-10-23) Developer Product แยกจากของที่ซื้อให้ตัวเอง (Game Pass ส่งให้คนอื่นไม่ได้) · 0 = ยังไม่ได้สร้าง (Studio กดส่ง = จำลองการซื้อ เกมจริงซ่อนปุ่ม)
--   ให้อาหารอัตโนมัติ = เพื่อนได้สิทธิ์ถาวรเหมือนมี Game Pass (เก็บเป็น giftFeed ในข้อมูลไก่) · ฟักทันที = เพื่อนได้คูปอง 1 ใบ ส่งซ้ำได้
ChickenConfig.AUTO_FEED_GIFT_PRODUCT_ID = 3721246128 -- (ผู้ใช้ให้ ID 2026-10-23) "ให้อาหารไก่อัตโนมัติ (ของขวัญ)"
ChickenConfig.INSTANT_HATCH_GIFT_PRODUCT_ID = 3721246800 -- (ผู้ใช้ให้ ID 2026-10-23) "คูปองฟักทันที (ของขวัญ)"
-- ราคาสำรอง: เซิร์ฟดึงราคาจริงจาก Creator Dashboard ทุก 10 นาที (ChickenService livePriceHint, 2026-10-28) ใช้ค่านี้เฉพาะตอนดึงไม่ได้/ยังไม่ตั้ง ID
ChickenConfig.PRICE_HINT = { autoFeed = 199, autoSell = 149, instantHatch = 25, eggTray = 49, speedUp = 15 }
ChickenConfig.AUTO_FEED_BELOW = 0.20 -- รางต่ำกว่าสัดส่วนนี้ = เติม
ChickenConfig.AUTO_FEED_MACHINE_GAP = 60 -- วินาที: ดึงจากเครื่องทำอาหารสัตว์ได้ครั้งละห่างเท่านี้ (เครื่องทำทีละถุง กันเขียน DataStore + แจ้งเตือนถี่) 2026-11-05
-- 🧹 ทำความสะอาดอัตโนมัติ (ผู้ใช้ขอ 2026-10-28) มากับ Game Pass ให้อาหารอัตโนมัติ (รวมของขวัญ giftFeed)
--   สกปรกถึง % ที่ผู้เล่นเลือก = กลับเป็น 0% ทันที รวมตอนออฟไลน์ · ไม่ได้เหรียญ (อยากได้เหรียญกวาดเองได้) · 0 = ปิด
ChickenConfig.AUTO_CLEAN_STEPS = { 30, 50, 70, 90, 0 } -- ลำดับปุ่มกดวน
ChickenConfig.AUTO_CLEAN_DEFAULT = 50
ChickenConfig.AUTO_SELL_AT = 0.90 -- ตะกร้าเกินสัดส่วนนี้ = ขาย

-- ============ ช่วงที่ 6: ประกวดไก่รายสัปดาห์ + หอเกียรติยศ (ผู้ใช้ OK 2026-10-22) ============
-- สัปดาห์ = จันทร์ 00:00 ถึงอาทิตย์ 23:59 เวลาไทย · ส่งไก่ได้คนละ 1 ตัว เปลี่ยนได้ตลอดสัปดาห์ (ไก่ยังอยู่ในเล้า) · อันดับรวมทุกเซิร์ฟ
-- คะแนนเท่ากัน = ส่งก่อนชนะ · รางวัลกดรับได้ในสัปดาห์ถัดไป (หน้า 🏆 ประกวด)
ChickenConfig.CONTEST_WEEK_START = 320400 -- unix ของจันทร์ 5 ม.ค. 1970 00:00 เวลาไทย (นับสัปดาห์จากตรงนี้)
ChickenConfig.CONTEST_WEEK_SECONDS = 7 * 24 * 3600
-- หัวข้อหมุนตามเลขสัปดาห์ · Stat(c) = ค่าหลักของหัวข้อ (เท่ากัน = คะแนนไก่รวมตัดสิน)
ChickenConfig.CONTEST_THEMES = {
	{ Id = "best", Icon = "🏅", Th = "ไก่เก่งที่สุด", En = "Best chicken", Hint = { "คะแนนรวมแบบลานโชว์ (สายพันธุ์ + ดาวรวม + สีทอง)", "Overall score (mutation + total stars + gold colour)" } },
	{ Id = "speed", Icon = "⚡", Th = "ไข่เร็วที่สุด", En = "Fastest layer", Hint = { "ดาวไข่เร็วมากสุดชนะ", "Most speed stars wins" } },
	{ Id = "size", Icon = "🥚", Th = "ไข่ใหญ่ที่สุด", En = "Biggest eggs", Hint = { "ดาวไข่ใหญ่มากสุดชนะ", "Most size stars wins" } },
	{ Id = "gold", Icon = "✨", Th = "ไข่ทองที่สุด", En = "Golden touch", Hint = { "ดาวไข่ทองมากสุดชนะ", "Most gold stars wins" } },
	{ Id = "mut", Icon = "🌈", Th = "สายพันธุ์หายากที่สุด", En = "Rarest mutation", Hint = { "สายพันธุ์หายากกว่าชนะ (สายรุ้ง > คริสตัล > ไฟ > เรืองแสง)", "Rarer mutation wins (Rainbow > Crystal > Fire > Glow)" } },
	-- (2026-11-17 first) ผู้ใช้สั่ง: ไม่นับคะแนนไก่ นับจากคนที่ส่งก่อน · เปลี่ยนไก่ได้ เวลาส่งครั้งแรกยังอยู่ (ChickenService.contestEnter)
	{ Id = "first", Icon = "🏃", Th = "ส่งเร็วที่สุด", En = "First to enter", Hint = { "ส่งก่อนชนะ ไม่ดูค่าของไก่ (เปลี่ยนไก่ทีหลัง = เวลาส่งเดิม)", "Earliest entry wins, chicken stats don't count (switching keeps your time)" } },
	-- (2026-11-17 idThemes) ผู้ใช้สั่ง: หมายเลขไก่ (#) ต่ำสุด/สูงสุด · เลขนับแยกต่อผู้เล่น (data.nextId) เท่ากัน = ส่งก่อนชนะ
	{ Id = "lowid", Icon = "🔢", Th = "หมายเลขไก่ต่ำสุด", En = "Lowest number", Hint = { "ไก่ # น้อยสุดชนะ", "Smallest chicken # wins" } },
	{ Id = "highid", Icon = "🔢", Th = "หมายเลขไก่สูงสุด", En = "Highest number", Hint = { "ไก่ # มากสุดชนะ", "Biggest chicken # wins" } },
	-- (2026-11-30 santa) ผู้ใช้สั่ง: สัปดาห์ 7 ธ.ค. 2026 = ไก่ซานต้า · ไก่พันธุ์ซานต้า (Mutations.Christmas) ชนะพันธุ์อื่นทุกตัว ซานต้าด้วยกันดูคะแนนรวม · ไก่อื่นส่งได้แต่อยู่ท้าย
	{ Id = "santa", Icon = "🎅", Th = "ไก่ซานต้า", En = "Santa chicken", Hint = { "ไก่ซานต้า 🎅 ชนะไก่พันธุ์อื่น ซานต้าด้วยกันดูคะแนนรวม", "Santa 🎅 chickens beat every other breed; between Santas the overall score wins" } },
}
-- (2026-11-30 santa) หัวข้อพิเศษเฉพาะสัปดาห์ (เลขสัปดาห์ = Id หัวข้อ) ทับลำดับหมุนเฉพาะสัปดาห์นั้น สัปดาห์อื่นหมุนตามเดิม (หัวข้อที่ถูกทับ = ข้ามไปรอบนี้)
--   2970 = จ. 7 ธ.ค. 2026 00:00 – อา. 13 ธ.ค. 23:59 เวลาไทย (เดิม best)
ChickenConfig.CONTEST_WEEK_OVERRIDES = {
	[2970] = "santa",
}
-- (2026-11-17) รอบใหม่เริ่มสัปดาห์ 2968 (จ. 23 พ.ย. 2026 00:00 เวลาไทย) สัปดาห์ก่อนหน้านั้นหมุน 5 หัวข้อเดิม (หัวข้อสัปดาห์ที่เล่นอยู่ไม่เปลี่ยนกลางทาง)
--   ลำดับหมุนตาม CONTEST_ROTATION_V2 (Id) เพิ่มหัวข้อใหม่ = ใส่ใน CONTEST_THEMES + ใส่ Id ในลำดับ (เปลี่ยนลำดับหลัง publish = หัวข้อสัปดาห์ที่เล่นอยู่อาจเปลี่ยน)
ChickenConfig.CONTEST_THEMES_V2_FROM = 2968
ChickenConfig.CONTEST_OLD_THEME_COUNT = 5
ChickenConfig.CONTEST_ROTATION_V2 = { "first", "highid", "best", "speed", "lowid", "size", "gold", "mut" } -- highid ย้ายมาสัปดาห์ 30 พ.ย. (ผู้ใช้สั่ง 2026-11-17)
ChickenConfig.CONTEST_ID_BASE = 1000000 -- lowid: คะแนน = ค่านี้ - เลขไก่ (เลขน้อย = คะแนนมาก)
-- 2026-11-01 ผู้ใช้สั่ง: รางวัล = คูปองฟักไข่ทันที (data.hatchTokens) + เหรียญ (เดิม ตั๋วพรีเมียม 5/3/1 + 100k/50k/20k, ไม่ติด 5k)
ChickenConfig.CONTEST_REWARDS = { -- อันดับ <= MaxRank ได้แถวแรกที่ตรง · HatchTokens = คูปองฟักไข่ทันที
	{ MaxRank = 1, HatchTokens = 3, Coins = 1000000 },
	{ MaxRank = 3, HatchTokens = 2, Coins = 750000 },
	{ MaxRank = 10, HatchTokens = 1, Coins = 500000 },
}
ChickenConfig.CONTEST_PARTICIPATION_COINS = 250000 -- ส่งแต่ไม่ติด 10 อันดับ

function ChickenConfig.ContestWeek(t)
	return (t - ChickenConfig.CONTEST_WEEK_START) // ChickenConfig.CONTEST_WEEK_SECONDS
end

function ChickenConfig.ContestWeekEnds(week)
	return ChickenConfig.CONTEST_WEEK_START + (week + 1) * ChickenConfig.CONTEST_WEEK_SECONDS
end

function ChickenConfig.ContestTheme(week)
	local list = ChickenConfig.CONTEST_THEMES
	local override = ChickenConfig.CONTEST_WEEK_OVERRIDES[week]
	if override then
		for _, th in ipairs(list) do
			if th.Id == override then return th end
		end
	end
	if week < ChickenConfig.CONTEST_THEMES_V2_FROM then
		return list[week % ChickenConfig.CONTEST_OLD_THEME_COUNT + 1]
	end
	local rot = ChickenConfig.CONTEST_ROTATION_V2
	local id = rot[(week - ChickenConfig.CONTEST_THEMES_V2_FROM) % #rot + 1]
	for _, th in ipairs(list) do
		if th.Id == id then return th end
	end
	return list[1]
end

-- (2026-11-17 first) เวลาส่งจากค่าในอันดับ (คะแนน × 1,000,000 + ส่งเร็ว) → วินาทีนับจากต้นสัปดาห์ (จ. 00:00 เวลาไทย)
function ChickenConfig.ContestSince(value)
	return math.max(0, ChickenConfig.CONTEST_WEEK_SECONDS - 1 - (value or 0) % 1000000)
end
-- (2026-11-17 idThemes) คะแนน lowid/highid → เลขไก่ #
function ChickenConfig.ContestIdFromStat(themeId, stat)
	stat = stat or 0
	if themeId == "lowid" then return ChickenConfig.CONTEST_ID_BASE - stat end
	return stat
end
local DAY_TH = { "จ.", "อ.", "พ.", "พฤ.", "ศ.", "ส.", "อา." }
local DAY_EN = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
function ChickenConfig.ContestSinceText(since, thai)
	since = math.max(0, math.floor(since or 0))
	local day = math.clamp(since // 86400 + 1, 1, 7)
	return string.format("%s %02d:%02d:%02d", (thai and DAY_TH or DAY_EN)[day], (since % 86400) // 3600, (since % 3600) // 60, since % 60)
end

-- คะแนนประกวด (ไม่รวมเวลาส่ง) c = { color, speed, size, gold, mut }
-- (2026-11-17 idThemes) chickenId = เลข # ของไก่ (คีย์ใน data.chickens) ใช้กับ lowid / highid
function ChickenConfig.ContestStat(themeId, c, chickenId)
	local num = math.max(1, math.floor(tonumber(chickenId) or 1))
	if themeId == "highid" then return math.min(num, ChickenConfig.CONTEST_ID_BASE - 1) end
	if themeId == "lowid" then return math.max(1, ChickenConfig.CONTEST_ID_BASE - num) end
	local base = ChickenConfig.ChickenScore(c)
	if themeId == "speed" then return c.speed * 1000 + base end
	if themeId == "size" then return c.size * 1000 + base end
	if themeId == "gold" then return c.gold * 1000 + base end
	if themeId == "mut" then
		local m = c.mut and ChickenConfig.Mutations[c.mut]
		return (m and m.Order or 0) * 1000 + base
	end
	if themeId == "first" then return 0 end -- (2026-11-17 first) ไม่ดูค่าไก่ อันดับ = เวลาส่งล้วนๆ
	if themeId == "santa" then return (c.mut == "Christmas" and 1000 or 0) + base end -- (2026-11-30 santa) ซานต้า = หลักพัน 1
	return base
end

function ChickenConfig.ContestReward(rank)
	for _, r in ipairs(ChickenConfig.CONTEST_REWARDS) do
		if rank and rank <= r.MaxRank then return r end
	end
	return nil
end

-- หอเกียรติยศ: ไก่โต 5 ดาวครบ 3 ค่า ปลดเกษียณได้ (ออกจากเล้า) ได้ราคาไข่ +2% ต่อตัว ถาวร สูงสุด 10 ตัว
ChickenConfig.HALL_MAX = 10
ChickenConfig.HALL_BONUS = 0.02
-- นำไก่ออกจากหอเกียรติยศกลับเล้า (ผู้ใช้ขอ 2026-11-02) เสียเหรียญต่อตัว · เล้าต้องมีช่องว่าง 1 ช่อง · โบนัสราคาไข่ลดตามจริง · ปลดเกษียณซ้ำ = ไม่ได้ XP
ChickenConfig.HALL_UNRETIRE_PRICE = 5000000

function ChickenConfig.CanRetire(c)
	return c.speed >= 5 and c.size >= 5 and c.gold >= 5
end

-- XP เลเวลผู้เล่นจากฟาร์มไก่ (ผู้ใช้ขอ 2026-10-26) น้อยกว่าปลูกผัก (เก็บเกี่ยว 1 ต้นสูงสุด 50 XP) เพราะไข่ออกเองตอนออฟไลน์ด้วย
--   ซื้อไก่ไม่ได้ XP (กันเอาเหรียญแลกเลเวล) · ช่องสมุดใหม่ได้เพิ่มทั้งตอนซื้อและตอนฟัก
ChickenConfig.XP = {
	EGG = 2, -- ขายไข่ธรรมดา ต่อฟอง
	GOLD_EGG = 20, -- ขายไข่ทอง ต่อฟอง
	BREED = 30, -- ผสมพันธุ์ 1 ครั้ง
	HATCH = 50, -- รับลูกไก่เข้าเล้า หรือขายลูกที่ตู้ฟัก
	NEW_BOOK = 200, -- ได้ช่องสมุดไก่ใหม่ (ซื้อ/ฟัก)
	SWEEP_PILE = 5, -- กวาดกองดิน 1 กอง
	RETIRE = 500, -- ปลดเกษียณเข้าหอเกียรติยศ
}

function ChickenConfig.MutationLabel(id, th)
	local m = id and ChickenConfig.Mutations[id]
	if not m then return nil end
	return m.Icon .. " " .. (th and m.Th or m.En)
end

function ChickenConfig.EggSeconds(speedStar)
	return (ChickenConfig.EGG_MINUTES[math.clamp(speedStar or 1, 1, 5)] or 10) * 60
end

function ChickenConfig.EggPrice(foodStar, sizeStar, mutation)
	local base = ChickenConfig.EGG_PRICE[math.clamp(foodStar or 1, 1, 5)]
	local mult = ChickenConfig.SIZE_MULT[math.clamp(sizeStar or 1, 1, 5)]
	local mut = mutation and ChickenConfig.Mutations[mutation]
	return math.floor(base * mult * (mut and mut.Mult or 1) + 0.5)
end

return ChickenConfig
