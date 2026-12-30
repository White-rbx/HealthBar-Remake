# Arcsen Pre.7.28-p3 — Native response continuity

Baseline: `9c93380f57ef62e29a5c63728fb6dfc7a25f6883`. QA branch only.

## Changes

- Invalid Native wire/schema becomes a separate display-only failure slot; normal prose and validated siblings retain their order. Save/reload uses the existing response text envelope; the reserved error descriptor is not a valid Native component or recovery output.
- The exact button label is "Uncompleted Native UI, Show the details." It opens bounded local stage/code/path and actual attempt/limit information, not the provider payload. No API action is attached to the button.
- Existing one-target and named-picture recovery can replace the original slot. The configured recovery limit, permission gates, cancellation checks and geometry budgets remain in effect. Multiple malformed components remain separate when automatic repair is not supported.
- Consecutive validated compact panels (single illustration, swatch, image or progress), including an adjacent failure placeholder, can form a responsive group. Up to three 160-logical-pixel columns with 8-pixel spacing, wrapping as needed; meaningful prose and complex visuals remain separate. Row height follows tallest slot. The existing effective UIScale conversion is used once; size/scale listeners are coalesced and disconnected on destruction.
- These changes do not enable new tools, executable Native components, or new permissions; no Loader or main edits.

## Offline evidence

- Luau compilation: PASS, full Arcsen.lua.
- Existing regression count: 1,907 numbered assertions/checks, plus existing unnumbered fixture checks — PASS.
- New patch 3: 42 executed helper/fixture checks and 12 source-wiring checks — PASS.
- Total numbered checks: 1,961 PASS.
- Existing test_stability27 fixture now loads the production NativeFailure helper and explicitly asserts the damaged middle part's new kind.
- Production source Git blob: `c0c5c4151c3a982cc2c4f710b9707fd4117d298c`.

## Pending runtime acceptance (authorized Roblox environment)

1. Two/three adjacent small drawings, landscape and portrait orientation, UIScale changes; controls independent.
2. Valid drawing → malformed JSON → valid drawing, normal prose before/after. Fault stays in the middle slot; details toggle locally; no raw JSON.
3. Only malformed Native block, multiple failures, repaired individual block; verify original order and configured recovery limits.
4. Expanded/local failure details collapse and reflow without overlap.
5. Large graph, table and 3D/Playground remain independent vertical blocks.
6. Retry variant, saved-chat reopen, tab switch, disconnect; no extra provider call on opening error details.
7. Recheck disabled Native/Generative permissions and existing regressions.

Gemini live inference and physical Android rendering were not executed here. Mocked decode/provider boundaries and source/logic fixtures are not Android UAT. A failed diagram's unknown dimensions are not inferred from invalid JSON; the compact slot uses its group's safe width. The existing model-selected memory tool is unchanged in p3.
