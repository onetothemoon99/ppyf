-- BACKUP 2026-12-11: ReplicatedStorage.PlaytimeConfig (ModuleScript), before TICKET_MINUTES 60 -> 30.
-- Restore: paste everything below this header into that ModuleScript's Source.
-- PlaytimeConfig: ตั๋วฟรีจากเวลาออนไลน์ (ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ)
--   อยู่ในเกมครบ TICKET_MINUTES นาที = ตั๋วธรรมดา 1 ใบ (นับเฉพาะเวลาที่ผู้เล่นยังขยับ/แตะเครื่อง: นิ่งเกิน AFK_IDLE_SECONDS = หยุดนับ, 2026-12-09)
--   ได้สูงสุดวันละ DAILY_TICKET_CAP ใบ รีเซ็ตเที่ยงคืนเวลาไทย เวลาที่สะสมไว้จำข้ามรอบ (หลุดแล้วเข้าใหม่นับต่อ)
--   ของรายวันระหว่างทาง (Milestones): ออนไลน์วันนั้นครบกี่นาที ได้เหรียญ (ได้วันละครั้ง)

local PlaytimeConfig = {}

PlaytimeConfig.TICKET_MINUTES = 60
PlaytimeConfig.DAILY_TICKET_CAP = 5
PlaytimeConfig.TICKET_TYPE = "Normal"
PlaytimeConfig.UTC_OFFSET_HOURS = 7 -- เวลาไทย
-- 2026-12-09 (กฎ Roblox: ไม่ให้รางวัลกับการเปิดทิ้งไว้เฉยๆ): นิ่งไม่แตะเครื่องเกินกี่วินาที = หยุดนับตั๋ว/เหรียญรายวัน/เวลาเล่นสะสม
--   เวลานิ่งมาจาก AfkIdleReporter (RemoteEvent ReportIdle ทุก 10 วิ) · ไม่ได้รายงานเกิน IDLE_REPORT_STALE วิ = ถือว่านิ่ง
PlaytimeConfig.AFK_IDLE_SECONDS = 300
PlaytimeConfig.IDLE_REPORT_STALE = 40

PlaytimeConfig.Milestones = {
	{ Minutes = 10, Coins = 1000 },
	{ Minutes = 30, Coins = 3000 },
}

-- เลขวัน (เปลี่ยนตอนเที่ยงคืนเวลาไทย)
function PlaytimeConfig.DayNumber(t)
	return math.floor(((t or os.time()) + PlaytimeConfig.UTC_OFFSET_HOURS * 3600) / 86400)
end

-- อีกกี่วินาทีถึงเที่ยงคืนเวลาไทย
function PlaytimeConfig.SecondsUntilReset(t)
	local local_ = (t or os.time()) + PlaytimeConfig.UTC_OFFSET_HOURS * 3600
	return 86400 - (local_ % 86400)
end

return PlaytimeConfig
