-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.ServerBrowserGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- ServerBrowserGui: รายการเซิร์ฟเวอร์สาธารณะ จำนวนผู้เล่น และเพื่อนที่อยู่ในเซิร์ฟเวอร์นั้น
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local function tr(th, en)
	return Localization.Pick(Localization.GetLanguage(player), th, en)
end
local remoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local request = remoteEvents:WaitForChild("ServerBrowserRequest", 20)
local teleportFailed = remoteEvents:WaitForChild("ServerBrowserTeleportFailed", 20)

local COLOR_BG = Color3.fromRGB(255, 250, 245)
local COLOR_CARD = Color3.fromRGB(255, 240, 225)
local COLOR_TEXT = Color3.fromRGB(80, 50, 40)
local COLOR_SUB = Color3.fromRGB(130, 100, 90)
local COLOR_BORDER = Color3.fromRGB(140, 100, 65)
local COLOR_GO = Color3.fromRGB(0, 160, 105)
local COLOR_DISABLED = Color3.fromRGB(185, 180, 175)

local function corner(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = obj
	return c
end

local function makeLabel(parent, text, size, color, bold)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local gui = Instance.new("ScreenGui")
gui.Name = "ServerBrowserGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local WIDTH, HEIGHT = 430, 470
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(WIDTH, HEIGHT)
main.BackgroundColor3 = COLOR_BG
main.SelectionGroup = true
main.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
main.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
main.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
main.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
main.Parent = gui
corner(main, 16)
local stroke = Instance.new("UIStroke")
stroke.Color = COLOR_BORDER
stroke.Thickness = 3
stroke.Parent = main

local uiScale = Instance.new("UIScale")
uiScale.Parent = main
local camera = workspace.CurrentCamera
local function fit()
	local vp = camera.ViewportSize
	if vp.X < 2 then return end
	uiScale.Scale = math.clamp(math.min((vp.X - 24) / WIDTH, (vp.Y - 36) / HEIGHT), 0.5, 1)
end
fit()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = makeLabel(main, tr("🖥️ เซิร์ฟเวอร์", "🖥️ Servers"), 20, COLOR_TEXT, true)
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -150, 0, 32)

local subtitle = makeLabel(main, tr("เลือกเซิร์ฟเวอร์เพื่อย้ายไปเล่น", "Choose a server to join"), 12, COLOR_SUB, false)
subtitle.Position = UDim2.fromOffset(16, 42)
subtitle.Size = UDim2.new(1, -32, 0, 22)

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 10)
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(240, 120, 110)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 16
closeButton.Font = Enum.Font.GothamBold
closeButton.Selectable = true
closeButton.Parent = main
corner(closeButton, 17)

local refreshButton = Instance.new("TextButton")
refreshButton.Name = "Refresh"
refreshButton.AnchorPoint = Vector2.new(1, 0)
refreshButton.Position = UDim2.new(1, -54, 0, 10)
refreshButton.Size = UDim2.fromOffset(112, 34)
refreshButton.BackgroundColor3 = COLOR_CARD
refreshButton.Text = tr("รีเฟรช", "Refresh")
refreshButton.TextColor3 = COLOR_TEXT
refreshButton.TextSize = 13
refreshButton.Font = Enum.Font.GothamBold
refreshButton.Selectable = true
refreshButton.Parent = main
corner(refreshButton, 10)

local status = makeLabel(main, "", 12, COLOR_SUB, true)
status.Position = UDim2.new(0, 16, 0, 68)
status.Size = UDim2.new(1, -32, 0, 24)

local list = Instance.new("ScrollingFrame")
list.Name = "ServerList"
list.Position = UDim2.fromOffset(12, 96)
list.Size = UDim2.new(1, -24, 1, -108)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = COLOR_BORDER
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Selectable = false
list.Parent = main
local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 6)
listLayout.Parent = list
local listPadding = Instance.new("UIPadding")
listPadding.PaddingRight = UDim.new(0, 8)
listPadding.PaddingBottom = UDim.new(0, 6)
listPadding.Parent = list

local requestId = 0
local refresh
local servers = nil
local friendServers = {}
local listError = nil
local friendsReady = false
local friendsAvailable = true
local joinBusy = false

local function clearRows()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
end

local function renderRows()
	clearRows()
	if not servers then return end
	if listError then
		status.Text = listError
		return
	end
	if #servers == 0 then
		status.Text = tr("ยังไม่พบเซิร์ฟเวอร์อื่นที่พร้อมย้าย", "No other available servers found")
		return
	end
	if friendsReady then
		table.sort(servers, function(a, b)
			local aHasFriend = friendServers[a.Id] ~= nil
			local bHasFriend = friendServers[b.Id] ~= nil
			if aHasFriend ~= bHasFriend then return aHasFriend end
			if a.IsCurrent ~= b.IsCurrent then return a.IsCurrent end
			if a.Players ~= b.Players then return a.Players < b.Players end
			return a.Id < b.Id
		end)
	end
	local friendCount = 0
	for _, server in ipairs(servers) do
		local names = friendServers[server.Id]
		if names then friendCount += #names end
	end
	status.Text = string.format(tr("พบ %d เซิร์ฟเวอร์ · มีเพื่อนออนไลน์ %d คน", "%d servers · %d online friends"), #servers, friendCount)

	for index, server in ipairs(servers) do
		local row = Instance.new("Frame")
		row.Name = "ServerRow_" .. index
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 70)
		row.BackgroundColor3 = COLOR_CARD
		row.Parent = list
		corner(row, 10)

		-- 2026-11-16: รหัสจาก JobId ที่เซิร์ฟส่งมา (ทุกคนเห็นเหมือนกัน) · ผู้ใช้สั่งตัดเลขลำดับออก เหลือ "เซิร์ฟเวอร์ #0B7E"
		--   ไม่มีรหัส (เซิร์ฟเวอร์เวอร์ชันเก่า) = ใช้เลขแบบเดิม
		local headingText
		if type(server.Code) == "string" and server.Code ~= "" then
			headingText = tr("เซิร์ฟเวอร์ #", "Server #") .. server.Code
		else
			headingText = tr("เซิร์ฟเวอร์ %d", "Server %d"):format(tonumber(server.No) or index)
		end
		local heading = makeLabel(row, headingText, 14, COLOR_TEXT, true)
		heading.Position = UDim2.fromOffset(10, 5)
		heading.Size = UDim2.new(1, -120, 0, 20)
		local count = makeLabel(row, string.format(tr("%d/%d คน", "%d/%d players"), server.Players, server.MaxPlayers), 12, COLOR_SUB, false)
		count.Position = UDim2.fromOffset(10, 28)
		count.Size = UDim2.new(0, 105, 0, 18)

		local friendText
		if not friendsReady then
			friendText = tr("กำลังตรวจสอบเพื่อน…", "Checking friends…")
		elseif not friendsAvailable then
			friendText = tr("ตรวจสอบสถานะเพื่อนไม่ได้", "Friend status unavailable")
		else
			local names = friendServers[server.Id]
			if names and #names > 0 then
				local shown = {}
				for i = 1, math.min(#names, 2) do shown[i] = names[i] end
				friendText = "👥 " .. table.concat(shown, ", ") .. (#names > 2 and string.format(tr(" และอีก %d คน", " + %d more"), #names - 2) or "")
			else
				friendText = tr("ไม่มีเพื่อนในเซิร์ฟเวอร์นี้", "No friends in this server")
			end
		end
		local friends = makeLabel(row, friendText, 11, COLOR_SUB, false)
		friends.Position = UDim2.fromOffset(10, 47)
		friends.Size = UDim2.new(1, -120, 0, 18)
		friends.TextTruncate = Enum.TextTruncate.AtEnd

		local join = Instance.new("TextButton")
		join.Name = "Join"
		join.AnchorPoint = Vector2.new(1, 0.5)
		join.Position = UDim2.new(1, -8, 0.5, 0)
		join.Size = UDim2.fromOffset(92, 36)
		join.Font = Enum.Font.GothamBold
		join.TextSize = 13
		join.TextColor3 = Color3.new(1, 1, 1)
		join.Selectable = true
		join.Parent = row
		corner(join, 9)

		local full = server.Players >= server.MaxPlayers
		local targetServerId = server.Id
		if server.IsCurrent then
			join.Text = tr("อยู่ที่นี่", "Current")
			join.BackgroundColor3 = COLOR_DISABLED
			join.Active = false
			join.AutoButtonColor = false
		elseif full then
			join.Text = tr("เต็ม", "Full")
			join.BackgroundColor3 = COLOR_DISABLED
			join.Active = false
			join.AutoButtonColor = false
		else
			join.Text = tr("ย้ายไป", "Join")
			join.BackgroundColor3 = COLOR_GO
			join.AutoButtonColor = true
			join.Activated:Connect(function()
				if joinBusy or not request then return end
				joinBusy = true
				join.Text = tr("กำลังย้าย…", "Joining…")
				status.Text = tr("กำลังย้ายไปเซิร์ฟเวอร์ที่เลือก…", "Joining selected server…")
				task.spawn(function()
					local ok, result = pcall(function()
						return request:InvokeServer("join", targetServerId)
					end)
					joinBusy = false
					if not ok or not result or not result.ok then
						status.Text = (result and result.message) or tr("ย้ายเซิร์ฟเวอร์ไม่สำเร็จ", "Couldn't join server")
					end
				end)
			end)
		end
	end
end

refresh = function()
	requestId += 1
	local thisRequest = requestId
	servers = nil
	friendServers = {}
	listError = nil
	friendsReady = false
	friendsAvailable = true
	clearRows()
	title.Text = tr("🖥️ เซิร์ฟเวอร์", "🖥️ Servers")
	subtitle.Text = tr("เลือกเซิร์ฟเวอร์เพื่อย้ายไปเล่น", "Choose a server to join")
	refreshButton.Text = tr("รีเฟรช", "Refresh")
	status.Text = tr("กำลังโหลดเซิร์ฟเวอร์และตรวจสอบเพื่อน…", "Loading servers and checking friends…")

	task.spawn(function()
		if not request then
			servers = {}
			listError = tr("ระบบรายชื่อเซิร์ฟเวอร์ยังไม่พร้อม", "Server list is unavailable")
			status.Text = listError
			return
		end
		local ok, result = pcall(function() return request:InvokeServer("list") end)
		if thisRequest ~= requestId then return end
		if not ok or not result or not result.ok then
			servers = {}
			listError = (result and result.message) or tr("โหลดรายชื่อเซิร์ฟเวอร์ไม่สำเร็จ", "Couldn't load servers")
			status.Text = listError
			return
		end
		servers = result.servers or {}
		renderRows()
	end)

	task.spawn(function()
		local ok, online = pcall(function()
			return player:GetFriendsOnlineAsync(200)
		end)
		if thisRequest ~= requestId then return end
		friendsReady = true
		friendsAvailable = ok and type(online) == "table"
		if friendsAvailable then
			for _, friend in ipairs(online) do
				local serverId = friend.GameId
				if friend.IsOnline and friend.PlaceId == game.PlaceId and type(serverId) == "string" and serverId ~= "" then
					friendServers[serverId] = friendServers[serverId] or {}
					table.insert(friendServers[serverId], friend.DisplayName or friend.UserName or tr("เพื่อน", "Friend"))
				end
			end
		end
		renderRows()
	end)
end

refreshButton.Activated:Connect(refresh)
local function close()
	gui.Enabled = false
end
closeButton.Activated:Connect(close)

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenServerBrowser"
openEvent.Parent = gui
openEvent.Event:Connect(function()
	gui.Enabled = true
	refresh()
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then close() end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(main) then GuiService.SelectedObject = nil end
	end
end)

if teleportFailed then
	teleportFailed.OnClientEvent:Connect(function(message)
		status.Text = message or tr("ย้ายเซิร์ฟเวอร์ไม่สำเร็จ", "Couldn't join server")
		joinBusy = false
	end)
end

