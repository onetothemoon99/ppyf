-- Backup of ServerScriptService.RewardPromoCodes (ModuleScript) before GHOST2026 code, 2026-12-09
-- Restore: paste everything below this header into ServerScriptService.RewardPromoCodes Source
-- RewardPromoCodes (2026-11-16): โค้ดแจกของชุด ใช้ได้บัญชีละ 1 ครั้ง ไม่มีวันหมดอายุ
-- แลกผ่าน SultanService.redeemPromoCode -> redeemRewardPromoCode (DataStore RewardPromoCodeClaims_v1 คีย์ "<CODE>_<userId>", Studio ใช้ "studio_" นำหน้า)
-- รางวัลที่รองรับ: coins = เหรียญ · banditPickers = ตะกร้อจอมโจร (OrchardItems.GiveHand tier "Bandit")
-- ชื่อโค้ดพิมพ์เล็ก/ใหญ่ก็ได้ (ระบบแปลงเป็นตัวใหญ่และตัดอักขระที่ไม่ใช่ A-Z 0-9)
return {
	["MANGO555"] = { coins = 200000, banditPickers = 10 },
}
