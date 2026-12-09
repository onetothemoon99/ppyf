-- BACKUP 2026-12-09 before code board. Studio path: game.ServerScriptService.RewardPromoCodes (ModuleScript)
-- Restore: paste everything below this header block into that module's Source.
-- RewardPromoCodes (2026-11-16): โค้ดแจกของชุด ใช้ได้บัญชีละ 1 ครั้ง ไม่มีวันหมดอายุ
-- แลกผ่าน SultanService.redeemPromoCode -> redeemRewardPromoCode (DataStore RewardPromoCodeClaims_v1 คีย์ "<CODE>_<userId>", Studio ใช้ "studio_" นำหน้า)
-- รางวัลที่รองรับ: coins = เหรียญ · banditPickers = ตะกร้อจอมโจร (OrchardItems.GiveHand tier "Bandit")
--   pet = petId สัตว์พรีเมียม (PremiumPetPromoGrant: ยังไม่มี = Lv.1 · มีแล้ว = +1 เลเวล · เลเวลเต็ม = แลกไม่ได้ ไม่เสียสิทธิ์) + petName
--   expiresUtc = เวลาหมดอายุ (unix วินาที) ไม่ใส่ = ไม่หมดอายุ
-- ชื่อโค้ดพิมพ์เล็ก/ใหญ่ก็ได้ (ระบบแปลงเป็นตัวใหญ่และตัดอักขระที่ไม่ใช่ A-Z 0-9)
return {
	["MANGO555"] = { coins = 200000, banditPickers = 10 },
	-- 2026-12-09 แจกผีน้อยนักปักหุ่น บัญชีละครั้ง ถึงสิ้น 31/12/2026 เวลาไทย (= 31/12 17:00 UTC)
	["GHOST2026"] = { pet = "ScarecrowGhost", petName = "ผีน้อยนักปักหุ่น", expiresUtc = DateTime.fromUniversalTime(2026, 12, 31, 17, 0, 0).UnixTimestamp },
}
