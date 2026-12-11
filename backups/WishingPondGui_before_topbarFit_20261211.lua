-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.WishingPondGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- WishingPondGui: ฝั่งผู้เล่นของบ่อนางฟ้าอธิษฐาน (เซิร์ฟ = ServerScriptService.WishingPond, ค่า = WishingPondConfig) ผู้ใช้ขอ 2026-10-18
-- ป้ายเหนือปลายท่าเรือ (นับของเรา n/8) · น้ำกระเซ็น · นางฟ้าลอยขึ้น/จมลง (ทุกคนเห็น) · หน้าต่างเลือกพร (เฉพาะคนที่โยนครบ)
-- เอฟเฟกต์ตอนขอพร + ประกาศในแชท · จอย: เปิดแล้วเลือกการ์ดแรกให้ · ◀▶ เลื่อน · A เลือก · B ปิด

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage:WaitForChild("WishingPondConfig"))
if not Config.Enabled then return end -- 2026-11-13: บ่อปิดอยู่ = ไม่สร้างป้าย "บ่อนางฟ้าอธิษฐาน 0/8" (เดิมป้ายขึ้นลอยกลางทุ่งแม้ปิดบ่อแล้ว)
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local pondEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("WishingPondEvent")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function lang() return Localization.GetLanguage(player) end
local function tr(th, en) return Localization.Pick(lang(), th, en) end
local function wishName(w) return tr(w.Name, w.NameEn) end

local SOUND_FAIRY = "rbxassetid://135847024228435" -- steam-achievement (มีในเกมแล้ว)
local SOUND_WISH = "rbxassetid://371274037"  -- level up

local function playSound(id, parent, volume)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 1.2
	s.SoundGroup = SoundService:FindFirstChild("EffectSounds") -- ทุกเสียงต้องเข้ากลุ่ม (แถบเสียงเอฟเฟกต์)
	if parent and parent:IsA("BasePart") then
		s.RollOffMinDistance = 20
		s.RollOffMaxDistance = 120
	end
	s.Parent = parent or SoundService
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	task.delay(8, function() if s.Parent then s:Destroy() end end)
end

-- ============ เอฟเฟกต์ในโลก ============
local fxFolder = Instance.new("Folder")
fxFolder.Name = "WishingPondFX"
fxFolder.Parent = workspace

local function fxPart(pos)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Position = pos
	p.Parent = fxFolder
	return p
end

local function burst(pos, colors, count, speed, texture)
	local p = fxPart(pos)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	local keys = {}
	for i, c in ipairs(colors) do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), c)) end
	if #keys == 1 then table.insert(keys, ColorSequenceKeypoint.new(1, colors[1])) end
	pe.Color = ColorSequence.new(keys)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.8, 1.6)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, -6, 0)
	pe.LightEmission = 1
	pe.Rate = 0
	pe.Parent = p
	pe:Emit(count)
	task.delay(2.5, function() p:Destroy() end)
end

-- น้ำกระเซ็น + วงคลื่น
local function splash(pos)
	burst(pos + Vector3.new(0, 0.3, 0), { Color3.fromRGB(220, 245, 255), Color3.fromRGB(150, 210, 255) }, 18, 9)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.1, 1, 1)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Color = Color3.fromRGB(235, 250, 255)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.3
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.1, 7, 7), Transparency = 1 }):Play()
	task.delay(1.3, function() ring:Destroy() end)
end

-- ============ นางฟ้า ============
local template = ReplicatedStorage:WaitForChild("WishingFairy")
local fairies = {} -- [Player] = { model, base CFrame, bubble }
local function slotOffset(owner)
	-- หลายคนเรียกพร้อมกัน: เรียงซ้ายขวาไม่ให้ซ้อน
	local used = {}
	for p, f in pairs(fairies) do if p ~= owner then used[f.slot] = true end end
	for _, s in ipairs({ 0, -8, 8, -16, 16 }) do
		if not used[s] then return s end
	end
	return 0
end

local function makeBubble(model, text)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Bubble"
	bb.Size = UDim2.new(0, 260, 0, 70)
	bb.StudsOffset = Vector3.new(0, 6, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 90
	bb.Adornee = model.PrimaryPart
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundColor3 = Color3.fromRGB(255, 245, 252)
	l.BackgroundTransparency = 0.1
	l.TextColor3 = Color3.fromRGB(120, 60, 120)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.TextWrapped = true
	l.Text = text
	l.Parent = bb
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = l
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10) pad.PaddingRight = UDim.new(0, 10) pad.PaddingTop = UDim.new(0, 6) pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = l
	local lim = Instance.new("UITextSizeConstraint") lim.MaxTextSize = 20 lim.Parent = l
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 170, 220) st.Thickness = 2 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = l
	bb.Parent = model
	return l
end

local function sinkFairy(owner)
	local f = fairies[owner]
	if not f then return end
	fairies[owner] = nil
	f.leaving = true
	splash(f.base.Position * Vector3.new(1, 0, 1))
	local start = os.clock()
	task.spawn(function()
		while f.model.Parent and os.clock() - start < 1.6 do
			local a = (os.clock() - start) / 1.6
			f.model:PivotTo(f.base * CFrame.new(0, -9 * a * a, 0) * CFrame.Angles(0, a * math.pi * 3, 0))
			RunService.RenderStepped:Wait()
		end
		f.model:Destroy()
	end)
end

local function riseFairy(owner)
	if fairies[owner] then return fairies[owner] end
	local slot = slotOffset(owner)
	local pos = Config.FAIRY_POS + Vector3.new(slot, 0, 0)
	-- หันหน้าไปทางท่าเรือ (หน้านางฟ้า = -Z ของโมเดล)
	local look = Config.PROMPT_POS * Vector3.new(1, 0, 1) + Vector3.new(0, pos.Y, 0)
	local base = CFrame.lookAt(pos, look)
	local model = template:Clone()
	model.Name = "Fairy_" .. owner.UserId
	model:PivotTo(base * CFrame.new(0, -9, 0))
	model.Parent = fxFolder
	local f = { model = model, base = base, slot = slot, born = os.clock() }
	fairies[owner] = f
	splash(pos * Vector3.new(1, 0, 1))
	burst(pos * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0), { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 170, 230), Color3.fromRGB(170, 220, 255) }, 40, 10)
	playSound(SOUND_FAIRY, model.PrimaryPart, 1.5)
	local isMe = owner == player
	f.bubble = makeBubble(model, isMe and tr("สวัสดีจ้ะ " .. owner.DisplayName .. " อยากขอพรอะไรเอ่ย? ✨", "Hello " .. owner.DisplayName .. "! What is your wish? ✨")
		or tr("🧚 นางฟ้าของ " .. owner.DisplayName, "🧚 " .. owner.DisplayName .. "'s fairy"))
	task.spawn(function()
		while model.Parent and not f.leaving do
			local t = os.clock() - f.born
			local rise = math.min(t / 2.2, 1)
			rise = 1 - (1 - rise) ^ 3 -- ค่อยๆ ชะลอตอนถึงบน
			local bob = math.sin(t * 2) * 0.35 * rise
			local sway = math.sin(t * 1.3) * math.rad(6) * rise
			local spin = (1 - rise) * math.pi * 4
			model:PivotTo(f.base * CFrame.new(0, -9 * (1 - rise) + bob, 0) * CFrame.Angles(0, spin, sway))
			RunService.RenderStepped:Wait()
		end
	end)
	return f
end

-- ============ ป้ายเหนือปลายท่าเรือ (เห็นเฉพาะจำนวนของเรา) ============
local signPart = fxPart(Config.SIGN_POS)
signPart.Name = "WishSign"
local sign = Instance.new("BillboardGui")
sign.Name = "WishSign"
sign.Size = UDim2.new(0, 230, 0, 58)
sign.MaxDistance = 45
sign.Adornee = signPart
sign.Parent = signPart
local signTitle = Instance.new("TextLabel")
signTitle.BackgroundTransparency = 1
signTitle.Size = UDim2.new(1, 0, 0.55, 0)
signTitle.Font = Enum.Font.GothamBold
signTitle.TextScaled = true
signTitle.TextColor3 = Color3.fromRGB(255, 235, 250)
signTitle.TextStrokeColor3 = Color3.fromRGB(150, 60, 140)
signTitle.TextStrokeTransparency = 0
signTitle.Parent = sign
local signCount = signTitle:Clone()
signCount.Position = UDim2.new(0, 0, 0.58, 0)
signCount.Size = UDim2.new(1, 0, 0.42, 0)
signCount.TextColor3 = Color3.fromRGB(255, 250, 200)
signCount.Parent = sign

local function refreshSign()
	signTitle.Text = tr("🧚 บ่อนางฟ้าอธิษฐาน", "🧚 Wishing Pond")
	if player:GetAttribute("WishPending") then
		signCount.Text = tr("✨ กดเพื่อขอพรกับนางฟ้า", "✨ Press to make your wish")
	else
		local n = player:GetAttribute("WishThrows") or 0
		signCount.Text = tr(string.format("โยนผลผลิตลงน้ำ %d/%d ชิ้น", n, Config.THROWS_NEEDED),
			string.format("Throw produce in: %d/%d", n, Config.THROWS_NEEDED))
	end
end
refreshSign()
player:GetAttributeChangedSignal("WishThrows"):Connect(refreshSign)
player:GetAttributeChangedSignal("WishPending"):Connect(refreshSign)

-- คำบน prompt เปลี่ยนตามสถานะของเรา (prompt เป็นของกลาง แก้ฝั่งเราได้ คนอื่นไม่เห็น)
task.spawn(function()
	local anchor = workspace:WaitForChild("WishingPondPrompt", 60)
	local prompt = anchor and anchor:WaitForChild("WishPrompt", 30)
	if not prompt then return end
	local function refreshPrompt()
		prompt.ObjectText = tr("บ่อนางฟ้าอธิษฐาน", "Wishing Pond")
		prompt.ActionText = player:GetAttribute("WishPending") and tr("ขอพรกับนางฟ้า", "Make a wish")
			or tr("โยนผลผลิตลงน้ำ", "Throw produce in")
	end
	refreshPrompt()
	player:GetAttributeChangedSignal("WishPending"):Connect(refreshPrompt)
end)

-- ============ หน้าต่างเลือกพร ============
local COLOR_BG = Color3.fromRGB(255, 247, 253)
local COLOR_TEXT = Color3.fromRGB(110, 55, 110)
local COLOR_BORDER = Color3.fromRGB(230, 150, 210)

local function corner(obj, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 10) c.Parent = obj return c end

local gui = Instance.new("ScreenGui")
gui.Name = "WishingPondGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = playerGui

local WIDTH, HEIGHT = 440, 300
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = gui
corner(main, 18)
do
	local st = Instance.new("UIStroke") st.Color = COLOR_BORDER st.Thickness = 3 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = main
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(235, 225, 255))
	g.Rotation = 90
	g.Parent = main
end
local uiScale = Instance.new("UIScale")
uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 16, 0, 10)
title.Size = UDim2.new(1, -70, 0, 32)
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = COLOR_TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local subtitle = title:Clone()
subtitle.Position = UDim2.new(0, 16, 0, 40)
subtitle.Size = UDim2.new(1, -32, 0, 20)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 14
subtitle.TextColor3 = Color3.fromRGB(150, 100, 150)
subtitle.Parent = main

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Text = "X"
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 17)

local cardsFrame = Instance.new("Frame")
cardsFrame.BackgroundTransparency = 1
cardsFrame.Position = UDim2.new(0, 14, 0, 72)
cardsFrame.Size = UDim2.new(1, -28, 1, -86)
cardsFrame.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = cardsFrame
end

local selectionImage = Instance.new("Frame")
selectionImage.BackgroundTransparency = 1
do
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 200, 60) st.Thickness = 4 st.Parent = selectionImage
	corner(selectionImage, 16)
end

local cards = {}
local sentAt = 0
local function close()
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local function usingGamepad()
	local t = UserInputService:GetLastInputType()
	return t.Name:find("Gamepad") ~= nil
end

-- ============ หน้า 2: ขอพรให้ใคร (ผู้ใช้ขอ 2026-10-18: เลือกรายชื่อเพื่อนให้อวยพรได้) ============
-- รายชื่อ = ตัวเอง + ทุกคนในเซิร์ฟ (เพื่อน Roblox ขึ้นก่อน มีป้าย 💛) เพราะปาร์ตี้/ประกายพรเกิดที่ตัวคนที่ได้รับพร ต้องอยู่เซิร์ฟเดียวกัน
local targetList = Instance.new("ScrollingFrame")
targetList.Name = "Targets"
targetList.Visible = false
targetList.Position = UDim2.new(0, 14, 0, 72)
targetList.Size = UDim2.new(1, -28, 1, -126)
targetList.BackgroundTransparency = 1
targetList.BorderSizePixel = 0
targetList.ScrollBarThickness = 6
targetList.ScrollBarImageColor3 = COLOR_BORDER
targetList.AutomaticCanvasSize = Enum.AutomaticSize.Y
targetList.CanvasSize = UDim2.new()
targetList.ScrollingDirection = Enum.ScrollingDirection.Y
targetList.Selectable = false
targetList.Parent = main
do
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = targetList
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.Parent = targetList
end

local backButton = Instance.new("TextButton")
backButton.Name = "Back"
backButton.Visible = false
backButton.AnchorPoint = Vector2.new(0, 1)
backButton.Position = UDim2.new(0, 14, 1, -12)
backButton.Size = UDim2.new(0, 120, 0, 36)
backButton.BackgroundColor3 = Color3.fromRGB(170, 160, 190)
backButton.Font = Enum.Font.GothamBold
backButton.TextSize = 15
backButton.TextColor3 = Color3.new(1, 1, 1)
backButton.Selectable = true
backButton.SelectionImageObject = selectionImage
backButton.Parent = main
corner(backButton, 18)

local targetRows = {}
local friendCache = {} -- [userId] = true/false (IsFriendsWith รอเน็ต เก็บไว้ไม่ถามซ้ำ)
local function isFriend(p)
	if friendCache[p.UserId] == nil then
		local ok, yes = pcall(function() return player:IsFriendsWith(p.UserId) end)
		friendCache[p.UserId] = ok and yes or false
	end
	return friendCache[p.UserId]
end

local showCards -- ประกาศไว้ก่อน (หน้า 1)

local function sendWish(wish, target)
	if os.clock() - sentAt < 1 then return end
	sentAt = os.clock()
	pondEvent:FireServer("wish", wish.Id, target and target.UserId or player.UserId)
	close()
end

local function targetRow(order, target, wish, friend)
	local isMe = target == player
	local b = Instance.new("TextButton")
	b.Name = "Target_" .. target.UserId
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, 48)
	b.BackgroundColor3 = isMe and Color3.fromRGB(255, 240, 250) or Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Text = ""
	b.Selectable = true
	b.SelectionImageObject = selectionImage
	b.Parent = targetList
	corner(b, 12)
	local st = Instance.new("UIStroke") st.Color = wish.Colors[1] st.Thickness = 1.5 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = b
	local face = Instance.new("ImageLabel")
	face.BackgroundColor3 = Color3.fromRGB(240, 230, 245)
	face.Position = UDim2.new(0, 6, 0.5, -18)
	face.Size = UDim2.new(0, 36, 0, 36)
	face.Parent = b
	corner(face, 18)
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(target.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		end)
		if ok and face.Parent then face.Image = img end
	end)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.new(0, 50, 0, 4)
	name.Size = UDim2.new(1, -170, 0, 22)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 16
	name.TextColor3 = COLOR_TEXT
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = isMe and tr("🙋 ตัวเอง", "🙋 Myself") or target.DisplayName
	name.Parent = b
	local sub = name:Clone()
	sub.Position = UDim2.new(0, 50, 0, 25)
	sub.Size = UDim2.new(1, -170, 0, 18)
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 13
	sub.TextColor3 = Color3.fromRGB(150, 110, 150)
	sub.Text = isMe and ("@" .. target.Name) or ((friend and tr("💛 เพื่อน · ", "💛 Friend · ") or "") .. "@" .. target.Name)
	sub.Parent = b
	local pill = Instance.new("TextLabel")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -8, 0.5, 0)
	pill.Size = UDim2.new(0, 104, 0, 30)
	pill.BackgroundColor3 = wish.Colors[1]
	pill.Font = Enum.Font.GothamBold
	pill.TextSize = 14
	pill.TextColor3 = Color3.new(1, 1, 1)
	pill.Text = tr("✨ อวยพร", "✨ Bless")
	pill.Parent = b
	corner(pill, 15)
	b.Activated:Connect(function()
		if target ~= player and not target.Parent then return end -- ออกเกมไปแล้ว
		sendWish(wish, target)
	end)
	table.insert(targetRows, b)
	return b
end

-- กิจกรรมอรพรวันเกิด (2026-10-19): แถวเจ้าของวันเกิดบนสุด เธอไม่อยู่ในเซิร์ฟก็กดอวยพรได้ (ส่ง "bday" ให้เซิร์ฟเวอร์หาคนเอง)
local function honoreeRow(wish, name)
	local b = Instance.new("TextButton")
	b.Name = "Target_Honoree"
	b.LayoutOrder = 0
	b.Size = UDim2.new(1, 0, 0, 52)
	b.BackgroundColor3 = Color3.fromRGB(255, 232, 244)
	b.AutoButtonColor = true
	b.Text = ""
	b.Selectable = true
	b.SelectionImageObject = selectionImage
	b.Parent = targetList
	corner(b, 12)
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 120, 175) st.Thickness = 2.5 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = b
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.new(0, 6, 0.5, -18)
	icon.Size = UDim2.new(0, 36, 0, 36)
	icon.Font = Enum.Font.GothamBold
	icon.TextSize = 28
	icon.Text = "🎂"
	icon.Parent = b
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 50, 0, 5)
	label.Size = UDim2.new(1, -170, 0, 22)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(200, 50, 120)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = name
	label.Parent = b
	local sub = label:Clone()
	sub.Position = UDim2.new(0, 50, 0, 27)
	sub.Size = UDim2.new(1, -170, 0, 18)
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 13
	sub.TextColor3 = Color3.fromRGB(170, 90, 140)
	sub.Text = tr("🎉 เจ้าของวันเกิดวันนี้ · กิจกรรม", "🎉 Birthday star today · event")
	sub.Parent = b
	local pill = Instance.new("TextLabel")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -8, 0.5, 0)
	pill.Size = UDim2.new(0, 104, 0, 30)
	pill.BackgroundColor3 = Color3.fromRGB(255, 110, 170)
	pill.Font = Enum.Font.GothamBold
	pill.TextSize = 14
	pill.TextColor3 = Color3.new(1, 1, 1)
	pill.Text = tr("🎂 อวยพร", "🎂 Bless")
	pill.Parent = b
	corner(pill, 15)
	b.Activated:Connect(function()
		if os.clock() - sentAt < 1 then return end
		sentAt = os.clock()
		pondEvent:FireServer("wish", wish.Id, "bday")
		close()
	end)
	table.insert(targetRows, b)
	return b
end

local function showTargets(wish)
	for _, r in ipairs(targetRows) do r:Destroy() end
	table.clear(targetRows)
	cardsFrame.Visible = false
	targetList.Visible = true
	backButton.Visible = true
	backButton.Text = tr("← กลับ", "← Back")
	title.Text = wish.Icon .. " " .. tr("ขอ" .. wish.Name .. "ให้ใครดี?", "Who gets the " .. wish.NameEn .. "?")
	subtitle.Text = tr("เลือกตัวเอง หรือเพื่อนในเซิร์ฟนี้ พรจะไปเกิดที่ตัวคนนั้น", "Pick yourself or a friend in this server")
	local others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then table.insert(others, { p = p, friend = isFriend(p) }) end
	end
	table.sort(others, function(a, b)
		if a.friend ~= b.friend then return a.friend end
		return a.p.DisplayName:lower() < b.p.DisplayName:lower()
	end)
	local first = targetRow(1, player, wish, false)
	local honoree = wish.Id == "Birthday" and workspace:GetAttribute("BirthdayEventActive") == true and workspace:GetAttribute("BirthdayEventHonoree")
	if type(honoree) == "string" and honoree:lower() ~= player.Name:lower() then
		first = honoreeRow(wish, honoree)
	end
	for i, e in ipairs(others) do
		if type(honoree) == "string" and e.p.Name:lower() == honoree:lower() then continue end -- เธออยู่ในเซิร์ฟ = ใช้แถวพิเศษด้านบนแทน
		targetRow(i + 1, e.p, wish, e.friend)
	end
	if #others == 0 and type(honoree) ~= "string" then
		local hint = Instance.new("TextLabel")
		hint.Name = "NoFriends"
		hint.LayoutOrder = 99
		hint.BackgroundTransparency = 1
		hint.Size = UDim2.new(1, 0, 0, 40)
		hint.Font = Enum.Font.Gotham
		hint.TextSize = 13
		hint.TextWrapped = true
		hint.TextColor3 = Color3.fromRGB(150, 110, 150)
		hint.Text = tr("ยังไม่มีเพื่อนในเซิร์ฟนี้ ชวนเพื่อนมาเล่นด้วยกันแล้วอวยพรให้เขาได้เลย 💝", "No friends in this server yet. Invite them and bless them here 💝")
		hint.Parent = targetList
		table.insert(targetRows, hint)
	end
	targetList.CanvasPosition = Vector2.new()
	if usingGamepad() then GuiService.SelectedObject = first end
end

backButton.Activated:Connect(function()
	if showCards then showCards() end
end)

local function buildCards()
	for _, c in ipairs(cards) do c:Destroy() end
	table.clear(cards)
	local n = #Config.Wishes
	local w = math.floor((WIDTH - 28 - 12 * (n - 1)) / n)
	for i, wish in ipairs(Config.Wishes) do
		local b = Instance.new("TextButton")
		b.Name = "Wish_" .. wish.Id
		b.LayoutOrder = i
		b.Size = UDim2.new(0, w, 1, 0)
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.AutoButtonColor = true
		b.Text = ""
		b.Selectable = true
		b.SelectionImageObject = selectionImage
		b.Parent = cardsFrame
		corner(b, 16)
		local st = Instance.new("UIStroke") st.Color = wish.Colors[1] st.Thickness = 2.5 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = b
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), wish.Colors[1]:Lerp(Color3.new(1, 1, 1), 0.7))
		g.Rotation = 90
		g.Parent = b
		local icon = Instance.new("TextLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.new(0, 0, 0, 8)
		icon.Size = UDim2.new(1, 0, 0, 56)
		icon.Font = Enum.Font.GothamBold
		icon.TextSize = 48
		icon.Text = wish.Icon
		icon.Parent = b
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.new(0, 8, 0, 66)
		name.Size = UDim2.new(1, -16, 0, 26)
		name.Font = Enum.Font.GothamBold
		name.TextSize = 19
		name.TextColor3 = COLOR_TEXT
		name.Text = wishName(wish)
		name.Parent = b
		local desc = name:Clone()
		desc.Position = UDim2.new(0, 10, 0, 94)
		desc.Size = UDim2.new(1, -20, 1, -136)
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 14
		desc.TextWrapped = true
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.TextColor3 = Color3.fromRGB(130, 90, 130)
		desc.Text = tr(wish.Desc, wish.DescEn)
		desc.Parent = b
		local pill = Instance.new("TextLabel")
		pill.AnchorPoint = Vector2.new(0.5, 1)
		pill.Position = UDim2.new(0.5, 0, 1, -10)
		pill.Size = UDim2.new(1, -24, 0, 30)
		pill.BackgroundColor3 = wish.Colors[1]
		pill.Font = Enum.Font.GothamBold
		pill.TextSize = 15
		pill.TextColor3 = Color3.new(1, 1, 1)
		pill.Text = tr("✨ ขอพรนี้", "✨ Wish this")
		pill.Parent = b
		corner(pill, 15)
		b.Activated:Connect(function()
			showTargets(wish) -- เลือกคนที่จะได้รับพรก่อนส่ง
		end)
		table.insert(cards, b)
	end
end

showCards = function()
	targetList.Visible = false
	backButton.Visible = false
	cardsFrame.Visible = true
	title.Text = tr("🧚 นางฟ้าให้พร 1 ข้อ", "🧚 The fairy grants you one wish")
	subtitle.Text = tr("เลือกพร แล้วเลือกว่าจะขอให้ตัวเองหรือเพื่อน", "Pick a wish, then choose yourself or a friend")
	buildCards()
	if usingGamepad() and cards[1] then GuiService.SelectedObject = cards[1] end
end

local function openChooser()
	gui.Enabled = true
	showCards()
end

closeButton.Activated:Connect(function()
	close()
	pondEvent:FireServer("close")
end)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB then
		if targetList.Visible then showCards() else close() end -- B หน้าเลือกคน = กลับหน้าพร
	end
end)

-- ============ ขอพรแล้ว ============
local function announce(text)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general then
		pcall(function() general:DisplaySystemMessage("<font color=\"#FF8FD0\"><b>" .. text .. "</b></font>") end)
	end
end

-- ============ ปาร์ตี้พรวันเกิด (ผู้ใช้ขอ 2026-10-18: ของขวัญตกลงมารอบตัว + เพลง Happy Birthday) ============
-- เพลง: "Happy Birthday Party (d)" ของ APMOfficial (ไลเซนส์ใช้ได้ทุกเกม) ยาว ~27 วิ เล่นที่ตัวคนขอพร คนใกล้ๆ ได้ยินด้วย
-- ทุกเครื่องทำเอฟเฟกต์เอง (กล่องของขวัญเป็นของตกแต่ง เก็บไม่ได้ ไม่มีผลกับเกม)
local SOUND_BIRTHDAY = "rbxassetid://9043577511"
local PARTY_SECONDS = 27
local GIFT_COUNT = 18
local GIFT_COLORS = {
	{ Color3.fromRGB(255, 110, 150), Color3.fromRGB(255, 230, 120) },
	{ Color3.fromRGB(110, 190, 255), Color3.fromRGB(255, 255, 255) },
	{ Color3.fromRGB(150, 220, 120), Color3.fromRGB(255, 120, 120) },
	{ Color3.fromRGB(190, 140, 255), Color3.fromRGB(255, 220, 90) },
	{ Color3.fromRGB(255, 200, 90), Color3.fromRGB(230, 80, 120) },
}

local function newGift()
	local pair = GIFT_COLORS[math.random(1, #GIFT_COLORS)]
	local s = 1.4 + math.random() * 1.0
	local m = Instance.new("Model")
	m.Name = "BirthdayGift"
	local function p(name, size, color, offset, shape, mat)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.Color = color
		part.Material = mat or Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = offset
		part.Parent = m
		return part
	end
	local box = p("Box", Vector3.new(s, s * 0.85, s), pair[1], CFrame.new(0, 0, 0))
	m.PrimaryPart = box
	p("Lid", Vector3.new(s * 1.08, s * 0.2, s * 1.08), pair[1]:Lerp(Color3.new(1, 1, 1), 0.15), CFrame.new(0, s * 0.47, 0))
	p("RibbonX", Vector3.new(s * 1.1, s * 1.08, s * 0.18), pair[2], CFrame.new(0, 0.05 * s, 0))
	p("RibbonZ", Vector3.new(s * 0.18, s * 1.08, s * 1.1), pair[2], CFrame.new(0, 0.05 * s, 0))
	p("BowL", Vector3.new(s * 0.32, s * 0.32, s * 0.32), pair[2], CFrame.new(-s * 0.16, s * 0.68, 0), Enum.PartType.Ball)
	p("BowR", Vector3.new(s * 0.32, s * 0.32, s * 0.32), pair[2], CFrame.new(s * 0.16, s * 0.68, 0), Enum.PartType.Ball)
	return m, s
end

-- หาจุดตก: พื้น/ท่าเรือ/ผิวน้ำใต้จุดนั้น (ไม่นับตัวละครและเอฟเฟกต์)
local function landingY(x, z, fromY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { fxFolder }
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = false
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -80, 0), params)
	return hit and hit.Position.Y or (fromY - 30), hit and hit.Material == Enum.Material.Water
end

local function dropGift(center)
	local ang = math.random() * math.pi * 2
	local r = 3 + math.random() * 11
	local x, z = center.X + math.cos(ang) * r, center.Z + math.sin(ang) * r
	local topY = center.Y + 26 + math.random() * 8
	local groundY, inWater = landingY(x, z, center.Y + 20)
	local gift, s = newGift()
	local restY = groundY + s * 0.42 - (inWater and s * 0.3 or 0)
	local yaw = math.random() * math.pi * 2
	gift:PivotTo(CFrame.new(x, topY, z))
	gift.Parent = fxFolder
	-- พร่าเล็กๆ ประกายตามกล่องตอนตก
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, s * 0.4, 0) a0.Parent = gift.PrimaryPart
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -s * 0.4, 0) a1.Parent = gift.PrimaryPart
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0 trail.Attachment1 = a1
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 245, 200))
	trail.LightEmission = 1
	trail.Lifetime = 0.3
	trail.Transparency = NumberSequence.new(0.4, 1)
	trail.Parent = gift.PrimaryPart
	local fall = 1.1 + math.random() * 0.4
	local start = os.clock()
	while gift.Parent do
		local t = os.clock() - start
		if t >= fall then break end
		local a = t / fall
		local y = topY + (restY - topY) * a * a -- ตกเร็วขึ้นเรื่อยๆ เหมือนแรงโน้มถ่วง
		gift:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(math.sin(t * 9) * 0.5, yaw + t * 6, math.cos(t * 7) * 0.5))
		RunService.RenderStepped:Wait()
	end
	if not gift.Parent then return end
	trail.Enabled = false
	if inWater then
		splash(Vector3.new(x, groundY, z))
	else
		burst(Vector3.new(x, groundY + 0.5, z), { Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 200, 230) }, 10, 5)
	end
	-- เด้งเบาๆ แล้ววางนิ่ง (ตกน้ำ = ลอยโยกจนกล่องถูกลบ) ทำแยก task เพื่อคืนกล่องให้ตั้งเวลาระเบิดได้เสมอ
	task.spawn(function()
		local landed = os.clock()
		while gift.Parent do
			local t = os.clock() - landed
			local bounce = t < 0.6 and math.abs(math.sin(t / 0.6 * math.pi * 2)) * (0.6 - t) * 1.6 or 0
			local bob = inWater and math.sin(t * 2 + x) * 0.15 or 0
			gift:PivotTo(CFrame.new(x, restY + bounce + bob, z) * CFrame.Angles(0, yaw, inWater and math.sin(t * 1.5 + z) * 0.12 or 0))
			if t > 0.6 and not inWater then break end
			RunService.RenderStepped:Wait()
		end
	end)
	return gift
end

-- ตอนเพลง Happy Birthday เล่น: เบาเพลงพื้นหลังของเกมลงเหลือน้อยสุด (ผู้ใช้ขอ 2026-10-18) แล้วค่อยๆ คืนเมื่อเพลงจบ
-- ใช้ SoundService.BackgroundMusicDuck (สร้างใน BackgroundMusic) ไม่แตะค่าแถบเพลงที่ผู้เล่นตั้งเอง · หลายปาร์ตี้ซ้อนกัน = นับจำนวน คืนเสียงเมื่อจบครบทุกงาน
local DUCK_VOLUME = 0
local DUCK_HEAR_DISTANCE = 80 -- คนอยู่ใกล้งานไม่เกินเท่านี้ (ได้ยินเพลงชัด) ก็เบาเพลงพื้นหลังด้วย
local duckCount = 0
local function setDuck(on)
	duckCount = math.max(0, duckCount + (on and 1 or -1))
	local group = SoundService:FindFirstChild("BackgroundMusicDuck")
	if not group then return end
	local target = duckCount > 0 and DUCK_VOLUME or 1
	TweenService:Create(group, TweenInfo.new(duckCount > 0 and 0.8 or 2), { Volume = target }):Play()
end

local function birthdayParty(owner, hrp, honoree)
	if not hrp.Parent then return end
	-- เพลง
	local song = Instance.new("Sound")
	song.Name = "HappyBirthdaySong"
	song.SoundId = SOUND_BIRTHDAY
	song.Volume = owner == player and 2.2 or 1.8 -- กลุ่ม EffectSounds คูณ ~0.4
	song.SoundGroup = SoundService:FindFirstChild("EffectSounds")
	song.RollOffMinDistance = 30
	song.RollOffMaxDistance = 160
	song.Parent = hrp
	song:Play()
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local ducked = owner == player or (myRoot ~= nil and (myRoot.Position - hrp.Position).Magnitude <= DUCK_HEAR_DISTANCE)
	if ducked then setDuck(true) end
	local function finish()
		if ducked then
			ducked = false
			setDuck(false)
		end
	end
	song.Ended:Once(finish)
	song.Destroying:Once(finish)
	task.delay(PARTY_SECONDS + 3, function()
		finish()
		if song.Parent then song:Destroy() end
	end)
	-- ป้าย Happy Birthday เหนือหัว
	local head = owner.Character and owner.Character:FindFirstChild("Head")
	local bb = Instance.new("BillboardGui")
	bb.Name = "HappyBirthdayBanner"
	bb.Size = UDim2.new(0, 420, 0, 48) -- กว้างพอให้ชื่ออยู่บรรทัดเดียว
	bb.StudsOffset = Vector3.new(0, 6.5, 0)
	bb.MaxDistance = 120
	bb.Adornee = head or hrp
	bb.Parent = fxFolder
	local txt = Instance.new("TextLabel")
	txt.BackgroundTransparency = 1
	txt.Size = UDim2.new(1, 0, 1, 0)
	txt.Font = Enum.Font.FredokaOne
	txt.TextScaled = true
	txt.TextColor3 = Color3.new(1, 1, 1)
	txt.TextStrokeTransparency = 0
	txt.TextStrokeColor3 = Color3.fromRGB(200, 60, 120)
	txt.Text = "🎂 Happy Birthday " .. (honoree or owner.DisplayName) .. "! 🎉"
	txt.Parent = bb
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 180)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 230, 110)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(130, 220, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 150, 255)),
	})
	grad.Parent = txt
	task.spawn(function()
		local start = os.clock()
		while bb.Parent and os.clock() - start < PARTY_SECONDS do
			local t = os.clock() - start
			grad.Offset = Vector2.new(math.sin(t * 1.5) * 0.4, 0)
			bb.StudsOffset = Vector3.new(0, 6.5 + math.abs(math.sin(t * 3)) * 0.6, 0)
			RunService.RenderStepped:Wait()
		end
		bb:Destroy()
	end)
	-- ของขวัญตกรอบตัวคนที่ได้รับพร (ทยอยตกช่วง 6 วิแรก) อยู่จนเพลงจบแล้วระเบิดเป็นพลุกระดาษ
	-- ผู้ใช้ขอ 2026-10-18: ตกตามตัวคนได้รับพร ทุกกล่องใช้ตำแหน่งตอนที่กล่องนั้นเริ่มตก (เพื่อนเดิน/เกิดใหม่ กล่องก็ตามไป) ตัวละครไม่อยู่ = ใช้จุดล่าสุดที่เห็น
	local lastCenter = hrp.Position
	local function receiverPos()
		local char = owner.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then lastCenter = root.Position end
		return lastCenter
	end
	local partyEnd = os.clock() + PARTY_SECONDS
	for i = 1, GIFT_COUNT do
		task.delay((i - 1) * (6 / GIFT_COUNT) + math.random() * 0.2, function()
			if not owner.Parent then return end -- คนได้รับพรออกเกมแล้ว
			local gift = dropGift(receiverPos())
			if not gift then return end
			task.delay(math.max(0.5, partyEnd - os.clock()) + math.random() * 1.5, function()
				if gift.Parent then
					local pos = gift:GetPivot().Position
					gift:Destroy()
					burst(pos, { Color3.fromRGB(255, 120, 170), Color3.fromRGB(255, 220, 90), Color3.fromRGB(120, 210, 255), Color3.fromRGB(150, 240, 140) }, 25, 10)
				end
			end)
		end)
	end
end

-- owner = คนที่โยนครบและขอพร · target = คนที่ได้รับพร (ตัวเองหรือเพื่อน)
-- honoree = ชื่อเจ้าของวันเกิดที่ไม่อยู่ในเซิร์ฟ (กิจกรรมอรพรวันเกิด 2026-10-19): ปาร์ตี้เกิดที่คนอวยพร ป้ายเป็นชื่อเธอ
local function onWish(owner, wishId, target, honoree)
	local wish = Config.GetWish(wishId)
	if not wish then return end
	if typeof(target) ~= "Instance" or not target:IsA("Player") then target = owner end
	local forFriend = target ~= owner
	local f = fairies[owner] or riseFairy(owner)
	local fairyPos = f.model.PrimaryPart and f.model.PrimaryPart.Position or Config.FAIRY_POS
	if f.bubble then
		local text
		if honoree then
			text = tr("ส่งพรวันเกิดให้ " .. honoree .. " แล้วจ้า 💝", "Sending birthday wishes to " .. honoree .. " 💝")
		elseif forFriend and target == player then
			text = tr(owner.DisplayName .. " ขอพรให้คุณจ้ะ! ", owner.DisplayName .. " wished this for you! ") .. tr(wish.Blessing, wish.BlessingEn)
		elseif forFriend then
			text = tr("ส่ง" .. wish.Name .. "ให้ " .. target.DisplayName .. " แล้วจ้า 💝", "Sending a " .. wish.NameEn .. " to " .. target.DisplayName .. " 💝")
		elseif owner == player then
			text = tr(wish.Blessing, wish.BlessingEn)
		else
			text = tr(owner.DisplayName .. " ขอ" .. wish.Name, owner.DisplayName .. " wished for " .. wish.NameEn)
		end
		f.bubble.Text = wish.Icon .. " " .. text
	end
	burst(fairyPos + Vector3.new(0, 2, 0), wish.Colors, 60, 14)
	-- พรพุ่งจากนางฟ้าไปหาคนที่ได้รับพร (เพื่อนอยู่ไกล = พุ่งนานขึ้นนิดหน่อย)
	local char = target.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(1.2, 1.2, 1.2)
		orb.Material = Enum.Material.Neon
		orb.Color = wish.Colors[1]
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanQuery = false
		orb.CanTouch = false
		orb.CastShadow = false
		orb.Position = fairyPos + Vector3.new(0, 2, 0)
		orb.Parent = fxFolder
		local trailA = Instance.new("Attachment") trailA.Position = Vector3.new(0, 0.5, 0) trailA.Parent = orb
		local trailB = Instance.new("Attachment") trailB.Position = Vector3.new(0, -0.5, 0) trailB.Parent = orb
		local trail = Instance.new("Trail")
		trail.Attachment0 = trailA trail.Attachment1 = trailB
		trail.Color = ColorSequence.new(wish.Colors[1], wish.Colors[2] or wish.Colors[1])
		trail.LightEmission = 1
		trail.Lifetime = 0.5
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = orb
		task.spawn(function()
			local from, start = orb.Position, os.clock()
			local dur = math.clamp((hrp.Position - from).Magnitude / 40, 1, 3)
			while os.clock() - start < dur do
				local a = (os.clock() - start) / dur
				local to = hrp.Parent and hrp.Position or from
				orb.Position = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 5, 0)
				RunService.RenderStepped:Wait()
			end
			orb:Destroy()
			if hrp.Parent then
				burst(hrp.Position + Vector3.new(0, 1, 0), wish.Colors, 80, 16)
				if wish.Id == "Birthday" then
					birthdayParty(target, hrp, honoree)
					-- พลุสีพุ่งขึ้นฟ้า 3 ลูก
					for k = 1, 3 do
						task.delay(0.35 * k, function()
							if hrp.Parent then
								burst(hrp.Position + Vector3.new(math.random(-6, 6), 12 + math.random(0, 5), math.random(-6, 6)), { wish.Colors[k], wish.Colors[k + 1] or wish.Colors[1] }, 70, 18)
							end
						end)
					end
				else
					-- งานสร้างสรรค์: ดาวสีรุ้งวนรอบตัว
					for k = 0, 7 do
						task.delay(0.08 * k, function()
							if hrp.Parent then
								local a = k / 8 * math.pi * 2
								burst(hrp.Position + Vector3.new(math.cos(a) * 4, 2 + k * 0.4, math.sin(a) * 4), { wish.Colors[(k % #wish.Colors) + 1] }, 20, 6)
							end
						end)
					end
				end
			end
		end)
	end
	playSound(SOUND_WISH, f.model.PrimaryPart, 1.4)
	if honoree then
		announce(tr(string.format("🧚 %s โยนผลผลิตครบ %d ชิ้น แล้วอวยพรวันเกิดให้ %s 🎂", owner.DisplayName, Config.THROWS_NEEDED, honoree),
			string.format("🧚 %s threw %d produce into the pond and wished %s a happy birthday 🎂", owner.DisplayName, Config.THROWS_NEEDED, honoree)))
	elseif forFriend then
		announce(tr(string.format("🧚 %s โยนผลผลิตครบ %d ชิ้น แล้วขอ%sให้ %s %s", owner.DisplayName, Config.THROWS_NEEDED, wish.Name, target.DisplayName, wish.Icon),
			string.format("🧚 %s threw %d produce into the pond and wished a %s for %s %s", owner.DisplayName, Config.THROWS_NEEDED, wish.NameEn, target.DisplayName, wish.Icon)))
	else
		announce(tr(string.format("🧚 %s โยนผลผลิตครบ %d ชิ้น นางฟ้าขึ้นมาให้%s %s", owner.DisplayName, Config.THROWS_NEEDED, wish.Name, wish.Icon),
			string.format("🧚 %s threw %d produce into the pond and the fairy granted a %s %s", owner.DisplayName, Config.THROWS_NEEDED, wish.NameEn, wish.Icon)))
	end
	task.delay(6, function()
		if fairies[owner] == f then sinkFairy(owner) end
	end)
end

pondEvent.OnClientEvent:Connect(function(action, a, b, c, d)
	if action == "splash" and typeof(a) == "Vector3" then
		splash(a)
	elseif action == "fairy" and typeof(a) == "Instance" then
		riseFairy(a)
	elseif action == "choose" then
		-- ให้เห็นนางฟ้าลอยขึ้นมาก่อน ค่อยเปิดหน้าต่าง
		local f = fairies[player]
		local wait = f and math.max(0, 2.2 - (os.clock() - f.born)) or 0
		task.delay(wait, function()
			if player:GetAttribute("WishPending") then openChooser() end
		end)
	elseif action == "wish" and typeof(a) == "Instance" then
		onWish(a, b, c, type(d) == "string" and d or nil)
	elseif action == "leave" and typeof(a) == "Instance" then
		if a == player then close() end
		sinkFairy(a)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	if fairies[p] then sinkFairy(p) end
end)
