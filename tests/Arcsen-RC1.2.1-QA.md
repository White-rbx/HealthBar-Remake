# Arcsen RC.1.2.1 File List hotfix QA

**Version** · UIs 7.3.52-rc.1.2.1, Release Candidate

**Status** · Implemented and automatically verified. Mobile and PC UAT for this build remain pending. The owner's RC.1.2 screenshot is pre-fix mobile evidence. No live provider generation was run.

## Scope and baseline

The verified QA head was `a33bdb0816b78a7f8ac1a03d0d509251ae525656`, with Arcsen.lua blob `d5ab071f19573b1b634cacf0ac388160a9cdce93`. RC.1.2.1 is one File List hotfix on `arcsen-chat-settings-qa`. Public `loadstring` was at `b83107df3ac7ba3396ff29b7f0ccf7043c271553`. [Starting commit](https://github.com/White-rbx/HealthBar-Remake/commit/a33bdb0816b78a7f8ac1a03d0d509251ae525656) · [QA branch history](https://github.com/White-rbx/HealthBar-Remake/commits/arcsen-chat-settings-qa)

The Core Prompt matched the baseline byte for byte at **12,863 UTF-8 bytes**. Its SHA-256 is `3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2`. The production diff is confined to version metadata, attachment input, and attachment payload validation. Native UI, Generative UI, response routing, JSON Recovery, provider configuration, Math and LaTeX code retain their RC.1.2 source.

## Findings and implementation

| Area | Confirmed RC.1.2 behavior | RC.1.2.1 |
| --- | --- | --- |
| File row | The owner screenshot shows folder icons over their names. Source used text directly on a button with an overlaid icon and a padding object. | Uses the My Input pattern. `FileRow` has empty direct text and separate `RowIcon`, `Title`, `Type`, and `State` children, with one activation target. Left, center and right regions have explicit bounds. |
| Theme and navigation | The screenshot shows wide uniform buttons, small labels and a fixed 116-unit selection footer. | Reuses Arcsen's text, panel, button and version-accent colors. Larger row text, compact back/close/refresh controls, a Workspace shortcut, truncated breadcrumbs, separate search and category controls, and a primary Attach action. |
| Selection and pagination | Fixed blank space before selection and a full row rebuild and scroll reset on each selection change. | Footer uses 69 logical units plus 27 per selected file. The file list takes the rest. Selecting or deselecting updates existing rows and preserves scroll. Page arrows and Attach expose disabled states. Compact viewport fallback accounts for UIScale. |
| Directory limit | Only the first 1,500 host entries were considered. Later entries were permanently omitted. | Processes up to 12,000 entries from one immediate directory, yielding after each 128 inspections. The mock reached all 1,515 files via 95 pages and located files beyond the old cutoff by search. An extreme 12,001-entry fixture retained 12,000 and reported an incomplete manifest. The independent legacy filename search retains its 1,500-entry and eight-level budgets. |
| Entry handling | Case-insensitive deduplication merged distinct files on case-sensitive hosts. Failure to classify folders omitted lines. Some ordinary words containing a protected substring were hidden. | Keeps exact normalized paths, sorts folders first with a deterministic case tie-breaker, handles sparse lists and supported relative path forms, uses file metadata if directory metadata fails, and shows incomplete status when classification or containment is uncertain. Sensitive path words and protected storage stay excluded. General words such as `Tokenization.md` can appear. |
| Eligibility | The default picker marked unknown types unsupported and ingestion rejected them before any explicit read. | All Files starts unfiltered. Unknown and extensionless files get a generic label and can be selected. Text, code, data, images, documents, audio, video and archive hints are for presentation. File List and Manual Path both confirm through `AddSingleInputFile` and classify the actual content. |

The reported device inventory was not collected for privacy. The exact missing entries on that device, the host's path representation, and its handling of unavailable permissions remain unverified. Absolute paths and ambiguous paths are excluded when the host provides no trusted workspace-relative identity. The picker neither infers a device root nor broadens permissions.

### Content, provider compatibility, and privacy

- Valid UTF-8 text and code can be attached with a known extension, an unknown extension, or no extension. Control bytes and invalid UTF-8 are rejected. Retained text is capped at the existing 30,000-byte context prefix with its truncation notice. The host read and UTF-8 check cover the source file before the prefix is taken. Credential patterns are checked on the retained text.
- PNG, JPEG, WebP and PDF use their existing signatures and 4 MiB per-file limit. Accepted media metadata is checked against the bytes again before the payload is built. An image or PDF file with an invalid advertised signature gives a clear error. DeepSeek remains text-only through this adapter, and the OpenAI Chat Completions adapter does not accept PDF. Claude and Gemini use their existing capability-dependent attachment paths.
- Audio, video, archives and other unsupported binary formats remain visible. They can be selected for an explicit compatibility check and receive an explanation when rejected. The picker never extracts archives, invokes executable content, or rewrites user files.
- Workspace discovery is local. Listing, filtering, selection and navigation make no provider calls or attachment-quota charges and read no file contents. Attach reads only confirmed selections. Existing submission-time quota accounting retains three pending files per request and 15 submitted files per 30 minutes. Confirmed attachments survive Close, Cancel and Clear Input.
- Shared scope rules reject absolute paths, traversal, protected internal storage, hidden paths and credential-related entries. Attachment-specific normalization preserves leading spaces supplied by the host and rejects ambiguous trailing dots/spaces. Case-distinct attachments require the host's enumeration to verify both spellings before any case-only duplicate can be accepted. Alias paths otherwise remain blocked.
- Picker ownership continues to track the active chat, message edit and pending attachments. Closing or changing owner invalidates callbacks and releases the picker Instances. Unsupported or stale selections do not erase successful attachments.

### Host and performance limitations

The host can return a complete directory table in one call. Arcsen coalesces navigation into one worker and bounds its own inspection and mounted rows. It cannot cancel a host call already underway, obtain a true continuation page from a host that does not provide one, or detect entries omitted by the host itself. After the 12,000-inspection ceiling, the picker explicitly reports an incomplete listing and retains Manual Path. Search folds ASCII case and matches Unicode filenames by their UTF-8 text. No Unicode-wide case-folding service is required. Unknown folder metadata may leave an entry visible as a generic file and require Manual Path.

Simulated browsing processed 1,515 entries with up to 16 file-row hit targets per page and no file-content reads. Search and filters reused the manifest. Confirmation of one file read that one file. Selection reused the visible row Instances. Short-screen, wider-window and UIScale logic were simulated. Device frame timings, heap use, actual touch scrolling, soft-keyboard occlusion and Ghosting are pending device verification.

## Executed regression

| Suite | RC.1.2 baseline | RC.1.2.1 |
| --- | ---: | ---: |
| Luau viewport, Native rendering, prompt, transport and recovery | 491 | 494 |
| Luau settings and rendering compatibility | 68 | 68 |
| Legacy Native Math and UI | 156 | 156 |
| Legacy Workspace and History | 57 | 57 |
| Workspace Pre.40–42 and My Input | 133 | 133 |
| Layout and markup Pre.43 | 36 | 36 |
| File List, attachment validation, and prompt integrity | 24 | 59 |
| **Total** | **965** | **1,003** |

Whole-file `luau-compile Arcsen.lua` and `git diff --check` passed. The Core Prompt integrity check is source-level. The GUI and filesystem validation use deterministic fixtures for production Luau functions and simulated Roblox services. No private user files or credentials were used in automated tests. The provider checks use production payload construction with synthetic media and no network inference.

### Changed files

- `Arcsen.lua` updates version/changelog, attachment-specific path normalization, `AttachmentFiles`, `GetAttachmentInfo`, `ScanAttachFiles`, `AddSingleInputFile`, Manual Path, media revalidation, and `AttachmentPicker`.
- `arcsen-rc12-attachments.luau` and `run-arcsen-rc12-attachments.py` retain and expand file, picker and lifecycle coverage. `run-arcsen-pre44.py` extends media transport coverage.
- `arcsen-rc1-rendering.luau` and `run-arcsen-pre4520.py` update the version checks. This report records verification and owner acceptance steps.

## Mobile owner acceptance

1. In landscape and a narrow window, open Attachments → File List. Check that icons, names and right-hand status stay separate, long names truncate, and rows feel consistent with My Input.
2. Verify Workspace opens at the authorized root. Check Back at root, nested folders, path truncation, Refresh, and search with the keyboard open and closed. Keep Attach and Manual Path reachable.
3. Check files with spaces, Thai names, uppercase and unknown extensions, and no extension. Use a directory over 1,500 entries to check that later files are reachable and the list stays responsive.
4. Switch filters and return to All Files. Select across folders and pages, remove selections, and check that the selected area grows only as required. Leave two confirmed files pending and confirm that only one slot remains.
5. Attach a valid UTF-8 unknown-extension file and test a separate unsupported archive. Check the specific notification, partial success and Manual Path fallback. Confirm browsing alone leaves usage unchanged.
6. Close or switch chats during listing, then reopen the picker. Check that unconfirmed selections are discarded and confirmed attachments survive Cancel and Clear Input.
7. Reuse a long History response containing Intelligent UI and LaTeX. Check rendering, variant switching, long-composer scrolling and any Ghosting symptoms.

PC UAT remains pending. Repeat the same small fixtures with mouse, keyboard and window resizing before recording platform acceptance.
