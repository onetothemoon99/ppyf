-- Backup of ServerScriptService.CropBook (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into ServerScriptService.CropBook.Source in Studio.
-- CropBook: สมุดพืช + ความชำนาญรายพืช (2026-10-30) ค่าตัวเลขดู ReplicatedStorage.CropBookConfig
-- เรียกจาก PlantingSystem.doHarvest (CropBook.Record) ทุกครั้งที่ได้ผลผลิต (เก็บเอง/สัตว์เก็บให้)
-- DataStore "CropBook_v1": { crops = { [cropId] = { n = จำนวนผลผลิต, best = ดาวสูงสุด, s5 = จำนวน ★5, t = เก็บครั้งแรก, c = ขั้นที่รับรางวัลแล้ว,
--                                            m = { [กลายพันธุ์] = จำนวนผลผลิต } (ผักกลายพันธุ์ 2026-10-30) } },
--                           sets = { [setId] = true } (รับรางวัลครบเล่มแล้ว), title = ฉายาที่เลือกโชว์ ("crop:<id>" / "set:<id>" / nil),
--                           aura = ออร่าเท้าที่เลือก (ชื่อใน Config.Auras / nil) → Attribute CropAura (วาดที่ CropAuraFx) }
-- เซฟแบบ UpdateAsync รวมค่า (เอามากสุด) กันเซิร์ฟอื่นเขียนทับ · เซฟทุก 60 วิ + ตอนออก + ทันทีหลังรับรางวัล
-- โบนัสถาวร = Attribute CB_Sell_/CB_Grow_/CB_Star_<พืช> บนตัวผู้เล่น (ShopSystem / PlantingSystem อ่าน) คิดตามขั้นที่ "ถึง" ไม่ต้องกดรับก่อน
-- ฉายาที่เลือก = Attribute CropTitle (ข้อความไทย) / CropTitleEn บนตัวผู้เล่น PlayerNameTags โชว์ใต้ชื่อ (ฉายา VIP มาก่อน)
-- ระบบปิด (CropBookConfig.IsEnabled = false) = ไม่โหลด ไม่บันทึก ไม่ตั้งโบนัส ทุกฟังก์ชันไม่ทำอะไร
-- ทดสอบใน Studio ไม่ให้แตะสมุดจริง: workspace Attribute DevCropBookKeyOverride = "<คีย์ปลอม>" (ใช้เฉพาะ Studio)

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("CropBookConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local DataLoadRetry = require(ServerScriptService:WaitForChild("DataLoadRetry"))
local CheatWatch = require(ServerScriptService:WaitForChild("CheatWatch"))
local GachaTickets = require(ServerScriptService:WaitForChild("GachaTickets"))

-- PlantingSystem require โมดูลนี้ตอนเริ่ม: ห้ามรอของที่สคริปต์อื่นสร้าง (ค้าง = ปลูกผักทั้งเกมพัง) ไม่มีก็สร้างเองแบบสคริปต์อื่น
local remoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not remoteEvents then
	remoteEvents = Instance.new("Folder")
	remoteEvents.Name = "RemoteEvents"
	remoteEvents.Parent = ReplicatedStorage
end
local harvestNotify = remoteEvents:FindFirstChild("HarvestNotify")
if not harvestNotify then
	harvestNotify = Instance.new("RemoteEvent")
	harvestNotify.Name = "HarvestNotify"
	harvestNotify.Parent = remoteEvents
end
local request = remoteEvents:FindFirstChild("CropBookRequest")
if not request then
	request = Instance.new("RemoteFunction")
	request.Name = "CropBookRequest"
	request.Parent = remoteEvents
end
-- เซิร์ฟบอกหน้าจอว่าสมุดเปลี่ยน (พืชใหม่/ขึ้นขั้น) หน้าจอขึ้นจุดแดงและโหลดใหม่ตอนเปิดอยู่
local changed = remoteEvents:FindFirstChild("CropBookChanged")
if not changed then
	changed = Instance.new("RemoteEvent")
	changed.Name = "CropBookChanged"
	changed.Parent = remoteEvents
end

local store = DataStoreService:GetDataStore("CropBook_v1")
local SAVE_EVERY = 60

local CropBook = {}
local states = {} -- [player] = { data, loaded, dirty, lastSave, queue, key, busy }

local function keyOf(player)
	if RunService:IsStudio() then
		local override = workspace:GetAttribute("DevCropBookKeyOverride")
		if type(override) == "string" and override ~= "" and player.UserId > 0 then return override end -- UserId ติดลบ = ผู้เล่นปลอม Studio ใช้คีย์ตัวเอง (2026-11-17)
	end
	return tostring(player.UserId)
end

local function normalize(d)
	if type(d) ~= "table" then d = {} end
	d.crops = type(d.crops) == "table" and d.crops or {}
	d.sets = type(d.sets) == "table" and d.sets or {}
	if type(d.title) ~= "string" then d.title = nil end
	if type(d.aura) ~= "string" then d.aura = nil end
	d.extra = type(d.extra) == "table" and d.extra or {} -- ฉายาจากระบบอื่น (CropBook.GrantTitle) { [key] = { th, en } }
	return d
end

local function save(player, st)
	st.lastSave = os.clock()
	local snapshot = st.data
	local ok, err = pcall(function()
		store:UpdateAsync(st.key, function(old)
			old = normalize(old)
			for id, rec in pairs(snapshot.crops) do
				local o = old.crops[id]
				if not o then
					o = { n = rec.n, best = rec.best, s5 = rec.s5, t = rec.t, c = rec.c }
					old.crops[id] = o
				else
					o.n = math.max(o.n or 0, rec.n or 0)
					o.best = math.max(o.best or 0, rec.best or 0)
					o.s5 = math.max(o.s5 or 0, rec.s5 or 0)
					o.t = math.min(o.t or rec.t, rec.t or o.t)
					o.c = math.max(o.c or 0, rec.c or 0)
				end
				if type(rec.m) == "table" then
					o.m = type(o.m) == "table" and o.m or {}
					for mid, cnt in pairs(rec.m) do o.m[mid] = math.max(o.m[mid] or 0, cnt) end
				end
			end
			for id in pairs(snapshot.sets) do old.sets[id] = true end
			old.extra = type(old.extra) == "table" and old.extra or {}
			for k, v in pairs(snapshot.extra or {}) do old.extra[k] = v end
			old.title = snapshot.title
			old.aura = snapshot.aura
			return old
		end)
	end)
	if ok then st.dirty = false else warn("CropBook: เซฟไม่สำเร็จสำหรับ " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

-- พืชปกติ (ไม่ใช่กิจกรรม) ทุกชนิดผ่านเงื่อนไขชุดสะสมนี้หรือยัง คืน ผ่าน, จำนวนที่ผ่าน, ทั้งหมด
local function setProgress(d, set)
	local have, total = 0, 0
	for _, c in ipairs(Config.Crops) do
		if not c.Event then
			total += 1
			local rec = d.crops[c.id]
			local pass
			if set.s5 then
				pass = rec ~= nil and (rec.best or 0) >= 5
			else
				pass = rec ~= nil and Config.TierOf(rec.n) >= set.tier
			end
			if pass then have += 1 end
		end
	end
	return have >= total, have, total
end

-- ฉายาที่ใช้ได้ตอนนี้ { [key] = { th, en } } key = "crop:<id>" (ขั้นเพชร) / "set:<id>" (รับรางวัลชุดแล้ว)
local function availableTitles(d)
	local out = {}
	for _, c in ipairs(Config.Crops) do
		local rec = d.crops[c.id]
		local tier = rec and Config.TierOf(rec.n) or 0
		for i = 1, tier do
			if Config.Tiers[i].title then
				out["crop:" .. c.id] = { th = Config.CropTitle(c.id, "th"), en = Config.CropTitle(c.id, "en") }
			end
		end
	end
	for _, set in ipairs(Config.Sets) do
		if set.titleTh and d.sets[set.id] then out["set:" .. set.id] = { th = set.titleTh, en = set.titleEn } end
	end
	for key, t in pairs(d.extra or {}) do
		if type(t) == "table" and type(t.th) == "string" then out[key] = { th = t.th, en = t.en or t.th } end
	end
	return out
end

-- ออร่าที่ใช้ได้ตอนนี้ (รับรางวัลชุดที่มีออร่าแล้ว) { [auraId] = { th, en } }
local function availableAuras(d)
	local out = {}
	for _, set in ipairs(Config.Sets) do
		local a = set.aura and Config.Auras[set.aura]
		if a and d.sets[set.id] then out[set.aura] = { th = a.th, en = a.en } end
	end
	return out
end

local function publishTitle(player, d)
	if not player.Parent then return end
	local titles = availableTitles(d)
	local t = d.title and titles[d.title]
	player:SetAttribute("CropTitle", t and t.th or nil)
	player:SetAttribute("CropTitleEn", t and t.en or nil)
	player:SetAttribute("CropAura", (d.aura and availableAuras(d)[d.aura]) and d.aura or nil)
end

-- ตั้ง Attribute โบนัสของพืชชนิดนั้น (ไม่มีโบนัส = ลบ Attribute)
local function publishBonus(player, d, cropId)
	if not player.Parent then return end
	local rec = d.crops[cropId]
	local sell, grow, star = Config.BonusAt(rec and Config.TierOf(rec.n) or 0)
	player:SetAttribute(Config.AttrSell(cropId), sell > 0 and sell or nil)
	player:SetAttribute(Config.AttrGrow(cropId), grow > 0 and grow or nil)
	player:SetAttribute(Config.AttrStar(cropId), star > 0 and star or nil)
end

-- จำนวนรางวัลที่รอกดรับ (หน้าจอใช้ขึ้นจุดแดง Attribute CropBookClaimable)
local function claimableCount(d)
	local count = 0
	for _, c in ipairs(Config.Crops) do
		local rec = d.crops[c.id]
		if rec then count += math.max(0, Config.TierOf(rec.n) - (rec.c or 0)) end
	end
	for _, set in ipairs(Config.Sets) do
		if not d.sets[set.id] and setProgress(d, set) then count += 1 end
	end
	return count
end

local function publishAll(player, st)
	if not player.Parent then return end
	for _, c in ipairs(Config.Crops) do publishBonus(player, st.data, c.id) end
	publishTitle(player, st.data)
	player:SetAttribute("CropBookClaimable", claimableCount(st.data))
end

local function cropName(cropId, lang)
	local c = Config.ById[cropId]
	return c and (c.icon .. " " .. Localization.Pick(lang, c.th, c.en)) or cropId
end

local function apply(player, st, cropId, star, amount, mutation)
	local d = st.data
	local rec = d.crops[cropId]
	local before = rec and Config.TierOf(rec.n) or 0
	if not rec then
		rec = { n = 0, best = 0, s5 = 0, t = os.time(), c = 0 }
		d.crops[cropId] = rec
	end
	rec.n = (rec.n or 0) + amount
	rec.best = math.max(rec.best or 0, star)
	if star >= 5 then rec.s5 = (rec.s5 or 0) + amount end
	if type(mutation) == "string" then
		rec.m = type(rec.m) == "table" and rec.m or {}
		local firstTime = rec.m[mutation] == nil
		rec.m[mutation] = (rec.m[mutation] or 0) + amount
		if firstTime then changed:FireClient(player) end -- การ์ดขึ้นไอคอนกลายพันธุ์ใหม่
	end
	st.dirty = true
	local after = Config.TierOf(rec.n)
	if after > before then
		publishBonus(player, d, cropId)
		publishTitle(player, d)
		player:SetAttribute("CropBookClaimable", claimableCount(d))
		local tier = Config.Tiers[after]
		local lang = Localization.GetLanguage(player)
		harvestNotify:FireClient(player, nil, nil, nil, Localization.Pick(lang,
			string.format("🌱 สมุดพืช: %s ถึงขั้น %s %s! เปิดสมุดพืชในเมนู ☰ เพื่อรับรางวัล", cropName(cropId, lang), tier.icon, tier.th),
			string.format("🌱 Crop Book: %s reached %s %s! Open the Crop Book in the ☰ menu to claim", cropName(cropId, lang), tier.icon, tier.en)))
		changed:FireClient(player)
		task.spawn(save, player, st)
	elseif star >= 5 and (rec.best or 0) == 5 and (rec.s5 or 0) == amount then
		-- ★5 ครั้งแรกของพืชชนิดนี้ อาจทำให้ชุด ★5 ครบ
		player:SetAttribute("CropBookClaimable", claimableCount(d))
		changed:FireClient(player)
	end
end

-- ให้ฉายาจากระบบอื่น (เช่น กระดานออเดอร์ส่งครบ 7 วัน 2026-10-31) เก็บในสมุดพืช เลือกในแท็บฉายา เซฟทันที
-- สมุดยังโหลดไม่เสร็จ = error (คนเรียก pcall แล้วลองใหม่ครั้งหน้า)
function CropBook.GrantTitle(player, key, th, en)
	local st = states[player]
	assert(st and st.loaded, "CropBook not loaded")
	if st.data.extra[key] then return end
	st.data.extra[key] = { th = th, en = en }
	st.dirty = true
	task.spawn(save, player, st)
	publishTitle(player, st.data)
	changed:FireClient(player)
end

-- บันทึกผลผลิตที่เก็บได้ (amount ชิ้น ดาว star กลายพันธุ์ mutation/nil) เรียกจาก PlantingSystem.doHarvest
function CropBook.Record(player, cropId, star, amount, mutation)
	if not Config.IsEnabled() or not Config.ById[cropId] then return end
	amount = math.floor(tonumber(amount) or 0)
	star = math.clamp(math.floor(tonumber(star) or 1), 1, 5)
	if amount <= 0 then return end
	local st = states[player]
	if not st then return end
	if not st.loaded then
		table.insert(st.queue, { cropId, star, amount, mutation })
		return
	end
	apply(player, st, cropId, star, amount, mutation)
end

-- ============ รับรางวัล ============
local function waitCoinsLoaded(player)
	local waited = 0
	while player.Parent and not player:GetAttribute("CoinsLoaded") and waited < 30 do
		task.wait(1)
		waited += 1
	end
	return player.Parent ~= nil and player:GetAttribute("CoinsLoaded") == true
end

-- ให้รางวัล 1 ก้อน (ตั๋วก่อน เพราะเซฟไม่ได้ได้ ถ้าไม่ได้ = ไม่นับว่ารับ) คืน true เมื่อสำเร็จ
local function grantReward(player, reward)
	if (reward.coins or 0) > 0 and not waitCoinsLoaded(player) then return false end
	if (reward.tickets or 0) > 0 then
		if not GachaTickets.Add(player, Config.TICKET_TYPE, reward.tickets) then return false end
	end
	if (reward.coins or 0) > 0 then
		local ls = player:FindFirstChild("leaderstats")
		local coins = ls and ls:FindFirstChild("เหรียญ")
		if not coins then return false end
		CheatWatch.AllowCoinGain(player, reward.coins)
		coins.Value += reward.coins
	end
	return true
end

local function rewardText(reward, lang)
	local parts = {}
	if (reward.coins or 0) > 0 then table.insert(parts, "💰 " .. reward.coins) end
	if (reward.tickets or 0) > 0 then table.insert(parts, Localization.Pick(lang, "🎟️ ตั๋ว Premium ", "🎟️ Premium ticket ") .. reward.tickets) end
	return table.concat(parts, " + ")
end

-- รับรางวัลขั้นถัดไปของพืชชนิดนั้น (ทีละขั้น)
local function claimCrop(player, st, cropId)
	local rec = st.data.crops[cropId]
	if not rec then return { ok = false } end
	local nextTier = (rec.c or 0) + 1
	if nextTier > Config.TierOf(rec.n) then return { ok = false } end
	local tier = Config.Tiers[nextTier]
	if not grantReward(player, tier) then
		return { ok = false, message = Localization.Pick(Localization.GetLanguage(player), "รับรางวัลไม่สำเร็จ ลองใหม่อีกครั้ง", "Could not claim, please try again") }
	end
	rec.c = nextTier
	st.dirty = true
	save(player, st)
	print(string.format("🌱 CropBook: %s รับรางวัล %s ขั้น %s (%s)", player.Name, cropId, tier.id, rewardText(tier, "th")))
	return { ok = true, message = rewardText(tier, Localization.GetLanguage(player)) }
end

local function claimSet(player, st, setId)
	local set
	for _, s in ipairs(Config.Sets) do if s.id == setId then set = s end end
	if not set or st.data.sets[setId] or not setProgress(st.data, set) then return { ok = false } end
	if not grantReward(player, set) then
		return { ok = false, message = Localization.Pick(Localization.GetLanguage(player), "รับรางวัลไม่สำเร็จ ลองใหม่อีกครั้ง", "Could not claim, please try again") }
	end
	st.data.sets[setId] = true
	if set.aura then st.data.aura = set.aura end -- ได้ออร่าใหม่ = ใส่ให้เลย (เปลี่ยน/ถอดได้ในแท็บฉายา)
	st.dirty = true
	save(player, st)
	publishTitle(player, st.data)
	print(string.format("🌱 CropBook: %s รับรางวัลชุด %s", player.Name, setId))
	local lang = Localization.GetLanguage(player)
	local text = rewardText(set, lang)
	if set.titleTh then
		text = (text ~= "" and (text .. " + ") or "") .. Localization.Pick(lang, "ฉายา ", "Title ") .. Localization.Pick(lang, set.titleTh, set.titleEn)
	end
	local aura = set.aura and Config.Auras[set.aura]
	if aura then
		text = (text ~= "" and (text .. " + ") or "") .. Localization.Pick(lang, aura.th, aura.en)
	end
	return { ok = true, message = text }
end

local function infoFor(player, st)
	local crops = {}
	for id, rec in pairs(st.data.crops) do
		crops[id] = { n = rec.n or 0, best = rec.best or 0, s5 = rec.s5 or 0, c = rec.c or 0, m = type(rec.m) == "table" and rec.m or nil }
	end
	local sets = {}
	for _, set in ipairs(Config.Sets) do
		local done, have, total = setProgress(st.data, set)
		sets[set.id] = { done = done, have = have, total = total, claimed = st.data.sets[set.id] == true }
	end
	local titles = {}
	for key, t in pairs(availableTitles(st.data)) do titles[key] = t end
	return { ok = true, crops = crops, sets = sets, titles = titles, title = st.data.title, auras = availableAuras(st.data), aura = st.data.aura }
end

request.OnServerInvoke = function(player, action, arg)
	if not Config.IsEnabled() then return { ok = false } end
	local st = states[player]
	if not (st and st.loaded) then
		return { ok = false, message = Localization.Pick(Localization.GetLanguage(player), "ยังโหลดสมุดไม่เสร็จ ลองใหม่อีกครั้ง", "Book not loaded yet, try again") }
	end
	if action == "info" then return infoFor(player, st) end
	if st.busy then return { ok = false } end
	st.busy = true
	local ok, result = pcall(function()
		if action == "claim" and type(arg) == "string" then
			return claimCrop(player, st, arg)
		elseif action == "claimSet" and type(arg) == "string" then
			return claimSet(player, st, arg)
		elseif action == "title" and (arg == nil or type(arg) == "string") then
			if arg ~= nil and not availableTitles(st.data)[arg] then return { ok = false } end
			st.data.title = arg
			st.dirty = true
			publishTitle(player, st.data)
			return { ok = true }
		elseif action == "aura" and (arg == nil or type(arg) == "string") then
			if arg ~= nil and not availableAuras(st.data)[arg] then return { ok = false } end
			st.data.aura = arg
			st.dirty = true
			publishTitle(player, st.data)
			return { ok = true }
		end
		return { ok = false }
	end)
	st.busy = nil
	if not ok then warn("CropBook: " .. tostring(result)) return { ok = false } end
	if result.ok then
		player:SetAttribute("CropBookClaimable", claimableCount(st.data))
		result.info = infoFor(player, st)
	end
	return result
end

local function onPlayerAdded(player)
	if not Config.IsEnabled() then return end
	local st = { data = normalize(nil), loaded = false, dirty = false, lastSave = os.clock(), queue = {}, key = keyOf(player) }
	states[player] = st
	local ok, data = DataLoadRetry.Load(player, "CropBook", DataLoadRetry.Get(store, st.key), function() return states[player] == st end)
	if not ok then return end
	st.data = normalize(data)
	st.loaded = true
	for _, q in ipairs(st.queue) do apply(player, st, q[1], q[2], q[3], q[4]) end
	st.queue = {}
	publishAll(player, st)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, player) end

local pendingSaves = 0

Players.PlayerRemoving:Connect(function(player)
	local st = states[player]
	states[player] = nil
	if st and st.loaded and st.dirty then
		pendingSaves += 1
		DataLoadRetry.BeginLeaveSave(player.UserId)
		for attempt = 1, 3 do
			local ok, saved = pcall(save, player, st)
			if ok and saved then break end
			if attempt < 3 then task.wait(2 * attempt) end
		end
		DataLoadRetry.EndLeaveSave(player.UserId)
		pendingSaves -= 1
	end
end)

game:BindToClose(function()
	for player, st in pairs(states) do
		if st.loaded and st.dirty then
			pendingSaves += 1
			task.spawn(function()
				pcall(save, player, st)
				pendingSaves -= 1
			end)
		end
	end
	task.wait(0.5)
	local deadline = os.clock() + 20
	while pendingSaves > 0 and os.clock() < deadline do task.wait(0.2) end
end)

task.spawn(function()
	while true do
		task.wait(10)
		for player, st in pairs(states) do
			if st.loaded and st.dirty and os.clock() - st.lastSave >= SAVE_EVERY then task.spawn(save, player, st) end
		end
	end
end)

return CropBook
