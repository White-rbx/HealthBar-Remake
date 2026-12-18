# Arcsen continuous source development — 18 December 2026

QA branch: `arcsen-chat-settings-qa`. Starting source: Pre.2.6, 29dea7a4e6003680ceffd604419daa8883686a1b; blob 3bf0a122711678b0d86e83608031c42cea2dccb8.
Authoritative roadmap: `qa/MEGA_UPDATE_FEATURE_REGISTRY.csv` at historical commit 73f2d5673111986b155ad10dd6773e76760a0849 (35 features / 176 requirements). These are incremental source checkpoints, NOT complete acceptance of development groups. Owner requested consolidated UAT at the end, not after each intermediate checkpoint.

| Checkpoint | Source commit | Blob | New extracted assertions |
|---|---|---|---|
| Pre.2.7 | f8be79f7519a240f4f8e09a4da8ac4e40da8c2d2 | 8e2e3744e9ec43d64dab87fee03b9ef779f5fded | 33/33 |
| Pre.3.1 | bbbef3822fa6e45abfb81c417d3bcde3c0868a36 | 49c9b2424494f246a5e8c8f8d0b0c929fc96dea5 | 19/19 |
| Pre.3.2 | cce2d80569fb85b36146d4809516319bb1c03a9f | c310da11e6fcc9708ef755215c4d276b58cfec1d | 21/21 |

Pre.2.7: logical Markdown stream with bounded validated icon slots, headings/lists retain inline slot identity, trailing newlines survive projection, supported exact underline markup is rendered safely with existing bounded inline formatting. Literal code remains literal and arbitrary markup escaped. Replayed 28/28 + 29/29 prior extracted assertions against updated Markdown/ResponseView logic.

Pre.3.1 (partial H27-07/H27-09/H27-11): stable presentation order from creation and actual user/assistant timestamps, ignoring rename/edit metadata; pinned priority, HereChat fixed, deterministic ChatID ties; six sort modes in existing history settings panel. Underlying storage and original caps unchanged (1000 eligible scan, 40 search results, 200 recent messages per chat). No claim of sidebar filter UI, incremental loading, date labels, or live promotion timing acceptance.

Pre.3.2 (partial H27-06): separately adjustable chat scrolling-surface background opacity, 0–1 in 0.05 steps, default 0 preserving prior surface opacity; numeric input validation, Set/Restore controls and existing chat preference normalization. Only BackgroundTransparency is set, not group opacity. Immediate apply on Set; no per-keystroke preview, physical seasonal/theme layering unverified.

**Evidence:** 73 new isolated Lua 5.4 assertions, 57 previous regression assertions replayed with updated projection = 130 executed PASS assertions total in this development cycle. Extracted functions use syntax/compatibility adaptations and mocks for GUI/dependencies; not full Luau compilation or native runtime. All three source commits read back identically. Reversed the exact edits against preceding source to prove no outside changes.

**Boundary:** source-only presentation edits. No executor-specific behavior, external API access, transport, loader, authorization, file access, game inspection, or public release changes. HTTP 0/Pending Loop/attachment thumbnails remain open. Other Pre.2 and Pre.3 requirements remain unverified, and Pre.4–7 are not implemented or accepted by this cycle. Supported independent UI and educational features may be validated in an authorized environment; restricted integrations are not claimed complete. Final consolidated Android acceptance remains pending; do not count source assertions as physical UI acceptance.