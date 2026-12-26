# Arcsen Pre.7.24 — Graphics and response stability (QA only)

Date: 2026-12-26. Source baseline: d5ca50692e0c7e75b0d47e971a2d5cf91de9b519 (verified Arcsen.lua blob 1407974e6f61295ea0eca61a7fb4d34e8ee19f4c).
Branch: arcsen-chat-settings-qa. Main is not a target. Application remains a single Luau file.
Candidate source blob: 0efa4a8accdaaad05e0adc893355f42d2183849c
SHA-256: e0c877a19032b892ec21f24ce2bfb922f8657d6dbfdf764cac9ba9a8e45f5f64.

## Traceability to owner Android Pre.7.23 UAT

- Generate apple, car-to-dog continuation, recolor, explicit emoji-without-context handling: owner PASS; retain prior routing tests.
- Make it spin and animated illustration: owner FAIL; the general scheduler did move other UI. New motion contract requires a changing illustration binding (rotation for exact spin, Y for exact bounce) and initial play for contextual animation. A single validated, static preceding drawing can be transformed locally from its actual shapes without a replacement provider drawing. It is explicitly labeled local; no provider request is fabricated. Revalidate both descriptors and respect existing limits; otherwise use the normal provider path. No Session Memory, HereChat/OpenChat, policy-read-only, different chat, attachments, manual/workspace retry, disabled animation/illustration, or invalid/multiple native blocks in this local route.
- Reaction-only: owner FAIL (the actual provider response was not captured). Strip unexpected protected Native blocks, preserve usable plain prose, otherwise display an explicit local text-only notice. No action markers, remote sticker, download or image result should run in this route. Provider transport/truncation errors still surface.
- Session Memory off: owner pending. Regression asserts local motion and contextual intent refuse excluded history. Recheck physical client.
- Filled Bezier and UIScale: owner PASS; prior bounds and budgets maintained. Stable circumscribed rotation avoids rescaling the group per frame. Extreme authored geometry may still exceed its own local bounds.
- Artwork visible over composer/picker: owner screenshot. On Global LayerCollectors only, owned composer, attachment strip, options, editor, picker and settings use separate overlay ZIndex bands. Do not change host ZIndexBehavior; Sibling mode is untouched. Verify on Android, including menus and host stacking interactions.

## Changes

1. Recovery: Disabled or Loop 1–5 restored. Earlier erroneous clamp at two removed. Stop repeated code/path/expected diagnostics, retain up to three bounded sanitized previous diagnostic descriptions for repair, and retain existing targeted replacement/sibling validation and exact local JSON repair. Existing request deadlines, transport budgets, cancellation and permission ceilings unchanged. A targeted NATIVE_MOTION_REQUIRED issue guides repair instead of accepting unrelated tracks.
2. Image by Layout: local spin/bounce path and initially playing schema sample, constant group fit. A valid prior artwork with multiple leaves, already interactive controls, or added group exceeding the shape/depth budget uses the ordinary provider path instead of bypassing constraints.
3. Overlay layering: scoped bands, no new external UI, no change to host policy.
4. Settings: fixed API > Chat > Memory > Native rendering > Personalization then the remaining existing categories; nested order remains stable. Stop reading/writing obsolete sorting counters, preserve the legacy file without deleting it. Search remains.
5. Intent: exact bounce route; reaction-only adapter has no new inference, tool or memory permissions.
6. Geometry: antialiased triangle raster while the PNG is unavailable, if EditableImage and bounded memory permit. Existing 8-strip fallback creates only when required; destroy raster when mask loads. Mask restrictions and raster/point budgets retained. Real GPU quality still requires UAT.
7. Playground: retains Code font and actual status logging. Local transform and repeated recovery failure have explicit truthful stages; no provider thought simulation.
8. TextLabel: bounded local declarative text geometry, top-left coordinate convention with optional anchors, enum fonts, size/scaling/wrapping, X/Y alignment, direction, truncation, line height, stroke, opacity, background, visibility, padding, gradient, simple balanced b/i/u/s RichText, and state bindings for geometry/tint/opacity. Editable local properties only; arbitrary FontFace asset URIs, Parent, arbitrary scripts, and unrestricted class/property mutations are not supported. Text size constraints/padding/gradient nodes count against fallback geometry budget.

## Verification

Luau compiler: successful for full Arcsen.lua. 43,500 lines.
Executed all qa/pre7/test*.py in the local checkout with Luau CLI: 1,147 counted checks plus separate Playground and Explorer scope fixtures.
Executed local legacy fixtures test.luau and view.luau: 93 + 114 checks.
**Total: 1,354 counted offline checks passed, plus two separately reported fixtures.**
Previous 1,187 counted baseline plus 5 added/revised recovery checks and 162 newly counted Pre.7.24 checks. Old Pre.7.22 recovery expectations updated to match corrected 1–5 specification, with disabled/exhausted/repeated/changing cases retained. Portrait extraction sentinel updated for local/provider branching, without dropping assertions.
New suite validates actual production functions in Luau using explicit mock Roblox objects; does not claim device behavior. Cached Roblox Mini-API-Dump.json SHA-256 2ea2bc8f766b3e0a919f8fc61e3cfea7c806306ad79fe451c7b7a28c913f0f4e was reused to verify supported writable properties and Font enum names (not committed). To rerun API metadata assertions, provide .api-cache/Mini-API-Dump.json or ROBLOX_API_DUMP environment variable; missing cache is explicitly reported as skipped. Official Creator Hub TextLabel, Rich Text and ZIndexBehavior references checked.
No main edits or changes to file/network/Lua permissions, host sandbox or OpenChat removal. Existing architecture and Feature Freeze retained.

## Pending live acceptance
- Gemini live API: drawing creation, provider fallback for complex animation, exact motion contract, text-only reaction behavior, targeted recovery retries and real token/latency accounting.
- Android: screenshot comparisons, composer/attachment/settings overlap, stable rotation across angles, pause/reset, selected variant, Session Memory off, triangle asset load/EditableImage fallback, TextLabel placement/tint/scaling/gradient and multilingual layout.
- Offline validation cannot establish device rendering, asset availability, GPU texture budget, actual model quality, or API success. No production release acceptance claimed.
