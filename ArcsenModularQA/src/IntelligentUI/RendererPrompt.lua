-- Provider-independent, intent-routed final-text contract (v1).
local Structured=if script then require(script.Parent.Parent.Providers.StructuredOutput) else require("../Providers/StructuredOutput")
local Prompt={}
Prompt.VERSION=1
Prompt.BASE="For visual output, keep prose outside a line-delimited ```arcsen-ui JSON fence. Use version 1, unique ids, kind, nodes, optional title/state. Only declarative local actions; never code, external paths, unapproved assets, or fabricated data. Keep <=64 nodes, depth <=8, <=4 fences. Invalid content becomes a local fallback."
Prompt.sections={
 table='Tables: {"version":1,"nodes":[{"id":"t","kind":"table","headings":["Item","Value"],"rows":[["A",2],["B",null]]}]}',
 chart='Charts: bar,horizontal-bar,pie use points:[{"label":"A","value":2}]; line,scatter use [{"x":1,"y":2}]; candlestick use label,open,high,low,close. Example {"version":1,"nodes":[{"id":"c","kind":"chart","chart":"bar","title":"Example","points":[{"label":"A","value":2}]}]}. null is missing, never invent data.',
 controls='Local state example {"version":1,"state":{"show":false,"n":2},"nodes":[{"id":"t","kind":"toggle","label":"Show","bind":"show"},{"id":"s","kind":"slider","label":"Level","bind":"n","min":0,"max":10,"step":1},{"id":"p","kind":"progress","label":"Level","bind":"n","min":0,"max":10,"visibleWhen":{"key":"show","equals":true}}]}. Other kinds: text/status binding:{key,prefix,suffix}; button action:{op:set|add|toggle,key,value}; dropdown options; input maxLength; row/column/card/expand children; divider.',
 math='Math: inline $x^2$ or \\(x^2\\); display $$\\frac{a}{b}$$ or \\[\\sqrt{x}\\]. Supported fractions,scripts,roots,Greek/operators,sum,int,matrix/pmatrix/bmatrix,aligned and multiline; no arbitrary TeX macros.',
 illustration='Image by Layout example {"version":1,"nodes":[{"id":"i","kind":"illustration","title":"Diagram","width":320,"height":180,"shapes":[{"kind":"rect","x":0.1,"y":0.1,"w":0.4,"h":0.5,"color":"#66C8FF"}]}]}. Shapes rect,rounded,circle,line,polygon,text; normalized coordinates, <=48 shapes; layer,rotation,transparency,gradient for eligible shapes.',
 scene='Native 3D example {"version":1,"state":{"angle":0},"nodes":[{"id":"s","kind":"scene","title":"Cube","camera":{"target":[0,0,0],"radius":10},"objects":[{"id":"cube","shape":"block","position":[0,0,0],"size":[2,2,2],"rotation":[0,0,0],"binding":{"key":"angle","property":"rotationY"}}]}]}. Owned primitives block,ball,cylinder,wedge; <=32; bounded camera. Optional animation:{object,axis,degreesPerSecond,seconds<=15}. No scripts.',
 medical='Medical learning only: {"version":1,"nodes":[{"id":"m","kind":"medical-simulation","scenario":"sample-a"}]}. Only sample-a/b/c fictional profiles, optional window 2/4/6 s and duration 5–120 s. Do not request or include real patient measurements or identifiers; no thresholds, diagnosis, treatment, medication or triage. Schematic ECG/respiration/pulse only. Anatomy: {"id":"a","kind":"anatomy","topic":"heart"}; topics heart,lungs,skeleton,digestive,nervous. Curated schematic labels, no external assets.',
 physics='Physics learning only: {"version":1,"nodes":[{"id":"p","kind":"physics-simulation","scenario":"pendulum"}]}. Scenarios acceleration,gravity,friction,collision,toss,pendulum,spring,wave,optics,magnetic,circuit,buoyancy. Omit parameters for safe classroom defaults; local learner controls validate all values. No targeting, impact optimization, weapons, hazardous construction or game-world modifications.',
 quiz='Knowledge checks: {"version":1,"nodes":[{"id":"q","kind":"knowledge-check","mode":"single","question":"Which unit measures time?","options":["s","m"],"answer":1,"explanation":"Seconds measure time."}]}. Multiple: mode multiple, answer array of unique 1-based indices. Numeric: mode numeric, finite answer and explicit nonnegative tolerance; omit options. Optional hint, title, progress. Literal educational text; no code or links.',
 inline='Inline icons: [[icon:heart]]; custom images only with host-approved IDs [[image:ID|alt]]. Use source-order text; no external URLs or fabricated asset IDs.',
}
local rules={
 {"medical",{"medical simulation","vital signs","ecg","anatomy","anatomy explorer","respiration waveform","synthetic vitals","กายวิภาค","สัญญาณชีพ"}},
 {"physics",{"physics simulation","physics","mechanics","pendulum","oscillator","oscillation","refraction","buoyancy","circuit","friction","sinusoidal wave","projectile","ฟิสิกส์","ลูกตุ้ม"}},
 {"quiz",{"quiz","knowledge check","exercise","practice question","interactive lesson","แบบฝึกหัด","แบบทดสอบ"}},
 {"table",{"table","ตาราง"}},
 {"chart",{"chart","graph","plot","กราฟ","แผนภูมิ"}},
 {"controls",{"interactive","ui","dashboard","slider","toggle","แผง","โต้ตอบ"}},
 {"math",{"math","latex","equation","สมการ","คณิต","matrix","fraction"}},
 {"illustration",{"illustration","image by layout","diagram","ภาพประกอบ"}},
 {"scene",{"3d","viewport","model 3d","สามมิติ"}},
 {"inline",{"icon","inline image","ไอคอน"}},
}
function Prompt.select(target,budget,structured)
    local lower=target:lower()
    local sections={}
    for _,r in ipairs(rules) do
        for _,term in ipairs(r[2]) do
            local match
            if term:match("^[%w ]+$") then match=lower:find("%f[%w]"..term.."%f[%W]")
            else match=lower:find(term,1,true) end
            if match then table.insert(sections,r[1]); break end
        end
    end
    if #sections==0 then return "" end
    local result=""
    local base=structured and Structured.INSTRUCTION.." Renderer schema version 1; unique ids; only bounded declarative nodes, no code or unapproved assets. <=64 nodes, depth <=8. Invalid nodes become local fallback." or Prompt.BASE
    if #base+1>budget then return "" end
    for _,name in ipairs(sections) do
        local candidate=(result=="" and base or result).."\n"..Prompt.sections[name]
        if #candidate+1<=budget then result=candidate end
    end
    return result,result~="" and structured==true
end
function Prompt.byteCounts()
    local counts={base=#Prompt.BASE,total=#Prompt.BASE}
    for k,v in pairs(Prompt.sections) do counts[k]=#v; counts.total+=#v+1 end
    return counts
end
return Prompt
