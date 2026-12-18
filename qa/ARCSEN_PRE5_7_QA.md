# Arcsen Pre.5.7 — Animation runtime repair candidate

Source: 82c6ba931d8dbab1656eaedaddbc70f6e26b0c7f
Source blob: 8cb1153adc6a6b31787135344e59c386375f8479
Baseline: 5c1d724d30f6d765703fd3e557aa372a8cd900a7 (Pre.5.6)
QA branch: arcsen-chat-settings-qa

## Reported Android failures

The user reported image display improved but playback, tap and hold still failed. Screenshots subsequently showed a fallback letter on Welcome and at least one visible Pet image. This is partial asset rendering, not an image-loading pass. A separate HTTP 503 was observed; it is not addressed by this patch.

## Targeted changes

- A single native RunService.Heartbeat connection advances each enabled, visible live character; no frame-clock dependency on the read-only ImageLabel.IsLoaded flag. Stock Idle/Alt Idle, custom FPS/loop, Lucide rotation, and Mascot click/hold retain their intended action rules. Non-live actions remain explicit editor previews.
- The preview likewise requests animation frames without waiting for all asset requests or IsLoaded, while reporting pending/failed image status.
- Both native image candidates can render at zero ImageTransparency, with a local front/pending sibling layer distinction. The prior image is retained when possible; a preloaded pending image can occupy its visual place without being counted as confirmed. Unavailable frames may still be skipped or show branding; the patch does not bypass asset access permissions.
- Welcome has one intentional ZIndex step above its sibling ScrollingFrame. Its ImageButton is interactable; decorative image children are not. Native Activated provides a fallback for a tap, InputBegan starts the hold threshold (350 ms) and only the matching tracked release is observed during the owned gesture. Duplicate activation/release is suppressed; hide/destroy disconnects.
- Replaced the oversized fallback letter with the owner-provided logo ID 102724716852923. Lucide retains its registered icon with the logo fallback.
- Personalization > Character diagnostics > Check reports last action/index, requested update count, input/activation/click/hold counts, native image status and preload state. Session only, no telemetry. The requested update counter is not a decoded/visually verified frame count.
- Existing native preload worker, registry (56 unique assets, 60 references, 16 actions), History, Custom data, Save behavior, HTTP/providers, attachments, loaders and Topbar preserved.

## Executed tests

| Extracted source test with mocked native APIs | Assertions PASS |
|---|---:|
| Registry, custom actions, pack isolation, frame operations and preload | 487 |
| Heartbeat, absent IsLoaded, click/hold, Activated dedup, release, visibility, custom playback | 71 |
| Visible candidates, logo fallback, genuine native confirmation, retry and signal cleanup | 68 |
| Personalization UI, automatic preview with unready frames, diagnostic readout | 94 |
| Prior History equal-width formula | 35 |
| Prior Pet/Welcome layout | 24 |
| Total | 779 |

Tests used Lua 5.4 with Luau compound assignments adapted; not a complete native Luau compilation or Roblox/Android execution. Candidate re-fetched at pinned source commit and verified against submitted source.

## Android UAT — pending

1. Open Welcome, wait about 6 seconds; confirm the real character plays Alt Idle and returns to Idle.
2. Tap once; hold for at least 0.6 seconds, release; confirm actual animation and no duplicate click.
3. Verify Pet Alt Idle, Lucide rotation, Custom multi-frame preview, and Animation Off.
4. If rendering or input still fails, open Personalization > Character diagnostics > Check and capture both lines per character. Distinguish increasing requested updates, input counters and native/preload status. The owner-confirmed logo should replace the giant A.
5. Verify Welcome above chat scroll receives touch; close/reopen and ensure playback stops/resumes without ghost instances.

Do not promote this patch to a verified mobile fix before these checks. Unresolved image/HTTP 0/503/attachment/performance issues remain pending.
