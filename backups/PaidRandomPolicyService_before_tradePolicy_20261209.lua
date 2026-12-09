-- BACKUP of game.ServerScriptService.PaidRandomPolicyService (Script) before the PaidItemTradingAllowed check for coin trades, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- PaidRandomPolicyService (2026-12-09): ถาม PolicyService ของผู้เล่นแต่ละคนตอนเข้าเกม แล้วตั้ง Attribute ให้ทุกระบบอ่าน
--   PaidRandomRestricted = true เมื่อ ArePaidRandomItemsRestricted หรือถามไม่สำเร็จ 3 ครั้ง (ปลอดภัยไว้ก่อน)
--   PaidItemTradingAllowed = IsPaidItemTradingAllowed (ถามไม่สำเร็จ = false)
-- ใช้ผ่าน ReplicatedStorage.PaidRandomPolicy · Studio: workspace Attribute DevPaidRandomRestricted (true/false) ทับค่าจริงได้

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")

local function loadPolicy(player)
	local info
	for attempt = 1, 3 do
		local ok, res = pcall(function() return PolicyService:GetPolicyInfoForPlayerAsync(player) end)
		if ok and type(res) == "table" then info = res break end
		if not player.Parent then return end
		task.wait(2 * attempt)
	end
	if not player.Parent then return end
	local restricted = (info == nil) or info.ArePaidRandomItemsRestricted == true
	local tradeAllowed = info ~= nil and info.IsPaidItemTradingAllowed == true
	if RunService:IsStudio() then
		local dev = workspace:GetAttribute("DevPaidRandomRestricted")
		if type(dev) == "boolean" then restricted = dev end
	end
	if info == nil then warn("PaidRandomPolicyService: ถาม PolicyService ไม่สำเร็จ " .. player.Name .. " (ถือว่าห้ามไว้ก่อน)") end
	player:SetAttribute("PaidRandomRestricted", restricted)
	player:SetAttribute("PaidItemTradingAllowed", tradeAllowed)
end

Players.PlayerAdded:Connect(loadPolicy)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(loadPolicy, player) end
