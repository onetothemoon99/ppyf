-- NOT YET IN STUDIO, NOT TESTED (2026-11-29)
-- Install: new LocalScript  game.StarterPlayer.StarterPlayerScripts.ChristmasSnowClient  (paste this file)
-- Needs SeasonConfig.Seasons.Christmas2026 (patches/SeasonConfig_christmas2026_20261129.lua)
-- Undo: delete the LocalScript.
-- หิมะตกช่วงคริสต์มาส: ฝั่งผู้เล่นอย่างเดียว ภาพล้วน ไม่เปลี่ยนค่าเกม

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SeasonConfig = require(ReplicatedStorage:WaitForChild("SeasonConfig"))

local SEASON = "Christmas2026"
local MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local COUNT = MOBILE and 130 or 300
local RADIUS = 45          -- studs รอบกล้อง
local TOP, BOTTOM = 28, -14 -- สูง/ต่ำจากกล้อง
local CHECK_SECONDS = 5

local player = Players.LocalPlayer
local rng = Random.new()

local folder = nil
local parts, flakes, frames = {}, {}, {}
local connection = nil

local function respawnFlake(flake, center, y)
	flake.x = center.X + rng:NextNumber(-RADIUS, RADIUS)
	flake.z = center.Z + rng:NextNumber(-RADIUS, RADIUS)
	flake.y = center.Y + y
end

local function step(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local center = camera.CFrame.Position
	local now = os.clock()
	for i, flake in ipairs(flakes) do
		flake.y -= flake.speed * dt
		if flake.y < center.Y + BOTTOM then
			respawnFlake(flake, center, TOP)
		end
		-- กล้องเลื่อนไปไกล: วนกลับมาอีกฝั่ง
		if flake.x - center.X > RADIUS then flake.x -= RADIUS * 2 elseif center.X - flake.x > RADIUS then flake.x += RADIUS * 2 end
		if flake.z - center.Z > RADIUS then flake.z -= RADIUS * 2 elseif center.Z - flake.z > RADIUS then flake.z += RADIUS * 2 end
		local sway = math.sin(now * flake.swayRate + flake.phase) * flake.swaySize
		frames[i] = CFrame.new(flake.x + sway, flake.y, flake.z)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function start()
	if folder then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	folder = Instance.new("Folder")
	folder.Name = "ChristmasSnow"
	local center = camera.CFrame.Position
	for i = 1, COUNT do
		local size = rng:NextNumber(0.1, 0.22)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(size, size, size)
		part.Color = Color3.fromRGB(250, 252, 255)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.15
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Parent = folder
		parts[i] = part
		local flake = {
			speed = rng:NextNumber(2.5, 4.5),
			swayRate = rng:NextNumber(0.6, 1.4),
			swaySize = rng:NextNumber(0.3, 1.2),
			phase = rng:NextNumber(0, math.pi * 2),
		}
		respawnFlake(flake, center, rng:NextNumber(BOTTOM, TOP))
		flakes[i] = flake
	end
	folder.Parent = workspace
	connection = RunService.RenderStepped:Connect(step)
end

local function stop()
	if not folder then return end
	connection:Disconnect()
	connection = nil
	folder:Destroy()
	folder = nil
	table.clear(parts)
	table.clear(flakes)
	table.clear(frames)
end

-- ฝนตก (WeatherService) = พักหิมะ กันซ้อนกับเม็ดฝน
local function refresh()
	if SeasonConfig.IsDecorActive(SEASON) and workspace:GetAttribute("Weather") ~= "Rain" then
		start()
	else
		stop()
	end
end

workspace:GetAttributeChangedSignal("Weather"):Connect(refresh)
while player.Parent do
	refresh()
	task.wait(CHECK_SECONDS)
end
