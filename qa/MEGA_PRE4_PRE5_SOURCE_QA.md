# Arcsen — Pre.4.1–Pre.5.1 bounded source QA

Date: 2026-12-18 (Asia/Bangkok). Branch: `arcsen-chat-settings-qa`.
Base source: `03fff9c6f3b8f6dcb9ec2a488e42b25c5d7a1f93`.
Roadmap authority: `qa/MEGA_UPDATE_FEATURE_REGISTRY.csv` at `73f2d5673111986b155ad10dd6773e76760a0849` (35 features / 176 requirements).

## Source checkpoints

| Version | Commit | Blob |
| --- | --- | --- |
| Pre.4.1 | 37c6bc8a2bc4c4e9372738449e54f7aaa65dabcd | 26b70a9bfc8efea350498b7973b636897809adfa |
| Pre.4.2 | 29009e8e53c81ae09cbecaca7fa6526eb1f8c956 | 42daccdf769a7cbfefa6dd19c316ee400d091e5e |
| Pre.5.1 | 02be3c12cea6808f14458f2efdf33e220caad862 | 74db22dbb96350d2a79033c42969e9d3124539a6 |

All three source files were fetched back by immutable commit and compared exactly with the submitted text. QA branch only; no release or public main-branch update.

## Implemented scope

- F23 (partial): exact owner-supplied animation registry recovered from `arcsen-modular-qa/ArcsenModularQA/src/Animation/AnimationRegistry.lua` (56 unique IDs, 60 references, 16 actions); static Idle display in Welcome and beside the latest assistant response, responsive sizing, loading fallback and personalization settings.
- F24 (partial): explicit, bounded local selection and playback preview for existing Mascot/Pet actions, animation preference and Lucide rotation in the preview. Custom animation editing, pack management and live character action animation are not accepted.
- F33 (partial): offline Learning Lab in Settings, with ideal small-angle pendulum, ideal spring and sine-wave models, selectable parameters, Play/Pause/Reset and bounded local visualization. No game physics integration, chat command, 3D simulation, medical model or live provider call.

## Executed QA

Extracted source was run under Lua 5.4 for pure model assertions and mocked UI-object lifecycle checks. Luau compound assignments in the extracted UI blocks were mechanically adapted for Lua 5.4; the repository source was not translated. Tests do not establish actual Roblox runtime, asset availability, Android layout or executor compatibility.

| Test group | Result |
| --- | ---: |
| Registry, variants, bounds and responsive sizing (Pre.4.1) | 276/276 |
| Pre.4.2 repeat plus deterministic preview clock | 294/294 (18 new) |
| Mocked animation preview, stop/reset, fallback, visibility and destruction | 22/22 |
| Pre.5.1 deterministic learning models, bounds and periods | 65/65 |
| Mocked learning lab UI lifecycle, parameter changes, pause/reset and destruction | 25/25 |
| Distinct assertion count across these source checks | 406 |

No physical Android acceptance, full Luau compilation or live HTTP request was run. Prior device reports of HTTP 0 and attachment thumbnails are not claimed resolved.

## Roadmap gates

- Pre.4: partial, source evidence only. Full custom animation editor / animation pack management pending.
- Pre.5: partial, source evidence only. Remaining 2D learning scenarios and medical simulation pending.
- Pre.6: not implemented or accepted in this bounded source cycle. Sandbox, connection, environment explorer and download permissions remain unchanged.
- Pre.7: not implemented or accepted in this bounded source cycle. No live web search, URL retrieval or external provider integration introduced.
- Do not label the candidate Pre.7 or release-ready. Latest source version is `UIs 7.3.52-rc.1.3-pre.5.1`. Preserve existing feature registry, previous UAT evidence and pending acceptance states.
