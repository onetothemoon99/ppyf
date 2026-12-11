-- BACKUP of game.ServerScriptService.BoomboxService (Script) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: re-create the Script at that path and paste everything below this header into its Source
local LegacyPasses = require(game:GetService("ServerScriptService"):WaitForChild("LegacyPasses")) -- 2026-12-06 new universe: also honours the old Game Pass IDs
-- BoomboxService: checks permanent Game Pass ownership and controls nearby playback.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local AssetService = game:GetService("AssetService")
local DataStoreService = game:GetService("DataStoreService")
local promoEntitlementStore = DataStoreService:GetDataStore("BoomboxPromoEntitlements_v1")

local Config = require(ReplicatedStorage:WaitForChild("BoomboxConfig"))
local ItemFactory = require(ServerScriptService:WaitForChild("ItemFactory"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local control = remoteFolder:FindFirstChild("BoomboxControl")
if not control then
	control = Instance.new("RemoteEvent")
	control.Name = "BoomboxControl"
	control.Parent = remoteFolder
end

-- โมเดลเพนกวินสำหรับไอคอนปุ่ม Music Box บนจอ (BoomboxBackClient วาดใน ViewportFrame) 2026-10-11
-- สร้างจาก ItemFactory ตัวเดียวกับที่สะพายบ่า แก้หน้าตาโมเดล = ไอคอนเปลี่ยนตามเอง
do
	local icon = ItemFactory.CreateBoomboxAccessory()
	icon.Name = "BoomboxIconModel"
	icon:SetAttribute("IsBoombox", nil)
	for _, d in ipairs(icon:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true
		elseif d:IsA("PointLight") then d:Destroy() end
	end
	icon.Parent = ReplicatedStorage
end

local ownership = {}
local lastRequest = {}
local playlists = {}
local playlistIndex = {}
local audioValidationPending = {}
local audioMetadataCache = {}
local audioMetadataPending = {}
local audioMetadataRetryAfter = {}
local playlistActive = {}
local activeDanceTweens = {}
local activeMusicNoteLoops = {}
local MAX_PLAYLIST_TRACKS = 20

local function stopDance(boombox)
	if not boombox then return end
	local states = activeDanceTweens[boombox]
	if not states then return end
	for _, state in ipairs(states) do
		state.tween:Cancel()
		if state.joint.Parent then
			state.joint.C0 = state.baseC0
		end
	end
	activeDanceTweens[boombox] = nil
end

local function startDance(boombox)
	stopDance(boombox)
	local states = {}
	activeDanceTweens[boombox] = states
	local danceInfo = TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local moves = {
		{ "BoomboxRightShoulderWeld", CFrame.new(0, 0.06, 0) * CFrame.Angles(math.rad(7), 0, math.rad(9)) },
		{ "WingLeftWeld", CFrame.Angles(0, 0, math.rad(24)) },
		{ "WingRightWeld", CFrame.Angles(0, 0, math.rad(-24)) },
	}
	for _, move in ipairs(moves) do
		local joint = boombox and boombox:FindFirstChild(move[1], true)
		if joint and joint:IsA("Weld") then
			local baseC0 = joint.C0
			local tween = TweenService:Create(joint, danceInfo, { C0 = baseC0 * move[2] })
			table.insert(states, { joint = joint, tween = tween, baseC0 = baseC0 })
			tween:Play()
		end
	end
end

local function stopMusicNotes(boombox)
	if not boombox then return end
	local state = activeMusicNoteLoops[boombox]
	if not state then return end
	state.running = false
	for gui in pairs(state.live) do
		if gui.Parent then gui:Destroy() end
	end
	activeMusicNoteLoops[boombox] = nil
end

local function startMusicNotes(boombox)
	stopMusicNotes(boombox)
	local handle = boombox and boombox:FindFirstChild("Handle")
	if not handle then return end

	local state = { running = true, live = {} }
	activeMusicNoteLoops[boombox] = state
	task.spawn(function()
		local notes = { "♪", "♫", "♬" }
		local colors = {
			Color3.fromRGB(132, 225, 255),
			Color3.fromRGB(183, 238, 255),
			Color3.fromRGB(255, 224, 130),
		}
		while state.running and boombox.Parent and handle.Parent do
			local note = Instance.new("BillboardGui")
			note.Name = "BoomboxMusicNote"
			note.Size = UDim2.fromOffset(34, 34)
			note.AlwaysOnTop = true
			note.LightInfluence = 0
			note.MaxDistance = 90
			note.Adornee = handle
			local origin = Vector3.new(math.random(-10, 10) / 20, 0.05, math.random(-10, 10) / 20)
			note.StudsOffsetWorldSpace = origin
			note.Parent = handle

			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.GothamBold
			label.Text = notes[math.random(1, #notes)]
			label.TextSize = 30
			label.TextColor3 = colors[math.random(1, #colors)]
			label.TextStrokeColor3 = Color3.fromRGB(30, 73, 102)
			label.TextStrokeTransparency = 0.3
			label.Parent = note

			state.live[note] = true
			local floatTween = TweenService:Create(note, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				StudsOffsetWorldSpace = origin + Vector3.new(0, 1.25, 0),
			})
			local fadeTween = TweenService:Create(label, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				TextTransparency = 1,
				TextStrokeTransparency = 1,
				TextSize = 40,
			})
			floatTween:Play()
			fadeTween:Play()
			task.delay(1, function()
				state.live[note] = nil
				if note.Parent then note:Destroy() end
			end)
			task.wait(0.38)
		end
		if activeMusicNoteLoops[boombox] == state then
			stopMusicNotes(boombox)
		end
	end)
end

local function findBackBoombox(player)
	local character = player.Character
	local accessory = character and character:FindFirstChild("PenguinBoomboxOnBack")
	if accessory and (accessory:IsA("Model") or accessory:IsA("Accessory")) and accessory:GetAttribute("IsBoombox") == true then
		return accessory
	end
	return nil
end

local function stopPlayback(accessory)
	stopDance(accessory)
	stopMusicNotes(accessory)
	local handle = accessory and accessory:FindFirstChild("Handle")
	local sound = handle and handle:FindFirstChild("BoomboxSound")
	if sound then
		sound:Stop()
		sound:Destroy()
	end
end

local function validAudioId(raw)
	if type(raw) ~= "string" or #raw > 200 then return nil end
	local id = raw:match("^%s*(%d+)%s*$")
		or raw:match("^%s*rbxassetid://(%d+)%s*$")
		or raw:match("^%s*https?://[%w%.%-]*roblox%.com/library/(%d+)")
		or raw:match("^%s*https?://[%w%.%-]*roblox%.com/asset/%?id=(%d+)")
		or raw:match("^%s*https?://create%.roblox%.com/store/asset/(%d+)")
	if not id or #id > 20 or tonumber(id) == nil or tonumber(id) <= 0 then return nil end
	return id
end

local function validatePlayableAudio(id)
	local infoOk, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(tonumber(id), Enum.InfoType.Asset)
	end)
	if not infoOk or type(info) ~= "table" then
		return false, "lookup"
	end
	if info.AssetTypeId ~= Enum.AssetType.Audio.Value then
		return false, "type"
	end

	local probe = Instance.new("Sound")
	probe.Name = "BoomboxAudioValidation"
	probe.SoundId = "rbxassetid://" .. id
	local fetchStatus
	local preloadOk, preloadError = pcall(function()
		ContentProvider:PreloadAsync({ probe }, function(_, status)
			fetchStatus = status
		end)
	end)
	probe:Destroy()
	if not preloadOk then
		warn("BoomboxService: audio validation preload failed for " .. id .. ": " .. tostring(preloadError))
		return false, "permission"
	end
	if fetchStatus ~= Enum.AssetFetchStatus.Success then
		return false, "permission"
	end
	return true
end

local function playAudio(accessory, id, looped)
	stopPlayback(accessory)
	local handle = accessory and accessory:FindFirstChild("Handle")
	if not handle then return false end
	local sound = Instance.new("Sound")
	sound.Name = "BoomboxSound"
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = Config.VOLUME
	sound.Looped = looped ~= false
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = Config.MAX_DISTANCE
	sound.Parent = handle
	sound:Play()
	startDance(accessory)
	startMusicNotes(accessory)
	accessory:SetAttribute("BoomboxCurrentAudioId", id)
	return true
end

-- ปุ่ม "เก็บ" / "ใช้งาน" (2026-10-08 ผู้เล่นขอ): เก็บ = เลิกใช้ ซ่อนเพนกวิน (ลบตัวสะพายออก) + หยุดเพลง / ใช้งาน = แสดงเพนกวินกลับมาและเริ่มใช้งาน
-- ตายแล้วเกิด = ยังเก็บค้าง · ฝั่งผู้เล่นอ่านได้จาก Attribute BoomboxStowed
-- 2026-10-11 จำข้ามการออก-เข้าเกม (ผู้ใช้ขอ): DataStore "BoomboxStow_v1" คีย์ UserId = true เมื่อเก็บอยู่ (ใช้งาน = ลบคีย์)
--   โหลดก่อนแจกเพนกวินตอนเข้าเกม · เซฟหลังกดสลับ 2 วิ (กดรัว = เซฟครั้งเดียว) และตอนออกเกม · ยังโหลดไม่เสร็จ = ไม่เซฟ (ไม่ทับค่าเดิม)
local stowed = {}
local lastToggle = {}
local stowStore = DataStoreService:GetDataStore("BoomboxStow_v1")
local stowLoaded = {} -- [player] = true เมื่ออ่านค่าที่บันทึกไว้ได้แล้ว
local stowSaved = {} -- [player] = ค่าล่าสุดที่อยู่ใน DataStore (true/false)
local stowToken = {}
local stowPendingSaves = 0

local function saveStow(player, userId, want)
	if not stowLoaded[player] or stowSaved[player] == want then return end
	stowSaved[player] = want -- กันเซฟซ้อน (พลาด = คืนค่าข้างล่าง รอบหน้าลองใหม่)
	stowPendingSaves += 1
	local ok, err = pcall(function()
		if want then
			stowStore:SetAsync(tostring(userId), true, { userId })
		else
			stowStore:RemoveAsync(tostring(userId))
		end
	end)
	stowPendingSaves -= 1
	if not ok then
		if stowSaved[player] == want then stowSaved[player] = not want end
		warn("BoomboxService: เซฟสถานะเก็บ/ใช้งานไม่สำเร็จ " .. tostring(userId) .. ": " .. tostring(err))
	end
end

local function queueStowSave(player)
	local token = (stowToken[player] or 0) + 1
	stowToken[player] = token
	task.delay(2, function()
		if player.Parent and stowToken[player] == token then
			saveStow(player, player.UserId, stowed[player] == true)
		end
	end)
end

local function grant(player)
	if not (player and player.Parent and ownership[player] == true) then return end
	if stowed[player] then return end
	ItemFactory.GiveBoombox(player)
end

local function checkOwnership(player)
	local passId = tonumber(Config.GAMEPASS_ID) or 0
	if passId <= 0 then return false end
	for attempt = 1, 3 do
		local ok, owns = pcall(function()
			return LegacyPasses.UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then return owns == true end
		warn("BoomboxService: Game Pass check failed for " .. player.Name .. " (attempt " .. attempt .. "): " .. tostring(owns))
		task.wait(2)
	end
	return false
end

-- ลองจนได้ (เดิมลอง 3 ครั้งแล้วคืน false = คนที่ได้เพนกวินจากโค้ด/ของขวัญไม่มีเพนกวินรอบนั้น) 2026-10-09
local DataLoadRetry = require(game:GetService("ServerScriptService"):WaitForChild("DataLoadRetry"))
local function checkPromoOwnership(player)
	local ok, record = DataLoadRetry.Load(player, "BoomboxService(promo)", DataLoadRetry.Get(promoEntitlementStore, tostring(player.UserId)))
	return ok and type(record) == "table" and record.owned == true
end

local function onPlayerAdded(player)
	ownership[player] = player:GetAttribute("BoomboxPromoOwned") == true
	player:SetAttribute("HasBoombox", ownership[player])
	player:GetAttributeChangedSignal("BoomboxPromoOwned"):Connect(function()
		if player:GetAttribute("BoomboxPromoOwned") == true then
			ownership[player] = true
			grant(player)
			player:SetAttribute("HasBoombox", true)
		end
	end)
	player.CharacterRemoving:Connect(function(character)
		stopPlayback(character:FindFirstChild("PenguinBoomboxOnBack"))
	end)
	player.CharacterAdded:Connect(function()
		task.delay(2, function()
			if player.Parent and ownership[player] then grant(player) end
		end)
	end)
	task.spawn(function()
		local owns = checkOwnership(player)
		local promoOwned = checkPromoOwnership(player)
		if not player.Parent then return end
		-- สถานะเก็บ/ใช้งานจากรอบก่อน: อ่านก่อนแจกเพนกวิน (เฉพาะคนที่มีสิทธิ์ ลดการอ่าน DataStore)
		if owns or promoOwned or ownership[player] == true then
			local stowOk, stowValue = DataLoadRetry.Load(player, "BoomboxService(stow)", DataLoadRetry.Get(stowStore, tostring(player.UserId)))
			if not player.Parent then return end
			if stowOk then
				stowLoaded[player] = true
				stowSaved[player] = stowValue == true
				if stowValue == true and not stowed[player] then
					stowed[player] = true
					player:SetAttribute("BoomboxStowed", true)
					local existing = findBackBoombox(player) -- เผื่อถูกแจกไปก่อนโหลดเสร็จ
					if existing then
						stopPlayback(existing)
						existing:Destroy()
					end
				end
			end
		end
		if promoOwned then player:SetAttribute("BoomboxPromoOwned", true) end
		ownership[player] = owns or promoOwned or ownership[player] == true
		if ownership[player] then grant(player) end
		player:SetAttribute("HasBoombox", ownership[player])
	end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and tonumber(Config.GAMEPASS_ID) > 0 and passId == Config.GAMEPASS_ID then
		ownership[player] = true
		grant(player)
		player:SetAttribute("HasBoombox", true)
	end
end)

local function sendNowPlayingStatus(player, audioId)
	local metadata = audioMetadataCache[audioId]
	local language = Localization.GetLanguage(player)
	local message
	if metadata and metadata.title and not metadata.artist then
		-- ไม่มีชื่อศิลปิน (เช่นเพลงหมวด Remix ที่ไม่ได้ตั้งไว้) = แสดงแต่ชื่อเพลง ไม่ขึ้น "ไม่ทราบศิลปิน" (2026-10-11)
		message = Localization.Pick(language, "กำลังเล่น: " .. metadata.title, "Now playing: " .. metadata.title)
	elseif metadata and metadata.title then
		local artist = metadata.artist or Localization.Pick(language, "ไม่ทราบศิลปิน", "Unknown artist")
		message = Localization.Pick(language,
			"กำลังเล่น: " .. metadata.title .. " — ศิลปิน: " .. artist,
			"Now playing: " .. metadata.title .. " — " .. artist
		)
	else
		message = Localization.Pick(language, "กำลังโหลดชื่อเพลงและศิลปิน...", "Loading song title and artist...")
	end
	control:FireClient(player, "status", message)
end

local function getFallbackAudioMetadata(audioId)
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(tonumber(audioId), Enum.InfoType.Asset)
	end)
	if not ok or type(info) ~= "table" then return nil, tostring(info) end
	local title = type(info.Name) == "string" and info.Name or nil
	if title then title = title:gsub("^\"(.*)\"$", "%1") end
	local creator = type(info.Creator) == "table" and info.Creator.Name or nil
	return {
		title = title ~= "" and title or nil,
		artist = type(creator) == "string" and creator ~= "" and creator or nil,
	}
end

local function requestNowPlayingMetadata(player, audioId)
	if audioMetadataCache[audioId] or audioMetadataPending[audioId] then return end
	audioMetadataPending[audioId] = true
	task.spawn(function()
		local ok, result = pcall(function()
			return AssetService:GetAudioMetadataAsync({ "rbxassetid://" .. audioId })
		end)
		local entry = ok and type(result) == "table" and result[1]
		if type(entry) == "table" and tostring(entry.AssetId) == audioId then
			audioMetadataCache[audioId] = {
				title = type(entry.Title) == "string" and entry.Title ~= "" and entry.Title or nil,
				artist = type(entry.Artist) == "string" and entry.Artist ~= "" and entry.Artist or nil,
			}
		else
			local fallback, fallbackError = getFallbackAudioMetadata(audioId)
			if fallback and fallback.title then
				audioMetadataCache[audioId] = fallback
			else
				audioMetadataRetryAfter[audioId] = os.clock() + 60
				warn("BoomboxService: now-playing metadata lookup failed: " .. tostring(result) .. "; asset fallback: " .. tostring(fallbackError))
			end
		end
		audioMetadataPending[audioId] = nil
		local accessory = player.Parent and findBackBoombox(player)
		local handle = accessory and accessory:FindFirstChild("Handle")
		local sound = handle and handle:FindFirstChild("BoomboxSound")
		if sound and sound.IsPlaying and accessory:GetAttribute("BoomboxCurrentAudioId") == audioId then
			sendNowPlayingStatus(player, audioId)
		end
	end)
end

-- เพลงเริ่มต้น (BoomboxConfig.DEFAULT_PLAYLIST) 2026-10-11: แต่ละรายการเป็น "รหัส" เฉยๆ หรือ { id = "รหัส", title = "ชื่อเพลง", artist = "ศิลปิน" } ก็ได้
-- ใส่ title มา = ใช้ชื่อนั้นแสดงทันที ไม่ต้องรอถาม Roblox (และไม่ถูกชื่อจาก Roblox ทับ) · ไม่ใส่ = ดึงชื่อจาก Roblox ตามเดิม
local defaultPlaylistIds = {}
local defaultPlaylistSet = {} -- [รหัส] = true เพลงเริ่มต้น: แถวในรายการไม่แสดงรหัส (ผู้ใช้ขอ 2026-10-11)
-- 2026-10-11 หมวดหมู่เพลง (ผู้ใช้ขอ): "home" หน้าแรก = เพลงที่ผู้เล่นเพิ่มเอง / "general" ทั่วไป = DEFAULT_PLAYLIST / "remix" = REMIX_PLAYLIST
-- รายการของผู้เล่นยังเป็น list เดียว (เพลงของเกมมาก่อน ตามด้วยเพลงที่เพิ่มเอง) หมวดดูจากรหัส · เพลงถัดไป/สุ่ม/เล่นต่ออัตโนมัติ วนอยู่ในหมวดเดียวกัน
local presetCategory = {} -- [รหัส] = "general" | "remix" | "xmas"
-- 2026-12-01 หมวดเพลงเทศกาล "xmas" (BoomboxConfig.XMAS_PLAYLIST) ใส่เฉพาะตอน SeasonConfig.IsActive(XMAS_SEASON) ตอนเซิร์ฟเริ่ม (เซิร์ฟรีสตาร์ททุกวัน หมดเทศกาล = หายเอง)
local XMAS_ACTIVE = false
do
	local okSeason, SeasonConfig = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SeasonConfig", 10)) end)
	XMAS_ACTIVE = okSeason and SeasonConfig and Config.XMAS_SEASON ~= nil and SeasonConfig.IsActive(Config.XMAS_SEASON) == true
end
local PRESET_GROUPS = { { "general", Config.DEFAULT_PLAYLIST }, { "remix", Config.REMIX_PLAYLIST } }
if XMAS_ACTIVE then table.insert(PRESET_GROUPS, { "xmas", Config.XMAS_PLAYLIST }) end
for _, group in ipairs(PRESET_GROUPS) do
for _, entry in ipairs(group[2] or {}) do
	local rawId = type(entry) == "table" and entry.id or entry
	local id = rawId ~= nil and tostring(rawId):match("^%s*(%d+)%s*$") or nil
	if id and defaultPlaylistSet[id] then
		warn("BoomboxService: เพลงซ้ำในรายการของเกม ข้าม: " .. id)
	elseif id then
		table.insert(defaultPlaylistIds, id)
		defaultPlaylistSet[id] = true
		presetCategory[id] = group[1]
		if type(entry) == "table" and type(entry.title) == "string" and entry.title ~= "" then
			audioMetadataCache[id] = {
				title = entry.title,
				artist = type(entry.artist) == "string" and entry.artist ~= "" and entry.artist or nil,
			}
		end
	else
		warn("BoomboxService: DEFAULT_PLAYLIST มีรายการที่ไม่ใช่รหัสเสียง: " .. tostring(rawId))
	end
end
end

local function categoryOf(audioId)
	return presetCategory[audioId] or "home"
end

local function userTrackCount(list)
	local n = 0
	for _, audioId in ipairs(list) do
		if not presetCategory[audioId] then n += 1 end
	end
	return n
end

-- 2026-10-11 (ผู้ใช้ขอ): เล่นเฉพาะหมวดที่ผู้เล่นเลือกอยู่ในแผง — เพลงถัดไป / สุ่มเพลง / เล่นต่อเมื่อเพลงจบ ใช้หมวดนี้
-- ฝั่งผู้เล่นส่งหมวดมาตอนกดแท็บ/เปิดแผง ("playlistCategory") และแนบมากับปุ่มเพลงถัดไป/สุ่มเพลง · กดเล่นจากแถว = หมวดของเพลงนั้น
local selectedCategory = {} -- [player] = "home" | "general" | "remix"
local function validCategory(value)
	return (value == "home" or value == "general" or value == "remix" or (value == "xmas" and XMAS_ACTIVE)) and value or nil
end

-- 2026-10-11 ติดดาว (ผู้ใช้ขอ): กด ☆ ที่เพลงของเกม (หมวดทั่วไป/Remix) = เพลงนั้นมาอยู่หน้าแรกด้วย (ยังอยู่หมวดเดิมเหมือนเดิม)
-- จำข้ามการออก-เข้าเกม: DataStore "BoomboxStars_v1" คีย์ UserId = รายการรหัสที่ติดดาว (ไม่มีดาว = ลบคีย์) · อ่านเมื่อรู้ว่าผู้เล่นมี Music Box
-- เซฟ 3 วิหลังกดล่าสุด + ตอนออกเกม · ยังอ่านไม่สำเร็จ = ไม่เซฟ (ไม่ทับของเดิม)
local starStore = DataStoreService:GetDataStore("BoomboxStars_v1")
local starred = {} -- [player] = { [รหัส] = true }
local starLoaded = {} -- [player] = false กำลังอ่าน / true อ่านแล้ว
local starSavedKey = {} -- [player] = ค่าล่าสุดใน DataStore (รหัสเรียงแล้วต่อกัน)
local starToken = {}

local function inCategory(player, audioId, category)
	if category == "home" then
		return presetCategory[audioId] == nil or (starred[player] ~= nil and starred[player][audioId] == true)
	end
	return presetCategory[audioId] == category
end

local function starKey(set)
	local ids = {}
	for id in pairs(set) do ids[#ids + 1] = id end
	table.sort(ids)
	return table.concat(ids, ","), ids
end

local function saveStars(player, userId)
	if starLoaded[player] ~= true then return end
	local key, ids = starKey(starred[player] or {})
	if starSavedKey[player] == key then return end
	local previous = starSavedKey[player]
	starSavedKey[player] = key
	stowPendingSaves += 1 -- BindToClose ด้านล่างรอตัวนับนี้
	local ok, err = pcall(function()
		if #ids == 0 then
			starStore:RemoveAsync(tostring(userId))
		else
			starStore:SetAsync(tostring(userId), ids, { userId })
		end
	end)
	stowPendingSaves -= 1
	if not ok then
		if starSavedKey[player] == key then starSavedKey[player] = previous end
		warn("BoomboxService: เซฟเพลงติดดาวไม่สำเร็จ " .. tostring(userId) .. ": " .. tostring(err))
	end
end

local function queueStarSave(player)
	local token = (starToken[player] or 0) + 1
	starToken[player] = token
	task.delay(3, function()
		if player.Parent and starToken[player] == token then saveStars(player, player.UserId) end
	end)
end

-- เพลงถัดไปของหมวด category: เพลงที่เล่นอยู่ (current) อยู่ในหมวดนี้ = เพลงถัดจากมัน (วนกลับต้นหมวด) / ไม่อยู่ = เพลงแรกของหมวด
-- shuffle = สุ่มเพลงในหมวด (ไม่ซ้ำเพลงที่เล่นอยู่ถ้ามีมากกว่า 1 เพลง) · หมวดว่าง = nil
local function nextIndexForCategory(player, list, category, current, shuffle)
	local indices = {}
	for i, audioId in ipairs(list) do
		if category == "all" or inCategory(player, audioId, category) then indices[#indices + 1] = i end
	end
	if #indices == 0 then return nil end
	local pos = current and table.find(indices, current) or nil
	if shuffle then
		if #indices == 1 then return indices[1] end
		if not pos then return indices[math.random(1, #indices)] end
		local pick = math.random(1, #indices - 1)
		if pick >= pos then pick += 1 end
		return indices[pick]
	end
	if pos then return indices[(pos % #indices) + 1] end
	return indices[1]
end

local function sendPlaylist(player)
	local list = playlists[player]
	if not list then
		list = table.clone(defaultPlaylistIds)
		playlists[player] = list
		playlistIndex[player] = nil
	end

	local payload = {}
	local requestedIds = {}
	local now = os.clock()
	for _, audioId in ipairs(list) do
		local metadata = audioMetadataCache[audioId]
		payload[#payload + 1] = {
			id = audioId,
			title = metadata and metadata.title or nil,
			artist = metadata and metadata.artist or nil,
			loading = not metadata and (audioMetadataRetryAfter[audioId] or 0) <= now,
			hideId = defaultPlaylistSet[audioId] == true or nil,
			category = categoryOf(audioId),
			starred = (starred[player] ~= nil and starred[player][audioId] == true) or nil,
			preset = defaultPlaylistSet[audioId] == true or nil, -- เพลงเริ่มต้น: ไม่มีปุ่มลบ (และลบไม่ได้ ดู playlistRemove)
		}
		if not metadata and not audioMetadataPending[audioId] and (audioMetadataRetryAfter[audioId] or 0) <= now then
			audioMetadataPending[audioId] = true
			requestedIds[#requestedIds + 1] = audioId
		end
	end
	control:FireClient(player, "playlist", payload, playlistIndex[player])

	if #requestedIds == 0 then return end
	task.spawn(function()
		local contentIds = {}
		for _, audioId in ipairs(requestedIds) do
			contentIds[#contentIds + 1] = "rbxassetid://" .. audioId
		end
		local ok, result = pcall(function()
			return AssetService:GetAudioMetadataAsync(contentIds)
		end)
		for index, audioId in ipairs(requestedIds) do
			local entry = ok and type(result) == "table" and result[index]
			if type(entry) == "table" and tostring(entry.AssetId) == audioId then
				audioMetadataCache[audioId] = {
					title = type(entry.Title) == "string" and entry.Title ~= "" and entry.Title or nil,
					artist = type(entry.Artist) == "string" and entry.Artist ~= "" and entry.Artist or nil,
				}
				audioMetadataRetryAfter[audioId] = nil
			else
				local fallback = getFallbackAudioMetadata(audioId)
				if fallback and fallback.title then
					audioMetadataCache[audioId] = fallback
					audioMetadataRetryAfter[audioId] = nil
				else
					audioMetadataRetryAfter[audioId] = os.clock() + 60
				end
			end
			audioMetadataPending[audioId] = nil
		end
		if not ok then
			warn("BoomboxService: audio metadata lookup failed: " .. tostring(result))
		end
		if player.Parent and playlists[player] == list then
			sendPlaylist(player)
			local accessory = findBackBoombox(player)
			local handle = accessory and accessory:FindFirstChild("Handle")
			local sound = handle and handle:FindFirstChild("BoomboxSound")
			local currentId = accessory and accessory:GetAttribute("BoomboxCurrentAudioId")
			if sound and sound.IsPlaying and currentId then
				sendNowPlayingStatus(player, currentId)
			end
		end
	end)
end

local function playPlaylistTrack(player, index)
	local list = playlists[player]
	local accessory = findBackBoombox(player)
	if not list or #list == 0 or not accessory then
		control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพิ่มเพลงในรายการก่อน", "Add a song to the playlist first"))
		return false
	end
	index = math.clamp(math.floor(tonumber(index) or 0), 1, #list)
	playlistIndex[player] = index
	playlistActive[player] = true
	local id = list[index]
	if not playAudio(accessory, id, false) then return false end
	local handle = accessory:FindFirstChild("Handle")
	local sound = handle and handle:FindFirstChild("BoomboxSound")
	if sound then
		sound.Ended:Connect(function()
			if playlistActive[player] and player.Parent and sound.Parent and playlists[player] == list then
				-- เล่นต่อในหมวดที่เลือกอยู่ (หมวดนั้นว่าง/ยังไม่เคยเลือก = หมวดของเพลงที่เพิ่งจบ)
				local current = playlistIndex[player]
				local nextIndex = selectedCategory[player] and nextIndexForCategory(player, list, selectedCategory[player], current, false)
					or nextIndexForCategory(player, list, categoryOf(list[current]), current, false)
				if not nextIndex then return end
				playPlaylistTrack(player, nextIndex)
			end
		end)
	end
	sendPlaylist(player) -- 2026-10-11 เดิมส่ง list ดิบ (มีแต่รหัส) ชื่อเพลงในแถวเลยหายตอนกดเล่น · ส่งแบบมีชื่อ/ศิลปิน + แถวที่กำลังเล่น (playlistIndex) เหมือนทุกที่
	sendNowPlayingStatus(player, id)
	requestNowPlayingMetadata(player, id)
	return true
end

-- ข้อความบอกเหตุที่เพลงเล่นไม่ได้ (ผลจาก validatePlayableAudio) ใช้ทั้งตอนเพิ่มเพลงลงรายการและตอนพิมพ์รหัสแล้วเล่นเลย (เพิ่ม 2026-10-08)
local function audioFailMessage(player, reason, addingToList)
	local lang = Localization.GetLanguage(player)
	if reason == "type" then
		return Localization.Pick(lang,
			"รหัสนี้ไม่ใช่ไฟล์เสียง เล่นไม่ได้" .. (addingToList and " (ไม่ได้เพิ่มลงรายการ)" or ""),
			"This ID is not an audio file, so it can't be played" .. (addingToList and " (not added)" or ""))
	end
	if reason == "lookup" then
		return Localization.Pick(lang,
			"ตรวจสอบเพลงนี้ไม่สำเร็จ (รหัสผิดหรือระบบไม่ตอบ) ลองใหม่อีกครั้ง",
			"Couldn't check this song (wrong ID or the service didn't respond). Try again")
	end
	return Localization.Pick(lang,
		"เพลงนี้เล่นไม่ได้: เจ้าของเสียงยังไม่เปิดสิทธิ์ให้เกมนี้ใช้ ลองเลือกเพลงอื่น (เช่นเสียงฟรีจาก Creator Store)" .. (addingToList and " — ไม่ได้เพิ่มลงรายการ" or ""),
		"This song can't play: its owner hasn't allowed this experience to use it. Try another song (e.g. free audio from the Creator Store)" .. (addingToList and " — not added" or ""))
end

-- พิมพ์รหัสแล้วเล่นเลย (ปุ่มใช้งาน + Enter): เช็กว่าเป็นไฟล์เสียงและเกมมีสิทธิ์ก่อนเสมอ (เดิมทางนี้ไม่เช็ก) รหัสที่เคยผ่านแล้วจำไว้ในเซิร์ฟเวอร์นี้ ไม่ต้องเช็กซ้ำ
local validatedAudio = {} -- [id] = true
local typedPlayBusy = {}  -- [player] = true ระหว่างตรวจสอบ
local function startTypedAudio(player, id)
	if typedPlayBusy[player] then return end
	typedPlayBusy[player] = true
	local ok, err = pcall(function()
		if not validatedAudio[id] then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "กำลังตรวจสอบว่าเพลงเล่นได้...", "Checking whether this audio can play..."))
			local valid, reason = validatePlayableAudio(id)
			if not valid then
				if player.Parent then control:FireClient(player, "status", audioFailMessage(player, reason, false)) end
				return
			end
			validatedAudio[id] = true
		end
		if not player.Parent or ownership[player] ~= true then return end
		local acc = findBackBoombox(player) -- ระหว่างตรวจอาจกดเก็บไว้แล้ว = ไม่เล่น
		if not acc then return end
		playlistActive[player] = false
		if playAudio(acc, id) then
			sendNowPlayingStatus(player, id)
			requestNowPlayingMetadata(player, id)
		end
	end)
	typedPlayBusy[player] = nil
	if not ok then warn("BoomboxService: startTypedAudio failed: " .. tostring(err)) end
end

control.OnServerEvent:Connect(function(player, action, rawValue)
	if ownership[player] ~= true then return end

	if action == "stow" or action == "use" then
		local now = os.clock()
		if lastToggle[player] and now - lastToggle[player] < 0.4 then return end
		lastToggle[player] = now
		local lang = Localization.GetLanguage(player)
		if action == "stow" then
			stowed[player] = true
			player:SetAttribute("BoomboxStowed", true)
			queueStowSave(player)
			playlistActive[player] = false
			local existing = findBackBoombox(player)
			if existing then
				stopPlayback(existing)
				existing:Destroy()
			end
			control:FireClient(player, "status", Localization.Pick(lang, "เก็บมิวสิกบ็อกซ์แล้ว เพลงหยุด กด \"ใช้งาน\" เพื่อเรียกเพนกวินกลับมา", "Music Box stored. Music stopped. Press \"Use\" to bring the penguin back"))
			return
		end
		-- use: แสดงเพนกวิน แล้วเริ่มใช้งาน: ใส่ Audio ID ไว้ = เล่นรหัสนั้น / ไม่ใส่ = เล่นเพลงในรายการต่อจากเพลงล่าสุด
		stowed[player] = nil
		player:SetAttribute("BoomboxStowed", nil)
		queueStowSave(player)
		local acc = findBackBoombox(player) or ItemFactory.GiveBoombox(player)
		if not acc then
			control:FireClient(player, "status", Localization.Pick(lang, "ตอนนี้แสดงเพนกวินไม่ได้ ลองใหม่อีกครั้ง", "Can't show the penguin right now, try again"))
			return
		end
		if type(rawValue) == "string" and rawValue ~= "" then
			local typedId = validAudioId(rawValue)
			if not typedId then
				control:FireClient(player, "status", Localization.Pick(lang, "ใส่รหัสเสียง Roblox ที่ถูกต้อง", "Enter a valid Roblox audio ID"))
				return
			end
			task.spawn(startTypedAudio, player, typedId) -- เช็กสิทธิ์เสียงก่อนเล่น
			return
		end
		local list = playlists[player]
		if list and #list > 0 then
			playPlaylistTrack(player, playlistIndex[player] or 1)
		else
			control:FireClient(player, "status", Localization.Pick(lang, "ใช้งานมิวสิกบ็อกซ์แล้ว เพิ่มเพลงในรายการหรือใส่ Audio ID เพื่อเริ่มเล่น", "Music Box is on. Add a song to the playlist or enter an Audio ID to play"))
		end
		return
	end

	if action == "playlistStar" then
		local starList = playlists[player]
		local starId = starList and starList[math.floor(tonumber(rawValue) or 0)]
		if not starId or not presetCategory[starId] then return end -- เพลงที่ผู้เล่นเพิ่มเองอยู่หน้าแรกอยู่แล้ว
		local set = starred[player]
		if not set then
			set = {}
			starred[player] = set
		end
		set[starId] = (not set[starId]) or nil
		queueStarSave(player)
		sendPlaylist(player)
		return
	end
	if action == "playlistCategory" then
		selectedCategory[player] = validCategory(rawValue) or selectedCategory[player]
		return
	end

	-- 2026-10-12 ขอรายการเพลงได้แม้เก็บเพนกวินอยู่ (เดิมอยู่ใต้เช็ก accessory → เข้าเกมมาแบบเก็บไว้ รายการเพลงว่างทุกแท็บ)
	if action == "playlistGet" then
		sendPlaylist(player)
		if stowed[player] and not findBackBoombox(player) then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เก็บมิวสิกบ็อกซ์อยู่ กด \"ใช้งาน\" ก่อน", "Music Box is stored. Press \"Use\" first"))
		end
		return
	end

	local accessory = findBackBoombox(player)
	if not accessory then
		if stowed[player] then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เก็บมิวสิกบ็อกซ์อยู่ กด \"ใช้งาน\" ก่อน", "Music Box is stored. Press \"Use\" first"))
		end
		return
	end
	if action == "playlistAdd" then
		local id = validAudioId(rawValue)
		if not id then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "ใส่รหัสเสียง Roblox ที่ถูกต้อง", "Enter a valid Roblox audio ID"))
			return
		end
		local list = playlists[player] or {}
		playlists[player] = list
		if userTrackCount(list) >= MAX_PLAYLIST_TRACKS then -- นับเฉพาะเพลงที่ผู้เล่นเพิ่มเอง (เพลงของเกมไม่กินโควตา)
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพลย์ลิสต์เต็มแล้ว (สูงสุด 20 เพลง)", "Playlist is full (20 tracks maximum)"))
			return
		end
		for _, existingId in ipairs(list) do
			if existingId == id then
				control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพลงนี้อยู่ในรายการแล้ว", "This song is already in the playlist"))
				return
			end
		end
		audioValidationPending[player] = audioValidationPending[player] or {}
		if audioValidationPending[player][id] then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "กำลังตรวจสอบเพลงนี้อยู่", "This song is already being checked"))
			return
		end
		audioValidationPending[player][id] = true
		control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "กำลังตรวจสอบว่าเพลงเล่นได้...", "Checking whether this audio can play..."))
		task.spawn(function()
			local ok, reason = validatePlayableAudio(id)
			if audioValidationPending[player] then audioValidationPending[player][id] = nil end
			if not player.Parent or ownership[player] ~= true then return end
			if not ok then
				local message = audioFailMessage(player, reason, true)
				control:FireClient(player, "status", message)
				return
			end
			local currentList = playlists[player]
			if not currentList then
				currentList = {}
				playlists[player] = currentList
			end
			if userTrackCount(currentList) >= MAX_PLAYLIST_TRACKS then
				control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพลย์ลิสต์เต็มแล้ว (สูงสุด 20 เพลง)", "Playlist is full (20 tracks maximum)"))
				return
			end
			for _, existingId in ipairs(currentList) do
				if existingId == id then
					control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพลงนี้อยู่ในรายการแล้ว", "This song is already in the playlist"))
					return
				end
			end
			table.insert(currentList, id)
			playlistIndex[player] = playlistIndex[player] or 1
			control:FireClient(player, "playlistAdded")
			sendPlaylist(player)
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "เพิ่มเพลงแล้ว", "Track added"))
		end)
		return
	end
	if action == "playlistRemove" then
		local list = playlists[player]
		local index = math.floor(tonumber(rawValue) or 0)
		if not list or index < 1 or index > #list then return end
		if defaultPlaylistSet[list[index]] then return end -- 2026-10-11 เพลงเริ่มต้นลบออกจากรายการไม่ได้ (ปุ่มลบก็ไม่แสดง)
		table.remove(list, index)
		local current = playlistIndex[player] or 1
		if #list == 0 then
			playlistActive[player] = false
			playlistIndex[player] = nil
			stopPlayback(accessory)
		elseif index < current then
			playlistIndex[player] = current - 1
		elseif index == current then
			playlistActive[player] = false
			stopPlayback(accessory)
			playlistIndex[player] = math.min(index, #list)
		end
		sendPlaylist(player)
		return
	end
	if action == "playlistPlay" then
		local rowList = playlists[player]
		local rowIndex = math.floor(tonumber(rawValue) or 0)
		if rowList and rowList[rowIndex] and not (selectedCategory[player] and inCategory(player, rowList[rowIndex], selectedCategory[player])) then
			selectedCategory[player] = categoryOf(rowList[rowIndex])
		end
		playPlaylistTrack(player, rawValue)
		return
	end
	if action == "playlistNext" or action == "playlistShuffle" then
		local list = playlists[player]
		if not list or #list == 0 then sendPlaylist(player); return end
		local shuffle = action == "playlistShuffle"
		local current = playlistIndex[player]
		-- rawValue = หมวดที่ผู้เล่นเปิดอยู่ในแผง (BoomboxBackClient แนบมา)
		local category = validCategory(rawValue) or selectedCategory[player] or categoryOf(list[current or 1])
		selectedCategory[player] = category
		local nextIndex = nextIndexForCategory(player, list, category, current, shuffle)
		if not nextIndex and shuffle and category == "home" then
			nextIndex = nextIndexForCategory(player, list, "all", current, true) -- หน้าแรกยังไม่มีเพลง: สุ่มจากทุกหมวด (ผู้ใช้ขอ)
		end
		if not nextIndex then
			control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "หมวดนี้ยังไม่มีเพลง", "This category has no songs yet"))
			return
		end
		playPlaylistTrack(player, nextIndex)
		return
	end
	if action == "stop" then
		playlistActive[player] = false
		stopPlayback(accessory)
		return
	end
	if action ~= "play" then return end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < Config.REQUEST_COOLDOWN then return end
	lastRequest[player] = now
	playlistActive[player] = false

	local id = validAudioId(rawValue)
	if not id then
		control:FireClient(player, "status", Localization.Pick(Localization.GetLanguage(player), "ใส่รหัสเสียง Roblox ที่ถูกต้อง", "Enter a valid Roblox audio ID"))
		return
	end
	task.spawn(startTypedAudio, player, id) -- เช็กสิทธิ์เสียงก่อนเล่น (เดิมส่งคำสั่งเล่นเลยโดยไม่เช็ก)
end)

local function watchStars(player)
	local function tryLoad()
		if starLoaded[player] ~= nil or player:GetAttribute("HasBoombox") ~= true then return end
		starLoaded[player] = false
		task.spawn(function()
			local ok, data = DataLoadRetry.Load(player, "BoomboxService(stars)", DataLoadRetry.Get(starStore, tostring(player.UserId)))
			if not ok or not player.Parent then return end
			local set = starred[player] or {} -- รวมกับที่กดระหว่างรออ่าน
			if type(data) == "table" then
				for _, id in ipairs(data) do
					id = tostring(id)
					if presetCategory[id] then set[id] = true end -- เพลงที่ถูกถอดออกจากรายการของเกมแล้ว = ทิ้ง
				end
			end
			starred[player] = set
			starSavedKey[player] = type(data) == "table" and starKey((function() local s = {} for _, id in ipairs(data) do s[tostring(id)] = true end return s end)()) or ""
			starLoaded[player] = true
			if playlists[player] then sendPlaylist(player) end
		end)
	end
	player:GetAttributeChangedSignal("HasBoombox"):Connect(tryLoad)
	tryLoad()
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerAdded:Connect(watchStars)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, player) task.spawn(watchStars, player) end
Players.PlayerRemoving:Connect(function(player)
	playlistActive[player] = false
	stopPlayback(findBackBoombox(player))
	lastRequest[player] = nil
	playlists[player] = nil
	playlistIndex[player] = nil
	selectedCategory[player] = nil
	audioValidationPending[player] = nil
	playlistActive[player] = nil
	ownership[player] = nil
	local wantStowed = stowed[player] == true
	stowed[player] = nil
	lastToggle[player] = nil
	typedPlayBusy[player] = nil
	stowToken[player] = nil
	saveStow(player, player.UserId, wantStowed) -- กดสลับแล้วออกทันที (ยังไม่ถึง 2 วิ) = เซฟตรงนี้
	stowLoaded[player] = nil
	stowSaved[player] = nil
	starToken[player] = nil
	saveStars(player, player.UserId)
	starred[player] = nil
	starLoaded[player] = nil
	starSavedKey[player] = nil
end)

game:BindToClose(function()
	task.wait(0.5)
	local t0 = os.clock()
	while stowPendingSaves > 0 and os.clock() - t0 < 10 do task.wait(0.2) end
end)
