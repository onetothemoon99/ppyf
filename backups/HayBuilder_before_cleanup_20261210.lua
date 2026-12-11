-- BACKUP 20261210: game.ServerStorage.HayBuilder before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- HayBuilder: ฟางสมจริงสำหรับฟาร์ม ก้อนกลม / ก้อนเหลี่ยมกองพีระมิด / กองฟางทรงกรวย / กองฟางร่วง
-- พื้นผิวฟางมาจาก MaterialVariant ที่ AI สร้างไว้ (MaterialService.AssistantMaterials: HayStraw21 = ฟางใหม่, HayStraw2 = ฟางเก่าเข้มกว่า)
-- ถ้าไม่พบ variant จะถอยไปใช้วัสดุ Grass สีฟางแทน (ยังใช้ได้ แต่ไม่สมจริงเท่า)
-- ทุกชิ้นเป็น Part ล้วน Anchored: ตัวก้อน/กองชนได้ ส่วนรายละเอียด (ห่วงเชือก เส้นฟางโผล่) ไม่ชนและไม่ตกเงา

local MaterialService = game:GetService("MaterialService")

local HayBuilder = {}
local rng = Random.new(20260921)

local VARIANT_NEW, VARIANT_AGED = "HayStraw21", "HayStraw2"
local hasNew = MaterialService:FindFirstChild(VARIANT_NEW, true) ~= nil
local hasAged = MaterialService:FindFirstChild(VARIANT_AGED, true) ~= nil

local STRAW = {
	Color3.fromRGB(226, 196, 120), Color3.fromRGB(214, 180, 98), Color3.fromRGB(236, 210, 140),
	Color3.fromRGB(200, 166, 88), Color3.fromRGB(188, 152, 78),
}
local TWINE = Color3.fromRGB(92, 68, 42)

-- กองฟางทรงกรวยในคอก {x, z, รัศมีโคน, ความสูง} (ใช้ทั้งตอนสร้างและตอนคำนวณโซนกันสัตว์)
local HAYSTACKS = {{-80, 226, 5.5, 7.5}, {-160, 264, 5, 7}}

local function hay(p, aged)
	local has = aged and hasAged or hasNew
	if has then
		p.Material = Enum.Material.Fabric
		p.MaterialVariant = aged and VARIANT_AGED or VARIANT_NEW
		local v = rng:NextInteger(236, 255) -- ขาวหม่นเล็กน้อย ให้แต่ละก้อนสว่างไม่เท่ากัน
		p.Color = Color3.fromRGB(v, v, v)
	else
		p.Material = Enum.Material.Grass
		p.Color = STRAW[rng:NextInteger(1, #STRAW)]
	end
end

local function part(parent, name, size, cf, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- รายละเอียดเล็กๆ ไม่ต้องชน/ไม่ตกเงา/ไม่ถูกคลิกโดน (กันบังการปลูก และลดภาระ)
local function detail(p)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

-- เส้นฟางบางๆ ยื่นออกจากผิว: จุดเริ่มอยู่บนผิว ทิศ dir ยาว len (ฝังเข้าไป 0.3)
local function straw(parent, worldPos, dir, len)
	local p = part(parent, "Straw", Vector3.new(0.07, 0.07, len),
		CFrame.lookAt(worldPos, worldPos + dir) * CFrame.new(0, 0, -(len/2 - 0.3)))
	p.Material = Enum.Material.SmoothPlastic
	p.Color = STRAW[rng:NextInteger(1, #STRAW)]
	return detail(p)
end

-- ฟางร่วงบนพื้นรอบๆ
local function scatter(parent, pos, r0, r1, n)
	for _ = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(r0, r1)
		local p = part(parent, "LooseStraw", Vector3.new(0.07, 0.05, rng:NextNumber(1.0, 2.4)),
			CFrame.new(pos.X + math.cos(a) * d, pos.Y + 0.05, pos.Z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
		p.Material = Enum.Material.SmoothPlastic
		p.Color = STRAW[rng:NextInteger(1, #STRAW)]
		detail(p)
	end
end

-- ก้อนฟางกลม (ยาว 4.4 เส้นผ่านศูนย์กลาง 4.6) pos = จุดบนพื้นใต้ก้อน; axis เดิมอยู่ตามแนว X หมุนด้วย yaw
-- upright = ตั้งขึ้น. มีสันชั้นฟางที่ม้วน, เชือกรัด 3 เส้น, วงปีที่หน้าตัด และเส้นฟางโผล่
function HayBuilder.roundBale(parent, pos, yaw, upright, aged)
	local L, D = 4.4, 4.6
	local m = Instance.new("Model")
	m.Name = upright and "RoundBale_Upright" or "RoundBale"
	m.Parent = parent
	local center = pos + Vector3.new(0, upright and L/2 or D/2, 0)
	local base = CFrame.new(center) * CFrame.Angles(0, yaw, 0)
	if upright then base = base * CFrame.Angles(0, 0, math.rad(90)) end

	local body = part(m, "Body", Vector3.new(L, D, D), base, Enum.PartType.Cylinder)
	hay(body, aged)
	m.PrimaryPart = body

	for k = -2, 2 do
		local ring = part(m, "Layer", Vector3.new(0.3, D + 0.12, D + 0.12), base * CFrame.new(k * L/5.2, 0, 0), Enum.PartType.Cylinder)
		hay(ring, not aged)
		detail(ring)
	end
	for _, u in ipairs({-L * 0.3, 0, L * 0.3}) do
		local band = part(m, "Twine", Vector3.new(0.14, D + 0.3, D + 0.3), base * CFrame.new(u, 0, 0), Enum.PartType.Cylinder)
		band.Material = Enum.Material.Fabric
		band.Color = TWINE
		detail(band)
	end
	for _, s in ipairs({-1, 1}) do
		for j, f in ipairs({0.66, 0.34}) do -- วงซ้อนที่หน้าตัด เลียนแนวม้วนของฟาง
			local disc = part(m, "EndRing", Vector3.new(0.05 + j * 0.04, D * f, D * f), base * CFrame.new(s * (L/2 + 0.02), 0, 0), Enum.PartType.Cylinder)
			hay(disc, j == 1)
			detail(disc)
		end
	end
	for _ = 1, 12 do
		local u = rng:NextNumber(-L/2, L/2)
		local a = rng:NextNumber(0, math.pi * 2)
		local r = Vector3.new(0, math.cos(a), math.sin(a))
		local surface = Vector3.new(u, 0, 0) + r * (D/2)
		local dir = (r + Vector3.new(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5))).Unit
		straw(m, base * surface, base:VectorToWorldSpace(dir), rng:NextNumber(1.0, 2.2))
	end
	return m
end

-- ก้อนฟางสี่เหลี่ยม (ยาว 4.4 สูง 2.2 กว้าง 3.0) cf = กึ่งกลางก้อน มีเชือกรัด 2 เส้น เส้นฟางโผล่ที่ปลายและด้านบน
function HayBuilder.squareBale(parent, cf, aged)
	local L, H, W = 4.4, 2.2, 3.0
	local m = Instance.new("Model")
	m.Name = "SquareBale"
	m.Parent = parent
	local body = part(m, "Body", Vector3.new(L, H, W), cf)
	hay(body, aged)
	m.PrimaryPart = body
	for _, u in ipairs({-L * 0.22, L * 0.22}) do
		local strap = part(m, "Twine", Vector3.new(0.14, H + 0.16, W + 0.16), cf * CFrame.new(u, 0, 0))
		strap.Material = Enum.Material.Fabric
		strap.Color = TWINE
		detail(strap)
	end
	for _ = 1, 9 do
		local face = rng:NextInteger(1, 3)
		local pos, dir
		if face == 3 then
			pos = Vector3.new(rng:NextNumber(-L/2, L/2), H/2, rng:NextNumber(-W/2, W/2))
			dir = Vector3.new(rng:NextNumber(-0.4, 0.4), 1, rng:NextNumber(-0.4, 0.4))
		else
			local s = face == 1 and 1 or -1
			pos = Vector3.new(s * L/2, rng:NextNumber(-H/2, H/2), rng:NextNumber(-W/2, W/2))
			dir = Vector3.new(s, rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4))
		end
		straw(m, cf * pos, cf:VectorToWorldSpace(dir.Unit), rng:NextNumber(0.7, 1.6))
	end
	return m
end

-- กองก้อนสี่เหลี่ยมแบบพีระมิด 3-2-1 ยาวตามแนว X หมุนด้วย yaw แต่ละก้อนเอียง/เหลื่อมเล็กน้อยให้ดูวางด้วยมือ
function HayBuilder.squareStack(parent, pos, yaw)
	local L, H = 4.4, 2.2
	local m = Instance.new("Model")
	m.Name = "SquareBaleStack"
	m.Parent = parent
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local rows = {{-L, 0, L}, {-L/2, L/2}, {0}}
	for r, xs in ipairs(rows) do
		for i, x in ipairs(xs) do
			local jitter = CFrame.new(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.12, 0.12))
				* CFrame.Angles(0, rng:NextNumber(-0.04, 0.04), 0)
			HayBuilder.squareBale(m, base * CFrame.new(x, H/2 + (r - 1) * H + 0.02, 0) * jitter, (r + i) % 2 == 0)
		end
	end
	return m
end

-- กองฟางทรงกรวยแบบดั้งเดิม: ชั้นทรงกระบอกบางๆ ซ้อนกัน 20 ชั้น โป่งตรงโคน เรียวขึ้นยอด
-- + เส้นฟางห้อยคลุมขอบแต่ละชั้น (ไม่ให้เห็นเป็นขั้นบันได), เส้นฟางกระจายทั่วกอง, กระจุกที่ยอด, ฟางร่วงรอบโคน
-- pos = จุดกลางโคนบนพื้น R = รัศมีโคน Ht = ความสูง
function HayBuilder.haystack(parent, pos, R, Ht)
	local m = Instance.new("Model")
	m.Name = "Haystack"
	m.Parent = parent
	local N = 20
	local h = Ht / N
	local function radiusAt(t)
		return R * (1 - t) ^ 0.8 * (1 + 0.14 * math.sin(math.pi * math.min(t / 0.4, 1)))
	end
	for i = 0, N - 1 do
		local t = (i + 0.5) / N
		local r = math.max(radiusAt(t), 0.45) * rng:NextNumber(0.98, 1.02)
		local cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.1, 0.1), (i + 0.5) * h, rng:NextNumber(-0.1, 0.1)))
			* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(90))
		local tier = part(m, "Tier", Vector3.new(h * 1.15, r * 2, r * 2), cf, Enum.PartType.Cylinder)
		hay(tier, i % 2 == 1)
		if i == 0 then m.PrimaryPart = tier end
		-- ฟางห้อยลงมาคลุมขอบบนของชั้นนี้
		for _ = 1, 4 do
			local a = rng:NextNumber(0, math.pi * 2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local edge = pos + out * (r - 0.05) + Vector3.new(0, (i + 0.85) * h, 0)
			local dir = (out * 0.55 + Vector3.new(rng:NextNumber(-0.2, 0.2), -0.85, rng:NextNumber(-0.2, 0.2))).Unit
			straw(m, edge, dir, rng:NextNumber(1.1, 2.0))
		end
	end
	for _ = 1, 50 do
		local t = rng:NextNumber(0.04, 0.96)
		local a = rng:NextNumber(0, math.pi * 2)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local surface = pos + out * radiusAt(t) + Vector3.new(0, t * Ht, 0)
		local dir = (out * 0.9 + Vector3.new(rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.9, 0.2), rng:NextNumber(-0.3, 0.3))).Unit
		straw(m, surface, dir, rng:NextNumber(1.0, 2.4))
	end
	local apex = pos + Vector3.new(0, Ht - 0.3, 0)
	for _ = 1, 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		straw(m, apex, Vector3.new(math.cos(a) * 0.45, 1, math.sin(a) * 0.45).Unit, rng:NextNumber(1.3, 2.6))
	end
	scatter(m, pos, R, R + 3, 14)
	return m
end

-- กองฟางร่วง (กองต่ำ): เส้นฟางหลวมๆ 230 เส้นซ้อนกันเป็นกอง (วางเกือบนอนราบ หมุนสุ่ม) บนฐานแผ่นกลมเล็กๆ 2 ชั้น
-- + ฟางกระจายรอบ. เคยลองใช้ทรงกลม (SpecialMesh) แต่พื้นผิวฟางแมปบน mesh ไม่ดี เป็นลายวงคล้ายเบาะ จึงใช้เส้นฟางจริง
function HayBuilder.loosePile(parent, pos, R)
	local m = Instance.new("Model")
	m.Name = "LooseHay"
	m.Parent = parent
	for i, f in ipairs({0.7, 0.4}) do
		local disc = part(m, "Base", Vector3.new(0.3, R * 2 * f, R * 2 * f),
			CFrame.new(pos + Vector3.new(0, 0.15 + (i - 1) * 0.25, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(90)),
			Enum.PartType.Cylinder)
		hay(disc, i % 2 == 0)
		if i == 1 then m.PrimaryPart = disc end
	end
	for _ = 1, 230 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = R * math.sqrt(rng:NextNumber(0, 1)) * 0.95
		local top = math.max(0.3, 1 - (rr / R) ^ 2) * R * 0.75
		local y = rng:NextNumber(0.15, 1) * top
		local s = part(m, "Straw", Vector3.new(0.12, 0.09, rng:NextNumber(1.4, 2.8)),
			CFrame.new(pos + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr))
				* CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.35, 0.35)))
		s.Material = Enum.Material.SmoothPlastic
		s.Color = STRAW[rng:NextInteger(1, #STRAW)]
		detail(s)
	end
	scatter(m, pos, R * 0.8, R + 2.5, 18)
	return m
end

-- วางฟางทั้งหมดในคอกสัตว์ P = ขอบเขตคอก {x0,x1,z0,z1} (โรงนาอยู่ที่ x0+40, กลางคอกแนว z)
-- groundY(x, z) = ความสูงพื้น, isBlocked(x, z) = true ถ้าจุดนั้นเป็นร่องน้ำ (กองฟางจะเว้นจุดนั้น)
function HayBuilder.pen(parent, P, groundY, isBlocked)
	local model = Instance.new("Model")
	model.Name = "Hay"
	model.Parent = parent
	local bx, bz = P.x0 + 40, (P.z0 + P.z1) / 2
	local function at(x, z) return Vector3.new(x, groundY(x, z), z) end

	-- ก้อนกลมกองหลังโรงนา: ล่าง 3 บน 2 (วางพาดระหว่างก้อนล่าง) + ตั้ง 1 ก้อน แกนก้อนชี้เข้าหาผนังโรงนา
	local round = Instance.new("Model")
	round.Name = "RoundBales"
	round.Parent = model
	local D = 4.6
	local rz = bz + 11 + 1.6 + D/2
	for k = 0, 2 do
		local x = bx - 14 + k * 5.0
		HayBuilder.roundBale(round, at(x, rz), math.rad(90) + rng:NextNumber(-0.06, 0.06), false, k == 1)
	end
	for k = 0, 1 do
		local x = bx - 11.5 + k * 5.0
		HayBuilder.roundBale(round, at(x, rz) + Vector3.new(0, D * 0.84, 0), math.rad(90) + rng:NextNumber(-0.06, 0.06), false, k == 0)
	end
	HayBuilder.roundBale(round, at(bx + 3, rz), rng:NextNumber(0, math.pi), true, false)

	-- ก้อนเหลี่ยมพีระมิด ข้างโรงนาด้านตะวันออก วางขนานผนัง
	HayBuilder.squareStack(model, at(bx + 24, bz), math.rad(90))

	-- กองฟางทรงกรวย 2 กอง ในที่โล่งฝั่งตะวันออกของคอก (เว้นบ่อ/ร่องน้ำ)
	for _, c in ipairs(HAYSTACKS) do
		if not (isBlocked and isBlocked(c[1], c[2])) then
			HayBuilder.haystack(model, at(c[1], c[2]), c[3], c[4])
		end
	end

	-- กองฟางร่วงข้างโรงนาด้านตะวันตก
	HayBuilder.loosePile(model, at(bx - 28, bz - 6), 2.8)
	return model
end

-- โซนที่ HayBuilder.pen ใช้ {x, z, รัศมี} ให้ตัวสัตว์ (สุ่มที่ยืนใน FarmDressing.penProps) ไม่ไปยืนซ้อนกับกองฟาง
function HayBuilder.zones(P)
	local bx, bz = P.x0 + 40, (P.z0 + P.z1) / 2
	local zones = {
		{bx - 6, bz + 15, 11},  -- ก้อนกลมหลังโรงนา
		{bx + 24, bz, 10},      -- ก้อนเหลี่ยมพีระมิด
		{bx - 28, bz - 6, 6},   -- กองฟางร่วง
	}
	for _, c in ipairs(HAYSTACKS) do zones[#zones + 1] = {c[1], c[2], c[3] + 3.5} end
	return zones
end

function HayBuilder.inZone(P, x, z)
	for _, c in ipairs(HayBuilder.zones(P)) do
		if (x - c[1])^2 + (z - c[2])^2 < c[3]^2 then return true end
	end
	return false
end

return HayBuilder
