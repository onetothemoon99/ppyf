-- BACKUP 2026-12-11 before fitting windows below the Roblox top bar (UiTheme.ApplyBelowTopbar).
-- Studio path: game.StarterPlayer.StarterPlayerScripts.PersonalTimeGui (LocalScript)
-- Restore: open that script in Studio, select all, paste everything below the "BEGIN" line.
-- ===== BEGIN ORIGINAL SOURCE =====
-- PersonalTimeGui: personal visual time presets; gameplay/server time is untouched.
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local tr=require(game:GetService("ReplicatedStorage"):WaitForChild("Localization")).Tr()
local function T(th,en) return tr(th,en) end
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local BG=Color3.fromRGB(255,250,245)
local CARD=Color3.fromRGB(255,240,225)
local TEXT=Color3.fromRGB(80,50,40)
local SUB=Color3.fromRGB(130,100,90)
local BORDER=Color3.fromRGB(140,100,65)
local GOLD=Color3.fromRGB(255,190,40)
local presets={
 {id="morning",icon="🌅",name=T("ตอนเช้า","Morning"),time=7,brightness=2.1,ambient=Color3.fromRGB(135,145,160),outdoor=Color3.fromRGB(145,155,170),exposure=0.02,top=Color3.fromRGB(255,220,180),bottom=Color3.fromRGB(255,205,165),density=0.26,haze=1.5,atmosphere=Color3.fromRGB(230,220,205),decay=Color3.fromRGB(180,150,125)},
 -- 2026-11-01 ผู้ใช้สั่ง: เหลือแค่ เช้า / เย็นแสงสีทอง / ค่ำ · เอา เที่ยง (noon, time 12) กับ บ่าย (afternoon, time 15) ออก (ค่าเดิมอยู่ใน ServerStorage._Backup_20261101.PersonalTimeGui_before_3times)
 --   คนที่เคยบันทึก noon/afternoon ไว้ = ไม่ตรงช่วงไหน กลับไปใช้เวลาของเกมเอง
 -- 2026-10-15 ผู้ใช้ขอ: บรรยากาศพระอาทิตย์จะตกดิน แสงออกส้ม (เดิม time 17.2 brightness 2.0 ambient 180,130,95 outdoor 210,155,105 exposure 0.03 top 255,175,95 bottom 255,125,80 density 0.28 haze 2.0 atmosphere 255,185,125 decay 220,120,75 ไม่มี rays/tint/glare)
 --   รอบ 2 ผู้ใช้เลือกแบบ 3: ฟ้าพระอาทิตย์ตกเมฆเข้ม (sky = ReplicatedStorage.SkyPresets.SunsetDramatic ใส่เฉพาะตอนเลือกช่วงนี้) หมอกบางลงให้เห็นภาพฟ้า
 --   รอบ 3 (ผู้ใช้: เพิ่มแสงสีทอง มืดไป สว่างขึ้น) เดิมรอบ 2: brightness 2.6 ambient 185,120,85 outdoor 215,135,90 exposure 0.12 top 255,165,90 bottom 255,125,85 density 0.26 haze 1.2 atmosphere 255,195,150 decay 230,140,100 glare 0.6 rays 0.25 tint 255,235,215 sat 0.12 ไม่มี bright
 --   รอบ 4 (ผู้ใช้: เพิ่มแสงสีแดงอีกนิดเดียว) เดิมรอบ 3: ambient 210,160,105 outdoor 235,175,115 top 255,195,110 bottom 255,150,95 atmosphere 255,200,130 decay 255,170,95 tint 255,236,200
 {id="golden",icon="🌇",name=T("เย็นแสงสีทอง","Golden hour"),time=17.68,brightness=3.2,ambient=Color3.fromRGB(215,150,100),outdoor=Color3.fromRGB(240,160,110),exposure=0.4,top=Color3.fromRGB(255,180,100),bottom=Color3.fromRGB(255,135,90),density=0.27,haze=1.9,atmosphere=Color3.fromRGB(255,190,125),decay=Color3.fromRGB(255,150,90),glare=0.8,rays=0.32,tint=Color3.fromRGB(255,230,198),sat=0.14,bright=0.06,sky="SunsetDramatic"},
 {id="evening",icon="🌙",name=T("ตอนค่ำ","Evening"),time=19,brightness=2.0,ambient=Color3.fromRGB(110,120,155),outdoor=Color3.fromRGB(105,115,150),exposure=0.15,top=Color3.fromRGB(55,75,135),bottom=Color3.fromRGB(25,35,75),density=0.3,haze=1.6,atmosphere=Color3.fromRGB(95,115,170),decay=Color3.fromRGB(60,75,120)}, -- 2026-10-13 ผู้ใช้ขอ: ค่ำมืดเกิน มองไม่เห็นภูเขา/ต้นไม้ (เดิม brightness 1.35 ambient 70,80,115 outdoor 45,50,80 exposure -0.15 density 0.5 haze 3.2 atmosphere 75,95,150 decay 25,35,65)
}
local base={ClockTime=Lighting.ClockTime,Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,Brightness=Lighting.Brightness,ExposureCompensation=Lighting.ExposureCompensation,ColorShift_Top=Lighting.ColorShift_Top,ColorShift_Bottom=Lighting.ColorShift_Bottom}
local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere")
local baseAtmosphere
if atmosphere then baseAtmosphere={Color=atmosphere.Color,Decay=atmosphere.Decay,Density=atmosphere.Density,Haze=atmosphere.Haze,Glare=atmosphere.Glare} end
-- ค่าเสริม (แสงลำพระอาทิตย์ / โทนสีทั้งจอ) ช่วงที่ไม่ได้ตั้ง = คืนค่าเดิมของเกม
local sunRays=Lighting:FindFirstChild("SunRays")
local colorCorrection=Lighting:FindFirstChild("ColorCorrection")
local baseFx={rays=sunRays and sunRays.Intensity,tint=colorCorrection and colorCorrection.TintColor,sat=colorCorrection and colorCorrection.Saturation,bright=colorCorrection and colorCorrection.Brightness}
-- 2026-10-18 ผู้ใช้แจ้ง: มาเล่นแมพเราแล้วสีผิวตัวละครเปลี่ยน (เย็นแสงสีทอง = ส้มแดง, ตอนค่ำ = ฟ้าอมเทา)
--   สีผิวจริงไม่เคยเปลี่ยน แต่แสงที่ตกกระทบ (Ambient/OutdoorAmbient/ColorShift) + โทนสีทั้งจอ (TintColor/Saturation) ย้อมสีตัวละคร
--   ตอนนี้แปลงสีเหล่านั้นเป็นเทากลางที่สว่างเท่าเดิม (ความสว่างตามช่วงเวลายังอยู่) ไม่เร่งความสด
--   บรรยากาศสียังอยู่ที่ฟ้า (sky) หมอก (atmosphere) และแสงลำ (rays) · ค่าสีเดิมในตาราง presets คงไว้ ถ้าอยากกลับไปย้อมสี ตั้ง SKIN_SAFE = false
local SKIN_SAFE=true
local function neutral(c)
 if not SKIN_SAFE or not c then return c end
 local y=0.2126*c.R+0.7152*c.G+0.0722*c.B
 return Color3.new(y,y,y)
end
local function applyFx(p)
 if sunRays then sunRays.Intensity=(p and p.rays) or baseFx.rays end
 if colorCorrection then
  colorCorrection.TintColor=(p and p.tint and neutral(p.tint)) or baseFx.tint
  colorCorrection.Saturation=(p and p.sat and (SKIN_SAFE and 0 or p.sat)) or baseFx.sat
  colorCorrection.Brightness=(p and p.bright) or baseFx.bright
 end
 if atmosphere and baseAtmosphere then atmosphere.Glare=(p and p.glare) or baseAtmosphere.Glare end
 -- ท้องฟ้าเฉพาะช่วง (p.sky = ชื่อใน ReplicatedStorage.SkyPresets) เครื่องเราเท่านั้น ช่วงอื่น = เอาออก กลับไปใช้ฟ้าปกติ
 local old=Lighting:FindFirstChild("PersonalSky")
 if old and not (p and p.sky and old:GetAttribute("Preset")==p.sky) then old:Destroy(); old=nil end
 if p and p.sky and not old then
  local folder=game:GetService("ReplicatedStorage"):FindFirstChild("SkyPresets")
  local src=folder and folder:FindFirstChild(p.sky)
  if src then local s=src:Clone(); s.Name="PersonalSky"; s:SetAttribute("Preset",p.sky); s.Parent=Lighting end
 end
end
local chosen
-- 2026-11-06 ผู้ใช้แจ้ง: ตอนค่ำกราฟิกต่ำมืดไป มองหญ้าไม่ค่อยเห็น (ระดับต่ำ/ต่ำสุด LightsOff ปิดไฟในแมพทุกดวง ดู GraphicsQuality)
--   ชดเชยด้วยแสงรวมทั้งฉากแทนการเปิดไฟกลับ (ไม่เพิ่มภาระเครื่อง) ตั้งทุกเฟรมใน render step เพราะค่าจากเซิร์ฟเวอร์ทับได้ · สีเทากลางตาม SKIN_SAFE
local NIGHT_LOW_BOOST={preset="evening",ambient=Color3.fromRGB(175,175,175),exposure=0.35}
local GraphicsConfig=require(game:GetService("ReplicatedStorage"):WaitForChild("GraphicsConfig"))
local lightsOff=false -- ระดับกราฟิกตอนนี้ปิดไฟในแมพอยู่
local function readLevel() lightsOff=GraphicsConfig.Get(player:GetAttribute(GraphicsConfig.ATTRIBUTE)).LightsOff==true end
readLevel(); player:GetAttributeChangedSignal(GraphicsConfig.ATTRIBUTE):Connect(readLevel)
local boostSaved=nil -- ค่าก่อนชดเชย ไว้คืนตอนกลับกราฟิกสูง (nil = ไม่ได้ชดเชยอยู่)
local function updateNightBoost()
 if lightsOff and chosen==NIGHT_LOW_BOOST.preset then
  boostSaved=boostSaved or {Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,ExposureCompensation=Lighting.ExposureCompensation}
  if Lighting.Ambient~=NIGHT_LOW_BOOST.ambient then Lighting.Ambient=NIGHT_LOW_BOOST.ambient end
  if Lighting.OutdoorAmbient~=NIGHT_LOW_BOOST.ambient then Lighting.OutdoorAmbient=NIGHT_LOW_BOOST.ambient end
  if Lighting.ExposureCompensation~=NIGHT_LOW_BOOST.exposure then Lighting.ExposureCompensation=NIGHT_LOW_BOOST.exposure end
 elseif boostSaved then
  for property,value in pairs(boostSaved) do Lighting[property]=value end
  boostSaved=nil
 end
end
-- 2026-10-11 จำช่วงเวลาที่เลือกข้ามการออก-เข้าเกม (ผู้ใช้ขอ): ส่ง id ไปให้ GraphicsPrefs เก็บ ("" = ตามเวลาเกม) ค่าที่จำไว้กลับมาทาง Attribute SavedPersonalTime
local touched=false -- ผู้เล่นกดเลือกเองในรอบนี้แล้ว
local function saveChoice(id)
 touched=true
 local remotes=game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
 local ev=remotes and remotes:FindFirstChild("TimePrefSave")
 if ev then ev:FireServer(id or "") end
end
local function apply(p)
 boostSaved=nil -- เปลี่ยนช่วงเวลา = ใช้ค่าของช่วงใหม่ ไม่คืนค่าเก่าทับ
 Lighting.ClockTime=p.time; Lighting.Ambient=neutral(p.ambient); Lighting.OutdoorAmbient=neutral(p.outdoor)
 Lighting.Brightness=p.brightness; Lighting.ExposureCompensation=p.exposure
 Lighting.ColorShift_Top=neutral(p.top); Lighting.ColorShift_Bottom=neutral(p.bottom)
 if atmosphere then atmosphere.Color=p.atmosphere; atmosphere.Decay=p.decay; atmosphere.Density=p.density; atmosphere.Haze=p.haze end
 applyFx(p)
end
local gui=Instance.new("ScreenGui")
gui.Name="PersonalTimeGui"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.DisplayOrder=10; gui.Enabled=false; gui.Parent=playerGui
local main=Instance.new("Frame")
main.Name="Main"; main.AnchorPoint=Vector2.new(0.5,0.5); main.Position=UDim2.fromScale(0.5,0.5); main.Size=UDim2.fromOffset(340,268); main.BackgroundColor3=BG; main.Active=true; main.SelectionGroup=true; main.Parent=gui
local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,18); corner.Parent=main
local stroke=Instance.new("UIStroke"); stroke.Color=BORDER; stroke.Thickness=3; stroke.Parent=main
local scale=Instance.new("UIScale"); scale.Parent=main
local camera=workspace.CurrentCamera
local function fit()
 if camera then local v=camera.ViewportSize; scale.Scale=math.clamp(math.min((v.X-24)/340,(v.Y-40)/268),0.55,1) end
end
fit(); if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
local title=Instance.new("TextLabel")
title.BackgroundTransparency=1; title.Position=UDim2.fromOffset(16,12); title.Size=UDim2.new(1,-66,0,32); title.Font=Enum.Font.GothamBold; title.TextSize=20; title.TextColor3=TEXT; title.TextXAlignment=Enum.TextXAlignment.Left; title.Text=T("เลือกช่วงเวลา","Choose time of day"); title.Parent=main
local close=Instance.new("TextButton")
close.Name="Close"; close.Position=UDim2.new(1,-48,0,10); close.Size=UDim2.fromOffset(36,36); close.BackgroundColor3=Color3.fromRGB(240,120,110); close.Text="X"; close.Font=Enum.Font.GothamBold; close.TextSize=16; close.TextColor3=Color3.new(1,1,1); close.Selectable=true; close.Parent=main
local closeCorner=Instance.new("UICorner"); closeCorner.CornerRadius=UDim.new(1,0); closeCorner.Parent=close
local hint=Instance.new("TextLabel")
hint.BackgroundTransparency=1; hint.Position=UDim2.fromOffset(16,48); hint.Size=UDim2.new(1,-32,0,32); hint.Font=Enum.Font.Gotham; hint.TextSize=13; hint.TextColor3=SUB; hint.TextXAlignment=Enum.TextXAlignment.Left; hint.TextWrapped=true; hint.Text=T("มีผลเฉพาะหน้าจอของคุณ ไม่เปลี่ยนเวลาเซิร์ฟเวอร์","Only changes your view; server time is unchanged"); hint.Parent=main
local list=Instance.new("Frame")
list.Name="Times"; list.BackgroundTransparency=1; list.Position=UDim2.fromOffset(16,88); list.Size=UDim2.new(1,-32,0,2*52+8); list.Parent=main
local layout=Instance.new("UIGridLayout"); layout.CellSize=UDim2.new(0.5,-4,0,52); layout.CellPadding=UDim2.fromOffset(8,8); layout.FillDirectionMaxCells=2; layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=list
local buttons={}
local function refresh()
 for _,item in ipairs(presets) do local b=buttons[item.id]; if b then local s=b:FindFirstChildOfClass("UIStroke"); if s then s.Enabled=chosen==item.id end end end
end
for i,item in ipairs(presets) do
 local b=Instance.new("TextButton"); b.Name="Time_"..item.id; b.LayoutOrder=i; b.Size=UDim2.new(1,0,0,52); b.BackgroundColor3=CARD; b.Text=""; b.AutoButtonColor=true; b.Selectable=true; b.Parent=list
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,12); c.Parent=b
 local s=Instance.new("UIStroke"); s.Color=GOLD; s.Thickness=3; s.Enabled=false; s.Parent=b
 local label=Instance.new("TextLabel"); label.BackgroundTransparency=1; label.Position=UDim2.fromOffset(12,0); label.Size=UDim2.new(1,-24,1,0); label.Font=Enum.Font.GothamBold; label.TextSize=15; label.TextTruncate=Enum.TextTruncate.AtEnd; label.TextColor3=TEXT; label.TextXAlignment=Enum.TextXAlignment.Left; label.Text=item.icon.."  "..item.name; label.Parent=b
 buttons[item.id]=b
 b.Activated:Connect(function() chosen=item.id; player:SetAttribute("PersonalVisualClockTime", item.time); apply(item); refresh(); saveChoice(item.id) end)
end
local follow=Instance.new("TextButton")
follow.Name="FollowServerTime"; follow.Position=UDim2.fromOffset(16,216); follow.Size=UDim2.new(1,-32,0,30); follow.BackgroundColor3=Color3.fromRGB(232,220,200); follow.Text=T("ใช้เวลาของเกม","Follow game time"); follow.Font=Enum.Font.GothamBold; follow.TextSize=14; follow.TextColor3=TEXT; follow.Selectable=true; follow.Parent=main
local fc=Instance.new("UICorner"); fc.CornerRadius=UDim.new(0,10); fc.Parent=follow
follow.Activated:Connect(function()
 chosen=nil
 boostSaved=nil
 player:SetAttribute("PersonalVisualClockTime", nil)
 for property,value in pairs(base) do Lighting[property]=value end
 if atmosphere and baseAtmosphere then for property,value in pairs(baseAtmosphere) do atmosphere[property]=value end end
 applyFx(nil)
 refresh()
 saveChoice("game") -- 2026-10-19 จำว่าเลือก "ใช้เวลาของเกม" เอง (เดิมส่ง "" = แยกจาก ไม่เคยเลือก ไม่ได้)
end)
local openEvent=Instance.new("BindableEvent"); openEvent.Name="OpenPersonalTime"; openEvent.Parent=gui
openEvent.Event:Connect(function() gui.Enabled=not gui.Enabled end)
close.Activated:Connect(function() gui.Enabled=false end)
UserInputService.InputBegan:Connect(function(input) if input.KeyCode==Enum.KeyCode.ButtonB and gui.Enabled then gui.Enabled=false end end)
local function inside() local selected=GuiService.SelectedObject; return selected and selected:IsDescendantOf(main) end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
 if gui.Enabled then
  refresh()
  if UserInputService:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject=buttons[chosen] or buttons.morning or close end
 elseif inside() then GuiService.SelectedObject=nil end
end)
RunService:BindToRenderStep("PersonalTimeOverride",Enum.RenderPriority.Last.Value,function()
 if chosen then
  for _,item in ipairs(presets) do
   if item.id==chosen and math.abs(Lighting.ClockTime-item.time)>0.03 then Lighting.ClockTime=item.time end
  end
 end
 updateNightBoost()
end)
-- ใช้ช่วงเวลาที่เคยเลือกไว้ตอนเข้าเกม (รอ GraphicsPrefs อ่านค่าไม่เกิน 60 วิ) ผู้เล่นเลือกเองไปก่อนแล้ว = ไม่ทับ
-- 2026-11-01 ตั้ง Attribute "PersonalTimeReady" = true หลังใช้ช่วงที่จำไว้เสร็จ (หรือไม่มี/หมดเวลา) BackgroundMusic รอตัวนี้ก่อนเล่นเพลงแรก (เดิมเพลงเช้าดังก่อนแล้วค่อยเปลี่ยน)
local function applySavedTime()
 local deadline=os.clock()+60
 while player:GetAttribute("SavedPersonalTime")==nil and os.clock()<deadline do task.wait(0.3) end
 local saved=player:GetAttribute("SavedPersonalTime")
 --   เลือก "ใช้เวลาของเกม" เอง ("game") / เลือกช่วงอื่นไว้ = ไม่บังคับ
 -- 2026-11-01 ผู้ใช้สั่ง: ผู้เล่นใหม่ / คนที่ยังไม่เคยเลือก ("") = ตอนเช้าเป็นค่าเริ่มต้น (ไม่เซฟ เลือกเองเมื่อไหร่ค่อยจำ) · แทนกฎฮาโลวีนเดิมที่ให้ตอนค่ำ
 local DEFAULT_TIME = "morning"
 if saved=="" and not touched and not chosen then saved = DEFAULT_TIME end
 if touched or chosen or type(saved)~="string" or saved=="" or saved=="game" then return end
 for _,item in ipairs(presets) do
  if item.id==saved then
   chosen=item.id; player:SetAttribute("PersonalVisualClockTime", item.time); apply(item); refresh()
  end
 end
end
task.spawn(function()
 pcall(applySavedTime)
 player:SetAttribute("PersonalTimeReady", true)
end)
