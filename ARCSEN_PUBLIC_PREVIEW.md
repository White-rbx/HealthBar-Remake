# Arcsen — New AI Response Public Preview

**Preview baseline:** UIs 7.3.51-chat-qa.24.1  
**Source commit:** `8700ee110fd4023a118dca067ff3e1130ec20ae7`  
**Channel:** Public Preview (experimental, opt-in)

This branch preserves the tested New AI Response candidate while development continues separately on `arcsen-chat-settings-qa`. It is a source preview, not a production deployment or a stable release.

## What's new

- Native prose, headings, inline icons, statistics and tables.
- Six chart types: vertical bar, horizontal bar, line, scatter, pie and candlestick.
- Local interactive numeric demos and composable panels with bounded, typed state bindings.
- Chat Style and Style Type settings, local animation preview, and bounded animation recovery.
- Plain-text fallback with New AI Response disabled.
- Strict missing-closing-marker recovery for eligible, complete JSON objects; invalid or ambiguous payloads remain rejected.

## Testing and feedback

Use only authorized test environments. New AI Response remains an optional Beta feature. If testing this candidate in an authorized setup, enable **Beta Features > New AI Response**. Disable it to return to the legacy response presentation.

Owner-reported Mobile UAT: the text, mixed-component and interactive-state scenarios passed on QA.24; the long-form stress scenario passed on QA.24.1. The reported long-form response used fewer than 6,000 tokens, but comparative token efficiency, cross-model compatibility, automated CI and recovery-path coverage have not yet been independently verified.

For feedback, include the preview version, selected model, device, reproduction steps and expected/actual behavior. Do not include API keys, account secrets, or sensitive chat contents.

## Development policy

Keep this preview baseline separate from ongoing QA work. Do not assume subsequent QA commits are included in this preview. Main, production and the existing release-track PR are unchanged. A production rollout requires separate integration and validation.
