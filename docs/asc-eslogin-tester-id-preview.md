# ExperienceSettingsLogin 1.0 STAGING preview

## Standalone setup for mobile and PC

1. In an owner-authorized QA experience, add a **LocalScript** under **StarterPlayer → StarterPlayerScripts**.
2. Paste [sandbox/ESLogin.lua](../sandbox/ESLogin.lua) into that LocalScript. The same file runs the preview on touch and mouse.
3. Join the private QA experience as Roblox UserId `8728964745`. The GUI opens in that player's `PlayerGui`.

The preview needs no HTTP settings, backend session, Sandbox host, companion ModuleScript, remotes, or ServerScriptService. Use a QA experience without another copy of ESLogin or the Loader. The older tester entrypoints can use a sibling ModuleScript named `ESLogin`.

## UAT checklist

The previous 7/7 result applies to the prior layout. Run these checks on the 1.0 build and record mobile and PC results separately.

| Check | Expected |
| --- | --- |
| 1. Open the preview | The Login title, two columns, blue website panel, background, logo, and seven English instructions render. |
| 2. Verify the mode | **TESTER PREVIEW** shows in the left panel. |
| 3. Use **Get Pairing Code** | Tapping or clicking gives local feedback that pairing and sign-in are disabled. |
| 4. Inspect the pairing and website fields | PairBox stays empty and read-only. The website section stays visible with handoff disabled. |
| 5. Inspect responsive layout | Rotate mobile between portrait and landscape and resize the PC window. The button and red X remain accessible and the instructions can be scrolled and read. |
| 6. Close with X | The GUI disappears and Loader and Rejoiner stay closed. |
| 7. Reopen | Rejoin and confirm a single clean preview opens with no stale code or status. |

For live acceptance, use an approved HTTPS host and the separate [account QA entry](../sandbox/ASCAccountLoaderPreview.lua). With a disposable STAGING account, approve the code on the [protected ArcScriptCenter sign-in page](https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/signin). Check that the countdown reflects the expiry, rapid clicks leave one request, and expiry or X gives a clean retry. Confirm that only the verified session opens Loader and Rejoiner, that Arcsen shows the authorized account, and that revocation or pending deletion locks the account again. Keep the URL in this runbook for the standalone Roblox experience. A host may enable browser handoff only where that mechanism and destination are permitted.

The local tester ID only gates UI presentation. Automated Luau tests use mocked Roblox services. Physical-device behavior and authenticated approval are separate acceptance checks.
