# Pre.7.21 Native Graphics Engine QA
Baseline: 66afb04d7ac7fe6e209cc00d1a749b8a7092392c. QA branch only. Single-file runtime.

## API verification
Reused existing local Mini-API-Dump.json (983 classes); no refresh or new download. Creator Hub:
- https://create.roblox.com/docs/reference/engine/classes/Path2D
- https://create.roblox.com/docs/reference/engine/datatypes/Path2DControlPoint
- https://create.roblox.com/docs/reference/engine/classes/EditableImage
- https://create.roblox.com/docs/reference/engine/classes/AssetService
- https://create.roblox.com/docs/ui/2D-paths

Verified public Path2D properties and SetControlPoints, Path2DControlPoint constructor, AssetService:CreateEditableImage, ImageLabel.ImageContent, Content.fromObject, WritePixelsBuffer and Destroy. Dump identifies DrawTriangle and Path2D.Transparency as restricted; neither is invoked. Blank dynamic image creation may fail or return nil based on environment/device budget; no permission changes, asset import/upload or script access added.

## Implementation
- Shared Native illustration renderer selects Frame/PNG, Path2D for opaque strokes, or EditableImage for filled point shapes including closed Bézier. Strict existing schema and shape budget retained/extended. Bézier uses signed tangent offsets, up to 12 controls; sampled curves as fallback. Filled curve uses 16 samples per segment in raster and 4 in fallback.
- Antialiased even-odd scan conversion to local RGBA pixel buffer, 2 vertical samples and horizontal coverage; no remote asset fetching. Images are retained for the life of mounted label, resized without rebuilding pixels, cleaned on destruction. Global raw pixel budget 8 MiB and 32 images; temporary buffers and engine overhead additional. Raster max-edge setting 256/512/1024, default 512, and separate NativeVector/NativeRaster switches. Existing PNG ellipse/triangle-box fallback kept.
- On API failure/denial, nil, allocation cap or vector resize failure, use bounded legacy geometry. Fallback fill rows snap to shared integer boundaries. Actual backend counts in Performance Monitor and Playground after rendering. This is not a render-success claim about the mobile display.
- Keyframes extend existing local visibility-throttled animation scheduler, with strict 2–8 normalized keys, compatible endpoints, local play state and linear/smooth interpolation. Group bindings x/y/rotation and capsule bindings added; clipped groups cannot animate rotation. Existing no-lazy rule for rotating 3D retained. No Lua execution expanded.
- Focused AI guide and examples updated; explicit Path2D/EditableImage drawing intent and animated drawings use Native route. Existing Native/Intelligent UI panel and scene Native panel share the renderer. Generic GenerativeUI instance schema, charts and general drawing editor not independently converted; no arbitrary API calls exposed to generated UI. Background/gradient keyframe, motion-path object binding, general color interpolation, persistent raster cache, arbitrary script/user message renderer and full runtime dump loader are deferred. Existing controls, permissions and main branch untouched.

## Evidence
Offline mocks cover pixel contents (full coverage, transparent and antialiased edge), raster allocation/error/cleanup/budgets, vector points/resize/fallback, disabled renderer flags, curve validation, keyframe interpolation and malformed input, group clip guards, settings normalization and prompt routing. Full old regression plus new checks and compilation executed before commit. These do not prove Roblox runtime support or visual acceptance.
Pending: Gemini live API, authorized Android UAT, actual image/curve display, FPS, GPU memory, asset permissions, layer order and host version compatibility. No hardcoded mascot art or fabricated tool execution.

Executed: 897 counted offline assertions (773 baseline + 102 graphics + 4 policy + 18 additional routing assertions), plus Playground and Explorer fixtures; Luau compilation PASS. Cached dump SHA256 2ea2bc8f766b3e0a919f8fc61e3cfea7c806306ad79fe451c7b7a28c913f0f4e (unchanged).
