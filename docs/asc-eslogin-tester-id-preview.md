# ExperienceSettingsLogin 1.0 STAGING preview

## Standalone setup for mobile and PC

1. In an owner-authorized QA experience, add a **LocalScript** under **StarterPlayer → StarterPlayerScripts**.
2. Paste [sandbox/ESLogin.lua](../sandbox/ESLogin.lua) into that LocalScript. The same file runs the preview on touch and mouse.
3. Join the private QA experience as Roblox UserId `8728964745`. The GUI opens in that player's `PlayerGui`.

The preview needs no HTTP settings, backend session, Sandbox host, companion ModuleScript, remotes, or ServerScriptService. Use a QA experience without another copy of ESLogin or the Loader. The older tester entrypoints can use a sibling ModuleScript named `ESLogin`.

## Owner mobile UAT

Owner-reported **10/10 PASS** on 29 November 2026 for the ExperienceSettingsLogin 1.0 standalone preview.

1. Background and logo rendered correctly.
2. Layout matched the owner design.
3. All seven login instructions appeared.
4. TESTER PREVIEW appeared.
5. Get Pairing Code responded.
6. Tester Preview generated no pairing code.
7. Rotating the screen preserved the layout.
8. The X button closed the GUI.
9. Reopening created no duplicate GUI.
10. Loader and Rejoiner stayed closed without a session.

The [final acceptance checklist](asc-client-sandbox-qa.md#final-owner-uat-checklist) tracks desktop and authenticated runtime tests separately.
