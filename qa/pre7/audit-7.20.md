# Pre.7.20 QA — 2026-12-23

Baseline: a3939291eabca92c74469c5754b59945a3f6b4e4. Single-file runtime; QA branch only.

## Targeted changes
- New capsule and triangle-box primitives, unoutlined ellipse mask, stretch/tint/rotation support, bounded scan-strip fallback until IsLoaded, budget charges for fallback. Existing point triangles, outlined ellipses and icon Fit remain supported.
- Image by Layout guide and schema example updated. No subject artwork is hardcoded into the generator.
- Explicit short scene request e.g. "Now mountain 3D" produces fresh intent, not inherited movement flags; explanatory and explicit no-3D turns are rejected by scene intent.
- No Lazy Render only opens latest static 3D scene automatically; continuous motions/AutoRotate require manual open. Existing visibility-throttled animation scheduler retained.
- Playground Working log uses Font.Code at 12, existing inline lifecycle and honest client stages retained.

## API metadata
No external API dump file was present in the inspected development workspace or QA tree. Existing runtime metadata is a limited, read-only subset. Retrieved the public Roblox Client Tracker Mini-API-Dump.json into local development cache (not an Android download or a runtime dependency). 983 classes; Version 1 is schema metadata, not engine version. SHA256 2ea2bc8f766b3e0a919f8fc61e3cfea7c806306ad79fe451c7b7a28c913f0f4e. Checked 14 used property names and read/write security, including inherited properties. Future cache check should reuse this valid JSON. No metadata-derived permissions or new live property edit scope.
CanvasGroup always clips and has additional texture memory/LayerCollector constraints per Creator Hub; keep normal unclipped group Frame. No group-wide gradient implementation in this revision.

## Verification boundary
Run Luau compiler, QA Python suites and extracted legacy Luau fixtures. New geometry fixture tests actual production validation and mock UI rendering, mask-load toggles and budget. Source tests are not proof of device PNG delivery, rendering appearance or provider behavior.
Pending: live Gemini provider, network image permission, asset availability, Android rendering/FPS and touch acceptance. User-authored arbitrary script execution is not added; declarative animations remain supported. User-message Native rendering, full runtime API metadata loader, group-wide gradient and broader Native Tools changes deferred. No change to existing permission checks or release state.
