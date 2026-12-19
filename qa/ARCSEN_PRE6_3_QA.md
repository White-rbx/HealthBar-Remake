# Arcsen — Pre.6.3 Local Tools UX & Commands

QA branch: `arcsen-chat-settings-qa`; source `b719e7a466d6d9e588b97769f119805c1f1c040f`.
Baseline: Pre.6.2 `8a95917e5793929d49132089c12b4097456a6eb0`.

## Delivered

- Settings > Tools groups Learning Lab (including Saved Projects), Image Asset Preview, Audio Asset Player and Native Tools.
- Six exact local commands: /cal, /music, /asset, /help open a single disposable native tool drawer in the chat viewport; /lab and /projects navigate to the existing grouped Settings panels. Commands are intercepted before provider configuration, quotas and requests. /cal also accepts an arithmetic expression. Known non-calculator commands with arguments produce local guidance. Unknown inputs follow the previous chat behavior; HereChat, editing and policy checks are preserved. Existing attachments are never silently removed.
- Bounded arithmetic parser and native keypad: decimal arithmetic, parentheses, exponent, modulus, clear/backspace, result or validation message. No arbitrary execution, variables, functions or provider use.
- Composer suggestions for slash prefixes; tapping fills the composer, never sends automatically. Hidden for edits, HereChat, restricted or busy chats, or a visible local tool.
- Compact audio transport row, shared playlist, directly selectable rows, native tap-to-seek progress bar and numeric fallback, compact cycling volume/speed, same native loudness history. Both Settings and Chat reuse the same player builder with explicit single-sound ownership; closing/switching destroys the owned Sound. User-entered permitted Roblox audio assets only.
- Saved Projects direct-select scrolling list and compact navigation. Existing safe model data validation, session boundaries, text import/export and confirmed deletion unchanged.
- Existing native permissions/revocation and local reset preserved. No added live URLs, external downloads, environment inspection, camera access, provider/transport changes, or public-release update. Existing CharacterArt, LearningModels and Personalization code sections compare equal to the baseline.

## Executed QA (source/extracted mock)

| Suite | PASS |
|---|---:|
| Character registry and packs | 487 |
| Gesture and animation | 71 |
| Image buffer | 68 |
| Character settings | 110 |
| Status/Boop audio | 120 |
| Existing Learning Lab pure models | 65 |
| Project data | 103 |
| Native scopes/owned registry/playlist | 86 |
| Project and image UI callbacks (adapted native row harness) | 51 |
| Playback, permissions and reset UI (adapted compact-control regression) | 122 |
| New arithmetic and command parsing | 85 |
| New chat UI, keypad, suggestions, direct selection, seek, media cleanup, local route/guard assertions | 83 |
| **Total** | **1,451** |

168 new arithmetic/command UX assertions. Existing affected UI tests were adapted to the new compact controls, rather than counting unexecuted old tests. Lua 5.4 with mechanically normalized compound assignment syntax and mock native objects; no full Luau compile, actual Android UI/asset playback, or live provider test. Immutable source readback matches the committed source.

## Android checks pending

- Type / and partial prefixes, choose a suggestion, send /help and /cal 2+3*4; exercise keypad and Close.
- /music: add permitted numeric Audio Asset IDs, directly select tracks, play/pause/stop/seek with progress bar, cycle volume and speed; use export/import. Switch chat, close drawer or open Settings; no orphan audio.
- /asset: enter permitted numeric Image Asset ID, observe native load status and close/revoke.
- /lab and /projects: correct grouped Settings destination and direct project selection with saved model paused.
- Repeat with attachments, HereChat, edit, policy restrictions, and existing Welcome Mascot/Pet/Boop. Do not treat mock PASS as physical UAT.
- Whole Pre.6 roadmap remains partially supported; live connectivity, external transfer, filesystem, arbitrary environment/camera capabilities and full physical acceptance remain outside this source increment.
