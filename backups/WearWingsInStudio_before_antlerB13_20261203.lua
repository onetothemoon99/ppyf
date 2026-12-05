-- BACKUP 2026-12-03 of Workspace._UGC_XmasWings_Test.WearWingsInStudio (Script) before switching it to antler wings b13 + NPC size row.
-- Restore: paste everything below this header back into that Script's Source.
-- TEST ONLY (UGC Christmas wings v5). Puts the wings on every player's character, but only in Studio Play.
-- Delete the whole _UGC_XmasWings_Test folder before publishing.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local folder = script.Parent
local source = folder:WaitForChild("XmasWings_v5o"):FindFirstChildWhichIsA("MeshPart", true)

local function makeWings()
	local acc = Instance.new("Accessory")
	acc.Name = "XmasWings_Test"
	acc.AccessoryType = Enum.AccessoryType.Back
	local h = source:Clone()
	h.Name = "Handle"
	h.Anchored = false
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Massless = true
	local a = Instance.new("Attachment")
	a.Name = "BodyBackAttachment"
	a.CFrame = CFrame.new(0, -0.6, 0.75) * CFrame.Angles(0, math.pi, 0)
	a.Parent = h
	h.Parent = acc
	return acc
end

local function onCharacter(char)
	local hum = char:WaitForChild("Humanoid")
	char:WaitForChild("UpperTorso", 10)
	task.wait(1) -- let the avatar's own accessories load first
	for _, acc in hum:GetAccessories() do
		if acc.AccessoryType == Enum.AccessoryType.Back then acc:Destroy() end
	end
	hum:AddAccessory(makeWings())
end

local function onPlayer(p)
	p.CharacterAdded:Connect(onCharacter)
	if p.Character then task.spawn(onCharacter, p.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end
