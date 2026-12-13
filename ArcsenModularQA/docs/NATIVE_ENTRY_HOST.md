# Single-file Arcsen native entry
Feature Freeze • Clean QA · M9 • Local Fixture only.

## Authorized native experience
Install the reviewed complete root `Arcsen_QA.lua` source into one enabled LocalScript in your own native private test experience. Roblox Raw file is source distribution, not an execution URL. This requires an environment that can author a supported Roblox place, create LocalScripts and play it as a client. The original legacy loader is not the native host.

Required hierarchy in StarterGui (runtime copy in PlayerGui):
```
ExperienceSettings [ScreenGui]
  Menu [Frame]
    ChatGPT [Frame, empty; placeholder owned by the test host]
    TopBar [Frame]
      Holder [Frame]
        z8_ChatGPT [ImageButton or TextButton]
  Arcsen_QA [LocalScript: entire single source]
  QAStatus [TextLabel, optional]
```
Set ScreenGui attributes: PrivateQAApproved (Boolean true), NativeArcsenHost (Boolean true), ProviderMode (String Fixture; can omit). Optional ArcsenOpenOnMount (Boolean true) opens at startup; default closed. Give the host Menu fullscreen sizing and TopBar controls a visible layout; do not run a conflicting host script that owns the slot or button. Existing unrelated siblings can stay. The application renames the empty ChatGPT Frame to Arcsen in place and connects the original TopBar. No require() or manual module installation is needed in this LocalScript configuration.

Play the private experience. Tap z8_ChatGPT to open/close; start blank Welcome chat; submit `fixture visual` and inspect the native structured response. Local Fixture does not contact an external provider. Test Settings, history, memory review, and repeat open/close. Stop the test or destroy the entry for cleanup. Revoking either approval attribute ends the session; restart in a reviewed configuration to mount again. Optional QAHost (separate empty Frame under Menu) and optional ArcsenQA button under Holder enable previously supported QA settings integration, subject to the existing server-side private tester enrollment; see INTEGRATED_QA_HOST.md. Do not set live mode here.

For hosts needing explicit runtime theme/UIScale controls, the supported ModuleScript alternative is require(instance) then initializeOriginal(slot,{authorized=true,adoptRoot=true,topBar=button,openOnMount=false}); setTheme/setScale and endSession on the returned controller. Same required native host/approval attributes and hierarchy apply. Do not install both entry methods in one host.

If initialization fails, check optional QAStatus label and output for fixed diagnostic code. Existing children or Counter are not deleted. A source URL alone does not start a LocalScript. This release does not authorize production installs, third-party experiences, restricted APIs, remote execution, or external provider access.

## Android (ไทย)
1. ให้ผู้ดูแล private test experience ที่ได้รับอนุญาตสร้าง ScreenGui และ LocalScript ตามโครงสร้างด้านบน แล้วใส่ซอร์ส Raw ที่ตรวจสอบ commit ลงใน LocalScript เดียว
2. ตั้ง Attribute ทั้งสองเป็น true และ ProviderMode เป็น Fixture; Frame ChatGPT ต้องว่าง ไม่ต้องติดตั้ง 65 ModuleScripts
3. เข้า Play บนไคลเอนต์ Roblox ที่รองรับ แล้วกดปุ่ม z8_ChatGPT; ทดสอบส่ง fixture visual, Settings, History, Memory Review และเปิด/ปิดซ้ำ
4. หาก host บน Android สร้าง LocalScript หรือรองรับ native hierarchy ไม่ได้ ให้ผู้ร่วมพัฒนาที่ได้รับอนุญาตจัดเตรียม private experience ด้วย Roblox Studio แล้วทดสอบผ่าน Roblox Android ไม่ต้องใช้ runtime พิเศษ
5. การทดสอบจริงของรุ่นนี้ยังรอดำเนินการ ไม่ใช่ผล PASS บนอุปกรณ์ Android
