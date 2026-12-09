# Arcsen Pre.45.7 schema

This guide describes the development build on `arcsen-chat-settings-qa`. The production validators in `Arcsen.lua` take precedence if a descriptor is rejected. Complete descriptors used by the runtime tests are in [Arcsen-Pre45.7-Examples.md](Arcsen-Pre45.7-Examples.md).

## Wire and permissions

| Capability | Envelope | Setting |
|---|---|---|
| Standard and Native Math | State header followed by text, with LaTeX in supported delimiters | Math Rendering for typesetting |
| Native displays, Intelligent UI, Image by Layout and declarative animation | `[[ARCSEN_NATIVE]]` + one JSON object + `[[/ARCSEN_NATIVE]]` | Beta Features → New AI Response |
| Generative UI, including the existing reviewed Hybrid subset | `[[ARCSEN_UI:{"title":"…","root":{…}}]]` | Chat UI Generator. Hybrid also requires the existing script authority and explicit per-mount approval |
| Native 3D | `[[ARCSEN_UI:{"title":"…","scene3d":{…}}]]` | Chat UI Generator |
| Native panels, projected UI and labels within a scene | Fields within that same `scene3d` object | Chat UI Generator and New AI Response |

Start ordinary responses with the existing state marker. Put JSON directly in its marker envelope. The UI arrays, object fields, references and actions below are case-sensitive. Use valid JSON types and literal string values. An executable Native layout or scene is unavailable under every sandbox setting.

## Intelligent UI

A composable Native object is `{"type":"interactive-panel","states":[],"layout":{…}}`. Each panel has independent state. A panel can still use legacy `rows` in place of `layout`.

| Component | Fields beyond `type`, `when`, `gap` and `style` |
|---|---|
| `stack`, `column`, `group` | `children` in vertical order |
| `row`, `columns` | `children`; constrained widths and wrapping when available space is insufficient |
| `grid` | `children`, `columns` of 2 or 3; collapses to fewer columns as width decreases |
| `responsive` | `children`; row at `style.breakpoint` or wider, vertical below it |
| `card` | `children`, optional `label` |
| `collapse` | `children`, required `label`, optional boolean `open` |
| `tabs` | 2–4 `tabs` of `{label,content}`; each label is distinct |
| `overlay` | `children`; specify `style.height`, `style.heightBind` or `style.aspectRatio` |
| `divider`, `space`, `spacer` | Leaf components. A space or spacer uses `height` from 1–24 pixels |

Use 1–8 children per container, up to 16 containers, four group levels and 24 leaves in total. `gap` is an integer from 0–16. Existing values, text, icons, sliders, checkboxes, selects, buttons, meters, charts and tables retain their existing rules. `when` accepts a boolean, a declared boolean reference, or a validated comparison/logical expression.

| Style property | Type and constraint |
|---|---|
| `width` | 0–480 px or `{"scale":0.05}` through `{"scale":1}` |
| `height`, `minWidth`, `maxWidth`, `minHeight`, `maxHeight` | 0–480 px. Width stays within the available space. Default height follows content |
| `heightBind` | Local numeric state or derived ID, clamped to 0–480 px. Omit fixed `height` |
| `aspectRatio` | Width / height from 0.25 to 4 |
| `flex`, `wrap`, `breakpoint` | Row weight 0–8, boolean wrap preference, responsive breakpoint 140–480 px with 320 px default |
| `padding`, `radius`, `border` | Pixel bounds 0–24, 0–24 and 0–4 respectively |
| `horizontal`, `vertical`, `justify` | `left/center/right`, `top/center/bottom`, `start/center/end/space-between` |
| `background`, `stroke`, `transparency` | RGB arrays of three integer channels and opacity control from 0–1 |
| `clip`, `layer` | Boolean clip, integer 0–12 for children of an overlay |

Fractional width, aspect-ratio height and fixed pixel height are supported. Height relative to an auto-sized parent is unavailable. Flexible allocation yields to the container's width budget. Use short labels and avoid nesting several tight fixed-height containers.

## Image by Layout and animation

Embed a leaf `{"type":"illustration","label":"Description","viewBox":[480,260],"shapes":[…]}` in a panel's layout. Use the document's viewBox units with +X right and +Y down. Resizing uniformly scales geometry to the available width with a 360 px display height cap.

| Primitives | Fields |
|---|---|
| `rectangle`, `rounded-rectangle`, `circle`, `ellipse` | `x,y,width,height`, optional `fill,stroke,strokeWidth,opacity,rotation,scale,layer`. Rounded rectangles also accept `radius`. Circles require equal width and height |
| `gradient` | Box fields, `fill` and `endColor`; two colors |
| `triangle`, `polygon`, `line`, `polyline`, `path` | `points` of `[x,y]`, `stroke,strokeWidth,opacity,layer`. A line has 2 points, triangle 3, polygon 3–12, polyline and path 2–12. Triangles, polygons and closed paths support `fill`. Use `closed:true` to close a path |
| `text`, `icon`, `image` | Box fields and optional `fill`. Use `text` and optional `textSize`, an `icon` name, or a digit-only Roblox `assetId` |
| `group`, `layer` | Box fields, `children`, optional `clip`. Clipping requires unrotated groups and unrotated ancestors |

Shape coordinates are 0–1000, dimensions 1–1000, rotation ±180°, scale 0.25–2, opacity 0–1, and layer integer 0–12. ViewBox aspect ratio is 0.5–4. Allow up to 48 shapes, three shape levels and 220 geometry units per illustration, two illustrations per panel and 440 units per rendered response. Polygon and ellipse fills are bounded scan strips with visible approximation on large shapes. Paths use straight segments. The renderer does not parse SVG or depend on EditableImage availability.

Rectangles and rounded rectangles accept `bindings:{x?,y?,width?,height?,opacity?,rotation?,fill?}`. Each value is a local ID. Fill takes a choice containing palette values only, from Blue, Green, Purple, Red, Amber and Muted. `onActivate:{op,bind}` accepts `toggle` for a writable boolean and `increment` or `decrement` for a writable number.

A panel can declare up to three `animations:[{bind,playBind,from,to,duration,loop?,easing?}]`. The number target is unique and writable, endpoints fit its state range, and `playBind` is a local boolean. Duration is 0.2–20 seconds, easing is `linear` or `smooth`, and loop is off by default. A checkbox can pause and resume the track, and `reset-all` rewinds. Derived IDs remain read-only and formula cycles are rejected. UI state updates and animation ticks share the production state updater.

## 3D composition, camera and Spatial UI

`scene3d.nodes` is the existing array of local scene objects. The scene limit remains one active viewport, 48 nodes under Limit and 120 under Unlimited, eight asset references, and a maximum hierarchy depth of eight. Existing declarative `motions` support up to four spin or orbit tracks.

`scene3d.native:{panel,bindings?,placement?,selection?,anchor?}` reuses the Native panel validator. Placement is `above`, `below` (default), `beside` (below when narrower than 460 px), `overlay`, `hud` or `anchor`. Existing bindings use `{state,object,property,direction}`. Direction is `in/out/both`, targets are local scene objects or documented pseudo-targets like `@camera` and `@scene`. The bridge supports dimension, position, color, name, transparency, FOV, motion playback and selection according to the field's rules.

| Camera field | Values |
|---|---|
| `camera.mode` | `static`, `orbit` (default), `free`, `first-person`, `top-down`, `custom` |
| `position`, `focus`, `fieldOfView` | Distinct optional vectors in ±256 studs and FOV 20–100 |
| `speed`, `sensitivity`, `joystickSize`, `joystickColor` | 1–40 studs/sec, 0.25–3, 36–88 px and RGB |
| `bounds` | Optional `{min:[x,y,z],max:[x,y,z]}` for free, first-person or custom |
| `keybinds` | Distinct `forward/back/left/right/up/down/boost`. Defaults W/S/A/D/E/Q/LeftShift. Valid custom inputs are W A S D Q E I J K L U O arrows and left/right Shift/Control |
| `interaction` | Existing orbit/pan/zoom/AutoFit/ResetView options plus `AllowMove`, `AllowVertical`, `AllowBoost`. Vertical and boost require movement |

Auto uses Roblox's preferred input. Mobile and PC can be selected while a scene is open. PC movement begins with **Focus Camera**. Escape or opening a text input releases movement. Dragging on the viewport looks or pans if allowed. Mobile adds permitted joysticks and optional vertical/boost controls. The first-person-style camera moves locally through the model without physical collision or changes to the Roblox player.

Spatial labels use `scene3d.labels:[{text,object,face?,offset?,occlusion?}]` with up to six labels and text up to 64 bytes. The anchored panel uses `placement:"anchor"` and `anchor:{object,face?,offset?,occlusion?}`. Each reference identifies a local part. Faces are Front, Back, Left, Right, Top and Bottom. Offset is a vector in the part's local coordinates, ±32 studs. Projected widgets face the screen, are ordered by depth, are hidden behind the camera, and optionally query scene geometry for occlusion. Their 2D controls use ordinary Roblox touch and mouse hit testing. A HUD stays fixed inside the viewport visual area. These overlays have no perspective-mapped or texture-backed SurfaceGui rendering.
