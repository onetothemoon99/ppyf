# 🎄 ตู้สุ่มสัตว์ขี่คริสต์มาส (2026-11-30)

- ผู้ใช้เลือกชุด 9 ชิ้น ("เอาตามนี้" 2026-11-30)
- ใช้ตู้สัตว์ขี่เดิม (100,000 เหรียญ) · สวิตช์ `SeasonConfig.ChristmasGacha2026` **ปิดอยู่** · ช่วง 1 ธ.ค. 2026 – 3 ม.ค. 2027
- ทุกชิ้น Weight = SeasonRate หักจากเหรียญ 10,000 (≈ 62% → ≈ 56%) ชิ้นเดิมคง % เดิม (เช็กแล้ว รวม 100%)
- 2026-11-30 ผู้ใช้สั่ง "ของตกแต่งสัตว์ยังไม่ต้องทำ" → ของแต่งสัตว์ขี่ 3 ชิ้น (+ หมวกสโนว์แมน 2026-12-01 = 4 ชิ้น) ย้ายไปสวิตช์แยก `SeasonConfig.ChristmasAcc2026` (ปิด) ไม่เข้าตู้พร้อมชุดนี้ (โมเดลทำไว้แล้ว) → 2026-12-01 ผู้ใช้ตั้งเข้าตู้ 15 ธ.ค. 00:00 เวลาไทย (ตำแหน่งบนสัตว์ทุกตัวปรับแล้ว)
- หมดเทศกาล = ออกจากตู้ คนที่ได้แล้วใช้ได้ตลอด
- ลองใน Studio: `DevForceSeason` ใส่ `ChristmasGacha2026`

## รายการ

| กลุ่ม | ระดับ | id | ชิ้น | % | สถานะ |
|---|---|---|---|---|---|
| สัตว์ขี่ | หายาก | `RollingSnowman` | ⛄ สโนว์แมนกลิ้ง ×1.15 รอยหิมะ (Perk `SnowTrail`) | 1.134 | ✅ แม่แบบ + preview · ขี่ได้ใน Play (คีย์ปลอม) · เอฟเฟกต์ปุยหิมะ + เกล็ดหิมะ + โยกกลิ้ง · หมวกแยกเป็น `DefaultHat` (ซ่อนเมื่อใส่ของแต่ง) + AccessoryScale 1.5 (2026-12-01) |
| สัตว์ขี่ | มหากาพย์ | `PenguinSled` | 🐧 เพนกวินลากเลื่อน ×1.6 ไถลต่อ (Perk `IceSlide`) | 0.486 | ✅ แม่แบบ + preview · ขี่ได้ใน Play · ประกายน้ำแข็ง + เดินเตาะแตะ · ไถลต่อ: แก้เป็น LinearVelocity แล้ว **ยังไม่ได้ทดสอบ** |
| สัตว์ขี่ | ลับ | `RedNoseReindeer` | 🦌 กวางเรนเดียร์จมูกแดง ×1.7 บินได้ (Perk `SleighBells`, Fly) | 0.162 | ✅ แม่แบบ + preview · ขี่ได้ใน Play · จมูก Neon + แสงแดง + ดาวทอง + ริบบิ้นแสง · บินใช้ Fly เดิม (ยังไม่ได้ลองบิน) · เสียงกระดิ่ง: ขึ้นขี่ 9114826043 + เดิน/บินวน 9114826038 (Pro Sound Effects) ยังไม่ได้ฟังใน Play |
| ของแต่ง | หายาก | `SantaHat` | 🎅 หมวกซานต้า (Hat) | 1.6 | ⏰ เข้าตู้ 15 ธ.ค. (ChristmasAcc2026 เปิด, StartUtc 15 ธ.ค. 2026-12-01) · แม่แบบ + preview แล้ว |
| ของแต่ง | มหากาพย์ | `ReindeerAntlers` | 🦌 เขากวาง + กระดิ่ง | 0.7 | ⏰ เข้าตู้ 15 ธ.ค. (ChristmasAcc2026 เปิด, StartUtc 15 ธ.ค. 2026-12-01) · แม่แบบ + preview แล้ว |
| ของแต่ง | ลับ | `TreeTopStar` | ⭐ ดาวยอดต้นลอยเรืองแสง (Float) | 0.2 | ⏰ เข้าตู้ 15 ธ.ค. (ChristmasAcc2026 เปิด, StartUtc 15 ธ.ค. 2026-12-01) · แม่แบบ + preview แล้ว |
| ของแต่ง | หายาก | `SnowmanTopHat` | ⛄ หมวกสโนว์แมน (Hat) จากหมวกเดิมของสโนว์แมน | 1.6 | ⏰ เข้าตู้ 15 ธ.ค. (ChristmasAcc2026 เปิด, StartUtc 15 ธ.ค. 2026-12-01) · แม่แบบ + preview แล้ว 2026-12-01 · ดูภาพ Edit บน 5 ตัวแล้ว |
| ของตกแต่ง | ธรรมดา | `GiftBoxSeat` | 🎁 กล่องของขวัญนั่งได้ 1 ที่ (Release+Season) | 3.6 | ✅ แม่แบบ + preview ใน Studio (1 ที่นั่งบนฝา) |
| ของตกแต่ง | มหากาพย์ | `CocoaFireplace` | ☕ เตาผิงโกโก้ร้อน 4 ที่ | 0.63 | ✅ แม่แบบ + preview ใน Studio (4 ที่นั่งหันเข้าเตา ไฟ Neon + PointLight) |
| ของตกแต่ง | ลับ | `SantaSleighSeat` | 🛷 รถเลื่อนซานต้า 2 ที่ · นั่งอยู่ได้โชค +20% (SeatLuck 1.2 เหมือนศาลา) | 0.2 | ✅ แม่แบบ + preview ใน Studio |

## ที่อยู่

- Asset (กลุ่ม 642396060, Approved): GiftBoxSeat 84847036955725 · CocoaFireplace 132304662217965 · SantaHat 135810485516966 · ReindeerAntlers 138985602149062 · TreeTopStar 80646886944273
- นำเข้า: ชิ้นหมุนมา -38.8° → หมุนกลับ + 180° ×2 (หน้า -Z หันเข้าผู้เล่น) ขนาด 1:1 ลงสีตามท้ายชื่อ

- โมเดล: `art/christmas_gacha/build_xmas_gacha_items.py` → GLB + `preview_*.png`
- สัตว์ขี่: `art/christmas_gacha/build_xmas_mounts.py` → RollingSnowman / PenguinSled / RedNoseReindeer .glb + `preview_<id>_front/side/rider.png` · แบบเดียวกับตัวอื่น: MountRoot + Body ชิ้นเดียว (ชิ้นสีอื่น FollowBody) ไม่มีขาแยก · หัวหันไป Blender -Y = Roblox -Z · ตัวเลข Blender (x,y,z) → Roblox (-x, z, y) (เช็คกับ v2 แล้ว: ชิ้นเข้ามาไม่หมุน วางที่ (-x, z+พื้น, y) ได้เลย)
- รถเลื่อน: ใช้โมเดลของตกแต่ง `ServerStorage.SeasonalProps.Christmas2026.SantaSleigh` ย่อ 0.8 → `ServerStorage.MountFurniture.SantaSleighSeat` + `ReplicatedStorage.MountPreviewModels.SantaSleighSeat`

## ขั้นต่อไป

1. ✅ อัปโหลด + แม่แบบ 5 ชิ้น (ยังไม่ได้ดูภาพใน Studio เพราะ screen_capture ใช้ไม่ได้)
2. ✅ สัตว์ขี่ 3 ตัว: อัปโหลด (RollingSnowman 119132689038015 → v2 ตามรูปผู้ใช้ 99920855163845 เมื่อ 2026-12-01, v1 เก็บเป็น `*_v1` · PenguinSled 95312644514698 · RedNoseReindeer 117525599405465 → v2 ตามรูปผู้ใช้ 77288985636070 เมื่อ 2026-12-01) + แม่แบบ `ServerStorage.MountTemplates.<id>` + `MountPreviewModels` (MountRoot + Body + ชิ้นสี FollowBody, SeatHeight/HeadPoint ตั้งแล้ว)
3. ✅ Perk: MountService.addEffects (เอฟเฟกต์ 3 ตัว) · MountFx.offsetFor (SnowTrail โยกกลิ้ง, IceSlide เตาะแตะ) · MountClient (IceSlide ไถลต่อด้วย LinearVelocity ตอนปล่อยปุ่ม) — ทดสอบไถลไม่ทันเพราะ Play ค้าง
4. เอฟเฟกต์: ไฟเตาผิง/ดาว/จมูกกวาง ใช้ Neon + particle (ห้าม Highlight)
5. ทดสอบ Play (ห้ามกดสุ่มจริง) → เปิดสวิตช์ → Publish
