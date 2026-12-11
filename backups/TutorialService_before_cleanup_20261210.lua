-- BACKUP 20261210: game.ServerScriptService.TutorialService before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- 2026-10-27 ปิดบทเรียนผู้เล่นใหม่ทั้งระบบ (ผู้ใช้สั่ง) สคริปต์นี้ Enabled = false · สำเนาก่อนปิด ServerStorage._Backup_20261027 · เปิดคืน = Enabled = true ทั้ง TutorialService + TutorialGui และ TutorialGate.ENABLED = true
-- TutorialService: บทเรียนผู้เล่นใหม่ (ซื้อ/ปลูก/เก็บ/ขาย -> ทำและรับอาหาร -> ตกปลา/สุ่มสัตว์ -> ใช้สัตว์เลี้ยง/ป้อนอาหาร)
-- หน้าจออยู่ที่ StarterPlayerScripts.TutorialGui (ลำดับขั้นใน STEPS ต้องตรงกับที่นี่)
-- DataStore "Tutorial_v1": { step = ขั้นปัจจุบัน (1..LAST), done = true/false, rewarded = true/false, completed = ทำ (หรือข้าม) มาแล้วกี่ขั้น }
-- เพิ่มขั้นใหม่ต่อท้าย STEPS (ทั้งที่นี่และ TutorialGui) แล้วเพิ่ม LAST_STEP: คนที่จบแล้วจะข้ามขั้นที่มีอยู่ ส่วนขั้นใหม่ในอนาคตจะทำต่อได้
-- Attribute "TutorialStep" บนตัวผู้เล่น: 0 = ไม่มีบทเรียน (จบ/ข้าม), 1..LAST = กำลังทำขั้นนั้น
-- ผู้เล่นเก่า (เลเวล >= SKIP_LEVEL และยังไม่มีข้อมูล) ข้ามให้เลย / กดปุ่ม ❓ เล่นใหม่ได้ (รางวัลได้ครั้งเดียว)

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local LevelSystem = require(ServerScriptService:WaitForChild("LevelSystem"))

-- 2026-10-18 บทเรียนรุ่น 2 (ผู้ใช้อนุมัติตามสถิติ: ผู้เล่นใหม่หลุดที่ขั้นซื้อเมล็ดในนาทีแรก)
--   ขั้นหลัก 1-8: ปลูก (แจกเมล็ดให้เลย) → เก็บ → ขาย → ซื้อเมล็ด → ตกปลา → ซื้อตั๋วฟรี → สุ่ม → พาสัตว์ออกมา = รับรางวัล
--   ภารกิจเพิ่มเติม 9-11: ทำอาหารสัตว์ → รับอาหาร → ป้อน (เดิม 12 ขั้น: ซื้อ/ปลูก/เก็บ/ขาย/อาหารx2/คั่น/ตกปลา/ตั๋ว/สุ่ม/พาออก/ป้อน)
--   ข้อมูลเก่า (v < 2) ที่ยังทำไม่จบ = เริ่มขั้น 1 ใหม่ (เลขขั้นเดิมใช้ไม่ได้แล้ว) · times = เวลาทำแต่ละขั้นเสร็จ ไว้ดูสถิติ
-- 2026-10-22 ภารกิจเสริมที่ 12: ไปบ้านไก่ (เปิดหน้าต่างไก่อันไหนก็ได้) · ระบบไก่ปิดอยู่ = หน้าจอผ่านขั้นนี้ให้เอง
-- 2026-10-24 ภารกิจบ้านไก่ 6 ขั้น (12 ไปบ้านไก่, 13 ซื้อไก่, 14 เทอาหารลงราง, 15 หยิบไม้กวาด, 16 แผงไข่, 17 ตู้ฟัก) · ระบบไก่ปิดอยู่ (ChickenConfig.Enabled = false) = ไม่มีขั้นไก่ (LAST_STEP 11) · ต้องตรงกับ TutorialGui
local LAST_STEP = require(ReplicatedStorage:WaitForChild("ChickenConfig")).Enabled and 17 or 11
local CORE_LAST = 8        -- จบขั้นนี้ = ได้รางวัลบทเรียน (หลังจากนั้นเป็นภารกิจเพิ่มเติม)
-- 2026-10-25 ผู้เล่นที่จบ/ข้ามบทเรียนไปแล้ว ได้ภารกิจบ้านไก่ (ขั้น CHICKEN_FIRST..LAST_STEP) 1 ครั้ง + ป๊อปอัพ "มีภารกิจใหม่" (ผู้ใช้ขอ: บางคนไม่รู้ว่ามีฟาร์มไก่)
--   chickenOffered = เคยเสนอแล้ว (ไม่เด้งซ้ำ) · chickenOfferActive = กำลังทำรอบเสนอนี้อยู่ = จบ/ข้ามแล้วไม่ให้รางวัลบทเรียน 100,000 (ผู้เล่นเก่าบางคนยังไม่เคยได้)
--   อยากได้รางวัลบทเรียนยังทำได้ทางเดิม: ☰ → 📘 เริ่มบทเรียนใหม่ (restart ล้าง chickenOfferActive)
local CHICKEN_FIRST = 12
local CHICKEN_ON = LAST_STEP >= CHICKEN_FIRST
local FLOW_VERSION = 2
local STEP_PLANT = 1       -- ขั้นแรก: แจกเมล็ดข้าวสาลี STARTER_SEEDS ถุง (ครั้งเดียวต่อบัญชี starterSeedsGiven) ปลูกได้ทันที
local STARTER_SEEDS = 5
local STEP_GACHA_BUY = 6   -- ขั้นซื้อตั๋วสุ่ม: ให้สิทธิ์ซื้อตั๋วธรรมดาใบแรกฟรี (ครั้งเดียวต่อบัญชี บันทึกใน freeTicketUsed)
local STEP_GACHA_ROLL = 7  -- GachaService ส่งสัญญาณ TutorialGachaRollDone ตอนอยู่ขั้นนี้
local STEP_FOOD_INSERT = 9 -- ขั้นใส่ผลผลิตในเครื่องทำอาหารสัตว์: มีผลผลิตดาวเดียวกันไม่ถึง 2 ชิ้น = แจกข้าวสาลี ⭐1 ให้ฝึก
local STEP_CHICKEN_FEED = 14 -- ขั้นเทอาหารไก่: ไม่มีถุงอาหารสัตว์ในกระเป๋า = แจก 2 ถุง ⭐1 (คนที่มีชามอาหารอัตโนมัติจะไม่เหลือถุงในกระเป๋า)
local STEP_FEED = 11       -- ขั้นป้อนอาหารหลังพาสัตว์ออกมา: สัตว์อิ่มเต็ม (ป้ายป้อนไม่ขึ้น) = ทำให้หิวนิดหน่อย จะได้ลองป้อนจริง
local ItemFactory = require(ServerScriptService:WaitForChild("ItemFactory"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local REWARD_COINS = 100000 -- ผู้ใช้สั่งขึ้นจาก 1,000 (2026-10-23) · ต้องตรงกับ REWARD_TEXT ใน TutorialGui และป้ายใน MoreMenuGui
local SKIP_LEVEL = 5
-- ข้อมูลเก่าก่อนมี completed: จบแล้ว = ถือว่าทำครบ 10 ขั้น (จำนวนขั้นตอนที่เพิ่ม completed) ห้ามเปลี่ยนเลขนี้
local LEGACY_DONE_STEPS = 10

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local harvestNotify = remoteEvents:WaitForChild("HarvestNotify")
local request = remoteEvents:FindFirstChild("TutorialRequest")
if not request then
	request = Instance.new("RemoteFunction")
	request.Name = "TutorialRequest"
	request.Parent = remoteEvents
end

local store = DataStoreService:GetDataStore("Tutorial_v1")
local DataLoadRetry = require(game:GetService("ServerScriptService"):WaitForChild("DataLoadRetry"))
local states = {} -- [player] = { step, done, rewarded, loaded }

local function publish(player, st)
	if player.Parent then
		player:SetAttribute("TutorialStep", st.done and 0 or st.step)
		player:SetAttribute("TutorialRewarded", st.rewarded == true) -- เมนูเพิ่มเติมใช้บอกว่า "ทำบทเรียน รับ 100,000" หรือ "เรียนอีกครั้ง"
	end
end

local function save(player, st)
	local ok, err = pcall(function()
		store:SetAsync(tostring(player.UserId), { step = st.step, done = st.done, rewarded = st.rewarded, freeTicketUsed = st.freeTicketUsed, completed = st.completed, starterBoosterEligible = st.starterBoosterEligible, starterBoosterRewarded = st.starterBoosterRewarded,
			v = st.v, starterSeedsGiven = st.starterSeedsGiven, times = st.times, chickenOffered = st.chickenOffered, chickenOfferActive = st.chickenOfferActive })
	end)
	if not ok then warn("TutorialService: เซฟไม่สำเร็จสำหรับ " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

local function addCoins(player, amount)
	local ls = player:FindFirstChild("leaderstats")
	local coins = ls and ls:FindFirstChild("เหรียญ")
	if coins then coins.Value += amount end
end

-- ของช่วยตอนเริ่มบางขั้น (เรียกทุกครั้งที่เข้าขั้นนั้น ทั้งตอนทำต่อจากขั้นก่อน/เข้าเกมใหม่/เล่นบทเรียนซ้ำ)
local function onEnterStep(player, step)
	if step == STEP_PLANT then
		-- เมล็ดเริ่มต้น (ครั้งเดียวต่อบัญชี) เซฟว่าให้แล้วก่อนค่อยให้ กันได้ซ้ำ
		local st = states[player]
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not (st and backpack) or st.starterSeedsGiven then return end
		st.starterSeedsGiven = true
		if not save(player, st) then st.starterSeedsGiven = false return end
		local merged = false
		for _, loc in ipairs({ backpack, player.Character }) do
			for _, t in ipairs(loc and loc:GetChildren() or {}) do
				if not merged and t:IsA("Tool") and t:GetAttribute("CropType") == "Wheat" and not t:GetAttribute("IsProduce") then
					local n = (t:GetAttribute("Count") or 1) + STARTER_SEEDS
					t:SetAttribute("Count", n)
					t.Name = "Wheat x" .. n
					merged = true
				end
			end
		end
		if not merged then ItemFactory.CreateSeedTool("Wheat", STARTER_SEEDS).Parent = backpack end
		harvestNotify:FireClient(player, nil, nil, nil, Localization.Pick(Localization.GetLanguage(player),
			"🌱 ได้เมล็ดข้าวสาลี " .. STARTER_SEEDS .. " ถุง ไปปลูกกันเลย!", "🌱 You got " .. STARTER_SEEDS .. " wheat seeds, let's plant them!"))
		return
	end
	if step == STEP_FOOD_INSERT then
		-- มีผลผลิตดาวเดียวกัน 2 ชิ้นขึ้นไปไหม
		for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
			for _, t in ipairs(loc and loc:GetChildren() or {}) do
				if t:IsA("Tool") and t:GetAttribute("IsProduce") and (t:GetAttribute("Count") or 1) >= 2 then return end
			end
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not backpack then return end
		for _, t in ipairs(backpack:GetChildren()) do
			if t:GetAttribute("IsProduce") and t:GetAttribute("CropType") == "Wheat" and t:GetAttribute("Star") == 1 and not t:GetAttribute("Mutation") then
				local n = (t:GetAttribute("Count") or 1) + 2
				t:SetAttribute("Count", n)
				t.Name = ItemFactory.GetProduceName("Wheat", 1, n, Localization.GetLanguage(player))
				return
			end
		end
		ItemFactory.CreateProduceTool("Wheat", 1, 2, Localization.GetLanguage(player)).Parent = backpack
		local notify = ReplicatedStorage.RemoteEvents:FindFirstChild("HarvestNotify")
		if notify then notify:FireClient(player, nil, nil, nil, "🎁 ได้ข้าวสาลี ⭐ 2 ชิ้นไว้ฝึกทำอาหารสัตว์") end
	elseif step == STEP_CHICKEN_FEED then
		for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
			for _, t in ipairs(loc and loc:GetChildren() or {}) do
				if t:IsA("Tool") and t:GetAttribute("IsPetFood") then return end
			end
		end
		ItemFactory.GivePetFood(player, 1, 2)
		local notify = ReplicatedStorage.RemoteEvents:FindFirstChild("HarvestNotify")
		if notify then notify:FireClient(player, nil, nil, nil, "🎁 ได้อาหารสัตว์ 2 ถุงไว้เทให้ไก่") end
	elseif step == STEP_GACHA_BUY then
		local st = states[player]
		if st and not st.freeTicketUsed then player:SetAttribute("FreeNormalTicket", true) end
	elseif step == STEP_FEED then
		-- สัตว์ตัวแรกอาจใช้เวลาสปอว์นหลังสุ่ม: รอให้พาออกมาก่อน จึงลดความหิวให้ลองทำเควสได้
		local pets = {}
		while player.Parent do
			local st = states[player]
			if not (st and not st.done and st.step == STEP_FEED) then return end
			table.clear(pets)
			for _, m in ipairs(workspace:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("OwnerUserId") == player.UserId and m:GetAttribute("PetId") then
					table.insert(pets, m:GetAttribute("PetId"))
				end
			end
			if #pets > 0 then break end
			task.wait(0.25)
		end
		for _, id in ipairs(pets) do
			if (player:GetAttribute("PetHunger_" .. id) or 100) < 95 then return end
		end
		if pets[1] then player:SetAttribute("PetHunger_" .. pets[1], 90) end
	end
end

request.OnServerInvoke = function(player, action, a)
	local st = states[player]
	if not (st and st.loaded) then return { ok = false } end
	if action == "advance" then
		-- ทำขั้นนี้เสร็จ (ต้องตรงกับขั้นปัจจุบัน กันกดซ้ำ/ข้ามขั้น)
		if st.done or tonumber(a) ~= st.step then return { ok = false, step = st.done and 0 or st.step } end
		local prevCompleted = st.completed
		st.completed = math.max(st.completed, st.step)
		st.times = st.times or {}
		st.times[tostring(st.step)] = os.time() -- สถิติ: ทำขั้นนี้เสร็จตอนไหน
		st.step += 1
		if st.step == STEP_GACHA_ROLL then player:SetAttribute("TutorialGachaRollDone", nil) end -- เริ่มขั้นสุ่มใหม่ เคลียร์สัญญาณจากรอบก่อน
		local reward = 0
		local boosterReward = false
		local oldStarterBoosterRewarded = st.starterBoosterRewarded
		local coreDone = st.step == CORE_LAST + 1 -- จบขั้นหลัก = รับรางวัล (ภารกิจเพิ่มเติมทำต่อได้)
		if st.step > LAST_STEP then st.done = true end
		local offerRun = st.chickenOfferActive == true -- รอบภารกิจไก่ที่เสนอผู้เล่นเก่า = ไม่ให้รางวัลบทเรียน
		if st.done then st.chickenOfferActive = nil end
		if coreDone or st.done then
			if not st.rewarded and not offerRun then
				st.rewarded = true
				reward = REWARD_COINS
			end
			if st.starterBoosterEligible and not st.starterBoosterRewarded then
				st.starterBoosterRewarded = true
				boosterReward = true
			end
		end
		if not save(player, st) then
			-- เซฟไม่ได้: ย้อนกลับ ไม่ให้รางวัล (ลองใหม่ได้)
			st.step -= 1
			st.completed = prevCompleted
			st.done = false
			if reward > 0 then st.rewarded = false end
			st.starterBoosterRewarded = oldStarterBoosterRewarded
			return { ok = false, step = st.step }
		end
		if not st.done then task.spawn(onEnterStep, player, st.step) end
		if reward > 0 then
			addCoins(player, reward)
			print(string.format("📘 Tutorial: %s จบบทเรียน ได้ %d เหรียญ", player.Name, reward))
		end
		if boosterReward then
			ItemFactory.GiveBoosterTool(player, 1, "x100")
			print("📘 Tutorial: " .. player.Name .. " ได้หุ่นทองคำนำโชคหลังทำบทเรียนครบ")
		end
		publish(player, st)
		return { ok = true, step = st.done and 0 or st.step, reward = reward, boosterReward = boosterReward, coreDone = coreDone }
	elseif action == "skip" then
		-- กดข้ามก็ได้รางวัลบทเรียน (REWARD_COINS) เหรียญ (ครั้งเดียวต่อบัญชี ผู้เล่นขอ 2026-10-02) จดว่าได้แล้วก่อนเติมเงิน เซฟไม่ได้ = ย้อนกลับ ไม่ให้รางวัล
		local wasDone, wasCompleted, wasRewarded = st.done, st.completed, st.rewarded
		st.times = st.times or {}
		if not wasDone then st.times.skip = os.time(); st.times.skipAt = st.step end -- สถิติ: กดข้ามที่ขั้นไหน
		st.done = true
		st.completed = LAST_STEP -- ข้าม = ถือว่าเห็นทุกขั้นที่มีตอนนี้แล้ว (มีขั้นใหม่ทีหลังค่อยทำต่อ)
		local reward = 0
		local offerRun = st.chickenOfferActive == true -- ข้ามภารกิจไก่ที่เสนอผู้เล่นเก่า = ไม่ได้รางวัลบทเรียน
		st.chickenOfferActive = nil
		if not st.rewarded and not offerRun then
			st.rewarded = true
			reward = REWARD_COINS
		end
		player:SetAttribute("FreeNormalTicket", nil)
		if not save(player, st) then
			st.done, st.completed, st.rewarded = wasDone, wasCompleted, wasRewarded
			return { ok = false, step = st.done and 0 or st.step }
		end
		if reward > 0 then
			addCoins(player, reward)
			harvestNotify:FireClient(player, nil, nil, nil, "🎁 รางวัลบทเรียน 💰 " .. reward .. " เหรียญ")
			print(string.format("📘 Tutorial: %s กดข้ามบทเรียน ได้ %d เหรียญ", player.Name, reward))
		end
		publish(player, st)
		return { ok = true, step = 0, reward = reward }
	elseif action == "restart" then
		local previousStep, previousDone = st.step, st.done
		st.done = false
		st.step = 1
		st.chickenOfferActive = nil -- เริ่มบทเรียนใหม่ทั้งหมด = ได้รางวัลตามปกติ
		if not save(player, st) then
			st.step, st.done = previousStep, previousDone
			publish(player, st)
			return { ok = false, step = st.done and 0 or st.step }
		end
		publish(player, st)
		onEnterStep(player, 1)
		return { ok = true, step = 1, rewarded = st.rewarded }
	end
	return { ok = false }
end

local function onPlayerAdded(player)
	local st = { step = 1, done = false, rewarded = false, freeTicketUsed = false, completed = 0, starterBoosterEligible = false, starterBoosterRewarded = false, loaded = false,
		v = FLOW_VERSION, starterSeedsGiven = false, times = {} }
	states[player] = st
	-- ใช้ตั๋วฟรีแล้ว (GachaService ตั้ง Attribute ให้) -> จดถาวร
	player:GetAttributeChangedSignal("FreeTicketClaimed"):Connect(function()
		if player:GetAttribute("FreeTicketClaimed") and not st.freeTicketUsed then
			st.freeTicketUsed = true
			save(player, st)
		end
	end)
	-- ลองจนได้ (เดิมลอง 3 ครั้งแล้วเลิก) 2026-10-09 · repeat...until true = บล็อกที่ break ได้ (โค้ดด้านในเหมือนเดิม)
	repeat
		local ok, data = DataLoadRetry.Load(player, "TutorialService", DataLoadRetry.Get(store, tostring(player.UserId)), function() return states[player] == st end)
		if ok then
			if type(data) == "table" then
				st.step = math.clamp(math.floor(tonumber(data.step) or 1), 1, LAST_STEP + 1)
				st.done = data.done == true
				st.rewarded = data.rewarded == true
				st.freeTicketUsed = data.freeTicketUsed == true
				st.completed = math.floor(tonumber(data.completed) or (st.done and LEGACY_DONE_STEPS or (st.step - 1)))
				st.starterBoosterEligible = data.starterBoosterEligible == true
				st.starterBoosterRewarded = data.starterBoosterRewarded == true
				st.starterSeedsGiven = data.starterSeedsGiven == true
				st.times = type(data.times) == "table" and data.times or {}
				st.chickenOffered = data.chickenOffered == true
				st.chickenOfferActive = data.chickenOfferActive == true or nil
				st.v = tonumber(data.v) or 1
				if st.v < FLOW_VERSION then
					-- บทเรียนรุ่นเก่า (12 ขั้น เลขขั้นไม่ตรงกันแล้ว) ที่ยังทำไม่จบ = เริ่มใหม่ที่ขั้น 1 · จบ/ข้ามแล้ว = คงเดิม
					st.v = FLOW_VERSION
					if not st.done then
						st.step = 1
						st.completed = 0
					end
					save(player, st)
				end
				-- ผู้เล่นที่จบบทเรียนเวอร์ชันก่อนแล้ว ให้ข้ามขั้นที่มีเพิ่มมาในเวอร์ชันนี้ทั้งหมด
				-- บันทึกเลขขั้นล่าสุดไว้ เพื่อให้ครั้งหน้าที่มีขั้นใหม่จริงๆ เริ่มต่อจากขั้นนั้นได้
				if st.done and st.completed < LAST_STEP and CHICKEN_ON and not st.chickenOffered then
					-- เสนอภารกิจบ้านไก่ 1 ครั้ง (2026-10-25) เริ่มที่ขั้น CHICKEN_FIRST หน้าจอเด้งป๊อปอัพจาก Attribute TutorialNewQuests
					st.chickenOffered = true
					st.chickenOfferActive = true
					st.done = false
					st.step = CHICKEN_FIRST
					st.completed = CHICKEN_FIRST - 1
					player:SetAttribute("TutorialNewQuests", true)
					save(player, st)
				elseif st.done and st.completed < LAST_STEP then
					st.completed = LAST_STEP
					st.step = LAST_STEP + 1
					save(player, st)
				elseif st.chickenOfferActive and not st.done then
					player:SetAttribute("TutorialNewQuests", true) -- ทำภารกิจไก่ค้างไว้จากครั้งก่อน = แจ้งอีกครั้ง
				end
			else
				-- ยังไม่เคยมีข้อมูล: ผู้เล่นเก่า (เลเวลสูงแล้ว) ไม่ต้องเรียน
				-- รอเลเวล/เหรียญโหลดจาก DataStore ก่อน (ตอนเพิ่งเข้าเกมยังเป็นค่าเริ่มต้นอยู่)
				local waited = 0
				while player.Parent and waited < 10 and not player:FindFirstChild("leaderstats") do waited += task.wait(0.5) end
				-- ผู้เล่นใหม่จริง (LeaderstatsSetup ตั้ง IsNewPlayer) เริ่มบทเรียนทันที ไม่ต้องรอ 6 วิ (2026-10-18: คนออกภายในนาทีแรกเยอะ)
				local waitedNew = 0
				while player.Parent and waitedNew < 6 and player:GetAttribute("IsNewPlayer") ~= true do waitedNew += task.wait(0.25) end
				local okLevel, level = pcall(LevelSystem.GetLevel, player)
				local ls = player:FindFirstChild("leaderstats")
				local coins = ls and ls:FindFirstChild("เหรียญ")
				st.starterBoosterEligible = player:GetAttribute("IsNewPlayer") == true
				st.times.start = os.time() -- สถิติ: เริ่มบทเรียนตอนไหน
				-- หักเหรียญของขวัญต้อนรับ (StarterGift) ก่อนเทียบ 5,000 ผู้เล่นใหม่ที่ได้ของขวัญจะไม่ถูกนับเป็นผู้เล่นเก่า
				if (okLevel and (level or 1) >= SKIP_LEVEL) or (coins and coins.Value - (player:GetAttribute("StarterGiftCoins") or 0) >= 5000) then
					st.done = true
					st.completed = LAST_STEP
					save(player, st)
				elseif st.starterBoosterEligible then
					-- จำสิทธิ์ผู้เล่นใหม่ไว้ หากออกเกมก่อนทำบทเรียนจะยังได้รางวัลเมื่อต่อภายหลัง
					save(player, st)
				end
			end
			st.loaded = true
			break
		end
	until true
	if st.loaded then
		publish(player, st)
		-- ทำค้างไว้ที่ขั้นที่มีของช่วย (เข้าเกมใหม่) ให้ของช่วยอีกรอบ (รอกระเป๋าคืนของเดิมก่อน)
		-- รอกระเป๋าโหลดเสร็จก่อน (ไม่งั้นของที่ให้จะโดนกระเป๋าเดิมทับ) เดิมรอ 15 วิตายตัว
		if not st.done then
			task.spawn(function()
				local waitedInv = 0
				while player.Parent and waitedInv < 20 and player:GetAttribute("InventoryLoaded") ~= true do waitedInv += task.wait(0.25) end
				task.wait(0.5)
				if player.Parent then onEnterStep(player, st.step) end
			end)
		end
	end
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, player) end
Players.PlayerRemoving:Connect(function(player) states[player] = nil end)
