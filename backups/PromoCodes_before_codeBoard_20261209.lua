-- BACKUP 2026-12-09 before code board. Studio path: game.ServerScriptService.PromoCodes (ModuleScript)
-- Restore: paste everything below this header block into that module's Source.
-- Generic promo codes and rewards.
-- The 30-day window starts on the first live server boot after publishing.
return {
	["WELCOMEBETA"] = {
		rewardCoins = 400000,
		durationSeconds = 30 * 24 * 60 * 60,
	},
}
