-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.CraftBenchGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- CraftBenchGui: หน้าต่าง "โต๊ะช่างนากน้อย" (เฟส 1 = เร็วๆ นี้) + ป้ายบนโต๊ะตามภาษา + นากช่างขยับตัว/เคาะค้อน (สร้าง 2026-10-08)
-- เปิดจาก RemoteEvent CraftBenchOpen (เซิร์ฟเวอร์ CraftBench ยิงตอนกด E ที่โต๊ะ) · จอย: เปิดแล้วเลือกปุ่มตกลงให้ B ปิด
-- เฟส 2 (2026-10-09): CraftConfig.ENABLED = true -> หน้าต่างคราฟจริง (ScreenGui "CraftBenchCraftGui") การ์ดสูตร + วัตถุดิบมี/ต้องใช้ + ปุ่มคราฟ (มีหน้ายืนยัน)
--   ปิดอยู่ = หน้าต่าง "เร็วๆ นี้" เดิม · อัพเกรดเบ็ดยังไม่ทำ

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local tr, lang = require(ReplicatedStorage:WaitForChild("Localization")).Tr()
local openEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CraftBenchOpen", 30)
local CraftConfig = require(ReplicatedStorage:WaitForChild("CraftConfig"))
local openCraft -- หน้าต่างคราฟจริง (กำหนดด้านล่าง)
local HotbarState = require(script.Parent:WaitForChild("HotbarState"))

-- 2026-10-16 ผู้ใช้ขอ: คราฟเบ็ดเสร็จ = เปลี่ยนให้เลย เหมือนกด "ใช้" ในกระเป๋า (เบ็ดใหม่ลงช่อง 6 คันเดิมกลับกระเป๋า ถือคันเดิมอยู่ = ถือคันใหม่แทน)
-- เบ็ดนากเซิร์ฟเวอร์ใส่ช่องนากให้เอง (CraftBench.craft)
-- ตะกร้อจอมโจร (2026-11-02): คราฟเสร็จ = ถือขึ้นมือเหมือนกด "ใช้" ในกระเป๋า
local function equipCraftedPicker(tier)
	task.spawn(function()
		local tool
		local deadline = os.clock() + 8
		while not tool and os.clock() < deadline do
			for _, loc in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
				for _, t in ipairs(loc and loc:GetChildren() or {}) do
					if not tool and t:IsA("Tool") and t:GetAttribute("IsStealHand") and t:GetAttribute("StealTier") == tier then tool = t end
				end
			end
			if not tool then task.wait(0.25) end
		end
		if not tool or tool.Parent == player.Character then return end
		HotbarState.UseTool(tool)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and tool.Parent then
			humanoid:UnequipTools()
			humanoid:EquipTool(tool)
		end
	end)
end

local function equipCraftedRod(rodId)
	task.spawn(function()
		local tool
		local deadline = os.clock() + 8 -- เบ็ดจากเซิร์ฟเวอร์อาจมาถึงช้ากว่าคำตอบเล็กน้อย
		while not tool and os.clock() < deadline do
			for _, loc in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
				for _, t in ipairs(loc and loc:GetChildren() or {}) do
					if t:IsA("Tool") and t:GetAttribute("IsFishingRod") and t:GetAttribute("RodId") == rodId then tool = t end
				end
			end
			if not tool then task.wait(0.25) end
		end
		if not tool then return end
		local ok, _, oldRod = HotbarState.UseTool(tool)
		if not ok then return end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if oldRod and oldRod ~= tool and humanoid and oldRod.Parent == character then
			humanoid:UnequipTools()
			humanoid:EquipTool(tool)
		end
	end)
end

local COLOR_BG = Color3.fromRGB(255, 247, 250)
local COLOR_CARD = Color3.fromRGB(255, 228, 238)
local COLOR_BORDER = Color3.fromRGB(230, 120, 165)
local COLOR_TEXT = Color3.fromRGB(120, 50, 85)
local COLOR_SUB = Color3.fromRGB(160, 100, 130)
local COLOR_PINK = Color3.fromRGB(255, 130, 180)

local function corner(obj, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = obj end
local function stroke(obj, color, t) local s = Instance.new("UIStroke") s.Color = color s.Thickness = t s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = obj end
local function label(parent, text, size, color, bold)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextWrapped = true
	l.Parent = parent
	return l
end

-- ============ หน้าต่าง ============
local gui = Instance.new("ScreenGui")
gui.Name = "CraftBenchGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local WIDTH, HEIGHT = 440, 360
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(WIDTH, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.Active = true
main.SelectionGroup = true
main.Parent = gui
corner(main, 20)
stroke(main, COLOR_BORDER, 3)
local scale = Instance.new("UIScale") scale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	scale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 40) / HEIGHT), 0.55, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = label(main, tr("🔨 โต๊ะช่างนากน้อย", "🔨 Otter's Workshop"), 20, COLOR_TEXT, true)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.fromOffset(18, 10)
title.Size = UDim2.new(1, -80, 0, 36)

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 10)
close.Size = UDim2.fromOffset(34, 34)
close.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
close.Font = Enum.Font.GothamBold
close.TextSize = 16
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X" -- (✕ ขึ้นเป็นกล่องใน Roblox)
close.Parent = main
corner(close, 17)

local hero = label(main, "🦦", 46, COLOR_TEXT, true)
hero.Position = UDim2.fromOffset(18, 52)
hero.Size = UDim2.fromOffset(64, 64)
local soon = label(main, tr("เร็วๆ นี้!", "Coming soon!"), 28, COLOR_PINK, true)
soon.TextXAlignment = Enum.TextXAlignment.Left
soon.Position = UDim2.fromOffset(88, 54)
soon.Size = UDim2.new(1, -106, 0, 34)
local sub = label(main, tr("นากช่างกำลังเตรียมเครื่องมืออยู่ รอหน่อยนะ~", "The otter smith is still setting up the tools. Hang tight~"), 13, COLOR_SUB, false)
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.Position = UDim2.fromOffset(88, 88)
sub.Size = UDim2.new(1, -106, 0, 34)

local cards = Instance.new("Frame")
cards.BackgroundTransparency = 1
cards.Position = UDim2.fromOffset(18, 132)
cards.Size = UDim2.new(1, -36, 0, 150)
cards.Parent = main
do
	local l = Instance.new("UIListLayout") l.FillDirection = Enum.FillDirection.Horizontal l.Padding = UDim.new(0, 12) l.Parent = cards
end
local function card(icon, name, text)
	local c = Instance.new("Frame")
	c.Size = UDim2.new(0.5, -6, 1, 0)
	c.BackgroundColor3 = COLOR_CARD
	c.Parent = cards
	corner(c, 14)
	stroke(c, Color3.fromRGB(245, 170, 200), 2)
	local i = label(c, icon, 28, COLOR_TEXT, true)
	i.Position = UDim2.fromOffset(0, 8)
	i.Size = UDim2.new(1, 0, 0, 34)
	local n = label(c, name, 16, COLOR_TEXT, true)
	n.Position = UDim2.fromOffset(8, 44)
	n.Size = UDim2.new(1, -16, 0, 22)
	local d = label(c, text, 12, COLOR_SUB, false)
	d.Position = UDim2.fromOffset(10, 70)
	d.Size = UDim2.new(1, -20, 1, -76)
	d.TextYAlignment = Enum.TextYAlignment.Top
end
card("🎣", tr("สร้างเบ็ด", "Craft rods"), tr("ใช้ปลา ของที่ตกได้ และเหรียญ สร้างเบ็ดพิเศษที่หาซื้อไม่ได้", "Use fish, catches and coins to craft special rods you can't buy"))
card("⬆️", tr("อัพเกรดเบ็ด", "Upgrade rods"), tr("เพิ่มโชค ระยะเหวี่ยง และความเร็วปลากิน ให้เบ็ดคู่ใจ", "Boost luck, cast range and bite speed on your favourite rod"))

local ok = Instance.new("TextButton")
ok.Name = "Ok"
ok.AnchorPoint = Vector2.new(0.5, 1)
ok.Position = UDim2.new(0.5, 0, 1, -16)
ok.Size = UDim2.fromOffset(160, 42)
ok.BackgroundColor3 = COLOR_PINK
ok.Font = Enum.Font.GothamBold
ok.TextSize = 17
ok.TextColor3 = Color3.new(1, 1, 1)
ok.Text = tr("รอเลย! 💖", "Can't wait! 💖")
ok.Parent = main
corner(ok, 14)

-- กรอบทองตอนจอยเลือก (แบบเดียวกับหน้าต่างอื่น)
local selectBox = Instance.new("Frame")
selectBox.BackgroundTransparency = 1
selectBox.Size = UDim2.fromScale(1, 1)
corner(selectBox, 14)
stroke(selectBox, Color3.fromRGB(255, 190, 40), 3.5)
ok.SelectionImageObject = selectBox
close.SelectionImageObject = selectBox

local GAMEPAD = {
	[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true,
}
local function closeWindow()
	gui.Enabled = false
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(main) then GuiService.SelectedObject = nil end
end
local function openWindow()
	if CraftConfig.ENABLED and openCraft then openCraft() return end
	gui.Enabled = true
	if GAMEPAD[UserInputService:GetLastInputType()] then GuiService.SelectedObject = ok end
end
close.Activated:Connect(closeWindow)
ok.Activated:Connect(closeWindow)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then closeWindow() end
end)
-- ============ หน้าต่างคราฟจริง (เฟส 2) ============
if CraftConfig.ENABLED then
	local ItemPreview = require(ReplicatedStorage:WaitForChild("ItemPreview"))
	local craftRequest = ReplicatedStorage.RemoteEvents:WaitForChild("CraftBenchRequest", 30)
	local COLOR_OK = Color3.fromRGB(60, 160, 90)
	local COLOR_MISS = Color3.fromRGB(215, 80, 90)
	local COLOR_GREY = Color3.fromRGB(190, 175, 185)

	local function fmt(n)
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end

	local cgui = Instance.new("ScreenGui")
	cgui.Name = "CraftBenchCraftGui"
	cgui.ResetOnSpawn = false
	cgui.DisplayOrder = 9
	cgui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	cgui.Enabled = false
	cgui.Parent = player:WaitForChild("PlayerGui")

	local CW, CH = 620, 460
	local win = Instance.new("Frame")
	win.Name = "Main"
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.fromScale(0.5, 0.5)
	win.Size = UDim2.fromOffset(CW, CH)
	win.BackgroundColor3 = COLOR_BG
	win.Active = true
	win.SelectionGroup = true
	win.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	win.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	win.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	win.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	win.Parent = cgui
	corner(win, 20)
	stroke(win, COLOR_BORDER, 3)
	local cscale = Instance.new("UIScale") cscale.Parent = win
	local function cfit()
		local vp = camera.ViewportSize
		if vp.X < 2 then return end
		cscale.Scale = math.clamp(math.min((vp.X - 24) / CW, (vp.Y - 40) / CH), 0.5, 1.1)
	end
	cfit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(cfit)

	local ctitle = label(win, tr("🔨 โต๊ะช่างนากน้อย · คราฟ", "🔨 Otter's Workshop · Craft"), 20, COLOR_TEXT, true)
	ctitle.TextXAlignment = Enum.TextXAlignment.Left
	ctitle.Position = UDim2.fromOffset(18, 10)
	ctitle.Size = UDim2.new(1, -230, 0, 36)
	local coinLabel = label(win, "", 15, COLOR_TEXT, true)
	coinLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinLabel.AnchorPoint = Vector2.new(1, 0)
	coinLabel.Position = UDim2.new(1, -56, 0, 10)
	coinLabel.Size = UDim2.fromOffset(170, 36)
	local cclose = close:Clone()
	cclose.Parent = win
	local hint = label(win, tr("กองที่ติดดาว ⭐ ก็ใช้คราฟได้ (ใช้กองไม่ติดดาวก่อน) · ใช้ปลาดาวต่ำก่อน", "⭐ Starred stacks can be used too (unstarred first) · lowest-star fish first"), 12, COLOR_SUB, false)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Position = UDim2.fromOffset(18, 44)
	hint.Size = UDim2.new(1, -36, 0, 18)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(14, 68)
	list.Size = UDim2.new(1, -28, 1, -110)
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = COLOR_BORDER
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Selectable = false
	list.Parent = win
	do
		local l = Instance.new("UIListLayout") l.Padding = UDim.new(0, 10) l.SortOrder = Enum.SortOrder.LayoutOrder l.Parent = list
		local p = Instance.new("UIPadding") p.PaddingRight = UDim.new(0, 8) p.PaddingTop = UDim.new(0, 2) p.PaddingBottom = UDim.new(0, 4) p.Parent = list
	end

	local toast = label(win, "", 14, COLOR_TEXT, true)
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Position = UDim2.new(0.5, 0, 1, -10)
	toast.Size = UDim2.new(1, -36, 0, 26)

	local goldBox = selectBox:Clone()
	cclose.SelectionImageObject = goldBox

	-- การ์ดสูตร
	local cards = {} -- [recipeId] = { button, mats = { label }, coins = label }
	local info = nil
	for i, recipe in ipairs(CraftConfig.Recipes) do
		local rows = math.ceil(#recipe.Materials / 2)
		local h = 96 + rows * 22 + 48
		local c = Instance.new("Frame")
		c.Name = "Card_" .. recipe.Id
		c.LayoutOrder = i
		c.Size = UDim2.new(1, 0, 0, h)
		c.BackgroundColor3 = Color3.new(1, 1, 1)
		c.Parent = list
		corner(c, 14)
		stroke(c, Color3.fromRGB(245, 170, 200), 2)
		local pic = Instance.new("Frame")
		pic.Position = UDim2.fromOffset(10, 10)
		pic.Size = UDim2.fromOffset(120, 120)
		pic.BackgroundColor3 = COLOR_CARD
		pic.Parent = c
		corner(pic, 12)
		local modelName = recipe.Preview or (recipe.Kind == "petRod" and CraftConfig.PetRods[recipe.PetRodId].Template) or ("Rod_" .. recipe.RodId)
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("ItemPreviewModels", 30)
			if folder and folder:WaitForChild(modelName, 30) then ItemPreview.Create(pic, modelName)
			else local e = label(pic, recipe.Icon, 48, COLOR_TEXT, true) e.Size = UDim2.fromScale(1, 1) end
		end)
		if recipe.Kind == "petRod" then
			local tag = label(c, tr("🦦 ของน้องนาก", "🦦 For otter"), 12, Color3.new(1, 1, 1), true)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = Color3.fromRGB(80, 170, 200)
			tag.Position = UDim2.fromOffset(16, 108)
			tag.Size = UDim2.fromOffset(108, 20)
			corner(tag, 10)
		elseif recipe.Kind == "stealTool" or recipe.Kind == "orchardItem" then -- ปุ๋ยไม้ผล 2026-11-02
			local tag = label(c, tr("🌳 สวนผลไม้", "🌳 Orchard"), 12, Color3.new(1, 1, 1), true)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = recipe.Kind == "orchardItem" and Color3.fromRGB(90, 150, 60) or Color3.fromRGB(45, 40, 50)
			tag.Position = UDim2.fromOffset(16, 108)
			tag.Size = UDim2.fromOffset(108, 20)
			corner(tag, 10)
		end
		local nm = label(c, recipe.Icon .. " " .. (lang == "en" and recipe.NameEn or recipe.Name), 17, COLOR_TEXT, true)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.Position = UDim2.fromOffset(142, 8)
		nm.Size = UDim2.new(1, -152, 0, 24)
		local ds = label(c, lang == "en" and recipe.DescEn or recipe.Desc, 12, COLOR_SUB, false)
		ds.TextXAlignment = Enum.TextXAlignment.Left
		ds.TextYAlignment = Enum.TextYAlignment.Top
		ds.Position = UDim2.fromOffset(142, 32)
		ds.Size = UDim2.new(1, -152, 0, 32)
		local grid = Instance.new("Frame")
		grid.BackgroundTransparency = 1
		grid.Position = UDim2.fromOffset(142, 68)
		grid.Size = UDim2.new(1, -152, 0, rows * 22)
		grid.Parent = c
		local gl = Instance.new("UIGridLayout") gl.CellSize = UDim2.new(0.5, -4, 0, 20) gl.CellPadding = UDim2.fromOffset(4, 2) gl.SortOrder = Enum.SortOrder.LayoutOrder gl.Parent = grid
		local mats = {}
		for j, m in ipairs(recipe.Materials) do
			local ml = label(grid, "", 13, COLOR_TEXT, false)
			ml.LayoutOrder = j
			ml.TextXAlignment = Enum.TextXAlignment.Left
			ml.TextTruncate = Enum.TextTruncate.AtEnd
			ml.TextWrapped = false
			mats[j] = ml
		end
		local coinsRow = label(c, "", 14, COLOR_TEXT, true)
		coinsRow.TextXAlignment = Enum.TextXAlignment.Left
		coinsRow.Position = UDim2.new(0, 142, 0, 72 + rows * 22)
		coinsRow.Size = UDim2.new(1, -310, 0, 22)
		local btn = Instance.new("TextButton")
		btn.Name = "Craft_" .. recipe.Id
		btn.AnchorPoint = Vector2.new(1, 1)
		btn.Position = UDim2.new(1, -10, 1, -10)
		btn.Size = UDim2.fromOffset(150, 38)
		btn.BackgroundColor3 = COLOR_PINK
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 16
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Text = "…"
		btn.Selectable = true
		btn.SelectionImageObject = goldBox
		btn.Parent = c
		corner(btn, 12)
		cards[recipe.Id] = { button = btn, mats = mats, coins = coinsRow, recipe = recipe, frame = c }
	end

	local function canCraft(recipe, r)
		if not (info and r) or r.owned ~= false or r.locked or r.bookLocked then return false end
		if (info.coins or 0) < recipe.Coins then return false end
		for j, m in ipairs(recipe.Materials) do
			if (r.have[j] or 0) < m[2] then return false end
		end
		return true
	end

	local function render()
		coinLabel.Text = info and ("💰 " .. fmt(info.coins or 0)) or ""
		for id, card in pairs(cards) do
			local recipe = card.recipe
			local r = info and info.recipes and info.recipes[id]
			-- ตะกร้อจอมโจร: ซ่อนจนกว่าเซิร์ฟบอกว่าสวนเปิด (ยังไม่ได้ข้อมูล = ซ่อนไว้ก่อน)
			local visible = (recipe.Kind ~= "stealTool" and recipe.Kind ~= "orchardItem") or (r ~= nil and not r.hidden)
			if card.frame.Visible ~= visible then card.frame.Visible = visible end
			for j, m in ipairs(recipe.Materials) do
				local have = r and r.have[j] or 0
				local ml = card.mats[j]
				ml.Text = string.format("%s %s/%s", CraftConfig.MaterialName(m[1], lang), fmt(math.min(have, m[2])), fmt(m[2]))
				ml.TextColor3 = (r and r.owned) and COLOR_SUB or (have >= m[2] and COLOR_OK or COLOR_MISS)
			end
			local enough = info and (info.coins or 0) >= recipe.Coins
			card.coins.Text = "💰 " .. fmt(recipe.Coins)
			card.coins.TextColor3 = (r and r.owned) and COLOR_SUB or (enough and COLOR_OK or COLOR_MISS)
			local btn = card.button
			local pre = recipe.Requires and CraftConfig.Get(recipe.Requires)
			if r and r.owned then
				local holding = recipe.Kind == "petRod" and info and info.equipped == recipe.PetRodId
				btn.Text = holding and tr("🦦 นากถืออยู่", "🦦 Otter's rod") or tr("✅ มีแล้ว", "✅ Owned")
				btn.BackgroundColor3 = COLOR_OK
			elseif r and r.bookLocked then -- เบ็ดนาก: ต้องสะสมปลาครบเล่มก่อน (2026-10-10)
				local b = info and info.book or {}
				btn.Text = string.format("🔒 " .. tr("สมุด %d/%d", "Book %d/%d"), b.have or 0, b.total or 40)
				btn.BackgroundColor3 = COLOR_GREY
			elseif r and r.locked and pre then -- ต้องมีเบ็ดขั้นก่อนก่อน (ดาวทะเล ← หอยน้อย)
				btn.Text = "🔒 " .. tr("ต้องมี", "Needs ") .. pre.Icon
				btn.BackgroundColor3 = COLOR_GREY
			elseif canCraft(recipe, r) then
				btn.Text = tr("🔨 คราฟ", "🔨 Craft")
				btn.BackgroundColor3 = COLOR_PINK
			else
				btn.Text = r and tr("ของยังไม่ครบ", "Not enough") or "…"
				btn.BackgroundColor3 = COLOR_GREY
			end
		end
	end

	local toastToken = 0
	local function showToast(text, good)
		toastToken += 1
		local my = toastToken
		toast.Text = text or ""
		toast.TextColor3 = good and COLOR_OK or COLOR_MISS
		task.delay(5, function() if toastToken == my then toast.Text = "" end end)
	end

	local requesting = false
	local function call(action, arg)
		if not craftRequest or requesting then return nil end
		requesting = true
		local ok, res = pcall(function() return craftRequest:InvokeServer(action, arg) end)
		requesting = false
		if not ok or type(res) ~= "table" then return nil end
		if res.info then info = res.info end
		render()
		return res
	end

	-- หน้ายืนยัน
	local confirm = Instance.new("Frame")
	confirm.Name = "Confirm"
	confirm.AnchorPoint = Vector2.new(0.5, 0.5)
	confirm.Position = UDim2.fromScale(0.5, 0.5)
	confirm.Size = UDim2.fromOffset(360, 190)
	confirm.BackgroundColor3 = COLOR_BG
	confirm.Visible = false
	confirm.ZIndex = 20
	confirm.SelectionGroup = true
	confirm.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	confirm.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	confirm.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	confirm.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	confirm.Parent = win
	corner(confirm, 16)
	stroke(confirm, COLOR_BORDER, 3)
	local cq = label(confirm, "", 16, COLOR_TEXT, true)
	cq.ZIndex = 21
	cq.Position = UDim2.fromOffset(16, 14)
	cq.Size = UDim2.new(1, -32, 0, 100)
	local function cbutton(name, text, color, x)
		local b = Instance.new("TextButton")
		b.Name = name
		b.ZIndex = 21
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(x, 0, 1, -16)
		b.Size = UDim2.fromOffset(140, 40)
		b.BackgroundColor3 = color
		b.Font = Enum.Font.GothamBold
		b.TextSize = 16
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = text
		b.Selectable = true
		b.SelectionImageObject = goldBox
		b.Parent = confirm
		corner(b, 12)
		return b
	end
	local yes = cbutton("Yes", tr("🔨 คราฟเลย", "🔨 Craft"), COLOR_PINK, 0.29)
	local no = cbutton("No", tr("ยกเลิก", "Cancel"), COLOR_GREY, 0.71)
	local pending = nil

	local function isPad() return GAMEPAD[UserInputService:GetLastInputType()] == true end
	local function hideConfirm()
		confirm.Visible = false
		if isPad() and pending and cards[pending] then GuiService.SelectedObject = cards[pending].button end
		pending = nil
	end
	local function askCraft(id)
		local card = cards[id]
		local r = info and info.recipes and info.recipes[id]
		if not card or requesting then return end
		if r and r.owned then
			if card.recipe.Kind == "petRod" then
				showToast(tr("มีแล้ว · กด \"ใช้\" ที่เบ็ดในกระเป๋าเพื่อให้นากถือ", "Owned · tap Use on the rod in your bag to give it to your otter"), true)
			else
				showToast(tr("มีเบ็ดนี้แล้ว", "You already have this rod"), true)
			end
			return
		end
		if r and r.bookLocked then
			local b = info and info.book or {}
			showToast(string.format(tr("🔒 ต้องสะสมปลาในสมุดให้ครบก่อน (%d/%d)", "🔒 Complete the fish book first (%d/%d)"), b.have or 0, b.total or 40), false)
			return
		end
		local pre = card.recipe.Requires and CraftConfig.Get(card.recipe.Requires)
		if r and r.locked and pre then
			showToast(tr("ต้องคราฟ", "Craft the ") .. pre.Icon .. " " .. (lang == "en" and pre.NameEn or pre.Name) .. tr("ก่อน ถึงจะอัพเป็นคันนี้ได้", " first to upgrade into this rod"), false)
			return
		end
		if not canCraft(card.recipe, r) then showToast(tr("วัตถุดิบหรือเหรียญยังไม่ครบ (สีแดง)", "Missing materials or coins (shown in red)"), false) return end
		pending = id
		local recipe = card.recipe
		cq.Text = string.format(tr("คราฟ %s?\nใช้วัตถุดิบตามสูตร + 💰 %s\n(คืนไม่ได้)", "Craft the %s?\nUses the recipe materials + 💰 %s\n(can't be undone)"),
			recipe.Icon .. " " .. (lang == "en" and recipe.NameEn or recipe.Name), fmt(recipe.Coins))
		confirm.Visible = true
		if isPad() then GuiService.SelectedObject = yes end
	end
	yes.Activated:Connect(function()
		local id = pending
		if not id then return end
		confirm.Visible = false
		yes.Text = "…"
		local res = call("craft", id)
		yes.Text = tr("🔨 คราฟเลย", "🔨 Craft")
		if res and res.ok and res.rodId then equipCraftedRod(res.rodId) end
		if res and res.ok and res.stealTier then equipCraftedPicker(res.stealTier) end
		if res then showToast(res.message, res.ok) else showToast(tr("เชื่อมต่อไม่ได้ ลองใหม่อีกครั้ง", "Connection problem, please try again"), false) end
		if isPad() and cards[id] then GuiService.SelectedObject = cards[id].button end
		pending = nil
	end)
	no.Activated:Connect(hideConfirm)
	for id, card in pairs(cards) do
		card.button.Activated:Connect(function() askCraft(id) end)
	end

	local function closeCraft()
		confirm.Visible = false
		pending = nil
		cgui.Enabled = false
		local sel = GuiService.SelectedObject
		if sel and sel:IsDescendantOf(win) then GuiService.SelectedObject = nil end
	end
	cclose.Activated:Connect(closeCraft)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonB or not cgui.Enabled then return end
		if confirm.Visible then hideConfirm() else closeCraft() end
	end)

	openCraft = function()
		cgui.Enabled = true
		toast.Text = ""
		list.CanvasPosition = Vector2.zero
		render()
		if isPad() then GuiService.SelectedObject = cards[CraftConfig.Recipes[1].Id].button end
		task.spawn(function() call("info") end)
	end
end

if openEvent then openEvent.OnClientEvent:Connect(openWindow) end

-- ============ ป้ายบนโต๊ะตามภาษา + นากช่างขยับตัว ============
-- โต๊ะตั้ง Persistent แต่เกมเปิด StreamingEnabled อยู่ เลยรอหาด้วยลูป
local NEAR = 110
local parts, hammer, hand, right, center = nil, {}, nil, nil, nil
local function setup(bench)
	local titleLabel = bench:FindFirstChild("Title", true)
	if titleLabel and lang == "en" then titleLabel.Text = "Otter's Workshop" end
	local smith = bench:FindFirstChild("OtterSmith")
	local handle = smith and smith:FindFirstChild("HammerHandle")
	if not (smith and handle) then return false end
	parts = {}
	for _, d in ipairs(smith:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Stool" then
			parts[#parts + 1] = { d, d.CFrame }
			if d.Name:find("^Hammer") then hammer[d] = true end
		end
	end
	hand = (handle.CFrame * CFrame.new(0, -0.55, 0)).Position
	local top = bench:FindFirstChild("Top", true)
	right = top and top.CFrame.RightVector or Vector3.xAxis
	center = handle.Position
	return true
end
task.spawn(function()
	while true do
		local bench = workspace:FindFirstChild("OtterCraftBench")
		if bench and setup(bench) then break end
		task.wait(1)
	end
end)

local clock = 0
local benchGate = require(game:GetService("ReplicatedStorage"):WaitForChild("FxThrottle")).Gate() -- นากเคาะค้อน: ต่ำ = น้อยครั้งลง / ต่ำสุด = หยุด (2026-10-24)
RunService.RenderStepped:Connect(function(dt)
	if not parts then return end
	dt = benchGate(dt)
	if not dt then return end
	clock += dt
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - center).Magnitude > NEAR then return end
	local bob = CFrame.new(0, math.sin(clock * 2.2) * 0.06, 0)
	-- เคาะค้อน: ยกค้างแล้วกดลงเร็วๆ ทุก ~1.4 วิ
	local phase = (clock % 1.4) / 1.4
	local swing = phase < 0.8 and -0.55 * (phase / 0.8) or -0.55 * (1 - (phase - 0.8) / 0.2)
	local tap = CFrame.new(hand) * CFrame.fromAxisAngle(right, swing) * CFrame.new(-hand)
	for _, e in ipairs(parts) do
		local p, cf = e[1], e[2]
		if p.Parent then
			p.CFrame = hammer[p] and (bob * tap * cf) or (bob * cf)
		end
	end
end)
