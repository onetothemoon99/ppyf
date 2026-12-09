-- BACKUP 2026-12-09 before code board. Studio path: game.ServerScriptService.TicketPromoCodes (ModuleScript)
-- Restore: paste everything below this header block into that module's Source.
-- โค้ดแจกตั๋วสุ่มสัตว์เลี้ยง ใช้ได้ตลอด (ไม่มีวันหมดอายุ) ทุกคนใช้ได้ บัญชีละ 1 ครั้งต่อโค้ด (2026-11-01) — SultanService.redeemTicketPromoCode
-- TicketType = "Normal" (ตั๋วธรรมดา) หรือ "Premium" (ตั๋วพรีเมียม) · Amount = จำนวนใบ
-- การใช้จดใน DataStore TicketPromoCodeClaims_v1 คีย์ "<โค้ด>_<UserId>" (Studio ใช้คีย์ "studio_..." แยก แต่ตั๋วเข้าบัญชีจริง)
return {
	NEWFARMER = { TicketType = "Normal", Amount = 10 },
}
