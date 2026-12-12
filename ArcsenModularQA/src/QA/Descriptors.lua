-- Deterministic examples, not live model output.
local D={}
D.controls=[=[{"version":1,"title":"Local controls","state":{"enabled":false,"amount":2,"choice":"Blue","note":"Hello"},"nodes":[
{"id":"toggle","kind":"toggle","label":"Show","bind":"enabled"},
{"id":"increment","kind":"button","label":"Add one","action":{"op":"add","key":"amount","value":1}},
{"id":"slider","kind":"slider","label":"Amount","bind":"amount","min":0,"max":10,"step":1},
{"id":"progress","kind":"progress","label":"Progress","bind":"amount","min":0,"max":10},
{"id":"conditional","kind":"status","text":"Hidden initially","binding":{"key":"amount","prefix":"Amount: "},"visibleWhen":{"key":"enabled","equals":true}},
{"id":"choice","kind":"dropdown","label":"Color","bind":"choice","options":["Blue","Green","Red"]},
{"id":"input","kind":"input","label":"Note","bind":"note","maxLength":20},
{"id":"bound","kind":"text","binding":{"key":"note","prefix":"Note: "}},
{"id":"expand","kind":"expand","title":"Details","children":[{"id":"expanded","kind":"text","text":"More content"}]}
]}]=]
D.layout=[=[{"version":1,"nodes":[{"id":"card","kind":"card","title":"Measurements","children":[
{"id":"text","kind":"text","rich":true,"text":"<b>Safe</b> <script>literal</script>"},
{"id":"divider","kind":"divider"},{"id":"row","kind":"row","children":[{"id":"icon","kind":"icon","name":"heart"},{"id":"image","kind":"image","asset":"123456","alt":"Approved sample","height":40}]},
{"id":"table","kind":"table","headings":["City","Count","Missing"],"rows":[["Bangkok",3,null],["Chiang Mai",-1,true]]}
]}]}]=]
D.charts=[=[{"version":1,"nodes":[
{"id":"bar","kind":"chart","chart":"bar","title":"Signed bars","points":[{"label":"A","value":-4},{"label":"B","value":0},{"label":"C","value":8},{"label":"D","value":null}],"unit":" u"},
{"id":"hbar","kind":"chart","chart":"horizontal-bar","points":[{"label":"A","value":-4},{"label":"B","value":8}]},
{"id":"line","kind":"chart","chart":"line","points":[{"x":0,"y":-1},{"x":1,"y":2},{"x":2,"y":null},{"x":3,"y":4}]},
{"id":"scatter","kind":"chart","chart":"scatter","points":[{"x":-1,"y":2},{"x":2,"y":-3},{"x":4,"y":0}]},
{"id":"pie","kind":"chart","chart":"pie","points":[{"label":"A","value":1},{"label":"B","value":3},{"label":"Zero","value":0}]},
{"id":"candle","kind":"chart","chart":"candlestick","points":[{"label":"A","open":2,"high":5,"low":1,"close":4},{"label":"B","open":4,"high":6,"low":2,"close":3}]}
]}]=]
D.illustration=[=[{"version":1,"nodes":[{"id":"drawing","kind":"illustration","title":"Educational diagram","width":320,"height":180,"shapes":[
{"kind":"rect","x":0.05,"y":0.05,"w":0.4,"h":0.3,"color":"#44AAFF","gradient":{"from":"#44AAFF","to":"#FFFFFF","rotation":45}},
{"kind":"rounded","x":0.55,"y":0.05,"w":0.35,"h":0.3,"radius":8,"rotation":12,"transparency":0.2},
{"kind":"circle","x":0.05,"y":0.45,"w":0.25,"h":0.35},
{"kind":"line","x":0.3,"y":0.7,"x2":0.7,"y2":0.5,"thickness":2},
{"kind":"polygon","points":[[0.6,0.5],[0.9,0.5],[0.75,0.9]],"color":"#FFB454","rotation":5},
{"kind":"text","x":0.32,"y":0.72,"w":0.35,"h":0.2,"text":"Triangle","color":"#FFFFFF"}
]}]}]=]
D.cheap=[=[{"version":1,"nodes":[{"id":"cheap","kind":"illustration","title":"Rectangle","width":200,"height":100,"shapes":[{"kind":"rect","x":0.1,"y":0.1,"w":0.8,"h":0.8}]}]}]=]
D.scene=[=[{"version":1,"state":{"angle":0},"nodes":[
{"id":"angleControl","kind":"slider","label":"Rotation","bind":"angle","min":0,"max":90,"step":15},
{"id":"scene","kind":"scene","title":"Geometry","camera":{"target":[0,0,0],"radius":10,"yaw":20,"pitch":15,"fov":45},"objects":[
{"id":"cube","shape":"block","position":[0,0,0],"size":[2,2,2],"rotation":[0,0,0],"material":"SmoothPlastic","color":"#66C8FF","binding":{"key":"angle","property":"rotationY"}},
{"id":"ball","shape":"ball","position":[3,0,0],"size":[1,1,1],"rotation":[0,0,0],"material":"Neon"},
{"id":"cylinder","shape":"cylinder","position":[-3,0,0],"size":[1,2,1],"rotation":[0,0,90],"material":"Plastic"},
{"id":"wedge","shape":"wedge","position":[0,-2,0],"size":[2,0.5,2],"rotation":[0,0,0],"material":"Metal"}
],"animation":{"object":"ball","axis":"y","degreesPerSecond":45,"seconds":1}}
]}]=]
D.math=[=[{"version":1,"nodes":[{"id":"eq","kind":"math","latex":"\\frac{a^2}{\\sqrt{b}}+\\sum_{i=1}^{n}i"}]}]=]
D.recovery=[=[{"version":1,"nodes":[{"id":"good","kind":"text","text":"Valid sibling"},{"id":"bad","kind":"script","code":"not executed"},{"id":"good2","kind":"text","text":"Preserved"},{"id":"wrong","kind":"image","asset":"999","alt":"Not approved"},{"id":"badref","kind":"toggle","bind":"missing","label":"Missing"}]}]=]
function D.fence(s)
    return "```arcsen-ui\n"..s.."\n```"
end
return D
