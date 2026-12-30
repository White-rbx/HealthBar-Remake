# Pre.7.28-p6 · QA stability review

Parent 8b1d2d229898db6ee6a23490b8dca46a2070d298. Single-file runtime. No Loader or main changes.

## Before and after

- The p5 all-malformed three-picture fixture reached the repair function with a recoverable error and made zero repair calls. p5 rejected zero valid pictures and more than two missing subjects. p6 checks slot identity, carries sanitized validation codes and paths into the first corrective request, and accepts a complete validated replacement within the existing budget. It keeps the original prose. A six-subject case with one broken slot also passes. The bounded named path supports simple English lists of two through six distinct subjects. Ambiguous slots and forbidden descriptors are not automatically reconstructed. The exact provider error seen on Android is unknown without the original error details.
- The composer already subscribed to text changes. It subsequently assigned layer 1 to every preview descendant inside the raised menu. The preview now stays above its actual background in Global mode. Mock checks cover gyuu, bold, italic, underline, escaping, Thai and long excerpts. The composer has no strikethrough flag. No formatting feature was added.
- Direct image parsing and Commons existed on p5. The observed refusal alone does not establish a renderer failure. Added support for legacy wrapped HTTPS links and an optional model photo lookup in Auto mode using a public phrase copied from the current text. On a permitted search, configured Tavily receives image options only for pictures. Direct results must pass the trusted host and image checks. Commons handles no-key searches or an empty usable result list. A transport or authorization failure does not trigger more paid retries. Gemini native web grounding remains separate from photo retrieval. Image selection is limited to returned candidates. Model picks and API transport are fixture-tested only.
- The system prompt uses ver.sion and up to three recent short entries from ver.logs. Tool availability depends on the session. Specialized memory calls retain their own prompt.

## Verification

Luau compilation passed. Regression suite passed (1,961 counted checks, plus the previously separate 8,712 layout scenarios). Five p6 offline test groups passed in qa/pre7/test_parity28_patch6.py. The tests extract production Luau and mock providers or GUI objects. The native fixture uses an existing simplified decoder. No live quota used.

## Android and live acceptance pending

1. Select gyuu and apply bold. Edit, scroll, reopen and check Thai with the keyboard and split screen.
2. Generate three separate pictures of a fox, wolf and cat. Check count, repeated attempts, damaged slots and details. Compare recovery disabled and enabled.
3. Compare Send a cat picture, Draw a cat, and Can you send photos? with Auto enabled and disabled. Verify the source and actual loaded image, with and without a Tavily key. Check revocation during lookup.
4. Ask What's new in Arcsen? in normal and Literally Friend modes. Verify the version and changes.
5. Retest p5 help, saved settings, eligible tab counts and memory after restart. Measure mobile performance on device. Release remains on hold.
