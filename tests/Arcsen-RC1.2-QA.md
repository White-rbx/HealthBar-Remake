# Arcsen RC.1.2 QA and owner acceptance

**Version** · UIs 7.3.52-rc.1.2
**Status** · Implemented on the QA branch. Automated QA passes. RC.1.2 Mobile UAT, PC UAT, and live provider verification are pending.

The verified starting point was RC.1.1 at commit `81cc519ac6f03d4cf2ceae033c4438a9d6f90794`. Its tree was `9a4dc504a1d411a21dae8de0c2df97b71e77fb12` and its Arcsen.lua blob was `f3cf6a4dc4866a0a8d79383e1fd29c2b1b659883`. RC.1.2 is a single QA-only change. The production branch is outside the release scope. [Starting commit](https://github.com/White-rbx/HealthBar-Remake/commit/81cc519ac6f03d4cf2ceae033c4438a9d6f90794) · [RC.1.2 QA branch history](https://github.com/White-rbx/HealthBar-Remake/commits/arcsen-chat-settings-qa)

## Findings and changes

| Confirmed in RC.1.1 | RC.1.2 behavior |
| --- | --- |
| Ordinary turns received the Native guide when New AI Response was on. | `GetResponseRoute` and `BuildSystemPrompt` keep greetings, reactions, facts, calculations, explanations, and explicit prose requests on the ordinary route without detailed descriptor instructions. |
| `Calculator` and `Make a calculator` produced different Native intents and prompt compositions. Thai static pie requests selected an unnecessarily broad profile. | Equivalent calculator requests use the same composition intent and Calculated Panels schema. Thai and English pie and interactive table requests use their focused profiles. Explicit mixtures use Combined. Context can retain the prior focused calculator for a targeted revision. |
| Some focused guides omitted useful dependencies. | `Workspace.nativeReference` supplies the corresponding state, expression, condition, layout, and chart sections where applicable. The Core Prompt keeps universal capability awareness. The wire, permissions, and full guides remain compatible. |
| A malformed Native block could reject an otherwise useful reply. The old partial path depended on a narrow plot condition. | `ProtectNativeResponse` and `ResolveUIResponse` keep independently validated Native blocks and display-only prose, including eligible output cutoffs. Damaged-only output, unknown markers, permission violations, exceeded response budgets, and invalid required Generative or 3D output still fail. |
| Several provider endings yielded generic failures. A preview or standalone chart mounting exception could interrupt the surrounding render. | Provider adapters distinguish refusal, truncation, and empty output. The active chat receives sanitized notifications and Retry feedback. An individual preview/chart mount exception yields a local `RENDER_ERROR` and leaves adjacent content visible. |
| Clear Input lived in the composer options menu. Manual Path was the only way to add a local file. | My Input places Clear Input after Paste. Its editor reset clears text and formatting and preserves pending attachments and saved data. Attachments adds a local File List alongside Manual Path. |

The checks traced intent and context through route, profile, system prompt, payload construction, provider completion classification, marker and JSON processing, schema and references, mounting, diagnostics, recovery, and Retry. Live model choice, provider-side reasoning or length behavior, and the frequency of the owner's previous intermittent errors remain hypotheses without live traces. The Luau Math renderer is outside this change. Existing Markdown and Math coexistence, legacy rendering, appearance settings, Ghosting protection, History, bookmarks, variants, 3D lazy lifecycle, and permission rules remain covered by earlier regression fixtures.

### Prompt comparison

UTF-8 byte counts were taken from the actual RC.1.1 source and assembled prompts, using the same local Luau harness for both versions with Native enabled and the same settings. Scope is the system prompt, including the current task text. Conversation history, attachments, provider message envelopes, and tokenizer-specific overhead are outside these counts.

| Prompt or request | RC.1.1 bytes | RC.1.2 bytes | RC.1.2 profile |
| --- | ---: | ---: | --- |
| Core Prompt | 12,879 | 12,863 | Universal |
| Native compact guide | 2,581 | 2,365 | Native only |
| Full Native schema guide | 11,092 | 11,092 | Source for focused or Combined selection |
| Generative guide | 18,765 | 18,765 | Generative only |
| Hi | 16,549 | 13,897 | Standard |
| 8 + 2 | 16,552 | 13,900 | Standard |
| Calculator | 30,361 | 24,314 | Calculated Panels |
| Make a calculator | 32,322 | 24,321 | Calculated Panels |
| Make a calculator with two numeric inputs and local arithmetic | 32,367 | 24,366 | Calculated Panels |
| เครื่องคิดเลข | 30,390 | 24,343 | Calculated Panels |
| Pie chart | 19,478 | 19,246 | Static Displays |
| สร้างกราฟวงกลม | 30,393 | 19,279 | Static Displays |
| Native UI | 30,360 | 30,128 | Combined |
| Interactive table | 19,929 | 19,697 | Interactive Tables |

The RC.1 historical Core Prompt figure of 12,683 bytes predates the verified RC.1.1 baseline. The same model/settings produce the same configured output limit across short and long prompts. Request tokens still default to 4,096 and are clamped by the model. OpenAI uses `max_completion_tokens`, Claude and DeepSeek use `max_tokens`, and Gemini uses `generationConfig.maxOutputTokens`. These are configured limits, and this QA run collected no provider token telemetry.

### Limits, diagnostics, and recovery

| Control | RC.1.1 → RC.1.2 |
| --- | --- |
| Native JSON envelope | 16,384 bytes each, at most 12 components, 440 combined illustration geometry units |
| Native graph, expression, object, animation, and renderer budgets | Existing validator and policy ceilings retained |
| Transport | Existing per-turn time and request limits, two outstanding physical HTTP requests |
| Automatic JSON Recovery | Default off. When explicitly enabled, 1–5 configured attempts with the existing transport budgets and at most 4,096 configured output tokens per recovery call |
| Attachment limits | Three pending files per request, 15 submitted per 30 minutes, 4 MiB per image or PDF, 30,000-byte UTF-8-safe text prefix |
| File List | One immediate directory per navigation, first 1,500 entries inspected, 16 mounted file rows per page |

`EMPTY_PROVIDER_RESPONSE`, `PROVIDER_REFUSED`, and `PROVIDER_TRUNCATED` identify provider output failures without exposing provider bodies. Eligible partial responses show the diagnostic code with Retry. Existing marker, schema, permission, and resource diagnostics remain active. Recovery retains the original issue alongside the recovery outcome, gives a valid replacement to the same output validator, and stops on cancellation or revocation. Provider refusal does not trigger automatic JSON recovery. Manual Retry retains the original turn and prior successful variants. Provider completion mappings were checked against the published API references and synthetic responses. [Claude](https://platform.claude.com/docs/en/build-with-claude/handling-stop-reasons) · [Gemini](https://ai.google.dev/api/generate-content) · [OpenAI](https://platform.openai.com/docs/api-reference/chat/object)

### Local attachments and lifecycle

`AttachmentFiles` shares normalization, scope checks, supported types, signatures, duplicate rules, and capacity between File List and Manual Path. The picker begins at the host's empty relative path, displayed as Workspace. It sorts folders first, supports folder-local search, type filtering, paging and refresh, and lets the user select across folders. The selected paths stay local while browsing. Attach reads through `AddSingleInputFile`; Send uses the existing provider flow and quota. Protected paths and recognizable credential material in attached text are rejected. Media is rechecked for type and size when read for submission. Legacy unique-filename lookup stays available through explicit Manual Path entry.

The picker uses one coalesced listing worker, yields in batches of 64 during host-result inspection, and drops stale results using chat, edit, pending-array and navigation ownership. Destroying the picker releases its GUI and instance-owned signals. A short viewport gets a scrollable outer container so the confirmation row remains reachable. In the mock large folder, the host returned 1,515 entries, Arcsen inspected 1,500, and at most 16 file rows were mounted. Browsing the root called the host once. Searching and filtering reused the listing. The mock recorded zero file reads and zero quota entries while browsing, and one read after an explicit one-file Attach.

Host `listfiles` and `readfile` return their results as a whole. Arcsen bounds work after those calls return, and cannot interrupt a host call already in progress or get file size without a read when the host lacks metadata. File List uses a relative-path host contract and offers Manual Path when listing is unavailable. A file removed or changed to an unsupported type or invalid media is rejected. A same-type edit before Attach uses the then-current content. File names and credential patterns are filters and cannot classify every possible sensitive document. No live-device timing, heap, native-touch, or soft-keyboard measurements were collected.

## Executed verification

| Suite | RC.1 regression baseline | RC.1.2 |
| --- | ---: | ---: |
| Luau viewport, Native response, rendering compatibility, prompt, transport and recovery | 466 | 491 |
| Luau settings and diagnostic relocation | 68 | 68 |
| Legacy Native Math and UI harness | 156 | 156 |
| Legacy Workspace and History harness | 57 | 57 |
| Workspace Pre.40–42 with My Input fixture | 132 | 133 |
| Layout and markup Pre.43 | 36 | 36 |
| File List and attachment validation | — | 24 |
| **Total** | **915** | **965** |

Whole-file `luau-compile Arcsen.lua` and `git diff --check` passed. The table counts assertion groups unfolded by their recorded check count and individually reported checks. The production-excerpt tests use simulated Roblox services and GUI objects. The new fixtures cover English and Thai prompt equivalence, context, finish reasons, Native partials and renderer failures, text-only Clear Input, and the picker and permission checks. The existing settings fixture reruns all eight rendering toggle combinations. Host-specific filesystem denial, physical viewport interactions and IME behavior, complete provider-to-render runs, and real Ghosting reproduction remain device or live verification items.

### Changed files

- `Arcsen.lua` updates version and changelog, route selection, system prompt assembly, Native marker protection and validation, provider completion mapping, rendering isolation, notifications, My Input, and Attachments.
- `arcsen-rc12-reliability.luau`, `arcsen-rc12-attachments.luau`, and `run-arcsen-rc12-attachments.py` add focused fixtures.
- `arcsen-pre4510-editor.luau` covers Clear Input. `arcsen-rc1-rendering.luau`, `run-arcsen-pre44.py`, and `run-arcsen-pre4520.py` attach the new fixtures and update release-version expectations.

## Mobile owner acceptance checklist

1. Confirm RC.1.2 in the window and About. Open an existing conversation, close the window, and verify reopening keeps the active chat. Check History and retained variants.
2. With New AI Response enabled, send a greeting, an emoji, and a short arithmetic question. Expect ordinary answers. Compare `Calculator` with `Make a calculator` and `เครื่องคิดเลข` in fresh chats. Check the same valid controls and operations.
3. Use an existing mixed Markdown, Math, Preview and Native response. Scroll, switch variants, and change UIScale. Check long input during keyboard resize and watch for historical Ghosting symptoms.
4. Use a sanitized damaged or truncated Native fixture with valid prose and another valid block. Check the partial notification and diagnostic, renderable content, and manual Retry. With recovery off, watch for zero correction calls. With recovery on, verify the configured cap using a controlled fixture.
5. In My Input, enter formatted text and add a pending file. Press Clear Input and confirm only the composer text is cleared. Confirm the saved draft and original edit target remain intact.
6. Open Attachments → File List. Check Workspace, a nested folder, Back, search, filters, Refresh, cross-folder selection, individual deselection, Cancel, and the shared three-slot limit. Browse using a short window and confirm Attach and Manual Path are still reachable.
7. Attach a supported local fixture. Check it appears in the existing chips and can be removed. Compare a missing or oversized fixture, a protected path, and a root-listing failure. Check Manual Path and verify browsing alone leaves provider and attachment quota counters unchanged.
8. Close or switch chats while browsing and during generation. Verify stale selection and rendering callbacks do not cross into the new chat. Open and close an existing Native 3D model to check lazy loading and cleanup.

PC UAT remains pending. Repeat the local fixture checks for window resizing, mouse and keyboard, settings search and menus, picker focus, and Native 3D camera ownership before recording PC acceptance.
