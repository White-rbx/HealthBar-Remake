# Arcsen Pre.6.16 — Unified Asset Library & Browser Filters

Source commit `28ab188ff8ecd930cf3d6f2c60253090d976c5b7`; GitHub readback matched the candidate exactly. Scoped change to the Native Asset Browser, native search type filter, existing Asset Library, Playlist, picker, and audio UI sync. Loader, transport, existing device-storage access, and production branches unchanged.

## Implemented
- Removed Asset Type tab row. All, Audio, Images, Decals, Videos, Fonts are draft choices inside the existing Filter panel. Apply commits the selection; Back discards it; Reset returns to All. A changed type does not automatically issue a request.
- Audio keyword search and explicit image exact-ID search retained. Decal/Video/Fonts are exact-ID metadata lookup only; selected category must match returned metadata. All uses audio keywords or exact-ID metadata for Decal/Video/Fonts; Image exact-ID lookup still uses the Image filter, so All is not universal Creator Store search.
- Shared existing session library accepts Audio, Image, Decal, Video and Fonts. New media types are metadata-only and may be saved/favorited; no media activation, inferred texture IDs, or use of these types in audio/image pickers.
- SavedAsset.json portable snapshot: Version, Assets grouped by type, Favorites, Recent, default playlist and bounded AudioSettings. Built-in assets are not duplicated; favorite references are retained. Restored loaded flags are reset and playback never starts automatically.
- Export JSON / Restore JSON are explicit controls in existing Asset Library management. Restore validates the entire snapshot before replacement; UI requires a second press with the same JSON. Older manual descriptors remain supported.
- Library updates refresh existing picker/Browser views, and playlist revision refreshes audio selection.

## Verification
| Suite | Passing assertions |
| --- | ---: |
| Browser page with Filter and metadata save integration | 591 |
| Library and JSON snapshot/mock codec, playlist restore | 336 |
| Native tools UI | 129 |
| General UI | 314 |
| Total from passing suites | 1370 |

The previously failed legacy Browser fixture still expects 8 versus 40 results; excluded from passes. JSON codec tested through a mock of the documented HttpService codec and actual snapshot/restore validations, not native runtime. No full application Luau compilation or Android UAT performed.

## Pending/limits
No automatic file creation, writing, or reading at Arcsen/cache/SavedAsset.json in this checkpoint. Export/Restore is a manual JSON text backup; active storage remains session-only. The file name is the logical backup format, not proof of a file on the user's device. Actual automatic persistence, verified Decal Texture ID acquisition, unsupported keyword discovery, live Android behavior, and Pre.7 provider integration remain pending. No executor-specific file or clipboard API was added.
