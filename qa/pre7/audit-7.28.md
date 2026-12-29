# Arcsen Pre.7.28 FINALE QA

Baseline `70b03521f99dbf02af911e509f3266abb3bf8e2d` on `arcsen-chat-settings-qa`. The runtime remains one file, Arcsen.lua. Release acceptance is pending.

## Android observations from Pre.7.27

The tester reported 32 passes, two incomplete picture responses (#13 and #14) and inconsistent recall (#5). The 10/90 estimate describes what the model claimed. It does not establish whether a withheld detail reached the provider. HereChat (#28) passed with increasing delay on long histories.

## Changes and retests

1. **#5** New summaries keep contributing chat IDs locally. Both full and compact prompts withhold a merged summary when a tracked source becomes unavailable. Summaries without provenance use a conservative chat creation date check. Deleted legacy sources cannot be reconstructed. The original local summary stays visible. Automatic review pauses for excluded sources. To replace it, tap Generate twice within 15 seconds. The new draft uses only eligible history. Empty results, changed permissions or failed requests leave the original in place.
   - With web off, use a unique fictional project in tab A, generate a summary and verify the fact appears in it. Check recall in a new tab B. Turn off Global Memory in A, then ask in a fresh tab C without including the answer. Check both explicit recall and ordinary chat. Record the exact detail returned separately from claims of remembering. Repeat with Global Memory disabled on the receiving tab. Test revocation during a request and after reopening the app. Prior copies of a fact in other eligible messages remain independent evidence.
2. **#13 and #14** Try “Draw two separate images of an apple and a banana” and “Draw three separate pictures of a fox, wolf and cat”. Check independent panels, captions and the number of HTTP attempts in both Default and Literally Friend. An unambiguous partial response to a simple named English list can request one or two missing subjects in one extra inference within the existing turn budget. This requires recovery enabled, an open active tab, static valid panels with exact subject titles and no attachments or web tools. Other partial cases retain the existing fallback. Test with recovery off, interruption, repeated subjects and mixed charts. Do not assume a valid descriptor guarantees the artwork matches the title or renders on device.
3. **#28** Test HereChat with 120, 121 and 1,000+ messages. Scroll up during arrivals, use Load Earlier, Load Newer and Latest, switch tabs and reopen. Verify unread markers, message order and retained history. The view mounts up to 120 message rows. Background saves coalesce bursts and yield during copying. JSON encoding and the final write still scale with saved history. Test persistence after allowing the pending save to finish.

## Offline evidence

- Luau compilation passed. All 17 Python-driven suites passed with 1,467 numbered checks plus the separate Playground and Explorer scope fixtures. The two legacy evidence suites contributed another 93 and 114 checks with Luau-compatible local module loading. Total 1,674 numbered checks. These include source checks and fixtures.
- The 92 checks in test_finale28.py use production Luau functions with local stand-ins for transport, serialization, storage, scheduling and GUI rows. The offline Gemini request fixture uses a synthetic fact and compares positive and negative cases. Picture fixtures run the production panel validator and combined geometry budget. The HereChat window fixture appended 500 rows to each of five initial sizes up to 10,000 and ended at 120 mounted rows in every case. No device speed measurement was made.
- Reproduce from the repository root with luau and luau-compile on PATH. Run `luau-compile Arcsen.lua > /dev/null` and each `qa/pre7/test*.py` with Python 3. The older test.lua and test_view.lua expect dofile or an equivalent Luau module-loading adapter.
- Live Gemini, Roblox rendering, Android performance and acceptance of the full 35-case checklist still need device testing.

Arcsen.lua SHA-256 `2cdeeb686a86ada41901d972cbaefa0cb2e62d21573c0ab41bf5751006c23321`
