# Arcsen RC.1.2.2 local image preview QA

**Version** · UIs 7.3.52-rc.1.2.2, Release Candidate

**Status** · Implemented and automatically verified on the QA branch. The owner reports 14 PASS, 0 FAIL and 1 PENDING (theme) for RC.1.2.1. RC.1.2.2 Mobile UAT and PC UAT remain pending. No live provider generation was run.

The verified starting commit was `b897c20a355b20254832dd84f69188c255596eb5`, with Arcsen.lua blob `940834e32f31668d58eb3013dbfa75d3ff37668a`. The only release target was `arcsen-chat-settings-qa`. The public `loadstring` branch was at `b83107df3ac7ba3396ff29b7f0ccf7043c271553`. [Starting commit](https://github.com/White-rbx/HealthBar-Remake/commit/b897c20a355b20254832dd84f69188c255596eb5) · [QA branch history](https://github.com/White-rbx/HealthBar-Remake/commits/arcsen-chat-settings-qa)

## Behavior and limits

| Area | RC.1.2.2 |
| --- | --- |
| Thumbnail preference | OFF at application start. The local File List toggle remembers its value across picker openings in the same running session. An enabled toggle only schedules image rows in the mounted page that intersect the visible portions of both scrolling frames. |
| Row layout | Thumbnails fit inside the 28-unit leading region. The Preview action is a separate sibling hit target, so tapping it does not select the file. Folder and non-image rows retain their file icons. |
| Explicit Preview | Available while thumbnails are OFF. A filename, local image and Close action use the existing Arcsen theme. Search focus is released when Preview opens. Close restores the folder, page, search, filter, selection, and inner and outer scroll positions. |
| Formats | PNG, JPEG and WebP with matching signatures and a 4 MiB file limit. The picker uses the existing supported image suffixes as presentation hints. Unknown and extensionless images can still be attached under the existing content-based rules. Host compatibility varies by format. |
| Failure handling | Loader unavailable, file inaccessible or deleted, oversized data, unsupported signature, invalid conversion result, and image-loading timeout leave a fallback. Background failures stay quiet. Explicit Preview shows a brief reason and keeps its filename and Close action. Image or generic file icons have a readable `IMG` fallback when the icon cannot display. |
| Work and cache | One local media operation at a time, including across picker sessions. Explicit Preview takes precedence over pending thumbnails. Successful asset handles are cached for up to 30 seconds and failures for up to 10 seconds, bounded to 24 entries per picker. Refresh clears the cache. Explicit Preview validates the current file again. |
| Time and lifecycle | An assigned image has up to 30 load checks at 0.1-second intervals. Preview also has a five-second end-to-end deadline. Page replacement, directory navigation, search, disabling thumbnails, closing Preview, changing chat or closing the picker invalidate obsolete results. |
| Attachment behavior | The 12,000-entry manifest ceiling, 16 rows per page, Manual Path, attachment quotas and provider checks remain independent. A failed image preview leaves attachment selection and validation available. |

`loadLocalAttachmentAsset` factors out the existing app-side asset loader used by the pending attachment chip and the attached-message renderer. The picker runs `AttachmentFiles.localImage` first to revalidate the authorized path, existence, size and image signature. For picker media the shared loader only accepts local `rbxasset://` handles. It rejects HTTP URLs and remote Roblox asset IDs returned by the host. Roblox supplies the native fit and load state used after assignment. [ImageLabel](https://create.roblox.com/docs/reference/engine/classes/ImageLabel) · [ScrollingFrame](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame)

The picker does not call any provider, use AI tokens or attachment quota, send image bytes, write to user files, submit messages, or add an API to the generated Lua sandbox. Thumbnail reads require an enabled preference and viewport eligibility. Preview reads follow an explicit action. Existing protected storage and containment checks apply to both. Arcsen's standard UI icons still resolve through Roblox's existing asset mechanism.

Hosts may lack the required APIs, return an unsupported asset handle, or fail to decode a valid image. The host `readfile` API can return the whole file before the size check. A host read or conversion already in progress cannot be safely cancelled from Arcsen and retains the single work slot until it returns. Closing the picker releases Arcsen-owned GUI, cache references, signals, and pending preview timers. Host-managed image memory and files remain under the host's control. No real-device performance or memory measurements were taken. Reliable image dimensions and file-size metadata are omitted from the UI.

## Executed verification

| Suite | RC.1.2.1 | RC.1.2.2 |
| --- | ---: | ---: |
| Luau viewport, Native rendering, prompt, transport and recovery | 494 | 494 |
| Settings and rendering compatibility | 68 | 68 |
| Legacy Native Math and UI | 156 | 156 |
| Legacy Workspace and History | 57 | 57 |
| Workspace Pre.40–42 and My Input | 133 | 133 |
| Layout and markup Pre.43 | 36 | 36 |
| Attachment File List, prompt integrity and preview | 59 | 94 |
| **Total** | **1,003** | **1,038** |

Whole-file `luau-compile Arcsen.lua` and `git diff --check` passed. The Core Prompt is byte-for-byte identical at **12,863 UTF-8 bytes**, with SHA-256 `3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2`. The production diff leaves Native/Intelligent UI, Generative UI, JSON Recovery, Math, LaTeX and sandbox policy code untouched. Existing simulated Ghosting coverage was rerun.

New tests use synthetic signatures, a controllable host loader, timed tasks and simulated GUI geometry. They show two on-screen images loading while other mounted rows remain untouched, a peak of one concurrent conversion, no duplicate conversion when scrolling back to a settled row, state preservation, timeout and cleanup, and a local fallback. Theme colors and keyboard focus are checked in the mock. These are app-behavior tests, with native decoding, touch and IME behavior still awaiting device checks.

### Changed files

- `Arcsen.lua` updates version/changelog, reuses the existing local attachment asset loader, adds picker image validation, and extends the existing Attachment Picker.
- `tests/arcsen-rc122-image-preview.luau` adds loader, request lifecycle, layout and cache fixtures. `tests/run-arcsen-rc12-attachments.py` runs them and checks Core Prompt integrity and media call boundaries.
- `tests/arcsen-rc12-attachments.luau` updates compact viewport height expectations. `tests/arcsen-rc1-rendering.luau` and `tests/run-arcsen-pre4520.py` update version checks.

## Mobile owner acceptance checklist

1. Start Arcsen and open File List. Confirm RC.1.2.2 and icon-only rows with Image Thumbnails OFF. Toggle ON and verify visible PNG, JPEG and WebP fixtures fit without overlapping names or actions.
2. Open Preview with thumbnails OFF. Check theme, filename, close control, and image fit in landscape and a smaller window. Repeat while the search keyboard is open.
3. Select a different attachment, scroll, then preview without tapping Select. Verify folder, page, search, filter, selection, and scroll position return unchanged.
4. Use corrupted, oversized, missing and unsupported image fixtures. Confirm the fallback remains readable and background thumbnails stay quiet. Confirm Preview works or fails independently of Attach.
5. Scroll rapidly, change page and search, and switch folders during loading. Confirm no stale previews appear. Replace an image, use Refresh, and verify the current file is checked.
6. Close Arcsen or switch chats with Preview open. Reopen and check that there is no attached file or quota change from the preview. Reuse existing attachments and long chat history to check Clear Input, scroll stability, and Ghosting.
