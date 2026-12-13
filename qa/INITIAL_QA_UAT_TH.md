# Arcsen — RC.1.2.3 Initial Native QA (Android)
Feature Freeze; ทดสอบใน Roblox experience ส่วนตัวที่ได้รับอนุญาตเท่านั้น

## การติดตั้ง
- ใช้ไฟล์ `Arcsen_QA.lua` เป็น Source ของ **LocalScript** (ไม่ใช่ ModuleScript และไม่ต้อง require()) ใน ExperienceSettings ScreenGui ที่ host ผู้ดูแลจัดเตรียมไว้
- ให้ผู้ดูแล environment ที่ได้รับอนุญาตติดตั้ง Source ในเครื่องมือแก้ไข Roblox ที่รองรับ แล้วเปิด private test experience บน Android; GitHub Raw เป็นที่เก็บ Source ไม่ใช่กลไกเรียกใช้โค้ดภายในเกม
- ต้องใช้ server-side QA allowlist ที่มีอยู่เดิมเพื่อยืนยัน UserId ของผู้ทดสอบและส่งสถานะ `ArcsenPrivateQAAuthorized` ให้ Player จริง ห้ามให้ LocalScript ตั้งสถานะอนุญาตเอง ไม่ต้องเชื่อม ESLogin
- Host ที่ได้รับอนุญาตต้องจัดวาง GUI ไว้ใต้ PlayerGui ของผู้ทดสอบโดยมีโครงสร้าง:

```text
PlayerGui
  ExperienceSettings (ScreenGui)
    Arcsen_QA (LocalScript)
    QAStatus (TextLabel, optional)
    Menu (Frame)
      ChatGPT (empty Frame)
      TopBar (Frame)
        Holder (Frame)
          z8_ChatGPT (ImageButton or TextButton)
```

Existing authorized host supplies attributes NativeArcsenHost=true, PrivateQAApproved=true and ProviderMode=Fixture. The existing server authorization and revocation system remains authoritative; attributes are UI observations, not server authentication. Do not change a denied identity to approved on the client. A production host or executor is not a supported QA environment. If the Android editor cannot install a LocalScript in an owned experience, the missing prerequisite is an authorized Roblox experience authoring host that can install the provided LocalScript and retain the server's tester configuration.

## UAT (Vivo Y28)
1. เริ่ม test experience: QA_READY; Local Fixture; ไม่มี network
2. กด TopBar เปิด: หน้าต่าง 80% × 80%, History, Welcome และ Composer ตรงกับ RC.1.2.3
3. ปิดและเปิดอีกครั้ง: หน้าต่างเดิม ไม่มี Instance ซ้ำ
4. พิมพ์ QA:ping แล้วกด ✓: แสดงข้อความผู้ใช้ และ [Local Fixture] PONG
5. พิมพ์ภาษาไทยหลายบรรทัด: ไม่สูญหาย; ขนาด Composer ปรับตามข้อความ
6. พิมพ์ Draft แล้วสลับประวัติ: Draft ของแต่ละ Chat ไม่ปะปน
7. Settings: เปิด/ปิดหมวดหมู่และค้นหาหมวดหมู่; รายการที่ยังไม่เชื่อมต่อจะแสดงสถานะชัดเจน
8. Chat Settings: เปิด Allow User message use RichText; เปิด My Input, ทดลองเลือกข้อความและ Bold/Italic/Underline/Heading; ตรวจ Preview
9. ทดสอบ UIScale 0.5 และ 1.0 ผ่าน host: My Input ต้องอยู่เหนือ Composer; ตรวจเมื่อคีย์บอร์ดเปิด/ปิด
10. Copy/Paste: ใช้การเลือกข้อความและการทำงานของระบบปฏิบัติการที่รองรับเท่านั้น; ไม่มี clipboard adapter ภายในแอป
11. ปิด/เปิดซ้ำ และสิ้นสุด session ผ่าน host: ไม่มี GUI ค้าง
12. ให้ผู้ดูแลทดสอบเพิกถอนสิทธิ์ผ่าน server ใน test session: QA จะหยุดและคืน frame ให้ host

บันทึก PASS/FAIL/PENDING พร้อมภาพถ้ามี ห้ามนับว่า Android PASS จนกว่าจะทดสอบบนเครื่องจริง
