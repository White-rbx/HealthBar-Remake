# Arcsen RC.1.2.3 QA and owner acceptance

**Version** · UIs 7.3.52-rc.1.2.3, Release Candidate
**Status** · Implemented and automatically verified. RC.1.2.3 Mobile and PC UAT are pending.

The verified starting commit was `51642101f6bba6d3df6f68abb1036767dd0c8659`, with Arcsen.lua blob `cb2fcb529ccd0705c808cc39c3d4edfb79cbb297`. Its retained regression logs and QA report show **1,038** passing checks. The owner reported 14 passes, 0 failures and theme compatibility pending for RC.1.2.1. The new screenshot supplied evidence of the pre-fix My Input position at UIScale 0.5. [Starting commit and prior QA](https://github.com/White-rbx/HealthBar-Remake/blob/51642101f6bba6d3df6f68abb1036767dd0c8659/tests/Arcsen-RC1.2.2-QA.md) · [QA branch history](https://github.com/White-rbx/HealthBar-Remake/commits/arcsen-chat-settings-qa)

## My Input placement

`ComposerEditor.position` previously took `chat.AbsoluteSize` in screen pixels and combined it with composer offsets already expressed in logical units. Assigning that result to the menu's `UDim2` offsets applied UIScale to the screen-sized term a second time. Because the menu uses `AnchorPoint = (0, 1)`, both its bottom and right edge shifted toward the top left. Roblox defines UIScale as a multiplier on its parent's absolute size and child UI. [Roblox UIScale reference](https://create.roblox.com/docs/reference/engine/classes/UIScale)

| Calculation | Previous | RC.1.2.3 |
| --- | --- | --- |
| Space available | Used raw absolute width and height directly. | `ComposerLayout.apply` computes logical size as absolute size divided by effective `LayoutUnits.scale(chat)` once. |
| Menu bottom | `absoluteHeight + composerOffset - 4`, then scaled again by the parent. | Derives composer top from logical height and the same offset used to position the composer. Clamps menu bottom to the viewport while keeping a four-unit gap. |
| Menu right edge | `floor(absoluteWidth) - 5`, with Options width deducted when shown. | Uses logical width, keeps the five-unit edge inset and deducts the logical Options width plus a five-unit gap when side by side. |
| Menu height | Clamped using values from different coordinate spaces. | Clamped to the logical space above the composer, up to 336 units, accounting for the attachment strip and Options. |

For a logical 360 × 600 chat scaled to 0.5 and a 50-unit composer, the old menu bottom was `(300 − 50 − 4) × 0.5 = 123` screen pixels below the chat top. The corrected bottom is `(600 − 50 − 4) × 0.5 = 273`, two screen pixels above the actual composer top at 275. The old right edge was 87.5 screen pixels from the left, and the corrected edge is 177.5 in a 180-pixel-wide chat.

Existing geometry invalidation processes movement, size, keyboard, and composer changes. My Input uses the same menu instance and keeps draft source, formatting and selection. With both menus open, wide layouts remain side by side. Narrow layouts stack the panels when height permits. In a very short chat, Options stays hidden until My Input closes.

## Automatic local thumbnails

- Eligible PNG, JPEG and WebP rows use the leading 28 × 28 region for a fitted thumbnail. The separate enable toggle was removed, returning 29 logical units to File List. The leading fallback icon remains visible until the image loads. Non-image rows retain their original file-type icons.
- The existing independent Preview action enlarges the image using `ScaleType.Fit` and leaves selection, attachments and quota alone. Close returns to the same folder, page, query, filter, selections and scroll positions. The action uses the maximize icon if registered or the existing image icon with text fallback.
- Only visible rows in the mounted page can queue thumbnails. One media worker runs across picker sessions. The 24-entry cache retains positive results for up to 30 seconds and negative results for up to 10 seconds. Refresh invalidates the cache. Permission, closed views, obsolete rows and changed navigation suppress stale results.
- The explicit Preview rereads and validates the authorized file. It reuses a live cached asset only after its bytes match the cached SHA-256. If the Roblox hashing method is unavailable, it uses the existing local conversion path after validation. It retains no raw file contents in the cache. [Roblox EncodingService reference](https://create.roblox.com/docs/reference/engine/classes/EncodingService)
- Existing 4 MiB validation, three-second image-load polling and five-second explicit Preview deadline remain. Failed thumbnails remain quiet. Preview shows a reason and a fallback image icon or readable text. The existing 12,000-entry listing ceiling, file filters, pagination, quotas, pending chips, Manual Path, and attachment security remain in place. Source checks found no added network, write, execution, provider or quota call in the media path.

A host read or conversion already in progress can keep the worker occupied until it returns. The app cannot force-cancel it or clear host asset memory. Host decoding and URI reuse behavior can differ. Refresh is the supported way to revalidate already displayed thumbnails after an external file change. The test environment supplied mock decoding and geometry. Actual touch, IME, theme and rendering behavior still need device UAT.

## Executed verification

| Suite | RC.1.2.2 | RC.1.2.3 |
| --- | ---: | ---: |
| Native rendering, transport, viewport and Ghosting | 494 | 494 |
| Settings and rendering compatibility | 68 | 68 |
| Legacy Math and UI | 156 | 156 |
| Legacy Workspace and History | 57 | 57 |
| Workspace and My Input | 133 | 148 |
| Layout and markup | 36 | 36 |
| Attachment File List, prompt and image lifecycle | 94 | 99 |
| **Total** | **1,038** | **1,058** |

Whole-file `luau-compile Arcsen.lua` and `git diff --check` passed. Core Prompt is byte-for-byte unchanged at **12,863 UTF-8 bytes** with SHA-256 `3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2`. Native/Intelligent UI, Generative UI, JSON and recovery, Math, LaTeX and provider configuration are outside the diff.

Geometry fixtures exercise scale 0.5, 0.75, 1.0, 1.25, nested 0.6, changing live scale, layout containment, keyboard insets, the attachment strip, and composer resizing and formatting. Media fixtures exercise bounded visibility, one concurrent conversion, cache eviction, unchanged and changed file preview, placeholder state, pager/search/navigation cancellation, failures and cleanup.

## Changed files

- `Arcsen.lua` changes `ComposerEditor.position`, `ComposerLayout.apply`, `AttachmentFiles.localImage`, and the existing `AttachmentPicker`.
- `arcsen-pre4510-editor.luau` and `run-arcsen-workspace-pre40-42.py` exercise production layout and invalidation. Image-preview and attachment fixtures cover automatic loading, the reclaimed space and cache behavior. Version checks and this report record the release candidate.

## Mobile owner checklist

1. Open a folder with PNG, JPEG and WebP fixtures. Confirm the image appears in the existing icon region automatically, fits without cropping, and never overlaps the name. Check missing and corrupted images leave a readable fallback.
2. Use Preview to enlarge an image. Close it and verify the folder, search, filter, page, selection and scroll return unchanged. Confirm no attachment or quota change.
3. Scroll a large image directory and change page, search, or folder during loading. Check responsiveness and that stale images never appear.
4. Open My Input, change UIScale from 1.0 to 0.5 and back, and try an intermediate and a larger scale. Move or resize the window, then open the keyboard and expand the composer. The menu should stay just above the input.
5. Open My Input and Options together on wide and narrow layouts. Check that no panel overlaps the other. With a very short window, close My Input to reveal Options again.
6. Repeat with pending attachments and formatted draft text. Check the active selection, Clear Input, themes, and the historical Ghosting symptom. Record device evidence separately from automated results.
