-- BACKUP 20261206: game.ReplicatedStorage.LuckConfig before 'newUniverseIds' (move to universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- LuckConfig: ค่าโชค (ใช้ร่วมกันทั้งเซิร์ฟเวอร์และฝั่งผู้เล่น)
-- ค่าโชครวม = หุ่นทุกตัวที่ต้นอยู่ในรัศมี (ของใครปักก็ได้) + สัตว์เลี้ยง "นำโชค" ของคนปลูก บวกกันทั้งหมด
-- เช่น หุ่นฟาง (โชค 20) สองตัว + หุ่นทองคำ (โชค 100) อีกตัว = x140 (ไม่มีแหล่งไหนเลย = x1)
-- ชื่อระดับ "x50"/"x100" เป็นแค่รหัสภายใน (บันทึกอยู่ในกระเป๋าผู้เล่นแล้ว ห้ามเปลี่ยน) ค่าโชคจริงดูที่ Luck
-- หุ่นฟาง x50 ใช้ค่าโชค 20, หุ่นทองคำ x100 ใช้ค่าโชค 100

local LuckConfig = {}

-- น้ำหนักสุ่ม "คุณภาพต้น" 1-5 ตอนปลูก (x1 = ไม่มีโชค) ดาวผลผลิตสุ่มต่อจากคุณภาพต้นอีกที (HARVEST_ODDS ใน PlantingSystem)
LuckConfig.BASE_WEIGHTS = { 50, 25, 15, 7, 3 }

-- หุ่นแต่ละระดับ (ค่า Tier ตั้งอยู่บน Tool เป็น Attribute "BoosterTier" ไม่มี = x50)
-- แต่ละคนปักได้พร้อมกันระดับละ MaxActive ตัว (นับแยกระดับ)
LuckConfig.DEFAULT_BOOSTER_TIER = "x50"
LuckConfig.BoosterTiers = {
	-- Template = ชื่อโมเดลใน ServerStorage.BoosterTemplates, PreviewName = ชื่อโมเดลใน ReplicatedStorage.ItemPreviewModels (รูปในร้าน/ช่องไอเทม)
	x50 = { Luck = 20, Radius = 15, Lifetime = 300, MaxActive = 1,   -- ซื้อด้วยเหรียญ (หุ่นข้าวโพดดวงดีเดิม)
		Template = "QualityBoosterTemplate", PreviewName = "QualityBooster" },
	-- Robux เท่านั้น รัศมี 2 เท่า อยู่ 15 นาที หุ่นโคลเวอร์สี่แฉก + ออร่าสีรุ้ง (x50 ใช้สีทองเดิม) ซื้อผ่าน Developer Product นี้
	-- AuraColor = สีหลักของเอฟเฟกต์ตอนถือ/กรอบการ์ด (ตอนปักจะไล่สีรุ้งเพราะ Rainbow = true)
	x100 = { Luck = 100, Radius = 30, Lifetime = 900, MaxActive = 1, ProductId = 3714157810,
		-- ของขวัญ: ซื้อให้เพื่อน (สินค้าแยกจาก ProductId) ServerScriptService.LuckBoosterGift 0 = ยังไม่ได้สร้างสินค้า ใส่ ID แล้วปุ่ม 🎁 จะขึ้นในเกมจริง
		GiftProductId = 3715868092,
		AuraColor = Color3.fromRGB(120, 230, 120), Rainbow = true,
		Template = "LuckyCloverTemplate", PreviewName = "QualityBoosterX100" },
	-- หุ่น EXP (2026-11-19 ผู้ใช้สั่ง ดู EXP_SCARECROW.md): Kind = "Xp" = ไม่ให้โชค/ดาวขั้นต่ำ (ทุกที่ที่นับหุ่นโชคต้องข้ามด้วย LuckConfig.IsXpBooster)
	-- ยืนในวงตอนได้ XP (เก็บผัก/ตกปลา/นาก/ขายไข่/กวาดดิน) = เจ้าของหุ่น x XpMult / คนอื่น x XpMultOther · อยู่หลายวง = ค่าสูงสุดค่าเดียว (GetXpMultAt)
	-- Price = ราคาในร้านเมล็ด (ShopSystem) ขายคืนได้ครึ่งราคา
	xp = { Kind = "Xp", Luck = 0, XpMult = 1.5, XpMultOther = 1.25, Radius = 18, Lifetime = 300, MaxActive = 1, Price = 40000,
		AuraColor = Color3.fromRGB(255, 110, 70),
		Template = "XpScarecrowTemplate", PreviewName = "XpBooster" },
}
-- หุ่น EXP เปิดเฉพาะ dev (2026-11-19 ผู้ใช้สั่ง "เปิดใช้แค่ dev ก่อน"): true = มีเฉพาะใน Studio · เซิร์ฟจริงไม่มีระดับ xp เลย
--   (ร้านไม่ขาย/รับซื้อคืน · ผีน้อยไม่ปัก · ป้ายบัฟไม่ขึ้น · XP ปกติ · หุ่น EXP ที่ค้างในกระเป๋าจากการทดสอบยังเก็บไว้แต่ปักไม่ได้ ดู BoosterPlacementSystem.getToolTierId)
--   เปิดให้ผู้เล่นจริง = ตั้ง false แล้ว Publish
LuckConfig.XP_BOOSTER_DEV_ONLY = false -- 2026-12-01 ผู้ใช้: "เปิดให้หุ่น exp วางขายจริงได้แล้ว"
if LuckConfig.XP_BOOSTER_DEV_ONLY and not game:GetService("RunService"):IsStudio() then
	LuckConfig.BoosterTiers.xp = nil
end
-- สกินหุ่นตามเทศกาล: เปลี่ยนแค่หน้าตา (โมเดลตอนปัก/ตอนถือ/รูปในร้านและกระเป๋า + สีออร่า) ค่าโชค รัศมี อายุ ราคา และชื่อไอเทมเหมือนเดิม
-- แสดงเมื่อเทศกาลชื่อเดียวกันใน ReplicatedStorage.SeasonConfig ทำงานอยู่ (สวิตช์ Enabled + ช่วงวันอยู่ที่นั่น คุมทั้งสกินและของตกแต่ง) เซิร์ฟเวอร์เลือกสกินตอนใช้งานจริง ฝั่งผู้เล่นไม่ต้องรู้
-- Tiers[ระดับ].Template = ชื่อโมเดลใน ServerStorage.BoosterTemplates (จุดหมุนอยู่ที่ฐาน หน้าหันตาม LookVector เหมือนแม่แบบปกติ)
-- ลองดูใน Studio โดยไม่ต้องเปิด Enabled: ตั้ง Attribute DevForceSeason = "Halloween2026" บน ReplicatedStorage ก่อนกด Play (ดู SeasonConfig)
LuckConfig.BoosterSkins = {
	Christmas2026 = {
		Tiers = {
			-- 2026-12-01 สลับสกิน (CHRISTMAS_SCARECROW_SKIN_SWAP.md) ค่าโชค/รัศมี/ราคาเท่าเดิมทุกตัว
			-- หุ่นฟางดวงดี (เหรียญ) -> หุ่นฟางตัวเดิม ใส่เสื้อคลุมซานต้าเขียว + หมวกซานต้าเขียว ออร่าเขียวสลับขาว
			x50 = { Template = "ChristmasStrawSantaTemplate",
				AuraColor = Color3.fromRGB(90, 220, 120), AuraColor2 = Color3.fromRGB(255, 255, 255),
				SparkleRate = 3 },
			-- หุ่นทองคำนำโชค (Robux) -> ตุ๊กตาหิมะตัวใหญ่ (x1.15) แสงแดงสลับทอง (ออร่าสีรุ้งตอนปักยังเหมือนเดิม)
			x100 = { Template = "ChristmasSnowmanBigTemplate",
				AuraColor = Color3.fromRGB(255, 90, 80), AuraColor2 = Color3.fromRGB(255, 205, 90), NoBodyFx = false },
			-- หุ่น EXP -> ชุดซานต้าแดง + หมวกซานต้าแดง ออร่าแดงสลับขาว
			xp = { Template = "ChristmasXpSantaTemplate",
				AuraColor = Color3.fromRGB(230, 60, 60), AuraColor2 = Color3.fromRGB(255, 255, 255) },
		},
	},
	Halloween2026 = {
		Tiers = {
			-- หุ่นฟางดวงดี -> หุ่นฟางหัวฟักทองหมวกแม่มด ออร่าส้มสลับม่วง
			x50 = { Template = "HalloweenScarecrowTemplate",
				AuraColor = Color3.fromRGB(255, 150, 40), AuraColor2 = Color3.fromRGB(180, 100, 255),
				SparkleRate = 3 }, -- ประกายรอบตัวหุ่นตอนปัก (เม็ด/วินาที) ไม่ใส่ = ประกายแบบเดิมที่ออกเยอะ
			-- หุ่นทองคำนำโชค (โคลเวอร์) -> โคลเวอร์แม่มดน้อย หมวกม่วง ปีกค้างคาว ห้อยฟักทอง (ออร่าสีรุ้งตอนปักยังเหมือนเดิม สีนี้ใช้กับแสง/เอฟเฟกต์ตอนถือ)
			-- NoBodyFx = ปิดประกาย/เส้นขอบสีรุ้ง/ดาววนรอบตัวหุ่นตอนปัก (วงหิ่งห้อยบอกรัศมียังอยู่)
			x100 = { Template = "HalloweenCloverTemplate", AuraColor = Color3.fromRGB(180, 100, 255), NoBodyFx = false }, -- เปิดเอฟเฟกต์ไว้ก่อน (ผู้ใช้ขอ 2026-10-11) จะปิดให้ใส่ true
		},
	},
}

-- สกินที่กำลังแสดงอยู่ของหุ่นระดับนี้ (ไม่มี = nil ใช้หน้าตาปกติ) คืน { Template, AuraColor, AuraColor2 }, ชื่อสกิน
local SeasonConfig = require(script.Parent:WaitForChild("SeasonConfig"))
function LuckConfig.GetActiveBoosterSkin(tierId)
	tierId = LuckConfig.BoosterTiers[tierId] and tierId or LuckConfig.DEFAULT_BOOSTER_TIER
	for skinId, skin in pairs(LuckConfig.BoosterSkins) do
		local look = skin.Tiers[tierId]
		if look and SeasonConfig.IsActive(skinId) then
			return look, skinId
		end
	end
	return nil
end

-- หุ่นที่ไม่ได้ตั้ง Attribute "LuckMultiplier" ไว้ (เช่นหุ่นถาวร KernelCorn ที่วางไว้ในแมพ) ใช้ค่านี้
LuckConfig.DEFAULT_BOOSTER_LUCK = 20 -- เท่าหุ่นฟาง (ระดับ x50)
LuckConfig.DEFAULT_BOOSTER_RADIUS = 15

-- สัตว์เลี้ยงความสามารถ "นำโชค" (Lucky) ได้ค่าโชคตามความหายาก (คูณความอิ่ม หิวครึ่งหนึ่ง = โชคครึ่งเดียว)
-- ตัวไหนจะตั้งเองให้ใส่ Luck = <เลข> ใน PetDefinitions
LuckConfig.PetLuckByRarity = {
	Common = 2,
	Rare = 5,
	Legendary = 15,
	Secret = 20,
	Sultan = 20,
}

-- ปรับน้ำหนักตามค่าโชค: คุณภาพ i คูณ luck^((i-1)/4) (5 ดาวคูณเต็ม luck, 1 ดาวไม่คูณ)
-- ยิ่งโชคสูง ผลที่เพิ่มยิ่งน้อยลงเอง รายได้เฉลี่ยต่อต้นจึงไม่เกิน ~3 เท่าของปกติ ต่อให้หุ่นซ้อนกันเยอะแค่ไหน
function LuckConfig.ApplyLuck(luck)
	luck = math.max(1, luck or 1)
	local weights = {}
	local n = #LuckConfig.BASE_WEIGHTS
	for i, w in ipairs(LuckConfig.BASE_WEIGHTS) do
		weights[i] = w * luck ^ ((i - 1) / (n - 1))
	end
	return weights
end

-- โอกาสของแต่ละคุณภาพ (รวมกัน = 1) ไว้แสดงใน UI
function LuckConfig.GetChances(luck)
	local weights = LuckConfig.ApplyLuck(luck)
	local total = 0
	for _, w in ipairs(weights) do total += w end
	local chances = {}
	for i, w in ipairs(weights) do chances[i] = w / total end
	return chances
end

function LuckConfig.GetBoosterTier(tierId)
	return LuckConfig.BoosterTiers[tierId] or LuckConfig.BoosterTiers[LuckConfig.DEFAULT_BOOSTER_TIER]
end

-- หุ่นที่ปักอยู่ (Model ใน workspace.QualityBoosters) เป็นหุ่น EXP ไหม
function LuckConfig.IsXpBooster(model)
	local tier = LuckConfig.BoosterTiers[model:GetAttribute("BoosterTier")]
	return tier ~= nil and tier.Kind == "Xp"
end

-- ตัวคูณ XP ของผู้เล่น userId ที่ยืนอยู่ตำแหน่ง position (ไม่อยู่ในวง = 1) ใช้ได้ทั้งสองฝั่ง · คืน ตัวคูณ, หุ่นตัวที่ให้ค่านั้น
-- หุ่นของตัวเอง (OwnerUserId) = XpMult · หุ่นคนอื่น = XpMultOther · หลายวงเอาค่าสูงสุด (ไม่บวกกัน)
function LuckConfig.GetXpMultAt(position, userId)
	local folder = workspace:FindFirstChild("QualityBoosters")
	local best, bestModel = 1, nil
	if not (folder and typeof(position) == "Vector3") then return best, bestModel end
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and LuckConfig.IsXpBooster(model) then
			local tier = LuckConfig.BoosterTiers[model:GetAttribute("BoosterTier")]
			local radius = model:GetAttribute("BoostRadius") or tier.Radius
			local ok, pivot = pcall(function() return model:GetPivot().Position end)
			if ok and (position - pivot).Magnitude <= radius then
				local m = (model:GetAttribute("OwnerUserId") == userId) and tier.XpMult or tier.XpMultOther
				if (m or 1) > best then best, bestModel = m, model end
			end
		end
	end
	return best, bestModel
end

-- ค่าโชคจากหุ่นทุกตัวใน workspace.QualityBoosters ที่ position อยู่ในรัศมี (บวกกัน) ใช้ได้ทั้งสองฝั่ง
function LuckConfig.GetBoosterLuckAt(position)
	local folder = workspace:FindFirstChild("QualityBoosters")
	if not folder then return 0 end
	local total = 0
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and not LuckConfig.IsXpBooster(model) then -- หุ่น EXP ไม่ให้โชค (2026-11-19)
			local radius = model:GetAttribute("BoostRadius") or LuckConfig.DEFAULT_BOOSTER_RADIUS
			local ok, pivot = pcall(function() return model:GetPivot().Position end)
			if ok and (position - pivot).Magnitude <= radius then
				local tierId = model:GetAttribute("BoosterTier")
				local tier = tierId and LuckConfig.BoosterTiers[tierId]
				total += (tier and tier.Luck) or model:GetAttribute("LuckMultiplier") or LuckConfig.DEFAULT_BOOSTER_LUCK
			end
		end
	end
	return total
end

-- รวมค่าโชคทุกแหล่ง (ไม่มีเลย = x1) ส่ง player มาด้วย = คิดสิทธิ์ถาวรของผู้เล่นคนนั้น (แพ็กสุลต่าน: โชค x2)
local SultanConfig = require(script.Parent:WaitForChild("SultanConfig"))
LuckConfig.HUG_LUCK_MULT = 1.1 -- กอดซุกซน: โชค +10%
LuckConfig.LANTERN_LUCK_MULT = 1.3 -- แขวนโคม: โชค +30%
LuckConfig.SEAT_LUCK_MAX = 1.2 -- นั่งที่นั่งนำโชค (ศาลากระทงกลางน้ำ): โชคสูงสุด +20%
function LuckConfig.Combine(boosterLuck, petLuck, player)
	local luck = math.max(1, (boosterLuck or 0) + (petLuck or 0))
	if player and player:GetAttribute("IsSultan") == true then
		luck *= SultanConfig.LUCK_MULT
	end
	-- กอดซุกซน (2026-10-22 ZukzonService): เจ้าของได้โชค x1.1 จนถึงเวลา Attribute "HugLuckUntil" (เวลาเซิร์ฟเวอร์ GetServerTimeNow)
	local hugUntil = player and player:GetAttribute("HugLuckUntil")
	if type(hugUntil) == "number" and hugUntil > workspace:GetServerTimeNow() then
		luck *= LuckConfig.HUG_LUCK_MULT
	end
	-- แขวนโคมลอยกระทง (2026-11-11 KrathongService): โชค x1.3 จนถึงเวลา Attribute "LanternLuckUntil" (เวลาเซิร์ฟเวอร์ GetServerTimeNow)
	local lanternUntil = player and player:GetAttribute("LanternLuckUntil")
	if type(lanternUntil) == "number" and lanternUntil > workspace:GetServerTimeNow() then
		luck *= LuckConfig.LANTERN_LUCK_MULT
	end
	-- ที่นั่งนำโชค (2026-11-12 FurnitureService): นั่งอยู่บนชิ้นที่มี MountConfig.Furniture[..].SeatLuck = Attribute "SeatLuckMult" ลุก = ลบ
	local seatLuck = player and player:GetAttribute("SeatLuckMult")
	if type(seatLuck) == "number" and seatLuck > 1 then
		luck *= math.min(seatLuck, LuckConfig.SEAT_LUCK_MAX)
	end
	return luck
end

-- แสดงค่าโชคแบบอ่านง่าย เช่น 70 -> "x70", 12.5 -> "x12.5"
function LuckConfig.Format(luck)
	local rounded = math.floor(luck * 10 + 0.5) / 10
	if rounded == math.floor(rounded) then
		return "x" .. tostring(math.floor(rounded))
	end
	return "x" .. tostring(rounded)
end

return LuckConfig
