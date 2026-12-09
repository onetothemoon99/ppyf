-- BACKUP of game.ReplicatedStorage.PlaytimeConfig (ModuleScript) before pausing playtime rewards while AFK, 2026-12-09
-- Restore: paste everything below these 2 header lines into the script's Source
-- PlaytimeConfig: ตั๋วฟรีจากเวลาออนไลน์ (ใช้ทั้งเซิร์ฟเวอร์และหน้าจอ)
--   อยู่ในเกมครบ TICKET_MINUTES นาที = ตั๋วธรรมดา 1 ใบ (นับทุกนาทีที่ออนไลน์ เกมเราตั้งใจให้เปิดทิ้งไว้ AFK ได้)
--   ได้สูงสุดวันละ DAILY_TICKET_CAP ใบ รีเซ็ตเที่ยงคืนเวลาไทย เวลาที่สะสมไว้จำข้ามรอบ (หลุดแล้วเข้าใหม่นับต่อ)
--   ของรายวันระหว่างทาง (Milestones): ออนไลน์วันนั้นครบกี่นาที ได้เหรียญ (ได้วันละครั้ง)

local PlaytimeConfig = {}

PlaytimeConfig.TICKET_MINUTES = 60
PlaytimeConfig.DAILY_TICKET_CAP = 5
PlaytimeConfig.TICKET_TYPE = "Normal"
PlaytimeConfig.UTC_OFFSET_HOURS = 7 -- เวลาไทย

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
