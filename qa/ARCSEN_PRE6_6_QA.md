# Arcsen Pre.6.6 — shared offline asset metadata library

Source commit: `6753db263fcf6c059c73e245d9d32b0d568be8e9`  
Source blob: `03efe8ad8fde18e632b6d0d07152b3364ced1681`  
Baseline: Pre.6.5, `0537ad9cfda46289ac9ef46b0ef21244873e0969`

## Scope and implementation
- Settings > Tools > Asset Library: bounded 192-entry session catalog, seeded with 56 unique owner-supplied character image IDs, and manually entered permitted platform Image/Audio Asset IDs.
- Search by name, tag, type or numeric ID; Favorites, Recent, eight-result pages, selection details and prior native-load observation. No automatic media load from a search.
- Shared picker in Image Preview, Music, Mascot Custom, Pet Custom, and Character Sounds. Selection stages an ID in the existing input; user must explicitly preview, add/play, Set/Apply, or Apply sound settings. Standalone picker routes to the existing appropriate Settings tool.
- Native successful Image/Sound IsLoaded observations mark catalog metadata as previously loaded, not a guarantee of future access. Playlist adds/imports and character choices can register metadata. No network query during catalog search.
- Manual ARC-ASSET/1 textual export/import, bounded, validated and atomic; includes user metadata and favorites. Library is session-local unless the user exports and restores the descriptor. Built-ins retained and user metadata/favorites/recent cleared by confirmed local reset.
- Settings > Diagnostics > Compatibility: ten native member presence checks; declared/unavailable, runtime unverified. It reads member presence only and does not invoke inspected APIs, create test Instances, run sUNC, or assign a compatibility score.
- Existing media/character permissions and numeric Roblox Asset ID validation remain. No new arbitrary filesystem access, getcustomasset integration, online search/download, loader or executor capability. Existing attachment implementation is unchanged.
- Existing background music, permission revocation, command routing, artwork registry, and scoped native UI layout retained.

## QA
| Executed suite | Assertions |
|---|---:|
| Current extracted asset library UI/model, routing and diagnostics | 259 |
| Current extracted inline command and background music UI | 314 |
| Current extracted changed character editor/sound picker with retained personalization harness | 123 |
| Current extracted Learning Lab and image preview UI | 51 |
| Current extracted Settings audio/permissions UI | 129 |
| Preserved arithmetic fixtures | 85 |
| Preserved project/native-scope fixtures | 189 |
| Preserved character registry, playback, image buffer and Pet status fixtures | 746 |
| Preserved educational model fixtures | 65 |
| Total | 1961 |

876 current-extracted-source/hybrid UI assertions; 1085 preserved-fixture assertions. 20 static source checks passed separately. Source readback matched candidate and blob SHA. Lua 5.4 extraction and mocked engine only; no full Luau compilation or physical Android acceptance.

## Android UAT — pending
1. Browse Asset Library in Settings, search mascot/pet images by action, ID and name. Validate paging, Favorites and Recent.
2. Add authorized Image/Audio IDs with names/tags; select a result, confirm media input populates, then explicitly preview or add/play in the appropriate tool.
3. Browse from both /asset and /music inline cards; verify no overlay or child clipping, and verify playback continues when the Arcsen window hides.
4. Select image IDs for separately selected Mascot and Pet frames, Set/Apply; choose an audio ID from Character Sounds and explicitly Apply.
5. Export and manually reimport the descriptor; reject invalid/duplicate/oversized items; ensure favorites restore but load state is not fabricated.
6. Refresh Compatibility: no runtime test score, network search or test instance. Verify actual asset access separately using permitted native preview controls.
7. Confirm native permission revocation and confirmed reset preserve built-ins while clearing user metadata and stopping owned playback.
8. Recheck Android layout/UIScale, prior thumbnail and HTTP issues independently.

Catalog search is offline metadata search; native platform asset retrieval may still require connectivity or cached assets.
