# Arcsen — Pre.5.3 character customization and visual QA

Date: 2026-12-19 (Asia/Bangkok).
Baseline: Pre.5.2 `6ff0c31206f2691091fcac50c73646542c47506a`.
Source: `03471ba03513eb41c835bb020bf9796d4495f78c`; blob: `89e6b8cb2d775463d5da4e2eae85af5e19e1f31a`.
Branch: `arcsen-chat-settings-qa`. Exact immutable source read-back verified.

## Implemented presentation scope

- Left Pet slot reserves an X offset of icon size + 6 units for the entire latest assistant row (name, timestamp, response, actions); restores the old row width when the slot is removed. Direction / MessageOut hierarchy retained.
- Welcome Mascot is anchored by its lower edge at vertical centre on regular windows; greeting and subtitle sit below, with compact-window fallback. Maximum artwork height restored to 140.
- Custom Mascot and Pet visual descriptors are independent: numeric Roblox image IDs only, 1–10 ordered frames per existing action, 0 FPS for single-frame images, otherwise integer 1–10 FPS, optional loop, apply and restore per action or character.
- Three named session-local animation pack slots support save/replace, load and delete. Deep copies isolate the active editor from saved packs. Session state does not use the existing workspace file writer; packs disappear on restart.
- Native preload worker queues only the Idle/currently selected action on demand. Deduplicated, 64 waiting records maximum, 128 cached status records maximum, one native ContentProvider request at a time; no UI-thread wait. The engine retains actual asset cache ownership.
- Two ImageLabels retain the last loaded frame until the incoming ImageLabel reports IsLoaded; bounded preview preparation, fallback for unavailable art, and cancellable live idle playback for multi-frame custom Idle actions. Other action animations are explicitly previewed, not linked to provider or game actions.

Owner registry (56 unique assets / 60 frame references / 16 actions), previous reply animation budget, Learning Lab, loader, transport, APIs, and permission decisions remain unchanged. Assets must be available under ordinary native Roblox access rules. No external URL or file retrieval was added.

## Executed checks

| Extracted source / mocked UI group | Assertions |
| --- | ---: |
| Registry, input validation, independent session packs, geometry and bounded preload queue | 420/420 |
| Double-buffered image transitions, fallback, idle cancellation | 44/44 |
| Editor and pack controls, preload preparation, cancel/reset lifecycle | 28/28 |
| Leading Pet slot and centred Welcome geometry | 24/24 |
| New suite total | 516/516 |
| Previous visual-animation and history-slicing regression replay (unchanged source) | 92/92 |
| Total executed | 608/608 |

Lua 5.4 was used for isolated logic and mocked GUI/ContentProvider behavior, adapting Luau compound assignment in extracted test blocks. Actual image availability, Roblox runtime rendering, Android responsiveness and FPS are not established. Android UAT remains pending. No release; Pre.6/7 remain incomplete.
