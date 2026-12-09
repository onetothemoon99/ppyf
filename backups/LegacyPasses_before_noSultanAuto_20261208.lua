-- BACKUP of game.ServerScriptService.LegacyPasses (ModuleScript) before removing the automatic Sultan pass link, 2026-12-08
-- Restore: paste everything below this header into ServerScriptService.LegacyPasses.Source
-- LegacyPasses (2026-12-06): the game moved from universe 10765716288 (locked) to 10781483581.
-- Game Passes were re-created with new IDs. Players who bought the OLD pass keep it:
-- UserOwnsGamePassAsync works for any pass ID, so we check the new pass, then the old one.
-- Use LegacyPasses.UserOwnsGamePassAsync(userId, newPassId) instead of MarketplaceService:UserOwnsGamePassAsync.
-- Errors are passed through (callers already wrap it in pcall). Plan: MIGRATION_10781483581.md

local MarketplaceService = game:GetService("MarketplaceService")

local LegacyPasses = {}

-- [new pass id] = old pass id
LegacyPasses.OLD_BY_NEW = {
	[2109637971] = 1998260629, -- ชามอาหารอัตโนมัติ (Auto Feeder)
	[2108373042] = 2026238507, -- สะสมปลาครบ 40
	[2108673007] = 2001134393, -- ช่องสัตว์เลี้ยงเพิ่ม 1
	[2111327026] = 2001938429, -- บัตร VIP
	[2109841831] = 2002700579, -- แพ็กสุลต่าน
	[2109523950] = 2008676327, -- Boom Box (no longer sold; old owners keep it)
	[2111480935] = 2039540565, -- ลามะไม่ใช่ลามะ
	[2108684906] = 2039699230, -- ให้อาหารไก่อัตโนมัติ
}

function LegacyPasses.UserOwnsGamePassAsync(userId, passId)
	if MarketplaceService:UserOwnsGamePassAsync(userId, passId) then return true end
	local old = LegacyPasses.OLD_BY_NEW[tonumber(passId)]
	if old then
		return MarketplaceService:UserOwnsGamePassAsync(userId, old)
	end
	return false
end

return LegacyPasses
