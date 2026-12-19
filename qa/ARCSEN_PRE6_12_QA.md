# Arcsen Pre.6.12 — Roblox-only Asset Browser / In-Script Assets

Date: 2026-12-19 (Asia/Bangkok)
Branch: arcsen-chat-settings-qa
Version: UIs 7.3.52-rc.1.3-pre.6.12
Baseline: cd615383241f3a6b1c58e0f37b09b1d4b7b2b2fb
Source commit: 152de5e5412ee560d030d237c015012c884c5f9f
Blob: 4355229b2f243c320dca495b2981b91cd3aaf50f

## Scope and implementation

- No third-party search, external media download, new Cloudflare Worker, server changes, or unofficial HTTP transport integration. Preserved Pre.6.11 full-window UI.
- Separate Discover (only returned native Trending Audio metadata), Search (native Audio keyword or exact Image ID plus honestly identified user-saved matches), Library (user records), In-Script Assets, Favorites/Recent (combined sources), History.
- In-Script items: 56 unique original character image IDs, 73 existing Lucide registry image IDs, one branding image ID, one character-click audio ID. Total 131 unique registered entries in the source-derived fixture; metadata does not establish actual media accessibility.
- Mascot/Pet records use the existing builtIn flag; shared frame tags remain searchable. Additional registry entries use a separate built-in catalog and do not consume the existing library capacity. Favorite/recent/loaded state and descriptor import/export work across sources, bundled items cannot be deleted or overwritten. Other existing picker behavior preserved. Category choices: All, Mascot, Pet, Character Sounds, Lucide Icons, Branding. Existing folder icon used for In-Script navigation.
- Discover does not silently substitute bundled or saved assets after a failed native request. User-saved fallback remains available in Search, separately identified. Actual blank-keyword native discovery support remains unverified.
- Native Audio filters: six documented sort types, Music/Sound Effect subtype, preset/custom duration (0–86400 seconds, min <= max), Artist, Album, Title, Tag. Creator name is a client-side filter of the current returned page, not a global provider search. Preserve IsEndorsed and validated ID checks; diagnostic counts include creator-filter rejection.
- Local filters: type Image/Audio/All, previously loaded/Favorites/Recent, local name/ID/recent sort, bundled category. Draft filters only commit with Apply; Reset All resets the draft; invalid inputs never issue native requests. Active-filter count shown. Discover has a fixed Trending preset. Image keyword search remains local, not online. Creator type, Decal/Video and provider-specific filters not advertised as implemented.
- Official Creator Store search is documented separately from native AudioSearchParams. A single independent credential-free POST availability probe with an empty JSON body returned HTTP 403; network restrictions or provider rejection cannot be distinguished and the probe is not a valid search-schema/live-results test. No successful live Creator Store search was observed. No direct web API client integration was performed.

Official references:
- https://create.roblox.com/docs/reference/engine/classes/AudioSearchParams
- https://create.roblox.com/docs/reference/engine/enums/AudioSortType
- https://create.roblox.com/docs/reference/engine/classes/AudioPages
- https://create.roblox.com/docs/cloud/reference/features/creator-store

## Verification

Mock Lua-compatible engine tests on actual changed source excerpts, including fixture generated from existing Lucide registry. Not physical Roblox/Android UAT.

| Suite | PASS |
|---|---:|
| Browser, catalog isolation, registry mapping, filter editing/validation, native mock and lifecycle | 357 |
| Command/inline UI and native media lifecycle | 314 |
| Existing library/picker capacity and metadata | 259 |
| Learning Lab UI | 51 |
| Playback lifecycle | 129 |
| Unchanged calculator/command parser | 85 |
| Total | 1,195 |

Pinned GitHub source verification: exact text and blob matched. Source changes confined to version/changelog, AssetLibrary model and Browser block. No production merge.

## UAT pending

1. Discover must not contain bundled character images; if Roblox returns no audio results, show actual status rather than substitute built-ins.
2. Library must exclude in-script entries. In-Script Assets should show immutable categories, support search and preview, and correctly mark favorites.
3. Verify audio filter dialog scrolling, custom min/max validation, Apply/Reset behavior, no request on draft edits, and Creator current-page label. Record actual native query diagnostics.
4. Search Image by exact Image ID and saved name; confirm online keyword search remains visibly unavailable. Check thumbnails and playback in an authorized environment.
5. Live provider results remain unverified; do not declare Pre.7 acceptance or online Image keyword search complete.

