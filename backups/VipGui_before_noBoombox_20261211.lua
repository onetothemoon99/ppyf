-- BACKUP of game.StarterPlayer.StarterPlayerScripts.VipGui (LocalScript) before removing Music Box (Boombox) from the game, 2026-12-11
-- Restore: paste everything below this header into its Source
-- VipGui: ปุ่ม 👑 มุมขวาบน + หน้าต่าง VIP (ยังไม่มี = หน้าขาย / มีแล้ว = ตั้งสถานะ สี แสดง/ซ่อน พร้อมตัวอย่างป้าย)
-- + แท็ก [VIP] หน้าชื่อในแชต + ทำให้สถานะสีรุ้ง (UIGradient แท็ก "VipRainbow" จาก PlayerNameTags) เลื่อนไหล
-- คำขอไปที่ VipService ทาง RemoteFunction "VipRequest" (info / save) เซิร์ฟเวอร์เป็นคนกรองข้อความและตัดสิน
-- จอย: เปิดแล้วเลือกช่องพิมพ์/ปุ่มซื้อให้ กด B ปิด (SelectionGroup กันไม่ให้หลุดออกนอกหน้าต่าง)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TextChatService = game:GetService("TextChatService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("VipConfig"))
local SultanConfig = require(ReplicatedStorage:WaitForChild("SultanConfig"))
local PetSlotConfig = require(ReplicatedStorage:WaitForChild("PetSlotConfig"))
local BoomboxConfig = require(ReplicatedStorage:WaitForChild("BoomboxConfig"))
local AutoFeederConfig = require(ReplicatedStorage:WaitForChild("AutoFeederConfig"))
local LuckConfig = require(ReplicatedStorage:WaitForChild("LuckConfig"))
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr = Localization.Tr()
local quotaRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PromptPlantBoost") -- Attribute ProductId / BoostAmount / GiftProductId ของโควต้าปลูก (ตั้งโดย PlantingSystem)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local request = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("VipRequest")

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_TEXT = Color3.fromRGB(70, 50, 40)
local COLOR_SUB = Color3.fromRGB(145, 118, 100)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_GOLD = Color3.fromRGB(255, 205, 70)
local COLOR_GREEN = Color3.fromRGB(0, 176, 111)
local COLOR_GREY = Color3.fromRGB(190, 180, 172)
local COLOR_RED = Color3.fromRGB(220, 70, 70)

-- ============ แท็ก [VIP] ในแชต ============
TextChatService.OnIncomingMessage = function(message)
	local source = message.TextSource
	if not source then return nil end
	local sender = Players:GetPlayerByUserId(source.UserId)
	if sender and sender:GetAttribute("IsSultan") == true then
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = "<font color=\"#FFB43C\"><b>[👑 SULTAN]</b></font> " .. message.PrefixText
		return props
	elseif sender and sender:GetAttribute("IsVip") == true then
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = "<font color=\"#FFD65A\"><b>[VIP]</b></font> " .. message.PrefixText
		return props
	end
	return nil
end

-- ============ สีรุ้งเลื่อนไหล (ป้ายทุกคน + ตัวอย่างในหน้าต่าง) ============
local localRainbows = {} -- [UIGradient] = true (ตัวอย่างในหน้าต่าง)
local function rainbowAt(phase)
	local points = {}
	for i = 0, 6 do
		local x = i / 6
		points[#points + 1] = ColorSequenceKeypoint.new(x, Color3.fromHSV((x * 0.8 + phase) % 1, 0.6, 1))
	end
	return ColorSequence.new(points)
end
task.spawn(function()
	while true do
		task.wait(0.06)
		local tagged = CollectionService:GetTagged("VipRainbow")
		if #tagged > 0 or next(localRainbows) then
			local seq = rainbowAt((os.clock() * 0.25) % 1)
			for _, g in ipairs(tagged) do
				if g:IsA("UIGradient") then g.Color = seq end
			end
			for g in pairs(localRainbows) do
				if g.Parent then g.Color = seq else localRainbows[g] = nil end
			end
		end
	end
end)

-- ============ ประกายวิ่ง (ป้ายสุลต่าน + สีสถานะพิเศษของสุลต่าน) แท็ก "VipShimmer" + ตัวอย่างในหน้าต่าง ============
local localShimmers = {} -- [UIGradient] = true
task.spawn(function()
	while true do
		task.wait(0.03)
		local tagged = CollectionService:GetTagged("VipShimmer")
		if #tagged > 0 or next(localShimmers) then
			local offset = Vector2.new(math.sin(os.clock() * 1.8) * 0.6, 0)
			for _, g in ipairs(tagged) do
				if g:IsA("UIGradient") then g.Offset = offset end
			end
			for g in pairs(localShimmers) do
				if g.Parent then g.Offset = offset else localShimmers[g] = nil end
			end
		end
	end
end)

-- ============ ช่วยสร้าง UI ============
local function corner(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0)
	c.Parent = obj
	return c
end
local function stroke(obj, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = size
	l.TextColor3 = color
	l.Text = text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function button(parent, text, bg, textColor)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = bg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 17
	b.TextColor3 = textColor or Color3.new(1, 1, 1)
	b.Text = text
	b.Parent = parent
	corner(b, 12)
	return b
end
local function vlist(parent, padding)
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Vertical
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, padding or 8)
	l.Parent = parent
	return l
end

-- กรอบส่องตัวอย่างป้ายเหนือหัว (หน้าตาเหมือนของจริงใน PlayerNameTags: 👑 VIP / ชื่อ / สถานะ)
local function makePreview(parent, order)
	local box = Instance.new("Frame")
	box.Name = "Preview"
	box.Size = UDim2.new(1, 0, 0, 100)
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.LayoutOrder = order
	box.Parent = parent
	corner(box, 12)
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new(Color3.fromRGB(120, 185, 240), Color3.fromRGB(175, 225, 175))
	sky.Parent = box
	local list = vlist(box, 1)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 0, 0, 32)
	badge.AutomaticSize = Enum.AutomaticSize.X
	badge.BackgroundTransparency = 1
	badge.LayoutOrder = 1
	badge.Parent = box
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 3)
	row.Parent = badge
	local function badgePart(text, i, font, size)
		local l = label(badge, text, size, Color3.new(1, 1, 1), true)
		l.Font = font
		l.LayoutOrder = i
		l.Size = UDim2.new(0, 0, 1, 0)
		l.AutomaticSize = Enum.AutomaticSize.X
		return l
	end
	local sparkleL = badgePart("✨", 1, Enum.Font.GothamBold, 14)
	sparkleL.Visible = false -- ประกายเป็นของสุลต่านเท่านั้น (ดู setSultan)
	local crownPart = badgePart(Config.CROWN, 2, Enum.Font.GothamBold, 24)
	crownPart.Visible = false -- VIP ไม่มีมงกุฎ (เฉพาะสุลต่าน ดู setSultan)
	local vipText = badgePart("VIP", 3, Enum.Font.FredokaOne, 29)
	vipText.TextStrokeColor3 = Color3.fromRGB(125, 20, 75)
	vipText.TextStrokeTransparency = 0
	local gold = Instance.new("UIGradient")
	gold.Rotation = 90
	gold.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 228, 242)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 125, 190)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 62, 145)),
	})
	gold.Parent = vipText
	local vipPink = gold.Color
	local sparkleR = badgePart("✨", 4, Enum.Font.GothamBold, 14)
	sparkleR.Visible = false

	local name = label(box, player.DisplayName, 19, Config.NAME_COLOR, true)
	name.Size = UDim2.new(1, 0, 0, 24)
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.TextStrokeTransparency = 0.4
	name.LayoutOrder = 2

	local title = label(box, "", 17, COLOR_GOLD, true)
	title.Size = UDim2.new(1, 0, 0, 22) -- มีกรอบแบบสุลต่าน = กว้างตามข้อความ (ตั้งใน set ไม่ใช้ AutomaticSize: รูปกรอบลูกทำให้ขยายไม่หยุด)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextStrokeTransparency = 0.4
	title.LayoutOrder = 3

	local gradient = Instance.new("UIGradient")
	gradient.Enabled = false
	gradient.Parent = title
	localRainbows[gradient] = true

	-- 2026-12-09 พรีวิวตามรูปแบบป้ายสุลต่าน (เหมือน PlayerNameTags): รูปหัวป้ายแทนคำ SULTAN + กรอบบรรทัดสถานะ 9-slice
	-- ScreenGui เป็น ZIndex แบบ Sibling (ลูกอยู่บนพ่อเสมอ) ตัวหนังสือสถานะตอนมีกรอบจึงอยู่ใน frameText (ลูกของรูปกรอบ) ส่วน title ซ่อนตัวหนังสือไว้ใช้วัดความกว้าง
	local S = 0.5 -- ขนาดเท่าป้ายจริง (PlayerNameTags REF_SCALE)
	local headImg = Instance.new("ImageLabel")
	headImg.Name = "SultanHead"
	headImg.BackgroundTransparency = 1
	headImg.LayoutOrder = 5
	headImg.Visible = false
	headImg.Parent = badge
	local frameImg = Instance.new("ImageLabel")
	frameImg.Name = "RefFrame"
	frameImg.BackgroundTransparency = 1
	frameImg.ScaleType = Enum.ScaleType.Slice
	frameImg.SliceScale = S
	frameImg.AnchorPoint = Vector2.new(0, 0.5)
	frameImg.Visible = false
	frameImg.Parent = title
	local frameText = label(frameImg, "", 17, COLOR_GOLD, true)
	frameText.TextXAlignment = Enum.TextXAlignment.Center
	local nameFont = name.Font
	local curStyle = nil -- แบบที่กำลังแสดง (nil = ป้ายปกติ/มาตรฐาน)

	return {
		set = function(text, colorId, show)
			local def = Config.GetColor(colorId) or Config.GetColor(Config.DEFAULT_COLOR)
			title.Visible = show and text ~= ""
			title.Text = text
			frameText.Text = text
			local framed = curStyle ~= nil and curStyle.frame ~= nil
			local tl = framed and frameText or title -- ตัวที่มองเห็นจริง
			title.TextTransparency = framed and 1 or 0
			title.TextStrokeTransparency = framed and 1 or 0.4
			local ts = framed and curStyle.title.ts or nil
			frameText.TextStrokeColor3 = ts or Color3.new(0, 0, 0)
			frameText.TextStrokeTransparency = ts and 0.1 or 0.4
			gradient.Parent = tl
			if framed then
				local pad = math.floor((curStyle.frame.l + curStyle.frame.r) * S)
				local w = game:GetService("TextService"):GetTextSize(text, frameText.TextSize, frameText.Font, Vector2.new(1000, 22)).X + 6
				title.Size = UDim2.new(0, math.min(w, 300 - pad), 0, 22) -- กรอบรวมหัวท้ายไม่เกิน ~300 px (กล่องพรีวิวกว้าง ~330 ก่อน UIScale)
				frameText.TextTruncate = Enum.TextTruncate.AtEnd
			else
				title.Size = UDim2.new(1, 0, 0, 22)
			end
			local animated = def.rainbow == true or def.gradient ~= nil
			gradient.Enabled = animated
			localRainbows[gradient] = def.rainbow and true or nil
			localShimmers[gradient] = def.gradient and true or nil
			if def.gradient then gradient.Color = def.gradient else gradient.Offset = Vector2.zero end
			-- สีเริ่มต้น (ทอง) + แบบสุลต่าน = สีตามรูป ref เหมือนป้ายจริง
			local col = def.color
			if curStyle and curStyle.title.color and def.id == Config.DEFAULT_COLOR then col = curStyle.title.color end
			tl.TextColor3 = animated and Color3.new(1, 1, 1) or col
		end,
		-- รูปแบบป้ายสุลต่าน (def จาก Config.SULTAN_STYLES หรือ nil) เรียกหลัง setSultan ก่อน set
		setStyle = function(sdef)
			if sdef and sdef.classic then sdef = nil end
			curStyle = sdef
			local head = sdef and sdef.head
			headImg.Visible = head ~= nil
			row.VerticalAlignment = head and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Center
			vipText.Visible = head == nil
			if head then
				crownPart.Visible = false
				sparkleL.Visible = false
				sparkleR.Visible = false
				headImg.Image = head.img
				headImg.Size = UDim2.fromOffset(math.floor(head.w * S), math.floor(head.h * S))
				badge.Size = UDim2.new(0, 0, 0, math.floor((head.h - head.overlap) * S))
			else
				badge.Size = UDim2.new(0, 0, 0, 32)
			end
			box.Size = UDim2.new(1, 0, 0, head and 150 or 100)
			name.Font = sdef and sdef.name.font or nameFont
			name.TextColor3 = sdef and sdef.name.color or Config.NAME_COLOR
			name.TextStrokeColor3 = sdef and sdef.name.stroke or Color3.new(0, 0, 0)
			name.TextStrokeTransparency = sdef and 0.1 or 0.4
			name.ZIndex = head and 7 or 1 -- ซ้อนบนแผ่นรูปหัวป้าย
			local frame = sdef and sdef.frame
			frameImg.Visible = frame ~= nil
			if frame then
				local l, r = math.floor(frame.l * S), math.floor(frame.r * S)
				frameImg.Image = frame.img
				frameImg.SliceCenter = Rect.new(frame.l, 0, frame.w - frame.r, frame.h)
				frameImg.Position = UDim2.new(0, -l, 0.5, 0)
				frameImg.Size = UDim2.new(1, l + r, 0, math.floor(frame.h * S))
				frameText.Position = UDim2.fromOffset(l, 0)
				frameText.Size = UDim2.new(1, -(l + r), 1, 0)
			end
		end,
		-- ป้ายเหนือชื่อ: สุลต่าน (ทอง-ม่วง ประกายวิ่ง) / VIP (ชมพู)
		setSultan = function(on)
			crownPart.Visible = on
			sparkleL.Visible = on
			sparkleR.Visible = on
			vipText.Text = on and Config.SULTAN_TEXT or "VIP"
			vipText.Font = Enum.Font.FredokaOne
			vipText.TextSize = on and 27 or 29
			vipText.TextStrokeColor3 = on and Color3.fromRGB(70, 15, 90) or Color3.fromRGB(125, 20, 75)
			gold.Color = on and Config.SULTAN_BADGE or vipPink
			gold.Rotation = on and 0 or 90
			localShimmers[gold] = on or nil
			if not on then gold.Offset = Vector2.zero end
		end,
	}
end

-- ============ ปุ่ม 👑 + หน้าต่าง ============
local gui = Instance.new("ScreenGui")
gui.Name = "VipGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11 -- สูงกว่าร้านสุดพิเศษ (8) / แพ็กสุลต่าน (9) / ร้านเมล็ด (10) ให้หน้าต่างของขวัญเปิดซ้อนบนร้านได้ (เดิม 7)
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

-- แถวปุ่มมุมขวาบน: ห่างกัน 52 px (ร้าน -16, กระเป๋า -68, สัตว์ -120, โดเนท -172, ปลา -224, ช่วยเหลือ -276) VIP ต่อซ้ายสุด
local openButton = Instance.new("TextButton")
openButton.Name = "OpenVipButton"
openButton.AnchorPoint = Vector2.new(1, 0.5)
openButton.Position = UDim2.new(1, -328, 0, 34)
openButton.Size = UDim2.new(0, 44, 0, 44)
openButton.BackgroundColor3 = COLOR_GOLD
openButton.Text = ""
openButton.Parent = gui
openButton.Visible = false -- ย้ายไปอยู่ในเมนูเพิ่มเติม (MoreMenuGui) 2026-10-02 (เปิดด้วย BindableEvent "OpenVip")
corner(openButton)
stroke(openButton, COLOR_BORDER, 2)
-- ปุ่ม ❓ (บทเรียน, -276) ขึ้นเฉพาะตอนมีภารกิจค้าง: ไม่มี = ขยับ 👑 มาแทนที่ แถวจะได้ไม่มีช่องว่าง
local function placeOpenButton()
	local step = player:GetAttribute("TutorialStep") or 0
	openButton.Position = UDim2.new(1, step > 0 and -328 or -276, 0, 34)
end
player:GetAttributeChangedSignal("TutorialStep"):Connect(placeOpenButton)
placeOpenButton()
local crownIcon = label(openButton, Config.CROWN, 24, COLOR_TEXT, true) -- ปุ่มเปิดหน้าต่าง: กลับมาเป็นไอคอนมงกุฎ 👑 ตามเดิม (ผู้เล่นขอคืน 2026-10-02)
crownIcon.Size = UDim2.new(1, 0, 1, 0)
crownIcon.TextXAlignment = Enum.TextXAlignment.Center

local window = Instance.new("Frame")
window.Name = "VipWindow"
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.new(0.5, 0, 0.47, 0)
window.Size = UDim2.new(0, 360, 0, 0)
window.AutomaticSize = Enum.AutomaticSize.Y
window.BackgroundColor3 = COLOR_BG
window.Visible = false
window.SelectionGroup = true
window.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
window.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
window.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
window.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
window.Parent = gui
corner(window, 18)
stroke(window, COLOR_BORDER, 3)
local windowPad = Instance.new("UIPadding")
windowPad.PaddingTop = UDim.new(0, 12)
windowPad.PaddingBottom = UDim.new(0, 14)
windowPad.PaddingLeft = UDim.new(0, 14)
windowPad.PaddingRight = UDim.new(0, 14)
windowPad.Parent = window
vlist(window, 10)
local uiScale = Instance.new("UIScale")
uiScale.Parent = window
-- ย่อให้พอดีจอ: ดูความสูงจริงของหน้าต่าง (หน้าตั้งสถานะของสุลต่านยาวสุด + ปุ่มของขวัญ) ไม่ใช้เลขตายตัว จอเตี้ยแนวนอนจะได้ไม่ล้น
local function updateScale()
	local vp = gui.AbsoluteSize
	if vp.X <= 0 then return end
	local h0 = math.max(window.AbsoluteSize.Y / math.max(uiScale.Scale, 0.01), 300) -- ความสูงตอนสเกล 1
	local want = math.clamp(math.min((vp.Y - 12) / h0, vp.X / 420), 0.5, 1)
	if math.abs(want - uiScale.Scale) > 0.004 then uiScale.Scale = want end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
window:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

-- หัวหน้าต่าง
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 34)
header.BackgroundTransparency = 1
header.LayoutOrder = 0
header.Parent = window
local headerTitle = label(header, "VIP", 22, COLOR_TEXT, true)
headerTitle.Size = UDim2.new(1, -44, 1, 0)
local closeButton = button(header, "X", Color3.fromRGB(240, 120, 110))
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, 0, 0.5, 0)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.UICorner.CornerRadius = UDim.new(1, 0)

-- ---------- หน้าขาย ----------
local sellPage = Instance.new("Frame")
sellPage.Name = "SellPage"
sellPage.Size = UDim2.new(1, 0, 0, 0)
sellPage.AutomaticSize = Enum.AutomaticSize.Y
sellPage.BackgroundTransparency = 1
sellPage.LayoutOrder = 1
sellPage.Visible = false
sellPage.Parent = window
vlist(sellPage, 10)
local sellPreview = makePreview(sellPage, 1)
sellPreview.set(tr("✨ สถานะของคุณ ✨", "✨ Your Status ✨"), "rainbow", true)

local perks = Instance.new("Frame")
perks.Size = UDim2.new(1, 0, 0, 0)
perks.AutomaticSize = Enum.AutomaticSize.Y
perks.BackgroundColor3 = COLOR_CARD
perks.LayoutOrder = 2
perks.Parent = sellPage
corner(perks, 12)
local perksPad = Instance.new("UIPadding")
perksPad.PaddingTop = UDim.new(0, 10)
perksPad.PaddingBottom = UDim.new(0, 10)
perksPad.PaddingLeft = UDim.new(0, 12)
perksPad.PaddingRight = UDim.new(0, 12)
perksPad.Parent = perks
vlist(perks, 6)
for i, line in ipairs({
	tr("ตั้งสถานะเหนือหัวได้เอง แก้ได้ตลอด", "Set your own status above your head, edit anytime"),
	tr("เลือกสีสถานะได้ ", "Choose from ") .. (function() local n = 0 for _, d in ipairs(Config.COLORS) do if not d.sultan then n += 1 end end return n end)() .. tr(" สี รวมสีรุ้ง", " colors incl. rainbow"), -- ไม่นับ 2 สีเฉพาะสุลต่าน
	tr("ป้าย VIP + ชื่อสีทองเหนือหัว", "VIP badge + golden name above head"),
	tr("แท็ก [VIP] หน้าชื่อในแชต", "[VIP] tag before your name in chat"),
}) do
	local l = label(perks, line, 16, COLOR_TEXT, false)
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.TextWrapped = true
	l.LayoutOrder = i
end

local buyButton = button(sellPage, tr("ซื้อ VIP  R$ ", "Buy VIP  R$ ") .. Config.PRICE_HINT, COLOR_GOLD, COLOR_TEXT)
buyButton.Name = "Buy"
buyButton.Size = UDim2.new(1, 0, 0, 46)
buyButton.TextSize = 19
buyButton.LayoutOrder = 3
stroke(buyButton, COLOR_BORDER, 2)

-- ทางไปแพ็กสุลต่าน (รวมสิทธิ์ VIP + มังกร + โบนัสถาวร)
local function openSultanShop()
	local g = playerGui:FindFirstChild("SultanShopGui")
	local open = g and g:FindFirstChild("OpenSultanShop")
	if open then
		window.Visible = false
		open:Fire()
	end
end
local sultanSellButton = button(sellPage, tr("👑 ดูแพ็กสุลต่าน (ได้ VIP ด้วย)", "👑 View Sultan Pack (includes VIP)"), Color3.fromRGB(62, 26, 88), Color3.fromRGB(255, 214, 90))
sultanSellButton.Name = "SultanPack"
sultanSellButton.Size = UDim2.new(1, 0, 0, 38)
sultanSellButton.TextSize = 15
sultanSellButton.LayoutOrder = 4
stroke(sultanSellButton, Color3.fromRGB(255, 205, 80), 2)
sultanSellButton.Activated:Connect(openSultanShop)

-- ---------- หน้าตั้งสถานะ ----------
local editPage = Instance.new("Frame")
editPage.Name = "EditPage"
editPage.Size = UDim2.new(1, 0, 0, 0)
editPage.AutomaticSize = Enum.AutomaticSize.Y
editPage.BackgroundTransparency = 1
editPage.LayoutOrder = 2
editPage.Visible = false
editPage.Parent = window
vlist(editPage, 8)
local editPreview = makePreview(editPage, 1)

local titleRow = Instance.new("Frame")
titleRow.Size = UDim2.new(1, 0, 0, 20)
titleRow.BackgroundTransparency = 1
titleRow.LayoutOrder = 2
titleRow.Parent = editPage
local titleCaption = label(titleRow, tr("สถานะ", "Status"), 15, COLOR_SUB, true)
titleCaption.Size = UDim2.new(0.5, 0, 1, 0)
local counter = label(titleRow, "0/" .. Config.MAX_TITLE_LENGTH, 15, COLOR_SUB, true)
counter.Size = UDim2.new(0.5, 0, 1, 0)
counter.Position = UDim2.new(0.5, 0, 0, 0)
counter.TextXAlignment = Enum.TextXAlignment.Right

local textBox = Instance.new("TextBox")
textBox.Name = "TitleInput"
textBox.Size = UDim2.new(1, 0, 0, 42)
textBox.BackgroundColor3 = Color3.new(1, 1, 1)
textBox.ClearTextOnFocus = false
textBox.Font = Enum.Font.GothamBold
textBox.TextSize = 18
textBox.TextColor3 = COLOR_TEXT
textBox.PlaceholderText = tr("พิมพ์สถานะ เช่น 🌾 ชาวนาตัวจริง", "Type a status, e.g. 🌾 True Farmer")
textBox.PlaceholderColor3 = COLOR_GREY
textBox.Text = ""
textBox.TextTruncate = Enum.TextTruncate.AtEnd
textBox.LayoutOrder = 3
textBox.Parent = editPage
corner(textBox, 10)
local textBoxStroke = stroke(textBox, COLOR_BORDER, 2)
local textPad = Instance.new("UIPadding")
textPad.PaddingLeft = UDim.new(0, 10)
textPad.PaddingRight = UDim.new(0, 10)
textPad.Parent = textBox

local colorCaption = label(editPage, tr("สีสถานะ", "Status Color"), 15, COLOR_SUB, true)
colorCaption.Size = UDim2.new(1, 0, 0, 20)
colorCaption.LayoutOrder = 4

local swatchRow = Instance.new("Frame")
swatchRow.Size = UDim2.new(1, 0, 0, 34)
swatchRow.BackgroundTransparency = 1
swatchRow.LayoutOrder = 5
swatchRow.Parent = editPage
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 26, 0, 26)
grid.CellPadding = UDim2.new(0, 4, 0, 4)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.VerticalAlignment = Enum.VerticalAlignment.Center
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = swatchRow
local swatches = {} -- [id] = { button, stroke, check }
for i, def in ipairs(Config.COLORS) do
	local b = Instance.new("TextButton")
	b.Name = "Color_" .. def.id
	b.BackgroundColor3 = def.color
	b.Text = ""
	b.AutoButtonColor = true
	b.LayoutOrder = i
	b.Parent = swatchRow
	corner(b)
	local s = stroke(b, Color3.fromRGB(200, 185, 170), 1.5)
	if def.rainbow or def.gradient then
		local g = Instance.new("UIGradient")
		g.Color = def.gradient or Config.RAINBOW
		g.Parent = b
	end
	local lock
	if def.sultan then
		-- สีเฉพาะสุลต่าน: คนที่ยังไม่มีแพ็กเห็นมงกุฎเล็กๆ (กดแล้วบอกว่าเป็นสีพิเศษ)
		lock = label(b, Config.CROWN, 12, COLOR_TEXT, true)
		lock.Size = UDim2.new(0, 14, 0, 14)
		lock.Position = UDim2.new(1, -10, 0, -4)
		lock.TextXAlignment = Enum.TextXAlignment.Center
		lock.ZIndex = 3
	end
	local check = label(b, "✓", 18, COLOR_TEXT, true)
	check.Size = UDim2.new(1, 0, 1, 0)
	check.TextXAlignment = Enum.TextXAlignment.Center
	check.TextStrokeColor3 = Color3.new(1, 1, 1)
	check.TextStrokeTransparency = 0.2
	check.Visible = false
	swatches[def.id] = { button = b, stroke = s, check = check, lock = lock, sultan = def.sultan }
end

local showButton = button(editPage, "", COLOR_GREEN)
showButton.Name = "Toggle"
showButton.Size = UDim2.new(1, 0, 0, 38)
showButton.TextSize = 16
showButton.LayoutOrder = 6

-- รูปแบบป้ายสุลต่านเหนือหัว 5 แบบ (2026-12-08 เฉพาะสุลต่าน) กดแล้วบันทึกทันที (VipService "style") ไม่ต้องกดบันทึก · ค่าตั้ง VipConfig.SULTAN_STYLES
local styleBox = Instance.new("Frame")
styleBox.Name = "SultanStyle"
styleBox.Size = UDim2.new(1, 0, 0, 0)
styleBox.AutomaticSize = Enum.AutomaticSize.Y
styleBox.BackgroundTransparency = 1
styleBox.LayoutOrder = 7
styleBox.Visible = false
styleBox.Parent = editPage
vlist(styleBox, 4)
local styleCaption = label(styleBox, tr("👑 รูปแบบป้ายสุลต่าน (กดเปลี่ยนได้เลย)", "👑 Sultan Tag Style (tap to change)"), 15, COLOR_SUB, true)
styleCaption.Size = UDim2.new(1, 0, 0, 20)
styleCaption.LayoutOrder = 1
local styleRow = Instance.new("Frame")
styleRow.Size = UDim2.new(1, 0, 0, 0)
styleRow.AutomaticSize = Enum.AutomaticSize.Y -- 6 แบบ = 2 แถว แถวละ 3 (2026-12-09)
styleRow.BackgroundTransparency = 1
styleRow.LayoutOrder = 2
styleRow.Parent = styleBox
local styleGrid = Instance.new("UIGridLayout")
styleGrid.CellSize = UDim2.new(1 / 3, -5, 0, 44)
styleGrid.CellPadding = UDim2.new(0, 5, 0, 5)
styleGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
styleGrid.SortOrder = Enum.SortOrder.LayoutOrder
styleGrid.Parent = styleRow
local styleButtons = {} -- [id] = { button, stroke }
for i, def in ipairs(Config.SULTAN_STYLES) do
	local b = button(styleRow, def.icon .. "\n" .. tr(def.name, def.nameEn), Color3.fromRGB(255, 248, 235), COLOR_TEXT)
	b.Name = "Style_" .. def.id
	b.LayoutOrder = i
	b.TextSize = 12
	b.TextWrapped = true
	local s = stroke(b, Color3.fromRGB(200, 185, 170), 1.5)
	styleButtons[def.id] = { button = b, stroke = s }
end


-- ประกาศตอนเข้าเซิร์ฟ (เฉพาะสุลต่าน) เปิด/ปิด (SultanService จำค่าไว้ ตอนซื้อแพ็กยังประกาศเสมอ)
local announceButton = button(editPage, "", COLOR_GOLD, COLOR_TEXT)
announceButton.Name = "JoinAnnounce"
announceButton.Size = UDim2.new(1, 0, 0, 38)
announceButton.TextSize = 16
announceButton.LayoutOrder = 8
announceButton.Visible = false

local saveButton = button(editPage, tr("💾 บันทึก", "💾 Save"), COLOR_GOLD, COLOR_TEXT)
saveButton.Name = "Save"
saveButton.Size = UDim2.new(1, 0, 0, 44)
saveButton.TextSize = 19
saveButton.LayoutOrder = 9
stroke(saveButton, COLOR_BORDER, 2)

local status = label(editPage, "", 14, COLOR_SUB, true)
status.Size = UDim2.new(1, 0, 0, 0)
status.AutomaticSize = Enum.AutomaticSize.Y
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Center
status.LayoutOrder = 10

-- มี VIP แล้วแต่ยังไม่เป็นสุลต่าน: ปุ่มอัปเกรด
local upgradeButton = button(editPage, tr("👑 อัปเกรดเป็นสุลต่าน", "👑 Upgrade to Sultan"), Color3.fromRGB(62, 26, 88), Color3.fromRGB(255, 214, 90))
upgradeButton.Name = "SultanUpgrade"
upgradeButton.Size = UDim2.new(1, 0, 0, 36)
upgradeButton.TextSize = 15
upgradeButton.LayoutOrder = 11
upgradeButton.Visible = false
stroke(upgradeButton, Color3.fromRGB(255, 205, 80), 2)
upgradeButton.Activated:Connect(openSultanShop)

local hint = label(window, tr("ข้อความทุกคำผ่านตัวกรองของ Roblox ก่อนขึ้นป้าย", "All text is filtered by Roblox before displaying"), 12, COLOR_SUB, false)
hint.Size = UDim2.new(1, 0, 0, 16)
hint.TextXAlignment = Enum.TextXAlignment.Center
hint.LayoutOrder = 9

-- ---------- หน้าส่ง VIP เป็นของขวัญ (เลือกเพื่อนในเซิร์ฟเวอร์นี้ -> VipService "giftSelect" -> หน้าจ่ายเงิน Developer Product) ----------
local COLOR_PINK = Color3.fromRGB(235, 95, 160)
local GIFT_ENABLED = (Config.GIFT_PRODUCT_ID or 0) ~= 0 or game:GetService("RunService"):IsStudio()
local giftMode = false
local giftKind = "vip" -- "vip" / "sultan" ชนิดของขวัญที่หน้าส่งของขวัญกำลังแสดง
local giftFromOutside = false -- เปิดจากร้าน/หน้าอื่น: ปุ่มกลับ/B = ปิดหน้าต่างเลย
local function giftEntryButton(parent, order)
	local b = button(parent, tr("🎁 ส่ง VIP ให้เพื่อน", "🎁 Gift VIP to a Friend"), COLOR_PINK)
	b.Name = "GiftVip"
	b.Size = UDim2.new(1, 0, 0, 36)
	b.TextSize = 15
	b.LayoutOrder = order
	b.Visible = GIFT_ENABLED
	return b
end
local giftSellButton = giftEntryButton(sellPage, 5)

local giftPage = Instance.new("Frame")
giftPage.Name = "GiftPage"
giftPage.Size = UDim2.new(1, 0, 0, 0)
giftPage.AutomaticSize = Enum.AutomaticSize.Y
giftPage.BackgroundTransparency = 1
giftPage.LayoutOrder = 3
giftPage.Visible = false
giftPage.Parent = window
vlist(giftPage, 8)
local giftDesc = label(giftPage, "", 14, COLOR_TEXT, false)
giftDesc.Size = UDim2.new(1, 0, 0, 0)
giftDesc.AutomaticSize = Enum.AutomaticSize.Y
giftDesc.TextWrapped = true
giftDesc.LayoutOrder = 1
local giftList = Instance.new("ScrollingFrame")
giftList.Name = "Players"
giftList.Size = UDim2.new(1, 0, 0, 200)
giftList.BackgroundColor3 = Color3.new(1, 1, 1)
giftList.BorderSizePixel = 0
giftList.ScrollBarThickness = 5
giftList.ScrollBarImageColor3 = COLOR_BORDER
giftList.CanvasSize = UDim2.new()
giftList.AutomaticCanvasSize = Enum.AutomaticSize.Y
giftList.ScrollingDirection = Enum.ScrollingDirection.Y
giftList.Selectable = false
giftList.LayoutOrder = 2
giftList.Parent = giftPage
corner(giftList, 12)
vlist(giftList, 6)
local giftListPad = Instance.new("UIPadding")
giftListPad.PaddingTop = UDim.new(0, 6)
giftListPad.PaddingBottom = UDim.new(0, 6)
giftListPad.PaddingLeft = UDim.new(0, 6)
giftListPad.PaddingRight = UDim.new(0, 10)
giftListPad.Parent = giftList
local giftEmpty = label(giftList, tr("ยังไม่มีผู้เล่นคนอื่นในเซิร์ฟเวอร์นี้\nชวนเพื่อนเข้ามาก่อนนะ 💌", "No other players in this server yet\nInvite a friend to join! 💌"), 14, COLOR_SUB, true)
giftEmpty.Name = "Empty"
giftEmpty.Size = UDim2.new(1, 0, 0, 60)
giftEmpty.TextXAlignment = Enum.TextXAlignment.Center
giftEmpty.TextWrapped = true
giftEmpty.LayoutOrder = 0
local giftStatus = label(giftPage, "", 14, COLOR_SUB, true)
giftStatus.Size = UDim2.new(1, 0, 0, 0)
giftStatus.AutomaticSize = Enum.AutomaticSize.Y
giftStatus.TextWrapped = true
giftStatus.TextXAlignment = Enum.TextXAlignment.Center
giftStatus.LayoutOrder = 3
local giftBack = button(giftPage, tr("← กลับ", "← Back"), COLOR_GREY, COLOR_TEXT)
giftBack.Name = "Back"
giftBack.Size = UDim2.new(1, 0, 0, 38)
giftBack.TextSize = 16
giftBack.LayoutOrder = 4

-- ============ สถานะ + วาดใหม่ ============
local info = nil
local draft = { title = "", color = Config.DEFAULT_COLOR, show = true }
local saving = false

local function setStatus(text, color)
	status.Text = text or ""
	status.TextColor3 = color or COLOR_SUB
end

local function draftCount()
	return Config.CountChars(Config.Clean(draft.title)) or 0
end

local pendingStyle = nil -- แบบป้ายสุลต่านที่กดแล้วยังไม่ได้บันทึก (ดู flushStyle)
local function renderEdit()
	local cleaned = Config.Clean(draft.title)
	local isSultan = player:GetAttribute("IsSultan") == true
	editPreview.setSultan(isSultan) -- แบบป้าย + ข้อความพรีวิว ตั้งที่ curStyle ข้างล่าง
	upgradeButton.Visible = not isSultan
	announceButton.Visible = isSultan
	local announceOn = player:GetAttribute("SultanJoinAnnounce") ~= false
	announceButton.Text = announceOn and tr("📣 ประกาศตอนเข้าเซิร์ฟ: เปิด", "📣 Join Announcement: On") or tr("🔕 ประกาศตอนเข้าเซิร์ฟ: ปิด", "🔕 Join Announcement: Off")
	announceButton.BackgroundColor3 = announceOn and COLOR_GOLD or COLOR_GREY
	for _, sw in pairs(swatches) do
		if sw.lock then sw.lock.Visible = not isSultan end
	end
	styleBox.Visible = isSultan
	-- แบบที่เพิ่งกด (ยังรอบันทึก) โชว์ก่อน พรีวิวเปลี่ยนทันที
	local curStyle = pendingStyle or player:GetAttribute("SultanTagStyle") or Config.DEFAULT_SULTAN_STYLE
	editPreview.setStyle(isSultan and Config.GetSultanStyle(curStyle) or nil)
	editPreview.set(cleaned ~= "" and cleaned or tr("✨ สถานะของคุณ ✨", "✨ Your Status ✨"), draft.color, draft.show)
	for id, sb in pairs(styleButtons) do
		local on = id == curStyle
		sb.button.BackgroundColor3 = on and COLOR_GOLD or Color3.fromRGB(255, 248, 235)
		sb.stroke.Color = on and COLOR_BORDER or Color3.fromRGB(200, 185, 170)
		sb.stroke.Thickness = on and 3 or 1.5
	end
	local n = draftCount()
	local tooLong = n > Config.MAX_TITLE_LENGTH
	counter.Text = n .. "/" .. Config.MAX_TITLE_LENGTH
	counter.TextColor3 = tooLong and COLOR_RED or COLOR_SUB
	textBoxStroke.Color = tooLong and COLOR_RED or COLOR_BORDER
	for id, sw in pairs(swatches) do
		local selected = id == draft.color
		sw.check.Visible = selected
		sw.stroke.Color = selected and COLOR_BORDER or Color3.fromRGB(200, 185, 170)
		sw.stroke.Thickness = selected and 3 or 1.5
	end
	showButton.Text = draft.show and tr("👁️ แสดงสถานะเหนือหัว: เปิด", "👁️ Show Status Above Head: On") or tr("🙈 แสดงสถานะเหนือหัว: ปิด", "🙈 Show Status Above Head: Off")
	showButton.BackgroundColor3 = draft.show and COLOR_GREEN or COLOR_GREY
	local changed = info and (cleaned ~= info.title or draft.color ~= info.color or draft.show ~= info.show)
	saveButton.Text = saving and tr("⏳ กำลังบันทึก...", "⏳ Saving...") or (changed and tr("💾 บันทึก", "💾 Save") or tr("✔️ บันทึกแล้ว", "✔️ Saved"))
	saveButton.BackgroundColor3 = (changed and not tooLong and not saving) and COLOR_GOLD or COLOR_GREY
end

local function render()
	local owned = info and info.owned
	sellPage.Visible = not owned and not giftMode
	editPage.Visible = owned == true and not giftMode
	giftPage.Visible = giftMode
	hint.Visible = owned == true and not giftMode
	headerTitle.Text = giftMode and (({ boombox = tr("🎁 ส่งมิวสิกบ็อกซ์เป็นของขวัญ", "🎁 Gift Music Box"), sultan = tr("🎁 ส่งแพ็กสุลต่านเป็นของขวัญ", "🎁 Gift Sultan Pack"), petslot = tr("🎁 ส่งช่องสัตว์ +1 เป็นของขวัญ", "🎁 Gift +1 Pet Slot"), autofeeder = tr("🎁 ส่งชามอาหารเป็นของขวัญ", "🎁 Gift Auto-Feeder"), quota = tr("🎁 ส่งโควต้าปลูกเป็นของขวัญ", "🎁 Gift Plant Slots"), luck = tr("🎁 ส่งหุ่นทองคำนำโชคเป็นของขวัญ", "🎁 Gift Golden Lucky Scarecrow"), witch = tr("🎁 ส่งแม่มดน้อยเป็นของขวัญ", "🎁 Gift Little Witch"), fox = tr("🎁 ส่งจิ้งจอกเก้าหางเป็นของขวัญ", "🎁 Gift Nine-Tailed Fox"), ghost = tr("🎁 ส่งผีน้อยนักปักหุ่นเป็นของขวัญ", "🎁 Gift Scarecrow Ghost"), witchbroom = tr("🎁 ส่งแพ็กไม้กวาดแมวเป็นของขวัญ", "🎁 Gift Witch Broom Pack"), llama = tr("🎁 ส่งลามะไม่ลานะเป็นของขวัญ", "🎁 Gift the Llama") })[giftKind] or (giftKind:sub(1, 4) == "rod_" and tr("🎁 ส่งเบ็ดตกปลาเป็นของขวัญ", "🎁 Gift a Fishing Rod")) or tr("🎁 ส่ง VIP เป็นของขวัญ", "🎁 Gift VIP"))
		or (owned and (player:GetAttribute("IsSultan") == true and (Config.CROWN .. tr(" สถานะสุลต่านของฉัน", " My Sultan Status")) or tr("สถานะ VIP ของฉัน", "My VIP Status")) or "VIP")
	buyButton.Visible = not owned
	if owned and not giftMode then renderEdit() end
end

-- โหลดข้อมูลจากเซิร์ฟเวอร์ แล้วตั้งค่าร่างเป็นค่าที่บันทึกไว้
local function applyInfo(newInfo, resetDraft)
	if type(newInfo) ~= "table" then return end
	info = newInfo
	if resetDraft then
		draft.title = info.title or ""
		draft.color = info.color or Config.DEFAULT_COLOR
		draft.show = info.show ~= false
		textBox.Text = draft.title
	end
	render()
end

local function refresh(resetDraft)
	local ok, res = pcall(function() return request:InvokeServer("info") end)
	if ok and type(res) == "table" then applyInfo(res.info, resetDraft) end
end

-- ราคาจริงจาก Game Pass (ถ้าดึงได้)
task.spawn(function()
	if Config.GAMEPASS_ID == 0 then return end
	local ok, product = pcall(function()
		return MarketplaceService:GetProductInfo(Config.GAMEPASS_ID, Enum.InfoType.GamePass)
	end)
	if ok and product and product.PriceInRobux then
		buyButton.Text = tr("ซื้อ VIP  R$ ", "Buy VIP  R$ ") .. product.PriceInRobux
	end
end)

-- ============ เปิด / ปิด ============
local function usingGamepad()
	return UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
end

local function close()
	if not window.Visible then return end
	window.Visible = false
	giftMode = false
	textBox:ReleaseFocus()
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(window) then GuiService.SelectedObject = nil end
end

local function open()
	window.Visible = true
	setStatus("")
	render()
	task.spawn(function()
		refresh(true)
		if window.Visible and usingGamepad() then
			GuiService.SelectedObject = (info and info.owned) and textBox or buyButton
		end
	end)
end

openButton.Activated:Connect(function()
	if window.Visible then close() else open() end
end)
-- เปิดหน้าต่าง VIP จากที่อื่น (การ์ด VIP ในร้านสุดพิเศษ PlantLimitGui): :Fire()
local openRequest = Instance.new("BindableEvent")
openRequest.Name = "OpenVip"
openRequest.Parent = gui
openRequest.Event:Connect(function()
	if not window.Visible then open() end
end)
closeButton.Activated:Connect(close)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and window.Visible and not textBox:IsFocused() then
		if giftMode and giftFromOutside then
			close()
		elseif giftMode then
			giftMode = false -- B ในหน้าของขวัญ = กลับหน้าเดิม
			render()
			if usingGamepad() then GuiService.SelectedObject = giftSellButton end
		else
			close()
		end
	end
end)

-- ============ ส่ง VIP เป็นของขวัญ ============
local giftPriceTexts = {} -- [ชนิดของขวัญ] = ราคา Robux จริง
local giftSignature = nil
local confirmUserId, confirmAt = nil, 0
local giftBusy = false
local GIFT_CONFIRM_TIME = 5

local function setGiftStatus(text, color)
	giftStatus.Text = text or ""
	giftStatus.TextColor3 = color or COLOR_SUB
end
-- ของขวัญมี 3 แบบใช้หน้านี้ร่วมกัน: "vip" (VipService, VipConfig.GIFT_PRODUCT_ID) / "sultan" (SultanService, SultanConfig.GIFT_PRODUCT_ID) / "petslot" (PetSlotGift, PetSlotConfig.GIFT_PRODUCT_ID)
local PremiumPetConfig = require(ReplicatedStorage:WaitForChild("PremiumPetConfig"))
local witchCfg = PremiumPetConfig.Get("LittleWitch")
local foxCfg = PremiumPetConfig.Get("NineTailFox")
local ghostCfg = PremiumPetConfig.Get("ScarecrowGhost")
local MountConfigGift = require(ReplicatedStorage:WaitForChild("MountConfig"))
local llamaGiftDef = MountConfigGift.Mounts.MagicLlama
local broomBundle = MountConfigGift.Bundles.WitchBroomBundle
local ChickenConfigGift = require(ReplicatedStorage:WaitForChild("ChickenConfig"))
local function chickenGiftCall(kind)
	return function(userId)
		local chickenRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("ChickenRequest")
		if not chickenRequest then return nil end
		return chickenRequest:InvokeServer("giftSelect", { kind, userId })
	end
end
local GIFT_KINDS = {
	-- ของฟาร์มไก่ 2026-10-23 เซิร์ฟเวอร์ ServerScriptService.ChickenFarm.ChickenService (action "giftSelect", { ชนิด, userId })
	chickenfeed = {
		productId = function() return ChickenConfigGift.AUTO_FEED_GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้ให้อาหารไก่อัตโนมัติถาวร (รางเหลือน้อยกว่า 20% เทถุงอาหารสัตว์จากกระเป๋าให้เอง กระเป๋าไม่มีก็ดึงจากเครื่องทำอาหารสัตว์)", "Friend gets Auto-feed chickens forever (tops up the trough below 20% from their bag, or the pet food maker)"),
		confirmWhat = tr("ส่งให้อาหารไก่อัตโนมัติให้ ", "Send Auto-feed chickens to "),
		haveText = tr("มีให้อาหารอัตโนมัติแล้ว ✓", "Has Auto-feed ✓"),
		has = function(p) return p:GetAttribute("ChickenAutoFeed") == true end,
		call = chickenGiftCall("feed"),
	},
	chickenhatch = {
		productId = function() return ChickenConfigGift.INSTANT_HATCH_GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้คูปองฟักไข่ไก่ทันที 1 ใบ ใช้ที่ตู้ฟักไข่ตอนไหนก็ได้ (ส่งให้คนเดิมซ้ำได้ คูปองสะสม)", "Friend gets 1 instant-hatch coupon for the chicken incubator (can gift again, coupons stack)"),
		confirmWhat = tr("ส่งคูปองฟักทันทีให้ ", "Send an instant-hatch coupon to "),
		haveText = "",
		has = function() return false end, -- คูปองสะสมได้ ไม่มีคำว่ามีแล้ว
		call = chickenGiftCall("hatch"),
	},
	-- ลามะไม่ลานะ (สัตว์ขี่) 2026-10-19 เซิร์ฟเวอร์ ServerScriptService.MountSystem.MountGift · เพื่อนที่มีลามะแล้วส่งให้ไม่ได้
	llama = {
		productId = function() return (llamaGiftDef and llamaGiftDef.Shop and llamaGiftDef.Shop.GiftProductId) or 0 end,
		blurb = tr("เพื่อนจะได้สัตว์ขี่ลามะไม่ลานะถาวร (เร็ว x1.8 บินได้ มีดาวกับต้นอ่อนผุดตามทาง)", "Friend gets the Never-Goodbye Llama mount forever (x1.8 speed, can fly, stars and sprouts trail)"),
		confirmWhat = tr("ส่งลามะไม่ลานะให้ ", "Send the Llama to "),
		haveText = tr("มีลามะแล้ว ✓", "Has Llama ✓"),
		has = function(p) return p:GetAttribute("MountOwned_MagicLlama") == true end,
		call = function(userId)
			local mountGiftRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("MountGiftRequest")
			if not mountGiftRequest then return nil end
			return mountGiftRequest:InvokeServer("giftSelect", userId)
		end,
	},
	-- แม่มดน้อย (2026-10-15) เซิร์ฟเวอร์ ServerScriptService.PremiumPetGift · เพื่อนที่แม่มดเต็ม Lv.15 แล้วส่งให้ไม่ได้
	witch = {
		productId = function() return (witchCfg and witchCfg.GiftProductId) or 0 end,
		blurb = tr("เพื่อนจะได้แม่มดน้อย (ยังไม่มี = ได้ตัว Lv.1 · มีแล้ว = +1 เลเวล) ส่งให้คนเดิมซ้ำได้จน Lv.15", "Friend gets the Little Witch (new = Lv.1 · owned = +1 level). Can gift again up to Lv.15"),
		confirmWhat = tr("ส่งแม่มดน้อยให้ ", "Send Little Witch to "),
		haveText = tr("แม่มด Lv.เต็ม ✓", "Witch max Lv ✓"),
		has = function(p) return (p:GetAttribute("PetLevel_LittleWitch") or 0) >= ((witchCfg and witchCfg.MaxLevel) or 15) end,
		call = function(userId)
			local witchRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("PremiumPetGiftRequest")
			if not witchRequest then return nil end
			return witchRequest:InvokeServer("giftSelect", userId)
		end,
	},
	-- จิ้งจอกเก้าหาง (2026-11-04) เซิร์ฟเวอร์ ServerScriptService.NineTailFoxGift · เพื่อนที่เต็ม Lv.15 แล้วส่งให้ไม่ได้
	fox = {
		productId = function() return (foxCfg and foxCfg.GiftProductId) or 0 end,
		blurb = tr("เพื่อนจะได้จิ้งจอกเก้าหาง (ยังไม่มี = ได้ตัว Lv.1 · มีแล้ว = +1 เลเวล) ส่งให้คนเดิมซ้ำได้จน Lv.15", "Friend gets the Nine-Tailed Fox (new = Lv.1 · owned = +1 level). Can gift again up to Lv.15"),
		confirmWhat = tr("ส่งจิ้งจอกเก้าหางให้ ", "Send Nine-Tailed Fox to "),
		haveText = tr("จิ้งจอก Lv.เต็ม ✓", "Fox max Lv ✓"),
		has = function(p) return (p:GetAttribute("PetLevel_NineTailFox") or 0) >= ((foxCfg and foxCfg.MaxLevel) or 15) end,
		call = function(userId)
			local foxRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("NineTailFoxGiftRequest")
			if not foxRequest then return nil end
			return foxRequest:InvokeServer("giftSelect", userId)
		end,
	},
	-- ผีน้อยนักปักหุ่น (2026-11-04) เซิร์ฟเวอร์ ServerScriptService.ScarecrowGhostGift · เพื่อนที่เต็ม Lv.15 แล้วส่งให้ไม่ได้
	ghost = {
		productId = function() return (ghostCfg and ghostCfg.GiftProductId) or 0 end,
		blurb = tr("เพื่อนจะได้ผีน้อยนักปักหุ่น (ยังไม่มี = ได้ตัว Lv.1 · มีแล้ว = +1 เลเวล) ส่งให้คนเดิมซ้ำได้จน Lv.15", "Friend gets the Scarecrow Ghost (new = Lv.1 · owned = +1 level). Can gift again up to Lv.15"),
		confirmWhat = tr("ส่งผีน้อยนักปักหุ่นให้ ", "Send Scarecrow Ghost to "),
		haveText = tr("ผีน้อย Lv.เต็ม ✓", "Ghost max Lv ✓"),
		has = function(p) return (p:GetAttribute("PetLevel_ScarecrowGhost") or 0) >= ((ghostCfg and ghostCfg.MaxLevel) or 15) end,
		call = function(userId)
			local ghostRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("ScarecrowGhostGiftRequest")
			if not ghostRequest then return nil end
			return ghostRequest:InvokeServer("giftSelect", userId)
		end,
	},
	-- แพ็กไม้กวาดแมวเหมียว + หมวกฟักทอง (2026-11-04) เซิร์ฟเวอร์ MountSystem.MountBundleShop · เพื่อนที่มีครบแล้วส่งให้ไม่ได้
	witchbroom = {
		productId = function() return broomBundle.GiftProductId or 0 end,
		blurb = tr("เพื่อนจะได้ไม้กวาดแมวเหมียวแม่มด + หมวกฟักทองแม่มด (มีแล้ว 1 ชิ้น = ได้ชิ้นที่ขาด)", "Friend gets the Witch Cat Broom + Pumpkin Witch Hat (owns one = gets the missing piece)"),
		confirmWhat = tr("ส่งแพ็กไม้กวาดแมวให้ ", "Send Witch Broom Pack to "),
		haveText = tr("มีครบแล้ว ✓", "Owned ✓"),
		has = function(p)
			for _, id in ipairs(broomBundle.Mounts) do if p:GetAttribute("MountOwned_" .. id) ~= true then return false end end
			for _, id in ipairs(broomBundle.Accessories) do if p:GetAttribute("MountAccOwned_" .. id) ~= true then return false end end
			return true
		end,
		call = function(userId)
			local broomRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("MountBundleGiftRequest")
			if not broomRequest then return nil end
			return broomRequest:InvokeServer("giftSelect", userId)
		end,
	},
	luck = {
		productId = function() return LuckConfig.BoosterTiers.x100.GiftProductId or 0 end,
		blurb = string.format(tr("เพื่อนจะได้หุ่นทองคำนำโชค 1 อัน (โชค x%d รัศมี %d นาน %d นาที) เข้ากระเป๋าทันที ส่งให้คนเดิมซ้ำได้", "Friend gets 1 Golden Lucky Scarecrow (Luck x%d, radius %d, %d min) instantly. Can gift again"), LuckConfig.BoosterTiers.x100.Luck, LuckConfig.BoosterTiers.x100.Radius, math.floor(LuckConfig.BoosterTiers.x100.Lifetime / 60)),
		confirmWhat = tr("ส่งหุ่นทองคำนำโชคให้ ", "Send Golden Lucky Scarecrow to "),
		haveText = "",
		has = function() return false end, -- เป็นไอเทม ซื้อซ้ำได้ ไม่มีคำว่ามีแล้ว
		call = function(userId)
			local luckRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("LuckGiftRequest")
			if not luckRequest then return nil end
			return luckRequest:InvokeServer("giftSelect", userId)
		end,
	},
	quota = {
		productId = function() return quotaRemote:GetAttribute("GiftProductId") or 0 end,
		blurb = string.format(tr("เพื่อนจะปลูกได้เพิ่มอีก +%d ต้นถาวร (ส่งให้คนเดิมซ้ำได้ โควต้าสะสม)", "Friend can plant +%d more permanent slots (can gift again, slots stack)"), (quotaRemote:GetAttribute("BoostAmount") or 5)),
		confirmWhat = tr("ส่งโควต้าปลูกให้ ", "Send Plant Slots to "),
		haveText = "",
		has = function() return false end, -- โควต้าซื้อซ้ำได้เรื่อยๆ ไม่มีคำว่ามีแล้ว
		call = function(userId)
			local giftRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("PlantQuotaGiftRequest")
			if not giftRequest then return nil end
			return giftRequest:InvokeServer("giftSelect", userId)
		end,
	},
	autofeeder = {
		productId = function() return AutoFeederConfig.GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้ชามอาหารอัตโนมัติถาวร เก็บอาหารได้ไม่จำกัด สัตว์เลี้ยงกินเองเมื่อหิว", "Friend gets a permanent auto-feeder bowl with unlimited food storage; pets eat automatically when hungry."),
		confirmWhat = tr("ส่งชามอาหารอัตโนมัติให้ ", "Send Auto-Feeder to "),
		haveText = tr("มีชามอาหารแล้ว ✓", "Has auto-feeder ✓"),
		has = function(p) return p:GetAttribute("HasAutoFeeder") == true end,
		call = function(userId)
			local feederRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("AutoFeederRequest")
			if not feederRequest then return nil end
			return feederRequest:InvokeServer("giftSelect", userId)
		end,
	},
	boombox = {
		productId = function() return BoomboxConfig.GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้มิวสิกบ็อกซ์เพนกวินถาวร เปิดเพลงและใส่รหัสเพลงเองได้", "Friend gets the Penguin Music Box permanently: play music and add custom audio IDs"),
		confirmWhat = tr("ส่งมิวสิกบ็อกซ์เพนกวินให้ ", "Send Penguin Music Box to "),
		haveText = tr("มีมิวสิกบ็อกซ์แล้ว ✓", "Has Music Box ✓"),
		has = function(p) return p:GetAttribute("HasBoombox") == true end,
		call = function(userId)
			local boomboxRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("BoomboxGiftRequest")
			if not boomboxRequest then return nil end
			return boomboxRequest:InvokeServer("giftSelect", userId)
		end,
	},
	petslot = {
		productId = function() return PetSlotConfig.GIFT_PRODUCT_ID or 0 end,
		blurb = string.format(tr("เพื่อนจะพาสัตว์เลี้ยงออกมาได้ %d ตัวพร้อมกันถาวร", "Friend can have %d pets out at once permanently"), (PetSlotConfig.BASE_SLOTS + PetSlotConfig.BONUS_SLOTS)),
		confirmWhat = tr("ส่งช่องสัตว์ +1 ให้ ", "Send +1 Pet Slot to "),
		haveText = tr("มีช่องสัตว์ +1 แล้ว ✓", "Has +1 Pet Slot ✓"),
		has = function(p) return (p:GetAttribute("PetSlots") or PetSlotConfig.BASE_SLOTS) > PetSlotConfig.BASE_SLOTS end,
		call = function(userId)
			local slotRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("PetSlotGiftRequest")
			if not slotRequest then return nil end
			return slotRequest:InvokeServer("giftSelect", userId)
		end,
	},
	vip = {
		productId = function() return Config.GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้ VIP ถาวรทันที", "Friend gets VIP permanently instantly"),
		confirmWhat = tr("ส่ง VIP ให้ ", "Send VIP to "),
		haveText = tr("มี VIP แล้ว ✓", "Has VIP ✓"),
		has = function(p) return p:GetAttribute("IsVip") == true or p:GetAttribute("IsSultan") == true end,
		call = function(userId)
			return request:InvokeServer("giftSelect", userId)
		end,
	},
	sultan = {
		productId = function() return SultanConfig.GIFT_PRODUCT_ID or 0 end,
		blurb = tr("เพื่อนจะได้แพ็กสุลต่านครบทุกอย่างทันที (มังกรแดง + สิทธิ์ถาวร + ของแจกครั้งเดียว + VIP)", "Friend gets the full Sultan Pack instantly (Red Dragon + permanent perks + one-time gifts + VIP)"),
		confirmWhat = tr("ส่งแพ็กสุลต่านให้ ", "Send Sultan Pack to "),
		haveText = tr("เป็นสุลต่านแล้ว ✓", "Already Sultan ✓"),
		has = function(p) return p:GetAttribute("IsSultan") == true end,
		call = function(userId)
			local sultanRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("SultanRequest")
			if not sultanRequest then return nil end
			return sultanRequest:InvokeServer("giftSelect", userId)
		end,
	},
}
-- เบ็ดตกปลา Robux ที่มี GiftProductId ใน FishingConfig (ตอนนี้ NightMoth) = ชนิดของขวัญ "rod_<RodId>" (FishingShop ฝั่งเซิร์ฟเวอร์รับคำขอ) เพิ่ม 2026-10-08
local FishingConfig = require(ReplicatedStorage:WaitForChild("FishingConfig"))
for rodId, rodDef in pairs(FishingConfig.Rods) do
	if rodDef.RobuxPrice and rodDef.GiftProductId ~= nil then
		local _, rodLang = Localization.Tr()
		local rodName = FishingConfig.RodName(rodId, rodLang)
		GIFT_KINDS["rod_" .. rodId] = {
			productId = function() return rodDef.GiftProductId or 0 end,
			blurb = string.format(tr("เพื่อนจะได้%sถาวรเข้าแถบไอเทมทันที (โชค x%s ระยะ %d)", "Friend gets the %s permanently, right in the item bar (Luck x%s, range %d)"), rodName, tostring(rodDef.Luck), rodDef.CastDistance),
			confirmWhat = tr("ส่ง", "Send ") .. rodName .. tr("ให้ ", " to "),
			haveText = tr("มีเบ็ดนี้แล้ว ✓", "Has this rod ✓"),
			has = function(p)
				local char, pack = p.Character, p:FindFirstChildOfClass("Backpack")
				for _, loc in ipairs({ pack, char }) do
					for _, tool in ipairs(loc and loc:GetChildren() or {}) do
						if tool:IsA("Tool") and tool:GetAttribute("RodId") == rodId then return true end
					end
				end
				return false
			end,
			call = function(userId)
				local rodGiftRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("FishingRodGiftRequest")
				if not rodGiftRequest then return nil end
				return rodGiftRequest:InvokeServer("giftSelect", rodId, userId)
			end,
		}
	end
end
local function renderGiftDesc()
	local kind = GIFT_KINDS[giftKind]
	local price
	if kind.productId() == 0 then
		price = tr("(Studio: ยังไม่ได้ใส่ ID สินค้า กดส่ง = จำลองการซื้อ)", "(Studio: No product ID set, tap send = simulated purchase)")
	else
		price = tr("ราคา R$ ", "Price R$ ") .. (giftPriceTexts[giftKind] or "…") .. tr(" ต่อเพื่อน 1 คน", " per friend")
	end
	giftDesc.Text = tr("เลือกเพื่อนที่อยู่ในเซิร์ฟเวอร์นี้ ", "Pick a friend in this server. ") .. kind.blurb .. "\n" .. price
end
renderGiftDesc()
for kindName, kind in pairs(GIFT_KINDS) do
	task.spawn(function()
		if kind.productId() == 0 then return end
		local ok, product = pcall(function()
			return MarketplaceService:GetProductInfo(kind.productId(), Enum.InfoType.Product)
		end)
		if ok and product and product.PriceInRobux then
			giftPriceTexts[kindName] = tostring(product.PriceInRobux)
			renderGiftDesc()
		end
	end)
end

local function hasVip(p) -- (ชื่อเดิม) = คนนี้มีของที่กำลังส่งอยู่แล้วไหม ตามชนิดของขวัญ
	return GIFT_KINDS[giftKind].has(p)
end
local rebuildGiftList
local function onGiftSend(target)
	if giftBusy then return end
	if confirmUserId ~= target.UserId or os.clock() - confirmAt > GIFT_CONFIRM_TIME then
		-- กดครั้งแรก = ถามยืนยัน (หน้าจ่ายเงินของ Roblox ไม่บอกชื่อผู้รับ กันกดผิดคน)
		confirmUserId = target.UserId
		confirmAt = os.clock()
		setGiftStatus(GIFT_KINDS[giftKind].confirmWhat .. target.DisplayName .. " (@" .. target.Name .. ")? " .. tr("กด \"ยืนยัน\" อีกครั้ง", "Press \"Confirm\" again"), Color3.fromRGB(215, 140, 30))
		rebuildGiftList(true)
		local stamp = confirmAt
		task.delay(GIFT_CONFIRM_TIME + 0.2, function()
			if confirmAt == stamp and confirmUserId then
				confirmUserId = nil
				if giftMode then
					setGiftStatus("")
					rebuildGiftList(true)
				end
			end
		end)
		return
	end
	confirmUserId = nil
	giftBusy = true
	setGiftStatus(tr("⏳ กำลังเปิดหน้าชำระเงิน...", "⏳ Opening payment..."))
	rebuildGiftList(true)
	local kindNow = GIFT_KINDS[giftKind]
	local ok, res = pcall(function() return kindNow.call(target.UserId) end)
	giftBusy = false
	if ok and type(res) == "table" then
		setGiftStatus(res.message, res.ok and COLOR_GREEN or COLOR_RED)
	else
		setGiftStatus(tr("เกิดข้อผิดพลาด ลองใหม่อีกครั้ง", "An error occurred, try again"), COLOR_RED)
	end
end

-- วาดรายชื่อใหม่เฉพาะตอนมีอะไรเปลี่ยน (คนเข้า/ออก, ได้ VIP, กำลังถามยืนยัน) จะได้ไม่รีเซ็ตตัวเลือกของจอย
rebuildGiftList = function(force)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then table.insert(list, p) end
	end
	-- ทดสอบใน Studio เท่านั้น (ไม่มีเพื่อนจริงให้ลอง): Attribute DevGiftFakeFriends = true บนผู้เล่น = เติมรายชื่อปลอม 3 คน
	if game:GetService("RunService"):IsStudio() and player:GetAttribute("DevGiftFakeFriends") == true then
		for i, f in ipairs({ { 987654321, "เพื่อนทดสอบ A", "friendA", false }, { 987654322, "Friend B (มี VIP)", "friendB", true }, { 987654323, "เพื่อนที่ชื่อยาวมากๆๆๆๆๆๆๆๆๆๆๆๆ", "friend_with_a_long_username", false } }) do
			table.insert(list, { UserId = f[1], DisplayName = f[2], Name = f[3], GetAttribute = function(_, attr) return ((attr == "IsVip" or attr == "IsSultan") and f[4]) or (attr == "PetSlots" and (f[4] and 3 or 2)) or (attr == "HasAutoFeeder" and f[4]) or nil end })
		end
	end
	table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
	local parts = {}
	for _, p in ipairs(list) do
		parts[#parts + 1] = p.UserId .. (hasVip(p) and "v" or "n") .. (confirmUserId == p.UserId and "c" or "")
	end
	local signature = table.concat(parts, ",")
	if signature == giftSignature and not force then return end
	giftSignature = signature
	local selectedId
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(giftList) then selectedId = sel:GetAttribute("UserId") end
	for _, c in ipairs(giftList:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	giftEmpty.Visible = #list == 0
	for i, p in ipairs(list) do
		local row = Instance.new("Frame")
		row.Name = "Row_" .. p.UserId
		row.Size = UDim2.new(1, 0, 0, 46)
		row.BackgroundColor3 = COLOR_CARD
		row.LayoutOrder = i
		row.Parent = giftList
		corner(row, 10)
		local name = label(row, p.DisplayName, 15, COLOR_TEXT, true)
		name.Position = UDim2.new(0, 10, 0, 5)
		name.Size = UDim2.new(1, -122, 0, 18)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local user = label(row, "@" .. p.Name, 12, COLOR_SUB, false)
		user.Position = UDim2.new(0, 10, 0, 24)
		user.Size = UDim2.new(1, -122, 0, 16)
		user.TextTruncate = Enum.TextTruncate.AtEnd
		if hasVip(p) then
			local owned = label(row, GIFT_KINDS[giftKind].haveText, 13, COLOR_SUB, true)
			owned.AnchorPoint = Vector2.new(1, 0.5)
			owned.Position = UDim2.new(1, -10, 0.5, 0)
			owned.Size = UDim2.new(0, 100, 0, 30)
			owned.TextXAlignment = Enum.TextXAlignment.Right
		else
			local confirming = confirmUserId == p.UserId
			local send = button(row, confirming and tr("ยืนยัน ✔", "Confirm ✔") or tr("🎁 ส่ง", "🎁 Send"), confirming and COLOR_GREEN or COLOR_PINK)
			send.Name = "Send"
			send.AnchorPoint = Vector2.new(1, 0.5)
			send.Position = UDim2.new(1, -8, 0.5, 0)
			send.Size = UDim2.new(0, 96, 0, 32)
			send.TextSize = 15
			send:SetAttribute("UserId", p.UserId)
			send.Activated:Connect(function() onGiftSend(p) end)
			if selectedId == p.UserId then GuiService.SelectedObject = send end
		end
	end
end

local function selectGiftDefault()
	if not usingGamepad() then return end
	local first
	for _, row in ipairs(giftList:GetChildren()) do
		local send = row:IsA("Frame") and row:FindFirstChild("Send")
		if send and (not first or row.LayoutOrder < first.Parent.LayoutOrder) then first = send end
	end
	GuiService.SelectedObject = first or giftBack
end
local function enterGift(kind, fromOutside)
	giftKind = GIFT_KINDS[kind] and kind or "vip"
	giftFromOutside = fromOutside == true
	giftSignature = nil
	renderGiftDesc()
	giftMode = true
	confirmUserId = nil
	setGiftStatus("")
	render()
	rebuildGiftList(true)
	selectGiftDefault()
end
local function exitGift()
	if giftFromOutside then close() return end -- เปิดมาจากร้าน: กลับ = ปิดเลย
	giftMode = false
	confirmUserId = nil
	render()
	if usingGamepad() then
		GuiService.SelectedObject = giftSellButton
	end
end
giftSellButton.Activated:Connect(function() enterGift("vip", false) end)
giftBack.Activated:Connect(exitGift)
Players.PlayerAdded:Connect(function() if giftMode and window.Visible then rebuildGiftList(false) end end)
Players.PlayerRemoving:Connect(function() task.defer(function() if giftMode and window.Visible then rebuildGiftList(false) end end) end)
task.spawn(function()
	while true do
		task.wait(1)
		if giftMode and window.Visible then rebuildGiftList(false) end
	end
end)
-- เปิดหน้าของขวัญจากที่อื่น (การ์ด VIP ในร้านสุดพิเศษ): :Fire()
local openGiftRequest = Instance.new("BindableEvent")
openGiftRequest.Name = "OpenVipGift"
openGiftRequest.Parent = gui
openGiftRequest.Event:Connect(function()
	if not GIFT_ENABLED then return end
	if not window.Visible then open() end
	enterGift("vip", true)
end)
-- ส่งแม่มดน้อยให้เพื่อน (ปุ่ม 🎁 บนการ์ดแม่มดน้อยในร้านสุดพิเศษ) 2026-10-15
local openWitchGiftRequest = Instance.new("BindableEvent")
openWitchGiftRequest.Name = "OpenWitchGift"
openWitchGiftRequest.Parent = gui
openWitchGiftRequest.Event:Connect(function()
	if GIFT_KINDS.witch.productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("witch", true)
end)
-- ส่งจิ้งจอกเก้าหางให้เพื่อน (ปุ่ม 🎁 บนการ์ดจิ้งจอกในร้านสุดพิเศษ) 2026-11-04
local openFoxGiftRequest = Instance.new("BindableEvent")
openFoxGiftRequest.Name = "OpenFoxGift"
openFoxGiftRequest.Parent = gui
openFoxGiftRequest.Event:Connect(function()
	if GIFT_KINDS.fox.productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("fox", true)
end)
-- ส่งผีน้อยนักปักหุ่นให้เพื่อน (ปุ่ม 🎁 บนการ์ดผีน้อยในร้านสุดพิเศษ) 2026-11-04
local openGhostGiftRequest = Instance.new("BindableEvent")
openGhostGiftRequest.Name = "OpenGhostGift"
openGhostGiftRequest.Parent = gui
openGhostGiftRequest.Event:Connect(function()
	if GIFT_KINDS.ghost.productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("ghost", true)
end)
-- ส่งแพ็กไม้กวาดแมวเหมียวให้เพื่อน (ปุ่ม 🎁 บนการ์ดในร้านสุดพิเศษ) 2026-11-04
local openBroomGiftRequest = Instance.new("BindableEvent")
openBroomGiftRequest.Name = "OpenBroomGift"
openBroomGiftRequest.Parent = gui
openBroomGiftRequest.Event:Connect(function()
	if GIFT_KINDS.witchbroom.productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("witchbroom", true)
end)
-- ส่งของฟาร์มไก่ให้เพื่อน (การ์ด 🎁 ในร้านลุงไข่ขายไก่ ChickenGui): :Fire("feed" | "hatch") 2026-10-23
local openChickenGiftRequest = Instance.new("BindableEvent")
openChickenGiftRequest.Name = "OpenChickenGift"
openChickenGiftRequest.Parent = gui
openChickenGiftRequest.Event:Connect(function(which)
	if not ChickenConfigGift.Enabled then return end
	local kind = which == "hatch" and "chickenhatch" or "chickenfeed"
	if GIFT_KINDS[kind].productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift(kind, true)
end)
-- ส่งลามะไม่ลานะให้เพื่อน (ปุ่ม 🎁 บนการ์ดลามะในร้านสุดพิเศษ) 2026-10-19
local openLlamaGiftRequest = Instance.new("BindableEvent")
openLlamaGiftRequest.Name = "OpenLlamaGift"
openLlamaGiftRequest.Parent = gui
openLlamaGiftRequest.Event:Connect(function()
	if not MountConfigGift.IsEnabled() then return end
	if GIFT_KINDS.llama.productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("llama", true)
end)
-- ส่งหุ่นทองคำนำโชคให้เพื่อน (ปุ่ม 🎁 บนการ์ดหุ่นทองคำในร้านสุดพิเศษ)
local openLuckGiftRequest = Instance.new("BindableEvent")
openLuckGiftRequest.Name = "OpenLuckGift"
openLuckGiftRequest.Parent = gui
openLuckGiftRequest.Event:Connect(function()
	if (LuckConfig.BoosterTiers.x100.GiftProductId or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("luck", true)
end)
-- ส่งโควต้าปลูกให้เพื่อน (ปุ่ม 🎁 บนการ์ดโควต้าปลูกในร้านสุดพิเศษ)
local openQuotaGiftRequest = Instance.new("BindableEvent")
openQuotaGiftRequest.Name = "OpenQuotaGift"
openQuotaGiftRequest.Parent = gui
openQuotaGiftRequest.Event:Connect(function()
	if (quotaRemote:GetAttribute("GiftProductId") or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("quota", true)
end)
-- ส่งชามอาหารอัตโนมัติให้เพื่อน (ปุ่ม 🎁 บนการ์ดชามในร้านสุดพิเศษ / หน้าขายชามอาหาร)
local openFeederGiftRequest = Instance.new("BindableEvent")
openFeederGiftRequest.Name = "OpenAutoFeederGift"
openFeederGiftRequest.Parent = gui
openFeederGiftRequest.Event:Connect(function()
	if (AutoFeederConfig.GIFT_PRODUCT_ID or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("autofeeder", true)
end)
-- ส่งช่องสัตว์ +1 ให้เพื่อน (ปุ่ม 🎁 บนการ์ดช่องสัตว์ในร้านสุดพิเศษ / แถบช่องสัตว์ในเมนูสัตว์เลี้ยง)
local openPetSlotGiftRequest = Instance.new("BindableEvent")
openPetSlotGiftRequest.Name = "OpenPetSlotGift"
openPetSlotGiftRequest.Parent = gui
openPetSlotGiftRequest.Event:Connect(function()
	if (PetSlotConfig.GIFT_PRODUCT_ID or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("petslot", true)
end)
-- ส่งเบ็ดตกปลา Robux ให้เพื่อน (ปุ่ม 🎁 บนแถวเบ็ดในหน้าต่างร้านตกปลา): :Fire(rodId) เพิ่ม 2026-10-08
local openRodGiftRequest = Instance.new("BindableEvent")
openRodGiftRequest.Name = "OpenRodGift"
openRodGiftRequest.Parent = gui
openRodGiftRequest.Event:Connect(function(rodId)
	local kindName = "rod_" .. tostring(rodId)
	if not GIFT_KINDS[kindName] then return end
	if GIFT_KINDS[kindName].productId() == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift(kindName, true)
end)
-- ส่งมิวสิกบ็อกซ์เพนกวินให้เพื่อน (ปุ่ม 🎁 บนการ์ดมิวสิกบ็อกซ์ในร้านสุดพิเศษ) เพิ่ม 2026-10-08
local openBoomboxGiftRequest = Instance.new("BindableEvent")
openBoomboxGiftRequest.Name = "OpenBoomboxGift"
openBoomboxGiftRequest.Parent = gui
openBoomboxGiftRequest.Event:Connect(function()
	if (BoomboxConfig.GIFT_PRODUCT_ID or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("boombox", true)
end)
-- ส่งแพ็กสุลต่านให้เพื่อน (ปุ่ม 🎁 ในหน้าแพ็กสุลต่าน / การ์ดสุลต่านในร้านสุดพิเศษ)
local openSultanGiftRequest = Instance.new("BindableEvent")
openSultanGiftRequest.Name = "OpenSultanGift"
openSultanGiftRequest.Parent = gui
openSultanGiftRequest.Event:Connect(function()
	if (SultanConfig.GIFT_PRODUCT_ID or 0) == 0 and not game:GetService("RunService"):IsStudio() then return end
	if not window.Visible then open() end
	enterGift("sultan", true)
end)

-- ============ การกดต่างๆ ============
buyButton.Activated:Connect(function()
	if Config.GAMEPASS_ID == 0 then
		buyButton.Text = tr("เร็วๆ นี้ ✨", "Coming soon ✨")
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, Config.GAMEPASS_ID)
end)

textBox:GetPropertyChangedSignal("Text"):Connect(function()
	draft.title = textBox.Text
	if info and info.owned then renderEdit() end
end)

-- บนมือถือคีย์บอร์ดขึ้นมาบังครึ่งล่าง ยกหน้าต่างขึ้นไปชิดบนตอนพิมพ์
textBox.Focused:Connect(function()
	if UserInputService.TouchEnabled then
		window.AnchorPoint = Vector2.new(0.5, 0)
		window.Position = UDim2.new(0.5, 0, 0, 8)
	end
end)
textBox.FocusLost:Connect(function()
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.new(0.5, 0, 0.47, 0)
end)

for id, sw in pairs(swatches) do
	sw.button.Activated:Connect(function()
		if sw.sultan and player:GetAttribute("IsSultan") ~= true then
			setStatus(tr("👑 สีนี้สำหรับแพ็กสุลต่านเท่านั้น", "👑 This color is for Sultan Pack only"), Color3.fromRGB(200, 120, 20))
			return
		end
		draft.color = id
		renderEdit()
	end)
end

local announceBusy = false
announceButton.Activated:Connect(function()
	if announceBusy then return end
	local sultanRequest = ReplicatedStorage.RemoteEvents:FindFirstChild("SultanRequest")
	if not sultanRequest then return end
	announceBusy = true
	local want = player:GetAttribute("SultanJoinAnnounce") == false
	local ok, res = pcall(function() return sultanRequest:InvokeServer("announce", want) end)
	announceBusy = false
	if not (ok and type(res) == "table" and res.ok) then
		setStatus(type(res) == "table" and res.message or tr("เปลี่ยนการประกาศไม่สำเร็จ ลองใหม่อีกครั้ง", "Failed to toggle announcement, try again"), COLOR_RED)
	end
	renderEdit()
end)
-- กดแบบ = พรีวิวเปลี่ยนทันที (pendingStyle) แล้วบันทึก ถ้ายังติดคูลดาวน์ (VipService 3 วิ) รอแล้วบันทึกแบบล่าสุดที่กดให้เอง (2026-12-09)
local STYLE_WAIT = 3.2
local styleBusy, lastStyleSave = false, -math.huge
local function flushStyle()
	if styleBusy or not pendingStyle then return end
	if pendingStyle == player:GetAttribute("SultanTagStyle") then
		pendingStyle = nil
		renderEdit()
		return
	end
	local left = STYLE_WAIT - (os.clock() - lastStyleSave)
	if left > 0 then
		styleBusy = true
		task.delay(left, function()
			styleBusy = false
			flushStyle()
		end)
		return
	end
	local id = pendingStyle
	styleBusy = true
	local ok, res = pcall(function() return request:InvokeServer("style", id) end)
	styleBusy = false
	lastStyleSave = os.clock()
	if pendingStyle == id then pendingStyle = nil end
	if ok and type(res) == "table" then
		setStatus(res.message, res.ok and COLOR_GREEN or COLOR_RED)
	else
		setStatus(tr("เกิดข้อผิดพลาด ลองใหม่อีกครั้ง", "An error occurred, try again"), COLOR_RED)
	end
	renderEdit()
	flushStyle()
end
for id, sb in pairs(styleButtons) do
	sb.button.Activated:Connect(function()
		pendingStyle = id
		renderEdit()
		flushStyle()
	end)
end

for _, attr in ipairs({ "IsSultan", "SultanJoinAnnounce", "SultanTagStyle" }) do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if window.Visible then render() end
	end)
end

showButton.Activated:Connect(function()
	draft.show = not draft.show
	renderEdit()
end)

saveButton.Activated:Connect(function()
	if saving or not (info and info.owned) then return end
	if draftCount() > Config.MAX_TITLE_LENGTH then
		setStatus(tr("สถานะยาวได้ไม่เกิน ", "Status must be at most ") .. Config.MAX_TITLE_LENGTH .. tr(" ตัวอักษร", " characters"), COLOR_RED)
		return
	end
	saving = true
	setStatus("")
	renderEdit()
	local ok, res = pcall(function()
		return request:InvokeServer("save", draft.title, draft.color, draft.show)
	end)
	saving = false
	if ok and type(res) == "table" then
		if res.ok then
			applyInfo(res.info, true)
			setStatus(res.message, res.filtered and Color3.fromRGB(215, 140, 30) or COLOR_GREEN)
		else
			if res.info then info = res.info end
			setStatus(res.message, COLOR_RED)
			renderEdit()
		end
	else
		setStatus(tr("เกิดข้อผิดพลาด ลองใหม่อีกครั้ง", "An error occurred, try again"), COLOR_RED)
		renderEdit()
	end
end)

-- ซื้อ VIP สำเร็จ (หรือเซิร์ฟเวอร์เช็กเสร็จทีหลัง) -> สลับเป็นหน้าตั้งสถานะ
player:GetAttributeChangedSignal("IsVip"):Connect(function()
	if window.Visible then
		refresh(true)
		if player:GetAttribute("IsVip") and usingGamepad() then GuiService.SelectedObject = textBox end
	end
end)

render()

-- ============ ประกาศสุลต่าน (SultanService: เข้าเกม / เพิ่งซื้อแพ็ก) ============
-- แถบทอง-ม่วงกลางบนจอ 5 วิ + ข้อความระบบในแชท
local TweenService = game:GetService("TweenService")
local banner = Instance.new("Frame")
banner.Name = "SultanBanner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 118)
banner.Size = UDim2.new(0, 0, 0, 46)
banner.AutomaticSize = Enum.AutomaticSize.X
banner.BackgroundColor3 = Color3.fromRGB(45, 14, 66)
banner.BackgroundTransparency = 0.1
banner.Visible = false
banner.Parent = gui
corner(banner)
local bannerStroke = stroke(banner, Color3.fromRGB(255, 205, 80), 2.5)
local bannerPad = Instance.new("UIPadding")
bannerPad.PaddingLeft = UDim.new(0, 18)
bannerPad.PaddingRight = UDim.new(0, 18)
bannerPad.Parent = banner
local bannerText = label(banner, "", 18, Color3.new(1, 1, 1), true)
bannerText.Font = Enum.Font.GothamBlack
bannerText.Size = UDim2.new(0, 0, 1, 0)
bannerText.AutomaticSize = Enum.AutomaticSize.X
bannerText.TextStrokeTransparency = 0.5
local bannerGrad = Instance.new("UIGradient")
bannerGrad.Color = Config.SULTAN_BADGE
bannerGrad.Parent = bannerText
localShimmers[bannerGrad] = true
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner
local function fitBanner()
	local vp = workspace.CurrentCamera.ViewportSize
	bannerScale.Scale = vp.Y < 500 and 0.75 or 1
end
fitBanner()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitBanner)

local bannerToken = 0
local function showBanner(text)
	bannerToken += 1
	local token = bannerToken
	bannerText.Text = text
	banner.Visible = true
	bannerScale.Scale = (workspace.CurrentCamera.ViewportSize.Y < 500 and 0.75 or 1) * 0.6
	TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = workspace.CurrentCamera.ViewportSize.Y < 500 and 0.75 or 1 }):Play()
	task.delay(5, function()
		if bannerToken == token then banner.Visible = false end
	end)
end

task.spawn(function()
	local announceEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SultanAnnounce", 60)
	if not announceEvent then return end
	announceEvent.OnClientEvent:Connect(function(displayName, kind)
		if type(displayName) ~= "string" then return end
		local text = kind == "purchase"
			and string.format(tr("🎉 %s ได้เป็นสุลต่านแล้ว! 👑", "🎉 %s became a Sultan! 👑"), displayName)
			or string.format(tr("👑 ท่านสุลต่าน %s เข้าสู่ฟาร์มแล้ว!", "👑 Sultan %s has entered the farm!"), displayName)
		showBanner(text)
		pcall(function()
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general then
				general:DisplaySystemMessage("<font color=\"#FFB43C\"><b>" .. text .. "</b></font>")
			end
		end)
	end)
end)
