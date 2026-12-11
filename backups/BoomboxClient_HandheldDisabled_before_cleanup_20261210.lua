-- BACKUP 20261210: game.StarterPlayer.StarterPlayerScripts.BoomboxClient_HandheldDisabled before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- Opens a small music control panel when the Penguin Boombox is activated.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Localization = require(ReplicatedStorage:WaitForChild("Localization"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BoomboxControl")
local tr = Localization.Tr()
local bound = setmetatable({}, { __mode = "k" })
local gui

local function makePanel()
	if gui and gui.Parent then return gui end
	gui = Instance.new("ScreenGui")
	gui.Name = "BoomboxControlGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.72)
	panel.Size = UDim2.fromOffset(340, 190)
	panel.BackgroundColor3 = Color3.fromRGB(232, 246, 255)
	panel.BorderSizePixel = 0
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(107, 190, 235)
	stroke.Thickness = 2
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(1, -54, 0, 28)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextColor3 = Color3.fromRGB(28, 67, 91)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = tr("🐧 เพลงจากบูมบ็อกซ์", "🐧 Boombox Music")
	title.Parent = panel

	local close = Instance.new("TextButton")
	close.Position = UDim2.new(1, -40, 0, 8)
	close.Size = UDim2.fromOffset(30, 28)
	close.Text = "×"
	close.TextSize = 22
	close.Font = Enum.Font.GothamBold
	close.TextColor3 = Color3.fromRGB(45, 75, 94)
	close.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
	close.Parent = panel
	Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
	close.Activated:Connect(function() gui.Enabled = false end)

	local input = Instance.new("TextBox")
	input.Name = "AudioId"
	input.Position = UDim2.fromOffset(14, 48)
	input.Size = UDim2.new(1, -28, 0, 42)
	input.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	input.PlaceholderColor3 = Color3.fromRGB(105, 132, 149)
	input.TextColor3 = Color3.fromRGB(28, 54, 70)
	input.PlaceholderText = tr("ใส่รหัสเพลงหรือ URL เสียง Roblox", "Enter a Roblox audio ID or URL")
	input.Text = ""
	input.ClearTextOnFocus = false
	input.Font = Enum.Font.Gotham
	input.TextSize = 14
	input.Parent = panel
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 10)

	local play = Instance.new("TextButton")
	play.Name = "Play"
	play.Position = UDim2.fromOffset(14, 102)
	play.Size = UDim2.new(0.5, -20, 0, 38)
	play.Text = tr("▶ เล่น", "▶ Play")
	play.Font = Enum.Font.GothamBold
	play.TextSize = 15
	play.TextColor3 = Color3.new(1, 1, 1)
	play.BackgroundColor3 = Color3.fromRGB(53, 153, 208)
	play.Parent = panel
	Instance.new("UICorner", play).CornerRadius = UDim.new(0, 10)
	play.Activated:Connect(function()
		if input.Text ~= "" then
			remote:FireServer("play", input.Text)
		end
	end)

	local stop = Instance.new("TextButton")
	stop.Name = "Stop"
	stop.Position = UDim2.new(0.5, 6, 0, 102)
	stop.Size = UDim2.new(0.5, -20, 0, 38)
	stop.Text = tr("■ หยุด", "■ Stop")
	stop.Font = Enum.Font.GothamBold
	stop.TextSize = 15
	stop.TextColor3 = Color3.fromRGB(45, 75, 94)
	stop.BackgroundColor3 = Color3.fromRGB(211, 234, 248)
	stop.Parent = panel
	Instance.new("UICorner", stop).CornerRadius = UDim.new(0, 10)
	stop.Activated:Connect(function() remote:FireServer("stop") end)

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromOffset(14, 146)
	status.Size = UDim2.new(1, -28, 0, 34)
	status.Font = Enum.Font.Gotham
	status.TextSize = 11
	status.TextColor3 = Color3.fromRGB(68, 101, 122)
	status.TextWrapped = true
	status.Text = tr("เพลงเริ่มต้นเล่นเมื่อถือบูมบ็อกซ์", "Default music plays while the boombox is equipped")
	status.Parent = panel
	return gui
end

local function bindTool(tool)
	if not tool:IsA("Tool") or tool:GetAttribute("IsBoombox") ~= true or bound[tool] then return end
	bound[tool] = true
	tool.Activated:Connect(function()
		local panelGui = makePanel()
		panelGui.Enabled = true
	end)
	tool.Unequipped:Connect(function()
		if gui then gui.Enabled = false end
	end)
end

local function scan(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do bindTool(child) end
	container.ChildAdded:Connect(bindTool)
end

scan(player:WaitForChild("Backpack"))
if player.Character then scan(player.Character) end
player.CharacterAdded:Connect(scan)

remote.OnClientEvent:Connect(function(kind, message)
	if kind == "status" then
		local panelGui = makePanel()
		local status = panelGui.Panel:FindFirstChild("Status")
		if status then status.Text = message end
	end
end)
