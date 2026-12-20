# Pre.6.15 — Exact Asset ID metadata integration

Source commit `d6ca47df16451313b8d452365a25810c985fc147`, verified byte-for-byte through GitHub. Changes limited to NativeAssetSearch, AssetBrowserPage, explicit AssetMetadata permission, version/changelog. No external transport, executor APIs, new media loading, or playback changes.

## Supported scope
- Separate **Asset ID** tab: exact numerical lookup using documented MarketplaceService:GetProductInfoAsync, retained AssetRead engine permissions, cooldown, cancellation and timeout.
- Decal (13), Video (62), FontFamily (73): read-only metadata, never use/save/favorite/play. Decal texture ID remains unavailable because metadata does not establish it. No direct asset loading or inferred texture identifiers.
- New native permission **Asset ID metadata lookup** is off by default, explicitly opt-in, independently revocable, and included in Revoke All.
- Audio and Image routes remain unchanged. Keyword search for Decal/Video/Fonts is not provided by this integration.
- No live API call in test environment; true engine capability and actual mobile UX pending.

## Source QA
| Suite | Passed assertions |
| --- | ---: |
| Browser page model, native mock, permission/lookup scenarios | 570 |
| Library UI | 259 |
| Native tools | 129 |
| General UI | 314 |
| Total | 1272 |

The previously identified legacy browser expectation (8 results versus 40) remains outside the passing suites. New tests cover permission-off, explicit opt-in, three response types, malformed/wrong identity metadata, no incidental texture ID, nonnumeric input, stale results after revocation, manual copy, and Revoke All.

References: [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService), [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#GetProductInfoAsync), [AssetType](https://create.roblox.com/docs/reference/engine/enums/AssetType).

Pre.7 live Web Search/URL Context still pending a supported authorized provider connection. No release or Android UAT acceptance claimed.
