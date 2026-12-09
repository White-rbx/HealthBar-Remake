# Arcsen Pre.45.7 validated examples

These examples are copied from the production prompt. The regression harness checks their marker envelopes, validates the objects, and invokes the production renderers with mocked Roblox APIs. The state header is omitted here so the descriptor can be read independently.

## Responsive dashboard

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Responsive dashboard","states":[],"layout":{"type":"responsive","children":[{"type":"card","children":[{"type":"text","label":"Sample data: 24 active jobs"}],"label":"Operations"},{"type":"card","children":[{"type":"text","label":"7 jobs waiting"}],"label":"Queue"}],"style":{"breakpoint":330,"padding":6,"justify":"space-between"}}}[[/ARCSEN_NATIVE]]
```

## Project status

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Project status","states":[],"layout":{"type":"group","children":[{"type":"text","label":"Project status"},{"type":"grid","children":[{"type":"card","children":[{"type":"text","label":"Ready"}],"label":"Design"},{"type":"card","children":[{"type":"text","label":"In progress"}],"label":"Build"}],"columns":2},{"type":"collapse","children":[{"type":"text","label":"Review on Friday"}],"label":"Notes"}]}}[[/ARCSEN_NATIVE]]
```

## Area calculator

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Area calculator","states":[{"id":"w","kind":"number","value":2,"min":1,"max":10,"step":1},{"id":"h","kind":"number","value":3,"min":1,"max":10,"step":1}],"layout":{"type":"group","children":[{"type":"responsive","children":[{"type":"slider","bind":"w","label":"Width"},{"type":"slider","bind":"h","label":"Height"}]},{"type":"stat","bind":"area","label":"Area"},{"type":"button","op":"reset-all","label":"Reset"}]},"derived":[{"id":"area","expr":{"op":"multiply","args":[{"ref":"w"},{"ref":"h"}]}}]}[[/ARCSEN_NATIVE]]
```

## Details

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Details","states":[{"id":"open","kind":"boolean","value":false}],"layout":{"type":"group","children":[{"type":"checkbox","bind":"open","label":"Show details"},{"type":"card","children":[{"type":"text","label":"Only visible when enabled"}],"label":"Details","when":{"ref":"open"}}]}}[[/ARCSEN_NATIVE]]
```

## Signal icon

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Signal icon","states":[],"layout":{"type":"group","children":[{"type":"illustration","label":"Yellow sun and waves","viewBox":[240,120],"shapes":[{"type":"circle","x":92,"y":18,"width":56,"height":56,"fill":[252,191,80]},{"type":"polyline","points":[[10,104],[65,88],[120,104],[175,88],[230,104]],"stroke":[93,189,239],"strokeWidth":4}]}]}}[[/ARCSEN_NATIVE]]
```

## Sunset

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Sunset","states":[],"layout":{"type":"group","children":[{"type":"illustration","label":"Sunset over two mountain ranges","viewBox":[480,260],"shapes":[{"type":"gradient","x":0,"y":0,"width":480,"height":260,"fill":[41,58,120],"endColor":[242,132,111]},{"type":"circle","x":310,"y":46,"width":72,"height":72,"fill":[255,208,138]},{"type":"triangle","points":[[0,260],[174,98],[370,260]],"fill":[43,56,98]},{"type":"polygon","points":[[152,260],[322,138],[480,218],[480,260]],"fill":[23,40,72]}]}]}}[[/ARCSEN_NATIVE]]
```

## Animated shape editor

```text
[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Animated shape editor","states":[{"id":"width","kind":"number","value":40,"min":20,"max":160,"step":5},{"id":"play","kind":"boolean","value":false},{"id":"tint","kind":"choice","value":"Blue","options":["Blue","Green","Amber"]}],"layout":{"type":"group","children":[{"type":"responsive","children":[{"type":"slider","bind":"width","label":"Width"},{"type":"select","bind":"tint","label":"Color"}]},{"type":"checkbox","bind":"play","label":"Animate"},{"type":"illustration","label":"Press the rectangle to grow it","viewBox":[240,120],"shapes":[{"type":"rounded-rectangle","x":20,"y":44,"width":40,"height":40,"radius":5,"bindings":{"width":"width","fill":"tint"},"onActivate":{"op":"increment","bind":"width"}}]},{"type":"button","op":"reset-all","label":"Reset"}]},"animations":[{"bind":"width","playBind":"play","from":40,"to":160,"duration":3,"easing":"smooth","loop":true}]}[[/ARCSEN_NATIVE]]
```

## Free-camera room

```text
[[ARCSEN_UI:{"title":"Free-camera room","scene3d":{"nodes":[{"id":"display","class":"Part","properties":{"Size":[5,3,0.4],"Color":[64,105,166]}}],"camera":{"mode":"free","position":[0,2,10],"focus":[0,0,0],"speed":8,"bounds":{"min":[-20,0,-20],"max":[20,12,20]}},"interaction":{"AllowMove":true,"AllowRotation":true,"AllowZoom":true,"AllowVertical":true,"AllowBoost":true,"ResetView":true}}}]]
```

## First-person inspection

```text
[[ARCSEN_UI:{"title":"First-person inspection","scene3d":{"nodes":[{"id":"display","class":"Part","properties":{"Size":[5,3,0.4],"Color":[64,105,166]}}],"camera":{"mode":"first-person","position":[0,2,10],"focus":[0,0,0],"speed":8,"bounds":{"min":[-20,0,-20],"max":[20,12,20]},"keybinds":{"forward":"I","back":"K","left":"J","right":"L"},"joystickSize":56},"interaction":{"AllowMove":true,"AllowRotation":true,"AllowZoom":true,"AllowVertical":true,"AllowBoost":true,"ResetView":true}}}]]
```

## Cube

```text
[[ARCSEN_UI:{"title":"Cube","scene3d":{"nodes":[{"id":"cube","class":"Part","properties":{"Size":[4,4,4],"Color":[115,184,255],"Material":"SmoothPlastic"}}]}}]]
```

## House

```text
[[ARCSEN_UI:{"title":"House","scene3d":{"nodes":[{"id":"walls","class":"Part","properties":{"Size":[8,4,6],"Color":[228,202,160],"Material":"Wood"}},{"id":"roof","class":"WedgePart","properties":{"Size":[8,3,6],"CFrame":[0,3.5,0,0,0,0],"Color":[145,73,69]}},{"id":"door","class":"Part","properties":{"Size":[2,3,0.2],"CFrame":[0,-0.5,-3.1,0,0,0],"Color":[65,45,44]}}],"interaction":{"AllowRotation":true,"AllowZoom":true,"AllowPan":true,"ResetView":true}}}]]
```

## World label and HUD

```text
[[ARCSEN_UI:{"title":"World label and HUD","scene3d":{"nodes":[{"id":"display","class":"Part","properties":{"Size":[5,3,0.4],"Color":[64,105,166]}}],"labels":[{"object":"display","face":"Top","offset":[0,0.5,0],"text":"Monitor","occlusion":true}],"native":{"panel":{"type":"interactive-panel","title":"Monitor controls","states":[{"id":"width","kind":"number","value":5,"min":1,"max":10,"step":1}],"layout":{"type":"group","children":[{"type":"slider","bind":"width","label":"Model width"}]}},"bindings":[{"state":"width","object":"display","property":"SizeX","direction":"in"}],"placement":"hud"}}}]]
```

## Projected monitor control

```text
[[ARCSEN_UI:{"title":"Projected monitor control","scene3d":{"nodes":[{"id":"display","class":"Part","properties":{"Size":[5,3,0.4],"Color":[64,105,166]}}],"native":{"panel":{"type":"interactive-panel","title":"Monitor controls","states":[{"id":"width","kind":"number","value":5,"min":1,"max":10,"step":1}],"layout":{"type":"group","children":[{"type":"slider","bind":"width","label":"Model width"}]}},"bindings":[{"state":"width","object":"display","property":"SizeX","direction":"in"}],"placement":"anchor","anchor":{"object":"display","face":"Back","offset":[1,0,0]}}}}]]
```

## Solar system (illustrative)

```text
[[ARCSEN_UI:{"title":"Solar system (illustrative)","scene3d":{"nodes":[{"id":"sun","class":"Part","properties":{"Shape":"Ball","Size":[4,4,4],"Color":[255,182,51],"Material":"Neon"}},{"id":"earth","class":"Part","properties":{"Shape":"Ball","Size":[1.6,1.6,1.6],"CFrame":[7,0,0,0,0,0],"Color":[58,151,239]}}],"interaction":{"AllowRotation":true,"ResetView":true},"motions":[{"object":"earth","kind":"orbit","axis":"Y","rate":30,"center":[0,0,0]}],"native":{"panel":{"type":"interactive-panel","states":[{"id":"play","kind":"boolean","value":true}],"rows":[[{"type":"checkbox","bind":"play","label":"Animate orbit"}]]},"bindings":[{"state":"play","object":"@scene","property":"Playing","direction":"in"}]}}}]]
```

## Cube geometry

```text
[[ARCSEN_UI:{"title":"Cube geometry","scene3d":{"nodes":[{"id":"cube","class":"Part","properties":{"Size":[2,2,2]}}],"native":{"panel":{"type":"interactive-panel","states":[{"id":"side","kind":"number","value":2,"min":1,"max":10,"step":1},{"id":"zoom","kind":"number","value":50,"min":20,"max":100,"step":1},{"id":"tint","kind":"choice","value":"Blue","options":["Blue","Green","Amber"]}],"rows":[[{"type":"slider","bind":"side","label":"Side"}],[{"type":"value","bind":"area","label":"Surface area"}],[{"type":"value","bind":"volume","label":"Volume"}],[{"type":"slider","bind":"zoom","label":"Camera FOV"}],[{"type":"select","bind":"tint","label":"Cube color"}]],"derived":[{"id":"area","expr":{"op":"multiply","args":[6,{"op":"multiply","args":[{"ref":"side"},{"ref":"side"}]}]}},{"id":"volume","expr":{"op":"multiply","args":[{"ref":"side"},{"op":"multiply","args":[{"ref":"side"},{"ref":"side"}]}]}}]},"bindings":[{"state":"side","object":"cube","property":"Size","direction":"in"},{"state":"zoom","object":"@camera","property":"FieldOfView","direction":"both"},{"state":"tint","object":"cube","property":"Color","direction":"in"}]},"interaction":{"ResetView":true,"AllowRotation":true,"AllowZoom":true}}}]]
```

## Model editor

```text
[[ARCSEN_UI:{"title":"Model editor","scene3d":{"nodes":[{"id":"cube","class":"Part","properties":{"Color":[110,170,255]}}],"interaction":{"ResetView":true},"native":{"panel":{"type":"interactive-panel","states":[{"id":"width","kind":"number","value":2,"min":1,"max":8,"step":1},{"id":"tint","kind":"choice","value":"Blue","options":["Blue","Green","Amber"]},{"id":"name","kind":"choice","value":"Cube A","options":["Cube A","Cube B"]}],"rows":[[{"type":"slider","bind":"width","label":"Width"}],[{"type":"select","bind":"tint","label":"Color"}],[{"type":"select","bind":"name","label":"Name"}]]},"bindings":[{"state":"width","object":"cube","property":"SizeX","direction":"in"},{"state":"tint","object":"cube","property":"Color","direction":"in"},{"state":"name","object":"cube","property":"Name","direction":"in"}],"placement":"overlay"}}}]]
```

## Camera controls

```text
[[ARCSEN_UI:{"title":"Camera controls","scene3d":{"nodes":[{"id":"cube","class":"Part"}],"camera":{"fieldOfView":50},"interaction":{"ResetView":true},"native":{"panel":{"type":"interactive-panel","states":[{"id":"zoom","kind":"number","value":50,"min":20,"max":100,"step":1}],"rows":[[{"type":"slider","bind":"zoom","label":"Field of view"}],[{"type":"value","bind":"zoom","label":"Camera FOV"}]]},"bindings":[{"state":"zoom","object":"@camera","property":"FieldOfView","direction":"both"}]}}}]]
```

## Permission-gated inspection

```text
[[ARCSEN_UI:{"title":"Permission-gated inspection","scene3d":{"nodes":[{"id":"left","class":"Part","properties":{"CFrame":[-2,0,0,0,0,0],"Color":[60,166,214]}},{"id":"right","class":"Part","properties":{"CFrame":[2,0,0,0,0,0],"Color":[225,164,96]}}],"interaction":{"AllowRotation":true},"native":{"panel":{"type":"interactive-panel","states":[{"id":"pick","kind":"choice","value":"left","options":["left","right"]}],"rows":[[{"type":"select","bind":"pick","label":"Selected object"}]]},"bindings":[],"selection":"pick"}}}]]
```
