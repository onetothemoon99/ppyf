-- BACKUP 20261210: game.ServerStorage._FishFinalize before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- เครื่องมือ Studio (2026-10-08): จัดโมเดลปลาที่ AI สร้างให้เหมือนปลาเดิม แล้วเก็บเข้า ServerStorage.FishModels
-- ความยาวตามแกน X (ยาวสุด = target), pivot อยู่กลางกล่อง ไม่หมุน, Anchored/ไม่ชน/ไม่โดนเมาส์
return function(gen, id, target, yaw)
	local mp = gen:FindFirstChildWhichIsA("MeshPart", true)
	local o = mp.Orientation
	mp.Orientation = Vector3.new(0, yaw or (math.floor((o.Y + 45) / 90) * 90), 0)
	for _, d in ipairs(gen:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false end
	end
	local cf, size = gen:GetBoundingBox()
	gen:ScaleTo(gen:GetScale() * (target or 1) / math.max(size.X, size.Y, size.Z))
	cf, size = gen:GetBoundingBox()
	gen.WorldPivot = CFrame.new(cf.Position)
	gen.Name = id
	local old = game.ServerStorage.FishModels:FindFirstChild(id)
	if old then old:Destroy() end
	gen.Parent = game.ServerStorage.FishModels
	return size
end
