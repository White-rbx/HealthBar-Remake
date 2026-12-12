local Schema=require("../src/IntelligentUI/Schema")
local Edu=require("../src/IntelligentUI/EducationSchema")
local P=require("../src/IntelligentUI/EducationPhysics")
local M=require("../src/IntelligentUI/EducationMedical")
local G=require("../src/IntelligentUI/EducationGeometry")
local Controller=require("../src/IntelligentUI/SimulationController")
local Instructor=require("../src/IntelligentUI/Instructor")
local Prompt=require("../src/IntelligentUI/RendererPrompt")
local Context=require("../src/Chat/Context")
local Pref=require("../src/Personalization/Preferences")
local Visual=require("../src/IntelligentUI/VisualData")
local Json=require("../src/Core/Json")
local R=require("../src/IntelligentUI/NativeRenderer")
local Cleanup=require("../src/Core/Cleanup")
local Arcsen=require("../src/Core/Arcsen")
local Persistence=require("../src/Core/Persistence")
local State=require("../src/Core/State")
local Mock=require("./MockNative")
local Fixture=require("../src/QA/FixtureProvider")
local pass,fail=0,0
local peakOwned,peakComponent,peakJobs,peakSamples,steadyAlloc,peakRenderer,peakScheduled=0,0,0,0,0,0,0
local function check(name,fn)
    local ok,err=pcall(fn)
    if ok then pass+=1; print("PASS | "..name) else fail+=1; print("FAIL | "..name.." | "..tostring(err)) end
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function near(a,b,tol) assert(math.abs(a-b)<=(tol or 1e-7),tostring(a).." ~= "..tostring(b)) end
local function descriptor(nodes)
    local raw={version=1,nodes=Json.array(nodes)}
    return assert(Schema.decode(assert(Json.encode(raw))))
end
local function physics(id,scenario,params,duration)
    return {id=id,kind="physics-simulation",scenario=scenario,parameters=params,duration=duration}
end
local function medical(id,scenario) return {id=id,kind="medical-simulation",scenario=scenario or "sample-a"} end
local function anatomy(id,topic) return {id=id,kind="anatomy",topic=topic} end
local function q(id,mode)
    local n={id=id,kind="knowledge-check",mode=mode,question="Which answer?",explanation="A classroom explanation.",hint="A hint.",progress=true}
    if mode=="numeric" then n.answer=2.5; n.tolerance=.01
    else n.options=Json.array({"One","Two","Three"}); n.answer=mode=="single" and 2 or Json.array({1,3}) end
    return n
end
local function message(nodes)
    local raw=assert(Json.encode({version=1,nodes=Json.array(nodes)}))
    return "Learning fixture, not live AI output.\n```arcsen-ui\n"..raw.."\n```\nEnd of lesson."
end
local function get(root,name)
    if root.Name==name then return root end
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
local function fire(root,name)
    local b=assert(get(root,name),name); b.Activated:Fire(); return b
end
local function node(root,id) return assert(get(root,"Node_"..id),id) end
local function mount(nodes,opts)
    local m=Mock.new(); local r=R.new(m.env); local scope=Cleanup.new()
    local d=descriptor(nodes)
    local localState={values=table.clone(d.initial),open={},cameras={},animations={}}
    local root,ctx=r:descriptor(scope,m.parent,d,localState,opts and opts.width or 340,opts)
    return m,r,scope,root,ctx,d
end
local function metrics(m,r)
    peakOwned=math.max(peakOwned,r.educationPeakOwned); peakComponent=math.max(peakComponent,r.educationPeakComponent)
    peakJobs=math.max(peakJobs,r.educationPeakJobs); peakSamples=math.max(peakSamples,r.educationPeakWaveSamples)
    peakRenderer=math.max(peakRenderer,r.peak); peakScheduled=math.max(peakScheduled,m:peakTimerCount())
    assert(r.peak<=R.MAX_INSTANCES)
end
local function clean(m,r,scope)
    metrics(m,r); scope:destroy(); m:drain(); eq(r.live,0); eq(r.educationLive,0); eq(r.educationActive,0)
    eq(r.animations,0); eq(m:count(),0); eq(m:instanceCount(),1); eq(m:timerCount(),0); eq(next(r.educationControllers),nil)
end
local function boot(options)
    local m=Mock.new(); local a,e=Arcsen._new(m.env,m.parent,options or {}); assert(a,e); assert(a:open()); return a,m
end
local function finish(a,m)
    local r=a.view.renderer; metrics(m,r); a:destroy(); m:drain()
    eq(r.live,0); eq(r.educationLive,0); eq(r.educationActive,0); eq(r.animations,0); eq(m:timerCount(),0); eq(m:count(),0); eq(m:instanceCount(),1)
end
check("all six personality values exact order; validated learning preferences and M5 defaults",function()
    eq(table.concat(Instructor.PERSONALITIES,","),"Default,Friendly,Professional,Technical,Creative,Instructor")
    local s=State.new(); eq(s.settings.Personality,"Default"); eq(s.settings.LearningLevel,"Automatic")
    for _,v in ipairs(Instructor.PERSONALITIES) do assert(s:setSetting("Personality",v)); eq(s.settings.Personality,v) end
    assert(not s:setSetting("Personality","Other")); assert(not s:setSetting("LearningLevel",3)); assert(not s:setSetting("PhysicsSimulationSpeed",0))
    eq(s.settings.MascotEnabled,false); eq(s.settings.PetAnimation,true)
end)
check("native nested settings registration, cycling, search and persisted educational choices",function()
    local a,m=boot(); local v=a.view; v:toggleSettings()
    for _,name in ipairs({"Personality","LearningLevel","TeachingMode","MedicalWaveformWindow","PhysicsSimulationSpeed"}) do assert(v.settingFields[name]) end
    for _,p in ipairs({"Friendly","Professional","Technical","Creative","Instructor"}) do v.settingFields.Personality.Activated:Fire(); eq(a:getSettings().Personality,p) end
    assert(a:setSetting("LearningLevel","Advanced")); assert(a:setSetting("TeachingMode","Guided Learning"))
    assert(a:setSetting("MedicalWaveformWindow",6)); assert(a:setSetting("PhysicsSimulationSpeed",.5))
    v.settingsSearch.Text="learning preferences"; assert(v.settingsMounted.LearningLevel.shell.Visible)
    local s=assert(Persistence.restore(assert(a:exportState()))); eq(s.settings.Personality,"Instructor"); eq(s.settings.LearningLevel,"Advanced")
    eq(s.settings.TeachingMode,"Guided Learning"); eq(s.settings.MedicalWaveformWindow,6); eq(s.settings.PhysicsSimulationSpeed,.5)
    finish(a,m)
end)
check("previous snapshots missing educational preferences receive safe defaults; invalid known value rejected",function()
    local s=State.new(); local b=assert(Persistence.serialize(s)); local d=assert(Json.decode(b.manifest,131072))
    for _,k in ipairs({"Personality","LearningLevel","TeachingMode","MedicalWaveformWindow","PhysicsSimulationSpeed"}) do d.settings[k]=nil end
    b.manifest=assert(Json.encode(d)); local old=assert(Persistence.restore(b)); eq(old.settings.Personality,"Default"); eq(old.settings.PhysicsSimulationSpeed,1)
    d.settings.Personality="NotValid"; b.manifest=assert(Json.encode(d)); assert(not Persistence.restore(b))
end)
check("Instructor respects current direct request and explicit level/style; no educational schema for unrelated turn",function()
    local s=State.new(); assert(s:setSetting("Personality","Instructor")); assert(s:setSetting("LearningLevel","Beginner")); assert(s:setSetting("TeachingMode","Guided Learning"))
    local c=assert(Context.build({messages={}},"Hello",{contextBytes=4096,maxMessages=8},false,s.settings))
    assert(c.instruction:find("Instructor personality",1,true)); assert(c.instruction:find("accessible definitions",1,true)); assert(c.instruction:find("direct answers when requested",1,true))
    assert(not c.instruction:find("Medical learning only",1,true)); assert(not c.instruction:find("Physics learning only",1,true))
    local normal=assert(Context.build({messages={}},"Hello",{contextBytes=4096,maxMessages=8},false,Pref.defaults))
    assert(not normal.instruction:find("Instructor personality",1,true))
    eq(Prompt.select("Hello",4000),""); eq(Prompt.select("physics simulation",10),"")
end)
check("targeted educational routing and context budget, preserves BF-02 existing conversation",function()
    local medicalPrompt=Prompt.select("synthetic vital signs ECG anatomy",3800)
    local physicsPrompt=Prompt.select("pendulum physics simulation",3800)
    local quizPrompt=Prompt.select("knowledge check",3800)
    assert(medicalPrompt:find("Medical learning only",1,true)); assert(not medicalPrompt:find("Physics learning only",1,true))
    assert(physicsPrompt:find("Physics learning only",1,true)); assert(not physicsPrompt:find("Medical learning only",1,true))
    assert(quizPrompt:find("Knowledge checks:",1,true)); assert(not quizPrompt:find("Medical learning only",1,true))
    local prefs=table.clone(Pref.defaults); prefs.Personality="Instructor"
    local c=assert(Context.build({messages={},eligibleTurnCount=2},"physics simulation",{contextBytes=1200,maxMessages=3},false,prefs))
    eq(c.continuity,"existing"); assert(c.historyMissing); assert(c.estimatedBytes<=1200); eq(c.messages[#c.messages].content,"physics simulation")
    print("METRIC | Routed instruction bytes: medical="..#medicalPrompt..", physics="..#physicsPrompt..", quiz="..#quizPrompt..", instructor="..#Instructor.instruction(prefs,4000))
end)
check("fixture request gets relevant Instructor prompt; retry keeps original preferences and other chat context excluded",function()
    local f=Fixture.new(); local a,m=boot({provider=f.config,settings={Personality="Instructor"}})
    assert(a:newChat()); local one=a.state.activeId
    assert(a:updateDraft("Explain a pendulum physics simulation")); assert(a:submit()); local original=f.calls[1].payload.instruction
    assert(original:find("Instructor personality",1,true)); assert(original:find("Physics learning only",1,true))
    f:failure(1,"TRANSPORT_ERROR"); assert(a:setSetting("Personality","Default")); assert(a:retry(one)); eq(f.calls[2].payload.instruction,original)
    assert(a:newChat()); assert(a:updateDraft("Hello")); assert(a:submit())
    assert(not f.calls[3].payload.instruction:find("Instructor personality",1,true)); eq(#f.calls[3].payload.messages,1)
    finish(a,m)
end)
check("validated all supported educational scenario identifiers; malformed siblings recover locally",function()
    local nodes={medical("m"),anatomy("a","heart"),q("q","numeric")}
    for i,id in ipairs(P.order) do table.insert(nodes,physics("p"..i,id)) end
    local d=descriptor(nodes); eq(#d.issues,0); eq(#d.nodes,15)
    local bad=descriptor({{id="bad",kind="physics-simulation",scenario="unknown"},{id="ok",kind="text",text="Still visible"},medical("m","patient")})
    eq(bad.nodes[1].kind,"fallback"); eq(bad.nodes[2].text,"Still visible"); eq(bad.nodes[3].kind,"fallback")
end)
check("reject real medical inputs, unknown fields, non-fictional scenario, unvalidated anatomy assets",function()
    local d=descriptor({
        {id="m",kind="medical-simulation",scenario="sample-a",bpm=100},
        {id="m2",kind="medical-simulation",scenario="sample-a",patient="name"},
        {id="m3",kind="medical-simulation",scenario="sample-b",window=3},
        {id="m4",kind="medical-simulation",scenario="sample-c",duration=121},
        {id="a",kind="anatomy",topic="heart",asset="123"},
        {id="b",kind="medical-simulation",scenario="sample-a",parameters={SpO2=96}},
    })
    for _,n in ipairs(d.nodes) do eq(n.kind,"fallback") end
end)
check("physics descriptor rejects NaN-equivalent ranges, invalid arrays/null, expressions, unsupported bindings and static duration",function()
    local d=descriptor({physics("a","spring",{mass=0}),physics("b","wave",{frequency=-1}),
        physics("c","acceleration",{velocity="2+2"}),physics("d","circuit",{resistance=0}),
        physics("e","acceleration",Json.null),physics("f","optics",{},3),
        {id="g",kind="physics-simulation",scenario="gravity",script="return 1"},
        {id="h",kind="physics-simulation",scenario="gravity",bind="x"},physics("i","friction",{friction=3})})
    for _,n in ipairs(d.nodes) do eq(n.kind,"fallback") end
    assert(not P.params("spring",{mass=math.huge})); assert(not P.params("wave",{frequency=0/0})); assert(not P.evaluate("wave",{},math.huge))
end)
check("constant acceleration analytic x/v, signed values, zero gravity and falling dot",function()
    local r=assert(P.evaluate("acceleration",{velocity=2,acceleration=1},3)); near(r.x,10.5); near(r.v,5)
    r=assert(P.evaluate("acceleration",{velocity=-2,acceleration=-1},2)); near(r.x,-6); near(r.v,-4)
    r=assert(P.evaluate("gravity",{gravity=0},2)); eq(r.x,0); eq(r.v,0)
    r=assert(P.evaluate("gravity",{gravity=9.81},2)); near(r.x,19.62); near(r.v,19.62)
end)
check("friction analytic stop and zero coefficient; equal-mass exchange; non-targeted toss components",function()
    local r=assert(P.evaluate("friction",{velocity=2,friction=0},3)); near(r.x,6); near(r.v,2)
    r=assert(P.evaluate("friction",{velocity=2,friction=.2},6)); near(r.v,0); near(r.x,4/(2*.2*9.81))
    r=assert(P.evaluate("collision",{speed=1},1)); eq(r.v1,1); eq(r.v2,0)
    r=assert(P.evaluate("collision",{speed=1},3)); eq(r.v1,0); eq(r.v2,1); near(r.x2,1.5)
    r=assert(P.evaluate("toss",{horizontal=2,vertical=3,gravity=0},1)); eq(r.x,2); eq(r.y,3)
end)
check("pendulum period and quarter-cycle zero; spring undamped/damped reference solutions",function()
    local p={length=1,angle=10}; local r=assert(P.evaluate("pendulum",p,0)); near(r.period,2*math.pi/math.sqrt(9.81))
    near(P.evaluate("pendulum",p,r.period/4).angle,0)
    local s={mass=1,stiffness=4,amplitude=1,damping=0}; r=assert(P.evaluate("spring",s,math.pi/4)); near(r.x,0); near(r.v,-2); near(r.period,math.pi)
    s.damping=.5; r=assert(P.evaluate("spring",s,0)); near(r.v,-.5); near(r.x,1)
    local t=2; r=assert(P.evaluate("spring",s,t)); near(r.x,math.exp(-1)*math.cos(math.sqrt(4-.25)*t))
end)
check("wave frequency/period/speed, zero f, zero amplitude, long time bounds",function()
    local r=assert(P.evaluate("wave",{frequency=2,wavelength=3,amplitude=1},.125)); near(r.y,-1); near(r.period,.5); eq(r.speed,6)
    r=assert(P.evaluate("wave",{frequency=0,amplitude=0},100000)); eq(r.t,30); eq(r.period,nil); eq(r.speed,0); eq(r.y,0)
end)
check("Snell reflection/refraction and total internal reflection; circuit and buoyancy analytical checks",function()
    local r=assert(P.evaluate("optics",{angle=30,n1=1,n2=1.5},0)); near(r.reflected,30); near(r.refracted,math.deg(math.asin(1/3)))
    r=assert(P.evaluate("optics",{angle=60,n1=2,n2=1},0)); assert(r.total); eq(r.refracted,nil)
    r=assert(P.evaluate("circuit",{voltage=2,resistance=20},0)); near(r.current,.1)
    r=assert(P.evaluate("circuit",{voltage=0,resistance=20},0)); eq(r.current,0)
    r=assert(P.evaluate("buoyancy",{density=1000,volume=.004,fraction=.5},0)); near(r.displaced,.002); near(r.force,19.62)
    eq(P.evaluate("buoyancy",{fraction=0},0).force,0)
end)
check("all physics geometry plans bounded, finite and normalized at default and extreme parameter values",function()
    for _,id in ipairs(P.order) do
        local model=P.scenarios[id]; local sets={assert(P.params(id,{})),{},{}}
        for k,p in pairs(model.params) do sets[2][k]=p.min; sets[3][k]=p.max end
        for _,p in ipairs(sets) do
            for _,t in ipairs({0,(model.duration or 0)*.5,model.duration or 0}) do
                local g=G.physics(id,p,t); assert(#g.lines<=G.MAX_LINES and #g.dots<=G.MAX_DOTS); assert(#g.readout>0 and #g.legend>0)
                for _,x in ipairs(g.lines) do for _,k in ipairs({"x","y","x2","y2"}) do assert(P.finite(x[k]) and x[k]>=0 and x[k]<=1) end end
                for _,x in ipairs(g.dots) do assert(P.finite(x.x) and P.finite(x.y) and x.x>=0 and x.x<=1 and x.y>=0 and x.y<=1) end
            end
        end
    end
end)
check("synthetic fields and all schematic waveform samples bounded, periodic and invalid time rejected",function()
    for _,id in ipairs(M.order) do
        local p=M.readings(id); assert(p.bpm and p.systolic and p.diastolic and p.spo2 and p.respiration and p.temperature)
        for _,kind in ipairs({"ecg","respiration","pulse"}) do
            local s=M.samples(id,kind,30,4); eq(#s,M.SAMPLES)
            for _,point in ipairs(s) do assert(P.finite(point.y) and point.y>=0 and point.y<=1) end
        end
        near(M.wave(id,"ecg",.1),M.wave(id,"ecg",.1+60/p.bpm))
        near(M.wave(id,"respiration",.2),M.wave(id,"respiration",.2+60/p.respiration))
    end
    eq(M.readings("real-patient"),nil); eq(M.samples("sample-a","ecg",math.huge,4),nil)
    eq(M.samples("sample-a","ecg",2,7),nil); eq(M.wave("sample-a","pulse",1e308),nil)
end)
check("controller elapsed-time clamping, speed, step, reset, cap and no catch-up backlog",function()
    local m=Mock.new(); local jobs=0; local last
    local c=Controller.new(m.env,3,function(t) last=t end,function() jobs+=1; return true end,function() jobs-=1 end)
    assert(c:play()); eq(jobs,1); eq(m:timerCount(),1)
    m:advance(.11); near(c.t,.11); m:advance(10); near(c.t,.36); eq(m:timerCount(),1)
    assert(c:setSpeed(2)); m:advance(.1); near(c.t,.56)
    c:pause(); eq(jobs,0); m:advance(10); near(last,.56)
    assert(c:step()); near(c.t,.56+2/12); assert(c:reset()); eq(c.t,0)
    assert(c:play()); for _=1,20 do m:advance(.25) end; near(c.t,3); eq(jobs,0); eq(m:timerCount(),0)
    c:destroy()
end)
check("scheduler unavailable or throws safely, static model and denied resource budget",function()
    local active=0
    local c=Controller.new({now=function() return 0 end,after=function() error("fixture unavailable") end},1,function() end,function() active+=1;return true end,function() active-=1 end)
    assert(not c:play()); eq(active,0); c:destroy()
    c=Controller.new({after=function() end},0,function() end,function() error("must not start") end,function() end)
    assert(not c:play()); assert(not c:step()); c:destroy()
    c=Controller.new({after=function() end},1,function() end,function() return false end,function() error("must not release") end)
    assert(not c:play()); c:destroy()
end)
check("knowledge schema all modes and explicit tolerances; reject invalid/duplicate/executable fields",function()
    local d=descriptor({q("s","single"),q("m","multiple"),q("n","numeric")})
    eq(#d.issues,0)
    assert(Edu.answer(d.nodes[1],2)); eq(Edu.answer(d.nodes[1],1),false); eq(Edu.answer(d.nodes[1],nil),nil)
    assert(Edu.answer(d.nodes[2],{3,1})); eq(Edu.answer(d.nodes[2],{1}),false); eq(Edu.answer(d.nodes[2],{1,1}),nil)
    assert(Edu.answer(d.nodes[3],"2.509")); eq(Edu.answer(d.nodes[3],"2.52"),false); eq(Edu.answer(d.nodes[3],"2+0.5"),nil)
    local a=q("a","multiple"); a.answer=Json.array({1,1})
    local b=q("b","numeric"); b.tolerance=-1
    local c=q("c","single"); c.question="https://bad.test"
    local e=q("d","single"); e.callback="return 1"
    for _,n in ipairs(descriptor({a,b,c,e}).nodes) do eq(n.kind,"fallback") end
end)
check("native single choice hint, answer, try again, explanation without forced attempts and reset",function()
    local m,r,s,root=mount({q("q","single")}); local n=node(root,"q")
    eq(get(n,"AnswerExplanation").Visible,false); fire(n,"ShowExplanation"); eq(get(n,"AnswerExplanation").Visible,true)
    fire(n,"ShowHint"); assert(get(n,"KnowledgeHint").Visible)
    fire(n,"Choice_1"); fire(n,"CheckAnswer"); assert(get(n,"AnswerFeedback").Text:find("Not quite"))
    fire(n,"TryAgain"); fire(n,"Choice_2"); fire(n,"CheckAnswer"); eq(get(n,"AnswerFeedback").Text,"Correct.")
    assert(get(n,"AnswerProgress").Text:find("Attempts: 2")); fire(n,"KnowledgeReset"); assert(get(n,"AnswerProgress").Text:find("Attempts: 0"))
    clean(m,r,s)
end)
check("native multiple and numeric question selections remain independent",function()
    local m,r,s,root=mount({q("m","multiple"),q("n","numeric")}); local a,b=node(root,"m"),node(root,"n")
    fire(a,"Choice_1"); fire(a,"Choice_3"); fire(a,"CheckAnswer"); eq(get(a,"AnswerFeedback").Text,"Correct.")
    get(b,"NumericAnswer").Text="2.505"; fire(b,"CheckAnswer"); eq(get(b,"AnswerFeedback").Text,"Correct.")
    fire(a,"KnowledgeReset"); eq(get(b,"AnswerFeedback").Text,"Correct.")
    clean(m,r,s)
end)
check("medical disclaimer remains before and after open; fixed synthetic fields/units and scenario/window controls",function()
    local m,r,s,root=mount({medical("m")},{noLazy=true,width=280}); local n=node(root,"m")
    eq(get(n,"EducationalDisclaimer").Text,M.NOTICE); eq(get(n,"Wave_ecg"),nil); eq(m:timerCount(),0)
    fire(n,"LazyToggle"); eq(get(n,"EducationalDisclaimer").Text,M.NOTICE); eq(m:timerCount(),0)
    local readings=get(n,"SyntheticReadings")
    for _,word in ipairs({"synthetic","BPM","mmHg","SpO₂","breaths/min","°C"}) do assert(readings.Text:find(word,1,true)) end
    eq(get(n,"ParameterInput_bpm"),nil); fire(n,"SyntheticScenario"); assert(readings.Text:find("sample B",1,true))
    fire(n,"WaveWindow"); assert(get(n,"WaveTime").Text:find("6 seconds",1,true))
    fire(n,"RestoreSyntheticScenario"); assert(readings.Text:find("sample A",1,true))
    fire(n,"Choice_2"); fire(n,"CheckAnswer"); eq(get(n,"AnswerFeedback").Text,"Correct.")
    fire(n,"LazyToggle"); eq(get(n,"Wave_ecg"),nil); eq(get(n,"EducationalDisclaimer").Text,M.NOTICE); eq(r.educationLive,0)
    clean(m,r,s)
end)
check("medical rolling wave coordinates update same native lines; 120 total bounded samples; no per-frame allocation",function()
    local m,r,s,root=mount({medical("m")});local n=node(root,"m");fire(n,"LazyToggle")
    local wave=get(n,"Wave_ecg"); local line=get(wave,"EduLine_2"); local initial=line.Position.Y.Offset
    fire(n,"SimPlay"); local before=m:createdCount(); for _=1,60 do m:advance(.0835) end
    eq(get(wave,"EduLine_2"),line); assert(line.Position.Y.Offset~=initial); eq(m:createdCount(),before)
    steadyAlloc+=m:createdCount()-before; eq(r.educationPeakWaveSamples,120); eq(r.educationActive,1)
    fire(n,"SimPlay"); eq(r.educationActive,0); eq(m:timerCount(),0)
    fire(n,"SimReset"); assert(get(n,"SimulationTime").Text:find("0 s",1,true)); clean(m,r,s)
end)
check("all five anatomy topics selectable in schematic 2D and owned 3D, highlight, labels, layers and reset",function()
    for i,topic in ipairs(M.topicOrder) do
        local m,r,s,root=mount({anatomy("a",topic)},{width=250}); local n=node(root,"a")
        eq(get(n,"Anatomy2D"),nil); fire(n,"LazyToggle"); local structure=M.topics[topic].structures[2]
        fire(n,"Select_"..structure.id); assert(get(n,"StructureExplanation").Text:find(structure.label,1,true))
        eq(get(n,"Anatomy_"..structure.id).BackgroundColor3.R,255)
        fire(n,"AnatomyLabels"); eq(get(n,"AnatomyLabel_"..structure.id).Visible,false)
        fire(n,"AnatomyLayer")
        for _,item in ipairs(M.topics[topic].structures) do if item.layer=="pathways" then eq(get(n,"Anatomy_"..item.id).Visible,false) end end
        fire(n,"Anatomy3D"); local world=assert(get(n,"OwnedWorld")); eq(world.ClassName,"WorldModel")
        for _,item in ipairs(M.topics[topic].structures) do
            local part=assert(world:FindFirstChild("Part_"..item.id)); eq(part.CanCollide,false); eq(part.Anchored,true)
            if item.layer=="pathways" then eq(part.Transparency,1) end
        end
        eq(get(n,"Anatomy3DLabels").Visible,false); fire(n,"AnatomyLabels"); eq(get(n,"Anatomy3DLabels").Visible,true)
        fire(n,"AnatomyLayer"); eq(world:FindFirstChild("Part_"..structure.id).Color.R,255)
        fire(n,"AnatomyReset"); eq(get(n,"OwnedWorld"),nil); assert(get(n,"Anatomy2D").Visible)
        fire(n,"LazyToggle"); eq(r.educationLive,0); clean(m,r,s)
    end
end)
check("mandatory lazy physics even with noLazy; validated parameters and play/step/speed/reset",function()
    local m,r,s,root=mount({physics("p","acceleration",{velocity=2,acceleration=1})},{noLazy=true})
    local n=node(root,"p"); eq(get(n,"PhysicsCanvas"),nil); r:setNoLazy(true); eq(get(n,"PhysicsCanvas"),nil)
    fire(n,"LazyToggle"); eq(m:timerCount(),0); local input=get(n,"ParameterInput_velocity")
    input.Text="nan"; fire(n,"ParamApply_velocity"); eq(input.Text,"2")
    input.Text="100"; fire(n,"ParamApply_velocity"); eq(input.Text,"2")
    input.Text="-1"; fire(n,"ParamApply_velocity"); eq(input.Text,"-1")
    fire(n,"SimPlay"); m:advance(.25); fire(n,"SimPlay"); eq(m:timerCount(),0); assert(get(n,"SimulationTime").Text:find("0.25 s",1,true))
    fire(n,"SimSpeed"); assert(get(n,"SimSpeed").Text:find("2×",1,true)); fire(n,"SimStep"); assert(get(n,"SimulationTime").Text:find("0.417",1,true))
    fire(n,"SimResetParameters"); eq(input.Text,"2"); assert(get(n,"SimulationTime").Text:find("0 s",1,true))
    fire(n,"LazyToggle"); eq(r.educationLive,0); clean(m,r,s)
end)
check("physics all scenarios native mount, steady-state geometry reuse and static never starts jobs",function()
    for _,id in ipairs(P.order) do
        local m,r,s,root=mount({physics("p",id)});local n=node(root,"p");fire(n,"LazyToggle")
        assert(get(n,"ModelEquation") and get(n,"PhysicsReadout") and get(n,"PhysicsCanvas"))
        local line=get(n,"EduLine_1"); local before=m:createdCount()
        if P.scenarios[id].static then eq(get(n,"SimPlay"),nil); eq(m:timerCount(),0)
        else
            fire(n,"SimPlay"); for _=1,20 do m:advance(.09) end
            eq(get(n,"EduLine_1"),line); eq(m:createdCount(),before); steadyAlloc+=m:createdCount()-before
        end
        clean(m,r,s)
    end
end)
check("renderer-wide shared two-job budget across medical and physics; pause/close frees slot, cleanup",function()
    local m,r,s,root=mount({medical("m"),physics("a","pendulum"),physics("b","spring")})
    for _,id in ipairs({"m","a","b"}) do fire(node(root,id),"LazyToggle") end
    fire(node(root,"m"),"SimPlay"); fire(node(root,"a"),"SimPlay"); fire(node(root,"b"),"SimPlay")
    eq(r.educationActive,2); eq(r.animations,2); eq(m:timerCount(),2)
    assert(get(node(root,"b"),"SimulationFeedback").Text:find("budget",1,true))
    fire(node(root,"m"),"LazyToggle"); eq(r.educationActive,1); fire(node(root,"b"),"SimPlay"); eq(r.educationActive,2)
    r:setEducationalVisible(false); eq(r.educationActive,0); eq(m:timerCount(),0); r:setEducationalVisible(true); eq(m:timerCount(),0)
    clean(m,r,s)
end)
check("renderer scene animation budget shared with simulation and does not exceed global instance cap",function()
    local scene={id="s",kind="scene",title="Fixture cube",camera={target=Json.array({0,0,0}),radius=8},objects=Json.array({{id="cube",shape="block",position=Json.array({0,0,0}),size=Json.array({1,1,1}),rotation=Json.array({0,0,0})}}),animation={object="cube",axis="y",degreesPerSecond=45,seconds=5}}
    local m,r,s,root=mount({scene,physics("a","wave"),physics("b","spring")})
    fire(node(root,"s"),"LazyToggle"); eq(r.animations,1); fire(node(root,"a"),"LazyToggle"); fire(node(root,"a"),"SimPlay")
    fire(node(root,"b"),"LazyToggle"); fire(node(root,"b"),"SimPlay"); eq(r.animations,2); eq(r.educationActive,1)
    fire(node(root,"s"),"LazyToggle"); fire(node(root,"b"),"SimPlay"); eq(r.animations,2); clean(m,r,s)
end)
check("targeted malformed-component recovery and surrounding assistant prose preserved",function()
    local text=message({medical("bad","wrong"),{id="ok",kind="text",text="Safe sibling"},physics("p","wave")})
    local v=assert(Visual.parse(text)); eq(v.segments[1].kind,"text"); eq(v.segments[2].descriptor.nodes[1].kind,"fallback"); eq(v.segments[2].descriptor.nodes[2].text,"Safe sibling")
    eq(v.segments[3].kind,"text"); local m=Mock.new(); local r=R.new(m.env);local s=Cleanup.new()
    local root=r:message(s,m.parent,{role="assistant",text=text,visuals=v},300,"Left")
    assert(get(root,"Fallback")); assert(get(root,"Node_p")); clean(m,r,s)
end)
check("educational state isolated by ChatID and component; rerender/reopen resets parameters and does not auto-run",function()
    local a,m=boot({settings={PetEnabled=true,MascotEnabled=true}}); assert(a:newChat()); local one=a.state.activeId
    assert(a:appendLocalMessage(one,"assistant",message({physics("p","acceleration"),physics("p2","acceleration")})))
    local v=a.view; local n=node(v.current,"p"); fire(n,"LazyToggle"); get(n,"ParameterInput_velocity").Text="3"; fire(n,"ParamApply_velocity"); fire(n,"SimPlay")
    local epoch=v.renderEpoch; local line=get(n,"EduLine_1"); m:advance(.2); eq(v.renderEpoch,epoch); eq(get(n,"EduLine_1"),line)
    local n2=node(v.current,"p2"); fire(n2,"LazyToggle"); eq(get(n2,"ParameterInput_velocity").Text,"1")
    assert(a:newChat()); local two=a.state.activeId; eq(v.renderer.educationActive,0)
    assert(a:appendLocalMessage(two,"assistant",message({physics("p","acceleration")}))); n=node(v.current,"p"); eq(get(n,"PhysicsCanvas"),nil)
    fire(n,"LazyToggle"); eq(get(n,"ParameterInput_velocity").Text,"1")
    assert(a:selectChat(one)); n=node(v.current,"p"); eq(get(n,"PhysicsCanvas"),nil); fire(n,"LazyToggle"); eq(get(n,"ParameterInput_velocity").Text,"1"); eq(v.renderer.educationActive,0)
    finish(a,m)
end)
check("settings hide pauses simulations; close and repeated reopen, chat deletion release geometry/handlers",function()
    local a,m=boot(); assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant",message({medical("m")}))); local v=a.view
    for _=1,5 do
        local n=node(v.current,"m"); fire(n,"LazyToggle"); fire(n,"SimPlay"); eq(v.renderer.educationActive,1)
        v:toggleSettings(); eq(v.renderer.educationActive,0); v:toggleSettings(); eq(v.renderer.educationActive,0)
        assert(a:close()); eq(v.renderer.educationLive,0); assert(a:open()); eq(get(node(v.current,"m"),"Wave_ecg"),nil)
    end
    local n=node(v.current,"m"); fire(n,"LazyToggle"); fire(n,"SimPlay")
    assert(a:confirmRemoval(assert(a:previewRemoval(id,"delete")).token)); eq(v.renderer.educationLive,0); eq(v.renderer.educationActive,0)
    finish(a,m)
end)
check("persistence preserves exact original education descriptor and previous settings, not runtime simulation state",function()
    local a,m=boot({settings={Personality="Instructor",MascotVariant="Custom"}}); assert(a:newChat()); local id=a.state.activeId
    local text=message({physics("p","spring",{mass=1}),medical("m"),anatomy("a","lungs"),q("q","numeric")})
    assert(a:appendLocalMessage(id,"assistant",text)); local n=node(a.view.current,"p"); fire(n,"LazyToggle"); get(n,"ParameterInput_mass").Text="2"; fire(n,"ParamApply_mass"); fire(n,"SimPlay"); m:advance(.3)
    local saved=assert(a:exportState()); local restored=assert(Persistence.restore(saved)); local record=restored.chats[id].messages[1]
    eq(record.text,text); eq(record.visuals.segments[2].descriptor.nodes[1].parameters.mass,1); eq(record.visuals.segments[2].localState.open.p,nil)
    eq(restored.settings.Personality,"Instructor"); eq(restored.settings.MascotVariant,"Custom")
    finish(a,m)
end)
check("renderer budget rejection on partial educational mount disposes resources and surrounding text remains",function()
    local m=Mock.new(); local r=R.new(m.env); r.MAX_INSTANCES=45
    local s=Cleanup.new(); local d=descriptor({medical("m"),{id="t",kind="text",text="Outside component"}})
    local root=r:descriptor(s,m.parent,d,{values={},open={},cameras={},animations={}},300)
    fire(node(root,"m"),"LazyToggle"); eq(get(node(root,"m"),"Wave_ecg"),nil); assert(get(node(root,"t"),"Text")); eq(r.educationActive,0)
    clean(m,r,s)
end)
check("conditional local visibility destroys running educational scope and reopens paused",function()
    local m=Mock.new(); local r=R.new(m.env); local s=Cleanup.new()
    local raw={version=1,state={show=true},nodes=Json.array({
        {id="toggle",kind="toggle",label="Show",bind="show"},
        {id="p",kind="physics-simulation",scenario="pendulum",visibleWhen={key="show",equals=true}}
    })}
    local d=assert(Schema.decode(assert(Json.encode(raw))))
    local root,ctx=r:descriptor(s,m.parent,d,{values=table.clone(d.initial),open={},cameras={},animations={}},300)
    local n=node(root,"p"); fire(n,"LazyToggle"); fire(n,"SimPlay"); eq(r.educationActive,1)
    assert(ctx:set("show",false)); eq(r.educationActive,0); eq(r.educationLive,0); eq(get(n,"PhysicsCanvas"),nil)
    assert(ctx:set("show",true)); eq(get(n,"PhysicsCanvas"),nil); eq(m:timerCount(),0)
    clean(m,r,s)
end)
check("user-configured defaults reach renderer and explicit descriptor window takes priority",function()
    local a,m=boot({settings={MedicalWaveformWindow=6,PhysicsSimulationSpeed=.5}}); assert(a:newChat())
    local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant",message({medical("m"),{id="m2",kind="medical-simulation",scenario="sample-a",window=2},physics("p","wave")})))
    for _,i in ipairs({"m","m2","p"}) do fire(node(a.view.current,i),"LazyToggle") end
    assert(get(node(a.view.current,"m"),"WaveWindow").Text:find("6 s",1,true)); assert(get(node(a.view.current,"m2"),"WaveWindow").Text:find("2 s",1,true))
    eq(get(node(a.view.current,"p"),"SimSpeed").Text,"Speed: 0.5×"); finish(a,m)
end)
check("M5 Pet instance and chat layout retained during concurrent educational animation; Mascot restored on new chat",function()
    local a,m=boot({settings={MascotEnabled=true,PetEnabled=true}}); local c=a.view.characters
    local mascot=c.mascot; assert(mascot and mascot.visible)
    assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant",message({physics("p","wave")})))
    local pet=c.pet; assert(pet and pet.visible); local image=pet.image
    local n=node(a.view.current,"p"); fire(n,"LazyToggle"); fire(n,"SimPlay"); local epoch=a.view.renderEpoch
    local before=m:createdCount(); for _=1,20 do m:advance(.09) end
    eq(pet.image,image); eq(a.view.renderEpoch,epoch); eq(m:createdCount(),before)
    eq(a.view.renderer.educationActive,1); assert(a:newChat()); eq(a.view.renderer.educationActive,0); eq(c.mascot,mascot); assert(mascot.visible)
    finish(a,m)
end)
check("demonstration lessons validate and native-mount every declared learning node",function()
    local examples=require("./EducationalExamples")
    for _,raw in ipairs(examples) do
        local d=assert(Schema.decode(raw)); eq(#d.issues,0); local m=Mock.new(); local r=R.new(m.env); local s=Cleanup.new()
        local root=r:descriptor(s,m.parent,d,{values={},open={},cameras={},animations={}},300,{noLazy=true})
        for _,n in ipairs(d.nodes) do
            local shell=node(root,n.id)
            if Edu.lazy[n.kind] then fire(shell,"LazyToggle"); assert(get(shell,"LazyContent")) else assert(get(shell,"Question")) end
        end
        eq(r.failures,0); eq(r.educationActive,0); clean(m,r,s)
    end
end)
check("maximum-duration rolling simulation stops at 120 s, retains fixed geometry and no backlog",function()
    local m,r,s,root=mount({{id="m",kind="medical-simulation",scenario="sample-c",window=6,duration=120}})
    local n=node(root,"m"); fire(n,"LazyToggle"); fire(n,"SimPlay"); local before=m:createdCount()
    for _=1,500 do m:advance(.75) end
    eq(r.educationActive,0); eq(m:timerCount(),0); assert(get(n,"SimulationTime").Text:find("120 s / 120 s",1,true))
    eq(m:createdCount(),before); eq(r.educationPeakWaveSamples,120); steadyAlloc+=m:createdCount()-before
    clean(m,r,s)
end)
check("all six personality route choices are bounded and explicit, no style changes context ownership",function()
    for _,style in ipairs(Instructor.PERSONALITIES) do
        local settings=table.clone(Pref.defaults); settings.Personality=style
        local ctx=assert(Context.build({messages={{role="user",text="Previous turn"}}},"Continue",{contextBytes=4096,maxMessages=4},false,settings))
        eq(ctx.continuity,"existing"); eq(#ctx.messages,2); eq(ctx.messages[1].content,"Previous turn")
        local text=Instructor.instruction(settings,4096); eq(text=="",style=="Default")
        if text~="" then assert(ctx.instruction:find(text,1,true)) end
        eq(Instructor.instruction(settings,0),"")
    end
end)
print("METRIC | Peak aggregate simulation/education-owned Instances = "..peakOwned)
print("METRIC | Peak single educational component mount Instances = "..peakComponent)
print("METRIC | Steady-state simulation Instance allocations = "..steadyAlloc)
print("METRIC | Maximum waveform samples across three traces = "..peakSamples)
print("METRIC | Peak educational active jobs = "..peakJobs.."; peak all simulated scheduled jobs = "..peakScheduled)
print("METRIC | Peak renderer-owned Instances across M6 fixtures = "..peakRenderer.." / "..R.MAX_INSTANCES)
print("M6 RESULT: "..pass.." PASS / "..fail.." FAIL")
assert(fail==0,"Milestone 6 failures")
