# Native renderer extensions

The existing markers and the six preset charts remain compatible. Native layouts use one object inside the existing Native marker. Scene descriptors use the existing ARCSEN_UI marker, with a title and scene3d. State references stay local. The new components use declarative data.

| Component | Fields | Limits |
|---|---|---|
| Color state | id, kind color, value [r,g,b] | Integer 0–255 per channel |
| Color swatch | type color-swatch, fixed color or local bind, optional label, size, radius, style, when | Size 12–64, radius 0–24 |
| Gradient swatch | type gradient-swatch, stops {at,color}, optional rotation, size, radius, style, when | 2–6 strictly ascending offsets including 0 and 1. Rotation 0–359 |
| Color picker | type color-picker, local color bind, optional label, style, when, enableWhen | HEX or three comma-separated channels |
| Table color cell | { "color": [r,g,b] } | Existing table row limits apply |
| Universal graph | type graph, x/y axes, optional space, equalUnits, height, label, style, when, notes, and exactly one of series or energy | 200 graphical units per graph and shared 440-unit geometry ceiling |
| Axis | min, max, optional label, unit, ticks, scale | −1e6…1e6, strictly increasing, ticks 2–8, linear or positive log |
| Graph series | kind, label, points, optional fixed color or colorBind, opacity | 1–8 series, ≤48 points per data series, numeric literals or { "ref": "id" } |
| Graph annotation | { "at": [x,y], "text": "Caption" } | Up to 8 |
| Function series | kind function, label, domain, expr, optional samples, fixed color or colorBind, opacity | Cartesian, 8–64 samples, depth 6 and 48 expression nodes across the graph |
| Energy recipe | reactant, product, barrierAboveHigher, optional catalystReduction | Cartesian linear axes, numeric literals or refs. Omit series |
| Scene graph | scene3d.graph with kind, x/y/z axes and optional color or legend | Axes within ±10000. Shared scene limit of 48 nodes in Limit, 120 in Unlimited |
| Scene graph data | scatter, curve or vectors with points [x,y,z] | ≤24 points. Curve ≥2. Vectors use endpoint pairs |
| Scene surface | kind surface, expr, optional resolution | Wireframe, 3–5 samples per axis. Mathematical Z is height |

Data series kinds are line, dots, bars, region, vectors, segments and rects. Line can use dashed and smooth. Segment pairs can use dashed. Bars can specify width in X units. Bars and stepped regions can specify a baseline. Polar X uses radians from 0 to 2π and radial Y starts at zero. Cartesian linear graphs can opt into equal units.

Function and surface expressions accept a literal number, a local state ref, {"var":"x"} or, for a surface, {"var":"y"}. Operation objects contain op and args. Binary operators are add, subtract, multiply, divide and pow. Unary operators are sin, cos, tan, exp, ln, log10, sqrt and abs. Undefined and unbounded results are omitted. Conservative interval checks avoid joins across possible singularities.

State and renderer feature limits still apply to old and new descriptors. Renderer preferences affect display sampling and decoration while preserving the dataset, evaluated value at a given coordinate, and permissions. Native response settings migrate using the original NewAIResponse and MathRendering keys. Recovery and preset settings are local preferences.

## Validated files

- [Graph fixtures](arcsen-pre4514-graphs.json)
- [Scientific fixtures](arcsen-pre4517-science.json)
- The source file contains complete Native color, function and energy examples under NativeCapabilityExamples, and the wireframe example under Scene3D.prompt.
