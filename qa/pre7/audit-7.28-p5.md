# Pre.7.28-p5 · Android QA

Parent 0c6b50d333f008fcaf751af63f5ff98309467feb. Runtime remains Arcsen.lua only.

## Findings

The p4 review loop already walked eligible tabs. Its total of 13 messages alone cannot identify the number of source tabs or establish how many facts the provider retained. The five p4 help controls did not cover Memory Summary.

## Changes

- Render the information control with a rounded text button independent of image loading. Keep expansion independent from the Modify input. Collapse long help in Memory, API and Sandbox. Retain visible risk notices.
- Show the completed review inline, counting only distinct participating tabs and eligible user messages for this run. Keep transcript records together when possible, label continuations and verify source IDs again before saving. Small conversations share a request. New labels are local ordinals, not chat titles. The model still decides which durable facts to retain.
- Migrate schema 1 to 2 on save. Appearance moves into ChatSettings and audio into Tools. Sandbox stores the suggestion preference. MemorySummary stores interval and last review time. Auto review requires session consent. Existing history, saved responses, saved assets and memory content retain their own storage. No key persistence or restored grants. Separate chat and rendering reset preserves named presets.
- Updated the p4 storage fixture to use the new audio path and future schema 3.

## Offline checks

Luau compilation and existing 1,961 counted checks passed, plus p4 layout sweeps (8,712) and new Luau fixtures in test_settings28_patch5.py. New coverage includes two eligible tabs with 13 messages and one excluded tab, swapped source during review, incremental selection, Thai chunk boundaries, file migration, separate resets and simulated tap/drag/scroll. Mocks do not verify Roblox rendering or live model behavior.

## Still pending

On Android test information buttons and Modify input together, scrolling and split screen. Restart with schema 1 settings, verify saved preferences and that session permissions remain off. Using synthetic project facts in two allowed tabs and one excluded tab, generate a summary, check counts and fact retention, revoke one tab and retest. Verify network loss keeps the prior summary. Gemini live tests and Android acceptance are pending. QA only.
