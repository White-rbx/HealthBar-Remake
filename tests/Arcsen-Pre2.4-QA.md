# Arcsen Pre.2.4 — UI compatibility checkpoint (18 December 2026)

- Branch: `arcsen-chat-settings-qa`
- Source commit: `f5d73ed638f0be7dd2de908571372ba32d781d86`
- Source blob: `77c93880221d93b7f9f02cfce2409ec952c29bf8`
- Version: UIs 7.3.52-rc.1.3-pre.2.4

Owner reported "PASS" for Pre.2.3, without individual Android test results; this is owner-reported acceptance of the preceding candidate, not a verified all-requirements run.

## What changed
The user-only registered-icon projection clips validated UTF-8 formatting ranges into text fragments, preserving bold, italic, underline and heading formatting without interpreting user descriptors. The existing word-layout path renders these fragments with escaped text and estimates styled word bounds. Raw message text, copy/edit/history values and existing permission gates remain unchanged.

## Results
42/42 extracted source-logic assertions passed using Lua 5.4 with syntax/bit32 compatibility adaptations to execute the isolated functions. No full Luau compilation or Android GUI run was performed. Source readback matched the uploaded content exactly.

Covered: icon projection with styling across markers, literal markup escaping, invalid UTF-8 span rejection, range clipping, heading size, right/left preference path retained, legacy toggle isolation, unknown markers, quotes/code, bounded icon counts, and preserving ranges without lossy math preprocessing.

## Android acceptance — pending
- Bold, italic, underline, headings, multiple inline icons in a user message.
- Restore saved history and edit the message without changing raw markers.
- Verify left/right alignment, user background, long/wrapped words, narrow layout, and UIScale.
- Confirm AI and HereChat remain unchanged.

Known limitation: RichText + icon + native math in the same user message keeps math source text to preserve formatting; styled word measurement is conservative and requires physical UI validation. Mixed-direction layout, custom icon assets, and expanded registry remain pending. Pre.1 HTTP and attachment thumbnail bugs remain deferred. No transport, executor compatibility, loader, or file-loading implementation changes.
