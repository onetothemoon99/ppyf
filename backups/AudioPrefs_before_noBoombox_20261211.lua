-- BACKUP of game.ServerScriptService.AudioPrefs (Script) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: paste everything below this header into its Source
-- AudioPrefs: จำระดับเสียงเพลงและเอฟเฟกต์ของผู้เล่นข้ามรอบเล่น
-- DataStore AudioSettings_v1, คีย์ UserId, ค่า { music = 0..1, effects = 0..1, nature = 0..1, muteOtherBoomboxes = boolean }
-- nature = เสียงธรรมชาติ (นก แมลง น้ำ ฝน; SoundGroup NatureSounds) คนที่ยังไม่เคยตั้ง = ใช้ค่าเสียงเอฟเฟกต์ที่ตั้งไว้ (เดิมเสียงพวกนี้อยู่ในกลุ่มเอฟเฟกต์)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local store = DataStoreService:GetDataStore("AudioSettings_v1")
local DEFAULT_MUSIC = 0.25
local DEFAULT_EFFECTS = 0.4
local DEFAULT_MUTE_OTHER_BOOMBOXES = false
local SAVE_DELAY = 3
local MIN_GAP = 0.2

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local saveEvent = remoteEvents:FindFirstChild("AudioSettingsSave")
if not saveEvent then
	saveEvent = Instance.new("RemoteEvent")
	saveEvent.Name = "AudioSettingsSave"
	saveEvent.Parent = remoteEvents
end
local boomboxSaveEvent = remoteEvents:FindFirstChild("BoomboxSettingsSave")
if not boomboxSaveEvent then
	boomboxSaveEvent = Instance.new("RemoteEvent")
	boomboxSaveEvent.Name = "BoomboxSettingsSave"
	boomboxSaveEvent.Parent = remoteEvents
end

local natureSaveEvent = remoteEvents:FindFirstChild("NatureSettingsSave")
if not natureSaveEvent then
	natureSaveEvent = Instance.new("RemoteEvent")
	natureSaveEvent.Name = "NatureSettingsSave"
	natureSaveEvent.Parent = remoteEvents
end

local state = {} -- [player] = { music, effects, nature, pending, token, last }

local function validVolume(value)
	return type(value) == "number" and value == value and value >= 0 and value <= 1
end

local function key(player)
	return tostring(player.UserId)
end

local function sanitizeMutedUserIds(value, ownUserId)
	local clean = {}
	if type(value) ~= "table" then return clean end
	local count = 0
	for rawUserId, muted in pairs(value) do
		local userId = tonumber(rawUserId)
		if userId and userId > 0 and userId % 1 == 0 and userId ~= ownUserId and muted == true then
			clean[tostring(userId)] = true
			count += 1
			if count >= 100 then break end
		end
	end
	return clean
end

local function flush(player)
	local st = state[player]
	if not st or not st.pending then return end
	local pending = st.pending
	local ok, err = pcall(function()
		store:SetAsync(key(player), {
			music = pending.music,
			effects = pending.effects,
			nature = pending.nature,
			boomboxVolume = pending.boomboxVolume,
			muteOtherBoomboxes = pending.muteOtherBoomboxes,
			mutedBoomboxUserIds = pending.mutedBoomboxUserIds,
		})
	end)
	if ok then
		st.music = pending.music
		st.effects = pending.effects
		st.nature = pending.nature
		st.boomboxVolume = pending.boomboxVolume
		st.muteOtherBoomboxes = pending.muteOtherBoomboxes
		st.mutedBoomboxUserIds = pending.mutedBoomboxUserIds
		player:SetAttribute("MutedBoomboxUserIds", HttpService:JSONEncode(st.mutedBoomboxUserIds))
		if st.pending == pending then st.pending = nil end
	else
		warn("AudioPrefs: บันทึกไม่สำเร็จ " .. player.Name .. ": " .. tostring(err))
	end
end

local DataLoadRetry = require(game:GetService("ServerScriptService"):WaitForChild("DataLoadRetry"))
local function loadPlayer(player)
	local st = { music = DEFAULT_MUSIC, effects = DEFAULT_EFFECTS, boomboxVolume = 1, muteOtherBoomboxes = DEFAULT_MUTE_OTHER_BOOMBOXES, mutedBoomboxUserIds = {}, pending = nil, token = 0, last = 0 }
	state[player] = st

	for attempt = 1, 3 do
		DataLoadRetry.WaitReadBudget(player) -- รอโควต้าอ่าน กัน StandardReadGameServerThrottled (2026-10-20)
		local ok, data = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			if type(data) == "table" then
				if validVolume(data.music) then st.music = data.music end
				if validVolume(data.effects) then st.effects = data.effects end
				if validVolume(data.nature) then st.nature = data.nature end
				if validVolume(data.boomboxVolume) then st.boomboxVolume = data.boomboxVolume end
				if type(data.muteOtherBoomboxes) == "boolean" then st.muteOtherBoomboxes = data.muteOtherBoomboxes end
				st.mutedBoomboxUserIds = sanitizeMutedUserIds(data.mutedBoomboxUserIds, player.UserId)
			end
			break
		end
		warn("AudioPrefs: โหลดไม่สำเร็จ (ครั้งที่ " .. attempt .. ") " .. player.Name .. ": " .. tostring(data))
		if attempt < 3 then task.wait(2) end
	end

	if not player.Parent or state[player] ~= st then return end
	if st.nature == nil then st.nature = st.effects end -- ยังไม่เคยตั้งเสียงธรรมชาติ: ตามเสียงเอฟเฟกต์ (คนที่ปิดเอฟเฟกต์ไว้จะไม่ได้ยินนก/น้ำโผล่กลับมา)
	player:SetAttribute("SavedMusicVolume", st.music)
	player:SetAttribute("SavedEffectVolume", st.effects)
	player:SetAttribute("SavedNatureVolume", st.nature)
	player:SetAttribute("SavedBoomboxVolume", st.boomboxVolume)
	player:SetAttribute("MuteOtherBoomboxes", st.muteOtherBoomboxes)
	player:SetAttribute("MutedBoomboxUserIds", HttpService:JSONEncode(st.mutedBoomboxUserIds))
	player:SetAttribute("AudioSettingsLoaded", true)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(loadPlayer, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(loadPlayer, player)
end

saveEvent.OnServerEvent:Connect(function(player, music, effects, muteOtherBoomboxes, mutedBoomboxUserIds)
	local st = state[player]
	if not st or not validVolume(music) or not validVolume(effects) then return end
	if muteOtherBoomboxes == nil then muteOtherBoomboxes = st.muteOtherBoomboxes end
	if type(muteOtherBoomboxes) ~= "boolean" then return end
	if mutedBoomboxUserIds == nil then mutedBoomboxUserIds = st.mutedBoomboxUserIds end
	if type(mutedBoomboxUserIds) ~= "table" then return end
	mutedBoomboxUserIds = sanitizeMutedUserIds(mutedBoomboxUserIds, player.UserId)
	local now = os.clock()
	if now - st.last < MIN_GAP then return end
	st.last = now
	st.pending = { music = music, effects = effects, nature = st.nature, boomboxVolume = st.boomboxVolume, muteOtherBoomboxes = muteOtherBoomboxes, mutedBoomboxUserIds = mutedBoomboxUserIds }
	st.token += 1
	local myToken = st.token
	task.delay(SAVE_DELAY, function()
		if state[player] == st and st.token == myToken then flush(player) end
	end)
end)

boomboxSaveEvent.OnServerEvent:Connect(function(player, volume)
	local st = state[player]
	if not st or not validVolume(volume) then return end
	local now = os.clock()
	if now - st.last < MIN_GAP then return end
	st.last = now
	st.boomboxVolume = volume
	player:SetAttribute("SavedBoomboxVolume", st.boomboxVolume)
	-- 2026-10-08 ต่อจากค่าที่รอบันทึกอยู่ (เดิมใช้ st.music/st.effects ที่ยังเป็นค่าเก่า ปรับเพลงแล้วปรับ Music Box ภายใน 3 วิ = ค่าเพลงใหม่หาย)
	local base = st.pending or st
	st.pending = { music = base.music, effects = base.effects, nature = st.nature, boomboxVolume = st.boomboxVolume, muteOtherBoomboxes = base.muteOtherBoomboxes, mutedBoomboxUserIds = base.mutedBoomboxUserIds }
	st.token += 1
	local myToken = st.token
	task.delay(SAVE_DELAY, function()
		if state[player] == st and st.token == myToken then flush(player) end
	end)
end)

-- เสียงธรรมชาติ (แถบแยกในหน้าเพลงและเสียง) บันทึกแบบเดียวกับความดัง Music Box
natureSaveEvent.OnServerEvent:Connect(function(player, volume)
	local st = state[player]
	if not st or st.nature == nil or not validVolume(volume) then return end -- nature = nil คือยังโหลดค่าเดิมไม่เสร็จ ยังไม่รับค่าใหม่
	local now = os.clock()
	if now - st.last < MIN_GAP then return end
	st.last = now
	st.nature = volume
	player:SetAttribute("SavedNatureVolume", st.nature)
	local base = st.pending or st
	st.pending = { music = base.music, effects = base.effects, nature = st.nature, boomboxVolume = st.boomboxVolume, muteOtherBoomboxes = base.muteOtherBoomboxes, mutedBoomboxUserIds = base.mutedBoomboxUserIds }
	st.token += 1
	local myToken = st.token
	task.delay(SAVE_DELAY, function()
		if state[player] == st and st.token == myToken then flush(player) end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	flush(player)
	state[player] = nil
end)

game:BindToClose(function()
	for player in pairs(state) do
		flush(player)
	end
end)
