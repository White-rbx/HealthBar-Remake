# RC.1.2.3 — bounded direct-source initial QA cycle (QA2)

## Source and scope

- Application baseline: `825b7ad2dbebd0ee17bf06c2ff32d20b9737a753`, Arcsen.lua blob `6d524df9d85a601eb5e77170fa274f50ada1b56f`.
- Parent private QA checkpoint: `8c96f111a4337d62e05c0a268471919bcdadc410`. Its original Arcsen.lua was byte-identical to the baseline; its separate fixture submit and render adapter did not exercise the original submission/row-reservation sequence.
- Target branch: arcsen-mega-integration-qa only. Feature Freeze; no release, merge, provider activation, ESLogin or account changes.
- The original Arcsen.lua is directly edited (91 inserted / 11 removed lines). No replacement architecture. The pre-existing QA build now extracts these edited/retained source functions by baseline anchors and uses the host adapter only for required local capabilities. The single-file fixture candidate is not the entire legacy application and is not a production loader.

| Existing original function / responsibility | Integration |
|---|---|
| Corner, Tween | Retain existing authored corner (or create one when absent); track QA tween ownership |
| meg, DrawMessageCore, DrawMessage | Native local presentation path; existing message layout and row reservation; exact user text and escaped formatting |
| RenderChat, CreateChatScrollController | Existing history rendering, epoch ownership, paging, scrolling and selected-tab synchronization |
| CreateChat, SendMessage | Original provisional records, validation, input formatting, submission and draft handling; fixture-local IDs and bounded data |
| GenerateResponse, Workspace.recordSubmission/promoteDraft | Local deterministic response path; existing append/promotion, no live provider |
| addchat, Workspace.syncTabs, ComposerEditor, ComposerLayout, SettingsIndex, addset, Welcome | Existing supported history, search, menu, layout, formatting and navigation paths retained |

The previous independent adapter's send/render/message append and direct chat scroll writer are removed. The QA2 LocalScript contains the supported original source paths with legacy transport, dynamic execution, external storage and unsupported command routes omitted. The full original source still contains its unchanged legacy code; it is retained for source continuity, not an authorized native runnable distribution. This candidate has no live transport or ESLogin integration. Existing Core Prompt remains byte-identical (12,863 bytes; SHA-256 3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2).

## Actual checks

| Run | Result |
|---|---:|
| Compile original, single-file candidate and five QA files | 7/7 PASS |
| Native Luau API double (production-derived candidate) | 22/22 PASS |
| Existing applicable historical layout/welcome/draft excerpts | 12/12 PASS |
| tests/run-arcsen-pre43.py | 36 PASS |
| tests/run-arcsen-pre44.py | 442 PASS |
| tests/run-arcsen-pre4520.py | 68 PASS |
| tests/run-arcsen-rc12-attachments.py (includes Core Prompt identity) | 99 PASS |
| tests/run-arcsen-workspace-pre40-42.py | 148 PASS |

Five historical runners: 793 printed PASS assertions, each exited zero on the final directly patched source. They exercise extracted original production functions with deterministic test doubles; they do not establish that deferred features run in QA2. The 22 initial checks include provider denial, tester and host authorization, two-second timeout, original row ownership and one-tab promotion, independent drafts, rejected-text preservation, cleanup after populated history, settings search, My Input formatting, scale geometry, and UTF-8. Counts are kept separate; there is overlap with historical conditions. Earlier 1,058, 377, and other historical results are retained as previous evidence, not recounted as new passes.

Reproduction: run `qa/verify.sh` with LUAU and LUAU_COMPILE set to local Luau binaries, then the five existing Python runners with the Luau executable as their argument. The builder validates the original blob, refuses known privileged/transport calls in the generated candidate, and emits deterministic content. The checked-in candidate is 170,533 bytes. SHA-256 manifest covers the two source files and key QA build/test files. No physical-device or live Roblox test occurred.

## Security and performance boundary

Host must be an owned, authorized PlayerGui experience with existing server-issued tester decision, ScreenGui approval and Fixture provider mode. This LocalScript only consumes the existing decision; no client grants, external network, remote loading or private account operations. The host checks are client presentation gates, not a server authentication mechanism. Revocation/ancestry teardown releases owned UI/tweens, timers and tracked mock connections and restores host properties. Session limits: 30 created chats, 150 messages per chat, 8,192 UTF-8 bytes per submission. No automatic regeneration. Native test doubles do not establish actual mobile memory, frame time, visibility, keyboard or touch behavior.

## Android UAT — next acceptance boundary

Use the existing authorized host and instructions in qa/INITIAL_QA_UAT_TH.md, with QA2 candidate instead of QA1; no executor or live provider. In addition to its 12 tests:
1. Send QA:ping, expect exactly one user message and one [Local Fixture] PONG; no duplicate history tab. Send another message and tap Send again with empty input; expect exactly four rows total.
2. Start a second chat; switch between tabs and check each has its own selected styling, messages and unsent draft.
3. Reject an over-limit draft and switch away/back; text remains available. No additional message was recorded.
4. Revoke tester authorization through the existing authorized server in a populated session; both chat and controls stop, host owned by the experience remains.
5. Verify real Android keyboard, touch, scroll, 0.5 and 1 UIScale, message wrapping and TopBar reopen. Record PASS/FAIL/PENDING separately.

## Deferred under Feature Freeze

Live AI, persistent histories, Retry variants, saved responses, full Intelligent UI and Math/3D, attachments, mascot/pet and memory review remain outside this specific initial native candidate. Preserve their original implementations and previous QA evidence; no newly authorized external capability. No full visual parity or Android acceptance is asserted. Stop after this bounded cycle and owner mobile verification. Rollback on the QA branch is the prior 8c96f11 checkpoint; public refs are not part of this change.
