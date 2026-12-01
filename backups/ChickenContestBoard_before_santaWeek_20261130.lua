-- BACKUP 2026-11-30 before Santa contest week (7 Dec). Studio path: ServerScriptService.ChickenFarm.ChickenContestBoard (Script)
-- Restore: paste everything below this header into that script's Source.
-- ChickenContestBoard: ป้าย "ประกวดไก่สัปดาห์นี้" ข้างร้านลุงไข่ขายไก่ (workspace.FarmProps.ChickenYard.ChickenContestBoard.Screen) 2026-10-22
-- หน้าตาเหมือน ChickenBoard (โคลนโมเดลมา หัวป้ายสีทอง) · อ่านอันดับจาก OrderedDataStore ของสัปดาห์นี้ (ChickenService เป็นคนเขียน สคริปต์นี้อ่านอย่างเดียว)
-- แสดง หัวข้อสัปดาห์ (ไทย + อังกฤษ) · 10 อันดับ (รูปหน้า + ชื่อ + คะแนนตามหัวข้อ) · เวลาที่เหลือ · รีเฟรชทุก 1 นาที

local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("ChickenConfig"))
if not Config.Enabled then return end -- ระบบไก่ซ่อนอยู่

local board = workspace:WaitForChild("FarmProps"):WaitForChild("ChickenYard"):WaitForChild("ChickenContestBoard")
local screen = board:FindFirstChild("Screen", true)

local TOP_N = 10
local REFRESH_SECONDS = 60

local PINK = Color3.fromRGB(225, 95, 125)
local PINK_SOFT = Color3.fromRGB(255, 205, 215)
local GOLD = Color3.fromRGB(215, 150, 20)
local CREAM = Color3.fromRGB(255, 251, 240)
local BROWN = Color3.fromRGB(110, 75, 60)
local MEDALS = {
	{ emoji = "🥇", color = Color3.fromRGB(255, 205, 70) },
	{ emoji = "🥈", color = Color3.fromRGB(205, 212, 222) },
	{ emoji = "🥉", color = Color3.fromRGB(226, 160, 110) },
}

-- ต้องตรงกับ ChickenService.contestStore (Studio อ่านร้านทดสอบแยก)
local function contestStore(week)
	return DataStoreService:GetOrderedDataStore((RunService:IsStudio() and "ChickenContestDev_v1_w" or "ChickenContest_v1_w") .. week)
end

local function corner(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = r or UDim.new(0, 12); c.Parent = obj end
local function stroke(obj, color, thickness)
	local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = obj
end
local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.Parent = parent
	return l
end

-- คะแนนแบบอ่านง่าย (เหมือนหน้า 🏆 ใน ChickenGui): หัวข้อดาว = ★ · กลายพันธุ์ = ไอคอนพันธุ์ · ไก่เก่งสุด = คะแนนรวม
local function statText(themeId, stat, since)
	if themeId == "first" then return "🏃 ส่ง " .. Config.ContestSinceText(since, true) end -- (2026-11-17 first) เวลาส่ง (เวลาไทย)
	if themeId == "lowid" or themeId == "highid" then return "🔢 ไก่ #" .. Config.ContestIdFromStat(themeId, stat) end -- (2026-11-17 idThemes)
	if themeId == "best" then return "⭐ " .. stat end
	local main, rest = stat // 1000, stat % 1000
	if themeId == "mut" then
		-- อันดับเก็บแค่ระดับ (Order) โชว์ไอคอนทุกพันธุ์ของระดับนั้น เช่น 🔥🎃🎅 (ผู้ใช้เลือก 2026-11-30)
		local icon, season = "", {}
		for _, m in pairs(Config.Mutations) do
			if m.Order == main then
				if m.Season then table.insert(season, m.Icon) else icon ..= m.Icon end
			end
		end
		table.sort(season)
		icon ..= table.concat(season)
		return (main > 0 and icon or "—") .. " · " .. rest
	end
	return string.rep("★", math.clamp(main, 0, 5)) .. " · " .. rest
end

-- ============ โครงป้าย ============
local old = screen:FindFirstChild("ContestSurface")
if old then old:Destroy() end
local surface = Instance.new("SurfaceGui")
surface.Name = "ContestSurface"
surface.Face = Enum.NormalId.Front
surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
surface.PixelsPerStud = 50 -- โมเดลป้ายขยาย 1.3 เท่า (2026-10-22) เหมือน ChickenBoard
surface.LightInfluence = 0.2
surface.MaxDistance = 120
surface.Parent = screen

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = CREAM
root.Parent = surface
local bg = Instance.new("UIGradient")
bg.Rotation = 90
bg.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), CREAM)
bg.Parent = root

for _, d in ipairs({ { "🏆", 0.04, 0.06, 26 }, { "🐔", 0.96, 0.06, 26 }, { "🥚", 0.04, 0.92, 22 }, { "✨", 0.96, 0.92, 24 } }) do
	local s = label(root, d[1], d[4], PINK_SOFT)
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.Position = UDim2.fromScale(d[2], d[3])
	s.Size = UDim2.fromOffset(40, 40)
end

local title = label(root, "🏆 ประกวดไก่สัปดาห์นี้ 🏆", 34, GOLD, Enum.Font.GothamBlack)
title.Size = UDim2.new(1, 0, 0, 44)
title.Position = UDim2.fromOffset(0, 8)
local titleStroke = Instance.new("UIStroke"); titleStroke.Color = Color3.new(1, 1, 1); titleStroke.Thickness = 3; titleStroke.Parent = title

local subtitle = label(root, "", 17, PINK, Enum.Font.GothamBold)
subtitle.Size = UDim2.new(1, -40, 0, 22)
subtitle.Position = UDim2.fromOffset(20, 54)

local list = Instance.new("Frame")
list.Name = "List"
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(18, 84)
list.Size = UDim2.new(1, -36, 1, -126)
list.Parent = root
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -6, 0.2, -6)
grid.CellPadding = UDim2.fromOffset(12, 6)
grid.FillDirection = Enum.FillDirection.Vertical
grid.FillDirectionMaxCells = 5
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local empty = label(root, "ยังไม่มีใครส่งไก่ประกวด\nกด 🏆 ส่งประกวด ที่หน้าต่างไก่ของฉัน!\nNo entries yet — enter from My chickens!", 24, PINK)
empty.Size = UDim2.new(1, 0, 0, 100)
empty.Position = UDim2.new(0, 0, 0.5, -40)
empty.Visible = false

local footer = label(root, "", 15, BROWN, Enum.Font.GothamMedium)
footer.AnchorPoint = Vector2.new(0.5, 1)
footer.Position = UDim2.new(0.5, 0, 1, -10)
footer.Size = UDim2.new(0, 330, 0, 26)
footer.BackgroundColor3 = Color3.new(1, 1, 1)
footer.BackgroundTransparency = 0.2
corner(footer, UDim.new(1, 0))
stroke(footer, PINK_SOFT, 2)

-- ============ แถวอันดับ ============
local function makeRow(rank, userId, name, text)
	local row = Instance.new("Frame")
	row.Name = "Rank" .. rank
	row.LayoutOrder = rank
	row.BackgroundColor3 = Color3.new(1, 1, 1)
	row.BackgroundTransparency = rank <= 3 and 0 or 0.25
	corner(row, UDim.new(1, 0))
	stroke(row, rank <= 3 and MEDALS[rank].color or PINK_SOFT, rank <= 3 and 3 or 2)

	local badge
	if rank <= 3 then
		badge = label(row, MEDALS[rank].emoji, 26, BROWN)
	else
		badge = label(row, tostring(rank), 16, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
		badge.BackgroundColor3 = Color3.fromRGB(240, 175, 60)
		badge.BackgroundTransparency = 0
		corner(badge, UDim.new(1, 0))
	end
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 6, 0.5, 0)
	badge.Size = UDim2.fromOffset(28, 28)

	local avatar = Instance.new("ImageLabel")
	avatar.AnchorPoint = Vector2.new(0, 0.5)
	avatar.Position = UDim2.new(0, 38, 0.5, 0)
	avatar.Size = UDim2.fromOffset(38, 38)
	avatar.BackgroundColor3 = PINK_SOFT
	avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
	avatar.Parent = row
	corner(avatar, UDim.new(1, 0))
	stroke(avatar, Color3.new(1, 1, 1), 2)

	local nameLabel = label(row, name, 17, BROWN)
	nameLabel.Position = UDim2.fromOffset(84, 4)
	nameLabel.Size = UDim2.new(1, -94, 0.5, -2)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextYAlignment = Enum.TextYAlignment.Bottom
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local scoreLabel = label(row, text, 15, GOLD)
	scoreLabel.Position = UDim2.new(0, 84, 0.5, 0)
	scoreLabel.Size = UDim2.new(1, -94, 0.5, -4)
	scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
	scoreLabel.TextYAlignment = Enum.TextYAlignment.Top

	row.Parent = list
end

local nameCache = {}
local function resolveNames(userIds)
	local missing = {}
	for _, id in ipairs(userIds) do
		if not nameCache[id] then
			local p = Players:GetPlayerByUserId(id)
			if p then nameCache[id] = p.DisplayName else table.insert(missing, id) end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(missing) end)
		if ok then
			for _, info in ipairs(infos) do nameCache[info.Id] = info.DisplayName end
		end
	end
end

local function fmtLeft(s)
	s = math.max(0, math.floor(s))
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	if d > 0 then return string.format("%d วัน %d ชม. · %dd %dh", d, h, d, h) end
	return string.format("%d ชม. %d นาที · %dh %dm", h, m, h, m)
end

local shownWeek = nil
local function refresh()
	local now = os.time()
	local week = Config.ContestWeek(now)
	local theme = Config.ContestTheme(week)
	subtitle.Text = theme.Icon .. " หัวข้อ: " .. theme.Th .. " · " .. theme.En
	footer.Text = "⏳ ปิดรอบใน " .. fmtLeft(Config.ContestWeekEnds(week) - now)
	local ok, pages = pcall(function() return contestStore(week):GetSortedAsync(false, TOP_N) end)
	if not ok then
		warn("ChickenContestBoard: ดึงอันดับไม่ได้: " .. tostring(pages))
		if shownWeek ~= week then -- สัปดาห์ใหม่แต่โหลดไม่ได้ ล้างอันดับเก่าออกก่อน
			for _, child in ipairs(list:GetChildren()) do if child:IsA("Frame") then child:Destroy() end end
		end
		return
	end
	local top = {}
	for _, e in ipairs(pages:GetCurrentPage()) do
		local userId = tonumber(e.key)
		if userId then table.insert(top, { userId = userId, stat = e.value // 1000000, since = Config.ContestSince(e.value) }) end
	end
	local ids = {}
	for _, e in ipairs(top) do table.insert(ids, e.userId) end
	resolveNames(ids)
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for rank, e in ipairs(top) do
		makeRow(rank, e.userId, nameCache[e.userId] or ("ผู้เล่น " .. e.userId), statText(theme.Id, e.stat, e.since))
	end
	empty.Visible = #top == 0
	shownWeek = week
end

refresh()
while true do
	task.wait(REFRESH_SECONDS)
	refresh()
end
