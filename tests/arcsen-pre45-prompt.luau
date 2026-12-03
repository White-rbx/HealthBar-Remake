do
    loc.API.ChatUIMode="Allow"
    loc.API.ChatPreferences={NewAIResponse=true,MathRendering=true}
    loc.API.PolicyReadOnly=false
    loc.API.ActiveChatID="A"
    local cases={
        {"สร้างปราสาทให้หน่อย","Generative","scene"},
        {"วาดภาพพระอาทิตย์ตก","Native","illustration"},
        {"ทำเครื่องคิดเลขแบบสวยๆ","Native","composition"},
        {"สร้างเมืองสามมิติที่เดินสำรวจได้","Generative","move"},
        {"Make a dashboard","Native","composition"},
        {"Draw a sunset using shapes","Native","illustration"},
        {"Create a responsive calculator","Native","composition"},
        {"Build an interactive 3D room","Generative","scene"},
        {"Animate a shape editor with a slider","Native","animation"},
        {"Create a Layout With Script","Native","script-disabled"},
        {"Explain how shape animations work","Standard"},
    }
    local function turn(id,text)
        local route,expects,guide,sceneIntent,nativeIntent=loc.API.GetResponseRoute(id,text)
        local prompt,sections=loc.API.BuildSystemPrompt(id,text,route,guide,sceneIntent,nativeIntent)
        return {ResponseRoute=route,SceneIntent=sceneIntent,NativeIntent=nativeIntent,ExpectsChatUI=expects,
            NativeResponseEnabled=loc.API.ChatPreferences.NewAIResponse,ChatUIMode=loc.API.ChatUIMode},prompt,sections
    end
    for _,case in ipairs(cases) do
        local meta,prompt,sections=turn("fresh",case[1])
        local kind=meta.NativeIntent or (meta.SceneIntent and (meta.SceneIntent.move and "move" or "scene"))
        verify("natural request · "..case[1],meta.ResponseRoute==case[2] and case[3]==kind)
        if kind=="animation" then verify("animation guide selects a working example",prompt:find("Animated shape editor",1,true) and sections.Native) end
        if kind=="illustration" then verify("Native illustration uses only Native reference",prompt:find("IMAGE BY LAYOUT",1,true) and not sections.Generative) end
    end
    local archivedScene={title="Viewer",scene3d={nodes={{id="monitor",class="Part"}}}}
    loc.API.ChatData.context={Messages={{role="user",text="Create a 3D room"},{role="assistant",uiComponent=archivedScene}}}
    verify("Thai controls follow-up uses displayed scene",turn("context","เพิ่มปุ่มควบคุมให้โมเดลเมื่อกี้").SceneIntent.native)
    verify("monitor placement keeps a local scene anchor",turn("context","Put a control panel on the monitor").SceneIntent.projected)
    verify("joystick follow-up requires scene-local movement",turn("context","Add joystick controls").SceneIntent.move)
    local drawing,guide=turn("fresh","Draw a sunset using shapes")
    local schema=loc.API.NativeSchema
    local staticCells={type="table",headers={"Palette"},rows={{{color={22,36,160}}}}}
    verify("static table color cell validates and copies as readable HEX",loc.API.ValidateNativeRecoveryObject(staticCells)
        and loc.API.NativeScalar(staticCells.rows[1][1])=="#1624A0")
    staticCells.type="interactive-table"
    verify("interactive table can filter a color frame by HEX",schema.validateTable(staticCells,false)
        and #schema.tableView(staticCells.rows,"#1624",1,"",nil,false)==1)
    local bad={type="interactive-panel",states={},layout={type="group",children={{type="gradient-swatch",
        stops={{at=0,color={0,0,0}},{at=0,color={255,0,0}}}}}}}
    verify("gradient stop validation rejects repeated or missing endpoints",not loc.API.ValidateNativeInteractivePanel(bad))
    local graph=loc.API.NativeGraph
    local x,y=graph.project({x={min=1,max=100,scale="log"},y={min=0,max=10}},10,7.5)
    verify("Cartesian log and linear scale transform coordinates accurately",math.abs(x-0.5)<1e-12 and y==0.25)
    local polar={space="polar",x={min=0,max=2*math.pi},y={min=0,max=5}}
    x,y=graph.project(polar,math.pi/2,4)
    verify("polar uses radians, a centered origin and upward-positive Y",math.abs(x-0.5)<1e-12 and math.abs(y-0.1)<1e-12
        and graph.project(polar,0,7)==nil)
    local cx,cy,ex,ey=graph.clip(-2,0.25,3,0.75)
    verify("offscreen segments clip to exact plot edges",cx==0 and ex==1 and cy<ey and not graph.clip(-2,-1,-3,-3))
    verify("polar phrases request the declarative graph example",turn("fresh","Build a polar graph").NativeIntent=="graph")
    local calc=loc.API.NativeFunctions
    local vx={var="x"}
    local rational={op="divide",args={1,{op="subtract",args={vx,0.15}}}}
    local points=calc.sample(rational,-1,1,8,{})
    verify("a rational pole between samples breaks the line",table.find(points,false)~=nil and #points>9)
    local product={op="multiply",args={{op="subtract",args={vx,0.1}},{op="subtract",args={vx,0.2}}}}
    verify("interval validation catches two denominator crossings between adjacent samples",
        calc.interval({op="divide",args={1,product}},{x={0,0.3}},{})==nil)
    verify("logarithms, nonfinite exponential and exact tangent singularities are unavailable",
        calc.evaluate({op="ln",args={-1}},{},{})==nil
        and calc.evaluate({op="exp",args={1000}},{},{})==nil
        and calc.evaluate({op="tan",args={vx}},{x=math.pi/2},{})==nil)
    verify("plot sampling does not change numeric evaluation of the same parameter and X",
        calc.evaluate({op="pow",args={vx,2}},{x=-3},{})==9
        and calc.evaluate({op="sin",args={vx}},{x=math.pi/2},{})==1
        and calc.evaluate({op="log10",args={100}},{},{})==2)
    verify("invalid operators and undeclared variables fail the expression validator",
        not calc.check({op="load",args={1}},{},{x=true},{left=48},"$",function() return false end)
        and not calc.check({var="y"},{},{x=true},{left=48},"$",function() return false end))
    verify("Thai function plot requests select the plotting schema",turn("fresh","ช่วยพล็อตฟังก์ชัน").NativeIntent=="plot")
    local _,endo=graph.energy({x={min=0,max=1},energy={reactant=20,product=70,barrierAboveHigher=50,catalystReduction=30}},{})
    local curves,exo=graph.energy({x={min=0,max=1},energy={reactant=70,product=30,barrierAboveHigher=80,catalystReduction=100}},{})
    verify("endothermic fixture exactly matches energy differences and activation barriers",
        endo.peak==120 and endo.forward==100 and endo.reverse==50 and endo.delta==50 and endo.catalyst==90)
    verify("exothermic fixture preserves endpoints and bounds catalyst reduction",
        exo.peak==150 and exo.forward==80 and exo.reverse==120 and exo.delta==-40 and exo.catalyst==70
        and curves[4].points[1][2]==70 and curves[4].points[5][2]==30)
    verify("scientific intent selects the scientific guide",turn("fresh","Make an energy profile graph").NativeIntent=="science")
    local colorRoute,colorPrompt=turn("fresh","Create a color picker")
    verify("color picker selects the Native guide",colorRoute.NativeIntent=="colors" and colorPrompt:find('"type":"color-picker"',1,true))
    local sample
    s.HttpService.JSONDecode=function(_,raw) return assert(nativeExamples[raw] or promptExamples[raw],"Expected a fixture") end
    for raw,doc in pairs(nativeExamples) do
        local wire="[[ARCSEN_NATIVE]]"..raw.."[[/ARCSEN_NATIVE]]"
        local cleaned,protected=loc.API.ProtectNativeResponse("Answer\n"..wire,{finishReason="STOP"})
        local parts=loc.API.ParseNativeResponse(loc.API.RestoreNativeResponse(cleaned,protected))
        local part=parts[#parts]
        assert(part.kind=="block" and part.validated and part.data.title==doc.title,doc.title)
        local body=Instance.new("Frame")
        local root=loc.API.RenderNativeResponse(body,{part},Color3.fromRGB(245,245,245),14,Enum.Font.SourceSans)
        assert(root and #findAll(root,function(node) return node.Name=="Simulated data • local controls"
            or node.Name=="NativeLayoutItem" or node.Name=="NativeIllustration" or node:IsA("TextLabel") end)>0,doc.title)
        for _,node in ipairs(findAll(root,function(item) return item.Name=="NativeIllustration" end)) do node.AbsoluteSize=Vector2.new(300,150) end
        assert(#findAll(root,function(node) return node:IsA("TextLabel") and node.Text:find("Native UI unavailable",1,true) end)==0,doc.title)
        if doc.title:find("^Illustrative ") then
            local area=findAll(root,function(node) return node.Name=="NativeGraphArea" end)[1]
            assert(area,doc.title)
            area.AbsoluteSize=Vector2.new(220,166)
            local plot=area:FindFirstChild("NativeGraphPlot")
            verify("validated mounted example · "..doc.title,#findAll(plot,function(node)
                return node.Name=="NativeGraphMark" and node.Visible
            end)>10)
        end
        if doc.title=="Wind vectors" then
            local area=findAll(root,function(node) return node.Name=="NativeGraphArea" end)[1]
            area.AbsoluteSize=Vector2.new(240,166)
            local plot=area:FindFirstChild("NativeGraphPlot")
            local marks=findAll(plot,function(node) return node.Name=="NativeGraphMark" end)
            verify("graph shows a responsive equally scaled square, grid, arrows and annotation",
                plot.Size.X.Offset==plot.Size.Y.Offset and #marks>10)
            area.AbsoluteSize=Vector2.new(120,166)
            verify("graph resizing reuses its geometry and retains equal units",
                plot.Size.X.Offset==120 and plot.Size.Y.Offset==120 and marks[1].Parent==plot)
        end
        if doc.title=="Quadratic explorer" then
            local area=findAll(root,function(node) return node.Name=="NativeGraphArea" end)[1]
            area.AbsoluteSize=Vector2.new(250,166)
            local marks=findAll(area,function(node) return node.Name=="NativeGraphMark" end)
            verify("function example renders a complete sampled quadratic path",#marks==50)
        end
        if doc.title=="Accent color" then
            local swatches=findAll(root,function(node) return node.Name=="NativeColorSwatch" end)
            local input=findAll(root,function(node) return node.Name=="NativeColorInput" end)[1]
            local apply=findAll(root,function(node) return node.Name=="NativeColorApply" end)[1]
            verify("color example mounts picker, shared swatch and gradient",#swatches==3 and input and apply
                and swatches[3]:FindFirstChildOfClass("UIGradient"))
            input.Text="#3344FE"
            apply.Activated:Fire()
            verify("a HEX edit updates the mounted reactive swatch",swatches[2].BackgroundColor3[3]==254)
            input.Text="1, 77, 230"
            apply.Activated:Fire()
            verify("an RGB edit round-trips through HEX and updates the shared state",input.Text=="#014DE6" and swatches[2].BackgroundColor3[2]==77)
            input.Text="300, 8, 0"
            apply.Activated:Fire()
            verify("invalid channel inputs leave the previous color in place",swatches[2].BackgroundColor3[2]==77)
            local fallback=findAll(root,function(node) return node.Name=="NativeColorCopyRGB" end)[1]
            fallback.Activated:Fire()
            verify("clipboard-free RGB copy exposes a readable value",#findAll(root,function(node) return node.Text=="1, 77, 230" end)==1)
        end
        body:Destroy()
        if doc.title=="Sunset" then sample=wire end
        print("PASS Native prompt example render",doc.title,#raw)
    end
    for raw,doc in pairs(sceneExamplesForRendering) do
        local data=loc.API.ValidateChatUIComponent(raw,nil,true)
        local body,open=mount(data)
        assert(#findAll(body,function(node) return node:IsA("Camera") or node:IsA("ViewportFrame") end)==0)
        open.Activated:Fire()
        assert(scene.active and scene.active.viewport and open.Text=="Close 3D model",doc.title)
        scene.active.viewport.AbsoluteSize=Vector2.new(320,240)
        scene.active.viewport.AbsolutePosition=Vector2.new(0,10)
        runTasks()
        body:Destroy()
        assert(not scene.active)
        print("PASS scene prompt example render",doc.title,#raw)
    end
    local graphMeta=turn("fresh","Create an interactive 3D plot of a surface")
    verify("3D graph intent is explicit and no longer matches the plain Native preset",
        graphMeta.SceneIntent.graph and graphMeta.ResponseRoute=="Generative")
    local sceneAxis={min=-2,max=2}
    local plotScene={title="Reactive specimen",scene3d={
        graph={kind="scatter",x=sceneAxis,y=sceneAxis,z=sceneAxis,points={{0,0,{ref="level"}}}},
        native={panel={type="interactive-panel",states={{id="level",kind="number",min=-2,max=2,step=1,value=0}},
            layout={type="group",children={{type="slider",bind="level"}}}},bindings={}},
    }}
    verify("scene graph references validated panel state and counts its shared geometry budget",
        scene.validate(plotScene,48) and not scene.validate(plotScene,3))
    local plotBody,plotOpen=mount(plotScene)
    verify("an unopened reactive plot owns no 3D parts",not scene.active)
    plotOpen.Activated:Fire()
    local mounted=scene.active
    local marker=mounted.world:FindFirstChild("ArcsenPlotMark")
    verify("3D plot mounts a bounded mark and projected axis labels",
        marker.CFrame.Position.Y==0 and #mounted.graphLabels==3)
    mounted.updateGraph({level=1})
    verify("updating a parameter moves the same 3D mark",marker.CFrame.Position.Y==4 and marker.Parent==mounted.world)
    plotBody:Destroy()
    verify("closing a graph destroys the mark and the camera",marker._dead and mounted.viewport._dead and not scene.active)
    local cleaned,protected=loc.API.ProtectNativeResponse(sample,{finishReason="STOP"})
    local _,_,failure=loc.API.ResolveUIResponse(cleaned,nil,drawing,protected)
    verify("illustration output contract accepts the requested feature",not failure)
    _,_,failure=loc.API.ResolveUIResponse("Here is the sunset.",nil,drawing)
    verify("illustration output contract preserves manual Retry for missing layout",failure and failure:find("NATIVE_COMPONENT_REQUIRED",1,true))
    local raw="The example is `"..sample.."`."
    local literal,stashed=loc.API.ProtectNativeResponse(raw,{finishReason="STOP"})
    local parts=loc.API.ParseNativeResponse(literal)
    verify("literal Native marker stays quoted prose",literal==raw and not stashed and parts[1].kind=="text" and #parts==1)
    loc.API.ChatPreferences.NewAIResponse=false
    local denied,prompt=turn("fresh","Draw a sunset using shapes")
    _,_,failure=loc.API.ResolveUIResponse(cleaned,nil,denied,protected)
    verify("permission denies requested art with actionable explanation",failure and failure:find("New AI Response",1,true) and not prompt:find("IMAGE BY LAYOUT",1,true))
    print("PRE45_PROMPT_SYSTEM_BYTES",#guide,#prompt)
end

do
    local policy=loc.API.RenderPolicy
    local saved=loc.API.ChatPreferences
    loc.API.ChatPreferences={Rendering=policy.normalize()}
    local settings=policy.effective()
    verify("default Auto retains Medium presentation with a Balanced renderer budget",
        settings.mode=="Medium" and settings.gui==384 and settings.curve==48)
    for _=1,2 do verify("Auto ignores a short slow window",policy.observe(34)=="Medium") end
    verify("Auto lowers quality after three slow windows",policy.observe(34)=="Low")
    for _=1,5 do policy.observe(16) end
    verify("Auto requires six fast windows before restoring Medium",policy.effective().mode=="Low" and policy.observe(16)=="Medium")
    loc.API.ChatPreferences.Rendering=policy.normalize({Quality="Custom",Budget="Lite",ActiveGUIBudget=512,CurveResolution=12})
    verify("Custom presentation fits the selected resource budget",policy.effective().gui==128 and policy.effective().curve==12)
    verify("strict presets reject unknown properties, NaN and oversized budgets",
        not policy.normalize({Shell=true},true) and not policy.normalize({AnimationFPS=0/0},true)
        and not policy.normalize({ActiveGUIBudget=513},true))
    local entry={name="Mobile",version=1,settings={Quality="Low"}}
    local list=policy.presets({entry,entry,{name="Invalid",version=2,settings={}}})
    verify("preset loading deduplicates names and rejects unknown versions",#list==1 and list[1].settings.Quality=="Low")
    local container=Instance.new("Frame")
    local built,done=nil,nil
    local originalCount=heartbeat:Count()
    policy.benchmark(function(stage)
        if stage=="Baseline" then return end
        built=Instance.new("Frame"); built.Parent=container
        return built
    end,function(report,finished) if finished then done=report[#report] end end)
    heartbeat:Fire(0.05)
    for _=1,15 do heartbeat:Fire(0.05) end
    policy.stopBenchmark("Stopped")
    verify("benchmark stop releases the current workload and the sole subscription",
        built and built._dead and not policy.stopBenchmark and done=="Stopped" and heartbeat:Count()==originalCount)
    policy.benchmark(function() end,function(report,finished) if finished then done=report[#report] end end)
    for _=1,3 do heartbeat:Fire(0.14) end
    verify("benchmark halts automatically on three slow callbacks",done:find("slow frames",1,true) and not policy.stopBenchmark)
    loc.API.ChatPreferences=saved
end
