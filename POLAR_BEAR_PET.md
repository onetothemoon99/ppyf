# 🐻‍❄️ หมีขั้วโลก (PolarBear) — สัตว์ลับ ช่วยปลูก

แทนเสือดาวหิมะ (ผู้ใช้สั่ง 2026-11-28) · แผนเดิม: `SNOW_LEOPARD_PET.md` (ประวัติ)

สถานะ: **Studio เท่านั้น ยังไม่ได้ Publish** · DevOnly = true · สวิตช์ `SeasonConfig.PolarBearGacha2026` Enabled = false

## ตัวสัตว์
- ระดับลับ, ความสามารถ Planter, โชค x30, แปลงที่ปลูกโตเร็วขึ้น 10% (`PlantGrowBoost = 0.1`)
- อีเวนต์ `PolarBear_2026_12` (1–15 ธ.ค.): ตัวหน้าตู้ ⭐ ได้ลับแล้วเป็นหมี 75% / จิงโจ้ 25%, การันตีลับ = หมี · หลังจบอยู่ในตู้ถาวร 50/50 (`AlwaysInGacha`)
- แอดมิน: `/give <ชื่อ> polarbear`

## โมเดล (v11 ออกแบบใหม่ 2026-11-30)
- สคริปต์: `art/polar_bear_pet/build_polar_bear.py` (v11 = หมีกลมป้อมแบบโมจิ ผ้าพันคอแดงขาว) · รูปตัวอย่าง `art/polar_bear_pet/v11/` · สคริปต์รุ่นก่อนใน `v9/` `v10/`
- ไม่ถือบัวรดน้ำ ไม่ใส่เอี้ยม ไม่มีปุยบนหัว/แก้ม ไม่มีแก้มนูน (ผู้ใช้สั่ง) · มือซ้ายกำผลผลิต (`HoldL`, `HoldCropSize` 0.3, `HoldCropCenter`)
- 11 ชิ้น (กลุ่ม 642396060): id อยู่ใน `art/polar_bear_pet/v11/asset_ids.txt` · id ของ v4–v9 เลิกใช้
- `ServerStorage.PetTemplates.PolarBear`: Blender ×1.083 แล้ว ScaleTo 1.2 (= ×1.3, สูง ~2.84), หันหน้า -Z, HRP ที่จุดกำเนิด, ฝ่าเท้า -1.206 · แปลงพิกัด: Roblox = (bx·1.3, (bz−0.903)·1.3, −by·1.3) · Motor6D 12 ตัว (รวม Left/Right Elbow, Left/Right Knee) กรอบหมุน 180°
- Attribute: `ArmsStill`, `SowGesture = "Basket"`, `BasketCrop = "BasketTop"`, `AnimGait = "Walk"`, `PolarBearFx`

## ท่า / เอฟเฟกต์
- ตะกร้า: โชว์พืชของเมล็ดช่อง 1 (Planter `fillBasket`, Attribute `BasketCrop = "BasketTop"`), ในโมเดลไม่มีผักติดแล้ว (v7)
- เดิน (`AnimGait = "Walk"`): ก้าวขาสลับ งอเข่าขาที่ยกไปหน้า ตัวลด/โยกตามขาที่ลงน้ำหนัก หัวพยัก หางกระดิก แขนนิ่ง (`PetAnimator`)
- ปลูก = หว่านเมล็ดด้วยมือ (`SowGesture = "Basket"`, 2026-11-29, ผู้ใช้ทดสอบใน Play แล้วผ่าน): ช่วงหยิบ มือขวาลงตะกร้า กำเมล็ด ยกง้าง · ช่วงปลูก เหวี่ยงแขนปล่อยเมล็ด 6 เม็ดลอยโค้งไปตกที่ `SowSpot` (Planter) · มือซ้ายถือผลผลิตล่าสุด (ขึ้นทันทีตอนปลูก) · `PetAnimator` + `PolarBearFx`
- `StarterPlayerScripts.PolarBearFx`: หิมะ/ดาวรอบตัว, รอยเท้าน้ำแข็งตอนปลูก, ละอองม่วง + โน้ตจากอุ้งมือขวา

## ทดสอบแล้ว (2026-11-28, Play ไม่กดในเกม ไม่แตะข้อมูลบัญชี)
- เรตตู้: หมี ⭐ Share 0.75 / จิงโจ้ 0.25, ลับ 0.2% / 0.5%
- ตัวทดสอบในโลก: หิมะ ✅ รอยเท้า ✅ ท่าหยิบ: อุ้งมือถึงตะกร้า 0.02 ✅ อุ้งมือสองข้างห่าง 0.27 ✅ กลับท่าเดิม ✅

## ยังไม่ได้ทดสอบ
- ปลูกจริงผ่านระบบสัตว์ (ต้อง /give เข้าบัญชีแล้วใช้เมล็ดจริง), เวลาโต 10%, การสุ่มจริง

## ปล่อยจริง
1. ลบบรรทัด `DevOnly = true` ใน `PetDefinitions.PolarBear`
2. `SeasonConfig.PolarBearGacha2026.Enabled = true`
3. ผู้ใช้ Publish
