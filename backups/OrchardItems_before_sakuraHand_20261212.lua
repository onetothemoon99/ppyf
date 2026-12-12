-- Backup before the in-hand sakura bunch (2026-12-12)
-- Studio path: game.ServerScriptService.Orchard.OrchardItems (function OrchardItems.CreateFruitTool, lines 210-230)
-- Only this function changes (script is ~27 KB). Restore: replace the function with the block below,
--   and remove `HandModel = "OrchardFruit_Sakura"` from OrchardConfig.Trees.Sakura.

-- สร้าง Tool ผลไม้ (ผลทรงรีสีสุก + ออร่าทอง) ไม่ parent ให้เอง
function OrchardItems.CreateFruitTool(kind, count, lang)
	local def = Config.Trees[kind]
	assert(def, "OrchardItems: ไม่รู้จักต้น " .. tostring(kind))
	local tool = newTool(OrchardItems.FRUIT, kind, count)
	tool.Name = OrchardItems.FruitName(kind, count, lang)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = def.FruitSize * 0.55
	handle.Color = def.RipeColor
	handle.Material = def.FruitMaterial
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = handle
	handle.Parent = tool
	ToolVisualHelper.AttachAura(handle, Color3.fromRGB(255, 225, 110), Color3.fromRGB(255, 190, 60), true, false)
	return tool
end
