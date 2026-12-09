-- BACKUP 20261206: game.ReplicatedStorage.AchievementConfig before 'drop10' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- AchievementConfig: เหรียญตรา Roblox จากยอดสะสมตลอดกาล (2026-11-04) ใช้ร่วมกันทั้งเซิร์ฟเวอร์ (AchievementService) และหน้าจอในอนาคต
-- เพิ่มตรา: สร้างตราบน Creator Dashboard แล้วเพิ่มแถวใน Tiers ของหมวดนั้น (id = Badge ID ไม่ต้องแก้ DataStore)
-- รูปเหรียญอยู่ในโปรเจกต์ art/badges (generate.js)

local AchievementConfig = {}

-- DEV_ONLY = true: เปิดเฉพาะใน Studio (Play / Team Test) เซิร์ฟจริงซ่อนทั้งระบบ ไม่นับ ไม่มอบตรา ไม่จ่ายเหรียญ ไม่มีปุ่มใน ☰ (ผู้ใช้สั่ง 2026-11-04) · เปิดให้ผู้เล่นจริง = DEV_ONLY = false ดู ACHIEVEMENTS.md
AchievementConfig.DEV_ONLY = false -- 2026-11-16 ผู้ใช้สั่ง "เปิดระบบได้เลยจะเอาเข้าจริงแล้ว" (เดิม true) · backup: backups/AchievementConfig_before_goLive_20261116.lua
AchievementConfig.ENABLED = (not AchievementConfig.DEV_ONLY) or game:GetService("RunService"):IsStudio()
AchievementConfig.WINDOW = 600 -- ช่วงเวลาตรวจยอดผิดปกติ (วินาที)
AchievementConfig.AWARD_RETRY = 120 -- มอบตราไม่สำเร็จ ลองใหม่ทุกกี่วินาที

-- coins = รางวัลเหรียญครั้งเดียวต่อบัญชี (2026-11-04 ผู้ใช้กำหนด) · image = iconImageId ของตรา (หน้าต่าง AchievementGui ใช้แสดงรูป) · Tiers เรียงจากน้อยไปมาก · ค่าเพดานต่อ WINDOW กันปั๊มยอด ส่วนที่เกินไม่ถูกนับ
AchievementConfig.Lines = {
	-- ตราต้อนรับ: มอบตอนโหลดข้อมูลครั้งแรก (AchievementService.onPlayerAdded) · hideTotal = ไม่แสดงยอดสะสมในหน้าต่าง
	join = {
		order = 0, icon = "🎉", th = "ยินดีต้อนรับ", en = "Welcome", hideTotal = true,
		descTh = "ได้เข้าร่วม พักผ่อนหย่อนฟาร์ม", descEn = "Joined Chilling At Farm",
		Tiers = {
			{ need = 1, id = 2864899233197220, image = 86224016645610, th = "จุดเริ่มต้นของชาวสวน", en = "A Gardener's Beginning" },
		},
	},
	plant = {
		order = 1, icon = "🌱", th = "ปลูกพืช", en = "Planting",
		descTh = "ปลูกพืชครบ %s ต้น", descEn = "Plant %s crops",
		Tiers = {
			{ need = 10, id = 3069906135594246, image = 91181488186511, coins = 100000, th = "นักปลูกฝึกหัด", en = "Apprentice Planter" },
			{ need = 100, id = 703410877988170, image = 126896635159406, coins = 350000, th = "ชาวไร่ขยัน", en = "Hardworking Farmer" },
			{ need = 1000, id = 1646496349429969, image = 75786558881712, coins = 750000, th = "เซียนแปลงผัก", en = "Veggie Plot Master" },
			{ need = 10000, id = 3816612772573592, image = 119311145315529, coins = 1500000, th = "ตำนานชาวสวน", en = "Legendary Gardener" },
			{ need = 100000, id = 2802396583262652, image = 75932166263965, coins = 3000000, th = "เจ้าแห่งผืนดิน", en = "Lord of the Land" },
			{ need = 1000000, id = 3411879847380939, image = 86061144001275, coins = 5000000, th = "เทพแห่งการเพาะปลูก", en = "Farming Deity" }, -- 2026-11-19 ให้ตรงรูปบน Dashboard (เดิม 83103360296792 รูปเก่า) · backup: backups/AchievementConfig_before_plant1MIcon_20261119.lua
			{ need = 10000000, id = 2499063859112635, image = 96646907120729, coins = 10000000, th = "ผู้สร้างโลกสีเขียว", en = "Green World Maker" },
		},
	},
	fish = {
		order = 2, icon = "🎣", th = "ตกปลา", en = "Fishing",
		descTh = "ตกปลาครบ %s ตัว", descEn = "Catch %s fish",
		Tiers = {
			{ need = 10, id = 992621926129590, image = 81912160577442, coins = 100000, th = "นักตกปลาฝึกหัด", en = "Apprentice Angler" },
			{ need = 100, id = 2564445070643858, image = 73601621000986, coins = 350000, th = "นักตกปลามือฉมัง", en = "Skilled Angler" },
			{ need = 1000, id = 876813979511547, image = 87183935166614, coins = 750000, th = "ราชานักตกปลา", en = "Master Angler" },
			{ need = 10000, id = 1188632024616960, image = 74985373631325, coins = 1500000, th = "นักตกปลาในตำนาน", en = "Legendary Angler" },
			{ need = 100000, id = 1041191966060619, image = 137689231392746, coins = 3000000, th = "เจ้าแห่งท้องน้ำ", en = "Lord of the Waters" },
			{ need = 1000000, id = 3904188636727294, image = 107651648328351, coins = 5000000, th = "เทพเจ้าแห่งมหาสมุทร", en = "Ocean Deity" },
		},
	},
	-- ยอดตาม ChickenData stats.eggs (รวมไข่ตอนออฟไลน์ + ย้อนหลัง) AchievementService.syncEggs ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	egg = {
		order = 3, icon = "🥚", th = "ไข่ไก่", en = "Eggs",
		descTh = "ไก่ออกไข่ครบ %s ฟอง", descEn = "Hens lay %s eggs",
		Tiers = {
			{ need = 10, id = 2539101117450291, image = 114097239777253, coins = 100000, th = "เจ้าของเล้ามือใหม่", en = "Rookie Coop Keeper" },
			{ need = 100, id = 2806127303741150, image = 130824100524483, coins = 350000, th = "เจ้าของเล้าขยัน", en = "Busy Coop Keeper" },
			{ need = 1000, id = 814520466708967, image = 108497931154175, coins = 750000, th = "เซียนเล้าไก่", en = "Coop Master" },
			{ need = 10000, id = 1112641989898482, image = 131150041173100, coins = 1500000, th = "ราชาแห่งเล้าไก่", en = "Coop King" },
			{ need = 100000, id = 1188339460383359, image = 99704891731166, coins = 3000000, th = "จักรพรรดิเล้าไก่", en = "Coop Emperor" },
			{ need = 200000, id = 1058059020099946, image = 120084808464643, coins = 5000000, th = "ตำนานไข่ทองคำ", en = "Golden Egg Legend" }, -- 2026-11-18 ผู้ใช้สั่ง 1,000,000 → 200,000 · backup: backups/AchievementConfig_before_egg200k_20261118.lua
		},
	},
	-- ยอดตามเลเวลและชั่วโมงเล่น รวมยอดย้อนหลัง AchievementService.syncLevelAndTime ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	level = {
		order = 4, icon = "⭐", th = "เลเวล", en = "Level",
		descTh = "ถึงเลเวล %s", descEn = "Reach level %s",
		Tiers = {
			{ need = 10, id = 148765460645788, image = 96734460958352, coins = 100000, th = "ชาวฟาร์มหน้าใหม่", en = "Rising Farmer" },
			{ need = 50, id = 1661982305118219, image = 138314975581119, coins = 350000, th = "ชาวฟาร์มตัวจริง", en = "True Farmer" },
			{ need = 100, id = 1461063817378209, image = 136649631043889, coins = 750000, th = "ปราชญ์ชาวฟาร์ม", en = "Farm Sage" },
			{ need = 500, id = 784026698394716, image = 76695962115439, coins = 1500000, th = "ปรมาจารย์ฟาร์ม", en = "Farm Grandmaster" },
			{ need = 1000, id = 3986937198030119, image = 125249512000057, coins = 3000000, th = "ตำนานแห่งฟาร์ม", en = "Farm Legend" },
			{ need = 2000, id = 2899227824290307, image = 100510930113931, coins = 5000000, th = "ราชันย์แห่งฟาร์ม", en = "Farm Sovereign" },
		},
	},
	time = {
		order = 5, icon = "⏰", th = "เวลาเล่น (ชั่วโมง)", en = "Playtime (hours)",
		descTh = "เล่นครบ %s ชั่วโมง", descEn = "Play for %s hours",
		Tiers = {
			{ need = 10, id = 1583097615395428, image = 140285230076942, coins = 100000, th = "คนรักฟาร์ม", en = "Farm Lover" },
			{ need = 50, id = 2126607130537820, image = 111970248577507, coins = 350000, th = "ลูกบ้านประจำฟาร์ม", en = "Farm Regular" },
			{ need = 100, id = 3588191362605866, image = 90643489566173, coins = 750000, th = "ชาวฟาร์มตลอดกาล", en = "Farmer for Life" },
			{ need = 500, id = 1884531567153370, image = 71319356084714, coins = 1500000, th = "หัวใจของฟาร์ม", en = "Heart of the Farm" },
			{ need = 1000, id = 701538863160940, image = 135567098224767, coins = 3000000, th = "ชีวิตนี้เพื่อฟาร์ม", en = "Life for the Farm" }, -- 2026-11-19 รูปไม่ขึ้น: เดิม 118488295868225 = รูปตราเริ่มต้นของ Roblox → IconImageId จริงจาก BadgeService · backup: backups/AchievementConfig_before_time1000Icon_20261119.lua
		},
	},
	-- สวนผลไม้ (2026-11-18): เดิม devOnly (ใช้เฉพาะ Studio) · 2026-11-19 ผู้ใช้สั่ง "เปิดเหรียญตราได้เลยจะเผยแพร่" → ลบ devOnly เปิดให้ผู้เล่นจริง (ต้องเปิดตราบน Dashboard ด้วย) · backup: backups/AchievementConfig_before_orchardLive_20261119.lua
	-- ยอดตาม OrchardData (help.total = ช่วยรดน้ำต้นแห้งของคนอื่นสำเร็จ, stats.stole = ขโมยสำเร็จ) AchievementService.syncOrchard ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	help = {
		order = 6, icon = "💧", th = "ช่วยรดน้ำเพื่อน", en = "Helping Friends",
		descTh = "ช่วยรดน้ำต้นไม้ของเพื่อน %s ครั้ง", descEn = "Water friends' trees %s times",
		Tiers = {
			{ need = 50, id = 4493596774291581, image = 111264298060996, coins = 350000, th = "เพื่อนบ้านใจดี", en = "Good Neighbor" },
			{ need = 200, id = 603626547823696, image = 104291434902348, coins = 750000, th = "มือรดน้ำแห่งสวน", en = "Orchard Waterer" },
			{ need = 500, id = 1408625687911570, image = 119831236026754, coins = 1500000, th = "ตำนานน้ำใจ", en = "Legend of Kindness" },
		},
	},
	steal = {
		order = 7, icon = "🧺", th = "ขโมยผลไม้", en = "Fruit Stealing",
		descTh = "ขโมยผลไม้สำเร็จ %s ครั้ง", descEn = "Steal fruit %s times",
		Tiers = {
			{ need = 50, id = 1157155145230635, image = 124623438507536, coins = 350000, th = "โจรฝึกหัด", en = "Apprentice Thief" }, -- 2026-11-18 เดิม "จอมสอยมะม่วง" (ผู้ใช้สั่ง) · backup: backups/AchievementConfig_before_stealRename_20261118.lua
			{ need = 200, id = 3345238031980930, image = 123305564090505, coins = 750000, th = "หัวหน้าโจร", en = "Thief Boss" }, -- 2026-11-18 เดิม "โจรสวนผลไม้" (ผู้ใช้สั่ง)
			{ need = 500, id = 1140905299590990, image = 74347526102762, coins = 1500000, th = "ราชาโจรสวน", en = "Orchard Thief King" }, -- 2026-11-19 ผู้ใช้สร้างบน Dashboard · backup: backups/AchievementConfig_before_steal500_20261119.lua
		},
	},
}

-- 2026-12-06 ย้ายไป universe 10781483581: ตราเป็นของแต่ละ universe → id เดิมใช้เป็นแค่ "กุญแจ" (ข้อมูล got/paid + หน้าต่าง) ส่วนตราที่มอบจริงอยู่ใน NewBadge[id เดิม] = id ตราใหม่
-- ตราที่ยังไม่ได้สร้างในเกมใหม่ (ไม่มีใน NewBadge) = ยังไม่มอบ ไม่จ่ายเหรียญ · ใส่ id ใหม่ทีหลังได้ ผู้เล่นที่ถึงยอดแล้วจะได้ย้อนหลังเอง (ยอดสะสมตลอดกาล)
-- backup: backups/AchievementConfig_before_newBadges_20261206.lua · แผน: MIGRATION_10781483581.md ข้อ 7
AchievementConfig.NewBadge = {
	-- [id เดิม] = id ตราใหม่, · 2026-12-06 ชุดแรก 5 อัน (ขั้นแรกของหมวดที่ผู้เล่นถึงก่อน)
	[2864899233197220] = 683535629386005, -- join 1 จุดเริ่มต้นของชาวสวน
	[3069906135594246] = 4041654030268642, -- plant 10 นักปลูกฝึกหัด
	[992621926129590] = 801363629617884, -- fish 10 นักตกปลาฝึกหัด
	[2539101117450291] = 520789977128790, -- egg 10 เจ้าของเล้ามือใหม่
	[148765460645788] = 3801809750094739, -- level 10 ชาวฟาร์มหน้าใหม่
}
for _, line in pairs(AchievementConfig.Lines) do
	for _, tier in ipairs(line.Tiers) do
		tier.badge = AchievementConfig.NewBadge[tier.id]
	end
end

-- เซิร์ฟจริง: ลบหมวด devOnly ทิ้ง = ไม่นับ ไม่มอบตรา ไม่จ่ายเหรียญ ไม่ขึ้นในหน้าต่าง (AchievementService / AchievementGui อ่านจาก Lines อย่างเดียว)
if not game:GetService("RunService"):IsStudio() then
	for lineId, line in pairs(AchievementConfig.Lines) do
		if line.devOnly then AchievementConfig.Lines[lineId] = nil end
	end
end

-- เพดานยอดต่อ WINDOW: รอบปลูกเร็วสุดราว 5 วินาที (เหมือน LevelSystem) = โควต้า x 120 ต่อ 10 นาที · ปลากัดต่อคนไม่ถึงทุก 2 วินาที รวมนากแล้ว
function AchievementConfig.WindowCap(lineId, plantLimit)
	if lineId == "plant" then return math.max(tonumber(plantLimit) or 10, 10) * 120 end
	return 300
end

return AchievementConfig
