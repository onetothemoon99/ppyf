-- Backup of ServerScriptService.GachaTickets (Studio place 102328261836626) before removing Premium tickets, 2026-12-08.
-- Restore: paste everything below this header block into ServerScriptService.GachaTickets.Source in Studio.
-- GachaTickets: ตั๋วสุ่มสัตว์เลี้ยงของผู้เล่นแต่ละคน แยก 2 แบบ (Normal = ซื้อด้วยเหรียญ, Premium = ซื้อด้วย Robux)
-- เก็บถาวรใน DataStore "GachaTickets_v1" ทุกการเปลี่ยนแปลงเขียนทันทีด้วย UpdateAsync (บวก/ลบจากค่าที่เซฟไว้จริง)
-- ตั๋วที่ได้จากการจ่าย Robux จำเลขใบเสร็จไว้ในข้อมูลเดียวกัน ใบเสร็จเดิมมาซ้ำก็ไม่ได้ตั๋วเบิ้ล
-- จำนวนตั๋วตั้งเป็น Attribute "GachaTickets_<แบบ>" บนตัวผู้เล่น (หน้าจอตู้สุ่มอ่านไปแสดง)
-- ตัวนับการันตี (pity) เก็บในข้อมูลเดียวกัน แยกตามแบบตั๋ว: จำนวนครั้งที่สุ่มแล้วยังไม่ได้ระดับนั้น
-- หักตั๋ว + สุ่ม + เดินตัวนับ เขียนในครั้งเดียว (SpendAndRoll) ตั๋วกับตัวนับไม่มีทางคลาดกัน

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GachaConfig = require(ReplicatedStorage:WaitForChild("GachaConfig"))

local GachaTickets = {}

local store = DataStoreService:GetDataStore("GachaTickets_v1")
local MAX_RECEIPTS = 50 -- จำเลขใบเสร็จล่าสุดไว้เท่านี้ (พอสำหรับกันใบเสร็จที่ Roblox ส่งซ้ำ)

local loaded = {} -- [player] = true เมื่อโหลดจำนวนตั๋วสำเร็จ
local pityCache = {} -- [player] = { [typeId] = { Rare, Legendary, Secret } } ค่าล่าสุดที่เซฟแล้ว

local PITY_KEYS = { "Rare", "Legendary", "Secret" }

local function keyOf(player)
	return tostring(player.UserId)
end

local function isType(typeId)
	return type(typeId) == "string" and GachaConfig.TicketTypes[typeId] ~= nil
end

-- data = { counts = { Normal = n, Premium = n }, receipts = {...} }
-- (ข้อมูลรุ่นแรกเก็บเป็น tickets = n ตัวเดียว ได้มาจากการซื้อด้วย Robux เท่านั้น จึงย้ายเป็น Premium)
local function normalize(data)
	if type(data) ~= "table" then data = {} end
	data.counts = type(data.counts) == "table" and data.counts or {}
	if data.tickets then
		data.counts.Premium = (tonumber(data.counts.Premium) or 0) + (tonumber(data.tickets) or 0)
		data.tickets = nil
	end
	for typeId in pairs(GachaConfig.TicketTypes) do
		data.counts[typeId] = math.max(0, math.floor(tonumber(data.counts[typeId]) or 0))
	end
	data.receipts = type(data.receipts) == "table" and data.receipts or {}
	data.pity = type(data.pity) == "table" and data.pity or {}
	for typeId in pairs(GachaConfig.TicketTypes) do
		local p = type(data.pity[typeId]) == "table" and data.pity[typeId] or {}
		for _, key in ipairs(PITY_KEYS) do
			p[key] = math.max(0, math.floor(tonumber(p[key]) or 0))
		end
		data.pity[typeId] = p
	end
	return data
end

local function copyPity(p)
	local c = {}
	for _, key in ipairs(PITY_KEYS) do c[key] = p and p[key] or 0 end
	return c
end

local function publish(player, counts, pity)
	if pity then pityCache[player] = pity end
	if not (player and player.Parent) then return end
	for typeId in pairs(GachaConfig.TicketTypes) do
		player:SetAttribute("GachaTickets_" .. typeId, counts[typeId] or 0)
	end
end

-- ลองจนได้ (เดิมลองครั้งเดียว พัง = ตั๋วขึ้น 0 ทั้งรอบตอน DataStore throttle) 2026-10-09 · GachaService เรียกจากเธรดของผู้เล่น (yield ได้)
local DataLoadRetry = require(game:GetService("ServerScriptService"):WaitForChild("DataLoadRetry"))
function GachaTickets.Load(player)
	local ok, data = DataLoadRetry.Load(player, "GachaTickets", DataLoadRetry.Get(store, keyOf(player)))
	if not ok then return nil end
	loaded[player] = true
	data = normalize(data)
	publish(player, data.counts, data.pity)
	return data.counts
end

function GachaTickets.IsLoaded(player)
	return loaded[player] == true
end

function GachaTickets.Get(player, typeId)
	return player:GetAttribute("GachaTickets_" .. typeId) or 0
end

-- เพิ่มตั๋ว receiptId = เลขใบเสร็จ (มีเฉพาะตอนจ่าย Robux)
-- คืนค่าจำนวนตั๋วแบบนั้นหลังเพิ่ม (เซฟสำเร็จแล้ว) หรือ nil ถ้าเซฟไม่ได้ (ผู้เรียกต้องถือว่ายังไม่ได้ตั๋ว)
function GachaTickets.Add(player, typeId, amount, receiptId)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 or not isType(typeId) then return nil end
	local counts, pity
	local ok, err = pcall(function()
		store:UpdateAsync(keyOf(player), function(old)
			local data = normalize(old)
			pity = data.pity
			if receiptId and table.find(data.receipts, receiptId) then
				counts = data.counts -- ใบเสร็จนี้ให้ตั๋วไปแล้ว ไม่เพิ่มซ้ำ
				return nil
			end
			data.counts[typeId] += amount
			if receiptId then
				table.insert(data.receipts, receiptId)
				while #data.receipts > MAX_RECEIPTS do table.remove(data.receipts, 1) end
			end
			counts = data.counts
			return data
		end)
	end)
	if not ok or not counts then
		warn("GachaTickets: เพิ่มตั๋วให้ " .. player.Name .. " ไม่สำเร็จ: " .. tostring(err))
		return nil
	end
	loaded[player] = true -- ได้ค่าจริงจาก DataStore แล้ว
	publish(player, counts, pity)
	return counts[typeId]
end

-- ใช้ตั๋ว หักจากค่าที่เซฟไว้จริง คืนค่า สำเร็จ(true/false), จำนวนที่เหลือ
-- ตั๋วไม่พอหรือเซฟไม่ได้ = false (ไม่มีอะไรถูกหัก) ต้องสุ่มให้เฉพาะตอนได้ true
function GachaTickets.Spend(player, typeId, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 or not isType(typeId) then return false, 0 end
	local spent, counts, pity = false, nil, nil
	local ok, err = pcall(function()
		store:UpdateAsync(keyOf(player), function(old)
			local data = normalize(old)
			counts, pity = data.counts, data.pity
			if data.counts[typeId] < amount then
				spent = false
				return nil
			end
			data.counts[typeId] -= amount
			spent = true
			return data
		end)
	end)
	if not ok then
		warn("GachaTickets: หักตั๋ว " .. player.Name .. " ไม่สำเร็จ: " .. tostring(err))
		return false, GachaTickets.Get(player, typeId)
	end
	if counts then publish(player, counts, pity) end
	return spent, counts and counts[typeId] or 0
end

-- ตัวนับการันตีล่าสุด (สำเนา แก้ได้ไม่กระทบของจริง)
function GachaTickets.GetPity(player, typeId)
	local all = pityCache[player]
	return copyPity(all and all[typeId])
end

-- หักตั๋ว + สุ่ม + เดินตัวนับการันตี ในการเขียนครั้งเดียว
-- rollFn(pity) สุ่มให้ครบ แก้ค่าใน pity (สำเนา) เอง แล้วคืนผลลัพธ์
-- DataStore อาจเรียก rollFn ซ้ำถ้าต้องลองเขียนใหม่ ผลที่คืนออกไปคือของรอบที่เซฟจริงเสมอ
-- คืนค่า: สำเร็จ, ผลสุ่ม, ตั๋วที่เหลือ, ตัวนับก่อนสุ่ม (ไว้คืนถ้าให้สัตว์ไม่สำเร็จ), ตัวนับหลังสุ่ม
function GachaTickets.SpendAndRoll(player, typeId, amount, rollFn)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 or not isType(typeId) then return false, nil, 0 end
	local spent, counts, allPity, results, before, after = false, nil, nil, nil, nil, nil
	-- ลองใหม่เองสูงสุด ROLL_TRIES ครั้ง (2026-11-18: DataStore ตอบ InternalServerError ชั่วคราว ผู้เล่นกดสุ่มไม่ได้)
	-- กันหักซ้ำ: ทุกคำขอมี rollId เก็บพร้อมผลใน data.lastRoll ถ้ารอบก่อนเซฟติดแต่ตอบ error รอบใหม่เจอ id เดิม = ใช้ผลเดิม ไม่หักตั๋วอีก
	local rollId = game:GetService("HttpService"):GenerateGUID(false)
	local ROLL_TRIES = 3
	local ok, err
	for attempt = 1, ROLL_TRIES do
		ok, err = pcall(function()
			store:UpdateAsync(keyOf(player), function(old)
				local data = normalize(old)
				counts, allPity = data.counts, data.pity
				local last = data.lastRoll
				if type(last) == "table" and last.id == rollId then -- รอบก่อนเซฟไปแล้ว
					results, before, after = last.results, last.before, last.after
					spent = true
					return nil
				end
				if data.counts[typeId] < amount then
					spent = false
					return nil
				end
				before = copyPity(data.pity[typeId])
				local working = copyPity(before)
				results = rollFn(working)
				data.pity[typeId] = working
				after = working
				data.counts[typeId] -= amount
				data.lastRoll = { id = rollId, results = results, before = before, after = copyPity(working) }
				spent = true
				return data
			end)
		end)
		if ok then break end
		warn(string.format("GachaTickets: หักตั๋ว/สุ่ม %s ครั้งที่ %d/%d ไม่สำเร็จ: %s", player.Name, attempt, ROLL_TRIES, tostring(err)))
		spent = false
		if attempt < ROLL_TRIES then task.wait(attempt) end -- รอ 1 แล้ว 2 วิ
	end
	if not ok then
		warn("GachaTickets: หักตั๋ว/สุ่ม " .. player.Name .. " ไม่สำเร็จ: " .. tostring(err))
		-- ตัวที่ 6 = ข้อความ error (2026-11-18): ผู้เรียกแยกได้ว่า "เซฟ/สุ่มพัง" ไม่ใช่ "ตั๋วไม่พอ" (เดิมขึ้น "ตั๋วไม่พอ (มี 40 ใบ)" ทั้งที่มีตั๋ว)
		return false, nil, GachaTickets.Get(player, typeId), nil, nil, tostring(err)
	end
	if counts then publish(player, counts, allPity) end
	if not spent then return false, nil, counts and counts[typeId] or 0 end
	return true, results, counts[typeId], before, copyPity(after)
end

-- คืนตั๋ว + ย้อนตัวนับการันตีกลับเป็นก่อนสุ่ม (ใช้ตอนให้สัตว์ไม่สำเร็จหลัง SpendAndRoll)
function GachaTickets.Refund(player, typeId, amount, pityBefore)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 or not isType(typeId) then return nil end
	local counts, pity
	local ok, err = pcall(function()
		store:UpdateAsync(keyOf(player), function(old)
			local data = normalize(old)
			data.counts[typeId] += amount
			if pityBefore then data.pity[typeId] = copyPity(pityBefore) end
			counts, pity = data.counts, data.pity
			return data
		end)
	end)
	if not ok or not counts then
		warn("GachaTickets: คืนตั๋ว " .. player.Name .. " ไม่สำเร็จ: " .. tostring(err))
		return nil
	end
	publish(player, counts, pity)
	return counts[typeId]
end

function GachaTickets.Unload(player)
	loaded[player] = nil
	pityCache[player] = nil
end

return GachaTickets
