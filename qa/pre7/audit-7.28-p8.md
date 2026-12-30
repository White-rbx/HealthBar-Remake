# Arcsen Pre.7.28-p8 · Android QA

Parent 09080f5f7334de2daaa351aa971b5b78ebc961dc. Only Arcsen.lua changes at runtime.

## Reproduced and addressed

- With both switches off, "Send me a real cat picture" matched the picture route. The p7 fixture stopped at "Image search is off" before selection. The direct URL parser itself already worked. The new route offers the model three fixed public Commons references (cat, Labrador and red fox) for a match or IMAGE_NONE. No subject-specific trigger or generated artwork replacement. Only the current request and labels are needed for selection. The display client still needs network access to load an uncached selected JPEG. No Commons search API, Tavily or Google grounding is called in this route. Unknown subjects require a direct image link or opt-in search. A revoked live lookup cannot switch to this route.
- Source and licensing pages for the linked files are https://commons.wikimedia.org/wiki/File:Cat_November_2010-1a.jpg (Alvesgaspar), https://commons.wikimedia.org/wiki/File:YellowLabradorLooking_new.jpg (Djmirko / FT2), and https://commons.wikimedia.org/wiki/File:Vulpes_vulpes_laying_in_snow.jpg (Shiretoko-Shari Tourist Association). No photo bytes are bundled.
- "Draw a fox, a wolf and a cat in three separate pictures" produced a count but no subject list in p7. Simple subject-first lists now feed the existing title and slot repair logic. The fixture supplies a missing wolf response and verifies order. This cannot establish the cause of all three Android JSON failures without their diagnostics.
- The header had wrapping enabled and a fixed 35% title width. Reserve space for both header controls and fit a single line from the logical bar width. At extreme widths with less than 24 logical units remaining the title hides.

## Verification

Luau compilation passed. All 28 Python test scripts and two legacy Luau fixtures completed. Existing counted checks 1962, separate responsive sweep 8712. Three new fixture groups cover search-off model selection and permission boundaries, header calculations, and named illustration repair. No provider/billing, real image download by Arcsen or Android GUI execution in these tests.

## Retest

With both search settings off and Image preview allowed, request the cat photo and confirm visible image and credit. Try a nonmatching subject, revoke preview and verify no unintended request. Check the header in split screen, repeat the three-animal request and capture any remaining slot errors. Cross-tab memory UAT #9 and the pending HTTP transport report remain unresolved. No changes to memory permissions, HTTP retry behavior or loader.
