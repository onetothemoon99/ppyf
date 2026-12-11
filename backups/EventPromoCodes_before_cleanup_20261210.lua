-- BACKUP 20261210: game.ServerScriptService.EventPromoCodes before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- โค้ดกิจกรรมแบบมีช่วงเวลาตายตัว ใช้ได้ทุกคน บัญชีละ 1 ครั้ง (2026-10-19) — SultanService.redeemEventPromoCode
-- StartsAt/EndsAt = Unix time (os.time) · เวลาไทย UTC+7
-- Coins = เหรียญ · PremiumTickets = ตั๋วสุ่มพรีเมียม · QuotaBoosts = โควต้าปลูก +5 ถาวร (จำนวนครั้ง) · Vip = VIP ถาวร (มี VIP แล้ว = ไม่ได้ VIP แต่ได้ของอื่นครบ)
-- Studio: workspace Attribute DevEventCodeForce = true บังคับเปิดนอกช่วงเวลา (คีย์การใช้แยก "studio:" แต่ของเข้าบัญชีจริง)
return {
	-- เฉลิมฉลองวันคล้ายวันเกิดแอดมิน: 19 ต.ค. 2026 17:00 – 20 ต.ค. 2026 00:00 (เวลาไทย)
	VXLLLYN = {
		NameTH = "เฉลิมฉลองวันเกิดแอดมิน 🎂",
		StartsAt = 1792404000,
		EndsAt = 1792429200,
		Coins = 555555,
		PremiumTickets = 5,
		QuotaBoosts = 1,
		Vip = true,
	},
}
