# Arcsen — Pre.6.2 supported-native completion checkpoint

Source commit: `8a95917e5793929d49132089c12b4097456a6eb0`. QA branch: `arcsen-chat-settings-qa`.
Baseline: Pre.6.1 `0d5a58c2b1b441f4f6bb88e6c50642a48291f2ef`.
Roadmap source: `73f2d5673111986b155ad10dd6773e76760a0849`, 14 Pre.6 features / 67 original requirement records. This checkpoint completes the bounded native-tool increment, not every original Pre.6 requirement.

## Implemented

- Audio Asset Player: manually selected permitted numeric Roblox Audio Asset IDs, 16-track session playlist, title, previous/next, Play/Pause/Resume/Stop, seek, 0–50% volume, 0.5–2x speed. One owned Sound instance; no automatic playback on selection/import. Native IsLoaded observation and bounded pending timeout; native PlaybackLoudness history (not actual sample waveform or frequency spectrum). Explicit validated text import/export, duplicate rejection and atomic append.
- Exact /music command in normal AI chat opens the native player in Settings before API configuration/attachment quota/provider code. It is not sent to the provider; attachments are not silently discarded. HereChat and editing paths remain unchanged. The command is a Settings shortcut, not inline chat rendering.
- Native Permissions for image preview, audio playback and owned UI inspection only. Revocation clears active previews/playback. Closing Settings explicitly cancels owned media and armed destructive confirmations even when the Settings animation does not change Visible.
- Owned UI Inspector: explicit registration of only Arcsen-created Learning Lab, project, image and audio surfaces; bounded hierarchy, expand/collapse, paging, search, safe class metadata and dimensions/visibility, selected-class icon. Registry sealed after construction, no Workspace/services enumeration, raw Instance exposure, user text/property export or external transfer.
- Danger Zone · Local Reset: disabled by default, enable + first press + confirmation, disarm on close; clears only session Learning Lab saved projects and playlist and revokes the three scoped native tool permissions. Does not clear chats, device files, existing AI permissions or provider settings.
- Existing Boop, Pet, Character Personalization and LearningModels source sections verified unchanged. Pre.5.9 click sound previously reported working on Android.

## Requirement-group disposition

| Original feature | Pre.6.2 status |
| --- | --- |
| F05 Sandbox | Partial: separate native permission management; existing AI sandbox/migration unchanged |
| F06 URL Connection | Not implemented: no new live URL transport |
| F07 Dynamic URL Authorization | Not implemented: no authorization for external URLs or redirects |
| F08 Connection Manager | Not implemented for network; native preview revocation only |
| F09 Open Explorer | Owned Arcsen UI only; no live Workspace/Service inspection |
| F10 Engine API Registry | Partial curated safe class metadata; no arbitrary reflection or executor metadata |
| F11 Instance Icons | Partial known owned classes via existing icon resolver |
| F12 Native UI Explorer | Partial owned UI page, not general-instance explorer |
| F13 Allow Cam | Not implemented: no live camera access |
| F14 Cross-Sandbox Permission | No permission escalation or cross-sandbox execution introduced |
| F15 Allow Download File | Not implemented: no filesystem or remote download access |
| F16 Multimedia | Partial native permitted image/audio previews, local playlist and /music; no external asset search/download, video, waveform/spectrum |
| F17 Danger Zone | Bounded local reset and revocation; no high-risk capabilities |
| F34 Saved Projects & Files | Partial session offline model projects and playlist with manual validated descriptors; no filesystem/persistent generated project storage |

## Executed tests

| Test suite | PASS |
| --- | ---: |
| Character registry/packs | 487 |
| Character gesture/playback | 71 |
| Image buffering | 68 |
| Character settings | 110 |
| Status and Boop/audio lifecycle | 120 |
| Original Learning Lab pure models | 65 |
| Session project data | 103 |
| Saved project + image preview UI | 51 |
| Native scope / owned registry / playlist data | 86 |
| UI callbacks / exact local command routing / permissions and local reset | 130 |
| **Total** | **1,291** |

Executed in Lua 5.4 with extracted implementation source and mechanical Luau compound assignment conversion; mocked engine objects, native Sound state, timing, UI callbacks and local command/provider sentinel. No full Luau compile, actual native asset playback, live provider call or Android UAT. Immutable source readback exactly matched the committed source.

## Android UAT (pending)

1. Type /music in normal AI chat without attachments. Settings opens Audio Asset Player; no AI request. With attachments, command is rejected without dropping them.
2. Add permitted audio asset, play, pause, resume, seek, change volume/speed, stop, change track. Check no overlap between preview tracks and no playback when opening/importing a playlist. Loudness history reflects native playback only.
3. Close Settings and reopen, disable audio permission, hide main window: owned Sound stops and is destroyed. Image preview also clears on close/revocation.
4. Native Tools > Owned UI Inspector: expand Learning Lab, search Audio status, inspect bounded metadata; disable Inspector and ensure details clear.
5. Save a disposable model snapshot and playlist, enable local reset, press Reset and confirm. Verify first press does not delete, leaving Settings disarms, confirmation deletes only native session data and revokes native tool permissions.
6. Re-enable native permissions and confirm Saved Projects, image preview, Mascot/Pet Boop, and previous chat behavior still operate. HTTP 0 and attachment thumbnail still require separate device acceptance.

Release and full Pre.6 acceptance remain pending. No existing transport/provider/loader/external authorization behavior changed apart from the exact user-initiated local /music shortcut.
