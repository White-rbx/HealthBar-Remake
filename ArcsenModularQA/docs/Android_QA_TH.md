# Arcsen Modular QA — วิธีทดสอบบน Android
Feature Freeze • Clean QA · M9 • ไม่ใช่ Milestone 10

ใช้ RustStudio บน Vivo Y28 เฉพาะ private QA experience ที่คุณมีสิทธิ์แก้ไขและทดสอบ (โครงสร้าง RBXMX เดิมที่เจ้าของเคยรายงานว่าทำงานได้) ไม่ต้องติดตั้ง ModuleScript 65 ไฟล์ ไม่ใช้ executor หรือ remote loader

1. หยุด Play session เดิมและสำรอง place/model ก่อน
2. Import **Arcsen_Private_QA_Single_File_Host.rbxmx** ลง StarterGui ใน QA experience เดิม ตรวจว่า ScreenGui ชื่อ ArcsenPrivateQA อยู่ใน StarterGui ไม่ซ้อนอยู่ใน Frame
3. ใน ScreenGui ตั้ง Attribute ชนิด Boolean: PrivateQAApproved = true, RunSmokeFirst = false, PrivateQALiveApproved = false; ProviderMode เป็น String: Fixture (หรือไม่ตั้ง). 
4. LocalScript ชื่อ Arcsen_Private_QA ภายใน ScreenGui: ตั้ง Disabled = false หลังตรวจ attributes แล้ว. ไม่ต้อง require() หรือใช้ Server Script.
5. กด Play / Open Arcsen QA. สถานะควรแสดง LOCAL TEST FIXTURE • No live integrations.
6. ส่งคำสั่งทดสอบ synthetic: fixture plain, fixture visual, fixture charts, fixture recovery, fixture education, Recall our solar garden.
7. Memory Review ต้องแสดงข้อความและแหล่งที่มา ให้เลือก omit/approve เอง; ตรวจ draft, cancel/retry, การสลับแชท, ภาษาไทย, multiline, keyboard, Mascot/Pet และ header gradient 45°. ตรวจ Alt Idle 10% ต่อ eligible check ไม่ใช่ทุกเฟรม. Clipboard อาจไม่รองรับตาม host.
8. หาก import, attributes หรือ LocalScript ไม่รองรับ ให้หยุด ณ จุดนั้นและใช้ private experience จาก host ที่รองรับ Roblox Studio APIs; ไม่ใช้วิธี inject. ไม่ต้องเปิด Live หรือแชร์ API key/ข้อมูลส่วนตัว.
9. บันทึก PASS/FAIL/PENDING พร้อมภาพที่ไม่มีข้อมูลส่วนตัวและ diagnostic code. ผล 10/10 เดิมเป็น owner-reported ของรุ่นก่อน รุ่น modular ยังไม่ได้ทดสอบบน Android.

Rollback: หยุด Play, ลบ/ย้ายโมเดล QA รุ่นนี้ออกจาก private QA place และ import RBXMX จาก Arcsen_Modular_Rollback.zip. ตรวจ SHA256.txt; ไฟล์เดิมตรงกับ prior live-integration QA ทุก byte. ตั้ง Fixture attributes ตามขั้นตอนเดิม.
