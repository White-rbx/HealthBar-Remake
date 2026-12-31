# Arcsen Pre.7.28-p9 · Chat History and recovery

QA parent de095ae1c5dc7d2854249630a02acdb8098ced45. Runtime remains Arcsen.lua.

## What changed

p8 filtered unpromoted chats out of the history and save paths, and Welcome discarded idle drafts. New now creates a visible pending chat immediately. A first submission is persisted before the provider response. Pending tabs survive Welcome and reload, including when there was no assistant response. A first answer promotes the same tab. Legacy archived drafts are left alone. History can request further pages of 40 under the existing 1000-chat scan ceiling.

The existing ArcsenChats.json is still the primary store. Per-tab memory files retain their own permissions and sync path. ExperienceSettings/Arcsen/AllTabChat.json is a separate local text mirror, updated after a short delay on ordinary history saves. It contains eligible titles, tab IDs, dates, pins, roles and redacted message text. HereChat, OpenChat, Session Memory Off tabs, hidden legacy drafts, credentials, attachment contents, live controls and media are excluded from the mirror. User-entered text may still contain personal information. This file is never supplied as a summary or model prompt.

The mirror follows changes and deletions. Keep a separate copy before deletion if later restoration is needed. An existing different file pauses automatic mirroring to avoid destroying a recovery source. Use Chat History > Import twice within 20 seconds to restore as separate text copies with fresh IDs and both memory switches off. The preview reports counts and conflicts. A matching original or restored copy is skipped. The original chat is never replaced. Cancel or leave the page to dismiss. Changing the file or saving again requires a fresh confirmation. Export twice explicitly replaces the combined file with the current eligible history and resumes mirroring. File cap 16 MiB. Individual TabChat memory indexes are not compatible import files.

## Verification

luau-compile passed. 29 Python test scripts and two legacy Luau fixtures ran successfully. 1992 counted offline checks including 30 new history cases. Separate responsive sweep 8712. The new test extracts actual production functions using in-memory filesystem, codec, service and UI substitutes. No Android device, live filesystem durability, frame timing or model API acceptance is claimed. No change to summary selection, HTTP timeouts or model configuration.

## Android QA

1. Tap New, switch tabs and reopen the empty tab. Send one message. Interrupt the first reply, switch away, reload and check retry. Successful retry must keep one tab.
2. Check newly created history rows, search and Load more. Confirm normal TabChat files continue updating.
3. Inspect the local file using dummy conversations. Confirm HereChat and Session Memory Off are absent.
4. With a separate test backup, preview import, cancel and verify no change. Then confirm twice and verify both old and current text remain, with memory off for restored copies.
5. Test a repeated import, a damaged file and a file changed during preview. Keep a separate copy of any real backup before testing Export.
