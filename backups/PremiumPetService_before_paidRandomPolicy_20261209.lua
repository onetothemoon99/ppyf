-- BACKUP of game.ServerScriptService.PremiumPetService before the PaidRandomPolicy (PolicyService) checks, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- PremiumPetService: ซื้อสัตว์เลี้ยงระดับพรีเมียมด้วย Robux (2026-10-14 ผู้ใช้ขอ: แม่มดน้อย)
-- ค่าตั้ง: ReplicatedStorage.PremiumPetConfig (ProductId / MaxLevel) · การเก็บข้อมูล: PetOwnership.GrantPremium
--   หน้าจอ (GachaGui แท็บ 💠 เลเวล & เศษ) ยิง RemoteEvents.PremiumPetBuy(petId)
--   เซิร์ฟเวอร์เช็กก่อนเปิดหน้าซื้อ: เลเวลเต็ม = ไม่เปิด · เปิดหน้าซื้อค้างอยู่ = ไม่เปิดซ้ำ (กันซื้อซ้อนตอน Lv.14 แล้วเกิน 15)
--   ให้ของผ่าน PurchaseRouter (กันใบเสร็จซ้ำ / เซฟไม่ได้ = ยังไม่ยืนยันให้ Roblox ลองใหม่)
-- ProductId = 0 (ยังไม่ได้สร้างสินค้า): เกมจริงซื้อไม่ได้ · ใน Studio ตั้ง workspace Attribute DevPremiumPetSim = true = จำลองซื้อ (เขียนข้อมูลจริง)

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local PremiumPetConfig = require(ReplicatedStorage:WaitForChild("PremiumPetConfig"))
local PurchaseRouter = require(ServerScriptService:WaitForChild("PurchaseRouter"))
local PetSystem = ServerScriptService:WaitForChild("PetSystem")
local PetDefinitions = require(PetSystem:WaitForChild("PetDefinitions"))
local PetOwnership = require(PetSystem:WaitForChild("PetOwnership"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local buyRemote = remoteEvents:FindFirstChild("PremiumPetBuy")
if not buyRemote then
	buyRemote = Instance.new("RemoteEvent")
	buyRemote.Name = "PremiumPetBuy"
	buyRemote.Parent = remoteEvents
end

local function notify(player, th, en)
	local ev = remoteEvents:FindFirstChild("HarvestNotify")
	if ev and player and player.Parent then
		ev:FireClient(player, nil, nil, nil, Localization.Pick(Localization.GetLanguage(player), th, en))
	end
end

local function currentLevel(player, petId)
	if not PetOwnership.Owns(player, petId) then return 0 end
	return PetOwnership.GetLevel(player, petId)
end

-- ให้ของหลังจ่ายเงิน (ใช้ทั้งใบเสร็จจริงและการจำลองใน Studio) คืน true = ให้แล้ว
-- setLevel = ตั้งเลเวลตรงๆ (โค้ด MMG- = เลเวลเต็ม) ไม่ใส่ = +1 แบบซื้อปกติ
local function grant(player, petId, setLevel)
	local cfg = PremiumPetConfig.Get(petId)
	local def = PetDefinitions[petId]
	if not (player and cfg and def) then return false end
	if not PetOwnership.WaitLoaded(player, 60) then return false end -- ยังโหลดสัตว์ไม่เสร็จ = รอใบเสร็จรอบหน้า
	local result = PetOwnership.GrantPremium(player, petId, cfg.MaxLevel, setLevel)
	if not result then return false end
	local icon = cfg.Icon or "💎"
	local nameEn = cfg.NameEn or def.DisplayName
	if result.isNew then
		local lvTh = result.level > 1 and (" Lv." .. result.level) or ""
		notify(player, icon .. " ได้ " .. def.DisplayName .. lvTh .. " แล้ว! พาออกมาได้ที่เมนูสัตว์เลี้ยง 🐾", icon .. " You got the " .. nameEn .. lvTh .. "! Bring it out from the pet menu 🐾")
	elseif result.maxed then
		-- เกิดได้เฉพาะซื้อซ้อนกันจริงๆ (ปุ่ม/เซิร์ฟเวอร์กันไว้แล้ว) บันทึกไว้ให้เจ้าของเกมตามดูแล
		warn("PremiumPetService: " .. player.Name .. " ซื้อ " .. petId .. " ตอนเลเวลเต็มแล้ว (ไม่ได้เพิ่มเลเวล)")
		notify(player, def.DisplayName .. " เลเวลเต็มแล้ว (Lv." .. result.level .. ")", "The " .. nameEn .. " is already max level (Lv." .. result.level .. ")")
	else
		notify(player, "⬆️ " .. def.DisplayName .. " Lv." .. result.level .. "!", "⬆️ " .. nameEn .. " Lv." .. result.level .. "!")
	end
	return true
end

for petId, cfg in pairs(PremiumPetConfig.Pets) do
	PurchaseRouter.Register(cfg.ProductId, {
		name = "สัตว์พรีเมียม " .. petId,
		grant = function(player) return grant(player, petId) end,
	})
end

-- โค้ดแลกสัตว์พรีเมียม (SultanService: MG-XXXXXX แม่มดน้อย) 2026-10-14
-- Invoke(player, "check", petId) -> "ok" / "notReleased" / "loading" / "maxed" · Invoke(player, "grant", petId) -> true / false
-- 2026-10-15 โค้ด MMG-XXXXXX: Invoke(player, "grantMax", petId) = ให้เลเวลเต็มทันที (ยังไม่มี = ได้ตัว Lv.15 · มีแล้ว = ขึ้นเป็น Lv.15)
local promoGrant = ServerScriptService:FindFirstChild("PremiumPetPromoGrant")
if not promoGrant then
	promoGrant = Instance.new("BindableFunction")
	promoGrant.Name = "PremiumPetPromoGrant"
	promoGrant.Parent = ServerScriptService
end
promoGrant.OnInvoke = function(player, action, petId)
	local cfg = PremiumPetConfig.Get(petId)
	if not (player and cfg) then return action == "check" and "notReleased" or false end
	if not PremiumPetConfig.IsReleased(petId) or not PetDefinitions[petId] then
		return action == "check" and "notReleased" or false
	end
	if not PetOwnership.WaitLoaded(player, 10) then return action == "check" and "loading" or false end
	if action == "check" then
		return currentLevel(player, petId) >= cfg.MaxLevel and "maxed" or "ok"
	elseif action == "grant" then
		return grant(player, petId)
	elseif action == "grantMax" then
		return grant(player, petId, cfg.MaxLevel)
	end
	return false
end

local promptOpen = {} -- [player] = true ระหว่างเปิดหน้าซื้อ (ไม่เปิดซ้อน)
local lastAsk = {}
buyRemote.OnServerEvent:Connect(function(player, petId)
	if type(petId) ~= "string" then return end
	local cfg = PremiumPetConfig.Get(petId)
	if not cfg or not PetDefinitions[petId] then return end
	local now = os.clock()
	if now - (lastAsk[player] or 0) < 1 then return end
	lastAsk[player] = now
	if not PetOwnership.WaitLoaded(player, 5) then
		notify(player, "กำลังโหลดข้อมูลสัตว์เลี้ยง ลองใหม่อีกครั้ง", "Still loading your pets, try again")
		return
	end
	if currentLevel(player, petId) >= cfg.MaxLevel then
		notify(player, "เลเวลเต็มแล้ว ซื้อเพิ่มไม่ได้", "Max level reached, can't buy more")
		return
	end
	if promptOpen[player] then return end
	if cfg.ProductId and cfg.ProductId > 0 then
		promptOpen[player] = true
		MarketplaceService:PromptProductPurchase(player, cfg.ProductId)
	elseif RunService:IsStudio() and workspace:GetAttribute("DevPremiumPetSim") == true then
		grant(player, petId) -- จำลองซื้อใน Studio
	else
		notify(player, "ยังไม่เปิดขาย", "Not on sale yet")
	end
end)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player then promptOpen[player] = nil end
end)

Players.PlayerRemoving:Connect(function(player)
	promptOpen[player] = nil
	lastAsk[player] = nil
end)
