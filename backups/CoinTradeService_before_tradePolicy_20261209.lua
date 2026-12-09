-- BACKUP of game.ServerScriptService.CoinTradeService (Script) before the PaidItemTradingAllowed check for coin trades, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- CoinTradeService: เทรด (โอน) เหรียญให้ผู้เล่นคนอื่นในเซิร์ฟเวอร์เดียวกัน เปิดจากเมนูคลิกที่ตัวเพื่อน (PlayerClickMenu -> CoinTradeGui)
-- กติกาดู ReplicatedStorage.CoinTradeConfig: ส่งได้ไม่เกินวันละ DAILY_LIMIT (ไม่รวมภาษี) ผู้ส่งจ่ายภาษีเพิ่ม TAX_PERCENT
-- ยอดที่ส่งในวันนั้นเก็บใน DataStore CoinTradeDaily_v1 (ออก-เข้าใหม่/ย้ายเซิร์ฟก็ยังนับ) + บันทึก 50 รายการล่าสุดของวันไว้ตรวจย้อนหลัง
-- ลำดับ: เช็กเงิน -> จองโควต้าด้วย UpdateAsync (เกินก็ไม่เขียน) -> เช็กซ้ำหลังรอ -> ย้ายเงิน -> สั่งเซฟเงินทั้งสองคนทันที
--   ถ้าย้ายเงินไม่ได้หลังจองแล้ว (เพื่อนออก/เงินไม่พอ) คืนโควต้าให้
-- ทดสอบใน Studio คนเดียว: Attribute DevTradeSelf = true บนผู้เล่น = เทรดให้ตัวเองได้ (เปิดเมนูตัวเองด้วย DevOpenPlayerMenu)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("CoinTradeConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local store = DataStoreService:GetDataStore("CoinTradeDaily_v1")

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local function getFunction(name)
	local r = remoteEvents:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteFunction")
		r.Name = name
		r.Parent = remoteEvents
	end
	return r
end
local tradeRemote = getFunction("CoinTrade") -- (targetUserId, amount) -> { ok, msg, sent, limit }
local infoRemote = getFunction("CoinTradeInfo") -- () -> { sent, limit, taxPercent, resetIn, unknown }
local harvestNotify = remoteEvents:WaitForChild("HarvestNotify")
local saveCoinsNow = ServerScriptService:WaitForChild("LeaderstatsSetup"):WaitForChild("SaveCoinsNow", 30)

local MIN_GAP = 1.5 -- วินาทีขั้นต่ำระหว่างการเทรดแต่ละครั้งของคนเดียวกัน
local busy = {} -- [player] = true ระหว่างทำรายการ
local lastTrade = {} -- [player] = os.clock()
local cache = {} -- [userId] = { day, sent }

local function coinsOf(p)
	local ls = p:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild("เหรียญ")
end

local function pick(p, th, en)
	return Localization.Pick(Localization.GetLanguage(p), th, en)
end

-- โควต้าต่อวันของผู้ส่ง (2026-10-13): สุลต่านเลเวล SULTAN_LEVEL ขึ้นไป = SULTAN_DAILY_LIMIT นอกนั้น = DAILY_LIMIT
-- เลเวลอ่านจาก leaderstats "เลเวล" หลังโหลดสำเร็จเท่านั้น (LevelDataLoaded) ยังไม่โหลด/ยังไม่รู้ว่าเป็นสุลต่าน = ใช้โควต้าปกติไปก่อน
local function limitOf(player)
	local ls = player:FindFirstChild("leaderstats")
	local levelValue = ls and ls:FindFirstChild("เลเวล")
	local level = (levelValue and player:GetAttribute("LevelDataLoaded") == true) and levelValue.Value or 0
	return Config.LimitFor(player:GetAttribute("IsSultan") == true, level)
end

-- ยอดที่ส่งไปแล้ววันนี้ (nil = อ่าน DataStore ไม่ได้)
local function readSent(userId)
	local day = Config.DayKey()
	local c = cache[userId]
	if c and c.day == day then return c.sent end
	local ok, data = pcall(function() return store:GetAsync(tostring(userId)) end)
	if not ok then return nil end
	local sent = (type(data) == "table" and data.day == day and tonumber(data.sent)) or 0
	cache[userId] = { day = day, sent = sent }
	return sent
end

-- จอง (amount > 0) / คืน (amount < 0) โควต้า: คืน true, ยอดใหม่ / false, ยอดเดิม (เกินโควต้า) / nil, error
local function changeSent(userId, amount, record, limit)
	limit = limit or Config.DAILY_LIMIT
	local day = Config.DayKey()
	local accepted, sentNow
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(userId), function(old)
			local sameDay = type(old) == "table" and old.day == day
			local sent = sameDay and tonumber(old.sent) or 0
			if amount > 0 and sent + amount > limit then
				accepted, sentNow = false, sent
				return nil -- ไม่เขียน
			end
			local log = sameDay and type(old.log) == "table" and old.log or {}
			if record then
				table.insert(log, record)
				while #log > 50 do table.remove(log, 1) end
			end
			accepted, sentNow = true, math.max(0, sent + amount)
			return { day = day, sent = sentNow, log = log }
		end)
	end)
	if not ok then return nil, err end
	cache[userId] = { day = day, sent = sentNow }
	return accepted, sentNow
end

infoRemote.OnServerInvoke = function(player)
	local sent = readSent(player.UserId)
	return {
		sent = sent or 0, unknown = sent == nil, limit = limitOf(player),
		taxPercent = Config.TAX_PERCENT, resetIn = Config.SecondsToReset(),
	}
end

tradeRemote.OnServerInvoke = function(sender, targetUserId, amount)
	local limit = limitOf(sender)
	local function fail(th, en, extra)
		local r = { ok = false, msg = pick(sender, th, en), limit = limit }
		if extra then for k, v in pairs(extra) do r[k] = v end end
		return r
	end
	if type(targetUserId) ~= "number" or type(amount) ~= "number" or amount ~= amount then
		return fail("ข้อมูลไม่ถูกต้อง", "Invalid request")
	end
	amount = math.floor(amount)
	if amount < Config.MIN_AMOUNT or amount > limit then
		return fail("จำนวนเหรียญไม่ถูกต้อง", "Invalid amount")
	end
	local receiver = Players:GetPlayerByUserId(targetUserId)
	if not receiver then
		return fail("เพื่อนออกจากเซิร์ฟเวอร์แล้ว", "That player has left the server")
	end
	if receiver == sender and not (RunService:IsStudio() and sender:GetAttribute("DevTradeSelf") == true) then
		return fail("เทรดให้ตัวเองไม่ได้", "You can't trade with yourself")
	end
	if busy[sender] or os.clock() - (lastTrade[sender] or 0) < MIN_GAP then
		return fail("รอสักครู่แล้วลองใหม่", "Please wait a moment and try again")
	end
	if sender:GetAttribute("CoinsLoaded") ~= true or receiver:GetAttribute("CoinsLoaded") ~= true then
		return fail("ข้อมูลเหรียญยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง", "Coins are still loading, try again soon")
	end
	local sc, rc = coinsOf(sender), coinsOf(receiver)
	if not (sc and rc) then
		return fail("ข้อมูลเหรียญยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง", "Coins are still loading, try again soon")
	end
	local tax = Config.Tax(amount)
	local total = amount + tax
	if sc.Value < total then
		return fail(("เหรียญไม่พอ (ต้องใช้ %s รวมภาษี)"):format(Config.Format(total)), ("Not enough coins (%s incl. tax)"):format(Config.Format(total)))
	end

	busy[sender] = true
	lastTrade[sender] = os.clock()
	local record = { t = os.time(), to = receiver.UserId, amount = amount, tax = tax }
	local accepted, sentNow = changeSent(sender.UserId, amount, record, limit)
	if accepted == nil then
		busy[sender] = nil
		warn("CoinTradeService: จองโควต้าไม่สำเร็จ " .. sender.Name .. ": " .. tostring(sentNow))
		return fail("ระบบบันทึกขัดข้อง ลองใหม่อีกครั้ง", "Couldn't save right now, try again")
	end
	if accepted == false then
		busy[sender] = nil
		local left = math.max(0, limit - sentNow)
		return fail(("เกินโควต้าวันนี้ เทรดได้อีก %s เหรียญ"):format(Config.Format(left)), ("Over today's limit. You can still send %s"):format(Config.Format(left)), { sent = sentNow })
	end

	-- ระหว่างรอ DataStore อาจมีอะไรเปลี่ยน: เช็กซ้ำก่อนย้ายเงินจริง
	if not (sender.Parent and receiver.Parent and sc.Parent and rc.Parent) or sc.Value < total then
		changeSent(sender.UserId, -amount, { t = os.time(), to = receiver.UserId, amount = -amount, refund = true })
		busy[sender] = nil
		return fail("เทรดไม่สำเร็จ (เพื่อนออกหรือเหรียญไม่พอแล้ว)", "Trade failed (player left or not enough coins)")
	end
	sender:SetAttribute("CoinSrc", "coin_trade")
	sc.Value -= total
	rc.Value += amount
	busy[sender] = nil
	if saveCoinsNow then
		saveCoinsNow:Fire(sender)
		if receiver ~= sender then saveCoinsNow:Fire(receiver) end
	end

	print(("💰 CoinTrade: %s (%d) -> %s (%d) %d เหรียญ ภาษี %d วันนี้ส่งแล้ว %d"):format(sender.Name, sender.UserId, receiver.Name, receiver.UserId, amount, tax, sentNow))
	if receiver ~= sender then
		harvestNotify:FireClient(receiver, nil, nil, nil, pick(receiver,
			("💰 %s เทรดเงินให้คุณ %s เหรียญ"):format(sender.DisplayName, Config.Format(amount)),
			("💰 %s sent you %s coins"):format(sender.DisplayName, Config.Format(amount))))
	end
	local msg = pick(sender,
		("💰 เทรดให้ %s %s เหรียญแล้ว (ภาษี %s)"):format(receiver.DisplayName, Config.Format(amount), Config.Format(tax)),
		("💰 Sent %s coins to %s (tax %s)"):format(Config.Format(amount), receiver.DisplayName, Config.Format(tax)))
	harvestNotify:FireClient(sender, nil, nil, nil, msg)
	return { ok = true, msg = msg, sent = sentNow, limit = limit, amount = amount, tax = tax }
end

Players.PlayerRemoving:Connect(function(p)
	busy[p] = nil
	lastTrade[p] = nil
	cache[p.UserId] = nil
end)
