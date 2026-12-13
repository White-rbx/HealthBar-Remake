# Arcsen — Integrated QA (Android)
**Feature Freeze • Clean QA · M9 • Local Fixture เท่านั้น**

## วิธีหลัก: QA ใน Settings โดยไม่ต้อง import RBXMX ซ้ำ
ต้องมี private Roblox test experience ที่คุณมีสิทธิ์แก้ไขและมี native host ของ Arcsen เดิมอยู่แล้ว โดย host ต้องส่ง OriginalRoot, Settings scroller และ Frame สำหรับ QA แยกต่างหากตามคู่มือ INTEGRATED_QA_HOST.md. ตัวไฟล์ legacy ใน loadstring branch ไม่ได้เป็น native host ที่รองรับโดยอัตโนมัติ และไม่ได้ถูกแก้ใน commit นี้

ติดตั้งครั้งแรก (ต้องทำใน environment ที่รองรับ ServerScriptService, ModuleScript และ LocalScript อย่างถูกต้อง):
1. ให้ผู้ดูแล private experience ติดตั้ง server-only PrivateQAIdentity.lua และ bootstrap example ตามคู่มือ host. สร้าง PrivateQAConfig แยกใน ServerScriptService แล้วใส่ UserId ที่เจ้าของอนุมัติเป็น numeric key, ค่า true. ไฟล์ตัวอย่างสาธารณะว่าง (deny all). ห้ามเผยแพร่ค่าจริงหรือเก็บใน client.
2. ใส่ source ของ Arcsen_QA.lua ที่ตรวจ SHA-256 และ pin commit แล้วลง **ModuleScript เดียว** ชื่อ Arcsen_QA. Host เรียก require(instance) จาก LocalScript ของ experience ที่คุณเป็นเจ้าของ ไม่ใช่ run จาก Raw URL.
3. ตั้ง ReviewedSourceCommit ใน host เป็น full SHA ที่ส่งมอบ. กำหนด QA ScreenGui: PrivateQAApproved=true (Boolean), ProviderMode=Fixture (String หรือไม่ตั้ง). QA Frame ต้องว่าง และไม่อยู่ภายใน OriginalRoot.
4. เปิด original Arcsen → Settings → QA (ไอคอน Bug สี Cyan). ถ้าไม่ขึ้น ให้ตรวจว่า server อนุมัติ account จริงและ host references ถูกต้อง; unknown/false ซ่อนหมวด QA.
5. กด Enable QA Mode (ค่าเริ่มต้น Off) → Open Arcsen QA.
6. ทดสอบ feature ด้านล่าง. กด Close หรือ QA Settings → Return to Original Arcsen; original draft, navigation และ conversation ไม่ถูกเปลี่ยน.
7. Reset QA Session ต้องกด Confirm reset (QA only) อีกครั้ง; Cancel reset จะไม่ลบข้อมูล. Disable ปิด QA และ TopBar QA จะเปิดซ้ำไม่ได้จน Enable ใหม่.
8. เมื่อ logout/endSession หรือ server ถอนสิทธิ์ QA จะถูก teardown และคืน original UI.

การอัปเดตครั้งถัดไป: endSession → แทนที่ source ใน ModuleScript เดียว → เปลี่ยน ReviewedSourceCommit → เริ่ม private Play ใหม่. ไม่ต้อง import 65 ModuleScripts หรือ RBXMX ทุกครั้ง. Raw GitHub เป็นแหล่ง source เท่านั้น.

ถ้า RustStudio บน Vivo Y28 ไม่รองรับ server Script, attribute replication หรือ ModuleScript require ใน private experience จริง จะยังทดสอบ integrated authorization ไม่ได้. ใช้ native Roblox test experience ที่ผู้ดูแลมีเครื่อง/host ที่รองรับเพื่อ setup ครั้งเดียว แล้วเข้า play จาก Roblox Android; ไม่ใช้ executor หรือ injection. หรือใช้ optional RBXMX สำหรับ fixture-only isolated tests (native host structure เดิม) แต่ไม่ใช่หลักฐาน integrated identity.

## รายการทดสอบ (ผลใหม่ทั้งหมด PENDING)
- [ ] Authorized account → QA visible; unauthorized/unknown → hidden.
- [ ] QA Mode Off; enable/open; open ซ้ำไม่สร้าง GUI ซ้ำ.
- [ ] Close/Return → original chat, navigation, draft เดิม; reopen → QA draft เดิม.
- [ ] Disable → TopBar เปิด QA ไม่ได้; Enable ใหม่ → reuse.
- [ ] Reset ขอ confirm; cancel ไม่เปลี่ยน; confirm ลบเฉพาะ QA.
- [ ] Server revoke → QA หาย, original กลับมา; grant ใหม่ QA ยัง Off.
- [ ] Theme/UIScale .5–1.25, portrait/landscape, keyboard + Thai long text.
- [ ] Fixture plain / fixture visual / fixture charts / fixture education / fixture recovery.
- [ ] Recall our solar garden → Memory Review; เลือก omit/approve ต่อ request.
- [ ] Mascot/Pet default Off; เปิดเองและทดสอบ Alt Idle 10% eligible checks, 3 FPS once, click/hold.
- [ ] 150+ messages, paging, history switching, 12 open-close cycles; scroll & draft preserved.
- [ ] Clipboard unavailable แสดงชัดเจน; ไม่มี live provider/network/storage/media.
- [ ] Record runtime version, device, orientation, startup time/FPS/memory if actually measured, and PASS/FAIL/PENDING. No personal data or credentials in screenshots.

Rollback: Stop private Play, end QA session. Replace one ModuleScript with reviewed 1378a3b Lua from rollback ZIP, update pin to 1378a3b421bd93123b6b35134b92eead537c1b07. Optional RBXMX rollback is byte-identical. Remove only the integration you installed in private QA host; preserve original root and data. Never deploy production without separate approval.

## Original-first รุ่นใหม่ (แทนคำแนะนำเริ่มต้นเดิม)
ไฟล์หลัก Arcsen_QA.lua เริ่มต้นสร้าง Original Arcsen UI ที่รองรับ native host โดยตรง และเชื่อมฟีเจอร์ Mega ภายใน root เดียว ไม่จำเป็นต้องเปิดตัวเดิมอีกตัวก่อน. ใช้ LocalScript ใน ScreenGui ที่ได้รับอนุญาตและมี Host, OpenQA ตาม ORIGINAL_FIRST_HOST.md หรือเรียก initializeOriginal() จาก ModuleScript เดียวใน host ที่รองรับ. เริ่มจาก Welcome ว่าง ไม่สร้าง sample chat อัตโนมัติ; หากต้องการ memory fixture เดิมให้ตั้ง SeedFixtures=true. QA category แบบแยก session ยังเปิดได้ถ้า host ส่ง qaParent และ server อนุมัติ tester.
- [ ] Original Send ส่ง fixture, More เปิด ChatOptions, Settings เดิมทำงาน, /Help เปิด My Input และ draft ไม่หาย
- [ ] Saved Responses: Save response → Settings → Saved Responses → Search/Open/Remove bookmark; ลบ source แล้ว bookmark หาย
- [ ] เริ่ม Welcome ว่าง, ไม่สร้าง root ซ้ำ, ปิด/เปิดและ endSession
Rollback รุ่นนี้: 613a3172dcb01e45a2e2c0e3bcc822e3330e3b85 จาก ZIP รุ่นนี้ ไม่ใช่ 1378a3b; ไม่ migrate ข้อมูลจริง.
