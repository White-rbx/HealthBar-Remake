# Arcsen Pre.2.5–2.6 — Inline display QA (18 December 2026)

Branch: `arcsen-chat-settings-qa`. Starting branch head: `ae37c9c63a1e4e89151e83db3c474b2fe8d20138`; Pre.2.4 source blob `77c93880221d93b7f9f02cfce2409ec952c29bf8`. Owner accepted Pre.2.4 overall, with attachment thumbnail excluded. AI literal icon-marker observation and HTTP 0 remain open.

| Checkpoint | Source commit | Blob | Extracted assertions |
|---|---|---|---|
| Pre.2.5 | b1d20b50f6ca57af4ffc898902e17bb6c4d3e580 | 88dc4c85666d99c566866ee1da5485b607cb4a1e | 28/28 |
| Pre.2.6 | 29dea7a4e6003680ceffd604419daa8883686a1b | 3bf0a122711678b0d86e83608031c42cea2dccb8 | 29/29 |

## Pre.2.5
Use existing Markdown inline flow for assistant prose containing validated icon slots. Convert supported legacy emphasis spanning slots, retain the slots' identity, and preserve code, quotes, escaped marker and native component boundaries. Remove forced spaces around adjacent icons; constrain narrow inline icon rectangles.

## Pre.2.6
Carry validated user formatting ranges through display-only math preparation, clip ranges to text slices, and retain the original formula source. Styled math flow uses escaped text, existing heading sizes and conservative width estimates; styled fallback preserves text formatting and formula source when the display budget is exhausted. Formula glyph styling remains independent from composer prose formatting.

## Evidence
28/28 and 29/29 assertions executed through Lua 5.4, on extracted functions from the corresponding candidates, with compound assignment adaptation and isolated dependencies. The first suite used an isolated NativeMath preparation stub; the second ran the actual isolated native math parser/preparation and composer formatting functions. No full Luau build, Roblox GUI runtime, live provider call, executor compatibility test, or asset loading test was performed. Both source files were fetched from their committed GitHub revisions and matched the submitted strings exactly. Inverting the 23 exact source edits reconstructed the previous source byte-for-byte; no intentional changes to transport, loader, authentication, TopBar, file or asset loading, provider routing, action interpretation, or public branch.

## Pending approved-runtime UAT
- AI prose: bold/italic/strike + multiple icon slots, punctuation, adjacent icons, literal marker examples and toggled Markdown.
- User prose: formatted text + multiple registered icons + native inline math, UTF-8, literal tags, formulas with invalid or unsupported syntax, and copy/edit preserving source.
- Narrow text width, UIScale, long lines, both alignments, fallback, and settings redraw. Layout measurements are conservative and not yet verified on device.
- Heading/list + icon structure and AI underline/other legacy tags are not claimed fixed. Literal code and quote markers are deliberately not interpreted.
- HTTP 0/HTTP_PREVIOUS_PENDING and attachment thumbnails remain deferred, no simulated result counted as runtime acceptance.

Feature freeze: only presentation changes; no new numbered feature or release acceptance.