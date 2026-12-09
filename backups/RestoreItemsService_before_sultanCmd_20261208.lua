-- BACKUP of game.ServerScriptService.RestoreItemsService (Script) before "Sultan only by restore command" (rec.sultan), 2026-12-08
-- Restore: paste everything below this header into ServerScriptService.RestoreItemsService.Source
-- RestoreItemsService (2026-12-08): คืนของจากเกมเก่า (universe 10765716288 ที่ถูกล็อก) เป็นรายคน แผน v2 ใน MIGRATION_10781483581.md
-- เจ้าของเกมตรวจรายการเอง (tools/old_items.py -> migration_data/restore_<uid>.json) แล้วเขียนลง DataStore "RestoreItems_v1" key "u<userId>"
--   { userId, name, rods = {..}, petRods = {..}, pets = { [id] = level }, mounts = {..}, mountAccessories = {..}, furniture = {..}, backs = {..},
--     done = { pets = true, mounts = true, rods = true, petRods = true, backs = true }, doneAt = os.time() }
-- ผู้เล่นเข้าเกม: มีรายการและยังไม่ doneAt -> รอระบบอื่นโหลดเสร็จ -> ให้ของทีละหมวด (รวมของเดิม ไม่ลบอะไร ให้ซ้ำได้ปลอดภัย)
--   หมวดที่สำเร็จจด done[หมวด] = true · หมวดที่ล้มเหลวลองใหม่ตอนเข้าเกมครั้งถัดไป · ครบทุกหมวด = doneAt
--   สัตว์เลี้ยง: PetOwnership.GrantPremium(setLevel) = ได้ตัว/ขึ้นเป็นเลเวลเดิม (มีเลเวลสูงกว่าแล้ว = ไม่แตะ)
--   สัตว์ขี่ + ของแต่ง + ของตกแต่ง/ที่นั่ง: MountOwnership.GrantBatch
--   เบ็ด: รวมลง FishingShop_v1.rods (ถาวรเหมือนซื้อ) + ใส่ Tool ถ้ายังไม่มีในกระเป๋า
--   เบ็ดนาก: รวมลง CraftBench_v1.petRods (เข้ากระเป๋าตอนเข้าเกมครั้งถัดไป เพราะ CraftBench โหลดสิทธิ์ตอนเข้าเกม)
--   ประดับหลัง: OrchardData shop.backs + SaveNow
--   สัตว์เลี้ยง (2026-12-08 ผู้ใช้: เริ่มใหม่) รายการ pets มีแค่ตัวที่จ่าย Robux (old_items.py คิดให้) เลเวล = จำนวนครั้งที่จ่าย
--   แพ็กสุลต่านที่ได้เป็นของขวัญ (sultanGift = true): Sultan_v1.promoSultan = true (มีผลตอนเข้าเกมครั้งถัดไป) · คนที่มีพาสเก่าได้อัตโนมัติผ่าน LegacyPasses อยู่แล้ว
--   แปลงปลูก (2026-12-08): plots = จำนวนครั้ง +5 ที่จ่าย Robux ในเกมเก่า -> PlantQuotaPromoGrant:Invoke(player, "restore_v2_old", plots) (ref เดิม = PlantingSystem ไม่บวกซ้ำ)
-- Studio: ทำแค่ dry run (พิมพ์ว่าจะให้อะไร ไม่เขียนอะไร) จนกว่าจะตั้ง workspace Attribute DevRestoreLive = true
--   DevRestoreKey = "u123" ใช้รายการของ key อื่นแทนของตัวเอง (ทดสอบด้วยรายการปลอม/ของคนอื่น)

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local FishingConfig = require(ReplicatedStorage:WaitForChild("FishingConfig"))
local CraftConfig = require(ReplicatedStorage:WaitForChild("CraftConfig"))
local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
local OrchardConfig = require(ReplicatedStorage:WaitForChild("OrchardConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local ItemFactory = require(ServerScriptService:WaitForChild("ItemFactory"))
local PetSystem = ServerScriptService:WaitForChild("PetSystem")
local PetOwnership = require(PetSystem:WaitForChild("PetOwnership"))
local PetDefinitions = require(PetSystem:WaitForChild("PetDefinitions"))
local MountOwnership = require(ServerScriptService:WaitForChild("MountSystem"):WaitForChild("MountOwnership"))
local OrchardData = require(ServerScriptService:WaitForChild("Orchard"):WaitForChild("OrchardData"))

local restoreStore = DataStoreService:GetDataStore("RestoreItems_v1")
local rodStore = DataStoreService:GetDataStore("FishingShop_v1")
local craftStore = DataStoreService:GetDataStore("CraftBench_v1")
local harvestNotify = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HarvestNotify")

local CATS = { "pets", "mounts", "rods", "petRods", "backs", "plots", "sultan" }
local sultanStore = DataStoreService:GetDataStore("Sultan_v1")
local PLOT_REF = "restore_v2_old"
local PLOT_MAX = 100 -- PlantQuotaPromoGrant รับได้สูงสุดครั้งละ 100
local MIN_WAIT = 25 -- วิหลังเข้าเกม: ให้ลูปคืนเบ็ดของ FishingShop (15 วิ+) ทำงานก่อน กันเบ็ดซ้ำ
local LOAD_TIMEOUT = 300

local function say(player, th, en) return Localization.Pick(Localization.GetLanguage(player), th, en) end
local function isStudio() return RunService:IsStudio() end
local function live() return not isStudio() or workspace:GetAttribute("DevRestoreLive") == true end

local function list(t) return type(t) == "table" and t or {} end

local function hasRodTool(player, rodId)
	for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		for _, tool in ipairs(loc and loc:GetChildren() or {}) do
			if tool:IsA("Tool") and tool:GetAttribute("IsFishingRod") and tool:GetAttribute("RodId") == rodId then return true end
		end
	end
	return false
end

-- ============ แต่ละหมวด: คืน ok, จำนวนที่ให้, ข้อความ log ============
local grant = {}

function grant.pets(player, rec)
	local ids, skipped = {}, {}
	for id, lv in pairs(list(rec.pets)) do
		if PetDefinitions[id] then ids[id] = math.max(1, math.floor(tonumber(lv) or 1)) else table.insert(skipped, id) end
	end
	if next(ids) == nil then return true, 0, #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or "" end
	if not PetOwnership.WaitLoaded(player, LOAD_TIMEOUT) then return false, 0, "PetOwnership not loaded" end
	local n, allOk = 0, true
	for id, lv in pairs(ids) do
		if not live() then
			n += 1
			print("  [dry] pet", id, "Lv", lv)
		else
			local r = PetOwnership.GrantPremium(player, id, nil, lv)
			if r == nil then allOk = false else n += 1 end
		end
	end
	return allOk, n, #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or ""
end

function grant.mounts(player, rec)
	local m, a, f, skipped = {}, {}, {}, {}
	for _, id in ipairs(list(rec.mounts)) do if MountConfig.Mounts[id] then table.insert(m, id) else table.insert(skipped, id) end end
	for _, id in ipairs(list(rec.mountAccessories)) do if MountConfig.Accessories[id] then table.insert(a, id) else table.insert(skipped, id) end end
	for _, id in ipairs(list(rec.furniture)) do if MountConfig.Furniture[id] then table.insert(f, id) else table.insert(skipped, id) end end
	local total = #m + #a + #f
	local note = #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or ""
	if total == 0 then return true, 0, note end
	if not MountOwnership.WaitLoaded(player, LOAD_TIMEOUT) then return false, 0, "MountOwnership not loaded" end
	if not live() then
		print("  [dry] mounts", table.concat(m, ","), "| acc", table.concat(a, ","), "| furn", table.concat(f, ","))
		return true, total, note
	end
	local r = MountOwnership.GrantBatch(player, m, 0, a, f)
	return r ~= nil, r and total or 0, note
end

function grant.rods(player, rec)
	local ids, skipped = {}, {}
	for _, id in ipairs(list(rec.rods)) do
		if FishingConfig.Rods[id] then table.insert(ids, id) else table.insert(skipped, id) end
	end
	local note = #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or ""
	if #ids == 0 then return true, 0, note end
	if not live() then
		print("  [dry] rods", table.concat(ids, ","))
		return true, #ids, note
	end
	local ok, err = pcall(function()
		rodStore:UpdateAsync(tostring(player.UserId), function(old)
			old = type(old) == "table" and old or {}
			old.rods = type(old.rods) == "table" and old.rods or {}
			for _, id in ipairs(ids) do old.rods[id] = true end -- รวม ไม่ลบของเดิม (แบบเดียวกับ FishingShop.save)
			return old
		end, { player.UserId })
	end)
	if not ok then return false, 0, "FishingShop_v1 write failed: " .. tostring(err) end
	for _, id in ipairs(ids) do
		if not hasRodTool(player, id) and not FishingConfig.IsHiddenRod(id) then ItemFactory.GiveRod(player, id) end
	end
	return true, #ids, note
end

function grant.petRods(player, rec)
	local ids, skipped = {}, {}
	for _, id in ipairs(list(rec.petRods)) do
		if CraftConfig.PetRods[id] then table.insert(ids, id) else table.insert(skipped, id) end
	end
	local note = #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or ""
	if #ids == 0 then return true, 0, note end
	if not live() then
		print("  [dry] petRods", table.concat(ids, ","))
		return true, #ids, note
	end
	local ok, err = pcall(function()
		craftStore:UpdateAsync(tostring(player.UserId), function(old)
			old = type(old) == "table" and old or {}
			old.petRods = type(old.petRods) == "table" and old.petRods or {}
			for _, id in ipairs(ids) do old.petRods[id] = true end
			return old
		end, { player.UserId })
	end)
	if not ok then return false, 0, "CraftBench_v1 write failed: " .. tostring(err) end
	return true, #ids, note
end

function grant.backs(player, rec)
	local ids, skipped = {}, {}
	for _, id in ipairs(list(rec.backs)) do
		local it = OrchardConfig.HelpShopById and OrchardConfig.HelpShopById[id]
		if it and it.Grant == "back" then table.insert(ids, id) else table.insert(skipped, id) end
	end
	local note = #skipped > 0 and ("skip " .. table.concat(skipped, ",")) or ""
	if #ids == 0 then return true, 0, note end
	local started = os.clock()
	while player.Parent and not OrchardData.IsLoaded(player) and os.clock() - started < LOAD_TIMEOUT do task.wait(1) end
	local st = OrchardData.Get(player)
	if not (st and st.loaded and st.data and st.data.shop) then return false, 0, "Orchard not loaded" end
	if not live() then
		print("  [dry] backs", table.concat(ids, ","))
		return true, #ids, note
	end
	st.data.shop.backs = st.data.shop.backs or {}
	for _, id in ipairs(ids) do st.data.shop.backs[id] = true end
	if not OrchardData.SaveNow(player, 20) then
		OrchardData.SaveLater(player) -- ของอยู่ในหน่วยความจำแล้ว เซฟรอบหลังจะตามไป · หมวดนี้ลองใหม่รอบหน้า (ให้ซ้ำไม่เป็นไร)
		return false, 0, "Orchard save failed"
	end
	return true, #ids, note
end

function grant.plots(player, rec)
	local times = math.floor(tonumber(rec.plots) or 0)
	if times <= 0 then return true, 0, "" end
	times = math.min(times, PLOT_MAX)
	local g = ServerScriptService:WaitForChild("PlantQuotaPromoGrant", 30)
	if not (g and g:IsA("BindableFunction")) then return false, 0, "PlantQuotaPromoGrant missing" end
	if not live() then
		print("  [dry] plots +5 x", times, "(+" .. times * 5 .. " ต้น)")
		return true, times, ""
	end
	local okCall, res = pcall(function() return g:Invoke(player, PLOT_REF, times) end)
	if not (okCall and res == true) then return false, 0, "plot grant failed: " .. tostring(res) end
	return true, times, ""
end

function grant.sultan(player, rec)
	if rec.sultanGift ~= true then return true, 0, "" end
	if player:GetAttribute("IsSultan") == true then return true, 0, "already Sultan" end
	if not live() then
		print("  [dry] sultan pack (promoSultan = true, next join)")
		return true, 1, ""
	end
	local ok, err = pcall(function()
		sultanStore:UpdateAsync(tostring(player.UserId), function(old)
			old = type(old) == "table" and old or {}
			if old.promoSultan == true then return nil end
			old.promoSultan = true -- SultanService.checkOwnership อ่านตอนเข้าเกม = เป็นสุลต่านถาวร (แบบเดียวกับโค้ด)
			return old
		end, { player.UserId })
	end)
	if not ok then return false, 0, "Sultan_v1 write failed: " .. tostring(err) end
	return true, 1, "next join"
end

-- ============ ตอนเข้าเกม ============
local running = {}

local function readRecord(key)
	for attempt = 1, 3 do
		local ok, rec = pcall(function() return restoreStore:GetAsync(key) end)
		if ok then return true, rec end
		task.wait(2 * attempt)
	end
	return false, nil
end

local function onPlayerAdded(player)
	if running[player] then return end
	running[player] = true
	local joinedAt = os.clock()
	local key = "u" .. player.UserId
	if isStudio() and type(workspace:GetAttribute("DevRestoreKey")) == "string" then key = workspace:GetAttribute("DevRestoreKey") end
	local okRead, rec = readRecord(key)
	if not okRead then warn("RestoreItems: อ่าน " .. key .. " ไม่ได้ ลองใหม่เข้าเกมครั้งถัดไป") running[player] = nil return end
	if type(rec) ~= "table" or rec.doneAt then running[player] = nil return end

	-- รอกระเป๋า/ระบบอื่นโหลดเสร็จ (เหมือนลูปคืนเบ็ดของ FishingShop) และอย่างน้อย MIN_WAIT วิ
	while player.Parent and not player:GetAttribute("InventoryReady") and os.clock() - joinedAt < LOAD_TIMEOUT do task.wait(1) end
	local left = MIN_WAIT - (os.clock() - joinedAt)
	if left > 0 then task.wait(left) end
	if not player.Parent then running[player] = nil return end

	print(string.format("🎁 RestoreItems: %s (%d) key %s%s", player.Name, player.UserId, key, live() and "" or " [DRY RUN]"))
	local done = type(rec.done) == "table" and table.clone(rec.done) or {}
	local got, failed = 0, {}
	for _, cat in ipairs(CATS) do
		if not done[cat] and player.Parent then
			local okCall, ok, n, note = pcall(grant[cat], player, rec)
			if not okCall then ok, n, note = false, 0, tostring(ok) end
			print(string.format("  %s: %s n=%d %s", cat, ok and "OK" or "FAIL", n or 0, note or ""))
			if ok then done[cat] = true; got += n or 0 else table.insert(failed, cat) end
		end
	end

	if not live() then
		print("🎁 RestoreItems: dry run จบ (ไม่ได้เขียนอะไร) ตั้ง workspace.DevRestoreLive = true เพื่อให้จริง")
		running[player] = nil
		return
	end

	local allDone = #failed == 0
	local okSave, err = pcall(function()
		restoreStore:UpdateAsync(key, function(old)
			if type(old) ~= "table" then return nil end
			old.done = type(old.done) == "table" and old.done or {}
			for cat, v in pairs(done) do if v then old.done[cat] = true end end
			if allDone then old.doneAt = os.time() end
			return old
		end)
	end)
	if not okSave then warn("RestoreItems: จดว่าคืนแล้วไม่สำเร็จ " .. key .. ": " .. tostring(err) .. " (รอบหน้าให้ซ้ำได้ ไม่เป็นไร)") end

	if got > 0 and player.Parent then
		local msg = say(player, "🎁 ได้รับของคืนจากเกมเก่าแล้ว " .. got .. " ชิ้น! ขอบคุณที่ตามมาเล่นต่อนะ 💚",
			"🎁 Your items from the old game are back (" .. got .. ")! Thanks for following us 💚")
		if done.sultan and rec.sultanGift == true then
			msg ..= say(player, " 👑 แพ็กสุลต่านจะมาเมื่อเข้าเกมครั้งถัดไป", " 👑 Your Sultan pack arrives next time you join")
		end
		if done.petRods and #list(rec.petRods) > 0 then
			msg ..= say(player, " (เบ็ดนากจะอยู่ในกระเป๋าเมื่อเข้าเกมครั้งถัดไป)", " (Otter rods appear in your bag next time you join)")
		end
		harvestNotify:FireClient(player, nil, nil, nil, msg)
	end
	print(string.format("🎁 RestoreItems: %s เสร็จ ให้ %d ชิ้น%s", player.Name, got, allDone and "" or (" · ยังไม่ครบ: " .. table.concat(failed, ","))))
	running[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end
Players.PlayerRemoving:Connect(function(p) running[p] = nil end)

-- Studio: ตั้ง workspace Attribute DevRestoreRun (ค่าใดก็ได้ เปลี่ยนค่า = รันใหม่) ให้รันกับทุกคนในเซิร์ฟอีกรอบ (เขียนรายการทดสอบหลังเข้าเกม)
if isStudio() then
	workspace:GetAttributeChangedSignal("DevRestoreRun"):Connect(function()
		for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end
	end)
end
