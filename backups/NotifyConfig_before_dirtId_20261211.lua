-- Backup of ReplicatedStorage.NotifyConfig (ModuleScript) before the dirtFull Asset ID was filled in, 2026-12-11
-- Restore: open ReplicatedStorage.NotifyConfig in Studio and replace its Source with everything below this header.
-- NotifyConfig: แจ้งเตือนเรียกผู้เล่นกลับเข้าเกม (Roblox Experience Notifications) 2026-12-11 · แผน NOTIFY_PLAN.md
-- สคริปต์: ServerScriptService.Notify.NotifyCore (คำนวณ) / NotifyService (คิว + ส่ง) · StarterPlayerScripts.NotifyOptInClient (ขอเปิดรับ)
-- เปิดใช้: 1) สร้างข้อความใน Creator Dashboard > Engagement > Notifications แล้วใส่ Asset ID ด้านล่าง  2) Enabled = true
-- เงื่อนไข Roblox: เกม 100 visits+, ไม่ติด moderation, ผู้เล่น 13+ ที่กดเปิดรับ, 1 ข้อความ/คน/วัน

local NotifyConfig = {}

NotifyConfig.Enabled = false -- ปิดไว้จนกว่าจะได้ Asset ID ข้อความ + เกมใหม่เปิดแล้ว

-- Asset ID ของข้อความ (Dashboard > ⋯ > Copy Asset ID) · UseCount = ข้อความมี {eggCount}
-- ข้อความที่แนะนำ (ไม่เกิน 99 ตัว):
--   eggFull : "ไข่เต็มตะกร้าแล้ว {eggCount} ฟอง! มาเก็บไข่กันเถอะ 🥚"
--   hatch   : "ลูกเจี๊ยบฟักออกมาแล้ว! มาดูหน้าตากัน 🐣"
--   dirtFull: "เล้าไก่สกปรกมาก ไข่ออกช้าลง มาทำความสะอาดกัน 🧹"
NotifyConfig.Messages = {
	eggFull = { Id = "3038ed6e-a2df-1e48-aa35-27a69ef4fa64", UseCount = true }, -- "ไข่เต็มตะกร้า" 2026-12-11
	hatch = { Id = "fc6f42f3-8863-c54c-ab2f-17240a941dde", UseCount = false }, -- "ลูกเจี๊ยบฟัก" 2026-12-11
	dirtFull = { Id = "", UseCount = false }, -- "เล้าสกปรก" รอ ID (ที่ส่งมาซ้ำกับไข่เต็ม)
}

-- วันละเรื่องเดียว: ถึงเวลาพร้อมกันหลายเรื่อง เลือกตามลำดับนี้
NotifyConfig.PRIORITY = { "eggFull", "hatch", "dirtFull" }

NotifyConfig.MIN_OFFLINE = 3600 -- ออกไปไม่ถึง 1 ชม. ไม่ส่ง
NotifyConfig.DAY_GAP = 86400 -- ส่งห่างกันอย่างน้อย 24 ชม. ต่อคน
NotifyConfig.TZ_HOURS = 7 -- เวลาไทย
NotifyConfig.QUIET_START = 22 -- 22:00-08:00 ไม่ส่ง เลื่อนไป 08:00
NotifyConfig.QUIET_END = 8
NotifyConfig.HOLD_FOR_BETTER = 6 * 3600 -- เรื่องรอง รอเรื่องสำคัญกว่าที่จะมาใน 6 ชม. (วันละครั้ง ให้ได้เรื่องที่ดีกว่า)
NotifyConfig.STALE_HOURS = 48 -- เรื่องที่เลยเวลามาเกินนี้ ทิ้ง

NotifyConfig.FORECAST_HOURS = 48 -- คาดล่วงหน้าไม่เกิน 48 ชม.
NotifyConfig.FORECAST_STEP = 600 -- ทีละ 10 นาที
NotifyConfig.DIRT_FULL_AT = 99 -- % ความสกปรกที่นับว่า "เต็ม"

NotifyConfig.QUEUE_NAME = "NotifyQueue_v1" -- MemoryStore SortedMap (คีย์ = UserId)
NotifyConfig.QUEUE_EXPIRE = 4 * 86400
NotifyConfig.POLL_SECONDS = 60
NotifyConfig.LAUNCH_DATA = "coop" -- เข้าเกมจากแจ้งเตือน = บอกทางไปเล้าไก่

return NotifyConfig
