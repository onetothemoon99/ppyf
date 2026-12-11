-- BACKUP of game.ReplicatedStorage.BoomboxConfig (ModuleScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: re-create the ModuleScript at that path and paste everything below this header into its Source
-- SALE_ENABLED controls whether the Boombox card appears in the in-game special shop.
return {
	GAMEPASS_ID = 2109523950,
	PRICE_ROBUX = 99,
	GIFT_PRODUCT_ID = 0, -- 2026-12-06 เลิกขาย Boombox: 0 = ซ่อนปุ่มของขวัญ (สินค้าใหม่ 3740588109 ตั้งปิดขายไว้) -- Developer Product "ของขวัญมิวสิกบ็อกซ์เพนกวิน" (BoomboxGift) เพิ่ม 2026-10-08
	SALE_ENABLED = false, -- 2026-12-06 ผู้ใช้สั่งเลิกขาย Boombox · คนที่มีพาสเก่า (2008676327) ยังใช้ได้ผ่าน LegacyPasses

	VOLUME = 0.28,
	MAX_DISTANCE = 48,
	REQUEST_COOLDOWN = 1.5,
	-- เพลงที่มีให้ในรายการตั้งแต่เข้าเกม แต่ละบรรทัด = { id = "รหัสเสียง", title = "ชื่อเพลงที่จะแสดง", artist = "ศิลปิน" }
	-- (ใส่แค่ "รหัส" เฉยๆ ก็ได้ ระบบจะดึงชื่อจาก Roblox เอง) — BoomboxService เป็นคนอ่าน
	-- หมวดหมู่ในแผง Music Box (2026-10-11): หน้าแรก = เพลงที่ผู้เล่นเพิ่มเอง / ทั่วไป = DEFAULT_PLAYLIST / Remix = REMIX_PLAYLIST (รูปแบบเดียวกัน)
	DEFAULT_PLAYLIST = {
		-- "93284472282799", -- เพลงเริ่มต้นเดิม (ปิดไว้)
		-- "116906879883250", -- เพลงเริ่มต้นเดิม (ปิดไว้)
		{ id = "96447789651909", title = "ก่อนเคยเป็น (Cover)", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 4:27 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "95573299499123", title = "บ่ต้องใส่ใจ (Don't Mind)", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 3:24 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "119404019834322", title = "ยินดีที่ไม่คิดถึง", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 3:41 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "113735034666395", title = "Fly (บิน)", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 2:54 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "105000336008351", title = "ไทม์ แมชชีน (Cover)", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 4:03 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "116780512392827", title = "ช่วยตัวเองทุกคืน (Cover)", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 3:42 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "119518610603249", title = "รอไม่ไหว", artist = "VeLASinG" }, -- ผู้อัปโหลด CtrlZ_2, 3:25 เพิ่ม 2026-10-11 ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "80512451099660", title = "ซาติน",artist = "VeLASinG" },
		-- 12 เพลง เพิ่ม 2026-10-11: ชื่อตามที่เจ้าของเกมให้มา (ไม่ได้ระบุศิลปิน) ผู้อัปโหลด DistrokidOfficial ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "87109804704340", title = "สองรัก" },
		{ id = "139163665055553", title = "คนไม่เอาถ่าน" }, -- ชื่อไฟล์บน Roblox: "rak rak (Azov)"
		{ id = "101470831981570", title = "กลัวว่าฉันจะไม่เสียใจ" },
		{ id = "117674034798266", title = "ได้โปรด" },
		{ id = "105471345531768", title = "แค่เพื่อนก็เจ็บแล้ว" },
		{ id = "101255439740047", title = "เจ็บนิดๆ" },
		{ id = "130676789541540", title = "Perfect" },
		{ id = "114771920544838", title = "You are the reason" },
		{ id = "110919391228823", title = "Low Cortisol" },
		{ id = "111351357978027", title = "BurningWorld" },
		{ id = "132049153370517", title = "Chinese" }, -- ชื่อไฟล์บน Roblox: "蒋雪儿"
		{ id = "138578787683225", title = "Diary Depresiku" },
		 -- ผู้อัปโหลด DistrokidOfficial, 2:50 เพิ่ม 2026-10-13 ตรวจใน Studio แล้วว่าโหลดได้
	}, -- หมวด "ทั่วไป" ผู้เล่นลบเพลงในหมวดนี้ไม่ได้
	REMIX_PLAYLIST = {
		-- { id = "รหัสเสียง", title = "ชื่อเพลง", artist = "ศิลปิน" },
		-- 26 เพลงแรก เพิ่ม 2026-10-11: ชื่อตามที่เจ้าของเกมให้มา (ไม่ได้ระบุศิลปิน) ทุกเพลงผู้อัปโหลด DistrokidOfficial ตรวจใน Studio แล้วว่าโหลดได้
		{ id = "74367872377052", title = "ใจบาง" },
		{ id = "119110754120034", title = "จุกกรู้ว" },
		{ id = "127872646798255", title = "สมดุลรัก" }, -- ชื่อไฟล์บน Roblox: "sea"
		{ id = "90888787859288", title = "low" }, -- ชื่อไฟล์บน Roblox: "นิ่งๆแต่ซึ่งจัด"
		{ id = "73221624548171", title = "เพลงไรก็เต้น" },
		{ id = "134041350719923", title = "กุหลาบ" },
		{ id = "99905891709896", title = "รำ" },
		{ id = "96886868331501", title = "เอเอ่สะกะดุ้งกะดิ้ง" },
		{ id = "81303476351949", title = "ยายแล่ม" },
		{ id = "83919005919466", title = "ระยองฮิ" },
		{ id = "78991269414103", title = "แจวป่าว" },
		{ id = "99657681572808", title = "อัศจรรย์" },
		{ id = "95368655785266", title = "กลับมาทำไม" }, -- ชื่อไฟล์บน Roblox: "มาทำไมให้อายซาลอน"
		{ id = "115535540769752", title = "กาโว" },
		{ id = "114343063324644", title = "คุบุคะ" },
		{ id = "112666582385808", title = "แว่นมานี่มา" },
		{ id = "129147630761109", title = "เขมรแดนซ์" },
		{ id = "140170664216428", title = "ไฟช็อต" }, -- ชื่อไฟล์บน Roblox: "ซาวพม่ามันๆ"
		{ id = "119341948158777", title = "หมอลำ" },
		{ id = "78424397783913", title = "One Love" },
		{ id = "119037495327681", title = "ป้าจิ้ก" },
		{ id = "94403836240383", title = "ลอสคอนโทรล" },
		{ id = "120477473525627", title = "Neon Bailout" },
		{ id = "120569165858495", title = "Oasis Phonk" },
		{ id = "129176894324463", title = "NPNG" },
		{ id = "120001813945635", title = "ไบลา" },
	}, -- หมวด "Remix" ผู้เล่นลบเพลงในหมวดนี้ไม่ได้
	-- 2026-12-01 ผู้ใช้สั่ง: หมวด "🎄 คริสต์มาส" เฉพาะช่วงเทศกาล (SeasonConfig.IsActive(XMAS_SEASON) ตอนเซิร์ฟ/ผู้เล่นเริ่ม) เพลงจาก music/ อัปโหลดในนามกลุ่ม
	--   หมดเทศกาล = แท็บและเพลงหายเองตอนเซิร์ฟเริ่มใหม่ (รายการเพลงของผู้เล่นไม่ได้เซฟ)
	XMAS_SEASON = "Christmas2026",
	XMAS_PLAYLIST = {
		{ id = "95661333291919", title = "The Town Square Waltz" },
		{ id = "115814708118077", title = "First Snow at the Gate" },
		{ id = "135228704378255", title = "Snowfall at the Farmstead" },
		{ id = "97501946668230", title = "Snowfall at the Orchard Gate" },
		{ id = "75067469124587", title = "Bells on the Hearth" },
		{ id = "92144451088337", title = "By the Hearth" },
		{ id = "118788628803529", title = "Lanterns in the Dusk" },
		{ id = "80729200465047", title = "LoFi Christmas Snow Walk" },
	},
}