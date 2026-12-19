# Arcsen Pre.6.9 — Sketch-based Asset Browser workspace

Date: 2026-12-19 (Asia/Bangkok)
Branch: arcsen-chat-settings-qa
Baseline: Pre.6.8 source blob d94892933f9df8d4283982f8316f7fd030787e14
Candidate: 104176b2d4f1e3d4fd7c26f3c6f896811fa5a948
Source blob: 582a490feff5c2564856a1936002511f6a66dc2f

## Changes
The owner's sketch is the layout reference. Existing command and settings routes are preserved. Source diff outside version metadata and Asset Browser is byte-identical.
- At measured width >=650, three columns: left navigation, center search/results with filtering/history and pagination, right independently scrollable detail/preview; bottom status/actions span center and detail columns. Uses relative column widths rather than computing pixel offsets from scaled screen width.
- Compact width stacks nav, results, details and actions; narrower search header becomes two rows. Same controls are retained on resize. Outer chat/settings scrolling remains responsible for small-screen access. This layout is verified with mocked size changes, not visually tested on real Android.
- Search, Library, Favorites, Recent and History navigation; favorites/recent shortcuts clear the previous search text and operate on local library. Direct filter choices with selected states instead of cycle buttons. Filter/history replace content in the center pane to prevent overlay conflicts; explicit Search applies criteria.
- Existing audio search and four-page continuation still native and explicitly triggered; saved search and history remain local.
- New exact Image Asset ID lookup uses MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Asset). Accepts positive numeric IDs within safe integer range, verifies Image AssetTypeId=1 (does not assume a Decal or arbitrary asset is the image ID), validates returned ID if present, sanitizes title/creator. No image keyword search, no generic remote lookup.
- Explicit Preview image uses Roblox ImageLabel with ScaleType.Fit and validated numeric asset ID. Selecting result only displays metadata. Only IsLoaded success records a loaded image in the session library; pending/failure/timeout are distinguished. Scope revocation, selection/search changes and destruction clear the preview and invalidate late callbacks. Audio use still stages the existing native player without autoplay.
- Shared request lock, cooldown and timeout for image metadata and audio search. No automatic requests while typing, no retries, no arbitrary external URLs or executor-specific APIs.

## Backend boundary
Official MarketplaceService, InfoType and AssetType docs verify exact ID retrieval and type values. ImageLabel docs verify that IsLoaded is the native image load signal; moderation-denied images may not load. Actual native client responses and preview availability are not verified here.
Image keyword search, external providers, video, AI-assisted search and external file download/import remain unconnected. Roblox HttpService external requests require an authorized server context; no new game server, production or staging Worker deployment, credentials or unsupported transport was added. The previous limited ArcScriptCenter inspection was not a live provider test. No third-party media connection was represented as working.

Sources:
- https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#GetProductInfoAsync
- https://create.roblox.com/docs/reference/engine/enums/InfoType
- https://create.roblox.com/docs/reference/engine/enums/AssetType
- https://create.roblox.com/docs/reference/engine/classes/ImageLabel#IsLoaded
- https://create.roblox.com/docs/reference/engine/classes/HttpService

## Executed verification
Lua 5.4 mock harness, extracted modified source with normalization of existing Luau compound assignments, mocked native instances/services and clock. No whole-file Luau compilation or live engine/Android visual test.

| Suite | PASS |
| --- | ---: |
| Existing command UI/arithmetic/media lifecycle | 314 |
| Native Asset Library and pickers | 259 |
| Learning Lab and preview | 51 |
| Native playback/inspector/reset | 129 |
| Native search lifecycle | 110 |
| Filter/paging/history regression (updated UI control paths) | 89 |
| New responsive workspace/Image ID/preview | 83 |
| Command parser/math | 85 |
| Candidate-linked subtotal | 1120 |
| Unchanged character UI fixture | 123 |
| Other re-executed historical fixtures | 1000 |
| Total | 2243 |
| Static checks | 22 |

New cases cover geometry hierarchy and breakpoint repositioning, direct filters, mutually exclusive history/filter/results views, ID rejection/typing/no-network, shared lock, metadata type and returned ID checks, image metadata vs actual preview, success-only loaded markers, scope revocation, stale/timeout results and favorite navigation. Exact GitHub source readback matched candidate blob.

## Android UAT (pending, authorized native runtime)
1. Landscape 3-column layout vs owner sketch; confirm touch targets, readable labels, independent result/detail scrolling and footer.
2. Portrait/narrow container reflow and keyboard visibility; confirm controls remain reachable with parent scrolling, no overlap.
3. Nav source and shortcuts, direct filter choices, history, selected highlights, Preview/Save/Use/Favorite.
4. Actual native image ID request, type mismatch and failed moderation/access; verify explicit image preview and IsLoaded state, no auto playback/load on selection.
5. Audio filters and paging, outstanding request behavior; revoke scope or change search during in-flight request.
6. External sources still show not connected; do not report unsupported connections as PASS.

No public/main branch change or Cloudflare deployment. Release remains pending native Android acceptance.
