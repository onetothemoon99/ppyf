-- Backup: BackRainbowWings Handle.Size before the 3rd thinning (2026-12-08). Only Size.Z changed (0.35 -> 0.175).
-- Locations: ServerStorage.OrchardTemplates.BackRainbowWings.Handle and ReplicatedStorage.OrchardBackPreviews.BackRainbowWings.Handle
-- Restore: run this in Studio's command bar (Edit mode).
for _, m in ipairs({ game.ServerStorage.OrchardTemplates.BackRainbowWings, game.ReplicatedStorage.OrchardBackPreviews.BackRainbowWings }) do
	m.Handle.Size = Vector3.new(5, 3.701, 0.35) -- original before all thinning: Z = 1.166
end
