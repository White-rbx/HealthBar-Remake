# Arcsen — Pre.6.1 supported native source QA

Branch: `arcsen-chat-settings-qa`. Source commit: `0d5a58c2b1b441f4f6bb88e6c50642a48291f2ef`.
Starting checkpoint: `2920fe55e948be2ff1c43f3f3ba5c7eb92f9c6bb`.
Roadmap: feature registry at `73f2d5673111986b155ad10dd6773e76760a0849`; Pre.6 comprises 14 features / 67 requirement records. This is a partial, bounded increment, not a complete Pre.6 acceptance.

## Implemented

- F34 partial: session-local Learning Lab projects (32 entries), explicit save/open paused, name/model search, sorting, previous/next selection, rename, duplicate, two-step delete, date and descriptor byte count, strict ARC-LAB/1 manual-text import/export. Only three known offline models, quantized time, allowed parameters and bounded names; imports are inert descriptors, never executable. No persistent storage, arbitrary file access, generated code/UI project imports or provider calls.
- F16 partial: direct user-entered platform-permitted numeric Image Asset ID preview in Settings, ScaleType.Fit, native IsLoaded status, pending timeout, clear on close and destroy, stale callback guard. No asset search, downloads, custom asset paths, music, video, or external connections.
- Prior character, sound and Personalization source sections are unchanged. Owner reported the Pre.5.9 click sound worked on Android; no new device results implied.

## Source regression evidence

| Executed assertions | Result |
|---|---:|
| Character registry and pack checks | 487 |
| Playback and gesture checks | 71 |
| Image buffering checks | 68 |
| Character Personalization controls | 110 |
| Status and audio lifecycle | 120 |
| Existing educational model assertions | 65 |
| New project data validation, CRUD, order and transfer round trip | 103 |
| New actual extracted Learning Lab project and preview UI callbacks | 51 |
| Total | **1075 PASS** |

All tests use extracted source under Lua 5.4, with mechanical compound-assignment normalization and mock engine objects for UI. No full Luau compilation, physical Android test or live asset request was performed. Source blob read back by immutable commit exactly matched the submitted source.

## Android UAT: pending

- Learning Lab: choose a model and parameter, play, pause, save a named snapshot. Change model/parameter and open saved project; verify exact restored time and paused state.
- Search, sort, previous/next, rename, duplicate, export descriptor, import, and two-step delete; confirm invalid descriptor rejected. Projects are session-only; exported text can be manually copied.
- Image Asset Preview: enter a permitted asset ID; check image Fit and native loading indicator. Try invalid input, clear, hide/reopen and check for stale status.
- Regression: Welcome Mascot Boop, existing Pet/gradient, and Chat History. No claim of current HTTP 0 or attachment thumbnail fix.

## Unchanged / outstanding

F05–F15 and F17 have not been changed or accepted in this increment. F16 and F34 remain partial. The supported-only boundary excludes broader live environment inspection, camera access, arbitrary execution, unauthorized storage or download, permission expansion, and unrequested network connectivity. No Loader, public release branch, transport, provider, or authorization behavior was modified.
