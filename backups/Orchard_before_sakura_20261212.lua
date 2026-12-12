-- Backup before adding the Sakura orchard tree (2026-12-12)
-- Only the lines that change are saved here (the scripts are large; the change only adds things).
-- Restore: put each block back in its script at the path named above it, and remove
--   the Sakura entry from OrchardConfig.Trees, Steal.Seconds.Sakura, OrchardConfig.FertilizerSecondsFor,
--   OrchardConfig.FruitNameOf, and ServerStorage.OrchardTemplates.Sakura / SakuraRipe.

---------------------------------------------------------------------------
-- game.ReplicatedStorage.OrchardConfig  (Durian entry, line ~48-49)
---------------------------------------------------------------------------
	Durian = {
		Order = 2, NameTh = "ทุเรียน", NameEn = "Durian", Icon = "🍈", Open = false, -- ยังไม่เปิด (ผู้ใช้สั่ง 2026-10-27)

---------------------------------------------------------------------------
-- game.ReplicatedStorage.OrchardConfig  (line 112)
---------------------------------------------------------------------------
OrchardConfig.FertilizerSeconds = 30 * 60

---------------------------------------------------------------------------
-- game.ReplicatedStorage.OrchardConfig  (line 201, inside OrchardConfig.Steal)
---------------------------------------------------------------------------
	Seconds = { Mango = 10, Durian = 25 }, -- กดค้าง E ขโมยนานเท่านี้ (ผู้ใช้สั่ง 2026-10-28: มะม่วง 25 → 15 → 10, ทุเรียน 40 → 25) (เซิร์ฟเช็กเวลากดค้างจริงด้วย กันโกงกดทันที)

---------------------------------------------------------------------------
-- game.ServerScriptService.Orchard.OrchardService  (line 1327, fertilize action)
---------------------------------------------------------------------------
	local secs = Config.FertilizerSeconds

---------------------------------------------------------------------------
-- game.ServerScriptService.Orchard.OrchardItems  (lines 183-186)
---------------------------------------------------------------------------
function OrchardItems.FruitName(kind, count, lang)
	local def = Config.Trees[kind]
	return (def and Config.NameOf(kind, lang) or tostring(kind)) .. " x" .. count
end

---------------------------------------------------------------------------
-- game.ServerScriptService.ShopSystem  (line 328, buildOrchardSellItems)
---------------------------------------------------------------------------
				Name = OrchardConfig.NameOf(kind, lang), Icon = def.Icon,
