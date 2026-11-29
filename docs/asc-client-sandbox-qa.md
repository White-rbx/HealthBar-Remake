# ESLogin client Sandbox acceptance

ArcScriptCenter on Cloudflare owns sign-in, pairing, status and revocation. The Client Sandbox uses its existing Loader, Rejoiner and Arcsen when hosted in an authorized runtime that supports their capabilities. The optional Studio adapter remains separate. Activity collection is disabled.

## Existing entrypoints

| Entry | Requirements | Result |
| --- | --- | --- |
| `ESLogin.lua` | Install as a Roblox `LocalScript` in `StarterPlayer > StarterPlayerScripts` in an owner-authorized QA experience. Join as tester ID `8728964745`. | Opens ExperienceSettingsLogin 1.0 with the **TESTER PREVIEW** label. Get Pairing Code gives local feedback only. X closes the GUI without starting Loader or Rejoiner. |
| `ASCAccountTesterPreview.lua` | Existing preview host or a local sibling `ModuleScript` named `ESLogin`. | Compatibility entry for the same UI-only preview. The single-script setup above requires neither dependency. |
| `ASCAccountLoaderPreview.lua` | An authorized host supplying `loadReviewedModule(filename)` and a supported `requestHTTPS(options)` | Uses the normal Cloudflare Passkey approval and pairing. Only a Gateway-verified profile can start the original account-mode Loader. Without HTTPS, the host can display ESLogin with sign-in unavailable. |
| `ASCAccountStudioQA.client.lua` | The existing optional Studio QA adapter | Independent path for an owner-controlled experience. |

The reviewed module loader returns the callable UI or entry module for each Sandbox filename. For `ASCAccountClientPreview.lua` it returns the result of loading the factory module. The optional `guiParent` defaults to the local PlayerGui. The optional `openWebsite(url)` returns true after an authorized host opens the protected site. Provide it only where browser handoff and the destination are permitted. Without it, ESLogin keeps the destination in the QA runbook. The transport must use normal TLS validation with redirect rejection. It receives only fixed HTTPS Gateway requests and must not add Access cookies, record credentials or expose the transport across untrusted code. Tokens never persist between client runs. Use only a runtime whose documented capabilities already support the existing Loader dependencies.

The legacy Loader's downstream UI still uses its existing shared UI helpers and runtime APIs. No supported standalone Roblox LocalScript HTTPS integration was verified. The [standalone tester setup](asc-eslogin-tester-id-preview.md) uses the same ESLogin source and needs only the local player's `PlayerGui`.

## Verification and owner UAT

Automated Luau tests cover the owner-designed layout, resize behavior, Get Pairing Code, polling, X, cancellation, loss of authorization and the tester lock. Isolated workerd shared-D1 tests exercise the authenticated network flow. To exercise the actual STAGING Gateway using supported Node HTTPS, run `node sandbox/asc-account/gateway-owner-uat.mjs` in an authorized terminal. Approve the printed one-time code on the protected MyAccount page using a disposable account. The tool reads only that account's authorized profile and progress, then revokes its temporary session. It prints no bearer. This test does not exercise Roblox UI.

1. Run the [standalone mobile and PC UAT](asc-eslogin-tester-id-preview.md) with the configured tester ID.
2. In the authorized Sandbox host, open the account Loader entry. Use Get Pairing Code and the protected sign-in page. Verify that the countdown updates and the Loader opens only after approval and session verification. Close with X while waiting or let a code expire, then confirm a fresh pairing is required.
3. Confirm the existing Loader and Rejoiner appear after verification. Check Arcsen tabs, chat, HereChat, settings, animations and the private Avatar, Nickname, Banner, Status, Usage Time, Daily Streak and Achievements. Open MyAccount to see the protected profile features.
4. Verify Restricted Mode with a restricted QA account. With a disposable account, revoke the session in MyAccount, sign out of all devices and test pending deletion. Check that the profile and progress clear, the previous UI stays locked and fresh pairing is required after authorization returns.
5. With a second approved tester on the protected site, verify Join Leaderboard, Show Achievements, View Profile and Report Profile. Confirm a private or unapproved revision remains absent and visibility changes do not change earned awards.

Physical-device testing and authenticated approval on the real STAGING site must be recorded separately. The automated fixtures do not authenticate a real owner or establish an approved client runtime.
