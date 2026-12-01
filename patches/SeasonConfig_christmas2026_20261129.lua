-- NOT YET IN STUDIO (2026-11-29)
-- Install: add the entry below inside `SeasonConfig.Seasons = { ... }` of game.ReplicatedStorage.SeasonConfig
-- Back up the current Source to backups/SeasonConfig_before_christmas_<date>.lua first.
-- Studio test: ReplicatedStorage attribute DevForceSeason = "Christmas2026"

	-- 🎄 เทศกาลคริสต์มาส + ปีใหม่ (แผน CHRISTMAS_EVENT.md เฟส 1+2) ปิดไว้จนทดสอบครบ
	Christmas2026 = {
		Enabled = false,
		StartUtc = DateTime.fromUniversalTime(2026, 12, 4, 17, 0, 0).UnixTimestamp, -- 5 ธ.ค. 2026 00:00 เวลาไทย
		EndUtc = DateTime.fromUniversalTime(2027, 1, 3, 17, 0, 0).UnixTimestamp,    -- ถึงสิ้นวัน 3 ม.ค. 2027 เวลาไทย
	},
