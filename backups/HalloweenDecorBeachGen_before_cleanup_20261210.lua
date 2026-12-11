-- BACKUP 20261210: game.ServerStorage.HalloweenDecorBeachGen before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- HalloweenDecorBeachGen: เครื่องมือใน Studio สร้างของตกแต่งฮาโลวีนที่หาดและในทะเล (2026-10-11)
-- ใช้: loadstring(game.ServerStorage.HalloweenDecorBeachGen.Source)()
-- สร้าง/สร้างทับเฉพาะกลุ่มย่อย "Beach" ในชุด Halloween2026 (หาชุดใน Workspace ก่อน ไม่มีค่อยใช้ ServerStorage.SeasonalDecor)
-- ที่โคนต้นปาล์มทุกต้น: ฟักทอง + (สลับ) ปราสาททราย/ถังขนม/แมวดำ และในน้ำทะเลใกล้ๆ: ผีน้อยลอยห่วงยางฟักทอง + ฟักทองลอยน้ำ (ลอยขึ้นลงด้วยแท็ก SeasonBob)
-- รอบชุดร่ม/เตียงอาบแดด (workspace.PoolSet): เสาโคม + ธงราว ปราสาททราย ฟักทอง แมว ผี ค้างคาว

local ServerStorage = game:GetService("ServerStorage")
local kit = ServerStorage.SeasonalDecorKit.Halloween2026
local set = workspace:FindFirstChild("Halloween2026") or ServerStorage.SeasonalDecor:FindFirstChild("Halloween2026")
assert(set, "ไม่พบชุด Halloween2026")

local old = set:FindFirstChild("Beach")
if old then old:Destroy() end
local root = Instance.new("Model")
root.Name = "Beach"

local SCALE = { Ghost = 1.2, PumpkinPile = 1.3, LanternPost = 2.0, CandyBucket = 0.8, Bat = 1.0, Pumpkin = 1.0, BlackCat = 0.9, Sandcastle = 1.0, GhostFloat = 1.1, HayStack = 1.0 }

local params = RaycastParams.new()
params.FilterDescendantsInstances = { set, root }
params.FilterType = Enum.RaycastFilterType.Exclude

local rng = Random.new(20261031)
local placedCount, skipped = 0, 0

local function probe(x, z, fromY)
	return workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -(fromY + 30), 0), params)
end

-- วางชิ้นที่ตำแหน่ง pos (ฐานของชิ้นอยู่ที่ pos) opts: scale, float (ยกขึ้น + แท็กลอย), bob (แท็กลอยโดยไม่ยก), sink
local function placeAt(kind, pos, face, opts)
	opts = opts or {}
	local template = kit:FindFirstChild(kind)
	if not template then skipped += 1 return end
	local m = template:Clone()
	m:ScaleTo((opts.scale or 1) * SCALE[kind])
	local floating = opts.float ~= nil or opts.bob
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = not floating
			if floating then p:AddTag("SeasonBob") end
		end
	end
	m:PivotTo(CFrame.new())
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	m:PivotTo(CFrame.new(pos + Vector3.new(0, (opts.float or 0) - (opts.sink or 0), 0)) * CFrame.Angles(0, math.rad(face or 0), 0))
	m.Parent = root
	placedCount += 1
end

-- วางบนพื้น (ไม่ใช่น้ำ ไม่ลาดชัน)
local function placeGround(kind, x, z, fromY, face, opts)
	local r = probe(x, z, fromY)
	if not r or r.Material == Enum.Material.Water or r.Normal.Y < 0.6 then skipped += 1 return end
	placeAt(kind, r.Position, face, opts)
end

-- หาจุดในน้ำที่ใกล้จุด origin ที่สุด (ไม่เกิน maxDist) คืน ตำแหน่งผิวน้ำที่อยู่เลยชายฝั่งออกไป offshore สตัด, ทิศออกทะเล
local function findSea(origin, maxDist, offshore)
	local best, bestDist, bestDir
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		for d = 8, maxDist, 4 do
			local p = origin + dir * d
			local r = probe(p.X, p.Z, origin.Y + 25)
			if r and r.Material == Enum.Material.Water then
				if not bestDist or d < bestDist then
					local q = origin + dir * (d + offshore)
					local r2 = probe(q.X, q.Z, origin.Y + 25)
					if r2 and r2.Material == Enum.Material.Water then
						best, bestDist, bestDir = r2.Position, d, dir
					end
				end
				break
			end
		end
	end
	return best, bestDir
end

local function faceOf(dir) -- องศาที่ทำให้หน้าชิ้น (-Z) หันไปทาง dir
	return math.deg(math.atan2(-dir.X, -dir.Z))
end

------------------------------------------------------------ ต้นปาล์มทุกต้น
local palms = {}
for _, container in ipairs({ workspace:FindFirstChild("Beach"), workspace }) do
	if container then
		for _, c in ipairs(container:GetChildren()) do
			if c:IsA("Model") and c.Name == "Palm" then table.insert(palms, c) end
		end
	end
end
table.sort(palms, function(a, b)
	local pa, pb = a:GetPivot().Position, b:GetPivot().Position
	if pa.X ~= pb.X then return pa.X < pb.X end
	return pa.Z < pb.Z
end)

local seaSpots = 0
for i, palm in ipairs(palms) do
	local cf, size = palm:GetBoundingBox()
	local base = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	local fromY = base.Y + 6
	local seaPos, seaDir = findSea(base, 60, 9)
	local toward = seaDir or Vector3.new(1, 0, 0)
	local side = Vector3.new(-toward.Z, 0, toward.X)
	-- ฟักทองที่โคนต้น (หันออกทะเล)
	local p1 = base + toward * 3 + side * 1.5
	placeGround("Pumpkin", p1.X, p1.Z, fromY, faceOf(toward) + rng:NextInteger(-25, 25), { scale = rng:NextNumber(0.8, 1.05) })
	local p2 = base - side * 3.2 + toward * 1
	if i % 3 == 0 then
		placeGround("Sandcastle", (base + toward * 7).X, (base + toward * 7).Z, fromY, faceOf(toward), { scale = rng:NextNumber(0.85, 1.05) })
		placeGround("BlackCat", p2.X, p2.Z, fromY, faceOf(toward), { scale = 0.85 })
	elseif i % 3 == 1 then
		placeGround("CandyBucket", p2.X, p2.Z, fromY, faceOf(toward), { scale = 0.85 })
		placeGround("Pumpkin", (base + toward * 6 - side * 2).X, (base + toward * 6 - side * 2).Z, fromY, faceOf(toward) + 20, { scale = 0.7 })
	else
		placeGround("Sandcastle", (base + toward * 6.5 + side * 3).X, (base + toward * 6.5 + side * 3).Z, fromY, faceOf(toward), { scale = 0.8 })
		placeGround("Ghost", (base + side * 4).X, (base + side * 4).Z, fromY, faceOf(toward), { float = 4, scale = 0.8 })
	end
	if i % 4 == 0 then
		placeGround("Bat", base.X, base.Z, fromY + size.Y, rng:NextInteger(0, 359), { float = size.Y * 0.55 })
	end
	-- ในทะเล: ผีห่วงยาง (ต้นเว้นต้น) + ฟักทองลอยน้ำ
	if seaPos then
		seaSpots += 1
		if i % 2 == 0 then
			placeAt("GhostFloat", seaPos, faceOf(-toward), { bob = true, sink = 0.5 })
		end
		local q1 = seaPos + side * 5 + toward * 2
		local r1 = probe(q1.X, q1.Z, seaPos.Y + 20)
		if r1 and r1.Material == Enum.Material.Water then
			placeAt("Pumpkin", r1.Position, rng:NextInteger(0, 359), { bob = true, sink = 0.7, scale = rng:NextNumber(0.8, 1.1) })
		end
		if i % 2 == 1 then
			local q2 = seaPos - side * 4 + toward * 4
			local r2 = probe(q2.X, q2.Z, seaPos.Y + 20)
			if r2 and r2.Material == Enum.Material.Water then
				placeAt("Pumpkin", r2.Position, rng:NextInteger(0, 359), { bob = true, sink = 0.6, scale = 0.75 })
			end
		end
	end
end

------------------------------------------------------------ ชุดร่ม/เตียงอาบแดดริมหาด (workspace.PoolSet)
local poolSet = workspace:FindFirstChild("PoolSet")
if poolSet and poolSet:IsA("Model") then
	local cf, size = poolSet:GetBoundingBox()
	local base = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	local fromY = base.Y + 5
	local axisX = cf.RightVector * Vector3.new(1, 0, 1)
	local axisZ = cf.LookVector * Vector3.new(1, 0, 1)
	local hx, hz = size.X / 2 + 2.5, size.Z / 2 + 2.5
	local seaPos, seaDir = findSea(base, 80, 9)
	local toward = seaDir or axisZ
	local function at(u, v) return base + axisX * u + axisZ * v end
	for _, it in ipairs({
		{ "LanternPost", -hx, -hz }, { "LanternPost", hx, -hz }, { "LanternPost", -hx, hz }, { "LanternPost", hx, hz },
		{ "Sandcastle", 0, -hz - 3 }, { "Sandcastle", hx + 3, 0, 0.85 },
		{ "Pumpkin", -hx * 0.5, -hz - 1 }, { "Pumpkin", hx * 0.5, hz + 1 }, { "Pumpkin", -hx - 2, 0, 1.2 }, { "Pumpkin", hx * 0.2, -hz - 6, 0.75 },
		{ "PumpkinPile", -hx * 0.6, hz + 2.5, 0.85 }, { "CandyBucket", hx * 0.7, -hz - 1.5 },
		{ "BlackCat", -hx * 0.2, hz + 1.5 }, { "BlackCat", hx + 1.5, -hz * 0.5, 0.85 },
	}) do
		local p = at(it[2], it[3])
		placeGround(it[1], p.X, p.Z, fromY, faceOf(toward) + rng:NextInteger(-20, 20), { scale = it[4] })
	end
	for _, it in ipairs({ { "Ghost", 0, 0, size.Y + 2.5 }, { "Ghost", -hx * 0.7, -hz * 0.6, size.Y + 1 }, { "Bat", hx * 0.6, hz * 0.4, size.Y + 4 }, { "Bat", -hx * 0.3, hz * 0.8, size.Y + 3 }, { "Bat", hx, -hz, 11 } }) do
		local p = at(it[2], it[3])
		placeAt(it[1], Vector3.new(p.X, base.Y, p.Z), faceOf(toward), { float = it[4], scale = 0.9 })
	end
	if seaPos then
		placeAt("GhostFloat", seaPos, faceOf(-toward), { bob = true, sink = 0.5 })
		local side = Vector3.new(-toward.Z, 0, toward.X)
		for _, off in ipairs({ side * 6 + toward * 3, side * -7 + toward * 1, side * 2 + toward * 8 }) do
			local q = seaPos + off
			local r = probe(q.X, q.Z, seaPos.Y + 20)
			if r and r.Material == Enum.Material.Water then
				placeAt("Pumpkin", r.Position, rng:NextInteger(0, 359), { bob = true, sink = 0.65, scale = rng:NextNumber(0.75, 1.1) })
			end
		end
	end
end

root.Parent = set

local parts, total = 0, 0
for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then parts += 1 end end
for _, d in ipairs(set:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
return string.format("Beach %d ชิ้น (ทั้งชุด %d ชิ้น) | ต้นปาล์ม %d ต้น เจอทะเล %d จุด | ข้าม %d จุด", parts, total, #palms, seaSpots, skipped)
