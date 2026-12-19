# Arcsen Pre.6.8 — Asset Browser filters and mobile UX

Date: 2026-12-19 (Asia/Bangkok)
Branch: arcsen-chat-settings-qa
Baseline: Pre.6.7, source blob ea6c9909ffc3c09a073c10c5487f1b32429ae0ce
Candidate commit: f1ccf0732cdb523f720dd5e0374a26543f1f2a2a
Candidate source blob: d94892933f9df8d4283982f8316f7fd030787e14

## Implementation
- Existing /assetbrowser and /assetbroswer routes and native tools preserved. Only the version metadata and Asset Browser block changed, verified by exact comparison.
- Native Roblox audio source: allowlisted AudioSearchParams sort (Relevance/default, MostUsed, Trending, RecentlyCreated, ShortestToLongest, LongestToShortest), subtype (Music/SoundEffect or no explicit subtype), duration presets (Any, <=60 seconds, 60–180 seconds, >=180 seconds). Duration bounds also checked against available result metadata. Duration boundary values intentionally overlap; unsupported/missing duration cannot satisfy a constrained result.
- Native AudioPages continuation via explicit Next, maximum four native pages and eight displayed endorsed entries per page. Previous and already visited pages are local. Native provider page sizes/defaults and actual filter behavior require runtime UAT; the bounded UI is not exhaustive. Duplicates suppressed within and across displayed pages. No infinite paging or automatic retry.
- Existing request lock, 5-second start and 2-second completion cooldown, 15-second UI timeout, cancellation/late result suppression. Uncertain page advance is not retried. Timeout cannot forcibly cancel an engine yield.
- Compact expandable Filters and History panels, source-specific controls, session-wide last six valid unique search queries (manual selection does not auto-search, clear and reset supported). Saved library filters All/Favorites/Recent/Previously Loaded, favorite toggle, explicit Save/Use, creator and duration display for validated audio metadata, page counter, search-in-progress status. Existing chooser stages asset IDs; no autoplay, no auto-loading.
- Online image/video, external providers and AI-assisted search explicitly unconnected. Grid thumbnails, direct inline media preview, third-party retrieval, AI search and external file import not implemented. Existing native preview/player remains available.

## Backend/API review
Official docs verify native AudioSearchParams fields, AudioSortType/AudioSubType enums, Pages.IsFinished and AdvanceToNextPageAsync and the AudioPages metadata schema. Native runtime execution of these properties and availability in a given authorized client are still pending.
Creator Store documents the beta POST search API, but the official HttpService external HTTP route is server-side. No authorized image/external integration was identified in the previous Pre.6.7 bounded inspection of ArcScriptCenter staging and production. No new Worker source inspection, live HTTP test, Cloudflare mutation or new experience server in Pre.6.8.
Freesound documents OAuth2 for original audio files and Pexels documents an API-key requirement. No credentials were requested, embedded or transmitted. No executor-specific file import, raw download, transport shim or arbitrary URL functionality was implemented. Metadata search, media availability and authorized native load are distinct states.

Documentation:
- https://create.roblox.com/docs/reference/engine/classes/AudioSearchParams
- https://create.roblox.com/docs/reference/engine/enums/AudioSortType
- https://create.roblox.com/docs/reference/engine/enums/AudioSubType
- https://create.roblox.com/docs/reference/engine/classes/AudioPages
- https://create.roblox.com/docs/reference/engine/classes/Pages
- https://create.roblox.com/docs/cloud/reference/features/creator-store
- https://create.roblox.com/docs/reference/engine/classes/HttpService
- https://freesound.org/docs/api/overview.html
- https://www.pexels.com/api/documentation/

## Executed QA
Lua 5.4 source excerpts with Luau compound assignment normalization and mock Roblox instances, pages, callbacks and clock. Not actual Luau whole-file compilation or physical Android UAT.

| Test set | PASS |
| --- | ---: |
| Existing command UI / arithmetic / media lifecycle | 314 |
| Native Asset Library and pickers | 259 |
| Learning Lab and preview | 51 |
| Playback/inspector/reset | 129 |
| Pre.6.7 native search and lifecycle | 110 |
| Pre.6.8 filters/paging/metadata/history/favorites | 89 |
| Command parser/math | 85 |
| Candidate-linked subtotal | 1037 |
| Unchanged character UI fixture | 123 |
| Other re-executed historical fixtures | 1000 |
| Total | 2160 |
| Static source checks | 21 |

New fixture tests cover documented enum/property mapping, invalid filter rejection, duration sanitization, plain metadata, favorite preservation, cooldown rejection not consuming continuation, duplicate Next, local Previous, 4-page cap, empty/duplicate/error/timeout/stale pages, session history across reopening, dedup/cap/reset, source-specific filters and saved loaded/favorite entries. Exact pinned GitHub source readback matched the candidate and blob.

## Android UAT — pending, authorized Roblox runtime
1. Open via existing Command surfaces; filter/history panels expand without overlap, unavailable source controls hidden, list scroll and result labels readable.
2. Search Roblox audio with each sort, subtype and duration preset. If the platform denies access, show unavailability; do not count mocked results as live API success.
3. Page 2–4, Previous, empty page, rapid Next, cooldown and timeout. Verify late results cannot replace a new search and native selection still requires user action.
4. Saved Image/Audio filter Favorites, Recent and Loaded; toggle favorite, clear filters/history, reopen; existing library and media player remain functional.
5. Confirm source permissions, no playback on selection, no unexpected interruption of background music.
6. External/online image/video/AI provider states remain not connected, not PASS.

Release acceptance remains pending. No main branch changes or backend deployment.
