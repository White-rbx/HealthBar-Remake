# Arcsen — UIs 7.3.52-rc.1.3-pre.6.7

Date: 2026-12-19 (Asia/Bangkok)
Branch: arcsen-chat-settings-qa
Baseline: 6753db263fcf6c059c73e245d9d32b0d568be8e9 (Pre.6.6 source)
Candidate: 6e4bbb291c2e9e5578a3947072a0c85a5631d14d
Source blob: ea6c9909ffc3c09a073c10c5487f1b32429ae0ce

## Implemented
- Canonical /assetbrowser with /assetbroswer spelling alias, existing Chat Options Command and Settings Command catalog; ordinary chat Body/Direction card; separate Tools > Asset Browser view.
- Manual keyword search: Saved Library (Image/Audio) or documented native Roblox audio metadata search. No AI prompts, API tokens, automatic retries or generic HTTP transport.
- Roblox results limited to up to eight endorsed audio entries on the first returned page, deduplicated numeric asset IDs, bounded plain display titles. Existing native permissions and explicit Preview/Add/Play remain required. Metadata is not a guarantee of availability/playback.
- Search invoked only by explicit Search or Enter. One outstanding native search globally, five-second start cooldown, two-second post-completion cooldown, 15-second UI timeout. Duplicate taps preserve the outstanding search. In-flight native calls cannot be forcibly cancelled; cancellation suppresses stale UI updates and the lock stays occupied until the call returns.
- Saved search uses existing metadata. Save explicitly preserves existing names/tags. Use stages existing permitted native image/audio settings inputs without auto-loading.
- Unconnected sources explicitly marked: online image search, third-party media, AI-assisted search. No external arbitrary file retrieval, executor-only API, code execution, secret publishing or new experience server.

## Backend examination
| Provider | Evidence | Live runtime |
| --- | --- | --- |
| Roblox Audio | Official AssetService:SearchAudioAsync(AudioSearchParams), AudioPages:GetCurrentPage result schema; source adapter implemented | Pending authorized Roblox runtime validation |
| Roblox Image | No verified supported client search contract identified for this candidate | Not connected |
| Saved Library | Existing session metadata, no network | Candidate-linked mock verification PASS |
| ArcScriptCenter staging and production | Read-only Cloudflare API download of deployed Worker source; no matching literal asset/audio/image/media/search/download route path or Roblox AssetSearch API references found by bounded source scan | Not an exhaustive route audit or a live HTTP response test; unchanged |
| Third-party / AI search | No authorized verified provider integration in this candidate | Not connected |

Official documentation:
- https://create.roblox.com/docs/reference/engine/classes/AssetService#SearchAudioAsync
- https://create.roblox.com/docs/reference/engine/classes/AudioSearchParams
- https://create.roblox.com/docs/reference/engine/classes/AudioPages
- https://create.roblox.com/docs/reference/engine/classes/HttpService

## Executed source/mock verification
Lua 5.4 harness, using extracted targeted source with Luau compound assignments normalized and mocked native service/GUI callbacks. This is not a complete Luau compilation or Android live test.

| Set | PASS |
| --- | ---: |
| Existing command options/catalog/inline hierarchy/math/music | 314 |
| Asset Library/pickers | 259 |
| Learning Lab/native preview | 51 |
| Native playback/inspector/reset | 129 |
| New Asset Browser and native API contract mocked | 110 |
| Current bounded command parser/math | 85 |
| Candidate-linked subtotal | 948 |
| Unchanged character UI existing fixture | 123 |
| Other preserved and re-executed historical tests | 1000 |
| Total executed assertions | 2071 |
| Static source checks | 16 |

New cases include parsing alias, no network on open/type/Saved search, malformed/duplicate/unendorsed result rejection, no autoplay, duplicate taps, rate cooldown, permission revocation, input changes, close/redraw, timeout and late completion, failure and empty result handling.

Pinned commit readback verified exact source content and blob. No main branch changes, Cloudflare mutations or backend deployment.

## Android UAT — pending, authorized native runtime only
- Open Asset Browser through both existing Command surfaces; check inline layout and mobile scrolling.
- Saved Image/Audio search results; select/use stages input without load or playback; save preserves metadata.
- Explicit Roblox Audio keyword search returns authorized endorsed metadata, or displays actual unavailability rather than fabricating results. Verify network behavior on this runtime.
- Rapid repeat taps; change query/type and close during search. Verify old results are not rendered, no automatic retries.
- Scope revocation; no search or selection while scope unavailable.
- Native playback/preview permission, user action, and existing music session behavior.
- Unconnected provider status must not be counted as a working feature.

Physical Android UAT and live Roblox API verification remain **PENDING**. Do not advance release acceptance on mock results alone. 
