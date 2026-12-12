-- Educational nodes mount only through NativeRenderer scopes and budgeted factory.
local Physics=if script then require(script.Parent.EducationPhysics) else require("./EducationPhysics")
local Medical=if script then require(script.Parent.EducationMedical) else require("./EducationMedical")
local Edu=if script then require(script.Parent.EducationSchema) else require("./EducationSchema")
local Plan=if script then require(script.Parent.EducationGeometry) else require("./EducationGeometry")
local Controller=if script then require(script.Parent.SimulationController) else require("./SimulationController")
local Geometry=if script then require(script.Parent.CanvasGeometry) else require("./CanvasGeometry")
local Charts=if script then require(script.Parent.Charts) else require("./Charts")
local Scene=if script then require(script.Parent.Parent.Native3D.NativeScene) else require("../Native3D/NativeScene")
local V={}
local function account(R,scope,count)
    R.educationLive+=count
    R.educationPeakOwned=math.max(R.educationPeakOwned,R.educationLive)
    R.educationPeakComponent=math.max(R.educationPeakComponent,count)
    scope:add(function() R.educationLive-=count end)
end
V.PHYSICS_NOTICE="FOR LEARNING ONLY — Idealized classroom model. Not a real-world design or safety calculation."
local function txt(R,scope,parent,name,value,size) return R:label(scope,parent,name,value,size or 14) end
local function row(R,scope,parent,name) return R:stack(scope,parent,name,true,4) end
local function field(R,scope,parent,name,value)
    local U,E=R.env.UDim2,R.env.Enum
    return R:make(scope,"TextBox",name,parent,{Text=tostring(value),Size=U.new(1,0,0,38),TextSize=16,Font=E.Font.SourceSans,
        RichText=false,TextWrapped=true,ClearTextOnFocus=false,TextColor3=R:color("#FFFFFF"),
        BackgroundColor3=R:color("#244967"),BorderSizePixel=0})
end
local function canvas(R,scope,parent,name,width,height)
    local w=math.max(48,math.floor(width-4))
    local c=R:frame(scope,parent,name,R.env.UDim2.fromOffset(w,height),nil,R:color("#162333"),0)
    c.ClipsDescendants=true
    return c,w,height
end
local function pool(R,scope,parent,w,h,lines,dots)
    local L,D={},{}
    for i=1,lines do
        local o=R:rect(scope,parent,"EduLine_"..i,0,0,1,2,R:color("#6BC5FF")); o.Visible=false; L[i]=o
    end
    for i=1,dots do
        local o=R:rect(scope,parent,"EduDot_"..i,0,0,10,10,R:color("#FFCF73")); R:corner(scope,o,0,true); o.Visible=false; D[i]=o
    end
    local U=R.env.UDim2
    local function update(plan)
        assert(#plan.lines<=#L and #plan.dots<=#D)
        for i,o in ipairs(L) do
            local p=plan.lines[i]
            o.Visible=p~=nil
            if p then
                local x,y,length,angle=Geometry.line(p.x,p.y,p.x2,p.y2,w,h)
                o.Position=U.fromOffset(x-length/2,y-1); o.Size=U.fromOffset(math.max(.1,length),2); o.Rotation=angle
                o.BackgroundColor3=R:color(p.color or "#6BC5FF")
            end
        end
        for i,o in ipairs(D) do
            local p=plan.dots[i]; o.Visible=p~=nil
            if p then o.Position=U.fromOffset(math.clamp(p.x*w-5,0,w-10),math.clamp(p.y*h-5,0,h-10)); o.BackgroundColor3=R:color(p.color) end
        end
    end
    return update
end
local function controls(R,scope,parent,duration,draw,defaultSpeed)
    local status=txt(R,scope,parent,"SimulationTime","",14)
    local feedback=txt(R,scope,parent,"SimulationFeedback","",13)
    local c,play,reset,step,speed
    local function display(t)
        status.Text=duration>0 and ("Simulation time: "..Charts.format(t," s").." / "..Charts.format(duration," s")) or "Static diagram · adjust parameters to explore."
        draw(t)
    end
    local function acquire()
        if R.educationVisible==false or R.animations>=2 then return false end
        R.animations+=1; R.educationActive+=1; R.educationPeakJobs=math.max(R.educationPeakJobs,R.educationActive); return true
    end
    local function release() R.animations-=1; R.educationActive-=1 end
    c=Controller.new(R.env,duration,display,acquire,release,function(running) if play then play.Text=running and "Pause" or "Play" end end)
    c:setSpeed(defaultSpeed or 1)
    if duration>0 then
        local buttons=row(R,scope,parent,"SimulationControls")
        play=R:button(scope,buttons,"SimPlay","Play",function()
            if c.running then c:pause() else local ok,err=c:play(); feedback.Text=ok and "" or err end
        end,1/3)
        step=R:button(scope,buttons,"SimStep","Step",function() c:step(); feedback.Text="" end,1/3)
        reset=R:button(scope,buttons,"SimReset","Reset time",function() c:reset(); feedback.Text="" end,1/3)
        speed=R:button(scope,parent,"SimSpeed","Speed: "..tostring(c.speed).."×",function()
            local i=table.find(Controller.SPEEDS,c.speed) or 2
            c:setSpeed(Controller.SPEEDS[i%#Controller.SPEEDS+1]); speed.Text="Speed: "..tostring(c.speed).."×"
        end)
    end
    R.educationControllers[c]=true
    scope:add(function() c:destroy(); R.educationControllers[c]=nil end)
    return c,feedback
end
local function assessment(R,scope,parent,n)
    txt(R,scope,parent,"KnowledgeTitle",n.title,17); txt(R,scope,parent,"Question",n.question,15)
    local selected={}; local numeric; local buttons={}; local attempts,correct=0,false
    local result=txt(R,scope,parent,"AnswerFeedback","",14)
    local explanation=txt(R,scope,parent,"AnswerExplanation",n.explanation,14); explanation.Visible=false
    local progress=txt(R,scope,parent,"AnswerProgress","Attempts: 0 · Correct: 0/1",13); progress.Visible=n.progress
    local function refresh()
        for i,b in ipairs(buttons) do b.Text=(table.find(selected,i) and "● " or "○ ")..n.options[i] end
        progress.Text="Attempts: "..attempts.." · Correct: "..(correct and "1/1" or "0/1")
    end
    if n.mode=="numeric" then numeric=field(R,scope,parent,"NumericAnswer",""); numeric.PlaceholderText="Enter a decimal number"
    else
        for i,v in ipairs(n.options) do
            buttons[i]=R:button(scope,parent,"Choice_"..i,"○ "..v,function()
                local old=table.find(selected,i)
                if n.mode=="single" then selected={i}
                elseif old then table.remove(selected,old) else table.insert(selected,i) end
                result.Text=""; refresh()
            end)
        end
    end
    R:button(scope,parent,"CheckAnswer","Check Answer",function()
        local value=numeric and numeric.Text or (n.mode=="single" and selected[1] or selected)
        local ok,why=Edu.answer(n,value)
        if ok==nil then result.Text=why; return end
        attempts=math.min(999,attempts+1); correct=ok
        result.Text=ok and "Correct." or "Not quite. Review the explanation or try again."
        explanation.Visible=true; refresh()
    end)
    if n.hint then
        local hint=txt(R,scope,parent,"KnowledgeHint",n.hint,14); hint.Visible=false
        R:button(scope,parent,"ShowHint","Show / hide hint",function() hint.Visible=not hint.Visible end)
    end
    R:button(scope,parent,"ShowExplanation","Show / hide explanation",function() explanation.Visible=not explanation.Visible end)
    local function clear(all)
        selected={}; if numeric then numeric.Text="" end
        result.Text=""; explanation.Visible=false
        if all then attempts=0; correct=false end
        refresh()
    end
    local actions=row(R,scope,parent,"KnowledgeActions")
    R:button(scope,actions,"TryAgain","Try Again",function() clear(false) end,.5)
    R:button(scope,actions,"KnowledgeReset","Reset",function() clear(true) end,.5)
end
function V.physics(R,scope,parent,n,width)
    local model=Physics.scenarios[n.scenario]; local p=table.clone(n.parameters)
    txt(R,scope,parent,"SimulationTitle",n.title,18); txt(R,scope,parent,"ModelAssumptions",model.description,14)
    txt(R,scope,parent,"ModelEquation",model.formula,16)
    local chart,w,h=canvas(R,scope,parent,"PhysicsCanvas",width,190)
    local render=pool(R,scope,chart,w,h,Plan.MAX_LINES,Plan.MAX_DOTS)
    local legend=txt(R,scope,parent,"PhysicsLegend","",13)
    local result=txt(R,scope,parent,"PhysicsReadout","",15)
    local function draw(t)
        local g=Plan.physics(n.scenario,p,t); render(g); legend.Text=g.legend; result.Text=g.readout
    end
    local c,feedback=controls(R,scope,parent,n.duration,draw,R.educationOptions.PhysicsSimulationSpeed)
    local fields={}
    for _,key in ipairs(model.order) do
        local q=model.params[key]
        txt(R,scope,parent,"Parameter_"..key,q.label..(q.unit~="" and " ("..q.unit..")" or "").." · "..Charts.format(q.min).." to "..Charts.format(q.max),13)
        local box=field(R,scope,parent,"ParameterInput_"..key,Charts.format(p[key])); fields[key]=box
        local function apply(value)
            local candidate=table.clone(p); candidate[key]=value
            local valid=Physics.params(n.scenario,candidate)
            if not valid then feedback.Text="Parameter rejected: use a finite number inside the stated range."; box.Text=Charts.format(p[key]); return end
            p=valid; box.Text=Charts.format(p[key]); feedback.Text=""; c:reset()
        end
        local buttons=row(R,scope,parent,"ParameterActions_"..key)
        R:button(scope,buttons,"ParamMinus_"..key,"−",function() apply(math.clamp(p[key]-q.step,q.min,q.max)) end,1/3)
        R:button(scope,buttons,"ParamApply_"..key,"Apply",function()
            local value=Edu.numeric(box.Text)
            if value==nil then feedback.Text="Parameter rejected: enter a finite decimal number."; box.Text=Charts.format(p[key]); return end
            apply(value)
        end,1/3)
        R:button(scope,buttons,"ParamPlus_"..key,"+",function() apply(math.clamp(p[key]+q.step,q.min,q.max)) end,1/3)
    end
    R:button(scope,parent,"SimResetParameters","Restore scenario parameters",function()
        p=table.clone(n.parameters); for k,b in pairs(fields) do b.Text=Charts.format(p[k]) end
        feedback.Text=""; c:reset()
    end)
    assert(c:draw())
end
function V.medical(R,scope,parent,n,width)
    local profile=n.scenario; local window=n.window or R.educationOptions.MedicalWaveformWindow or 4
    txt(R,scope,parent,"MedicalSyntheticTitle","Synthetic vital-sign demonstration",18)
    local readings=txt(R,scope,parent,"SyntheticReadings","",15)
    for _,d in ipairs(Medical.definitions) do txt(R,scope,parent,"VitalDefinition",d,13) end
    txt(R,scope,parent,"WaveNotice","Idealized teaching waveforms in normalized amplitude units; not clinical recordings.",14)
    local plots={}
    for _,spec in ipairs({{"ecg","Schematic ECG","#79D9A2"},{"respiration","Schematic respiration","#6BC5FF"},{"pulse","Schematic pulse","#FFCF73"}}) do
        txt(R,scope,parent,"WaveTitle",spec[2],14)
        local chart,w,h=canvas(R,scope,parent,"Wave_"..spec[1],width,64)
        R:line(scope,chart,"WaveBaseline",.02,.5,.98,.5,w,h,R:color("#43566F"),1)
        plots[#plots+1]={kind=spec[1],color=spec[3],render=pool(R,scope,chart,w,h,Medical.SAMPLES-1,0)}
    end
    local waveTime=txt(R,scope,parent,"WaveTime","",13)
    local function draw(t)
        local p=Medical.readings(profile)
        readings.Text=p.name.." — all values synthetic\nHeart rate: "..p.bpm.." BPM\nBlood pressure: "..p.systolic.."/"..p.diastolic.." mmHg\nSpO₂: "..p.spo2.."%\nRespiratory rate: "..p.respiration.." breaths/min\nTemperature: "..string.format("%.1f",p.temperature).." °C"
        for _,plot in ipairs(plots) do
            local points=assert(Medical.samples(profile,plot.kind,t,window))
            local g={lines={},dots={}}
            for i=2,#points do local a,b=points[i-1],points[i]; table.insert(g.lines,{x=a.x,y=a.y,x2=b.x,y2=b.y,color=plot.color}) end
            plot.render(g)
        end
        waveTime.Text="Rolling window: "..window.." seconds · "..Medical.SAMPLES.." samples per schematic trace. Values before t=0 are periodic illustration only."
        R.educationPeakWaveSamples=math.max(R.educationPeakWaveSamples,Medical.SAMPLES*#plots)
    end
    local c=controls(R,scope,parent,n.duration,draw,1)
    local profileButton
    profileButton=R:button(scope,parent,"SyntheticScenario","Fictional demonstration: "..profile,function()
        profile=Medical.order[(table.find(Medical.order,profile) or 1)%#Medical.order+1]
        profileButton.Text="Fictional demonstration: "..profile; c:reset()
    end)
    local windowButton
    windowButton=R:button(scope,parent,"WaveWindow","Window: "..window.." s",function()
        local windows={2,4,6}; window=windows[(table.find(windows,window) or 2)%#windows+1]
        windowButton.Text="Window: "..window.." s"; c:draw()
    end)
    R:button(scope,parent,"RestoreSyntheticScenario","Restore fictional scenario",function()
        profile=n.scenario; window=n.window or R.educationOptions.MedicalWaveformWindow or 4
        profileButton.Text="Fictional demonstration: "..profile; windowButton.Text="Window: "..window.." s"; c:reset()
    end)
    assessment(R,scope,parent,{title="Measurement knowledge check",question="Which measurement counts breathing cycles per minute?",
        mode="single",options={"Temperature","Respiratory rate","Blood pressure"},answer=2,explanation="Respiratory rate counts breathing cycles over one minute.",progress=true})
    assert(c:draw())
end
function V.anatomy(R,scope,parent,n,width)
    local topic=Medical.topics[n.topic]
    txt(R,scope,parent,"AnatomyTitle",topic.title,18)
    txt(R,scope,parent,"AnatomyNotice","Schematic educational structures. Shapes, sizes, colors and positions are not anatomically precise.",14)
    local chart,w,h=canvas(R,scope,parent,"Anatomy2D",width,180)
    local objects={}; local labels={}
    for _,s in ipairs(topic.structures) do
        objects[s.id]=R:rect(scope,chart,"Anatomy_"..s.id,s.x*w,s.y*h,s.w*w,s.h*h,R:color(s.color))
        R:corner(scope,objects[s.id],s.shape=="ball" and 0 or 4,s.shape=="ball")
        labels[s.id]=R:placedLabel(scope,chart,"AnatomyLabel_"..s.id,s.label,s.x*w,math.max(0,s.y*h-13),math.min(w-s.x*w,math.max(s.w*w,64)),14,10,R:color("#FFFFFF"))
    end
    local threeD=R:stack(scope,parent,"Anatomy3DHost",false,3); threeD.Visible=false
    local legend=txt(R,scope,threeD,"Anatomy3DLabels","",13)
    local selected=topic.structures[1].id; local showLabels,showPathways=true,true
    local modelScope,modelView
    local description=txt(R,scope,parent,"StructureExplanation","",15)
    local function refresh()
        local world=modelView and modelView:FindFirstChild("OwnedWorld")
        local legends={}
        for _,s in ipairs(topic.structures) do
            local active=s.id==selected; local visible=showPathways or s.layer~="pathways"
            local color=R:color(active and "#FFDB80" or s.color)
            objects[s.id].BackgroundColor3=color; objects[s.id].Visible=visible; labels[s.id].Visible=showLabels and visible
            local part=world and world:FindFirstChild("Part_"..s.id)
            if part then part.Color=color; part.Transparency=visible and 0 or 1 end
            if active then description.Text=s.label.." — "..s.explanation end
            if visible then table.insert(legends,(active and "● " or "")..s.label) end
        end
        legend.Text="Visible structures: "..table.concat(legends," · "); legend.Visible=showLabels
    end
    local toggle
    local function close3D()
        if modelScope then modelScope:destroy(); modelScope=nil; modelView=nil end
        chart.Visible=true; threeD.Visible=false
        if toggle then toggle.Text="Open schematic 3D" end
    end
    toggle=R:button(scope,parent,"Anatomy3D","Open schematic 3D",function()
        if modelScope then close3D(); return end
        modelScope=R:scope(nil)
        local start=R.live
        local ok,view=pcall(function()
            local geometry={}
            for _,s in ipairs(topic.structures) do table.insert(geometry,{id=s.id,shape=s.shape,position=s.position,size=s.size,rotation={0,0,0},color=s.color,material="SmoothPlastic",transparency=0}) end
            return Scene.mount(R,modelScope,threeD,{id="anatomy",camera={target={0,0,0},radius=10,yaw=25,pitch=15,fov=45},objects=geometry},
                {localState={cameras={},animations={},values={}}},width)
        end)
        if ok then account(R,modelScope,R.live-start); modelView=view; chart.Visible=false; threeD.Visible=true; toggle.Text="Close schematic 3D"; refresh()
        else close3D(); description.Text="3D view unavailable within native budget. 2D schematic retained." end
    end)
    local labelButton,pathButton
    labelButton=R:button(scope,parent,"AnatomyLabels","Labels: On",function() showLabels=not showLabels; labelButton.Text="Labels: "..(showLabels and "On" or "Off"); refresh() end)
    pathButton=R:button(scope,parent,"AnatomyLayer","Pathway layer: On",function()
        showPathways=not showPathways; pathButton.Text="Pathway layer: "..(showPathways and "On" or "Off"); refresh()
    end)
    for _,s in ipairs(topic.structures) do
        R:button(scope,parent,"Select_"..s.id,s.label,function() selected=s.id; refresh() end)
    end
    R:button(scope,parent,"AnatomyReset","Reset view",function()
        selected=topic.structures[1].id; showLabels=true; showPathways=true
        labelButton.Text="Labels: On"; pathButton.Text="Pathway layer: On"; close3D(); refresh()
    end)
    scope:add(close3D); refresh()
end
function V.mount(R,scope,parent,n,width)
    local start=R.live
    if n.kind=="physics-simulation" then V.physics(R,scope,parent,n,width)
    elseif n.kind=="medical-simulation" then V.medical(R,scope,parent,n,width)
    elseif n.kind=="anatomy" then V.anatomy(R,scope,parent,n,width)
    else assessment(R,scope,parent,n) end
    account(R,scope,R.live-start)
end
return V
