-- BACKUP 2026-12-11 before the 5-ray ground check (fishshop warp sank into the deck).
-- Studio path: game.ServerScriptService.WarpService (Script)
-- Restore: open that Script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- WarpService: พาผู้เล่นวาปไปจุดใน ReplicatedStorage.WarpConfig (ปุ่ม 🧭 ฝั่งผู้เล่น = WarpGui)
-- ผู้เล่นส่งมาแค่ "รหัสจุด" เซิร์ฟเวอร์เช็กรหัส/คูลดาวน์/ตัวละครยังมีชีวิต แล้วหาพื้นจริงใต้จุดนั้นด้วยเรย์ก่อนวาง (ไม่ฝังพื้น/ไม่ตกน้ำ)
-- ตกปลาอยู่: ย้ายออกไปไกลทุ่น ระบบตกปลาเก็บเบ็ดให้เอง (toofar) ถ้าเปิดออโต้ + ถือเบ็ดอยู่ ฝั่งผู้เล่นจะเหวี่ยงเบ็ดที่จุดใหม่ต่อให้ (หันหน้าไปทางน้ำแล้ว)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("WarpConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local function say(player, th, en) return Localization.Pick(Localization.GetLanguage(player), th, en) end
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local harvestNotify = remoteEvents:WaitForChild("HarvestNotify")

local warpRequest = remoteEvents:FindFirstChild("WarpRequest")
if not warpRequest then
	warpRequest = Instance.new("RemoteEvent")
	warpRequest.Name = "WarpRequest"
	warpRequest.Parent = remoteEvents
end

local lastWarp = {} -- [player] = os.clock()
local warping = {} -- [player] = true ระหว่างรอโหลดแมพปลายทาง (กันกดวาปซ้อน)

-- 2026-11-16 (ผู้ใช้: เครื่องสเปกต่ำ/แรมน้อย วาปแล้วกด E ที่ตู้ฟักไข่/ตกปลาไม่ได้ ต้องรอนานจนสัตว์เลี้ยงตามมาถึง)
-- เดิมย้ายตัวทันที แมพปลายทางยังไม่มาถึงเครื่องผู้เล่น (StreamingEnabled + PauseOutsideLoadedArea = ตัวค้าง ปุ่ม E ไม่ขึ้น น้ำยังไม่มา)
-- ตอนนี้สั่งให้เครื่องผู้เล่นโหลดรอบจุดปลายทางก่อน (ยืนอยู่ที่เดิมระหว่างรอ) แล้วค่อยย้ายตัว · รอนานสุด STREAM_TIMEOUT วิ เกินก็วาปเลย
local STREAM_TIMEOUT = 6
local STREAM_NOTIFY_AFTER = 0.4 -- โหลดนานเกินนี้ = บอกผู้เล่นว่ากำลังไป

-- นั่งอยู่แล้ววาป: SeatWeld ทำให้ที่นั่ง (แม้ Anchored) เป็นก้อนเดียวกับตัวละคร PivotTo จะลากที่นั่งล่องหนไปค้างที่จุดวาป
-- (คนต่อไปที่วาปมาชนแล้วนั่งเอง บัค 2026-10-08) จึงต้องตัดรอยเชื่อมกับที่นั่งก่อนย้ายตัวเสมอ
-- คืนค่า true = เพิ่งลุกจากที่นั่ง (ต้องรอเครื่องผู้เล่นรับรู้ก่อน ไม่งั้นตำแหน่งที่เครื่องผู้เล่นส่งมาจะทับการวาปครั้งแรก)
local function leaveSeat(character, humanoid)
	local seat = humanoid.SeatPart
	if seat then
		for _, j in ipairs(seat:GetChildren()) do
			if (j:IsA("JointInstance") or j:IsA("WeldConstraint"))
				and ((j.Part0 and j.Part0:IsDescendantOf(character)) or (j.Part1 and j.Part1:IsDescendantOf(character))) then
				j:Destroy()
			end
		end
	end
	humanoid.Sit = false
	return seat ~= nil
end

local function notify(player, text)
	if player.Parent then harvestNotify:FireClient(player, nil, nil, nil, text) end
end

-- 2026-12-02 ผู้เล่นบอก "กดวาปไม่ยอมไป": นับผลวาปทุกครั้งตามเหตุผล เก็บใน DataStore "WarpFailLog_v1" คีย์ = วันที่ UTC ("YYYY-MM-DD", Studio นำหน้า "studio:")
--   ค่า = { [เหตุผล] = จำนวน } · เก็บในหน่วยความจำแล้วเขียนรวมทุก LOG_FLUSH วิ + ตอนปิดเซิร์ฟ (ไม่เขียนทุกครั้งที่วาป)
--   ok = วาปสำเร็จครั้งแรก · snapback_fixed = ตัวถูกดึงกลับแต่วางซ้ำแล้วถึง · snapback_failed = วางซ้ำแล้วยังไม่ถึง
--   no_character / busy_loading / cancel_dead / cancel_carried / cancel_gacha / cancel_left = ไม่ได้วาปเพราะอะไร
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local logStore = DataStoreService:GetDataStore("WarpFailLog_v1")
local LOG_FLUSH = 300
local ARRIVE_DIST = 8 -- ห่างจุดหมายเกินนี้ (สตั๊ด) = ยังไม่ถึง
local pendingLog = {}
local function logWarp(reason)
	pendingLog[reason] = (pendingLog[reason] or 0) + 1
end
local function flushLog()
	if next(pendingLog) == nil then return end
	local batch = pendingLog
	pendingLog = {}
	local key = (RunService:IsStudio() and "studio:" or "") .. DateTime.now():FormatUniversalTime("YYYY-MM-DD", "en-us")
	local ok = pcall(function()
		logStore:UpdateAsync(key, function(old)
			old = type(old) == "table" and old or {}
			for reason, n in pairs(batch) do old[reason] = (old[reason] or 0) + n end
			return old
		end)
	end)
	if not ok then -- เขียนไม่ได้ = เก็บไว้เขียนรอบหน้า
		for reason, n in pairs(batch) do pendingLog[reason] = (pendingLog[reason] or 0) + n end
	end
end
task.spawn(function()
	while true do
		task.wait(LOG_FLUSH)
		flushLog()
	end
end)
game:BindToClose(flushLog)

local function failMsg(player)
	return say(player, "🧭 วาปไม่สำเร็จ ลองกดใหม่อีกครั้ง", "🧭 Warp failed, please try again")
end

-- หาจุดยืนจริง: ยิงเรย์ลงจากเหนือจุดตั้งต้น 40 สตั๊ด (ไม่โดนตัวละครคนอื่น) ได้น้ำ/ไม่เจออะไร = ใช้ค่า Y ในคอนฟิก
local function standPosition(dest, character, humanoid, root)
	local ignore = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(ignore, p.Character) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = false
	local hit = workspace:Raycast(dest.Pos + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
	local lift = humanoid.HipHeight + root.Size.Y / 2 + 0.2
	if hit and hit.Material ~= Enum.Material.Water then
		return Vector3.new(dest.Pos.X, hit.Position.Y + lift, dest.Pos.Z)
	end
	return dest.Pos
end

warpRequest.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" then return end
	local dest = Config.Get(id)
	if not dest then return end
	if dest.MyLot then -- แปลงของฉัน (2026-11-07): กลางล็อกของผู้เล่นคนนี้ (Attribute OrchardLot ตั้งโดย OrchardService)
		local zone = workspace:FindFirstChild("Orchard")
		local lots = zone and zone:FindFirstChild("Lots")
		local lotName = player:GetAttribute("OrchardLot")
		local lot = lots and type(lotName) == "string" and lots:FindFirstChild(lotName)
		local sum, n = Vector3.zero, 0
		for _, child in ipairs(lot and lot:GetChildren() or {}) do
			if child:IsA("BasePart") and child.Name:match("^Hole%d+$") then
				sum += child.Position
				n += 1
			end
		end
		if n == 0 then
			notify(player, say(player, "🧭 คุณยังไม่มีแปลงในสวน", "🧭 You don't have an orchard lot yet"))
			return
		end
		dest = { Pos = sum / n, Look = Vector3.new(0, 0, 1), Name = dest.Name, En = dest.En }
	end
	if dest.Npc then -- 2026-11-17 หุ่นนกฮูก (จุด "owl" ไม่อยู่ในเมนู): ยืนหน้าโมเดล NpcDist สตั๊ด หันหาโมเดล · ไม่มีโมเดล = ใช้ Pos/Look ที่ตั้งไว้
		local npc = workspace:FindFirstChild(dest.Npc)
		if npc and npc:IsA("Model") then
			local pivot = npc:GetPivot()
			local face = Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
			face = face.Magnitude > 0.01 and face.Unit or Vector3.new(0, 0, 1)
			dest = { Pos = pivot.Position + face * (dest.NpcDist or 7), Look = -face, Name = dest.Name, En = dest.En }
		end
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and humanoid.Health > 0) then
		logWarp("no_character")
		notify(player, say(player, "🧭 รอตัวละครเกิดเสร็จก่อน แล้วกดวาปใหม่นะ", "🧭 Wait for your character to load, then warp again"))
		return
	end
	if player:GetAttribute("CarriedBy") then -- กำลังถูกแบก (CarryService) ตัวติดกับคนแบกอยู่ วาปไม่ได้ (คนแบกวาปได้ คนถูกแบกติดไปด้วย)
		notify(player, say(player, "🧭 ลงจากการแบกก่อนนะ", "🧭 Get down from the carry first"))
		return
	end
	if player:GetAttribute("GachaBusy") then
		notify(player, say(player, "🧭 รอตู้สุ่มสัตว์เลี้ยงทำงานให้เสร็จก่อนนะ", "🧭 Wait for the pet machine to finish first"))
		return
	end
	local now = os.clock()
	if lastWarp[player] and now - lastWarp[player] < Config.COOLDOWN then
		local left = math.ceil(Config.COOLDOWN - (now - lastWarp[player]))
		notify(player, say(player, "🧭 รอ " .. left .. " วินาทีแล้วค่อยวาปใหม่", "🧭 Wait " .. left .. "s before warping again"))
		return
	end
	if warping[player] then
		logWarp("busy_loading")
		notify(player, say(player, "🧭 กำลังโหลดจุดหมายอยู่ รอสักครู่", "🧭 Still loading the destination, hang on"))
		return
	end
	lastWarp[player] = now
	local pos = standPosition(dest, character, humanoid, root)
	-- โหลดแมพปลายทางให้เครื่องผู้เล่นก่อน
	warping[player] = true
	local streamed = false
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(pos, STREAM_TIMEOUT) end)
		streamed = true
	end)
	local waitStart, told = os.clock(), false
	while not streamed and player.Parent and os.clock() - waitStart < STREAM_TIMEOUT + 0.5 do
		if not told and os.clock() - waitStart > STREAM_NOTIFY_AFTER then
			told = true
			notify(player, say(player, "🧭 กำลังไป " .. dest.Name .. "…", "🧭 Heading to " .. (dest.En or dest.Name) .. "…"))
		end
		task.wait(0.1)
	end
	warping[player] = nil
	-- ระหว่างรอ ตัวละครอาจตาย/เกิดใหม่/ถูกแบก/เริ่มหมุนตู้สุ่ม = ยกเลิก (2026-12-02 บอกผู้เล่นทุกครั้ง เดิมเงียบ)
	if not player.Parent then logWarp("cancel_left") return end
	if player.Character ~= character or not (character.Parent and root.Parent and humanoid.Health > 0) then
		logWarp("cancel_dead")
		lastWarp[player] = nil -- ไม่ได้วาป = กดใหม่ได้เลย
		notify(player, failMsg(player))
		return
	end
	if player:GetAttribute("CarriedBy") then
		logWarp("cancel_carried")
		lastWarp[player] = nil
		notify(player, say(player, "🧭 วาปถูกยกเลิก เพราะมีคนแบกอยู่", "🧭 Warp cancelled: you're being carried"))
		return
	end
	if player:GetAttribute("GachaBusy") then
		logWarp("cancel_gacha")
		lastWarp[player] = nil
		notify(player, say(player, "🧭 วาปถูกยกเลิก รอตู้สุ่มทำงานเสร็จก่อน", "🧭 Warp cancelled: wait for the pet machine"))
		return
	end
	local wasSeated = leaveSeat(character, humanoid)
	if wasSeated then task.wait(0.35) end
	if not (character.Parent and root.Parent and humanoid.Health > 0) then
		logWarp("cancel_dead")
		lastWarp[player] = nil
		notify(player, failMsg(player))
		return
	end
	local look = Vector3.new(dest.Look.X, 0, dest.Look.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local target = CFrame.lookAt(pos, pos + look)
	local startPos = root.Position
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target)
	-- กันเครื่องผู้เล่นที่เน็ตช้าดึงตัวกลับที่เดิม: เช็กอีกทีแล้ววางซ้ำ (2026-12-02 เช็กทุกครั้ง เดิมเฉพาะตอนนั่งอยู่)
	-- วัดแค่แนวราบ (ตกลงพื้น/น้ำหลังวาง ไม่นับ) · "ไม่ถึง" = ยังอยู่ใกล้จุดเดิมและไกลจุดหมาย (วาปถึงแล้วเดิน/ขี่ออกไปเอง ไม่นับว่าพลาด)
	local FLAT = Vector3.new(1, 0, 1)
	local function arrived()
		if not root.Parent then return false end
		local toDest = ((root.Position - pos) * FLAT).Magnitude
		local toStart = ((root.Position - startPos) * FLAT).Magnitude
		return toDest <= ARRIVE_DIST or toStart > ARRIVE_DIST * 2
	end
	task.wait(0.5)
	if not (character.Parent and root.Parent and humanoid.Health > 0) then logWarp("cancel_dead") return end
	if not arrived() then
		leaveSeat(character, humanoid)
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(target)
		task.wait(0.6)
		if not (character.Parent and root.Parent and humanoid.Health > 0) then logWarp("cancel_dead") return end
		if not arrived() then
			logWarp("snapback_failed")
			lastWarp[player] = nil
			notify(player, failMsg(player))
			return
		end
		logWarp("snapback_fixed")
	else
		logWarp("ok")
	end
	notify(player, say(player, "🧭 วาปไป " .. dest.Name .. " แล้ว", "🧭 Warped to " .. (dest.En or dest.Name)))
end)

Players.PlayerRemoving:Connect(function(player) lastWarp[player] = nil; warping[player] = nil end)
