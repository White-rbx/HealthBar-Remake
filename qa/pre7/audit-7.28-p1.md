# Arcsen Pre.7.28 FINALE — stabilization patch 1

Baseline: fdaa7456f35522a992e08eab6796a1c97a6f7ba5. Scope is the QA branch, with one runtime file and existing permissions retained.

| Android feedback | Change and remaining acceptance |
|---|---|
| #5 Half | Explicit or clearly phrased recall with no eligible evidence returns a local, truthful answer. This does not grant implicit cross-chat access. Diagnostics distinguish a local no-evidence reply, quote delivery and summary size. Existing consent and summary source validation remain. Earlier eligible messages can still contain independent copies of facts. |
| #13 Pass with intermittent JSON failure | A simple named multi-picture request with identifiable valid siblings can replace a malformed or missing panel in one additional inference. It preserves validated siblings and protected prose, checks the remaining geometry budget and does not start another automatic recovery after a failed additional request. Other eligible single-component repairs retain the existing configurable limit of up to five. No change to the shared HTTP attempt cap or cooldown. |
| #14 Three images but poor animal resemblance | Improve the illustration instructions on recognizable silhouettes, species-specific morphology, economical geometry and complete JSON. Keep the existing 220-unit per-picture and 440-unit aggregate budgets. No stock artwork or hardcoded subject images. Actual likeness and rendering await provider/device testing. |
| #28 Reduced delay | Mount the latest page newest-first when following the tail, use stable chronological LayoutOrder, update the canvas during mounting and yield between completed rows when the approximately 3 ms CPU slice is spent. Legacy timestamp dividers retain ascending mounting. Preserve scroll follow/anchor and tab epoch checks. Keep 120 rows per page. Coalesce long HereChat saves for up to three seconds; full history encoding/writing remains proportional to history size. No generic row pool changes. |

## Audio player

Soundwave uses 66 reusable Frame bars, nominal interval 0.03 s, X scale 0.015, UIScale 1, amplitude 0.85 and spacing 0.65. The visible bar is 0.00525 of the container width. A Heartbeat accumulator retains fractional elapsed time and samples at most once per frame. The display reflects actual PlaybackLoudness. The nominal history window is 1.98 s at adequate frame rates. Transport labels update more slowly than the wave. A slow device cannot produce extra real samples; actual sampling rate is frame-limited.

Volume input expands from 0–50% to 0–100% of unamplified source gain. Default 25% stays. There is no application-defined 0.5–2x playback speed restriction on manual numeric input. Reject nonfinite/negative or engine-rejected/clamped values via an unparented Sound instance that never plays. Validate imported settings before applying them. Existing manual playback, media permission, stop and cleanup paths remain. See [Roblox Sound properties](https://create.roblox.com/docs/reference/engine/classes/Sound) and [Sound objects](https://create.roblox.com/docs/sound/objects).

## Verification

- Full Luau compile and 18 Python-driven regression suites passed. Including the two legacy local evidence suites: 1,731 numbered checks, plus separate Playground and Explorer scope fixtures.
- 109 checks in the updated finale fixture and 40 patch helper checks include damaged middle-panel repair, transport failure, remaining geometry, evidence isolation, chronological row order, clock accumulation across 30/60/120 FPS, and engine-property acceptance/rejection with local mocks.
- No live requests, actual audio playback, Roblox client tests, or device timings were performed. Luau checks cannot guarantee Gemini's drawings or actual Sound property limits on a particular client.

## Android retest

1. Fresh tabs and a unique fictional fact. Check Global Memory ON/OFF on source and destination separately. Verify exact recalled detail versus a claim of remembering and check Prompt Breakdown. Try Inspect my other chats and Do you remember my project? with no authorized evidence; expect an honest local reply.
2. Draw two separate images of an apple and a banana; draw three separate pictures of a fox, wolf and cat. Check independent images, likeness and malformed/missing-component recovery. Test Recovery OFF and cancellation. Check 503 and request counts during normal usage.
3. Open HereChat with 121 and 1,000+ stored messages. Check time to newest message, scroll anchor during mounting, arrivals, older pages and switch tabs during mounting. Allow enough time for the deferred save before closing.
4. Play a permitted original or test audio asset at modest device volume. Check line density, pause/resume, stop, reconnect, reproduction at several screen scales, input values 25%, 65%, 0.25x and 3x (if accepted by the installed engine), invalid values and persistence. Confirm that opening or importing a playlist does not start playback.

SHA-256 Arcsen.lua: ff230ba5c4427d0e06fcb1930db093d2170a96b8172d129b27d62fc7b9100d69
