-- BACKUP 2026-12-02 of game.ServerScriptService.PlotFence (ModuleScript), taken before "openings" (bridge gap support).
-- Restore: in Studio open ServerScriptService.PlotFence, replace its whole Source with everything below this header.
-- PlotFence (2026-12-02): รั้วแปลงปลูกอยู่ในแปลงเอง = workspace.FarmPlots.<แปลง>.Fence
-- รั้วจัดตัวตามแผ่นดิน (Soil ลูกตรงของแปลง) เอง: ขยาย/ลด/ย้าย/หมุน Soil แล้ว เริ่มเซิร์ฟเวอร์ใหม่ (Play / เกมจริง) รั้วจะชิดดินใหม่
--   (ใน Edit: require โมดูลนี้แล้วเรียก FitAll() หรือ Fit(plot) ก็สร้างใหม่ได้ทันที)
-- Attribute บนโมเดล Fence (ปรับได้):
--   Gap        ระยะจากขอบดินถึงแนวเสา (สตั๊ด) ค่าเริ่ม 1
--   Spacing    ระยะห่างเสาสูงสุด ค่าเริ่ม 14
--   GateWidth  ความกว้างประตู (0 = ไม่มีประตู)
--   GateAngle  ทิศของประตูจากกลางแปลง (องศา ในแกนของแผ่นดิน: 0 = +X ของ Soil, 90 = +Z)
--   Rail1 / Rail2  ความสูงราวจากพื้น · ขนาด/สี/วัสดุ ของเสา ราว เสาประตู = PostSize PostColor RailThick RailColor GatePostSize GatePostColor Material
--   FitSig     ลายเซ็นของดินตอนสร้างรั้วครั้งล่าสุด (ระบบตั้งเอง ไม่ต้องแก้) — ดินไม่เปลี่ยน = ไม่สร้างใหม่
-- แปลงที่ Soil มี Attribute Round = true (เช่น FarmPlot5) รั้วเป็นวงรีตามดิน
-- ชิ้นรั้วทุกชิ้น CanQuery = false: คลิกโดนรั้วแล้วต้องไม่นับเป็นการคลิกแปลง (FarmGridConfig.ResolveSoil ไล่ขึ้นไปถึงแปลง)

local M = {}

local DEFAULTS = {
	Gap = 1, Spacing = 14, GateWidth = 12, GateAngle = 0, Rail1 = 1.1, Rail2 = 2.2,
	PostSize = Vector3.new(0.6, 3, 0.6), PostColor = Color3.fromRGB(124, 92, 70),
	RailThick = 0.3, RailColor = Color3.fromRGB(151, 105, 91),
	GatePostSize = Vector3.new(0.9, 4.2, 0.9), GatePostColor = Color3.fromRGB(124, 92, 70),
	Material = "Wood",
}

local function attr(fence, name)
	local v = fence:GetAttribute(name)
	if v == nil then return DEFAULTS[name] end
	return v
end

local function soilsOf(plot)
	local list = {}
	for _, c in ipairs(plot:GetChildren()) do
		if c:IsA("BasePart") and c.Name == "Soil" then table.insert(list, c) end
	end
	return list
end

local function r(n) return math.floor(n * 10 + 0.5) / 10 end

local function signature(soils, fence)
	local parts = {}
	for _, s in ipairs(soils) do
		local p, l = s.Position, s.CFrame.LookVector
		table.insert(parts, string.format("%.1f,%.1f,%.1f,%.1f,%.1f,%.2f,%.2f,%s", r(p.X), r(p.Y), r(p.Z), r(s.Size.X), r(s.Size.Z), l.X, l.Z, tostring(s:GetAttribute("Round") == true)))
	end
	table.sort(parts)
	for _, k in ipairs({ "Gap", "Spacing", "GateWidth", "GateAngle", "Rail1", "Rail2" }) do
		table.insert(parts, k .. "=" .. tostring(attr(fence, k)))
	end
	return table.concat(parts, ";")
end

-- กรอบแนวราบในแกนของแผ่นแรก (แปลงหลายแผ่นหมุนเท่ากันหมด) → CFrame กลางกรอบ + ครึ่งกว้าง/ลึก
local function frameOf(soils)
	local first = soils[1]
	local look = first.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
	local base = CFrame.lookAt(first.Position, first.Position + look.Unit)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, s in ipairs(soils) do
		local h = s.Size / 2
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local w = s.CFrame:PointToWorldSpace(Vector3.new(sx * h.X, 0, sz * h.Z))
				local p = base:PointToObjectSpace(w)
				minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
				minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
			end
		end
	end
	local center = base:PointToWorldSpace(Vector3.new((minX + maxX) / 2, 0, (minZ + maxZ) / 2))
	return CFrame.new(center) * base.Rotation, (maxX - minX) / 2, (maxZ - minZ) / 2
end

-- แนวรั้ว = จุดมุมของรูปปิด (แกนของกรอบ, แนวราบ)
local function outline(soils, gap, spacing)
	local frame, hx, hz = frameOf(soils)
	local round = #soils == 1 and soils[1]:GetAttribute("Round") == true
	local pts = {}
	hx += gap; hz += gap
	if round then
		local per = math.pi * (3 * (hx + hz) - math.sqrt((3 * hx + hz) * (hx + 3 * hz)))
		local n = math.max(12, math.ceil(per / spacing))
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			table.insert(pts, Vector3.new(math.cos(a) * hx, 0, math.sin(a) * hz))
		end
	else
		pts = { Vector3.new(hx, 0, hz), Vector3.new(-hx, 0, hz), Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz) }
	end
	return frame, pts, round
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }
groundParams.IgnoreWater = true
local function groundY(pos, fallback)
	local hit = workspace:Raycast(Vector3.new(pos.X, fallback + 40, pos.Z), Vector3.new(0, -80, 0), groundParams)
	return hit and hit.Position.Y or fallback
end

local function newPart(fence, name, size, color, cframe)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Color = color
	local ok, mat = pcall(function() return Enum.Material[attr(fence, "Material")] end)
	p.Material = ok and mat or Enum.Material.Wood
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide = true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = name == "GatePost"
	p.CFrame = cframe
	p.Parent = fence
	return p
end

-- สร้างรั้วของแปลงนี้ใหม่ (force = สร้างแม้ดินไม่เปลี่ยน) คืน true ถ้าสร้างใหม่
function M.Fit(plot, force)
	local fence = plot:FindFirstChild("Fence")
	local soils = soilsOf(plot)
	if not fence or #soils == 0 then return false end
	local sig = signature(soils, fence)
	if not force and fence:GetAttribute("FitSig") == sig and fence:FindFirstChild("Post") then return false end

	local gap, spacing = attr(fence, "Gap"), math.max(4, attr(fence, "Spacing"))
	local gateW, gateA = attr(fence, "GateWidth"), math.rad(attr(fence, "GateAngle"))
	local frame, pts = outline(soils, gap, spacing)
	local baseY = soils[1].Position.Y - soils[1].Size.Y / 2

	-- ความยาวสะสมของแต่ละมุม
	local n = #pts
	local cum = { 0 }
	for i = 1, n do
		cum[i + 1] = cum[i] + (pts[i % n + 1] - pts[i]).Magnitude
	end
	local L = cum[n + 1]
	local function at(s)
		s = s % L
		for i = 1, n do
			if s <= cum[i + 1] then
				local a, b = pts[i], pts[i % n + 1]
				return a:Lerp(b, (s - cum[i]) / math.max(cum[i + 1] - cum[i], 1e-6))
			end
		end
		return pts[1]
	end

	-- ตำแหน่งประตู: จุดบนแนวรั้วที่ทิศ GateAngle จากกลาง (ใกล้สุด)
	local dir = Vector3.new(math.cos(gateA), 0, math.sin(gateA))
	local gateS, best = 0, -math.huge
	for k = 0, 719 do
		local s = k / 720 * L
		local p = at(s)
		local score = p.Unit:Dot(dir)
		if score > best then best, gateS = score, s end
	end
	gateW = math.clamp(gateW, 0, L / 3)

	-- จุดเสา: เดินจากขอบประตูด้านหนึ่งรอบไปถึงอีกด้าน ใส่ทุกมุม + แบ่งช่วงไม่เกิน spacing
	local startS, endS = gateS + gateW / 2, gateS - gateW / 2 + L
	if gateW <= 0 then startS, endS = gateS, gateS + L end
	local marks = { startS }
	for i = 1, n + n do
		local c = cum[(i - 1) % n + 1] + math.floor((i - 1) / n) * L
		if c > startS + 0.01 and c < endS - 0.01 then table.insert(marks, c) end
	end
	table.insert(marks, endS)
	table.sort(marks)
	local stations = {}
	for i = 1, #marks - 1 do
		local a, b = marks[i], marks[i + 1]
		local k = math.max(1, math.ceil((b - a) / spacing - 0.01))
		for j = 0, k - 1 do table.insert(stations, a + (b - a) * j / k) end
	end
	table.insert(stations, endS)

	-- ล้างชิ้นเก่า แล้วสร้างใหม่
	for _, c in ipairs(fence:GetChildren()) do
		if c:IsA("BasePart") then c:Destroy() end
	end
	local postSize, gateSize = attr(fence, "PostSize"), attr(fence, "GatePostSize")
	local rail1, rail2, thick = attr(fence, "Rail1"), attr(fence, "Rail2"), attr(fence, "RailThick")
	local tops = {}
	for i, s in ipairs(stations) do
		local w = frame:PointToWorldSpace(at(s))
		local g = groundY(w, baseY)
		local isGate = gateW > 0 and (i == 1 or i == #stations)
		if gateW <= 0 and i == #stations then break end -- วงปิด: จุดสุดท้าย = จุดแรก
		local size = isGate and gateSize or postSize
		newPart(fence, isGate and "GatePost" or "Post", size, isGate and attr(fence, "GatePostColor") or attr(fence, "PostColor"),
			CFrame.new(w.X, g + size.Y / 2, w.Z) * frame.Rotation)
		tops[i] = Vector3.new(w.X, g, w.Z)
	end
	if gateW <= 0 then tops[#stations] = tops[1] end
	for i = 1, #stations - 1 do
		local a, b = tops[i], tops[i + 1]
		local len = a and b and (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude or 0
		if len > 0.05 then
			for _, h in ipairs({ rail1, rail2 }) do
				local pa, pb = a + Vector3.new(0, h, 0), b + Vector3.new(0, h, 0)
				newPart(fence, "Rail", Vector3.new(thick, thick, (pb - pa).Magnitude), attr(fence, "RailColor"),
					CFrame.lookAt((pa + pb) / 2, pb))
			end
		end
	end
	fence:SetAttribute("FitSig", sig)
	return true
end

M.Frame = frameOf -- (soils) → CFrame กลางกรอบดิน, ครึ่ง X, ครึ่ง Z
M.Soils = soilsOf

-- ทุกแปลงที่มี Fence (เรียกซ้ำได้ ดินไม่เปลี่ยน = ไม่ทำอะไร)
function M.FitAll(force)
	local plots = workspace:FindFirstChild("FarmPlots")
	local count = 0
	for _, plot in ipairs(plots and plots:GetChildren() or {}) do
		if plot:IsA("Model") and plot:FindFirstChild("Fence") then
			local ok, res = pcall(M.Fit, plot, force)
			if not ok then warn("PlotFence: จัดรั้ว " .. plot.Name .. " ไม่สำเร็จ " .. tostring(res))
			elseif res then count += 1 end
		end
	end
	return count
end

return M
