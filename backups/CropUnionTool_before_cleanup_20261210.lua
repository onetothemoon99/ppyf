-- BACKUP 20261210: game.ServerStorage.CropUnionTool before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- CropUnionTool (2026-10-12): เครื่องมือใน Studio รวมชิ้นส่วนของโมเดลพืชที่ต่อจาก Part จำนวนมาก (เช่น ฟักทอง 77 ชิ้น) ให้เหลือไม่กี่ชิ้นด้วย Union
-- ไม่ได้รันตอนเล่นเกม ใช้จาก command bar: local T = loadstring(game.ServerStorage.CropUnionTool.Source)()  T.Convert(model) -> โมเดลใหม่ (อยู่ใน workspace._CropUnionTmp)
-- หลักการ:
--   * ชิ้นทรงรี (Block + SpecialMesh Sphere) Union ไม่รู้จัก SpecialMesh -> แทนด้วย Union ทรงกลมที่ยืดหดตามขนาด (432 สามเหลี่ยม)
--     ชิ้นแบนมาก (ใบ/กลีบดอก) แทนด้วยจานทรงกระบอกยืดเป็นวงรี (เบากว่ามาก)
--   * แยกกลุ่ม: Glow (Neon) / Frame (ไม้ค้าง + เถา + ก้าน) / Leaves (ใบ) / Fruit (ที่เหลือ) กลุ่มละ 1 Union สีเดิมคงไว้ (UsePartColor = false)
--   * ตำแหน่ง/จุดหมุนของโมเดลคงเดิม

local GS = game:GetService("GeometryService")
local Tool = {}

local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic, SplitApart = false }
local FAR = CFrame.new(0, 5000, 0)

local function tmpFolder()
	local f = workspace:FindFirstChild("_CropUnionTmp") or Instance.new("Folder")
	f.Name = "_CropUnionTmp"
	f.Parent = workspace
	return f
end

local unitSphere, unitDisc
local function seed(shape, rotation)
	local folder = tmpFolder()
	local main = Instance.new("Part")
	main.Shape = shape
	main.Size = Vector3.new(2, 2, 2)
	main.Anchored = true
	main.Material = Enum.Material.SmoothPlastic
	main.CFrame = FAR * rotation
	main.Parent = folder
	local dot = Instance.new("Part")
	dot.Size = Vector3.new(0.1, 0.1, 0.1)
	dot.Anchored = true
	dot.CFrame = FAR
	dot.Parent = folder
	local result = GS:UnionAsync(main, { dot }, OPTIONS)[1]
	main:Destroy()
	dot:Destroy()
	result.Anchored = true
	return result
end

-- แทนชิ้นทรงรีด้วย Union ที่ยืดหดได้
local function proxyFor(part)
	local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
	if not (mesh and mesh.MeshType == Enum.MeshType.Sphere) then return part end
	local size = part.Size * mesh.Scale
	local smallest = math.min(size.X, size.Y, size.Z)
	local largest = math.max(size.X, size.Y, size.Z)
	local proxy
	if smallest / largest < 0.25 and smallest == size.Y then
		-- จานแบน: แกนทรงกระบอก (X ของ Union) = แกน Y ของชิ้นเดิม
		unitDisc = unitDisc or seed(Enum.PartType.Cylinder, CFrame.identity)
		proxy = unitDisc:Clone()
		proxy.Size = Vector3.new(size.Y, size.X, size.Z)
		proxy.CFrame = part.CFrame * CFrame.Angles(0, 0, math.pi / 2)
	else
		unitSphere = unitSphere or seed(Enum.PartType.Ball, CFrame.identity)
		proxy = unitSphere:Clone()
		proxy.Size = size
		proxy.CFrame = part.CFrame
	end
	proxy.Name = part.Name
	proxy.Color = part.Color
	proxy.Material = part.Material
	proxy.Transparency = part.Transparency
	proxy.UsePartColor = true
	proxy.Parent = part.Parent
	part:Destroy()
	return proxy
end

local function groupOf(part)
	if part.Material == Enum.Material.Neon then return "Glow" end
	local n = part.Name
	if n:find("Leaf") or n:find("Cotyledon") then return "Leaves" end
	if n:find("Trellis") or n:find("Vine") or n:find("Petiole") or n:find("Sprout") then return "Frame" end
	return "Fruit"
end

-- model: โมเดลสเตจต้นแบบ (ไม่ถูกแก้) -> คืนโมเดลใหม่ที่รวมชิ้นแล้ว + สรุป
function Tool.Convert(model)
	local folder = tmpFolder()
	local work = model:Clone()
	work.Name = model.Name .. "_work"
	work.Parent = folder
	-- จุดหมุน: คงตำแหน่งเดิม แต่ตั้งตรงเสมอ (ไม่เอามุมเอียงเดิม)
	-- 2026-10-12 พบ: ฟักทอง Stage2-4 จุดหมุนเอียงตามใบแรก (16,117,43) ระบบปลูกสั่ง PivotTo แบบตั้งตรง ต้นเลยเอียงในเกม
	local pivot = CFrame.new(work:GetPivot().Position)
	local groups, order = {}, {}
	local before = 0
	for _, d in ipairs(work:GetDescendants()) do
		if d:IsA("BasePart") then
			before += 1
			d.Anchored = true
		end
	end
	for _, d in ipairs(work:GetDescendants()) do
		if d:IsA("BasePart") and d.Parent then
			local p = proxyFor(d)
			local g = groupOf(p)
			if not groups[g] then groups[g] = {} table.insert(order, g) end
			table.insert(groups[g], p)
		end
	end
	local out = Instance.new("Model")
	out.Name = model.Name
	local summary = {}
	local tris = 0
	for _, g in ipairs(order) do
		local parts = groups[g]
		local result
		local merged = #parts > 1
		if not merged then
			result = parts[1]
		else
			-- ตัวหลักของ Union เป็นก้อนจิ๋ววางตรงแกนโมเดล (ซ่อนอยู่ในชิ้นแรก): Union ได้ทิศตามตัวหลัก
			-- ถ้าใช้ชิ้นที่เอียงเป็นตัวหลัก กล่องขอบเขตจะเอียงตาม ทำให้ระบบปลูกวางต้นลอยจากพื้น (วัดโคนต้นจากกล่องขอบเขต)
			local first = parts[1]
			local main = Instance.new("Part")
			main.Size = Vector3.new(0.05, 0.05, 0.05)
			main.Anchored = true
			main.Color = first.Color
			main.Material = first.Material
			main.CFrame = CFrame.new(first.Position) * pivot.Rotation
			main.Parent = work
			result = GS:UnionAsync(main, parts, OPTIONS)[1]
			result.Material = main.Material
		end
		result.Name = g
		result.Anchored = true
		result.CanCollide = false
		result.CanQuery = false
		result.CanTouch = false
		if result:IsA("UnionOperation") then
			if merged then result.UsePartColor = false end -- คงสีเดิมของแต่ละชิ้น
			result.SmoothingAngle = g == "Glow" and 0 or 45
			tris += result.TriangleCount
		end
		if g == "Glow" then result.CastShadow = false end
		result.Parent = out
		table.insert(summary, g .. "=" .. (result:IsA("UnionOperation") and result.TriangleCount or 0))
	end
	out.WorldPivot = pivot
	for k, v in pairs(model:GetAttributes()) do out:SetAttribute(k, v) end
	out.Parent = folder
	work:Destroy()
	return out, string.format("%s: %d -> %d parts, %d tris (%s)", model.Name, before, #out:GetChildren(), tris, table.concat(summary, ", "))
end

return Tool
