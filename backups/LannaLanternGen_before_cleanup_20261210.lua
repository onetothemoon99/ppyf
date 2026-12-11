-- BACKUP 20261210: game.ServerStorage.KrathongTemplates.LannaLanternGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- LannaLanternGen (2026-11-07): สร้างโคมล้านนาแบบเหลี่ยม (ตามรูปที่ผู้ใช้ส่ง): ตัวแปดเหลี่ยม ฝาบน/ล่างเอียงสอบ ขอบทอง ลายดอกทองทุกแผ่น
--   ยอดกระดาษแหลม 4 ยอด หางกระดาษ 2 พู่ขอบหยัก · ใช้ทำหัวโคมไฟริมทาง (SeasonalProps.KrathongFloat2026.LanternHead) และโคมแขวนที่ลานปล่อยโคม
-- ใช้ใน Studio (Edit): require(สำเนา).Build(สีกระดาษ, สีหาง) คืน Model ชิ้นส่วนแยก (ยังไม่รวม) ขนาดกว้าง ~1 สตั๊ด จุดกลางตัวโคมที่ (0,0,0)
--   ชิ้นกระดาษติด Attribute Kind = "Paper" ชิ้นทอง Kind = "Gold" (ไว้รวมเป็น 2 Union แยกวัสดุ)

local Gen = {}

local GOLD = Color3.fromRGB(200, 150, 50)

-- opts.lite = true: รุ่นเบาสำหรับลานแขวนโคม (โคมเยอะ) ไม่มีลายดอก/เส้นแบ่งแผ่น/ฟันหยักหาง/ขอบทองยอด เหลือเส้นทองแนวตั้ง + ขอบบนล่างตัวกลาง (2026-11-07)
function Gen.Build(paper, tail, opts)
	tail = tail or paper
	local lite = opts and opts.lite
	local m = Instance.new("Model")
	m.Name = "LannaLantern"
	local function part(kind, size, cf, color, class)
		local p = Instance.new(class or "Part")
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p:SetAttribute("Kind", kind)
		p.Parent = m
		return p
	end
	-- เส้นทองจากจุด a ไป b
	local function strip(a, b, t)
		t = t or 0.035
		local len = (b - a).Magnitude
		part("Gold", Vector3.new(t, t, len + t), CFrame.lookAt((a + b) / 2, b), GOLD)
	end
	-- แผ่นกระดาษสี่เหลี่ยมคางหมู (สี่มุม a b c d เรียงรอบ) = สี่เหลี่ยมผืนผ้ากว้างเฉลี่ย หันออกจากแกน
	local function panel(a, b, c, d)
		local center = (a + b + c + d) / 4
		local up = ((d + c) / 2 - (a + b) / 2)
		local across = ((b + c) / 2 - (a + d) / 2)
		local w = ((b - a).Magnitude + (c - d).Magnitude) / 2
		local h = up.Magnitude
		-- ให้ Roblox คำนวณแกน Z เอง (X × Y) เดิมส่ง Z กลับด้าน = CFrame กลับซ้ายขวา แผ่นกระดาษมองทะลุ
		local x = across.Unit
		local y = (up - x * up:Dot(x)).Unit
		local cf = CFrame.fromMatrix(center, x, y)
		-- ด้านหน้า (-Z) หันออกจากแกน (ลายดอกแปะด้าน -Z)
		if cf.LookVector:Dot(center * Vector3.new(1, 0, 1)) < 0 then cf = cf * CFrame.Angles(0, math.pi, 0) end
		part("Paper", Vector3.new(w * 1.04, h * 1.02, 0.03), cf, paper)
		return cf, w, h
	end
	local N = 8
	local R, Hm = 0.5, 0.78 -- รัศมีมุมตัวกลาง / ความสูงตัวกลาง (สูงกว่ากว้างตามรูป)
	local Rt, Ht = 0.24, 0.24 -- รัศมีมุมฝาบน/ล่าง / ความสูงส่วนเอียง
	local function ring(r, y)
		local pts = {}
		for i = 0, N - 1 do
			local a = (i + 0.5) / N * math.pi * 2
			pts[i] = Vector3.new(math.sin(a) * r, y, math.cos(a) * r)
		end
		return pts
	end
	local yTop, yMidT, yMidB, yBot = Hm / 2 + Ht, Hm / 2, -Hm / 2, -Hm / 2 - Ht
	local top, midT, midB, bot = ring(Rt, yTop), ring(R, yMidT), ring(R, yMidB), ring(Rt, yBot)
	for i = 0, N - 1 do
		local j = (i + 1) % N
		-- ตัวกลาง + ลายดอกทอง
		local cf, w = panel(midB[i], midB[j], midT[j], midT[i])
		-- เส้นแบ่งแผ่นกลางแนวนอน (ตามรูป: แผ่นกลางเป็น 2 ช่องบน-ล่าง ลายดอกอยู่ช่องบนสลับช่องล่าง)
		-- ลายดอกดาวทองกลางแผ่น (2026-11-07 ผู้ใช้ขอลายชัดขึ้น ตามรูปตัวอย่าง): ดาว 8 แฉก = สี่เหลี่ยม 2 ชิ้นหมุน 0/45 องศา
		--   รุ่นเต็ม: + วงในสีกระดาษอ่อน + กลางทอง + กลีบเล็ก 4 กลีบทุกมุม · รุ่นเบา: ดาวอย่างเดียว
		local motif = cf * CFrame.new(0, 0, -0.024)
		local S = math.min(w * 0.62, Hm * 0.5)
		part("Gold", Vector3.new(S, S, 0.012), motif, GOLD)
		part("Gold", Vector3.new(S, S, 0.012), motif * CFrame.Angles(0, 0, math.rad(45)), GOLD)
		if not lite then
			part("Gold", Vector3.new(0.016, S * 0.62, S * 0.62), motif * CFrame.new(0, 0, -0.004) * CFrame.Angles(0, math.rad(90), 0), paper:Lerp(Color3.new(1, 1, 1), 0.45)).Shape = Enum.PartType.Cylinder
			part("Gold", Vector3.new(0.02, S * 0.28, S * 0.28), motif * CFrame.new(0, 0, -0.008) * CFrame.Angles(0, math.rad(90), 0), GOLD).Shape = Enum.PartType.Cylinder
			-- ดอกเล็กที่มุมบน/ล่างของแผ่น (เหมือนลายประจำยามในรูป)
			for _, yy in ipairs({ Hm * 0.39, -Hm * 0.39 }) do
				part("Gold", Vector3.new(0.07, 0.07, 0.012), cf * CFrame.new(0, yy, -0.022) * CFrame.Angles(0, 0, math.rad(45)), GOLD)
			end
		end
		-- ฝาบน/ล่างเอียง
		panel(midT[i], midT[j], top[j], top[i])
		panel(bot[i], bot[j], midB[j], midB[i])
		-- ขอบทอง
		strip(midB[i], midT[i])
		strip(midT[i], midT[j])
		strip(midB[i], midB[j])
		if not lite then
			strip(midT[i], top[i])
			strip(midB[i], bot[i])
			strip(top[i], top[j], 0.03)
			strip(bot[i], bot[j], 0.03)
		end
	end
	-- ฝาปิดบน/ล่าง
	part("Gold", Vector3.new(0.03, Rt * 2, Rt * 2), CFrame.new(0, yTop, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD).Shape = Enum.PartType.Cylinder
	part("Gold", Vector3.new(0.03, Rt * 2, Rt * 2), CFrame.new(0, yBot, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD).Shape = Enum.PartType.Cylinder
	-- ยอดกระดาษแหลม 4 ยอด (สามเหลี่ยม = WedgePart 2 ชิ้นหันหลังชนกัน) ขอบทอง
	local finH, finHalf = 0.4, 0.16
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + math.pi / 8
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local base = Vector3.new(0, yTop - 0.04, 0) + dir * (Rt * 0.8)
		-- แผ่นหันออกจากแกน (แกน X ของ wedge = ความหนา = ทิศ dir)
		local side = Vector3.new(0, 1, 0):Cross(dir).Unit
		local frame = CFrame.fromMatrix(base, dir, Vector3.new(0, 1, 0), dir:Cross(Vector3.new(0, 1, 0)).Unit) -- Z = side
		for s = -1, 1, 2 do
			local cf = frame * CFrame.new(0, finH / 2, s * finHalf / 2)
			if s > 0 then cf = cf * CFrame.Angles(0, math.pi, 0) end
			part("Paper", Vector3.new(0.025, finH, finHalf), cf, paper, "WedgePart")
		end
		if not lite then
			local tip = base + Vector3.new(0, finH, 0)
			strip(base + side * finHalf, tip, 0.022)
			strip(base - side * finHalf, tip, 0.022)
		end
	end
	-- หางกระดาษ 2 พู่ ขอบหยัก (ฟันเลื่อย = wedge เล็กๆ สองข้าง)
	local tailLen, tailW = 1.1, 0.26
	for s = -1, 1, 2 do
		local x = s * 0.12
		local tilt = CFrame.Angles(0, 0, s * math.rad(3))
		local topY = yBot + 0.02
		local stripCf = CFrame.new(x, topY - tailLen / 2, 0) * tilt
		part("Paper", Vector3.new(tailW, tailLen, 0.02), stripCf, tail)
		-- ฟันหยักขอบนอก 5 ซี่
		for k = 1, lite and 0 or 5 do
			local y = -tailLen / 2 + (k - 0.5) * (tailLen / 5)
			local cf = stripCf * CFrame.new(s * (tailW / 2 + 0.035), y, 0) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-s, 0, 0))
			part("Paper", Vector3.new(0.02, 0.14, 0.07), cf, tail, "WedgePart")
		end
		-- ปลายแหลม
		local endCf = stripCf * CFrame.new(0, -tailLen / 2, 0)
		for t = -1, 1, 2 do
			local cf = endCf * CFrame.new(t * tailW / 4, -0.06, 0) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, -1, 0), Vector3.new(t, 0, 0))
			part("Paper", Vector3.new(0.02, 0.12, tailW / 2), cf, tail, "WedgePart")
		end
	end
	m.WorldPivot = CFrame.new() -- จุดหมุน = กลางตัวโคม ตั้งตรง (ไม่ตั้ง = เอาจากชิ้นแรกที่เอียง)
	return m
end

return Gen
