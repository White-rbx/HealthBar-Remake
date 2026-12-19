# Arcsen Pre.7.1 — Native Web Evidence (source-only)

Checkpoint: Pre.6.13 main candidate `7a6617f41a4a4bd76f91725054f1b698e1589784`. QA record: `4e96d3104eada03616036097994e298a3862d551`.

## Pre.6 handoff
- Owner screenshot: Roblox audio search results displayed with metadata.
- Playback, image search, pagination, and full Android acceptance: pending; no full Pre.6 pass claimed.
- No Asset Browser or production branch modification at this checkpoint.

## Pre.7 scope

| Requirement | Status |
| --- | --- |
| Native provider web search | Pending supported live integration |
| URL Context | Offline retrieval-status mapping; live retrieval pending |
| Off / Auto / Search | Offline selector-state contract; only Off available, not yet mounted in application |
| Sources, search suggestions, grounded output | Offline evidence diagnostics only; full citation/grounding display pending |
| BYOK, quota, cost, compatibility and provider-error handling | Pending supported integration and verified provider behavior |

The isolated pure-Lua module reads already-decoded test fixtures without HTTP, credentials or service calls. It handles Gemini grounding and URL context metadata and OpenAI Responses/Chat Completions citation metadata. It does not read or return source bodies, raw query text, raw suggestion HTML, raw links, or user secrets. A missing citation list does not count as a grounded response. The module is not wired to Arcsen.lua, a loader, or an executor. It does not enable live search or URL retrieval. Provider-compliant, linked citations are a separate requirement before displaying actual web-grounded answers.

## Verification

Local test command from repository root:

```sh
texlua qa/pre7/test.lua qa/pre7/NativeWebEvidence.lua
```

93/93 offline assertions passed in texlua. Coverage: both OpenAI response shapes, Gemini metadata, duplicate URLs, invalid URLs, missing metadata, untrusted payload omission, bounded iteration, and disabled live mode state. This result is not an Android/native runtime test, Luau compilation of the complete application, or live provider verification.

References: [Gemini Search](https://ai.google.dev/gemini-api/docs/google-search), [Gemini URL Context](https://ai.google.dev/gemini-api/docs/url-context), [OpenAI Web Search](https://platform.openai.com/docs/guides/tools-web-search).

Next: independently verified supported native client integration, provider contract and citation UI, followed by grouped Android UAT. Preserve the original seven-Pre roadmap; do not claim release acceptance before the pending requirements pass.


## Pre.7.2 — Native diagnostic UI checkpoint

Adds `NativeWebEvidenceView.lua` (standalone presentation component) and `test_view.lua`. The view consumes an offline diagnostic snapshot. It has an equal-width Off / Auto / Search status strip, disabled live modes, explicit no-evidence and request-failure states, provider metadata counts, collapsible diagnostic details, bounded host summaries, and plain-text labels. New snapshots reset the details panel and discard previous rows. Destroy disconnects the button event and removes the view.

This is an isolated native UI source for authorized Roblox Studio projects, not a mounted part of Arcsen.lua. The view is not a provider-compliant citation renderer: it does not display actual source links, provider-generated HTML, provider search results or grounded answers. Live networking, URL context retrieval, quota/cost accounting and actual Android layout verification remain pending; no loader or transport modifications are included.

Verification from repository root:

```sh
texlua qa/pre7/test.lua qa/pre7/NativeWebEvidence.lua
texlua qa/pre7/test_view.lua qa/pre7/NativeWebEvidenceView.lua qa/pre7/NativeWebEvidence.lua
```

- Evidence parser: 93/93 offline assertions passed on rerun.
- View model and mocked Instance tree: 114/114 assertions passed.
- Total: 207 assertions, not engine/device acceptance.
- Roblox Studio/mobile runtime rendering and responsive layout: unverified.

Native GUI API references: [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [UIListLayout](https://create.roblox.com/docs/reference/engine/classes/UIListLayout), [TextLabel](https://create.roblox.com/docs/reference/engine/classes/TextLabel).
