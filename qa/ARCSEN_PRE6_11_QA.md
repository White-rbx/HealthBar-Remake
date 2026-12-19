# Arcsen Pre.6.11 — Asset Browser Full Page / Native Diagnostics

Date: 2026-12-19 (Asia/Bangkok)
Branch: `arcsen-chat-settings-qa`
Version: `UIs 7.3.52-rc.1.3-pre.6.11`
Source: `cd615383241f3a6b1c58e0f37b09b1d4b7b2b2fb`
Blob: `77483558f5695e2585f2136c2093d844aeb988f9`
Baseline: Pre.6.10 commit `ffde45eec8dc4874f0368767ec954a208d6a2c4e` (user-reported Android UAT failure).

## Root-cause analysis

- Previous Browser root was a child of the Chat page, inside the right-hand Window pane. The History sidebar was outside that subtree; expanding the page within it could not occupy the full Arcsen window.
- Existing WorkspaceButton creates its own UIPadding. The previous Browser implementation added another UIPadding with a positioned ImageLabel and button caption. This left the text and icon competing for space and caused truncation/overlap on the user's device.
- A single native `lastDiagnostic` report was shared across Audio and Image, and UI selection/query changes did not establish a fresh reporting context.
- The audio filter used only endorsed entries with valid IDs and matching duration. The original `NO_MATCH` status could not distinguish an empty native result list from rejection by validation or filtering. Actual physical API response was not captured, so the underlying provider cause is still unknown.
- Roblox's documented AudioPages schema specifies numeric Id and boolean IsEndorsed. Preserve validation rather than bypass endorsement or access checks. Native metadata is separate from access/playback.
- Official Creator Store search is a separate service. No external search/host deployment or client-side credential integration was performed. Native Image online lookup remains exact asset ID; keyword matching is implemented for Saved Library only.

References:
- https://create.roblox.com/docs/reference/engine/classes/AudioPages
- https://create.roblox.com/docs/reference/engine/classes/AudioSearchParams
- https://create.roblox.com/docs/projects/assets/api
- https://create.roblox.com/docs/cloud/reference/features/creator-store

## Implementation

1. Full-window Page parent is the original Arcsen window (`gpt`). Its sibling History and Window panes are hidden, not reconstructed; prior visibility is restored on Back, external destruction, chat switch and existing lifecycle hooks. Existing Music playback state is preserved.
2. Browser buttons build a single explicit child layout. Native ImageLabel and TextLabel occupy disjoint rectangles; search/filter controls are icon-only when loaded, and display a compact text fallback otherwise. Compact widths hide nav icons rather than overlap. No second UIPadding. Status and diagnostics have scrolling, wrapped text; diagnostics uses a dedicated full page. Nav scrolls in short viewports.
3. Diagnostic snapshots are scoped to Audio or Image and the current request/view; switching category or editing query discards the old view state. History retains the request category. Cached pagination retains corresponding diagnostics. The previous request admission guard, cooldown, timeout, stale callback suppression and cancellation are preserved.
4. Audio counts: raw array length, examined count (bounded 40), displayed count (bounded 8), explicit false/missing endorsement, invalid, duration mismatch, duplicate, display-limit and uninspected counts. `EMPTY_RESPONSE` and `FILTERED_EMPTY` are separate. Non-array response is `SCHEMA_ERROR`. No remote response body or rejected metadata is displayed.
5. When online search fails or returns no eligible terminal results, only matching Saved Library entries are shown with honest provenance. Image name searches are local; numeric exact image lookup keeps type validation. Saved-image thumbnails retain an icon until native IsLoaded confirms display.

## Executed QA

Source excerpt was tested with Lua-compatible mock Roblox instances and mock services. No actual Android renderer, live Roblox search or playback was executed.

| Current/candidate-linked suite | Assertions passed |
|---|---:|
| Browser Page / narrowed and wide layout / scoped diagnostics / parser counts / fallback preview and music lifecycle | 170 |
| Existing command/inline UI and native media lifecycle | 314 |
| Library metadata, picker, validation and capacity | 259 |
| Learning Lab UI and callbacks | 51 |
| Playback controls and lifecycle / revocation and reset | 129 |
| Unchanged parser and calculator regressions | 85 |
| Total | 1,008 |

Pinned source readback matched exact submitted UTF-8 text and blob. Version/changelog and the existing Browser block were the only changed source areas. No production merge. Historical assertions not counted as newly executed.

## Android UAT (pending)

1. Open from existing commands in an authorized Roblox environment. Entire Arcsen window is Browser; History hidden; Back restores previous chat.
2. Check portrait and landscape: icons appear or compact labels remain, no overlap/truncation on medium width. Very small physical viewport still requires visual UAT. Verify long status/diagnostics can be scrolled.
3. Search Audio keyword `piano` with All/Any/Relevance. Open API diagnostics; record Received, Inspected, Displayed and rejection counts, code and stage. Try Next if available. If live native calls are unavailable, note the actual stage/code.
4. Select Image; same-view diagnostics must be NOT_TESTED until an attempt. Search Saved Library by name; online exact Image ID uses type validation. Unsupported online keyword search is visibly distinguished, not simulated.
5. Verify Saved Image thumbnail icon remains until load confirmed; explicit preview, favorite/save, Browse Back, and music continues while Browser is open. Verify external destruction restores previous layout.
6. Compare observed live API result with mock cases. Pre.7 remains gated on Android UAT.

Outstanding: actual underlying live Audio failure, real image availability, actual icon load, Android layout, and online Image keyword/external provider integration. Do not mark these as PASS from mocks.
