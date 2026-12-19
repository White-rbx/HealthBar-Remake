# Arcsen Pre.6.13 — Native Audio metadata compatibility

Date: 2026-12-19 (Asia/Bangkok)
Branch: arcsen-chat-settings-qa
Version: UIs 7.3.52-rc.1.3-pre.6.13
Baseline: 152de5e5412ee560d030d237c015012c884c5f9f
Source: 7a6617f41a4a4bd76f91725054f1b698e1589784
Blob: cb9a2f7453f1dfd3f531d7bcf9dfa96e95ad2ad3

## Evidence and diagnosis

The owner supplied console and separate native UI prototype screenshots reporting 25 raw Audio results and 25 displayed results for a piano keyword. The reported first entry was Gymnopedie No. 1, Juice Music, duration 152 seconds, ID 9045766377. The earlier screenshot did not visibly include IsEndorsed. The prototype result demonstrates metadata search/rendering in the owner's tested runtime, not successful Arcsen production search, playback, or a complete raw capture of all fields.

Inspection of Pre.6.12 found two independent source defects relative to that observed result shape:
- Parser discarded every entry for which IsEndorsed was not exactly true, including entries missing that field.
- Parser stopped after eight accepted entries per native page, dropping later entries before pagination.

## Implementation

- Native documented Audio search unchanged. No third-party integration, direct executor transport, Cloudflare or access escalation.
- Missing IsEndorsed is classified Unknown and displayed as read-only text metadata. Explicit false and malformed nonboolean endorsement values remain excluded. Positive endorsement is not asserted to establish media permission. Unknown entries cannot be used, saved or favorited through Browser; checks are present in action callbacks as well as button presentation. No automatic playback.
- Validate IDs, duration, creator filter and deduplicate. Inspect/render at most 40 entries per native page rather than truncating valid result sets to eight. Preserve native paging, request admission and stale-callback guards.
- Display bounded sanitized Artist, audio type, Creator.Name and array Tags from native response. No metadata-generated keywords. Diagnostics report raw, inspected, displayed, missing endorsement, read-only displayed, endorsed displayed and exclusions; status shows Received and Displayed.
- Scope Browser local matching to literal case-insensitive title phrase or exact numeric ID. Do not search auto-added tags, kind names or partial numeric IDs. Existing standalone picker matching remains unchanged intentionally. Preserve scripted category filters and native user-entered search filters.
- Existing 131 In-Script Assets, layout, permission boundaries, official Image ID validation and media lifecycle preserved. Online Image keyword search is not implemented.

## QA

Mock engine tests exercised the actual affected source excerpts, including a reconstructed 25-row fixture based on the reported schema (one reported first entry, 24 synthetic examples; not a captured live response).

| Suite | PASS |
|---|---:|
| Browser, catalog, filters, metadata-only guard, complete 25-row mock and local matching | 417 |
| Command/inline UI and native media lifecycle | 314 |
| Library/picker metadata and capacity | 259 |
| Learning Lab UI | 51 |
| Playback lifecycle | 129 |
| Unchanged calculator/command parser | 85 |
| Total | 1,255 |

Mock fixture: 25 received / 25 displayed / 25 metadata-only. Callback events for Use/Save/Favorite on unknown entries did not persist or route media. Positive endorsement retained the existing native Use route. Oversized synthetic result is capped at 40 inspected entries. Pinned GitHub source matched exact submitted content and blob. Source diff scoped to version/changelog, AssetLibrary matching and Browser implementation. No production merge.

## Pending acceptance

- Test Pre.6.13 in authorized Roblox runtime with piano; confirm actual Received and Displayed counts, metadata-only/endorsement breakdown, title/artist/duration and Next/Previous.
- User's separate prototype was reported to show 25/25, but Pre.6.13 physical UI and native API integration have not yet been tested on Android. No claim of 25/25 on integrated live candidate.
- Verify known supported assets through native player in an authorized environment; no assumption that metadata permits playback.
- Online Image keyword search, actual asset loading and Pre.7 acceptance remain pending.
