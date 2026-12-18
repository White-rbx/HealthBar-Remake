# Arcsen — Pre.5.8 source QA

Source commit: `5791fd7440ced1b4adea248322dcdf09e6a684b4`  
Baseline: `82c6ba931d8dbab1656eaedaddbc70f6e26b0c7f`  
Scope: native client presentation and optional native character sounds only. No Loader, transport, provider, request-stage, or public-release changes.

## Results

| Check | Result |
| --- | ---: |
| Registry, packs, tiles, native asset states | 487 PASS |
| Character playback and gesture lifecycle | 71 PASS |
| Image buffering and cleanup | 68 PASS |
| Personalization callback incl. Sound controls | 109 PASS |
| Response status mapping, Pet, gradient and audio lifecycle | 89 PASS |
| **Total** | **824 PASS** |

These counts are executed assertions against extracted/normalized source in a Lua 5.4 test harness with mocked native UI, timing and audio services. They are not a full-file native Luau compilation or physical Android UAT. Source readback at the pinned commit exactly matches the submitted source.

## Changes

- Response status text reflects the existing request stage; "Generating a response..." displays "Thinking..." with the Pet's Thinking action.
- Working and Preview actions follow applicable existing stages. One transient status Pet and one animated gradient; latest message Pet is hidden during the active status and restored on terminal cleanup.
- Existing reduced-animation and visibility settings are honored. Sound is optional, session-local, disabled by default, no bundled sound IDs. Sound assignments are per character/action; volume 0–50%; Apply/Test/Stop controls are under Personalization → Character Sounds.
- Actual asset access, audio playback, rendering and frame rate require physical Android acceptance.

## Android UAT — pending

1. Send a normal chat message: status Pet appears next to text; existing stage updates and elapsed seconds display correctly.
2. Check Thinking/Working/Preview transitions when produced by the real flow; no extra Pet or duplicate gradient.
3. Finish/error/cancel, switch chats, hide/reopen panel: no orphan animation or sound; latest assistant Pet returns.
4. Toggle Pet visibility and Character Animation; confirm disabled motion is respected.
5. In Character Sounds, verify default Off, valid permitted sound ID assignment, volume limit, explicit test, stop, action transition and mute.
6. Recheck Welcome Mascot visual and Click/Hold behavior. Confirm no regressions in native layout or performance.

No physical UAT results are claimed. HTTP 0 and Attachment Thumbnail are outside this change.
