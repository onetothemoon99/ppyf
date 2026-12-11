-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.MountGachaGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- MountGachaGui: หน้าต่างตู้สุ่มสัตว์ขี่ (2026-10-15) เปิดตอนกด E ที่ตู้ในแมพ (MountGachaService ส่ง MountGachaOpen มา)
-- การสุ่มทั้งหมดทำที่เซิร์ฟเวอร์ หน้าจอนี้แค่ส่งคำขอแล้วแสดงผล · แสดงอัตราออกรายตัวเสมอ
-- สุ่มเสร็จ: กงล้อหมุน (เห็นแค่เงาดำของแต่ละชิ้น) หยุดที่ของที่ได้ (10 ครั้ง = ชิ้นที่ดีที่สุด) แล้วโชว์โมเดลจริง ค่อยโชว์การ์ดผลลัพธ์ (แตะ/A/B เพื่อข้าม)
-- ระหว่างสุ่มจนกด "ตกลง" ปิดหน้าต่างไม่ได้ · Attribute MountGachaBusy / MountGachaRevealing บอกสคริปต์อื่น
-- รูปสัตว์: ถ้ามีโมเดลใน ReplicatedStorage.MountPreviewModels ใช้โมเดล 3D ไม่งั้นใช้อีโมจิ (MountConfig Icon)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local tr, lang = Localization.Tr()
local MountConfig = require(ReplicatedStorage:WaitForChild("MountConfig"))

local player = Players.LocalPlayer
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local request = remoteEvents:WaitForChild("MountGachaRequest")
local openEvent = remoteEvents:WaitForChild("MountGachaOpen")

local COLOR_BG = Color3.fromRGB(245, 252, 250)
local COLOR_TEXT = Color3.fromRGB(60, 60, 80)
local COLOR_SUB = Color3.fromRGB(110, 110, 130)
local COLOR_MINT = Color3.fromRGB(175, 235, 215)
local COLOR_LAVENDER = Color3.fromRGB(215, 200, 250)
local COLOR_GREEN = Color3.fromRGB(160, 230, 160)
local COLOR_DISABLED = Color3.fromRGB(210, 210, 215)

-- สีไล่ระดับของระดับสูง (ตำนาน = ทองชมพู, ลับ = ม่วงส้มฮาโลวีน)
local GRADIENTS = {
	Legendary = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 210, 255)),
	}),
	Secret = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 120, 255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 120, 255)),
	}),
}

local function rarity(id) return MountConfig.Rarities[id] or MountConfig.Rarities.Common end
local function rarityName(id) local r = rarity(id) return lang == "th" and r.Name or r.NameEn end
local function rank(id) return MountConfig.RarityRank(id) end
local function mountName(id)
	local def = MountConfig.Entry(id)
	if not def then return id end
	return lang == "th" and def.DisplayName or def.DisplayNameEn
end
local function mountDesc(id)
	local def = MountConfig.Entry(id)
	if not def then return "" end
	return lang == "th" and def.Desc or def.DescEn
end

local info
local working = false

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = obj; return c end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size or 14
	l.TextColor3 = color or COLOR_TEXT
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextWrapped = true
	l.Parent = parent
	return l
end
local function button(parent, text, color)
	local b = Instance.new("TextButton")
	b.Text = text
	b.TextSize = 14
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = COLOR_TEXT
	b.BackgroundColor3 = color or COLOR_MINT
	b.AutoButtonColor = true
	b.Selectable = true
	b.Parent = parent
	corner(b, 10)
	return b
end

-- รูปสัตว์ขี่: โมเดล 3D (ถ้ามี) หรืออีโมจิ
local previewFolder = ReplicatedStorage:FindFirstChild("MountPreviewModels")

-- โหลดเมชรูปสัตว์ขี่ไว้ก่อน (ไม่งั้นเปิดหน้าต่างครั้งแรกบางตัวยังเป็นช่องว่าง)
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("MountPreviewModels", 30)
	if folder then pcall(function() game:GetService("ContentProvider"):PreloadAsync(folder:GetDescendants()) end) end
end)
local function addPicture(parent, mountId, size, position, z)
	local template = previewFolder and previewFolder:FindFirstChild(mountId)
	if not template then
		local def = MountConfig.Entry(mountId)
		local t = label(parent, def and def.Icon or "🐾", 30)
		t.Size = size
		t.Position = position
		t.TextScaled = true
		t.ZIndex = z
		return t
	end
	local vp = Instance.new("ViewportFrame")
	vp.Size = size
	vp.Position = position
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.ZIndex = z
	vp.Parent = parent
	local model = template:Clone()
	for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	model.Parent = vp
	local cf, bbox = model:GetBoundingBox()
	local front = model:GetPivot().LookVector
	local radius = bbox.Magnitude / 2
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(cf.Position + (front + model:GetPivot().RightVector * 0.6).Unit * (radius / math.sin(math.rad(15)) * 0.8) + Vector3.new(0, radius * 0.3, 0), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

-- ============ หน้าต่างหลัก ============
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MountGachaGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 8
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Enabled = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local WIDTH, HEIGHT = 600, 400
local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, WIDTH, 0, HEIGHT)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.BackgroundColor3 = COLOR_BG
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Active = true
main.Parent = screenGui
corner(main, 16)
local mainStroke = Instance.new("UIStroke"); mainStroke.Color = Color3.fromRGB(120, 150, 170); mainStroke.Thickness = 2; mainStroke.Parent = main

local uiScale = Instance.new("UIScale"); uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, tr("🐴 ตู้สุ่มสัตว์ขี่", "🐴 Mount Capsule Machine"), 20, COLOR_TEXT, true)
title.Size = UDim2.new(1, -60, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextXAlignment = Enum.TextXAlignment.Left

local closeButton = button(main, "X", Color3.fromRGB(255, 190, 190))
closeButton.Name = "Close"
closeButton.Size = UDim2.new(0, 34, 0, 34)
closeButton.Position = UDim2.new(1, -44, 0, 10)
closeButton.Activated:Connect(function() screenGui.Enabled = false end)

-- ซ้าย: เหรียญ + ปุ่มสุ่ม
local left = Instance.new("Frame")
left.BackgroundColor3 = Color3.fromRGB(230, 247, 242)
left.Size = UDim2.new(0, 250, 1, -64)
left.Position = UDim2.new(0, 16, 0, 52)
left.Parent = main
corner(left, 12)

local coinLabel = label(left, "", 18, COLOR_TEXT, true)
coinLabel.Size = UDim2.new(1, -20, 0, 28)
coinLabel.Position = UDim2.new(0, 10, 0, 10)

local priceLabel = label(left, "", 12, COLOR_SUB)
priceLabel.Size = UDim2.new(1, -20, 0, 34)
priceLabel.Position = UDim2.new(0, 10, 0, 40)
priceLabel.TextYAlignment = Enum.TextYAlignment.Top

local roll1 = button(left, "", COLOR_MINT)
roll1.Name = "Roll1"
roll1.Size = UDim2.new(1, -20, 0, 54)
roll1.Position = UDim2.new(0, 10, 0, 82)
roll1.TextSize = 16
roll1.TextWrapped = true

local roll10 = button(left, "", COLOR_LAVENDER)
roll10.Name = "Roll10"
roll10.Size = UDim2.new(1, -20, 0, 54)
roll10.Position = UDim2.new(0, 10, 0, 144)
roll10.TextSize = 16
roll10.TextWrapped = true

local ownedLabel = label(left, "", 13, COLOR_TEXT, true)
ownedLabel.Size = UDim2.new(1, -20, 0, 20)
ownedLabel.Position = UDim2.new(0, 10, 0, 208)

local statusLabel = label(left, "", 12, Color3.fromRGB(200, 80, 80), true)
statusLabel.Size = UDim2.new(1, -20, 0, 60)
statusLabel.Position = UDim2.new(0, 10, 0, 232)
statusLabel.TextYAlignment = Enum.TextYAlignment.Top

local hint = label(left, tr("ขี่ได้จากตู้ตกแต่ง 🗄️ แท็บ 🐴 สัตว์ขี่ (คอมกด H)", "Ride from the 🗄️ Decor Cabinet, 🐴 Mounts tab (or press H)"), 11, COLOR_SUB)
hint.Size = UDim2.new(1, -20, 0, 30)
hint.AnchorPoint = Vector2.new(0, 1)
hint.Position = UDim2.new(0, 10, 1, -6)

-- ขวา: อัตราออก + รายชื่อ
local right = Instance.new("ScrollingFrame")
right.Name = "Odds"
right.BackgroundColor3 = Color3.fromRGB(240, 238, 252)
right.Size = UDim2.new(1, -298, 1, -64)
right.Position = UDim2.new(0, 282, 0, 52)
right.ScrollBarThickness = 6
right.CanvasSize = UDim2.new()
right.BorderSizePixel = 0
right.Selectable = false
right.Parent = main
corner(right, 12)
local rightPad = Instance.new("UIPadding"); rightPad.PaddingTop = UDim.new(0, 8); rightPad.PaddingLeft = UDim.new(0, 8); rightPad.PaddingRight = UDim.new(0, 12); rightPad.PaddingBottom = UDim.new(0, 8); rightPad.Parent = right
local rightLayout = Instance.new("UIListLayout"); rightLayout.Padding = UDim.new(0, 6); rightLayout.SortOrder = Enum.SortOrder.LayoutOrder; rightLayout.Parent = right
-- เนื้อหาใต้ UIScale: AbsoluteContentSize เป็นขนาดหลังย่อ ต้องหารคืน ไม่งั้นมือถือเลื่อนไม่สุด
local function updateCanvas()
	right.CanvasSize = UDim2.new(0, 0, 0, rightLayout.AbsoluteContentSize.Y / math.max(uiScale.Scale, 0.01) + 20)
end
rightLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
uiScale:GetPropertyChangedSignal("Scale"):Connect(updateCanvas)

-- ============ หน้าผลลัพธ์ ============
local resultOverlay = Instance.new("Frame")
resultOverlay.Name = "Results"
resultOverlay.Size = UDim2.new(1, 0, 1, 0)
resultOverlay.BackgroundColor3 = Color3.fromRGB(25, 35, 45)
resultOverlay.BackgroundTransparency = 0.2
resultOverlay.Visible = false
resultOverlay.Active = true
resultOverlay.ZIndex = 20
resultOverlay.SelectionGroup = true
resultOverlay.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
resultOverlay.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
resultOverlay.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
resultOverlay.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
resultOverlay.Parent = main
corner(resultOverlay, 16)

local resultTitle = label(resultOverlay, tr("🎉 ผลการสุ่ม", "🎉 Results"), 20, Color3.new(1, 1, 1), true)
resultTitle.Size = UDim2.new(1, 0, 0, 30)
resultTitle.Position = UDim2.new(0, 0, 0, 8)
resultTitle.ZIndex = 21

local resultSub = label(resultOverlay, "", 13, Color3.fromRGB(255, 225, 150), true)
resultSub.Size = UDim2.new(1, 0, 0, 18)
resultSub.Position = UDim2.new(0, 0, 0, 36)
resultSub.ZIndex = 21

local resultGrid = Instance.new("Frame")
resultGrid.BackgroundTransparency = 1
resultGrid.Size = UDim2.new(1, -24, 1, -116)
resultGrid.Position = UDim2.new(0, 12, 0, 58)
resultGrid.ZIndex = 21
resultGrid.Parent = resultOverlay
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.VerticalAlignment = Enum.VerticalAlignment.Center
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = resultGrid

local okButton = button(resultOverlay, tr("ตกลง", "OK"), COLOR_GREEN)
okButton.Name = "OK"
okButton.Size = UDim2.new(0, 160, 0, 40)
okButton.AnchorPoint = Vector2.new(0.5, 1)
okButton.Position = UDim2.new(0.5, 0, 1, -12)
okButton.ZIndex = 22
okButton.Activated:Connect(function()
	resultOverlay.Visible = false
	working = false
end)

local rolling = false
local function setRolling(on)
	rolling = on
	closeButton.Visible = not on
	player:SetAttribute("MountGachaBusy", on or nil)
end
screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if rolling and not screenGui.Enabled then screenGui.Enabled = true end
end)
resultOverlay:GetPropertyChangedSignal("Visible"):Connect(function()
	if not resultOverlay.Visible and rolling then setRolling(false) end
end)

local function showResults(res)
	working = true
	for _, c in ipairs(resultGrid:GetChildren()) do if not c:IsA("UIGridLayout") then c:Destroy() end end
	local results = res.results
	gridLayout.CellSize = #results > 1 and UDim2.new(0, 100, 0, 122) or UDim2.new(0, 160, 0, 180)
	if (res.refund or 0) > 0 then
		resultSub.Text = string.format(tr("ตัวซ้ำได้เหรียญคืน +%s 💰", "Duplicates refunded +%s 💰"), commas(res.refund))
	else
		resultSub.Text = ""
	end
	resultOverlay.Visible = true
	for i, r in ipairs(results) do
		local tier = rarity(r.Rarity)
		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.BackgroundColor3 = tier.Color:Lerp(Color3.new(1, 1, 1), 0.75)
		card.ZIndex = 22
		card.Parent = resultGrid
		corner(card, 10)
		local stroke = Instance.new("UIStroke"); stroke.Color = tier.Color; stroke.Thickness = rank(r.Rarity) >= 3 and 3 or 1.5; stroke.Parent = card
		if GRADIENTS[r.Rarity] then local g = Instance.new("UIGradient"); g.Color = GRADIENTS[r.Rarity]; g.Parent = stroke end
		addPicture(card, r.MountId, UDim2.new(1, -12, 1, -66), UDim2.new(0, 6, 0, 20), 23)
		local name = label(card, mountName(r.MountId), 12, COLOR_TEXT, true)
		name.Size = UDim2.new(1, -8, 0, 28)
		name.Position = UDim2.new(0, 4, 1, -48)
		name.ZIndex = 23
		local badge = label(card, rarityName(r.Rarity), 11, Color3.new(1, 1, 1), true)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = tier.Color
		badge.Size = UDim2.new(0, 70, 0, 16)
		badge.Position = UDim2.new(0, 4, 0, 4)
		badge.ZIndex = 23
		corner(badge, 8)
		local tagText = (r.IsFurn and (r.IsNew and tr("✨ ที่นั่งใหม่!", "✨ New seat!") or ("+" .. commas(r.Refund or 0) .. " 💰"))) or (r.IsAcc and (r.IsNew and tr("✨ ของแต่งใหม่!", "✨ New accessory!") or (r.Refund and ("+" .. commas(r.Refund) .. " 💰")) or tr("🌾 ซ้ำ → หุ่นฟาง +" .. (r.Amount or 10), "🌾 Dup → scarecrow +" .. (r.Amount or 10)))) or (r.Currency == "Coins" and tr("💰 +" .. commas(r.Amount or 0), "💰 +" .. commas(r.Amount or 0))) or (r.Currency == "Booster" and not r.Refund and tr("🌾 +" .. (r.Amount or 1) .. " เข้ากระเป๋า", "🌾 +" .. (r.Amount or 1) .. " to bag")) or (r.Currency == "None" and tr("💨 ไม่ได้อะไร", "💨 Nothing")) or (r.Currency == "Horseshoe" and tr("🧲 +" .. (r.Amount or 1) .. " เกือกม้า", "🧲 +" .. (r.Amount or 1) .. " horseshoes")) or r.IsItem and (r.Refund and ("+" .. commas(r.Refund) .. " 💰") or tr("🎒 +" .. (r.Amount or 1) .. " เข้ากระเป๋า", "🎒 +" .. (r.Amount or 1) .. " to bag")) or (r.IsNew and tr("✨ ใหม่!", "✨ New!") or ("+" .. commas(r.Refund or 0) .. " 💰"))
		local tag = label(card, tagText, 11, r.IsNew and Color3.fromRGB(40, 150, 60) or COLOR_SUB, true)
		tag.Size = UDim2.new(1, -8, 0, 16)
		tag.Position = UDim2.new(0, 4, 1, -20)
		tag.ZIndex = 23
		card.Visible = false
		task.delay((i - 1) * 0.12, function()
			if card.Parent then
				card.Visible = true
				local sc = Instance.new("UIScale"); sc.Scale = 0.4; sc.Parent = card
				TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
	end
end

-- ============ แอนิเมชันแคปซูลแตก ============
local revealLayer = Instance.new("TextButton")
revealLayer.Name = "Reveal"
revealLayer.Size = UDim2.new(1, 0, 1, 0)
revealLayer.BackgroundColor3 = Color3.fromRGB(15, 25, 35)
revealLayer.BackgroundTransparency = 0.3
revealLayer.Text = ""
revealLayer.AutoButtonColor = false
revealLayer.Selectable = false
revealLayer.Visible = false
revealLayer.ZIndex = 50
revealLayer.Parent = screenGui

local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.BackgroundTransparency = 1
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.new(0.5, 0, 0.5, 0)
stage.Size = UDim2.new(0, 360, 0, 360)
stage.ZIndex = 51
stage.Parent = revealLayer
local stageScale = Instance.new("UIScale"); stageScale.Parent = stage

local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.Size = UDim2.new(1, 0, 1, 0)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.ZIndex = 60
flash.Parent = revealLayer

local skipHint = label(revealLayer, tr("แตะเพื่อข้าม", "Tap to skip"), 14, Color3.fromRGB(220, 230, 235), true)
skipHint.AnchorPoint = Vector2.new(0.5, 1)
skipHint.Position = UDim2.new(0.5, 0, 1, -24)
skipHint.Size = UDim2.new(0, 200, 0, 24)
skipHint.ZIndex = 61

local function circle(parent, size, color, z)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(0.5, 0, 0.5, 0)
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	corner(f, 999)
	return f
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local skipReveal = nil
local RAYS_FROM = MountConfig.RarityRank("Epic") -- ลำแสงหมุน + ข้อความใหญ่
local TINT_FROM = MountConfig.RarityRank("Rare") -- วงเรืองแสงสีระดับ
-- ============ กงล้อ (2026-10-16 ผู้ใช้ขอ): หมุนแล้วเห็นแค่เงา หยุดแล้วค่อยโชว์โมเดลที่ได้ ============
local WHEEL = 340 -- เส้นผ่านศูนย์กลาง
local SLOT_R = 118 -- รัศมีที่วางช่อง
local SLOT = 64 -- ขนาดช่อง
local MAX_SLOTS = 12
local SPIN_TIME = 3.6
local SPIN_TURNS = 5
local SILHOUETTE = Color3.fromRGB(25, 18, 40)

-- รายการบนกงล้อ: ของที่ได้ 1 ช่อง + ของอื่นในตู้ (สุ่มลำดับ) ไม่เกิน MAX_SLOTS
local function wheelItems(winId)
	local pool = {}
	if info and type(info.Pool) == "table" then
		for _, e in ipairs(info.Pool) do if e.Id and e.Id ~= winId then table.insert(pool, e.Id) end end
	end
	if #pool == 0 then
		for _, e in ipairs(MountConfig.CurrentPool()) do if e.id ~= winId then table.insert(pool, e.id) end end
	end
	for i = #pool, 2, -1 do local j = math.random(i) pool[i], pool[j] = pool[j], pool[i] end
	local items = { winId }
	for i = 1, math.min(#pool, MAX_SLOTS - 1) do table.insert(items, pool[i]) end
	while #items < 8 do table.insert(items, items[(#items % math.max(#pool + 1, 1)) + 1]) end -- ตู้มีของน้อย = วนซ้ำให้กงล้อเต็ม
	for i = #items, 2, -1 do local j = math.random(i) items[i], items[j] = items[j], items[i] end
	local winIndex = table.find(items, winId)
	return items, winIndex
end

local function makeRays(parent, color, gradient)
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.new(0.5, 0, 0.5, 0)
	rays.Size = UDim2.new(0, 380, 0, 380)
	rays.BackgroundTransparency = 1
	rays.Visible = false
	rays.ZIndex = 52
	rays.Parent = parent
	for i = 0, 7 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.new(0.5, 0, 0.5, 0)
		ray.Size = UDim2.new(0, 14, 1, 0)
		ray.Rotation = i * 22.5
		ray.BackgroundColor3 = color
		ray.BorderSizePixel = 0
		ray.ZIndex = 52
		ray.Parent = rays
		local rg = Instance.new("UIGradient")
		rg.Rotation = 90
		rg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1),
		})
		if gradient then rg.Color = gradient end
		rg.Parent = ray
	end
	return rays
end

local function playReveal(results, onDone)
	working = true
	player:SetAttribute("MountGachaRevealing", true)
	-- 10 ครั้ง: กงล้อหยุดที่ของที่ดีที่สุด แล้วค่อยโชว์ผลทั้งหมด
	local win = results[1]
	for _, r in ipairs(results) do
		if rank(r.Rarity) > rank(win.Rarity) then win = r end
	end
	local best = win.Rarity
	local tier = rarity(best)
	local order = rank(best)
	local gradient = GRADIENTS[best]
	local tierColor = gradient and Color3.new(1, 1, 1) or tier.Color

	for _, c in ipairs(stage:GetChildren()) do if not c:IsA("UIScale") then c:Destroy() end end
	stageScale.Scale = uiScale.Scale
	flash.BackgroundTransparency = 1
	revealLayer.Visible = true

	local glow = circle(stage, UDim2.new(0, 260, 0, 260), tierColor, 51)
	glow.BackgroundTransparency = 1
	if gradient then local gg = Instance.new("UIGradient"); gg.Color = gradient; gg.Parent = glow end
	local rays = makeRays(stage, tierColor, gradient)

	-- ตัวกงล้อ
	local wheel = Instance.new("CanvasGroup")
	wheel.Name = "Wheel"
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.new(0.5, 0, 0.5, 0)
	wheel.Size = UDim2.new(0, WHEEL + 20, 0, WHEEL + 40)
	wheel.BackgroundTransparency = 1
	wheel.ZIndex = 53
	wheel.Parent = stage
	local disc = circle(wheel, UDim2.new(0, WHEEL, 0, WHEEL), Color3.fromRGB(245, 238, 255), 53)
	disc.Position = UDim2.new(0.5, 0, 0.5, 10)
	local discStroke = Instance.new("UIStroke"); discStroke.Color = Color3.fromRGB(255, 200, 90); discStroke.Thickness = 6; discStroke.Parent = disc
	local discGrad = Instance.new("UIGradient"); discGrad.Rotation = 90
	discGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(215, 200, 245)); discGrad.Parent = disc

	local items, winIndex = wheelItems(win.MountId)
	local n = #items
	local step = math.pi * 2 / n
	local spokes, slots = {}, {}
	for i = 1, n do
		local spoke = Instance.new("Frame")
		spoke.AnchorPoint = Vector2.new(0.5, 0.5)
		spoke.Position = UDim2.new(0.5, 0, 0.5, 0)
		spoke.Size = UDim2.new(0, 2, 0, WHEEL - 8)
		spoke.BackgroundColor3 = Color3.fromRGB(190, 170, 225)
		spoke.BorderSizePixel = 0
		spoke.ZIndex = 54
		spoke.Parent = disc
		spokes[i] = spoke
		local slot = circle(disc, UDim2.new(0, SLOT, 0, SLOT), i % 2 == 0 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(232, 222, 250), 55)
		local slotStroke = Instance.new("UIStroke"); slotStroke.Color = Color3.fromRGB(190, 170, 225); slotStroke.Thickness = 2; slotStroke.Parent = slot
		local pic = addPicture(slot, items[i], UDim2.new(1, -8, 1, -8), UDim2.new(0, 4, 0, 4), 56)
		if pic:IsA("ViewportFrame") then pic.ImageColor3 = SILHOUETTE
		else pic.TextColor3 = SILHOUETTE pic.Text = "?" end
		slots[i] = { frame = slot, stroke = slotStroke, pic = pic }
	end
	local hub = circle(disc, UDim2.new(0, 70, 0, 70), Color3.fromRGB(255, 210, 110), 57)
	local hubStroke = Instance.new("UIStroke"); hubStroke.Color = Color3.fromRGB(200, 140, 60); hubStroke.Thickness = 3; hubStroke.Parent = hub
	local hubIcon = label(hub, "🐴", 30)
	hubIcon.Size = UDim2.new(1, 0, 1, 0)
	hubIcon.ZIndex = 58
	-- เข็มชี้ด้านบน
	local pointer = Instance.new("Frame")
	pointer.Name = "Pointer"
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.Position = UDim2.new(0.5, 0, 0, 22)
	pointer.Size = UDim2.new(0, 26, 0, 26)
	pointer.Rotation = 45
	pointer.BackgroundColor3 = Color3.fromRGB(255, 90, 110)
	pointer.BorderSizePixel = 0
	pointer.ZIndex = 59
	pointer.Parent = wheel
	corner(pointer, 5)
	local pointerStroke = Instance.new("UIStroke"); pointerStroke.Color = Color3.new(1, 1, 1); pointerStroke.Thickness = 3; pointerStroke.Parent = pointer

	local function layout(angle)
		local top, topDist = nil, math.huge
		for i = 1, n do
			local a = angle + (i - 1) * step
			local s = slots[i]
			s.frame.Position = UDim2.new(0.5, math.sin(a) * SLOT_R, 0.5, -math.cos(a) * SLOT_R)
			spokes[i].Rotation = math.deg(a + step / 2)
			local d = math.abs(((a + math.pi) % (math.pi * 2)) - math.pi)
			if d < topDist then top, topDist = i, d end
		end
		for i = 1, n do
			slots[i].stroke.Color = i == top and Color3.fromRGB(255, 90, 110) or Color3.fromRGB(190, 170, 225)
			slots[i].stroke.Thickness = i == top and 4 or 2
		end
	end
	layout(0)

	-- ข้อความตอนเฉลย
	local nameText = label(stage, "", 26, Color3.new(1, 1, 1), true)
	nameText.Font = Enum.Font.GothamBlack
	nameText.AnchorPoint = Vector2.new(0.5, 0)
	nameText.Position = UDim2.new(0.5, 0, 1, -38)
	nameText.Size = UDim2.new(1, 60, 0, 36)
	nameText.ZIndex = 62
	nameText.TextTransparency = 1
	local nameStroke = Instance.new("UIStroke"); nameStroke.Color = Color3.fromRGB(30, 30, 50); nameStroke.Thickness = 3; nameStroke.Transparency = 1; nameStroke.Parent = nameText
	local tierText = label(stage, "", 20, tier.Color, true)
	tierText.Font = Enum.Font.GothamBlack
	tierText.AnchorPoint = Vector2.new(0.5, 1)
	tierText.Position = UDim2.new(0.5, 0, 0, 34)
	tierText.Size = UDim2.new(1, 60, 0, 30)
	tierText.ZIndex = 62
	tierText.TextTransparency = 1
	local tierStroke = Instance.new("UIStroke"); tierStroke.Color = Color3.fromRGB(30, 30, 50); tierStroke.Thickness = 3; tierStroke.Transparency = 1; tierStroke.Parent = tierText
	if gradient then tierText.TextColor3 = Color3.new(1, 1, 1) local tg = Instance.new("UIGradient"); tg.Color = gradient; tg.Parent = tierText end

	local finished = false
	local skipConn, spinConn
	local spinning = true
	local angle = 0
	local finalAngle = SPIN_TURNS * math.pi * 2 - (winIndex - 1) * step + (math.random() - 0.5) * step * 0.5
	local t0 = os.clock()
	local function finish()
		if finished then return end
		finished = true
		skipReveal = nil
		if skipConn then skipConn:Disconnect() end
		if spinConn then spinConn:Disconnect() end
		revealLayer.Visible = false
		for _, c in ipairs(stage:GetChildren()) do if not c:IsA("UIScale") then c:Destroy() end end
		player:SetAttribute("MountGachaRevealing", nil)
		onDone()
	end
	skipConn = revealLayer.Activated:Connect(finish)
	skipReveal = finish
	spinConn = RunService.RenderStepped:Connect(function(dt)
		if rays.Parent and rays.Visible then rays.Rotation = (rays.Rotation + dt * 35) % 360 end
		if spinning then
			local t = math.clamp((os.clock() - t0) / SPIN_TIME, 0, 1)
			angle = finalAngle * (1 - (1 - t) ^ 4) -- เร็วแล้วค่อยๆ ช้าลง
			layout(angle)
			if t >= 1 then spinning = false end
		end
	end)

	task.spawn(function()
		local function pause(t) task.wait(t) return finished end
		while spinning do if pause(0.05) then return end end
		if pause(0.35) then return end
		-- เฉลย: เงาของช่องที่ได้ค่อยๆ มีสี แล้วกงล้อหายไป โชว์โมเดลใหญ่ตรงกลาง
		local winSlot = slots[winIndex]
		if winSlot.pic:IsA("ViewportFrame") then tween(winSlot.pic, 0.4, { ImageColor3 = Color3.new(1, 1, 1) }) end
		local pop = Instance.new("UIScale"); pop.Parent = winSlot.frame
		tween(pop, 0.4, { Scale = 1.35 }, Enum.EasingStyle.Back)
		if pause(0.6) then return end
		tween(wheel, 0.3, { GroupTransparency = 1 })
		-- ViewportFrame ใน CanvasGroup ไม่จางตาม GroupTransparency (เงายังค้างบังโมเดล) -> ซ่อนทั้งกงล้อเมื่อจางเสร็จ
		task.delay(0.3, function() if wheel.Parent then wheel.Visible = false end end)
		flash.BackgroundTransparency = order >= RAYS_FROM and 0 or 0.45
		tween(flash, 0.6, { BackgroundTransparency = 1 })
		if order >= TINT_FROM then tween(glow, 0.4, { BackgroundTransparency = order >= RAYS_FROM and 0.35 or 0.6 }) end
		if order >= RAYS_FROM then rays.Visible = true end
		local big = Instance.new("Frame")
		big.Name = "Winner"
		big.AnchorPoint = Vector2.new(0.5, 0.5)
		big.Position = UDim2.new(0.5, 0, 0.5, 0)
		big.Size = UDim2.new(0, 240, 0, 240)
		big.BackgroundTransparency = 1
		big.ZIndex = 60
		big.Parent = stage
		addPicture(big, win.MountId, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), 61)
		local bigScale = Instance.new("UIScale"); bigScale.Scale = 0.3; bigScale.Parent = big
		tween(bigScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		local name = mountName(win.MountId)
		nameText.Text = #results > 1 and (name .. tr(" + อีก " .. (#results - 1) .. " ชิ้น", " + " .. (#results - 1) .. " more")) or name
		tierText.Text = order >= RAYS_FROM and ("✨ " .. rarityName(best) .. (gradient and "!! ✨" or "! ✨")) or rarityName(best)
		for _, o in ipairs({ nameText, tierText }) do tween(o, 0.25, { TextTransparency = 0 }) end
		for _, o in ipairs({ nameStroke, tierStroke }) do tween(o, 0.25, { Transparency = 0 }) end
		if pause(order >= RAYS_FROM and 2.4 or 1.6) then return end
		finish()
	end)
end

-- ============ แสดงข้อมูล ============
local function coinsValue()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("เหรียญ")
	return c and c.Value or 0
end

local function setStatus(text, good)
	statusLabel.Text = text or ""
	statusLabel.TextColor3 = good and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(200, 80, 80)
end

local function fmtPct(pct)
	if pct >= 10 then return string.format("%.1f%%", pct) end
	return string.format("%.2f%%", pct)
end

local doExchange -- ด้านล่าง (แลกเกือกม้าเป็นสัตว์ขี่)

local function refresh()
	local price = info and info.Price or MountConfig.RollPrice
	local multi = info and info.MultiCount or MountConfig.MultiRollCount
	local refund = info and info.DupeRefund or MountConfig.DupeRefund
	local coins = coinsValue()
	coinLabel.Text = "💰 " .. commas(coins)
	priceLabel.Text = string.format(tr("ครั้งละ %s เหรียญ\nได้ตัวซ้ำ คืน %s เหรียญ", "%s coins per roll\nDuplicate = %s coins back"), commas(price), commas(refund))
	roll1.Text = string.format(tr("สุ่ม 1 ครั้ง\n💰 %s", "Roll x1\n💰 %s"), commas(price))
	roll10.Text = string.format(tr("สุ่ม %d ครั้ง\n💰 %s", "Roll x%d\n💰 %s"), multi, commas(price * multi))
	local busy = working or not info
	roll1.BackgroundColor3 = (not busy and coins >= price) and COLOR_MINT or COLOR_DISABLED
	roll10.BackgroundColor3 = (not busy and coins >= price * multi) and COLOR_LAVENDER or COLOR_DISABLED

	local owned = {}
	for _, id in ipairs(info and info.Owned or {}) do owned[id] = true end
	local total, have = 0, 0
	for id in pairs(MountConfig.Mounts) do
		total += 1
		if owned[id] then have += 1 end
	end
	-- 2026-10-17 ผู้ใช้: ไม่ต้องแสดงข้อมูลสะสม (สะสมแล้ว X/Y และ ✅) และไม่ต้องแสดงเรท
	ownedLabel.Visible = false

	for _, c in ipairs(right:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local head = label(right, tr("ของในตู้", "What's inside"), 14, COLOR_TEXT, true)
	head.Size = UDim2.new(1, 0, 0, 20)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.LayoutOrder = 0
	if not info then return end
	for i, e in ipairs(info.Pool) do
		local def = MountConfig.Entry(e.Id)
		local tier = rarity(e.Rarity)
		local row = Instance.new("Frame")
		row.Name = e.Id
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, 58)
		row.BackgroundColor3 = tier.Color:Lerp(Color3.new(1, 1, 1), 0.8)
		row.Parent = right
		corner(row, 10)
		local st = Instance.new("UIStroke"); st.Color = tier.Color; st.Thickness = 1.5; st.Parent = row
		if GRADIENTS[e.Rarity] then local g = Instance.new("UIGradient"); g.Color = GRADIENTS[e.Rarity]; g.Parent = st end
		addPicture(row, e.Id, UDim2.new(0, 46, 0, 46), UDim2.new(0, 6, 0, 6), 2)
		local name = label(row, mountName(e.Id), 13, COLOR_TEXT, true)
		name.Size = UDim2.new(1, -130, 0, 18)
		name.Position = UDim2.new(0, 58, 0, 5)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextWrapped = false
		local desc = label(row, mountDesc(e.Id), 10, COLOR_SUB)
		-- มีป้ายเฉพาะอีเวนต์ทางขวา = เว้นที่ให้ป้าย ไม่ให้คำอธิบายวิ่งทับ (2026-10-31 ผู้ใช้ส่งรูป ม้าก้านกล้วยซ้อนกัน)
		desc.Size = UDim2.new(1, (def and def.Season) and -158 or -64, 0, 30)
		desc.Position = UDim2.new(0, 58, 0, 24)
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		local badge = label(row, rarityName(e.Rarity), 10, Color3.new(1, 1, 1), true)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = tier.Color
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Size = UDim2.new(0, 64, 0, 16)
		badge.Position = UDim2.new(1, -6, 0, 5)
		corner(badge, 8)
		if def and def.Season then
			local icon = string.find(def.Season, "Halloween") and "🎃" or "🎉" -- ไม่ใช่ฮาโลวีน (เช่นอีเวนต์จิงโจ้) ไม่ใช้ฟักทอง
			local tag = label(row, tr(icon .. " เฉพาะเทศกาล", icon .. " Event only"), 10, Color3.fromRGB(200, 100, 30), true)
			tag.AnchorPoint = Vector2.new(1, 0)
			tag.Size = UDim2.new(0, 90, 0, 14)
			tag.Position = UDim2.new(1, -6, 0, 24)
			tag.TextXAlignment = Enum.TextXAlignment.Right
		end
		-- ปุ่มแลกด้วยเกือกม้า (เฉพาะสัตว์ขี่ที่ยังไม่มี และระดับที่มีราคาแลก)
		local exCost = info.ExchangeCost and MountConfig.ExchangeCostOf(e.Id) or nil
		if exCost and not owned[e.Id] then
			local enough = (info.Horseshoes or 0) >= exCost
			local ex = Instance.new("TextButton")
			ex.Name = "Exchange_" .. e.Id
			ex.AnchorPoint = Vector2.new(1, 0)
			ex.Size = UDim2.new(0, 84, 0, 18)
			ex.Position = UDim2.new(1, -6, 0, 38)
			ex.Text = tr("🧲 แลก " .. exCost, "🧲 Trade " .. exCost)
			ex.Font = Enum.Font.GothamBold
			ex.TextSize = 11
			ex.TextColor3 = enough and Color3.new(1, 1, 1) or COLOR_SUB
			ex.BackgroundColor3 = enough and Color3.fromRGB(230, 160, 40) or COLOR_DISABLED
			ex.AutoButtonColor = enough
			ex.Selectable = true
			ex.Parent = row
			corner(ex, 8)
			ex.Activated:Connect(function() doExchange(e.Id, exCost) end)
		end
	end
	updateCanvas()
end

local function loadInfo()
	local ok, res = pcall(function() return request:InvokeServer("info") end)
	if ok and res and res.ok then
		info = res.info
	else
		setStatus(tr("โหลดข้อมูลตู้ไม่สำเร็จ ลองเปิดใหม่อีกครั้ง", "Couldn't load the machine. Try again."))
	end
	refresh()
end

local function doRoll(count)
	if working or not info then return end
	local cost = info.Price * count
	if coinsValue() < cost then
		setStatus(string.format(tr("เหรียญไม่พอ (ต้องใช้ %s)", "Not enough coins (need %s)"), commas(cost)))
		return
	end
	working = true
	setRolling(true)
	setStatus(tr("กำลังสุ่ม...", "Rolling..."), true)
	refresh()
	local ok, res = pcall(function() return request:InvokeServer("roll", count) end)
	if not ok or not res then
		working = false
		setRolling(false)
		setStatus(tr("เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง", "Connection failed. Try again."))
		refresh()
		return
	end
	if not res.ok or not res.results then
		working = false
		setRolling(false)
		setStatus(res.message or tr("สุ่มไม่สำเร็จ", "Roll failed"))
		refresh()
		return
	end
	setStatus("")
	if res.info then info = res.info end
	playReveal(res.results, function()
		showResults(res)
		refresh()
	end)
end

-- แลกเกือกม้าเป็นสัตว์ขี่ (เซิร์ฟเช็กจำนวน/ตัวที่มีแล้วเอง)
doExchange = function(mountId, cost)
	if working or rolling or not info then return end
	if (info.Horseshoes or 0) < cost then
		setStatus(string.format(tr("เกือกม้าไม่พอ (มี %d ต้องใช้ %d)", "Not enough horseshoes (%d / %d)"), info.Horseshoes or 0, cost))
		return
	end
	working = true
	setStatus(tr("กำลังแลก...", "Trading..."), true)
	local ok, res = pcall(function() return request:InvokeServer("exchange", mountId) end)
	working = false
	if not ok or not res then
		setStatus(tr("เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง", "Connection failed. Try again."))
	elseif not res.ok then
		setStatus(res.message or tr("แลกไม่สำเร็จ", "Trade failed"))
	else
		setStatus(string.format(tr("🎉 ได้ %s แล้ว! ขี่ได้จากกระเป๋า แท็บ 🐴", "🎉 You got the %s! Ride it from your bag, 🐴 tab"), mountName(mountId)), true)
	end
	if ok and res and res.info then info = res.info end
	refresh()
end

-- ทดสอบกงล้อใน Studio โดยไม่สุ่มจริง (ไม่เสียเหรียญ): script.RevealTest:Fire({ {MountId=..., Rarity=...}, ... })
if RunService:IsStudio() then
	local revealTest = Instance.new("BindableEvent")
	revealTest.Name = "RevealTest"
	revealTest.Parent = script
	revealTest.Event:Connect(function(results)
		screenGui.Enabled = true
		playReveal(results, function() showResults({ results = results, refund = 0 }) end)
	end)
end

roll1.Activated:Connect(function() doRoll(1) end)
roll10.Activated:Connect(function() doRoll(info and info.MultiCount or MountConfig.MultiRollCount) end)

-- เหรียญเปลี่ยน = อัปเดตปุ่ม
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 60)
	local c = ls and ls:WaitForChild("เหรียญ", 60)
	if c then
		c.Changed:Connect(function()
			if screenGui.Enabled and not rolling then refresh() end
		end)
	end
end)
okButton.Activated:Connect(function() refresh() end)

openEvent.OnClientEvent:Connect(function()
	if rolling then screenGui.Enabled = true return end
	resultOverlay.Visible = false
	working = false
	setStatus("")
	screenGui.Enabled = true
	loadInfo()
end)

-- ============ จอย ============
-- เปิดตู้ด้วยจอย = เลือกปุ่ม "สุ่ม 1 ครั้ง" ให้เลย · A กด · B ปิด (ระหว่างแคปซูลแตก A/B = ข้าม, หน้าผล B = ตกลง)
local GAMEPAD_INPUTS = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function usingGamepad() return GAMEPAD_INPUTS[UserInputService:GetLastInputType()] == true end
local function selectionInside()
	local sel = GuiService.SelectedObject
	return sel ~= nil and sel:IsDescendantOf(main)
end
local function defaultButton()
	if resultOverlay.Visible then return okButton end
	return roll1
end
local function selectTarget(target)
	if target and screenGui.Enabled then GuiService.SelectedObject = target end
end

resultOverlay:GetPropertyChangedSignal("Visible"):Connect(function()
	if not usingGamepad() or not screenGui.Enabled then return end
	if resultOverlay.Visible then
		selectTarget(okButton)
	elseif not selectionInside() or GuiService.SelectedObject == okButton then
		selectTarget(defaultButton())
	end
end)
revealLayer:GetPropertyChangedSignal("Visible"):Connect(function()
	if revealLayer.Visible and selectionInside() then GuiService.SelectedObject = nil end
end)
openEvent.OnClientEvent:Connect(function()
	task.delay(0.3, function()
		if screenGui.Enabled and usingGamepad() and not selectionInside() then selectTarget(defaultButton()) end
	end)
end)
screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not screenGui.Enabled and selectionInside() then GuiService.SelectedObject = nil end
end)

UserInputService.InputBegan:Connect(function(input)
	if not screenGui.Enabled then return end
	local key = input.KeyCode
	if revealLayer.Visible then
		if (key == Enum.KeyCode.ButtonA or key == Enum.KeyCode.ButtonB) and skipReveal then skipReveal() end
		return
	end
	if key == Enum.KeyCode.ButtonB then
		if resultOverlay.Visible then
			resultOverlay.Visible = false
			working = false
			refresh()
		elseif not rolling then
			screenGui.Enabled = false
		end
	end
end)

local padHint = label(main, tr("A กด · B ปิด", "A select · B close"), 12, COLOR_SUB, true)
padHint.AnchorPoint = Vector2.new(1, 0)
padHint.Size = UDim2.new(0, 200, 0, 20)
padHint.Position = UDim2.new(1, -52, 0, 17)
padHint.TextXAlignment = Enum.TextXAlignment.Right
local function updatePadHint() padHint.Visible = usingGamepad() end
UserInputService.LastInputTypeChanged:Connect(updatePadHint)
updatePadHint()

local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = selectBox
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(255, 190, 40); st.Thickness = 3.5; st.Parent = selectBox
end
local function styleSelectable(obj)
	if obj:IsA("GuiButton") then obj.SelectionImageObject = selectBox end
end
for _, d in ipairs(main:GetDescendants()) do styleSelectable(d) end
main.DescendantAdded:Connect(styleSelectable)
