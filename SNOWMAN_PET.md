# ⛄ ตุ๊กตาหิมะน้อย (Snowman) — สัตว์ลับ อีเวนต์คริสต์มาส

สถานะ: **อัปโหลดแล้ว v11** (2026-12-12) โมเดล 7 + ภาพ 11 (กลุ่ม 642396060, Approved) · id ใน `art/snowman_pet/v11/asset_ids.txt` · ประกอบต้นแบบ `ServerStorage.PetTemplates.Snowman` แล้ว (Studio เท่านั้น ยังไม่ Publish) · ใส่ค่าสัตว์ + ความสามารถแล้ว (DevOnly) · มี SnowmanFx แล้ว
รูปตัวอย่าง: ผู้ใช้ส่งในแชต 2026-12-12 (ตุ๊กตาหิมะถือบัวรดน้ำ สะพายถุงซองเมล็ด) → เก็บเป็น `art/snowman_pet/ref_concept.webp`

## ค่าตัวสัตว์
- Id `Snowman` · ระดับลับ · นำโชค x30 (เท่าลับตัวอื่น) · หิวช้าลงแบบลับ
- `DevOnly = true` จนกว่าจะปล่อย · `/give <ชื่อ> snowman`
- แลกด้วยเศษไม่ได้ (กฎลับ) · ซ้ำ = 60 เศษ · อัปเลเวลด้วยเศษ 500

## ความสามารถ: ช่วยเก็บเกี่ยว (ผู้ใช้เปลี่ยน 2026-12-12, เดิมเลือกช่วยปลูก)
- `Abilities = { "Harvester" }` ใช้ของเดิม ไม่เขียนความสามารถใหม่ · ไม่ซ้ำหมีขั้วโลก (ช่วยปลูก)
- เดินไปต้นที่สุก → ดึงผลด้วยมือกลม → ผลลอยเข้าถุงสะพาย
- โบนัส (ยืนยัน 2026-12-12): **ถุงหิมะ** 20% ต้นที่ตุ๊กตาหิมะเก็บได้ผลผลิต +1 (มากกว่าแฮมสเตอร์ตำนาน 15%)
  - ใช้ `HarvestBonusChance = 0.20` ที่มีแล้วจากแฮมสเตอร์ (สุ่มฝั่งเซิร์ฟ) · เฉพาะต้นที่ตุ๊กตาหิมะเก็บเอง
  - ติดโบนัส: เกล็ดหิมะทองกระจาย + ป้าย +1
- ถุงโชว์ผลผลิตล่าสุดที่เก็บ (แทนซองเมล็ด) · ถุงพองขึ้นทีละนิด ครบ 3 ครั้งสะบัดตัว ถุงยุบ (แบบแก้มแฮมสเตอร์)
- บัวรดน้ำ = ของถือประดับ (ภาพอย่างเดียว) · เก็บเสร็จเทน้ำลงดิน 1 ครั้งให้ดูน่ารัก

## หน้าตา (ตามรูป)
- ตัวกลม 2 ลูก ขาวนุ่ม แก้มชมพู ตาโตลืมทั้งสองข้าง (ผู้ใช้ 2026-12-12 ไม่ขยิบ) จมูกแครอท
- หมวกไหมพรมแดง ขอบขนขาว ลายเกล็ดหิมะ ปอมปอมใหญ่
- ผ้าพันคอลายแดงเขียว · กระดุมน้ำตาล 2 เม็ด
- มือกลมขาว · ขาสั้นกลม
- บัวรดน้ำฟ้าลายเกล็ดหิมะ (มือขวา) · ถุงหนังสะพาย (โชว์ผลผลิตที่เก็บ แทนซองเมล็ดในรูป)

## ท่า
- เดิน: เตาะแตะ ตัวโยกซ้ายขวา ปอมปอมเด้ง
- ทำงาน: ก้มดึงผล → ผลลอยเข้าถุง → เอียงบัวเทน้ำ
- ยืนเฉย: โยกหัว

## เอฟเฟกต์ (ฝั่งผู้เล่น ไม่ใช้ Highlight)
- เกล็ดหิมะลอยรอบตัวเบาๆ
- หยดน้ำจากบัว · ติดโบนัส = เกล็ดหิมะทอง + ป้าย +1
- ขอบระดับลับในการ์ดเหมือนเดิม

## อีเวนต์ตู้
- `Snowman_2026_12` · 16–31 ธ.ค. 2026 (ยืนยัน, หลังหมีขั้วโลก) · สวิตช์ `SeasonConfig.SnowmanGacha2026`
- ไม่ใส่ `Featured` (แบบหมีขั้วโลก) → ลับแบ่งเท่ากันกับตัวที่อยู่ในตู้
- หลังจบอีเวนต์: `AlwaysInGacha = true` อยู่ในตู้ตลอด (ยืนยัน)
- ⚠️ เกมเก่าโดนล็อก เกมใหม่ยังไม่ publish → ปล่อยได้เมื่อเกมใหม่เปิด (`MIGRATION_10781483581.md`)

## โมเดล (v11, 2026-12-12)
- สคริปต์ `art/snowman_pet/build_snowman.py` → `art/snowman_pet/v11/` (GLB 7 ชิ้น ~29k tris, สูง ~2.7)
- ชิ้น: Body (ตัว ผ้าพันคอ กระดุม ถุง+สาย), Head (หัว หน้า หมวก), Pom, ArmL, ArmR (+บัวรดน้ำ), LegL, LegR
- ตาลืมทั้งสองข้าง ไม่มีท่าขยิบ (ผู้ใช้สั่ง v5)
- จุดหมุน (PIVOT) พิมพ์ตอนรันสคริปต์: Neck, Pom, ShoulderL/R, HipL/R, HandL/R, Spout, BagCrop (ผลผลิตในถุง)
- ขอบหมวก + ปอมปอม = ผิวเรียบ + ภาพผิวขนฟู (v6 ผู้ใช้ขอ): `v11/tex/FluffColor.png` + `FluffNormal.png` (512, ต่อกันไร้รอย, สร้างใน Blender ด้วย numpy)
  - มี UV เฉพาะชิ้น `__Fluff` (ขอบหมวก ซ้ำ 14×2, ปอมปอม 5×3)
  - ใน Studio: ใส่ `SurfaceAppearance` (ColorMap + NormalMap) ที่ MeshPart `SnowmanHead__Fluff` และ `SnowmanPom__Fluff` · ต้องอัปโหลดภาพ 2 ภาพ
- หมวกสีแดง = ภาพผิวไหมพรมถักฟู (v7 ผู้ใช้ขอ): `v11/tex/HatKnitColor.png` + `HatKnitNormal.png` · UV ชิ้น `SnowmanHead__Hat` ซ้ำ 7×2 (28 คอลัมน์ = 1 ต่อร่องถัก) · ใน Studio ใส่ `SurfaceAppearance` ที่ `SnowmanHead__Hat` ด้วย 
- v7: แก้ผ้าพันคอยับตรงกลางด้านหน้า (สาเหตุ: ทิศอ้างอิงของ tube พลิกที่ด้านหน้า)
- แก้ม = แผ่นบางโค้งตามหน้า + `v11/tex/BlushColor.png` ชมพูไล่จางโปร่งที่ขอบ (v8 ผู้ใช้ขอ ไม่มีขีด) · ใน Studio: `SurfaceAppearance` ที่ `SnowmanHead__Blush` + `AlphaMode = Transparency`
- ปอมปอมย้ายไปกลางยอดหมวก (v8) · PIVOT Pom = ยอดหมวก
- กระดุม = แผ่นไม้กลมแบน + `ButtonColor.png` + `ButtonNormal.png` (ขอบนูน รู 4 รู ลายไม้จาง, v9 ผู้ใช้ขอ) · UV ปูจากด้านหน้า · ย้ายลง (el −2 / −26) ไม่ให้สายกระเป๋าทับ · ใน Studio: `SurfaceAppearance` ที่ `SnowmanBody__Button`
- ผ้าพันคอ = ลายไหมพรมถักฟู (v10 ผู้ใช้ขอ): `ScarfRedKnitColor` / `ScarfGreenKnitColor` / `ScarfWhiteKnitColor` + `ScarfKnitNormal` (ใช้ร่วม) · UV ต่อเนื่องตามความยาวผ้า · รอบคอ = ร่องตั้ง ชายผ้า = ตัว V ชี้ลง · พู่ไม่มีลาย · ใน Studio: `SurfaceAppearance` ที่ `SnowmanBody__Scarf`, `__ScarfGreen`, `__ScarfWhite`
- v11 (ผู้ใช้ขอ): ผ้าพันคอไม่มีรอยต่อ — แต่ละรอบ/ชายผ้าคำนวณเป็นท่อเดียว (`striped_tube`) แล้วแบ่งช่องสีที่ใช้ขอบร่วมกัน ไม่มีฝาด้านใน + custom normals จากแกนท่อ (glTF ส่ง normal ไปด้วย)
- ภาพที่ต้องอัปโหลดรวม 11 ภาพ (`v11/tex/`)
- ภาพ: `v11/preview_{front,picture,side,back,face,buttons,scarf}.png` (เรนเดอร์ Cycles)

## ต้นแบบใน Studio (2026-12-12)
- `ServerStorage.PetTemplates.Snowman`: 28 MeshPart + HumanoidRootPart (1.2, โปร่งใส, ที่จุดกำเนิด) + Humanoid (โคลนจากหมีขั้วโลก) · ModelStreamingMode Atomic
- ขนาด Blender ×1.05 (สูง ~2.86) · หันหน้า -Z (`FacingOffset` = 0) · แปลงพิกัด: Roblox = (bx, bz, −by)·1.05 · เท้าที่ y 0
- ชิ้นหลัก: Torso, Head, Pom, LeftArm, RightArm (+บัว), LeftLeg, RightLeg · ชิ้นตกแต่ง WeldConstraint กับชิ้นหลักของมัน
- Motor6D 7 ตัว (กรอบหมุนตาม Torso 180° แบบหมี): RootJoint, Neck, Left/Right Shoulder, Left/Right Hip, Tail (Head→Pom ให้ปอมปอมโยก)
- Attachment: `BagTop` (Torso, ปากถุง), `CanSpout` (RightArm, ปากบัว), `AuraAttachment` (Torso)
- Attribute: `AnimGait = "Walk"`, `ArmsStill = true`
- SurfaceAppearance ใช้ภาพที่อัปโหลดเอง (asset_ids.txt) แทนภาพที่ตัวนำเข้าอัปโหลดให้อัตโนมัติ · แก้ม AlphaMode Transparency ที่เหลือ Overlay
- ดูภาพใน Studio แล้ว (ภาพผิวขึ้นครบ) · ลูกกลมเขียวที่เห็นตอนแรก = ตัวแสดง Attachment ของ Studio ไม่ใช่ชิ้นงาน

## ขั้นตอนสร้าง
1. ✓ ผู้ใช้ยืนยันค่าทั้งหมด 2026-12-12
2. ✓ (v11) Blender `art/snowman_pet/build_snowman.py` → ชิ้น: ตัวล่าง ตัวบน/หัว หมวก ปอมปอม ผ้าพันคอ แขน 2 ขา 2 บัว ถุง
3. ส่งภาพ preview ให้ผู้ใช้ดู → แก้จนพอใจ
4. ✓ อัปโหลดแล้ว + ✓ ประกอบ `ServerStorage.PetTemplates.Snowman` + Motor6D (2026-12-12)
5. ✓ (2026-12-12) `PetDefinitions.Snowman` (ไทย+อังกฤษ, `DevOnly`, ยังไม่มี Season) + `AdminGive` `snowman` · Harvester ตั้ง Attribute `SackPuff` = "เวลาเซิร์ฟเวอร์;1=ติดโบนัส" เมื่อโมเดลมี `SnowmanFx` (ตั้งไว้ที่ต้นแบบแล้ว)
6. ✓ (2026-12-12) `StarterPlayerScripts.SnowmanFx`: ถุง `SnowmanBody__Bag` พอง 3 ขั้น (1.12/1.24/1.38) ครบแล้วสั่น+ยุบ+พ่นหิมะ · หยดน้ำจาก `CanSpout` ทุกครั้งที่เก็บ · โบนัส = เกล็ดทองจาก `BagTop` + ป้าย "+1 ⛄" · หิมะโปรยรอบตัว (ใกล้กล้อง ≤80) · ทดสอบใน Play ด้วยตัวลอยฟ้า (ไม่คลิก) ขึ้นครบ ไม่มี error
7. ✓ ทดสอบใน Play: เอฟเฟกต์ (ตัวลอยฟ้า 2026-12-12) + ผู้ใช้ทดสอบเดินเอง เดินปกติ (2026-12-12)
8. ✓ (2026-12-12) สวิตช์ `SeasonConfig.SnowmanGacha2026` (Enabled = false, 16 ธ.ค. 00:00 – สิ้น 31 ธ.ค. เวลาไทย) + `GachaConfig.Events` `Snowman_2026_12` (SecretPets Snowman, ไม่มี Featured) + `PetDefinitions.Snowman` Season + AlwaysInGacha (ยังมี DevOnly) · ต่อไป: ผู้ใช้สั่งเปิด → Enabled = true + ลบ `DevOnly` → อัปเดต `PET_GACHA.md` → Publish (เกมใหม่)

สำรองก่อนแก้: สคริปต์ลง `backups/` · โมเดลให้ผู้ใช้ Save to File

## ตัดสินใจแล้ว (2026-12-12)
- ช่วยเก็บเกี่ยว + ถุงหิมะ 20% ได้ +1
- อีเวนต์ 16–31 ธ.ค. ไม่มีตัวหน้าตู้
- หลังอีเวนต์อยู่ในตู้ตลอด
