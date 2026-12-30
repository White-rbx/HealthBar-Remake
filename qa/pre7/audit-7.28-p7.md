# Arcsen Pre.7.28-p7 · QA only

Parent 755bec68577370199b073e39407640f2c186205b. Runtime remains Arcsen.lua. No loader, main, default model or saved permission changes.

## Findings and changes

- The Gemini catalog omitted Hydrogen. Register gemini-4-hydrogen for chat and existing Medium/High thinking. Cap synchronous output at 65536, omit temperature for Hydrogen and send Gemini credentials via x-goog-api-key instead of the URL. Selection notices explain Hydrogen grounding and Carbon billing. Use Lite remains manual. Classify explicit billing restrictions and tool failures separately from quota and service errors. No billing probe or automatic paid fallback.
- A generic search instruction did not identify the active adapter. Eligible standard prompts now name web and photo routes separately. With Auto and permission, Gemini can attempt Google Search without Tavily. Tavily image candidates still pass trusted-host checks. Commons remains the existing fallback for no key or no usable results. A failed paid transport does not authorize more calls.
- The guide mechanism adds six groups with 36 reference topics alongside nine existing shortcuts. The index sends identifiers, not chapter bodies. A selected chapter costs one follow-up call. Read-only and one-shot constraints remain. No chained tools from help. The previous update context, preview and cross-tab memory paths remain.
- The illustration example included two panels. It now shows one validated panel. Prompt guidance covers count, palette, silhouette, strict JSON and reference pixels. Named slot recovery also recognizes individual and distinct. The scanner accepts a matched JSON or unlabelled fence around one Native object only. It retains schema, nested marker and size checks. An article is not treated as image input. Legacy url wrappers now normalize to the existing parser. Current Gemini illustration requests with inline images receive reference guidance. Search metadata is not vision. No automatic download and re-upload of third-party reference photos.

## Offline checks

luau-compile Arcsen.lua passed. Ran 27 qa/pre7/test*.py scripts plus the two legacy Luau fixtures. All exited successfully. Existing counted output totals 1962 including model registry coverage. Separate responsive sweep passed 8712 cases. Six p7 test groups in test_handbook28_patch7.py passed, including mock HTTP, real prompt example JSON plus shape validation, invalid fence isolation and read-only guide behavior. Some fixtures use simplified decoders and GUI mocks. These are not production success rates.

## Pending live and Android acceptance

1. Select Hydrogen, verify plan notice, Submit, send a greeting and repeat with Medium. Verify Lite selection restores the temperature label. Check that a paid-only rejection does not switch the model or retry another key.
2. Compare Off, Auto and one-shot Search. With no Tavily confirm verified grounding or an honest access error. With configured Tavily verify sourced results. No success claim on missing evidence.
3. Request a public animal photo with and without Tavily. Compare direct trusted image vs article. Attach an authorized reference and draw one subject. Check colors and proportions visually.
4. Ask for three distinct pictures of a fox, wolf and cat. Verify order, complete JSON and inline recovery. Check errors in the middle slot preserve adjacent panels. Retest text preview in split screen.
5. Check guide selection, no repeated guide, Literally Friend, revoked permissions and cross-tab recall. Measure device latency and provider cost separately.

References: https://ai.google.dev/gemini-api/docs/models/gemini-4-hydrogen and https://ai.google.dev/gemini-api/docs/whats-new-gemini-4-hydrogen and https://ai.google.dev/gemini-api/docs/pricing
