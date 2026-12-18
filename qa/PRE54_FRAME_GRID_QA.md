# Arcsen — Pre.5.4 frame tile editor and native image diagnostics

Date: 2026-12-19 (Asia/Bangkok).
Baseline: `03471ba03513eb41c835bb020bf9796d4495f78c` (Pre.5.3).
Candidate: `47a79f3179d8d58d347122a5f6ec7d6b2b323028`; blob `8078f25df48c997993becd440d6f43bfa28e0afe`.
Branch `arcsen-chat-settings-qa`. Immutable source read-back matched exactly.

## Changes

- Replaced the multiline frame-list editor with responsive 3/4-column native frame tiles, an explicit add slot, active-slot highlighting, per-frame numeric Image Asset ID input, reorder/removal, and Apply. Up to ten frames; independently editable Mascot/Pet actions and three session pack slots preserved.
- Initial pending ImageLabel is visible at zero ImageTransparency, with fallback underneath. Subsequent animation frames retain the last ready front buffer. IsLoaded signals plus a bounded 6-second polling period cover delayed or missed notifications.
- Each thumbnail is an ordinary visible native ImageLabel, with its own actual load status (Loaded, Loading, Waiting for image, Unavailable, Not ready). A shared bounded monitor avoids one continuous polling task per thumbnail.
- Explicit retry is limited to one extra native preload attempt per cached asset record. No automatic retry loop.
- Added a reference-logo diagnostic for the owner-provided existing logo Asset ID, using a direct native ImageLabel separate from the animation buffer. Comparing this to the frame load statuses helps isolate visual loading failures.
- The original 56 image IDs, 60 frame references, 16 actions, Pet position, Welcome alignment, animated reply work limits, Learning Lab, provider transport, loader and permission decisions remain unchanged.

No extra filesystem access, arbitrary URL fetching or external image loader added. The cause of the repeated Android image failure has not been established from source alone; asset access and actual image rendering still require an authorized runtime.

## QA

| Extracted-source / mock group | Executed assertions |
| --- | ---: |
| Registry, session pack regression, frame tile operations, native status, bounded retry | 468/468 |
| First-frame visibility, missed-signal polling, buffered swaps, retry and cleanup | 58/58 |
| Responsive editor grid, frame ordering, reference diagnostic, pack and preview lifecycle | 50/50 |
| Current suite | 576/576 |
| Prior unchanged presentation regression: Pet/Welcome layout, animation and history slicing | 116/116 |
| Total executed | 692/692 |

Executed with Lua 5.4 and mocked native image objects / preload outcomes; mechanically adapted Luau compound assignments in extracted test sections. No actual Android/Roblox image loading, permission verification or FPS measurement. Android UAT and release remain pending.
