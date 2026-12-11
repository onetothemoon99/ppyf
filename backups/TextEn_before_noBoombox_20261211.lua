-- BACKUP of game.ServerScriptService.TextEn (ModuleScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: paste everything below this header into its Source
-- TextEn: แปลข้อความไทยที่ server ส่งให้ผู้เล่น เป็นอังกฤษ สำหรับผู้เล่นภาษาอังกฤษ (2026-11-23 i18n เฟส 1)
-- ใช้ที่จุดส่งข้อความจุดเดียว (notify / ผล RemoteFunction) ไม่ต้องแก้ทุกบรรทัด:
--   local TextEn = require(ServerScriptService.TextEn)
--   text = TextEn.For(player, text)            -- ผู้เล่นไทย = คืนข้อความเดิม
--   result = TextEn.Result(player, result)     -- แปล result.message ในตารางผลลัพธ์
-- หาแบบตรงตัวใน EXACT ก่อน แล้วลอง PATTERNS (รูปแบบ Lua ต้อง escape ( ) . + - % ในข้อความ) ไม่เจอ = คืนข้อความไทยเดิม
-- ข้อความใหม่ที่ส่งผ่านสคริปต์ที่ต่อกับ TextEn ต้องเพิ่มคำแปลที่นี่ (หรือใช้ L(player, th, en) ตรงๆ ก็ได้)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))

local TextEn = {}

-- ============ ชื่อของ (สัตว์เลี้ยง / สัตว์ขี่ / เบ็ด / ตั๋ว) ไทย -> อังกฤษ สร้างครั้งแรกที่ใช้ ============
local NAMES = nil
local EXTRA_NAMES = {
	["ตั๋วธรรมดา"] = "Normal Ticket", ["ตั๋วพรีเมียม"] = "Premium Ticket", ["ตั๋วสุ่ม"] = "Gacha Ticket",
	["เบ็ดผีเสื้อ"] = "Butterfly Rod", ["เบ็ดผึ้งน้อย"] = "Little Bee Rod",
	["เพื่อน"] = "a friend",
	["ชามอาหารอัตโนมัติ"] = "Auto Food Bowl", ["แพ็กสุลต่าน"] = "Sultan Pack",
	["หุ่นทองคำนำโชค"] = "Golden Lucky Scarecrow", ["ช่องสัตว์ +1"] = "Pet Slot +1",
	["แพ็กไม้กวาด"] = "Broom Pack", ["แพ็กไม้กวาดแมวเหมียว"] = "Witch Cat Broom Pack", ["แพ็ก"] = "the pack",
	["ลามะ"] = "the llama", ["ของขวัญ"] = "the gift", ["โค้ดโปรโมชัน"] = "a promo code",
	["มิวสิกบ็อกซ์เพนกวิน"] = "Penguin Music Box",
	["อรพร"] = "Oraporn", -- กิจกรรมวันเกิด (BirthdayEventConfig.HonoreeTitle)
}
local function addName(th, en)
	if type(th) == "string" and type(en) == "string" and th ~= "" and en ~= "" and NAMES[th] == nil then NAMES[th] = en end
end
local function buildNames()
	NAMES = {}
	for th, en in pairs(EXTRA_NAMES) do NAMES[th] = en end
	pcall(function()
		for _, d in pairs(require(ServerScriptService.PetSystem.PetDefinitions)) do
			if type(d) == "table" then addName(d.DisplayName, d.DisplayNameEn) end
		end
	end)
	pcall(function()
		local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))
		local function scan(t, depth)
			if depth > 3 then return end
			for _, v in pairs(t) do
				if type(v) == "table" then
					addName(v.DisplayName, v.DisplayNameEn)
					scan(v, depth + 1)
				end
			end
		end
		scan(MountConfig, 0)
	end)
	pcall(function()
		local FishingConfig = require(ReplicatedStorage:WaitForChild("FishingConfig"))
		for _, r in pairs(FishingConfig.Rods or {}) do
			if type(r) == "table" then addName(r.DisplayName, r.DisplayNameEn) end
		end
	end)
end

-- ชื่อไทย -> อังกฤษ (ตัดช่องว่างหัวท้าย ไม่รู้จัก = คืนชื่อเดิม)
function TextEn.Name(th)
	if type(th) ~= "string" then return th end
	if not NAMES then buildNames() end
	local s = th:match("^%s*(.-)%s*$")
	return NAMES[s] or s
end
local N = TextEn.Name

-- ============ ข้อความตรงตัว ============
local EXACT = {
	-- ทั่วไป
	["คำขอไม่ถูกต้อง"] = "Invalid request",
	["ยังโหลดไม่เสร็จ"] = "Still loading",
	["ข้อมูลยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Data is still loading, please try again",
	["กำลังทำรายการก่อนหน้าอยู่"] = "Still processing your last request",
	["กำลังทำรายการก่อนหน้าอยู่ รอสักครู่"] = "Still processing your last request, please wait",
	["เกิดข้อผิดพลาด ลองใหม่อีกครั้ง"] = "Something went wrong, please try again",
	["ระบบบันทึกขัดข้อง ลองใหม่อีกครั้ง"] = "Save error, please try again",
	["ระบบบันทึกไม่ตอบสนอง ลองใหม่อีกครั้ง"] = "Saving didn't respond, please try again",
	["บันทึกไม่สำเร็จ ลองใหม่อีกครั้ง"] = "Save failed, please try again",
	["ใจเย็นๆ รออีกนิดนะ"] = "Slow down, wait a moment",
	["จำนวนไม่ถูกต้อง"] = "Invalid amount",
	["ไม่รู้จักสัตว์ตัวนี้"] = "Unknown pet",
	["เหรียญไม่พอ"] = "Not enough coins",
	["ยังโหลดเหรียญไม่เสร็จ"] = "Coins are still loading",
	["ทำรายการไม่สำเร็จ"] = "Action failed",
	-- ส่งของขวัญให้เพื่อน (ใช้หลายสคริปต์ของขวัญ)
	["ยังไม่เปิดให้ส่งของขวัญ เร็วๆ นี้ ✨"] = "Gifting isn't open yet, coming soon ✨",
	["ส่งให้ตัวเองไม่ได้"] = "You can't gift yourself",
	["ข้อมูลของเพื่อนยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Your friend's data is still loading, please try again",
	["เพื่อนไม่ได้อยู่ในเซิร์ฟเวอร์นี้แล้ว"] = "Your friend is no longer in this server",
	-- แลกโค้ด (SultanService)
	["โค้ดแจกเงินใช้ได้ในเกมจริงเท่านั้น"] = "Coin codes only work in the live game",
	["ระบบตรวจสอบโค้ดขัดข้อง ลองใหม่อีกครั้ง"] = "Code check error, please try again",
	["ตรวจสอบโค้ดไม่สำเร็จ ลองใหม่อีกครั้ง"] = "Couldn't check the code, please try again",
	["โค้ดนี้หมดอายุแล้ว"] = "This code has expired",
	["โค้ดนี้ถูกใช้ไปแล้ว"] = "This code has already been used",
	["บัญชีนี้ใช้โค้ดนี้ไปแล้ว"] = "This account already used this code",
	["คุณใช้โค้ดนี้ไปแล้ว"] = "You already used this code",
	["ไม่พบโค้ดนี้"] = "Code not found",
	["รูปแบบโค้ดไม่ถูกต้อง"] = "Invalid code format",
	["ลองโค้ดครบ 5 ครั้งแล้ว กรุณารอ 1 นาที"] = "You tried 5 codes, please wait 1 minute",
	["กำลังตรวจโค้ดอยู่ รอสักครู่นะ"] = "Checking a code, please wait",
	["ข้อมูลเหรียญยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Coins are still loading, please try again",
	["ไม่พบข้อมูลเหรียญ ลองใหม่อีกครั้ง"] = "Coin data not found, please try again",
	["บันทึกการใช้โค้ดไม่สำเร็จ ลองใหม่อีกครั้ง"] = "Couldn't save the code use, please try again",
	["บันทึกรางวัลไม่สำเร็จ ลองใช้โค้ดเดิมอีกครั้ง"] = "Couldn't save the reward, try the same code again",
	["ส่งรางวัลไม่สำเร็จ ลองใช้โค้ดเดิมอีกครั้ง"] = "Couldn't give the reward, try the same code again",
	["ระบบส่งรางวัลยังไม่พร้อม ลองใช้โค้ดเดิมอีกครั้ง"] = "Rewards aren't ready yet, try the same code again",
	["ระบบส่งรางวัลยังไม่พร้อม ลองใหม่อีกครั้ง"] = "Rewards aren't ready yet, please try again",
	["ส่งตั๋วไม่สำเร็จ ลองใช้โค้ดเดิมอีกครั้ง"] = "Couldn't give the tickets, try the same code again",
	["ตรวจสอบเบ็ดไม่สำเร็จ ลองใหม่อีกครั้ง"] = "Couldn't check your rods, please try again",
	["กำลังตรวจสอบช่องสัตว์ ลองใหม่อีกครั้ง"] = "Checking your pet slots, please try again",
	["บัญชีนี้มีช่องสัตว์ +1 อยู่แล้ว โค้ดนี้ยังไม่ถูกใช้ เก็บไว้ให้เพื่อนได้นะ"] = "This account already has the +1 pet slot. The code wasn't used, save it for a friend",
	["กำลังโหลดข้อมูลสัตว์เลี้ยง ลองใหม่อีกครั้ง"] = "Pet data is loading, please try again",
	["แม่มดน้อยยังไม่เปิด ใช้โค้ดนี้ได้ตั้งแต่เทศกาลฮาโลวีนเริ่ม 🎃 โค้ดยังไม่ถูกใช้"] = "Little Witch isn't out yet, use this code once Halloween starts 🎃 The code wasn't used",
	["กำลังโหลดข้อมูลสัตว์ขี่ ลองใหม่อีกครั้ง"] = "Mount data is loading, please try again",
	["ระบบสัตว์ขี่ยังไม่เปิด โค้ดนี้ยังไม่ถูกใช้"] = "Mounts aren't open yet. The code wasn't used",
	["คุณใช้โค้ดนี้ไปแล้ว ลามะอยู่ในตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่แล้ว"] = "You already used this code. The llama is in the Decor Cabinet 🗄️, 🐴 Mounts tab",
	["บัญชีนี้มีลามะอยู่แล้ว โค้ดนี้ยังไม่ถูกใช้ เก็บไว้ให้เพื่อนได้นะ"] = "This account already has the llama. The code wasn't used, save it for a friend",
	["ข้อมูลเงิน/กระเป๋ายังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Coins/bag are still loading, please try again",
	["กำลังโหลดข้อมูลฟาร์มไก่ ลองใหม่อีกครั้ง โค้ดนี้ยังไม่ถูกใช้"] = "Chicken farm data is loading, please try again. The code wasn't used",
	["คุณมีระบบให้อาหารไก่อัตโนมัติอยู่แล้ว ไม่ต้องใช้โค้ดนี้ เก็บไว้ให้เพื่อนได้นะ"] = "You already have Chicken Auto-Feed. No need for this code, save it for a friend",
	["บัญชีนี้มีสิทธิ์สุลต่านอยู่แล้ว"] = "This account already has Sultan perks",
	["กำลังตรวจสอบสิทธิ์สุลต่าน ลองใหม่อีกครั้ง"] = "Checking Sultan perks, please try again",
	["บันทึกสิทธิ์ไม่สำเร็จ โค้ดนี้ยังใช้ซ้ำได้กับบัญชีเดิม"] = "Couldn't save the perks. You can use this code again on this account",
	["ต้องมีแพ็กสุลต่านก่อน"] = "You need the Sultan Pack first",
	["🎉 แลกสำเร็จ! ได้รับ Boombox ถาวรแล้ว"] = "🎉 Redeemed! You got a permanent Boombox",
	["🎉 แลกสำเร็จ! ได้รับชามอาหารอัตโนมัติถาวรแล้ว"] = "🎉 Redeemed! You got a permanent Auto Food Bowl",
	["🍀 แลกสำเร็จ! ได้รับหุ่นทองคำนำโชค x100 จำนวน 50 อันแล้ว"] = "🍀 Redeemed! You got 50 Golden Lucky Scarecrows (x100)",
	["🦙 แลกสำเร็จ! ได้รับลามะไม่ใช่ลามะถาวรแล้ว ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่"] = "🦙 Redeemed! The Never-Goodbye Llama is yours for good. Ride it from the Decor Cabinet 🗄️, 🐴 Mounts tab",
	["🌱 แลกสำเร็จ! ได้รับแปลงปลูก +60 ช่องถาวรแล้ว"] = "🌱 Redeemed! You got +60 planting slots for good",
	["🤖 แลกสำเร็จ! ได้รับระบบให้อาหารไก่อัตโนมัติถาวรแล้ว รางเหลือน้อย = เทถุงอาหารจากกระเป๋าให้เอง"] = "🤖 Redeemed! Chicken Auto-Feed is yours for good. When the trough runs low, it pours feed from your bag",
	["🎉 แลกสำเร็จ! ได้รับสิทธิ์สุลต่านเต็มแพ็กถาวรแล้ว"] = "🎉 Redeemed! The full Sultan Pack is yours for good",
	-- จุดเกิด (LastPosition) 2026-11-25
	["🏠 กลับจุดเกิดแล้ว"] = "🏠 Back at the spawn point",
	["🏝️ เกาะปรับใหม่แล้ว เริ่มที่จุดเกิดนะ"] = "🏝️ The island was redesigned, starting at the spawn point",
	["📍 กลับมาที่เดิมตอนออกเกม · อยากกลับจุดเกิด กด Reset 2 ครั้งติดกัน"] = "📍 Back where you left off · To go to spawn, press Reset twice in a row",
	["ยังโหลดสมุดไม่เสร็จ ลองใหม่อีกครั้ง"] = "The fish book is still loading, please try again", -- FishIndex
	-- กิจกรรมวันเกิด (BirthdayEventService) 2026-11-25
	["กิจกรรมหมดเวลาแล้ว"] = "The event has ended",
	["ยังโหลดข้อมูลไม่เสร็จ ลองกดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Still loading, press claim at the gift box again",
	["บันทึกไม่สำเร็จ กดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Save failed, press claim at the gift box again",
	["คุณรับรางวัลกิจกรรมนี้ไปแล้ว"] = "You already claimed this event reward",
	["ส่งตั๋วไม่สำเร็จ กดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Couldn't give the tickets, press claim at the gift box again",
	["ส่งโควต้าไม่สำเร็จ กดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Couldn't give the quota, press claim at the gift box again",
	["ส่ง VIP ไม่สำเร็จ กดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Couldn't give VIP, press claim at the gift box again",
	["กำลังส่งรางวัล..."] = "Sending your reward...",
	["ระบบขัดข้อง กดรับรางวัลที่กล่องของขวัญอีกครั้ง"] = "Something went wrong, press claim at the gift box again",
	["ทำภารกิจให้ครบก่อนนะ"] = "Finish the quest first",
	-- สคริปต์ของขวัญ (เฟส 2): PetSlotGift / MountGift / MountBundleShop / PremiumPetGift / ScarecrowGhostGift / LuckBoosterGift / NineTailFoxGift / BoomboxGift
	["ส่งให้ตัวเองไม่ได้ (ซื้อให้ตัวเองได้ที่ร้านสุดพิเศษ)"] = "You can't gift yourself (buy it for yourself in the Special Shop)",
	["กระเป๋าของเพื่อนยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Your friend's bag is still loading, please try again",
	["ข้อมูลสัตว์ขี่ของเพื่อนยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Your friend's mount data is still loading, please try again",
	["ข้อมูลสัตว์เลี้ยงของเพื่อนยังโหลดไม่เสร็จ ลองใหม่อีกครั้ง"] = "Your friend's pet data is still loading, please try again",
	["ส่งให้ตัวเองไม่ได้ (ซื้อโควต้าให้ตัวเองได้ที่ร้านสุดพิเศษ)"] = "You can't gift yourself (buy quota for yourself in the Special Shop)",
	["แม่มดน้อยยังไม่เปิด (มาพร้อมเทศกาลฮาโลวีน)"] = "Little Witch isn't out yet (comes with Halloween)",
	-- รางวัลเข้าร่วมชุมชน (CommunityReward)
	["รับรางวัลเข้าร่วมชุมชนไปแล้ว ขอบคุณที่เป็นส่วนหนึ่งของเรา 💖"] = "You already claimed the community reward. Thanks for being part of us 💖",
	["ตรวจสอบการเข้ากลุ่มไม่สำเร็จ ลองใหม่อีกครั้ง"] = "Couldn't check the group membership, please try again",
	["ยังไม่ได้เข้ากลุ่ม กด \"เข้าร่วม\" ในหน้าต่างของ Roblox ก่อนนะ"] = "You haven't joined the group yet. Press \"Join\" in the Roblox window first",
	["บัญชีนี้รับรางวัลเข้าร่วมชุมชนไปแล้ว"] = "This account already claimed the community reward",
	["ส่งตั๋วไม่สำเร็จ ลองกดรับใหม่อีกครั้ง"] = "Couldn't give the tickets, please press claim again",
	["กำลังตรวจสอบ รอสักครู่"] = "Checking, please wait",
	["รอสักครู่แล้วลองใหม่"] = "Wait a moment and try again",
	-- สัตว์เลี้ยง: ตัวซ้ำ / เศษวิญญาณ (PetOwnership ผ่าน GachaService)
	["ตัวซ้ำไม่พอ"] = "Not enough duplicates",
	["เลเวลเต็มแล้ว (แลกตัวซ้ำเป็นเศษได้)"] = "Already max level (you can turn duplicates into shards)",
	["ตัวนี้แลกด้วยเศษไม่ได้"] = "This pet can't be exchanged for shards",
	["ตัวนี้เลเวลเต็มแล้ว"] = "This pet is already max level",
	["ตัวนี้อัพเลเวลด้วยเศษไม่ได้"] = "This pet can't be leveled up with shards",
	["ไม่สามารถอัพเลเวลได้ (ยังไม่มีสัตว์ตัวนี้)"] = "Can't level up (you don't have this pet yet)",
	-- สัตว์ขี่ (MountService / MountGachaService / MountOwnership)
	["จำนวนครั้งไม่ถูกต้อง"] = "Invalid roll count",
	["ยังโหลดเหรียญไม่เสร็จ ลองใหม่อีกครั้ง"] = "Coins are still loading, please try again",
	["ยังโหลดข้อมูลสัตว์ขี่ไม่เสร็จ ลองใหม่อีกครั้ง"] = "Mount data is still loading, please try again",
	["ยังโหลดกระเป๋าไม่เสร็จ ลองใหม่อีกครั้ง"] = "Your bag is still loading, please try again",
	["ตู้ยังไม่พร้อม"] = "The machine isn't ready yet",
	["ระบบบันทึกขัดข้อง ลองใหม่อีกครั้ง (คืนเหรียญแล้ว)"] = "Save error, please try again (coins refunded)",
	["ตู้สุ่มสัตว์ขี่ยังไม่เปิด"] = "The mount gacha isn't open yet",
	["ระบบสัตว์ขี่ยังไม่เปิด"] = "Mounts aren't open yet",
	["ตู้นี้ไม่มีระบบแลกแล้ว"] = "This machine no longer has exchanges",
	["ไม่รู้จักสัตว์ขี่ตัวนี้"] = "Unknown mount",
	["ยังไม่มีสัตว์ขี่ตัวนี้"] = "You don't have this mount yet",
	["ตัวละครยังไม่พร้อม"] = "Your character isn't ready yet",
	["ลุกจากที่นั่งก่อนนะ"] = "Get up from your seat first",
	["ตอนถูกแบกขี่ไม่ได้"] = "You can't ride while being carried",
	["อยู่บนเวทีมวย ขี่ไม่ได้นะ"] = "You can't ride in the boxing ring",
	["ข้อมูลสัตว์ขี่ยังโหลดไม่เสร็จ"] = "Mount data is still loading",
	["ยังไม่มีสัตว์ขี่ ไปสุ่มที่ตู้สุ่มสัตว์ขี่ก่อนนะ"] = "You don't have a mount yet. Roll at the mount gacha first",
	["ยังไม่มีของแต่งชิ้นนี้"] = "You don't have this accessory yet",
	["แลกตัวนี้ไม่ได้"] = "This mount can't be exchanged",
	["แลกไม่สำเร็จ"] = "Exchange failed",
	["มีสัตว์ขี่ตัวนี้แล้ว"] = "You already have this mount",
	-- ชามอาหารอัตโนมัติ (AutoFeeder)
	["🥣 อาหารในชามอัตโนมัติหมดแล้ว! เติมอาหารสัตว์ได้ที่ปุ่ม 🥣 ด้านขวาของจอ"] = "🥣 The Auto Food Bowl is empty! Refill pet food with the 🥣 button on the right of the screen",
	["ไม่มีอาหารสัตว์ในกระเป๋า ทำได้ที่เครื่องทำอาหารสัตว์"] = "No pet food in your bag. Make some at the pet food machine",
	["ชามว่างอยู่"] = "The bowl is empty",
	["กระเป๋ายังไม่พร้อม รอสักครู่แล้วลองใหม่"] = "Your bag isn't ready yet, wait a moment and try again",
	["ใส่กระเป๋าไม่ได้ อาหารยังอยู่ในชาม ลองใหม่อีกครั้ง"] = "Couldn't put it in your bag, the food is still in the bowl. Please try again",
	["ค่าไม่ถูกต้อง"] = "Invalid value",
	["ยังโหลดข้อมูลชามไม่เสร็จ ลองใหม่อีกครั้ง"] = "Bowl data is still loading, please try again",
	["ต้องมีชามอาหารอัตโนมัติก่อน (Game Pass)"] = "You need the Auto Food Bowl first (Game Pass)",
	["🥣 ขอบคุณที่ซื้อชามอาหารอัตโนมัติ! เติมอาหารสัตว์ได้ที่ปุ่ม 🥣 ด้านขวาของจอ"] = "🥣 Thanks for buying the Auto Food Bowl! Refill pet food with the 🥣 button on the right of the screen",
	["🥣 แลกโค้ดสำเร็จ! ได้รับชามอาหารอัตโนมัติถาวรแล้ว"] = "🥣 Code redeemed! The Auto Food Bowl is yours for good",
	-- สุลต่าน (แจ้งเตือน)
	["🔥 ได้ \"มังกรแดงสุลต่าน\" แล้ว! เปิดเมนูสัตว์เลี้ยง 🐾 เพื่อพาออกมาบินเคียงข้าง"] = "🔥 You got the \"Red Dragon Sultan\"! Open the pet menu 🐾 to have it fly beside you",
	["👑 ยินดีต้อนรับท่านสุลต่าน! ได้สิทธิ์ VIP ทั้งหมด + ของขวัญกำลังมา"] = "👑 Welcome, Sultan! You get all VIP perks, and your gifts are on the way",
}

-- ============ รูปแบบ (มีตัวเลข/ชื่อปน) คืนสตริง (ใช้ %1 %2) หรือฟังก์ชัน ============
local PATTERNS = {
	-- จุดเกิด (LastPosition) / รางวัลเวลาเล่น (PlaytimeRewards) / วันเกิด 2026-11-25
	{ "^📍 เกิดที่(.-) · อยากกลับจุดเกิด กด Reset อีกครั้งภายใน (%d+) วิ$", function(where, sec)
		local w = where == "แปลงปลูกใกล้น้ำที่สุด" and "at the planting plot nearest the water" or "where you were last"
		return "📍 Spawned " .. w .. " · To go to spawn, press Reset again within " .. sec .. "s"
	end },
	{ "^(%S+) ได้(.-)ฟรีจากเวลาเล่น! %(วันนี้ (%d+)/(%d+)%) มีอยู่ (%d+) ใบ$", function(icon, ticket, a, b, n)
		return icon .. " Free " .. N(ticket) .. " from playtime! (today " .. a .. "/" .. b .. ") You have " .. n
	end },
	{ "^⏰ ออนไลน์ครบ (%d+) นาทีวันนี้ รับ 💰 (%d+) เหรียญ!$", "⏰ %1 minutes online today, here's 💰 %2 coins!" },
	{ "^🎂 (.-)สำเร็จกิจกรรม(.-)วันเกิด! (.-): (.+)$", function(test, who, _, rest)
		rest = rest:gsub("🎫 ตั๋วสุ่มพรีเมียม", "🎫 Premium Ticket"):gsub("🎫 ตั๋วพรีเมียม", "🎫 Premium Ticket")
			:gsub("🎟️ ตั๋วสุ่มสัตว์", "🎟️ Pet gacha ticket") -- 2026-12-08 เลิกตั๋วพรีเมียม
			:gsub("🌱 โควต้าปลูก", "🌱 Planting quota"):gsub("🌱 โควต้า", "🌱 Quota"):gsub("(%d+) เหรียญ", "%1 coins")
			:gsub("VIP ถาวร", "VIP forever"):gsub("%(มี VIP แล้ว%)", "(already VIP)"):gsub("%(ไม่ให้ของจริง%)", "(not real)")
		return "🎂 " .. (test ~= "" and "[Test] " or "") .. N(who) .. "'s birthday event complete! You got: " .. rest
	end },
	-- ของขวัญโควต้าปลูก (PlantingSystem) ต้องอยู่ก่อนรูปแบบกว้าง "เปิดหน้าชำระเงินแล้ว" / "ส่ง...ให้"
	{ "^เปิดหน้าชำระเงินแล้ว: โควต้าปลูก %+(%d+) สำหรับ (.+)$", "Checkout opened: Planting Quota +%1 for %2" },
	{ "^🎁 ส่งโควต้าปลูก %+(%d+) ให้ (.+) เรียบร้อยแล้ว ขอบคุณที่แบ่งปัน 💖$", "🎁 Planting Quota +%1 sent to %2. Thanks for sharing 💖" },
	{ "^🎁 (%S+) ส่งโควต้าปลูก %+(%d+) ให้คุณเป็นของขวัญ! ปลูกได้สูงสุด (%d+) ต้นแล้ว 🌱$", "🎁 %1 gifted you Planting Quota +%2! You can now plant up to %3 crops 🌱" },
	-- ส่งของขวัญ
	{ "^(.+) มี VIP อยู่แล้ว$", "%1 already has VIP" },
	{ "^(.+) เป็นสุลต่านอยู่แล้ว$", "%1 is already a Sultan" },
	{ "^%(Studio%) จำลองการซื้อของขวัญให้ (.+)$", "(Studio) Simulated gift purchase for %1" },
	{ "^เปิดหน้าชำระเงินแล้ว: แพ็กสุลต่านสำหรับ (.+)$", "Checkout opened: Sultan Pack for %1" },
	{ "^🎁 (.+) ส่งแพ็กสุลต่านให้คุณเป็นของขวัญ! ได้สิทธิ์สุลต่านครบทุกอย่าง 👑$", "🎁 %1 gifted you the Sultan Pack! You get every Sultan perk 👑" },
	{ "^🎁 ส่งแพ็กสุลต่านให้ (.+) เรียบร้อยแล้ว ขอบคุณที่ใจดี 💖$", "🎁 Sultan Pack sent to %1. Thank you for your kindness 💖" },
	{ "^🎁 คุณได้รับแพ็กสุลต่านเป็นของขวัญจาก (.+)! 👑$", function(who) return "🎁 You got the Sultan Pack as a gift from " .. N(who) .. "! 👑" end },
	-- ส่งของขวัญแบบทั่วไป (ชื่อของแปลด้วย TextEn.Name)
	{ "^เปิดหน้าชำระเงินแล้ว: (.-)สำหรับ (.+)$", function(item, who) return "Checkout opened: " .. N(item) .. " for " .. who end },
	-- สัตว์เลี้ยง: ตัวซ้ำ / เศษวิญญาณ
	{ "^💠 ได้เศษวิญญาณ %+(%d+)$", "💠 +%1 Spirit Shards" },
	{ "^เศษวิญญาณไม่พอ %(ต้องใช้ (%d+)%)$", "Not enough Spirit Shards (need %1)" },
	{ "^🎉 ได้ (.+) แล้ว!$", function(pet) return "🎉 You got " .. N(pet) .. "!" end },
	{ "^⬆️ ตัวซ้ำที่เก็บไว้ถูกนำไปอัปเลเวลแล้ว: (.+)$", function(list)
		list = list:gsub("%s*([^,]-) Lv%.(%d+)", function(pet, lv) return " " .. N(pet) .. " Lv." .. lv end)
		return "⬆️ Your saved duplicates were used to level up:" .. list
	end },
	-- เหรียญ/เกือกม้าไม่พอ
	{ "^เหรียญไม่พอ %(ต้องใช้ ([%d,]+)%)$", "Not enough coins (need %1)" },
	{ "^เกือกม้าไม่พอ %(ต้องใช้ ([%d,]+)%)$", "Not enough horseshoes (need %1)" },
	-- ชามอาหารอัตโนมัติ (AutoFeeder)
	{ "^🥣 อาหารในชามเหลือ (%d+) ถุง ใกล้หมดแล้ว$", "🥣 Only %1 bags left in the bowl, almost empty" },
	{ "^ชามเต็มแล้ว %((%d+) ถุง%)$", "The bowl is full (%1 bags)" },
	{ "^🥣 เติมอาหารลงชามแล้ว (%d+) ถุง$", "🥣 Added %1 bags to the bowl" },
	{ "^นำอาหารออกจากชามแล้ว (%d+) ถุง$", "Took %1 bags out of the bowl" },
	{ "^(.+) มีชามอาหารอัตโนมัติอยู่แล้ว$", "%1 already has the Auto Food Bowl" },
	{ "^🥣 (.+) ส่งชามอาหารอัตโนมัติให้คุณเป็นของขวัญ! เติมอาหารสัตว์ได้ที่ชามในเมนูสัตว์เลี้ยง 🐾$", "🥣 %1 gifted you the Auto Food Bowl! Refill it from the bowl in the pet menu 🐾" },
	{ "^🥣 ส่งชามอาหารอัตโนมัติให้ (.+) เรียบร้อยแล้ว ขอบคุณที่แบ่งปัน 💖$", "🥣 Auto Food Bowl sent to %1. Thanks for sharing 💖" },
	{ "^🥣 คุณได้รับชามอาหารอัตโนมัติเป็นของขวัญจาก (.+)! เติมอาหารสัตว์ได้ที่ชามในเมนูสัตว์เลี้ยง 🐾$", function(who) return "🥣 You got the Auto Food Bowl as a gift from " .. N(who) .. "! Refill it from the bowl in the pet menu 🐾" end },
	-- สุลต่าน: ของขวัญ
	{ "^👑 ของขวัญสุลต่าน: 🎟️ ตั๋วธรรมดา (%d+) ใบ · 💰 (%S+) เหรียญ · 🍀 หุ่นทองคำนำโชค %(x(%d+)%) (%d+) อัน$",
		"👑 Sultan gift: 🎟️ %1 Normal Tickets · 💰 %2 coins · 🍀 %4 Golden Lucky Scarecrows (x%3)" },
	{ "^👑 ของขวัญรายวันสุลต่าน: 💎 ตั๋วพรีเมียม %+(%d+)$", "👑 Sultan daily gift: 💎 +%1 Premium Tickets" },
	-- แลกโค้ด
	{ "^🎉 แลกสำเร็จ! ได้รับ (%S+) เหรียญ$", "🎉 Redeemed! You got %1 coins" },
	{ "^คุณใช้โค้ดนี้ไปแล้ว (.-)อยู่ในแถบไอเทมของคุณแล้ว$", function(rod) return "You already used this code. The " .. N(rod) .. " is in your item bar" end },
	{ "^บัญชีนี้มี(.-)อยู่แล้ว โค้ดนี้ยังไม่ถูกใช้ เก็บไว้ให้เพื่อนได้นะ$", function(item) return "This account already has the " .. N(item) .. ". The code wasn't used, save it for a friend" end },
	{ "^🎉 แลกสำเร็จ! ได้รับ(.-)ถาวรแล้ว อยู่ในแถบไอเทม 🎣$", function(rod) return "🎉 Redeemed! The " .. N(rod) .. " is yours for good, it's in your item bar 🎣" end },
	{ "^คุณใช้โค้ดนี้ไปแล้ว พาสัตว์ออกมาได้ (%d+) ตัวแล้ว$", "You already used this code. You can bring out %1 pets" },
	{ "^🎉 แลกสำเร็จ! ได้รับช่องสัตว์ %+1 ถาวร พาสัตว์ออกมาได้ (%d+) ตัวพร้อมกันแล้ว 🐾$", "🎉 Redeemed! +1 pet slot for good. You can bring out %1 pets at once 🐾" },
	{ "^(.-)ของคุณเลเวลเต็มแล้ว โค้ดนี้ยังไม่ถูกใช้ เก็บไว้ให้เพื่อนได้นะ$", function(pet) return "Your " .. N(pet) .. " is already max level. The code wasn't used, save it for a friend" end },
	{ "^(.-)ของคุณเลเวลเต็มแล้ว ไม่ต้องใช้โค้ดนี้ เก็บไว้ให้เพื่อนได้นะ$", function(pet) return "Your " .. N(pet) .. " is already max level. No need for this code, save it for a friend" end },
	{ "^(%S+) แลกสำเร็จ! ได้รับ(.-)แล้ว %(มีอยู่แล้ว = %+1 เลเวล%) ดูได้ที่เมนูสัตว์เลี้ยง 🐾$", function(icon, pet) return icon .. " Redeemed! You got " .. N(pet) .. " (already owned = +1 level). See the pet menu 🐾" end },
	{ "^(%S+) แลกสำเร็จ! ได้รับ(.-) Lv%.(%d+) %(เลเวลเต็ม%) ดูได้ที่เมนูสัตว์เลี้ยง 🐾$", function(icon, pet, lv) return icon .. " Redeemed! You got " .. N(pet) .. " Lv." .. lv .. " (max level). See the pet menu 🐾" end },
	{ "^🎉 แลกสำเร็จ! ได้รับ (.-) (%d+) ใบ ไปสุ่มที่ตู้สุ่มสัตว์เลี้ยงได้เลย$", function(ticket, n)
		local icon, name = ticket:match("^(%S+) (.+)$")
		ticket = icon and (icon .. " " .. N(name)) or N(ticket)
		return "🎉 Redeemed! You got " .. n .. " × " .. ticket .. ". Go roll at the pet gacha machine"
	end },
	{ "^⚡ แลกสำเร็จ! ได้รับคูปองฟักไข่ทันที (%d+) ใบ ใช้ได้ที่ตู้ฟักในฟาร์มไก่$", "⚡ Redeemed! You got %1 instant-hatch coupons. Use them at the incubator in the chicken farm" },
	-- รางวัลหลายอย่าง "🎉 แลกสำเร็จ! ได้รับ A · B" (ไว้ท้ายสุด เพราะกว้าง)
	{ "^🎉 แลกสำเร็จ! ได้รับ (.+)$", function(list)
		list = list:gsub("🦝 ตะกร้อจอมโจร (%d+) อัน", "🦝 %1 Bandit Pickers")
		list = list:gsub("(%S+) เหรียญ", "%1 coins")
		return "🎉 Redeemed! You got " .. list
	end },
	-- สคริปต์ของขวัญ (เฟส 2) อยู่ท้ายสุด เพราะบางรูปแบบกว้าง
	{ "^%(Studio%) จำลองการซื้อ(.-)ให้ (.+)$", function(item, who) return "(Studio) Simulated purchase of " .. N(item) .. " for " .. who end },
	{ "^(%S+) มี(.-)เลเวลเต็มแล้ว %(Lv%.(%d+)%)$", function(who, pet, lv) return who .. "'s " .. N(pet) .. " is already max level (Lv." .. lv .. ")" end },
	{ "^(%S+) มีช่องสัตว์ %+1 อยู่แล้ว$", "%1 already has Pet Slot +1" },
	{ "^(%S+) มีของในแพ็กครบแล้ว$", "%1 already has everything in the pack" },
	{ "^(%S+) มี(.-)แล้ว$", function(who, item) return who .. " already has " .. N(item) end },
	{ "^(.-)ยังไม่เปิด ?$", function(item) return N(item) .. " isn't available yet" end },
	{ "^🍀 ได้รับหุ่นทองคำนำโชค x(%d+) เป็นของขวัญจาก (.+)! ดูในกระเป๋า 🎒$", function(n, who) return "🍀 You got " .. n .. " Golden Lucky Scarecrows as a gift from " .. N(who) .. "! Check your bag 🎒" end },
	{ "^🎁 (%S+) ส่งช่องสัตว์ %+1 ให้คุณเป็นของขวัญ! พาสัตว์ออกมาได้ (%d+) ตัวพร้อมกันแล้ว 🐾$", "🎁 %1 gifted you Pet Slot +1! You can now bring out %2 pets at once 🐾" },
	{ "^🎁 คุณได้รับช่องสัตว์ %+1 เป็นของขวัญจาก (.+)! พาสัตว์ออกมาได้ (%d+) ตัวแล้ว 🐾$", function(who, n) return "🎁 You got Pet Slot +1 as a gift from " .. N(who) .. "! You can now bring out " .. n .. " pets 🐾" end },
	{ "^🎁 ส่ง(.-)ให้ (.+) เรียบร้อยแล้ว ขอบคุณที่แบ่งปัน 💖$", function(item, who) return "🎁 " .. N(item) .. " sent to " .. who .. ". Thanks for sharing 💖" end },
	{ "^🎉 ขอบคุณที่เข้าร่วมชุมชน! ได้รับตั๋วพรีเมียม (%d+) ใบ 💎 ใช้ได้ที่ตู้สุ่มสัตว์เลี้ยง$", "🎉 Thanks for joining the community! You got %1 Premium Tickets 💎 Use them at the pet gacha machine" },
	{ "^🎉 ขอบคุณที่เข้าร่วมชุมชน! ได้รับตั๋วธรรมดา (%d+) ใบ 🎟️ ใช้ได้ที่ตู้สุ่มสัตว์เลี้ยง$", "🎉 Thanks for joining the community! You got %1 Normal Tickets 🎟️ Use them at the pet gacha machine" }, -- 2026-12-08
}

-- แปลข้อความ 1 บรรทัด (ไม่เจอ = คืนข้อความเดิม)
function TextEn.En(text)
	if type(text) ~= "string" or text == "" then return text end
	-- บางข้อความนำหน้าด้วย zero-width space (กันการรวมข้อความซ้ำ) เก็บไว้หน้าคำแปลเหมือนเดิม
	local ZWSP = "\u{200B}"
	local lead, body = "", text
	if text:sub(1, #ZWSP) == ZWSP then lead, body = ZWSP, text:sub(#ZWSP + 1) end
	local hit = EXACT[body]
	if hit then return lead .. hit end
	for _, p in ipairs(PATTERNS) do
		local caps = table.pack(body:match(p[1]))
		if caps[1] ~= nil then
			local rep = p[2]
			if type(rep) == "function" then return lead .. rep(table.unpack(caps, 1, caps.n)) end
			return lead .. (body:gsub(p[1], rep, 1))
		end
	end
	return text
end

function TextEn.For(player, text)
	if type(text) ~= "string" then return text end
	local ok, lang = pcall(Localization.GetLanguage, player)
	if not ok or lang == "th" then return text end
	return TextEn.En(text)
end

-- แปล result.message ในตารางผลที่ส่งกลับผู้เล่น (แก้ตารางเดิมแล้วคืนตารางเดิม)
function TextEn.Result(player, result)
	if type(result) == "table" and type(result.message) == "string" then
		result.message = TextEn.For(player, result.message)
	end
	return result
end

-- สคริปต์อื่นเพิ่มคำแปลของตัวเองได้ (exact = { [ไทย] = อังกฤษ }, patterns = { { รูปแบบ, แทนที่ } })
function TextEn.Add(exact, patterns)
	for th, en in pairs(exact or {}) do EXACT[th] = en end
	for _, p in ipairs(patterns or {}) do table.insert(PATTERNS, #PATTERNS, p) end -- ใส่ก่อนรูปแบบกว้างตัวสุดท้าย
end

return TextEn
