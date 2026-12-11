-- BACKUP 2026-12-11 before moving the fishshop warp point off the deck gap.
-- Studio path: game.ReplicatedStorage.WarpConfig (ModuleScript)
-- Restore: open that ModuleScript in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- WarpConfig: จุดวาป (ปุ่ม 🧭 มุมซ้ายบนข้างปุ่มเพลง) ใช้ทั้งเซิร์ฟเวอร์ (WarpService พาไปจริง) และหน้าจอ (WarpGui รายการ)
-- Pos = จุดยืนโดยประมาณ (เซิร์ฟเวอร์ยิงเรย์ลงหาพื้นจริงจากเหนือจุดนี้ ถ้าไม่เจอใช้ค่า Y ตรงนี้) Look = ทิศที่หันหน้าไป
--   จุดตกปลา: ยืนห่างขอบน้ำ ~3 สตั๊ด หันหน้าไปทางน้ำ (เบ็ดไม้ไผ่เหวี่ยง 14 สตั๊ด) ตกออโต้ต่อได้ทันทีถ้าเปิดออโต้ + ถือเบ็ดอยู่
-- Zone = รหัสแหล่งน้ำใน FishingConfig.Zones (WarpGui ใช้แสดงชื่อ/ไอคอน/ปลาที่เจอ)
-- จุดตกปลาคำนวณจากน้ำจริงในแมพ (2026-10-02) ถ้าแก้ภูมิประเทศริมน้ำ ให้เช็กจุดวาปด้วย

local WarpConfig = {}

WarpConfig.COOLDOWN = 4 -- วินาทีระหว่างการวาปแต่ละครั้ง (ต่อผู้เล่น)

WarpConfig.Categories = {
	-- 2026-12-11 เมนูวาปธีมนาก (แท็บซ้ายตามรูป ref): Tab/TabEn = ชื่อบนแท็บ (\n = ขึ้นบรรทัด) · Image = รูปไอคอนใน UiTheme.Image (ไม่มีรูป = ใช้ Emoji)
	{ id = "shop", title = "🛒 ฟาร์มและร้านค้า", En = "🛒 Farm & Shops", Tab = "ฟาร์ม &\nร้านค้า", TabEn = "Farm &\nShops", Emoji = "🏠", Image = "warp_tab_farm" },
	{ id = "fish", title = "🎣 แหล่งตกปลา", En = "🎣 Fishing Spots", Tab = "แหล่ง\nตกปลา", TabEn = "Fishing\nSpots", Emoji = "🎣", Image = "warp_tab_fish" },
	{ id = "nature", title = "🌳 ธรรมชาติ", En = "🌳 Nature", Tab = "ธรรมชาติ", TabEn = "Nature", Emoji = "🌳", Image = "warp_tab_nature" },
	{ id = "special", title = "⭐ พิเศษ", En = "⭐ Special", Tab = "พิเศษ", TabEn = "Special", Emoji = "⭐", Image = "warp_tab_special" },
}
function WarpConfig.TabOf(cat, lang) return lang == "en" and cat.TabEn or cat.Tab end

WarpConfig.Destinations = {
	-- ฟาร์ม + ร้านค้า
	{ Id = "shop", Cat = "shop", Icon = "🛒", Image = "warp_shop", Name = "ร้านค้า", Desc = "ซื้อเมล็ดพันธุ์ · ขายผลผลิต", En = "Shop", DescEn = "Buy seeds · Sell crops", Pos = Vector3.new(45, 5, 32.5), Look = Vector3.new(1, 0, 0) }, -- เกาะ v5 2026-11-08: หน้าเคาน์เตอร์ Shops.Shop (51, 32.5 หัน -X) · ก่อนหน้า (46, 5, 55) -- เกาะ 1:1 2026-11-08: หน้าแผงร้าน (Shops.Shop 60, 55 หัน -X) · เกาะ ×2 เดิม (108, 5, 110) -- หน้าร้านใหม่ แถบบนฝั่งซ้ายของธารน้ำ (ผังเกาะใหม่ 2026-10-13 เดิม -126, 6.5, 40 หัน +Z) -- ผังเกาะตามรูป 2026-11-08: หน้าร้านบนลานอิฐจุดเกิด (แผงร้าน x ~106-114, z 100-118)
	{ Id = "fishshop", Cat = "shop", Icon = "🎣", Image = "warp_fishshop", Name = "ร้านตกปลา", Desc = "ซื้อเบ็ด · ทำเหยื่อ · ขายปลา", En = "Fishing Shop", DescEn = "Buy rods · Make bait · Sell fish", Pos = Vector3.new(-335, 7, 436), Look = Vector3.new(0, 0, -1) }, -- ท่าเรือร้านตกปลา 2026-11-09: บนลานไม้หน้าร้านใหม่ (-335, 409) หันหาร้าน · ก่อนหน้า (-315, 5, 427) -- เกาะ v5 2026-11-08: หน้าแผงร้านตกปลา (-318, 418) ในลานร้าน · ก่อนหน้า (-168, 5, 258) -- เกาะ 1:1 2026-11-08: ข้างต้นท่าเรือ หันหาร้านตกปลา (-180, 245) · ×2 เดิม (-355, 5, 505) -- ร้านย้ายมาชิดหาดขวา 52, 300 (ผังเกาะใหม่ 2026-10-13 เดิม 123, 3, -490) -- หาดหน้าเวทีมวย หน้าแผงร้าน (ร้านย้ายมา 141, -490 หันหน้า -X) (2026-10-12 เดิม -399, 6, 12 หัน -X) -- ผังเกาะตามรูป 2026-11-08: ร้านย้ายไปขวาล่างข้างท่าเรือทะเล (ร้าน ~ -286, 311)
	{ Id = "chickenfarm", Cat = "shop", Icon = "🐔", Image = "warp_chicken", Name = "ฟาร์มไก่", Desc = "ซื้อไก่ · เก็บไข่ · ขายไข่", En = "Chicken Farm", DescEn = "Buy chickens · Collect & sell eggs", Pos = Vector3.new(146, 6, -445), Look = Vector3.new(1, 0, 0), NeedsChicken = true }, -- เกาะ v5 2026-11-08: หน้าลุงไข่ GenUncle (152, -445 หัน -X) · ก่อนหน้า (75, 6, -182) -- เกาะ 1:1 2026-11-08: หน้าลุงไข่ (63, -182) หันหาลุง · ×2 เดิม (198, 6, -354) -- หน้าลุงไข่ขายไก่ (ลุงอยู่ -225, -172 หัน +X) 2026-10-23 · ซ่อนเมื่อ ChickenConfig.Enabled = false -- ผังเกาะตามรูป 2026-11-08: ฟาร์มไก่ย้ายไปใต้สวนมะม่วง (ลานบน y 20 กลาง 228, -318)
	{ Id = "orchard", Cat = "shop", Icon = "🌳", Image = "warp_orchard", Name = "สวนไม้ยืนต้น", Desc = "ปลูกมะม่วง · เก็บผล · ช่วยรดน้ำ", En = "Orchard", DescEn = "Plant mangoes · Harvest · Water friends' trees", Pos = Vector3.new(560.6, 46, -424), Look = Vector3.new(0, 0, -1), NeedsOrchard = true }, -- เกาะ v5 2026-11-08: หน้าป้าย OrchardSign (560.6, -442) บนเนิน y 45 · ก่อนหน้า (292, 6, -171) -- เกาะ 1:1 2026-11-08: หน้าป้ายสวน OrchardSign (292, -189) · ×2 เดิม (537, 6, -428) -- หน้าป้ายสวนผลไม้ (300, -440) ข้างร้านผลไม้ หันเข้าสวน (ล็อกอยู่ z -469..-559) 2026-11-03 · ซ่อนเมื่อ OrchardConfig.Enabled = false (DEV_ONLY เซิร์ฟจริง)
	-- (แปลงของฉัน "mylot" เอาออก 2026-11-07 ผู้ใช้สั่ง ค่าเดิมดู ServerStorage._Backup_20261107.WarpConfig_before_nomylot · โค้ด MyLot ใน WarpService/WarpGui ยังอยู่ ไม่ทำงานถ้าไม่มีแถวนี้)
	-- (ตู้สุ่มสัตว์เลี้ยง / เครื่องทำอาหารสัตว์ เอาออก 2026-10-03 ผู้เล่นขอ อยู่ข้างร้านค้าอยู่แล้ว ค่าเดิมดูที่ ServerStorage._Backup_20261003.WarpConfig_before_trim)
	-- แหล่งตกปลา (Zone = แหล่งน้ำใน FishingConfig)
	-- (ท่าเรือทะเลสาบ เอาออก 2026-10-03 ผู้เล่นขอ)
	-- ชื่อสั้น ไม่มีคำอธิบาย/ข้อมูลปลาแล้ว (ผู้เล่นขอ 2026-10-03) ค่าเดิมดู ServerStorage._Backup_20261003.WarpConfig_before_simple
	{ Id = "canal", Cat = "fish", Zone = "canal", Icon = "🏞️", Image = "warp_canal", Name = "คลอง", Desc = "ตกปลาและนั่งพักริมคลอง", En = "Canal", DescEn = "Fish and relax by the canal", Pos = Vector3.new(-194, 5, -337), Look = Vector3.new(-0.98, 0, -0.2) }, -- เกาะ v5 2026-11-08: ริมคลองใกล้ลานกิจกรรม หันหาคลอง · ก่อนหน้า (-96, 5, -120) -- เกาะ 1:1 2026-11-08: ฝั่งตะวันออกของคลอง (ขอบน้ำ x ~-101) ใต้ลานกิจกรรม · ×2 เดิม (-216, 5, -80) -- ริมบ่อคลองตกปลาใหม่ (บ่อ x -312..-236) (ผังเกาะใหม่ 2026-10-13 เดิม 30, 8, -132) -- หน้าแปลง 15 (ขอบตะวันตกของแปลง ติดคลอง x ~16-28) -- ผังเกาะตามรูป 2026-11-08: ริมคลองใหม่ระหว่างแปลง 3 กับคลอง (กลางคลอง x -95)
	{ Id = "stream", Cat = "nature", Zone = "stream", Icon = "⛰️", Image = "warp_stream", Name = "ลำธาร", Desc = "ลำธารใสจากน้ำตก · ตกปลาได้", En = "Stream", DescEn = "Clear stream from the falls · Fishing", Pos = Vector3.new(200, 5, 144), Look = Vector3.new(0, 0, -1) }, -- 2026-11-11 ลำธารรอบ 4 ตามเส้นไกด์: ริมตลิ่งฝั่งเหนือ หันหาลำธาร · ก่อนหน้า (200, 5, 92) -- 2026-11-11 ลำธารรอบ 2 (กว้าง ไหลตรงจากน้ำตก): ริมตลิ่ง · ก่อนหน้า (159, 5, 72) -- 2026-11-11 ลำธารขยาย: ริมตลิ่งฝั่งใต้ หันหาลำธาร · ก่อนหน้า (157, 5, 50) -- เกาะ v5 2026-11-08: บ่อปลายลำธารขวา (174, 32) ใกล้ลานจุดเกิด · ก่อนหน้า (40, 5, -67) -- เกาะ 1:1 2026-11-08: ลำธารซ้าย ฝั่งลานจุดเกิด (ขอบน้ำ z ~-71) · ×2 เดิม (60, 5, -138) -- ลำธารหน้านาขั้นบันได (ร่องน้ำ z 136-144)
	{ Id = "mistlake", Cat = "nature", Zone = "lake", Icon = "🛶", Image = "warp_lake", Name = "ทะเลสาบ", Desc = "ทะเลสาบกว้าง มีศาลาให้นั่งพัก · ตกปลาได้", En = "Lake", DescEn = "Wide lake with a cosy gazebo · Fishing", Pos = Vector3.new(189, 7, 370), Look = Vector3.new(1, 0, 0) }, -- เกาะ v5 2026-11-08: ขอบหินทะเลสาบฝั่งตะวันตก ตรงประตูรั้ว (กลาง 290, 370) · ก่อนหน้า (112, 9, 190) -- 2026-11-08 ปรับเกาะตามภาพ: บนท่าบ่อขอพร (ต้นท่า 94, 190 ยื่นไป +X) หันออกกลางทะเลสาบ (กลาง 160, 180) · ก่อนหน้า (86, 6, 220) -- เกาะ 1:1 2026-11-08: ฝั่งตะวันตกทะเลสาบ (กลาง 138, 220 ผิวน้ำ y 4) · ×2 เดิม (182, 6, 440) -- ผังเกาะตามรูป 2026-11-08: ทะเลสาบใหม่ขวาบน (กลาง 282, 405 ผิวน้ำ y 8) ทะเลสาบหมอกถมแล้ว
	{ Id = "sea", Cat = "fish", Zone = "sea", Icon = "🌊", Image = "warp_sea", Name = "ทะเล", Desc = "ตกปลาทะเลบนหาดทราย", En = "Sea", DescEn = "Sea fishing on the sandy beach", Pos = Vector3.new(96.4, 4, 584.5), Look = Vector3.new(0, 0, 1) }, -- 2026-11-13 ผู้ใช้สั่ง (ส่งภาพ): หาดทรายทิศใต้ แนวต้นมะพร้าว (ขอบน้ำ z ~588) หันออกทะเล · ก่อนหน้า (-415, 4, 663) หัน (-0.36, 0, 0.93) -- เกาะ v5 2026-11-08: ปลายลานท่าเรือ MainDock (พื้นท่า y 3.2) หันออกทะเล — ถ้าย้ายท่าอีกต้องแก้จุดนี้ · ก่อนหน้า (-180, 5, 382) -- เกาะ 1:1 2026-11-08: ปลายท่าเรือ FishingDocks หันออกทะเล · ×2 เดิม (-355, 5, 694) -- หาดตะวันตกเฉียงใต้ (2026-10-12 เดิม -421, 8, 70 หัน -X) -- ผังเกาะตามรูป 2026-11-08: ปลายท่าเรือทะเล SeaPier หันออกทะเล
	-- พิเศษ (2026-12-11): Season = ขึ้นเฉพาะตอนของตกแต่งเทศกาลนั้นแสดงอยู่ (SeasonConfig.IsDecorActive) · เลื่อนซานต้าอยู่ใน SeasonalDecor.Christmas2026.PlazaLandmark (20, 4, -214)
	{ Id = "xmassleigh", Cat = "special", Icon = "🛷", Image = "warp_sleigh", Name = "เลื่อนซานต้า", Desc = "ถ่ายรูปกับเลื่อนซานต้า · เทศกาลคริสต์มาส", En = "Santa's Sleigh", DescEn = "Take photos with Santa's sleigh", Season = "Christmas2026", Pos = Vector3.new(20, 5, -198), Look = Vector3.new(0, 0, -1) },
	-- 2026-11-17 ปุ่ม "⚡ วาร์ปทันที" บนการ์ดนำทางไปหุ่นนกฮูก (NewPlayerGuide/LessonNpcGui) · ไม่มี Cat = ไม่ขึ้นในเมนูวาป · Npc = เซิร์ฟเวอร์คำนวณจุดยืนหน้าโมเดลนี้ NpcDist สตั๊ด (WarpService)
	{ Id = "owl", Icon = "📘", Name = "หุ่นนกฮูก", En = "Robot Owl", Npc = "GuideNPC", NpcDist = 7, Pos = Vector3.new(60, 5, -41), Look = Vector3.new(1, 0, -0.2) },
}

-- ชื่อ/คำอธิบาย/หัวข้อตามภาษา (lang = "th" / "en" จาก Localization.GetLanguage)
function WarpConfig.NameOf(dest, lang) return lang == "en" and dest.En or dest.Name end
function WarpConfig.DescOf(dest, lang) return lang == "en" and dest.DescEn or dest.Desc end
function WarpConfig.TitleOf(cat, lang) return lang == "en" and cat.En or cat.title end

local OrchardConfig = nil -- ตั้งในบล็อกสวนไม้ยืนต้นด้านล่าง

-- จุดเทศกาล (Season): เช็กทุกครั้ง (เปิดเกมค้างข้ามวันจบเทศกาลได้) · WarpGui ใช้ซ่อนแถวตอนเปิดหน้าต่าง
local SeasonConfig = nil
function WarpConfig.SeasonOk(dest)
	if not dest.Season then return true end
	if not SeasonConfig then
		local ok, cfg = pcall(function() return require(script.Parent:WaitForChild("SeasonConfig", 10)) end)
		if not ok then return false end
		SeasonConfig = cfg
	end
	return SeasonConfig.IsDecorActive(dest.Season) == true
end

function WarpConfig.Get(id)
	for _, d in ipairs(WarpConfig.Destinations) do
		if d.Id == id then
			if d.NeedsOrchard and not (OrchardConfig and OrchardConfig.Enabled) then return nil end -- เช็กตอนกดวาป (สวนอาจเปิดทีหลังใน Team Test)
			if not WarpConfig.SeasonOk(d) then return nil end -- จุดเทศกาลหมดแล้ว = วาปไม่ได้
			return d
		end
	end
	return nil
end

-- ฟาร์มไก่ (NeedsChicken): ระบบไก่ปิด = เอาออกจากรายการ (ลานถูกย้ายไป ServerStorage วาปไปก็ไม่มีอะไร) 2026-10-23
do
	local ok, ChickenConfig = pcall(function() return require(script.Parent:WaitForChild("ChickenConfig", 10)) end)
	if not (ok and ChickenConfig and ChickenConfig.Enabled) then
		for i = #WarpConfig.Destinations, 1, -1 do
			if WarpConfig.Destinations[i].NeedsChicken then table.remove(WarpConfig.Destinations, i) end
		end
	end
end

-- สวนไม้ยืนต้น (NeedsOrchard): สวนปิด (DEV_ONLY บนเซิร์ฟจริง) = เอาออกจากรายการฝั่งผู้เล่น 2026-11-03
-- 2026-11-06 แก้วาปไม่ไปตอนทดสอบเป็นทีม: เซิร์ฟ Team Test เริ่มแบบสวนปิดแล้วเปิดทีหลังผ่าน OrchardStudioHello ถ้าลบจุดตอนโหลดจะหายถาวร ฝั่งเซิร์ฟเวอร์จึงเก็บจุดไว้แล้วเช็ก Enabled ใน Get
do
	local ok, config = pcall(function() return require(script.Parent:WaitForChild("OrchardConfig", 10)) end)
	if ok then OrchardConfig = config end
	if game:GetService("RunService"):IsClient() and not (OrchardConfig and OrchardConfig.Enabled) then
		for i = #WarpConfig.Destinations, 1, -1 do
			if WarpConfig.Destinations[i].NeedsOrchard then table.remove(WarpConfig.Destinations, i) end
		end
	end
end

return WarpConfig
