-- BACKUP 2026-12-03: Workspace._UGC_XmasWings_Test.WearWingsInStudio (Script) before the whole test folder was deleted.
-- Restore: make a Folder workspace._UGC_XmasWings_Test, add a Script named WearWingsInStudio with the source below,
-- and add a Model "XmasAntlerWings_b18" holding a MeshPart (MeshId rbxassetid://85584632416230, TextureID rbxassetid://98162625916143).
-- All wing models that were in the folder (MeshId / TextureID) are listed in _UGC_XmasWings_Test_models_20261203.txt.
-- TEST ONLY (UGC Christmas antler wings b18, 2026-12-03). Studio Play only:
--   * every player's character wears the wings
--   * a row of NPCs in every body size (classic small..Rthro tall) wears them too, backs facing the spawn
-- Delete the whole _UGC_XmasWings_Test folder before publishing.
-- b17 version: backups/WearWingsInStudio_before_antlerB18_20261203.lua
-- b16 version: backups/WearWingsInStudio_before_antlerB17_20261203.lua
-- b15 version: backups/WearWingsInStudio_before_antlerB16_20261203.lua
-- b14 version: backups/WearWingsInStudio_before_antlerB15_20261203.lua
-- Old version (v5o wings, no NPC row): backups/WearWingsInStudio_before_antlerB13_20261203.lua
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local folder = script.Parent
local source = folder:WaitForChild("XmasAntlerWings_b18"):FindFirstChildWhichIsA("MeshPart", true)
local ATTACH = CFrame.new(0, -0.3, 0.75) * CFrame.Angles(0, math.pi, 0)

local function makeWings(ratio)
	ratio = ratio or Vector3.one
	local acc = Instance.new("Accessory")
	acc.Name = "XmasAntlerWings_Test"
	acc.AccessoryType = Enum.AccessoryType.Back
	local h = source:Clone()
	h.Name = "Handle"
	h.Anchored = false
	h.CanCollide = false
	h.CanQuery = false
	h.CanTouch = false
	h.Massless = true
	h.Size = source.Size * ratio
	local a = Instance.new("Attachment")
	a.Name = "BodyBackAttachment"
	a.CFrame = CFrame.new(ATTACH.Position * ratio) * ATTACH.Rotation
	a.Parent = h
	h.Parent = acc
	return acc
end

-- Body scale of this character (Humanoid BodyWidth/Height/DepthScale), like a rigid accessory on a classic-scaled body.
-- (Measuring the torso mesh instead stretches the wings on Rthro bodies, whose torso shape differs.)
local function torsoRatio(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local function v(n)
		local x = hum and hum:FindFirstChild(n)
		return (x and x:IsA("NumberValue")) and x.Value or 1
	end
	return Vector3.new(v("BodyWidthScale"), v("BodyHeightScale"), v("BodyDepthScale"))
end

local function wear(char)
	local hum = char:WaitForChild("Humanoid")
	char:WaitForChild("UpperTorso", 10)
	for _, acc in hum:GetAccessories() do
		if acc.AccessoryType == Enum.AccessoryType.Back then acc:Destroy() end
	end
	local acc = makeWings()
	hum:AddAccessory(acc)
	task.wait(0.3)
	local r = torsoRatio(char)
	local h = acc:FindFirstChild("Handle")
	-- if the engine did not scale it to the body, rebuild it scaled by the torso ratio
	if h and (h.Size - source.Size).Magnitude < 1e-3 and (r - Vector3.one).Magnitude > 1e-3 then
		acc:Destroy()
		acc = makeWings(r)
		hum:AddAccessory(acc)
	end
	h = acc:FindFirstChild("Handle")
	print(("[AntlerWingsTest] %s ratio=%s wings=%s"):format(char.Name, tostring(r), h and tostring(h.Size) or "?"))
end

local function onCharacter(char)
	char:WaitForChild("Humanoid")
	task.wait(1) -- let the avatar's own accessories load first
	wear(char)
end

local function onPlayer(p)
	p.CharacterAdded:Connect(onCharacter)
	if p.Character then task.spawn(onCharacter, p.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end

local SPAWN_NPC_ROW = false   -- 2026-12-03: user asked to remove all NPCs for now (old: backups/WearWingsInStudio_before_noNPCRow_20261203.lua)
if not SPAWN_NPC_ROW then return end
-- ===== NPC size row (backs toward the spawn so the wings show right away) =====
-- name, height, width, depth, head, bodyType, proportion  (Roblox ranges: H .9-1.05, W .7-1, head .95-1, type/prop 0-1)
local SIZES = {
	{"เล็กสุด (Classic S)", 0.90, 0.70, 0.80, 0.95, 0.0, 0.0},
	{"ปกติ (Classic)",      1.00, 1.00, 1.00, 1.00, 0.0, 0.0},
	{"สูงผอม (Classic)",    1.05, 0.70, 0.80, 0.95, 0.0, 0.0},
	{"Rthro กลาง",          1.00, 1.00, 1.00, 1.00, 0.5, 0.5},
	{"Rthro ผอม",           1.05, 0.80, 0.90, 1.00, 1.0, 1.0},
	{"Rthro ใหญ่สุด",       1.05, 1.00, 1.00, 1.00, 1.0, 0.0},
}
local ROW_X, ROW_Z0, STEP = 74, -6, -7      -- spawn is at (53.6, 3.5, -24) facing +X; existing preview NPCs at x 65.6
local row = Instance.new("Folder")
row.Name = "_AntlerWingsNPCRow"
row.Parent = workspace

local function groundY(x, z)
	local p = RaycastParams.new()
	p.FilterDescendantsInstances = {row, folder}
	p.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), p)
	return hit and hit.Position.Y or 3
end

task.spawn(function()
	for i, s in SIZES do
		local d = Instance.new("HumanoidDescription")
		d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale, d.BodyTypeScale, d.ProportionScale = s[2], s[3], s[4], s[5], s[6], s[7]
		local ok, npc = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
		if not ok then warn("[AntlerWingsTest] NPC build failed: " .. tostring(npc)) continue end
		npc.Name = "AntlerWingsNPC_" .. i
		local x, z = ROW_X, ROW_Z0 + (i - 1) * STEP
		local hrp = npc:WaitForChild("HumanoidRootPart")
		local hum = npc:FindFirstChildOfClass("Humanoid")
		local y = groundY(x, z) + hum.HipHeight + hrp.Size.Y / 2
		npc:PivotTo(CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x + 10, y, z)))   -- face +X: back toward the spawn
		hrp.Anchored = true
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(160, 30); bb.StudsOffset = Vector3.new(0, 3.2, 0); bb.AlwaysOnTop = true
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.TextScaled = true
		tl.TextColor3 = Color3.new(1, 1, 1); tl.TextStrokeTransparency = 0; tl.Text = s[1]
		tl.Parent = bb; bb.Adornee = npc:FindFirstChild("Head"); bb.Parent = npc
		npc.Parent = row
		task.spawn(wear, npc)
	end
end)
