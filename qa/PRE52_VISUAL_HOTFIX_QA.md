# Arcsen — Pre.5.2 visual hotfix QA

Base: Pre.5.1 `02be3c12cea6808f14458f2efdf33e220caad862`.
Source: `6ff0c31206f2691091fcac50c73646542c47506a`.
Blob: `edaf36c8bdf91b14c446d104cd1aae34b2b7d959`.
Branch: `arcsen-chat-settings-qa`. Exact read-back comparison passed.

## Android reports addressed

| Report | Bounded source change |
| --- | --- |
| Lag when responding | Limit text animation to 48 reveal steps, skip reveal on large text, avoid expensive overlays on longer text, avoid mass visibility changes on large native layouts, yield between completed history rows after an 8 ms slice with the existing epoch guard. Complete response contents are preserved. |
| Mascot and Pet fail to load | Keep native character ImageLabel visible while its image loads; provide native icon and letter fallback with owned signal cleanup; avoid redundant image assignments. Existing owner asset registry unchanged. |
| Welcome Mascot too high | Maximum height 96 rather than 140, smaller minimum display height, bottom gap 4 relative to greeting. Greeting and subtitle layout unchanged. |
| Tab notification too small | Badge 32×22, text size 15, RichText enabled with bold numeric label; reserve space for More button and title. |
| Pet position | Mount as a child of assistant Name label; X offset = measured nickname width + 6, excluding timestamp; fit within first-line height, reserve width and remove previous Pet. When a long name leaves no room, omit the decorative Pet rather than overlap. |

No changes to provider requests, HTTP behavior, loader, attachment transport, permissions, or Learning Lab. No external asset fetch or custom asset loader was added.

## Verification

| Extracted-source or mocked presentation test | Executed assertions |
| --- | ---: |
| Registry, sizing, frame selection, nickname offset and reply visual budget | 318/318 |
| Character image fallback and preview lifecycle | 28/28 |
| Visual animation fallback and lifecycle | 82/82 |
| Header placement and unread badge | 24/24 |
| History rendering time slices and changed-epoch cancellation | 10/10 |
| Total | 462/462 |

The checks ran on Lua 5.4 with mock Roblox objects where required and mechanically adapted Luau compound assignments in the extracted UI blocks. These are not full Luau compilation, true Roblox execution, live asset retrieval, measured FPS improvement or Android UAT.

## Open acceptance

All five Android observations await retest on an authorized runtime. Native asset permissions/availability and actual client performance are not established by these tests. The HTTP 0 and attachment thumbnail reports remain separate pending issues. No release; Pre.6 and Pre.7 remain pending.
