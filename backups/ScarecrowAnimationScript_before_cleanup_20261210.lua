-- BACKUP 20261210: game.ServerScriptService.ScarecrowAnimationScript before 'cleanup' (place 102328261836626 / universe 10781483581).
-- Restore: paste everything below the "==== SOURCE ====" line into that script's Source.
-- ==== SOURCE ====
-- สคริปต์ทำแขนหุ่นฟางไล่กาขยับทุกๆ 20 วินาที

local TweenService = game:GetService("TweenService")

local scarecrow = workspace:FindFirstChild("Scarecrow")
if not scarecrow then
	warn("Scarecrow not found!")
	return
end

local leftArm = scarecrow:FindFirstChild("LeftArm")
local rightArm = scarecrow:FindFirstChild("RightArm")

if not leftArm or not rightArm then
	warn("Arms not found!")
	return
end

-- เก็บ CFrame เดิมของแขน
local leftArmOriginal = leftArm.CFrame
local rightArmOriginal = rightArm.CFrame

-- ฟังก์ชันสำหรับขยับแขน
local function animateArms()
	-- ยกแขนขึ้น (หมุนรอบแกน X เพื่อยกขึ้น)
	local leftUp = leftArmOriginal * CFrame.Angles(math.rad(-40), 0, 0)
	local rightUp = rightArmOriginal * CFrame.Angles(math.rad(-40), 0, 0)

	-- Tween ยกแขนขึ้น
	local tweenUp1 = TweenService:Create(leftArm, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = leftUp})
	local tweenUp2 = TweenService:Create(rightArm, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = rightUp})

	tweenUp1:Play()
	tweenUp2:Play()
	tweenUp1.Completed:Wait()

	-- Tween ลดแขนลงกลับเดิม
	local tweenDown1 = TweenService:Create(leftArm, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = leftArmOriginal})
	local tweenDown2 = TweenService:Create(rightArm, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = rightArmOriginal})

	tweenDown1:Play()
	tweenDown2:Play()
	tweenDown1.Completed:Wait()
end

-- วนลูปทุกๆ 20 วินาที
while true do
	task.wait(20)
	local ok, err = pcall(animateArms)
	if not ok then
		warn("Animation error: " .. tostring(err))
	end
end