# รถเลื่อนซานต้า — เปลี่ยนกวาง (แผน 2026-12-01)

กวาง 2 ตัวหน้ารถเลื่อนยังเป็นแบบเก่า (ขายาวผอม หัวเล็ก เขากิ่งไม้ สีน้ำตาลเข้ม) → เปลี่ยนเป็นหน้าตาเดียวกับสัตว์ขี่ `RedNoseReindeer` v2 (ชิบิ หัวโต เขานุ่มครีม ตาโต ปากยิ้ม)

## ใช้ที่ไหนบ้าง (ใช้ mesh ชุดเดียวกัน asset 89393813930510)
- ของตกแต่งลาน: `ServerStorage.SeasonalProps.Christmas2026.SantaSleigh` + `ServerStorage.SeasonalDecor.Christmas2026.PlazaLandmark.SantaSleigh` (20,4,-214)
- ของตกแต่งตู้สุ่ม: `ServerStorage.MountFurniture.SantaSleighSeat` + `ReplicatedStorage.MountPreviewModels.SantaSleighSeat` (ย่อ 0.8)

## ขั้นตอน
1. Blender: ใน `art/christmas_sleigh/build_sleigh.py` เขียน `deer()` ใหม่ ยกรูปทรงจาก `reindeer()` v2 ใน `art/christmas_gacha/build_xmas_mounts.py`
   - เอาออก: อาน, ผ้าอาน (ไม่มีคนขี่)
   - คงไว้: ปลอกคอแดง + กระดิ่งทอง, สายรัดตัว, สายบังเหียนไปหัวรถ (ปรับจุดต่อตามคอใหม่)
   - ท่ายืนตรง หัวเอียงหาคนดูนิดหน่อย (`look`) เหมือนเดิม
   - สีตาม v2: Deer (204,138,86) · DeerDark (92,56,38) · Cream (250,236,214) · Antler (236,214,178) · Nose Neon · Pink · Eye · Tongue
2. เก็บของเดิม: `SantaSleigh_v1.glb` + `preview_*_v1.png`
3. เรนเดอร์ภาพมุม/ข้าง/หน้า → ให้ผู้ใช้ดู ปรับจนโอเค (เป้า ≤ 20k tris ต่อชิ้น)
4. อัปโหลด glb ใหม่ (กลุ่ม 642396060)
5. ก่อนแตะ Studio: ขอผู้ใช้ Save to File `backups/SantaSleigh_before_deerV2_20261201.rbxm` (4 ที่ข้างบน)
6. Studio: สลับ MeshId ทุกชิ้นใน 4 ที่ · ตั้งสีชิ้นใหม่ · จมูก Neon · เช็คขนาด/ตำแหน่ง Seat 2 ที่ + ตัวกันชนใสยังตรง (ตัวรถไม่เปลี่ยน กวางอาจสั้นลง)
7. ตู้สุ่ม: ดูภาพ preview `SantaSleighSeat` ในหน้าต่างตู้ (ภาพหน้าจอเท่านั้น ไม่กดสุ่ม/ซื้อ)
8. Play: ดูลาน + นั่ง 2 ที่ ลุกออกไม่ติด
9. CHANGELOG + อัปเดต `CHRISTMAS_DECOR2.md` / `CHRISTMAS_MOUNT_GACHA.md` · Publish ให้ผู้ใช้ทำ

## หมายเหตุ
- คนที่ได้ SantaSleighSeat จากตู้แล้ว เห็นแบบใหม่ทันทีหลัง Publish (แม่แบบเดียวกัน) ไม่ต้องย้ายข้อมูล
- ยังไม่ได้ถาม: แค่เปลี่ยนกวาง หรือแก้อย่างอื่นของรถด้วย

## สถานะ
- 2026-12-01 Blender v2 รอบแรก: `art/christmas_sleigh/build_sleigh.py` → `SantaSleigh.glb` ~38k tris (ชิ้นใหญ่สุด Deer 11k < 20k) · กวาง v2 ย่อ 0.8 ที่ x ±1.75, y -8 หันหาคนดู 6° · สายรัดตัวแดงเรียบ แทนอาน · กระดิ่งทอง 1 ลูกใต้คาง (ผู้ใช้ขอ) · สายบังเหียนวิ่งข้างตัวไปหัวรถ · v1 เก็บเป็น `SantaSleigh_v1.glb` + `preview_*_v1.png` + `build_sleigh_v1.py` · ผู้ใช้โอเค → อัปโหลดแล้ว asset 137635441735369 (Approved, กลุ่ม 642396060) · สลับเข้า Studio ทั้ง 4 ที่แล้ว (backup `backups/SantaSleigh_before_deerV2_20261201.rbxm`) · ผู้ใช้เทส Play เองแล้ว · ยังไม่ Publish
- ชิ้นสีใหม่ที่ Studio ต้องเพิ่ม: Eye · Shine · GoldDark · Tongue · RedDark · DeerBody (สีเดียวกับ Deer, ตัว+ขาเนียนชิ้นเดียว 13.9k) (สีเดิมเปลี่ยนค่า: Deer/DeerDark/Cream/Antler/Nose/Pink)
- 2026-12-01 รอบ 3 (ผู้ใช้: ขา/ตัวไม่เนียน + ref picture): ตัว+คอ+ขา 4 ข้างเป็น metaball ชิ้นเดียว `DeerBody` (เกลี่ยผิว) · กีบกลมมน · ปลอกคอบางลง · สายรัดแนบตัว · หางเล็กน้ำตาลปลายครีม แทนปอมขาว · ~45k tris · ภาพใกล้ `preview_deer.png`

## แผน 2: รถเลื่อนจากตู้ขยายตามตัวละคร (2026-12-01, แก้ใน Studio แล้ว — ทำใน FurnitureService อย่างเดียว ไม่แตะ MountConfig/MountService: ขี่อยู่ใช้ RiderScale บนโมเดลสัตว์ · ยังไม่เทส Play)
ปัญหา: ตัวละครตัวใหม่ตัวใหญ่ → นั่งล้นรถ `SantaSleighSeat` (ย่อ 0.8)

วิธีเดียวกับสัตว์ขี่ (`MountService.riderScale`): k = HipHeight / 2.0 (อวาตาร์เจ้าของเกม) clamp 0.8–1.5 · R6 = 1

1. Backup `FurnitureService` + `MountConfig` → `backups/*_before_furnScale_20261201.lua`
2. `MountConfig.Furniture.SantaSleighSeat` เพิ่ม `ScaleWithOwner = true` (เปิดทีละชิ้น ชิ้นอื่นไม่เปลี่ยน)
3. `FurnitureService.place()`: หลัง `template:Clone()` ก่อน `PivotTo`/ใส่ workspace → `model:ScaleTo(k)` ตามเจ้าของ (SeatGuard จำตำแหน่งหลังขยายแล้ว)
4. `findSpot()`: กล่องเช็คของขวางใช้ขนาด × k (ไม่งั้นรถใหญ่ทับผนังได้)
5. ความสูงสะโพก: ถ้ากำลังขี่สัตว์ HipHeight ถูกเปลี่ยน → ใช้ค่าตอนยืน (ให้ MountService ตั้ง Attribute `StandHip` ที่ player ตอนขึ้นขี่ / ล้างตอนลง)
6. ไม่ทำ: ขยายตอนคนอื่นมานั่ง (ที่นั่งคู่ ขยายตามเจ้าของคนเดียว) · เปลี่ยนชุดหลังวางแล้ว = ต้องวางใหม่ถึงจะขยาย
7. เทส Play: ตัวปกติ / ตัวใหญ่ วางรถ → นั่ง 2 ที่ ลุกออก ไม่จม ไม่ลอย (ภาพหน้าจอ ไม่กดซื้อ)
8. CHANGELOG · Publish ผู้ใช้ทำ
- 2026-12-01 v2b (asset 133880690497547) ลง Studio ทั้ง 4 ที่ + ที่นั่ง y 3 / z -0.55 + FurnitureService ขยายตามเจ้าของ → ผู้ใช้เทส Play ผ่าน · ยังไม่ Publish
