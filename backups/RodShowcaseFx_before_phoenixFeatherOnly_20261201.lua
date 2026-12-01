-- BACKUP RodShowcaseFx before Phoenix feather-only aura, 2026-12-01. Studio path: StarterPlayer.StarterPlayerScripts.RodShowcaseFx
-- Restore: paste everything below this header into that script's Source.
-- RodShowcaseFx: ปุ่ม "ซื้อ" ที่นากถือเบ็ดโชว์ (workspace.FishingOtters) ฝั่งผู้เล่น
--   ปุ่ม: "ซื้อ R$ .." หรือ "มีแล้ว ✓" ถ้ามีเบ็ดนั้นในกระเป๋า / "ยังไม่เปิดขาย" ชื่อเบ็ดตามภาษาผู้เล่น
--   2026-11-26 เอาตู้โชว์เบ็ดออกแล้ว (ป้ายค่าเบ็ด + เบ็ดหมุนในตู้หายไปด้วย) เดิม: backups/RodShowcaseFx_before_removeCases_20261126.lua
--   เกมเปิด StreamingEnabled: เช็กซ้ำทุก 1 วิ เผื่อนากโหลดมาทีหลัง

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("FishingConfig"))
local tr, lang = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local player = Players.LocalPlayer

local BASE_BITE = (Config.Rods.Bamboo.BiteTime[1] + Config.Rods.Bamboo.BiteTime[2]) / 2
local EXTRA = {
	SunBee = { "⭐ ปลา 3 ดาวขึ้นไปทุกตัว", "⭐ Every fish 3★ or better" },
	Phoenix = { "🔥 ปลา 3★+ · นกฟีนิกซ์บินวน", "🔥 3★+ fish · phoenix flies around you" }, -- นกบินวน 2026-11-19 -- 2026-11-19 (เอา "วงเวทเปลวไฟ" ออก เบ็ดไม่มีออร่าที่เท้าแล้ว)
	NightMoth = { "🎣 ได้ปลาทุกระดับ ถึงระดับลับ", "🎣 Catches every tier, even Secret" },
	SakuraJelly = { "🌸 ปลา 3★+ · แมงกะพรุนลอยวนรอบตัว", "🌸 3★+ fish · a jellyfish floats around you" }, -- 2026-11-26 (แมงกะพรุนวนรอบตัวแล้ว)
	Froggy = { "🐸 ได้ปลาทุกระดับ ถึงระดับลับ", "🐸 Catches every tier, even Secret" }, -- 2026-11-19
}

local function ownsRod(rodId)
	for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		for _, t in ipairs(loc and loc:GetChildren() or {}) do
			if t:IsA("Tool") and t:GetAttribute("RodId") == rodId then return true end
		end
	end
	return false
end

local function setText(label, text)
	if label and label.Text ~= text then label.Text = text end
end

local function refreshCase(case)
	local rodId = case:GetAttribute("RodId")
	local rod = rodId and Config.Rods[rodId]
	if not rod then return end
	local board = case:FindFirstChild("SignBoard")
	local gui = board and board:FindFirstChild("SignGui")
	if gui then
		local avg = (rod.BiteTime[1] + rod.BiteTime[2]) / 2
		local faster = math.floor((1 - avg / BASE_BITE) * 100 + 0.5)
		local extra = EXTRA[rodId]
		setText(gui:FindFirstChild("Title"), rod.Icon .. " " .. Config.RodName(rodId, lang))
		setText(gui:FindFirstChild("Luck"), tr("🍀 โชค x", "🍀 Luck x") .. tostring(rod.Luck))
		setText(gui:FindFirstChild("Range"), tr("📏 ระยะเหวี่ยง ", "📏 Cast range ") .. tostring(rod.CastDistance))
		setText(gui:FindFirstChild("Bite"), string.format(tr("⏱️ ปลากินเร็วขึ้น %d%%", "⏱️ Bites %d%% faster"), faster))
		setText(gui:FindFirstChild("Extra"), extra and tr(extra[1], extra[2]) or "")
		setText(gui:FindFirstChild("Price"), rod.RobuxPrice and ("R$ " .. rod.RobuxPrice) or "")
	end
	local prompt = case:FindFirstChild("BuyRodPrompt", true)
	if prompt then
		local obj = rod.Icon .. " " .. Config.RodName(rodId, lang)
		local action
		if ownsRod(rodId) then
			action = tr("มีแล้ว ✓", "Owned ✓")
		elseif rod.OnSale == false or (tonumber(rod.ProductId) or 0) <= 0 then
			action = tr("ยังไม่เปิดขาย", "Not for sale yet")
		else
			action = tr("ซื้อ R$ ", "Buy R$ ") .. tostring(rod.RobuxPrice)
		end
		if prompt.ObjectText ~= obj then prompt.ObjectText = obj end
		if prompt.ActionText ~= action then prompt.ActionText = action end
	end
end

task.spawn(function()
	while true do
		local otters = workspace:FindFirstChild("FishingOtters")
		if otters then
			for _, npc in ipairs(otters:GetChildren()) do
				if npc:IsA("Model") then refreshCase(npc) end
			end
		end
		task.wait(1)
	end
end)
