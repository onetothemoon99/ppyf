-- Backup of ReplicatedStorage.CompensationConfig (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into ReplicatedStorage.CompensationConfig.Source in Studio.
-- CompensationConfig: ของชดเชยผู้เล่น (สร้าง 2026-10-10) ใช้ทั้งเซิร์ฟเวอร์ (CompensationService) และหน้าจอ (CompensationGui)
-- ทุกคนที่เข้าเกมระหว่าง StartsAt – EndsAt กดรับได้บัญชีละ 1 ครั้ง (จำตาม Id ใน DataStore CompensationClaims_v1)
-- แจกรอบใหม่ = เปลี่ยน Id + ช่วงเวลา + ของ แล้ว Publish (Id ใหม่ = ทุกคนรับได้อีกครั้ง) · ปิด = Enabled = false
-- เวลาเป็น unix (วินาที) เวลาไทย = UTC+7 เช่น 1791565200 = 10 ต.ค. 2026 00:00 น. (ไทย)

return {
	Enabled = true, -- รอบ 2026-10-13 (ชดเชยเซิร์ฟเวอร์ดับ 13 ต.ค.) · ปิด = false
	Id = "comp-20261013",
	StartsAt = 1791824400, -- 2026-10-13 00:00 (เวลาไทย) = เริ่มทันทีที่ Publish
	EndsAt = 1791997200,   -- 2026-10-15 00:00 (เวลาไทย) = รับได้ถึงสิ้นวันที่ 14

	-- ของที่ให้
	Coins = 500000,
	Boosters = {
		{ Tier = "x100", Amount = 1 }, -- หุ่นทองคำนำโชค (LuckConfig.BoosterTiers.x100)
	},
	Tickets = {
		{ Type = "Premium", Amount = 5 }, -- ตั๋วสุ่มพรีเมียม (GachaConfig.TicketTypes: "Normal" / "Premium")
	},

	-- ข้อความในหน้าต่าง
	TitleTH = "ของชดเชยจากฟาร์ม",
	TitleEN = "Compensation Gift",
	MessageTH = "ขออภัยที่เซิร์ฟเวอร์มีปัญหาช่วงที่ผ่านมา น้องนากเตรียมของขวัญไว้ให้แล้ว ขอบคุณที่เล่นกันนะ!",
	MessageEN = "Sorry for the recent server issues. The otter prepared a gift for you. Thanks for playing!",
}
