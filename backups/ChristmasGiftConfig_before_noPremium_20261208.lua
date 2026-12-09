-- Backup of ReplicatedStorage.ChristmasGiftConfig (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into ReplicatedStorage.ChristmasGiftConfig.Source in Studio.
-- ChristmasGiftConfig: ของขวัญรายวันช่วงคริสต์มาส (2026-11-29, CHRISTMAS_PHASE2.md) ใช้โดย ServerScriptService.ChristmasGiftService
-- เปิด/ปิด + ช่วงวัน อยู่ที่ ReplicatedStorage.SeasonConfig.Seasons.ChristmasGift2026 (เริ่ม 25 ธ.ค.)
-- นับ "จำนวนวันที่กดรับ" ขาดวันไม่รีเซ็ต วนตามตาราง Cycle · รีเซ็ตเที่ยงคืนเวลาไทย

return {
	SeasonId = "ChristmasGift2026",
	StoreKey = "2026", -- ปีหน้าเปลี่ยนค่านี้ = นับใหม่
	MinLevel = 5, -- กันปั๊มบัญชีใหม่แล้วโอนเหรียญ

	-- ชนิดของ: Coins = จำนวนเหรียญ · Boosters = { Tier (LuckConfig.BoosterTiers), Amount } · Tickets = { Type "Normal"/"Premium", Amount }
	Cycle = {
		{ Coins = 3000 },
		{ Boosters = { { Tier = "x50", Amount = 1 } } },
		{ Coins = 5000 },
		{ Tickets = { { Type = "Normal", Amount = 1 } } },
		{ Coins = 8000 },
		{ Boosters = { { Tier = "x50", Amount = 2 } } },
		{ Tickets = { { Type = "Premium", Amount = 1 } } },
	},

	-- ของพิเศษเพิ่มจากปกติ คีย์ = "เดือน-วัน" ตามเวลาไทย
	SpecialDays = {
		["12-25"] = { Coins = 25000, Tickets = { { Type = "Premium", Amount = 2 } } },
	},
}
