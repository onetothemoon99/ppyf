-- BACKUP of game.ServerScriptService.RodShowcase before the PaidRandomPolicy (PolicyService) checks, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- RodShowcase: นากถือเบ็ดโชว์ที่ท่าเรือ (workspace.FishingOtters) + ปุ่ม "ซื้อ" ที่ตัวนาก
--   2026-11-26 เอาตู้โชว์เบ็ด (workspace.RodShowcase) ออกแล้ว เหลือแค่นาก ปุ่มซื้อย้ายมาอยู่ที่ Otter_<RodId>.PromptPart.BuyRodPrompt
--     (ตู้เดิม: backups/RodShowcase_before_removeCases_20261126.rbxm, สคริปต์เดิม: backups/RodShowcase_before_removeCases_20261126.lua)
--   ปุ่มซื้อ: มีเบ็ดแล้ว = แจ้งว่ามีแล้ว / ปิดขาย = แจ้ง / ไม่งั้นเปิดหน้าต่างซื้อ Developer Product
--     (ให้ของหลังจ่ายเงินทำที่ FishingShop + PurchaseRouter เหมือนซื้อจากร้าน) ข้อความปุ่มทำฝั่งผู้เล่นใน StarterPlayerScripts.RodShowcaseFx

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("FishingConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local harvestNotify = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HarvestNotify")
local otters = workspace:WaitForChild("FishingOtters", 30)
if not otters then return end

-- 2026-11-19 เบ็ด DevOnly (FishingConfig.IsHiddenRod) ในเซิร์ฟจริง: ลบนากโชว์ของเบ็ดนั้นตอนเริ่มเซิร์ฟ (ใน Studio ยังอยู่ครบ)
for _, npc in ipairs(otters:GetChildren()) do
	if Config.IsHiddenRod(npc:GetAttribute("RodId")) then npc:Destroy() end
end

local function hasRod(player, rodId)
	for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		for _, t in ipairs(loc and loc:GetChildren() or {}) do
			if t:IsA("Tool") and t:GetAttribute("IsFishingRod") and t:GetAttribute("RodId") == rodId then return true end
		end
	end
	return false
end

local lastPrompt = {}
for _, prompt in ipairs(otters:GetDescendants()) do
	if prompt:IsA("ProximityPrompt") and prompt.Name == "BuyRodPrompt" then
		prompt.Triggered:Connect(function(player)
			local rodId = prompt:GetAttribute("RodId")
			local rod = Config.Rods[rodId]
			if not rod then return end
			local now = os.clock()
			if now - (lastPrompt[player] or 0) < 1 then return end
			lastPrompt[player] = now
			local lang = Localization.GetLanguage(player)
			local name = Config.RodName(rodId, lang)
			if hasRod(player, rodId) then
				harvestNotify:FireClient(player, nil, nil, nil, Localization.Pick(lang, "✅ คุณมี" .. name .. "อยู่แล้ว (อยู่ในกระเป๋า)", "✅ You already own the " .. name))
				return
			end
			if rod.OnSale == false or not rod.RobuxPrice or (tonumber(rod.ProductId) or 0) <= 0 then
				harvestNotify:FireClient(player, nil, nil, nil, Localization.Pick(lang, "เบ็ดนี้ยังไม่เปิดขาย", "This rod is not for sale yet"))
				return
			end
			MarketplaceService:PromptProductPurchase(player, rod.ProductId)
		end)
	end
end
Players.PlayerRemoving:Connect(function(p) lastPrompt[p] = nil end)
