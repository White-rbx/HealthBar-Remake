# Arcsen Pre.6.4 — local native command placement and stacking

Source commit: `6a57833241980d4978b36a41821f755c8a29a5bc`
Source blob: `65c50cb32391f4617a4a6050355c9e1f6ef71d0e`
Baseline: Pre.6.3, `b719e7a466d6d9e588b97769f119805c1f1c040f`
Scope: QA branch only. Android UAT remains pending.

## Source changes

- Removed the composer suggestion strip and the full-chat tool overlay.
- Recognize the closed local command catalog in the original Chat > Option > Command runner before the legacy module path; this works even if the legacy module is unavailable. Existing Settings > Command lists local entries with Run, without changing the external module.
- Retain exact typed slash commands as a secondary API-free entry point. Unknown input continues through its existing path. Policy, message-edit and HereChat guards are preserved.
- Calculator and Music use trusted, locally constructed native components in the existing CurrentChat list, with a normal Body/Direction row, auto-sized content, scroll-to-card and scoped parent/child stacking. They are not generated UI descriptors and cannot invoke provider or generated logic.
- Image preview and help also use inline native cards; Learning Lab and Projects retain their existing settings groups.
- Use native chat fields and action buttons rather than Settings-only row builders in inline media UI. Media stays limited to permitted numeric platform asset IDs. No new download, network, permissions, loader, or execution mechanism.
- One transient tool card at a time; after same-chat redraw retain calculator text/result or selected music asset; do not resume playback automatically. On tab change, Settings open, window hide or policy restriction, destroy the card and release owned resources. Local cards are neither saved chat messages nor sent to the model. Hide Welcome while a local card is on its viewport.
- Existing source provider path, Topbar, native permission and project/playlist models are unchanged.

## QA evidence

The following Lua 5.4 extracted-source/mock or preserved-fixture assertions were executed successfully. These are not a full Roblox/Luau compile or physical Android runtime test.

| Suite | Assertions |
|---|---:|
| Pre.6.4 existing Command menus, inline hierarchy, redraw, calculator, native media ownership, guards | 234 |
| Learning Lab and native image preview (current extracted source) | 51 |
| Native audio/permissions/owned inspector UI (current extracted source) | 122 |
| Exact command parsing and bounded arithmetic (current extracted source) | 85 |
| Preserved project model fixtures | 103 |
| Preserved native scope and playlist fixtures | 86 |
| Preserved character registry, packs, preload fixtures | 487 |
| Preserved playback fixtures | 71 |
| Preserved image buffer fixtures | 68 |
| Preserved personalization UI fixtures | 110 |
| Preserved Pet status and action audio fixtures | 120 |
| Preserved educational model fixtures | 65 |
| Total executed assertions | 1602 |

Current-extracted-source suites: 492 assertions; preserved fixtures: 1110. Twelve source checks also passed (separate from assertion total). GitHub source readback was byte-for-byte equal to the candidate, with matching blob SHA.

## Physical Android UAT — all pending

1. Open Chat Options > Command, run /cal 2+3*4; Calculator appears in the chat, 14 displayed, no AI response or usage.
2. Run /music from Settings > Command; Settings closes, inline Music card appears; tap controls and verify loading/playback of permitted assets.
3. On the Welcome screen, the card is visible without the welcome overlay obscuring it; closing restores Welcome.
4. Tap keypad, inputs and audio controls; test UIScale and small-screen keyboard, ensure parent backgrounds do not obscure or intercept children.
5. Scroll to card, close it, rotate/reflow viewport; ordinary chat remains visible.
6. Redraw same chat; selected track/expression preserved without automatically replaying; switch tabs, open Settings, or hide window: no ghost card or sound.
7. Check /asset, /help, /lab, /projects, and typed /cal fallback; no duplicate strip.
8. Confirm legacy unrelated commands, generated Intelligent & Native UI, and prior personalization behavior are unchanged in authorized test context.

No claim of physical z-order, audio asset availability, full release acceptance, attachment thumbnail fix, or HTTP transport fix.
