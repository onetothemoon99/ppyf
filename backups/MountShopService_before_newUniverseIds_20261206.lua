-- BACKUP 20261206: game.ServerScriptService.MountSystem.MountShopService before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- MountShopService: ซื้อสัตว์ขี่ด้วย Robux จากร้านค้าพิเศษ (2026-10-16 ผู้ใช้ขอ: ลามะไม่ลานะ)
-- ค่าตั้ง: ReplicatedStorage.MountConfig.Mounts.<id>.Shop = { GamePassId, PriceRobux } (ไม่อยู่ในตู้สุ่ม)
--   ขายเป็น Game Pass (ซื้อครั้งเดียว) ผู้ใช้สร้างแล้ว: 2039540565 "ลามะไม่ใช่ลามะ" 540 R$
--   หน้าจอ (PlantLimitGui การ์ดในร้านค้าพิเศษ) ยิง RemoteEvents.MountShopBuy(mountId)
--   มีสัตว์แล้ว = ไม่เปิดหน้าซื้อ · ซื้อสำเร็จ (PromptGamePassPurchaseFinished) = ใส่สัตว์ลง MountOwnership ทันที
--   เข้าเกมทุกครั้ง: มี Game Pass แต่ข้อมูลยังไม่มีสัตว์ (เช่น ซื้อแล้วบันทึกไม่ทัน / ซื้อจากหน้าเว็บ) = ใส่ให้อัตโนมัติ
-- GamePassId = 0: เกมจริงซื้อไม่ได้ · ใน Studio ตั้ง workspace Attribute DevMountShopSim = true
--   = กดซื้อแล้วได้ของทันที (เขียนข้อมูลสัตว์ขี่จริงของบัญชีที่เล่น! ใช้คู่กับคีย์ปลอม DevMountKeyOverride)

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
local MountOwnership = require(script.Parent:WaitForChild("MountOwnership"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local buyRemote = remoteEvents:FindFirstChild("MountShopBuy")
if not buyRemote then
	buyRemote = Instance.new("RemoteEvent")
	buyRemote.Name = "MountShopBuy"
	buyRemote.Parent = remoteEvents
end

local function notify(player, th, en)
	local ev = remoteEvents:FindFirstChild("HarvestNotify")
	if ev and player and player.Parent then
		ev:FireClient(player, nil, nil, nil, Localization.Pick(Localization.GetLanguage(player), th, en))
	end
end

local function passIdOf(def)
	return def and def.Shop and tonumber(def.Shop.GamePassId) or 0
end

-- ใส่สัตว์ลงข้อมูลผู้เล่น คืน true = มีแล้วหรือเพิ่งให้สำเร็จ
local function grant(player, mountId, quiet)
	local def = MountConfig.Mounts[mountId]
	if not (player and player.Parent and def and def.Shop) then return false end
	if not MountOwnership.WaitLoaded(player, 60) then return false end
	if MountOwnership.Owns(player, mountId) then return true end
	local results = MountOwnership.GrantBatch(player, { mountId })
	if not results then return false end
	if not quiet then
		notify(player, "🦙 ได้ " .. def.DisplayName .. " แล้ว! ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่ (กด H)", "🦙 You got the " .. def.DisplayNameEn .. "! Ride it from the 🗄️ Decor Cabinet, 🐴 Mounts tab (H)")
	end
	return true
end

-- ลองใส่ซ้ำสองสามครั้ง (DataStore/Marketplace ล่มชั่วคราว)
local function grantWithRetry(player, mountId, quiet)
	for attempt = 1, 4 do
		if grant(player, mountId, quiet) then return true end
		if not player.Parent then return false end
		task.wait(5 * attempt)
	end
	warn("MountShopService: ใส่ " .. mountId .. " ให้ " .. player.Name .. " ไม่สำเร็จ (จะลองใหม่ตอนเข้าเกมครั้งหน้า)")
	return false
end

-- เข้าเกม: มี Game Pass แล้ว = ต้องมีสัตว์
local function checkPasses(player)
	if not MountOwnership.WaitLoaded(player, 90) then return end
	for mountId, def in pairs(MountConfig.Mounts) do
		local passId = passIdOf(def)
		if passId > 0 and not MountOwnership.Owns(player, mountId) then
			local ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId) end)
			if ok and has then
				grantWithRetry(player, mountId, false)
			end
		end
	end
end
Players.PlayerAdded:Connect(function(player) task.spawn(checkPasses, player) end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(checkPasses, player) end

-- ซื้อในเกมสำเร็จ
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	for mountId, def in pairs(MountConfig.Mounts) do
		if passIdOf(def) == passId then
			task.spawn(grantWithRetry, player, mountId, false)
		end
	end
end)

-- ขอซื้อ (การ์ดในร้านค้าพิเศษ / กด E ที่โมเดลโชว์ข้างตู้สุ่ม workspace.MagicLlamaDisplay)
local lastAsk = {}
local function requestBuy(player, mountId)
	if type(mountId) ~= "string" then return end
	local def = MountConfig.Mounts[mountId]
	if not (def and def.Shop) then return end
	if not MountConfig.IsEnabled() then return end
	local now = os.clock()
	if now - (lastAsk[player] or 0) < 1 then return end
	lastAsk[player] = now
	if not MountOwnership.WaitLoaded(player, 5) then
		notify(player, "กำลังโหลดข้อมูลสัตว์ขี่ ลองใหม่อีกครั้ง", "Still loading your mounts, try again")
		return
	end
	if MountOwnership.Owns(player, mountId) then
		notify(player, "มี" .. def.DisplayName .. "แล้ว ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่ (กด H)", "You already own it. Ride it from the 🗄️ Decor Cabinet, 🐴 Mounts tab (H)")
		return
	end
	local passId = passIdOf(def)
	if RunService:IsStudio() and workspace:GetAttribute("DevMountShopSim") == true then
		grant(player, mountId, false) -- จำลองซื้อใน Studio
	elseif passId > 0 then
		-- ซื้อ Game Pass ไปแล้ว (เช่น จากหน้าเว็บ) แต่ยังไม่มีสัตว์ = ใส่ให้เลย ไม่เปิดหน้าซื้อซ้ำ
		local ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId) end)
		if ok and has then
			grantWithRetry(player, mountId, false)
		else
			MarketplaceService:PromptGamePassPurchase(player, passId)
		end
	else
		notify(player, "ยังไม่เปิดขาย", "Not on sale yet")
	end
end
buyRemote.OnServerEvent:Connect(requestBuy)

-- โมเดลโชว์ใกล้ตู้สุ่ม (ผู้ใช้ขอ 2026-10-19): Model ใน workspace ที่มี Attribute ShopMountId + แท่น Podium = กด E ซื้อได้เลย
--   ระบบสัตว์ขี่ปิด = เก็บโมเดลเข้า ServerStorage (เหมือนตู้) · ข้อความป้าย E ตามภาษา/มีแล้ว เครื่องผู้เล่นแก้เอง (MountShowcaseSpin)
for _, display in ipairs(workspace:GetChildren()) do
	local mountId = display:IsA("Model") and display:GetAttribute("ShopMountId")
	local def = mountId and MountConfig.Mounts[mountId]
	if def and def.Shop then
		if not MountConfig.IsEnabled() then
			display.Parent = game:GetService("ServerStorage")
		else
			local podium = display:FindFirstChild("Podium") or display.PrimaryPart
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ShopMountPrompt"
			prompt.ObjectText = "🦙 " .. def.DisplayName
			prompt.ActionText = "ซื้อ " .. tostring(def.Shop.PriceRobux or "") .. " R$"
			prompt.HoldDuration = 0.4
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("ShopMountId", mountId)
			prompt.Parent = podium
			prompt.Triggered:Connect(function(player) requestBuy(player, mountId) end)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastAsk[player] = nil
end)
