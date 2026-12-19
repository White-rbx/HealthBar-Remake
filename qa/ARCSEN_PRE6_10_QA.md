# Arcsen Pre.6.10 — Asset Browser Page QA

Date: 2026-12-19 (Asia/Bangkok)
Branch: `arcsen-chat-settings-qa`
Version: `UIs 7.3.52-rc.1.3-pre.6.10`
Source checkpoint: `ffde45eec8dc4874f0368767ec954a208d6a2c4e`
Source blob: `da619ed59edf575761bc58fb88f7240bc8d00d12`
Baseline source: `104176b2d4f1e3d4fd7c26f3c6f896811fa5a948`

## User-reported regression

Pre.6.9 Android reported "Roblox audio search unavailable" and other failures; the actual native engine error, permission state, and affected stages were not supplied. The previous nested protected call replaced its original error with a generic message. This is a confirmed diagnostic defect, not confirmation of the underlying live search failure.

## Changes

- Dedicated native Asset Browser Page routed from existing Chat Options / Settings Command and exact local command aliases. No longer a chat-message card. Back restores prior chat visibility and result scroll. Existing Music session is retained.
- Discover immediately shows the existing Saved Library, with honest provenance. One bounded native Trending audio discovery attempt (no keyword); saved entries remain if it fails. Explicit refresh can retry under the existing cooldown. No guaranteed support for a blank-query native result; no simulated online search results.
- Discover, Search, Library, Favorites, Recent and History navigation, List/Grid views, direct category/filter controls, separate details screen, responsive wide/narrow layout and Lucide image icons with text labels.
- Native endorsed audio metadata via AssetService:SearchAudioAsync; exact Image asset metadata via MarketplaceService:GetProductInfoAsync. Image keyword search is not advertised as supported. Visible Saved Image thumbnail requests are bounded to six; explicit preview checks IsLoaded. Metadata does not prove playback or image load.
- Retain the native error in a bounded, sanitized diagnostic: stage, code and detail. Distinguish permission, rate limit, unavailable interface, HTTP 5xx, HTTP 0, timeout, invalid request and unsupported response. No automatic repeat loop, no access escalation, no general network/file APIs. No external provider or backend deployment.
- Source diff verified: browser implementation block, version/changelog, two icon mappings, and specific integration lifecycle/routing hooks only.

## Executed verification

The actual affected source excerpts were exercised using a Lua-compatible mock of the Roblox UI and native APIs. These assertions are not physical Roblox engine, Android or live-provider acceptance.

| Candidate-linked suite | PASS |
|---|---:|
| Dedicated Page, navigation, browse-first fallback, staged diagnostics, filters, preview, stale responses, playing music retained | 106 |
| Existing command/inline UI and native media lifecycle | 314 |
| Library metadata, picker, import validation, capacity | 259 |
| Learning Lab UI and native callbacks | 51 |
| Playback lifecycle, seek/volume/speed, loudness, revocation and reset | 129 |
| Unchanged command and calculator parser regression | 85 |
| Total candidate-linked and unchanged parser | 944 |

Historical suites rerun against their preserved checkpoint fixtures: 1,123 PASS (character UX 123; session project 103; tool models 86; registry 487; playback 71; preload 68; status/audio 120; educational model 65). Earlier Pre.6.9 browser/filter/workspace assertions: 282 PASS on the previous UI, not acceptance of the replacement Page. Total assertion executions 2,349; only 944 relate to current candidate excerpts or unchanged parser. No fabricated current-UI coverage from superseded tests.

Pinned GitHub source readback matched the submitted exact text and blob.

## Android UAT — PENDING

1. Open Asset Browser via Chat Options / Settings Command: dedicated Page shows Saved Library immediately and remains navigable during native discovery.
2. Confirm portrait and landscape navigation, Lucide icons, List/Grid, filters and details/back preserve results and scroll.
3. Search endorsed Audio, e.g. "piano"; record actual result or diagnostics stage/code/detail. Test exact Image asset ID with metadata and explicit preview.
4. Verify a prior audio session keeps playing while opening/closing Browser. Verify new chat, Settings and window close clean up Page state.
5. If live API fails, record the sanitized Diagnostic details. Native search permission/environment and upstream availability are not yet established.
6. Save/Favorite/Recent/History and retry manual refresh without loops.

Live native search, actual asset availability/preview/icon render, physical device UX and external provider integration remain unverified or unsupported. No production merge. Pre.7 is not declared complete.
