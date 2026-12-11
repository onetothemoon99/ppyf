-- BACKUP 2026-12-11 before badge icons v3 (image = new Dashboard icons) + level 100 NewBadge.
-- Studio path: game.ReplicatedStorage.AchievementConfig (ModuleScript)
-- Restore: paste everything below this header into that ModuleScript's Source.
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
			{ need = 100, id = 703410877988170, image = 126896635159406, coins = 350000, th = "ชาวไร่ขยัน", en = "Hardworking Farmer" },
			{ need = 1000, id = 1646496349429969, image = 128959387506139, coins = 750000, th = "เซียนแปลงผัก", en = "Veggie Plot Master" },
			{ need = 10000, id = 3816612772573592, image = 127015026014849, coins = 1500000, th = "ตำนานชาวสวน", en = "Legendary Gardener" },
			{ need = 100000, id = 2802396583262652, image = 75932166263965, coins = 3000000, th = "เจ้าแห่งผืนดิน", en = "Lord of the Land" },
			{ need = 1000000, id = 3411879847380939, image = 86061144001275, coins = 5000000, th = "เทพแห่งการเพาะปลูก", en = "Farming Deity" }, -- 2026-11-19 ให้ตรงรูปบน Dashboard (เดิม 83103360296792 รูปเก่า) · backup: backups/AchievementConfig_before_plant1MIcon_20261119.lua
			{ need = 10000000, id = 2499063859112635, image = 96646907120729, coins = 10000000, th = "ผู้สร้างโลกสีเขียว", en = "Green World Maker" },
		},
	},
	fish = {
		order = 2, icon = "🎣", th = "ตกปลา", en = "Fishing",
		descTh = "ตกปลาครบ %s ตัว", descEn = "Catch %s fish",
		Tiers = {
			{ need = 100, id = 2564445070643858, image = 73601621000986, coins = 350000, th = "นักตกปลามือฉมัง", en = "Skilled Angler" },
			{ need = 1000, id = 876813979511547, image = 101229836381275, coins = 750000, th = "ราชานักตกปลา", en = "Master Angler" },
			{ need = 10000, id = 1188632024616960, image = 73081349812428, coins = 1500000, th = "นักตกปลาในตำนาน", en = "Legendary Angler" },
			{ need = 100000, id = 1041191966060619, image = 137689231392746, coins = 3000000, th = "เจ้าแห่งท้องน้ำ", en = "Lord of the Waters" },
			{ need = 1000000, id = 3904188636727294, image = 107651648328351, coins = 5000000, th = "เทพเจ้าแห่งมหาสมุทร", en = "Ocean Deity" },
		},
	},
	-- ยอดตาม ChickenData stats.eggs (รวมไข่ตอนออฟไลน์ + ย้อนหลัง) AchievementService.syncEggs ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	egg = {
		order = 3, icon = "🥚", th = "ไข่ไก่", en = "Eggs",
		descTh = "ไก่ออกไข่ครบ %s ฟอง", descEn = "Hens lay %s eggs",
		Tiers = {
			{ need = 100, id = 2806127303741150, image = 130824100524483, coins = 350000, th = "เจ้าของเล้าขยัน", en = "Busy Coop Keeper" },
			{ need = 1000, id = 814520466708967, image = 97672038541736, coins = 750000, th = "เซียนเล้าไก่", en = "Coop Master" },
			{ need = 10000, id = 1112641989898482, image = 139606195382008, coins = 1500000, th = "ราชาแห่งเล้าไก่", en = "Coop King" },
			{ need = 100000, id = 1188339460383359, image = 99704891731166, coins = 3000000, th = "จักรพรรดิเล้าไก่", en = "Coop Emperor" },
			{ need = 200000, id = 1058059020099946, image = 120084808464643, coins = 5000000, th = "ตำนานไข่ทองคำ", en = "Golden Egg Legend" }, -- 2026-11-18 ผู้ใช้สั่ง 1,000,000 → 200,000 · backup: backups/AchievementConfig_before_egg200k_20261118.lua
		},
	},
	-- ยอดตามเลเวลและชั่วโมงเล่น รวมยอดย้อนหลัง AchievementService.syncLevelAndTime ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	level = {
		order = 4, icon = "⭐", th = "เลเวล", en = "Level",
		descTh = "ถึงเลเวล %s", descEn = "Reach level %s",
		Tiers = {
			{ need = 50, id = 1661982305118219, image = 138314975581119, coins = 350000, th = "ชาวฟาร์มตัวจริง", en = "True Farmer" },
			{ need = 100, id = 1461063817378209, image = 136649631043889, coins = 750000, th = "ปราชญ์ชาวฟาร์ม", en = "Farm Sage" },
			{ need = 500, id = 784026698394716, image = 112734147916203, coins = 1500000, th = "ปรมาจารย์ฟาร์ม", en = "Farm Grandmaster" },
			{ need = 1000, id = 3986937198030119, image = 125249512000057, coins = 3000000, th = "ตำนานแห่งฟาร์ม", en = "Farm Legend" },
			{ need = 2000, id = 2899227824290307, image = 100510930113931, coins = 5000000, th = "ราชันย์แห่งฟาร์ม", en = "Farm Sovereign" },
		},
	},
	time = {
		order = 5, icon = "⏰", th = "เวลาเล่น (ชั่วโมง)", en = "Playtime (hours)",
		descTh = "เล่นครบ %s ชั่วโมง", descEn = "Play for %s hours",
		Tiers = {
			{ need = 50, id = 2126607130537820, image = 130169093062003, coins = 350000, th = "ลูกบ้านประจำฟาร์ม", en = "Farm Regular" },
			{ need = 100, id = 3588191362605866, image = 121206391242922, coins = 750000, th = "ชาวฟาร์มตลอดกาล", en = "Farmer for Life" },
			{ need = 500, id = 1884531567153370, image = 131776013192772, coins = 1500000, th = "หัวใจของฟาร์ม", en = "Heart of the Farm" },
			{ need = 1000, id = 701538863160940, image = 135567098224767, coins = 3000000, th = "ชีวิตนี้เพื่อฟาร์ม", en = "Life for the Farm" }, -- 2026-11-19 รูปไม่ขึ้น: เดิม 118488295868225 = รูปตราเริ่มต้นของ Roblox → IconImageId จริงจาก BadgeService · backup: backups/AchievementConfig_before_time1000Icon_20261119.lua
		},
	},
	-- สวนผลไม้ (2026-11-18): เดิม devOnly (ใช้เฉพาะ Studio) · 2026-11-19 ผู้ใช้สั่ง "เปิดเหรียญตราได้เลยจะเผยแพร่" → ลบ devOnly เปิดให้ผู้เล่นจริง (ต้องเปิดตราบน Dashboard ด้วย) · backup: backups/AchievementConfig_before_orchardLive_20261119.lua
	-- ยอดตาม OrchardData (help.total = ช่วยรดน้ำต้นแห้งของคนอื่นสำเร็จ, stats.stole = ขโมยสำเร็จ) AchievementService.syncOrchard ตั้งให้ทุก 10 วิ ไม่ผ่าน WindowCap
	help = {
		order = 6, icon = "💧", th = "ช่วยรดน้ำเพื่อน", en = "Helping Friends",
		descTh = "ช่วยรดน้ำต้นไม้ของเพื่อน %s ครั้ง", descEn = "Water friends' trees %s times",
		Tiers = {
			{ need = 50, id = 4493596774291581, image = 93494774608132, coins = 350000, th = "เพื่อนบ้านใจดี", en = "Good Neighbor" },
			{ need = 200, id = 603626547823696, image = 115875037290963, coins = 750000, th = "มือรดน้ำแห่งสวน", en = "Orchard Waterer" },
			{ need = 500, id = 1408625687911570, image = 119831236026754, coins = 1500000, th = "ตำนานน้ำใจ", en = "Legend of Kindness" },
		},
	},
	steal = {
		order = 7, icon = "🧺", th = "ขโมยผลไม้", en = "Fruit Stealing",
		descTh = "ขโมยผลไม้สำเร็จ %s ครั้ง", descEn = "Steal fruit %s times",
		Tiers = {
			{ need = 50, id = 1157155145230635, image = 138493391628613, coins = 350000, th = "โจรฝึกหัด", en = "Apprentice Thief" }, -- 2026-11-18 เดิม "จอมสอยมะม่วง" (ผู้ใช้สั่ง) · backup: backups/AchievementConfig_before_stealRename_20261118.lua
			{ need = 200, id = 3345238031980930, image = 94585456030050, coins = 750000, th = "หัวหน้าโจร", en = "Thief Boss" }, -- 2026-11-18 เดิม "โจรสวนผลไม้" (ผู้ใช้สั่ง)
			{ need = 500, id = 1140905299590990, image = 74347526102762, coins = 1500000, th = "ราชาโจรสวน", en = "Orchard Thief King" }, -- 2026-11-19 ผู้ใช้สร้างบน Dashboard · backup: backups/AchievementConfig_before_steal500_20261119.lua
		},
	},
}

-- 2026-12-06 ย้ายไป universe 10781483581: ตราเป็นของแต่ละ universe → id เดิมใช้เป็นแค่ "กุญแจ" (ข้อมูล got/paid + หน้าต่าง) ส่วนตราที่มอบจริงอยู่ใน NewBadge[id เดิม] = id ตราใหม่
-- ตราที่ยังไม่ได้สร้างในเกมใหม่ (ไม่มีใน NewBadge) = ยังไม่มอบ ไม่จ่ายเหรียญ · ใส่ id ใหม่ทีหลังได้ ผู้เล่นที่ถึงยอดแล้วจะได้ย้อนหลังเอง (ยอดสะสมตลอดกาล)
-- backup: backups/AchievementConfig_before_newBadges_20261206.lua · แผน: MIGRATION_10781483581.md ข้อ 7
-- 2026-12-06 ผู้ใช้สั่ง "ความสำเร็จเริ่มจาก 100 ไม่เอาที่เป็น 10": ลบขั้น need = 10 ของ plant/fish/egg/level/time · ตราที่สร้างแล้ว 4 อันเปลี่ยนชื่อเป็นขั้นถัดไป · backup: backups/AchievementConfig_before_drop10_20261206.lua
AchievementConfig.NewBadge = {
	-- [id เดิม] = id ตราใหม่, · 2026-12-06 ชุดแรก 5 อัน (ขั้นแรกของหมวดที่ผู้เล่นถึงก่อน)
	[2864899233197220] = 683535629386005, -- join 1 จุดเริ่มต้นของชาวสวน
	[703410877988170] = 4041654030268642, -- plant 100 ชาวไร่ขยัน (เดิมตรา plant 10, เปลี่ยนชื่อแล้ว)
	[2564445070643858] = 801363629617884, -- fish 100 นักตกปลามือฉมัง (เดิมตรา fish 10)
	[2806127303741150] = 520789977128790, -- egg 100 เจ้าของเล้าขยัน (เดิมตรา egg 10)
	[1661982305118219] = 3801809750094739, -- level 50 ชาวฟาร์มตัวจริง (เดิมตรา level 10)
	-- 2026-12-08 ชุดที่ 2 (ผู้ใช้สร้างใน Dashboard พร้อมรูปธง art/badges/v2) · backup: backups/AchievementConfig_before_batch2_20261208.lua
	[2126607130537820] = 1680750322731606, -- time 50h ลูกบ้านประจำฟาร์ม
	[4493596774291581] = 4437775640526564, -- help 50 เพื่อนบ้านใจดี
	[1157155145230635] = 2538692930504074, -- steal 50 โจรฝึกหัด
	[1646496349429969] = 38122489004065, -- plant 1000 เซียนแปลงผัก
	[876813979511547] = 1360893297007694, -- fish 1000 ราชานักตกปลา
	-- 2026-12-10 ชุดที่ 3 (ผู้ใช้สร้างใน Dashboard) · level 100 ยังปิดอยู่บน Dashboard (ยังไม่ใส่) · backup: backups/AchievementConfig_before_batch3_20261210.lua
	[3588191362605866] = 3082623092177498, -- time 100h ชาวฟาร์มตลอดกาล
	[603626547823696] = 1367966780286092, -- help 200 มือรดน้ำแห่งสวน
	[814520466708967] = 3152606832849315, -- egg 1000 เซียนเล้าไก่
	[3345238031980930] = 1810977177138441, -- steal 200 หัวหน้าโจร
	-- 2026-12-11 ชุดที่ 4 (ผู้ใช้สร้างใน Dashboard) · backup: backups/AchievementConfig_before_batch4_20261211.lua
	[3816612772573592] = 2075647055057638, -- plant 10000 ตำนานชาวสวน
	[1188632024616960] = 1333273570858764, -- fish 10000 นักตกปลาในตำนาน
	[1112641989898482] = 3218823705139728, -- egg 10000 ราชาแห่งเล้าไก่
	[784026698394716] = 857026244578822, -- level 500 ปรมาจารย์ฟาร์ม
	[1884531567153370] = 4299260529018986, -- time 500h หัวใจของฟาร์ม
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
