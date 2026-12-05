-- BACKUP 2026-12-05: Rainbow butterfly wings size before halving the thickness.
-- Only Handle.Size changed (MeshPart). Both copies had the same size:
--   game.ServerStorage.OrchardTemplates.BackRainbowWings.Handle
--   game.ReplicatedStorage.OrchardBackPreviews.BackRainbowWings.Handle
-- Restore: run this in the Studio command bar.
local size = Vector3.new(5, 3.7006540298461914, 1.165656566619873)
game.ServerStorage.OrchardTemplates.BackRainbowWings.Handle.Size = size
game.ReplicatedStorage.OrchardBackPreviews.BackRainbowWings.Handle.Size = size
