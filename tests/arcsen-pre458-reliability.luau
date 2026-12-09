do
    local api=loc.API
    local trace=api.GenerationTrace
    local function docNamed(corpus,name)
        for raw,doc in pairs(corpus) do if doc.title==name then return raw,doc end end
        error(name)
    end
    local oldProviderMap=api.ProviderByModel
    local oldDecode=s.HttpService.JSONDecode
    local promptA="วาดภาพปราสาทบนภูเขาในช่วงพระอาทิตย์ตก โดยใช้รูปทรง เส้น สี และ Gradient ด้วย Image by Layout ไม่ใช้ภาพจากอินเทอร์เน็ตหรือสคริปต์"
    local promptB="Create an explorable 3D castle courtyard with a free camera, mobile movement and look joysticks, vertical movement, speed boost, camera zoom and Reset View. Support switching between Auto, Mobile and PC input modes."
    local promptC="Create a 3D cube geometry calculator with responsive Native UI beside the viewport, a size slider from 1 to 10 studs, live surface area and volume, color selection, two-way camera FOV binding and Reset View."
    local promptD="Create an interactive 3D computer room with a projected Native UI control panel anchored to a monitor part, world labels above objects, an interactive color control and free camera movement."
    local promptE="Create a 3D room with free camera movement and a fixed Native UI HUD showing camera information."
    local promptF="Create a 3D computer room with an anchored monitor panel and fixed HUD together."
    api.ChatPreferences.NewAIResponse=true
    api.ChatUIMode="Allow"
    api.ChatData["458-fresh"]={Messages={}}
    local dashboardRaw=docNamed(nativeExamples,"Responsive dashboard")
    local sunset=docNamed(nativeExamples,"Sunset")
    local dashboard="[[ARCSEN_NATIVE]]"..dashboardRaw.."[[/ARCSEN_NATIVE]]"
    local illustration="[[ARCSEN_NATIVE]]"..sunset.."[[/ARCSEN_NATIVE]]"
    local afterDashboard={Messages={{role="user",text="Make a dashboard"},{role="assistant",text=dashboard,
        runtime=Instance.new("Frame"), uiComponent={unused=true}},{role="user",text=promptA}}}
    afterDashboard.Messages[2].uiComponent.cycle=afterDashboard.Messages[2].uiComponent
    api.ChatData["458-follow"]=afterDashboard
    local function plan(id,request)
        local route,ui,guide,intent,native=api.GetResponseRoute(id,request)
        local prompt=api.BuildSystemPrompt(id,request,route,guide,intent,native)
        return {ChatUIMode="Allow",ResponseRoute=route,SceneIntent=intent,NativeIntent=native,ExpectsChatUI=ui,NativeResponseEnabled=true},prompt
    end
    verify("exact Thai input reproduces the old split UTF-8 boundary",not utf8.len(promptA:sub(1,177)))
    verify("production task summary leaves Thai UTF-8 intact",utf8.len(api.GetTaskSummary(promptA)) and #api.GetTaskSummary(promptA)<250)
    for _,id in ipairs({"458-fresh","458-follow"}) do
        local meta,system=plan(id,promptA)
        verify("exact A routes to a valid UTF-8 Native illustration after "..id,meta.NativeIntent=="illustration" and utf8.len(system)
            and system:find("IMAGE BY LAYOUT",1,true))
        s.HttpService.JSONDecode=function(_,raw) return assert(nativeExamples[raw],"native fixture") end
        local display,protected=api.ProtectNativeResponse(illustration,{finishReason="STOP"})
        local _,_,failure=api.ResolveUIResponse(display,nil,meta,protected)
        verify("exact A accepts a validated synthetic illustration "..id,not failure)
    end
    local moves={AllowMove=true,AllowRotation=true,AllowVertical=true,AllowBoost=true,AllowZoom=true,ResetView=true}
    local free={mode="free",position={0,2,8},focus={0,1,0}}
    local sceneDocuments={}
    local b=cube("Synthetic courtyard")
    b.scene3d.camera,b.scene3d.interaction=free,moves
    sceneDocuments[1]=b
    local _,c=docNamed(sceneExamplesForRendering,"Cube geometry")
    c=table.clone(c); c.scene3d=table.clone(c.scene3d); c.scene3d.native=table.clone(c.scene3d.native)
    c.scene3d.native.placement="beside"
    sceneDocuments[2]=c
    local _,d=docNamed(sceneExamplesForRendering,"Projected monitor control")
    d=table.clone(d); d.scene3d=table.clone(d.scene3d); d.scene3d.native=table.clone(d.scene3d.native)
    d.scene3d.camera,d.scene3d.interaction=free,moves
    d.scene3d.labels={{object="display",face="Top",text="Screen"}}
    d.scene3d.native.panel={type="interactive-panel",states={{id="color",kind="choice",options={"Blue","Green"},value="Blue"}},
        rows={{{type="select",bind="color",label="Monitor color"}}}}
    d.scene3d.native.bindings={{state="color",object="display",property="Color",direction="in"}}
    sceneDocuments[3]=d
    local e=cube("Synthetic HUD room")
    e.scene3d.camera,e.scene3d.interaction=free,moves
    e.scene3d.native={placement="hud",panel={type="interactive-panel",states={{id="angle",kind="number",value=50,min=20,max=100,step=1}},
        rows={{{type="value",bind="angle",label="FOV"}}}},bindings={{state="angle",object="@camera",property="FieldOfView",direction="out"}}}
    sceneDocuments[4]=e
    for i,request in ipairs({promptB,promptC,promptD,promptE}) do
        local meta,system=plan("458-fresh",request)
        local raw='{"fixture":'..i..'}'
        s.HttpService.JSONDecode=function(_,value) assert(value==raw); return sceneDocuments[i] end
        local component,_,failure=api.ResolveUIResponse("[[ARCSEN_UI:"..raw.."]]",nil,meta)
        verify("exact scene UAT accepts matching synthetic descriptor "..i,meta.SceneIntent and component and not failure)
        if i==1 then verify("exact B selects defaults and requested movement flags",meta.SceneIntent.move and meta.SceneIntent.vertical
            and meta.SceneIntent.boost and meta.SceneIntent.zoom and system:find("Omit keybinds",1,true)) end
        if i==2 then verify("exact C captures responsive placement and two-way FOV",meta.SceneIntent.beside and meta.SceneIntent.cameraBinding) end
        if i==3 then verify("exact D captures projection, labels and movement",meta.SceneIntent.projected and meta.SceneIntent.labels and meta.SceneIntent.move) end
        if i==4 then verify("exact E captures fixed HUD and movement",meta.SceneIntent.hud and meta.SceneIntent.move and not meta.SceneIntent.projected) end
        api.ActiveChatID="A"
        local body,open=mount(component)
        assert(scene.active==nil and #findAll(body,function(node) return node:IsA("ViewportFrame") end)==0)
        open.Activated:Fire()
        assert(scene.active and open.Text=="Close 3D model")
        body:Destroy()
        verify("exact scene fixture mounts and cleans up "..i,not scene.active)
    end
    local combination,combinationPrompt=plan("458-fresh",promptF)
    verify("unsupported combined spatial placements are explicitly identified",combination.SceneIntent.combinedSpatial
        and combinationPrompt:find("Offer separate",1,true) and not combinationPrompt:find("3D VIEWPORT CONTRACT",1,true))
    local function rejects(name,data,code,path)
        local accepted,reason,issue=scene.validate(data,48)
        verify(name,not accepted and reason and issue and issue.code==code and issue.path==path)
        return issue
    end
    local bad=cube("Synthetic validation")
    bad.scene3d.camera={mode="free",speed=50}
    local speed=rejects("camera gives numeric value and exact path",bad,"SCENE_CAMERA_INVALID_VALUE","scene3d.camera.speed")
    verify("camera issue has expected range and correction",speed.received=="50" and speed.expected=="Number from 1 to 40" and speed.correction)
    for _,case in ipairs({
        {{mode="flug"},"mode"},{{position={0,2}},"position"},{{position={0,2,8},focus={0,2,8}},"focus"},
        {{fieldOfView="50"},"fieldOfView"},{{sensitivity=0},"sensitivity"},{{joystickSize=120},"joystickSize"},
        {{keybinds={forward="Tab"}},"keybinds.forward"},{{mode="free",bounds={min={0,0,0},max={0,3,3}}},"bounds.max[1]"}
    }) do
        bad.scene3d.camera=case[1]
        rejects("camera value "..case[2],bad,"SCENE_CAMERA_INVALID_VALUE","scene3d.camera."..case[2])
    end
    bad.scene3d.camera={joystick={}}
    rejects("unsupported joystick object identifies field",bad,"SCENE_CAMERA_FIELD","scene3d.camera.joystick")
    bad.scene3d.camera={keybinds={forward="S"}}
    rejects("keybind collision identifies custom key",bad,"SCENE_CAMERA_KEY_CONFLICT","scene3d.camera.keybinds.forward")
    bad.scene3d.camera={mode="static"}; bad.scene3d.interaction={AllowMove=true}
    rejects("static camera disallows movement",bad,"SCENE_CAMERA_MODE_CONFLICT","scene3d.interaction.AllowMove")
    bad.scene3d.camera=nil; bad.scene3d.interaction=nil
    local numberDef={id="n",kind="number",min=1,max=10,value=2,step=1}
    local boolDef={id="check",kind="boolean",value=false}
    local palette={id="palette",kind="choice",options={"Blue","Pale cyan"},value="Blue"}
    local function bridge(bindings,patch)
        local n={panel={type="interactive-panel",states={numberDef,boolDef,palette},rows={{{type="slider",bind="n"}}}},bindings=bindings}
        for k,v in pairs(patch or {}) do n[k]=v end
        bad.scene3d.native=n
        return n
    end
    local size={state="n",object="cube",property="Size",direction="in"}
    bridge({size,{state="check",object="cube",property="Size",direction="in"}})
    local kind=rejects("bridge reports actual state type",bad,"SCENE_NATIVE_BINDING_KIND","scene3d.native.bindings[2].state")
    verify("bridge reports declared and received types",kind.expected=="Declared number state" and kind.received=="boolean state")
    for _,case in ipairs({
        {{state="absent"},"BINDING_STATE","state"},{{object="missing"},"BINDING_TARGET","object"},
        {{property="Sizex"},"BINDING_PROPERTY","property"},{{direction="write"},"BINDING_DIRECTION","direction"},
        {{state="palette",property="Color"},"BINDING_PALETTE","state"},
        {{object="@camera",property="FieldOfView"},"BINDING_RANGE","state"}
    }) do
        local binding=table.clone(size)
        for key,value in pairs(case[1]) do binding[key]=value end
        bridge({binding})
        rejects("bridge "..case[2],bad,"SCENE_NATIVE_"..case[2],"scene3d.native.bindings[1]."..case[3])
    end
    bridge({size,{state="n",object="cube",property="SizeX",direction="in"}})
    rejects("two Size property writers rejected",bad,"SCENE_NATIVE_DUPLICATE_WRITER","scene3d.native.bindings[2].property")
    bridge({{state="n",object="cube",property="SizeX",direction="out"},{state="n",object="cube",property="SizeY",direction="out"}})
    rejects("two readers of one state rejected",bad,"SCENE_NATIVE_DUPLICATE_READER","scene3d.native.bindings[2].state")
    bridge({}, {placement="hud",anchor={object="cube"}})
    rejects("HUD anchor combination rejected",bad,"SCENE_NATIVE_ANCHOR","scene3d.native.anchor")
    bridge({}, {placement="anchor",anchor={object="unknown"}})
    rejects("anchor must name scene-local object",bad,"SCENE_NATIVE_ANCHOR","scene3d.native.anchor.object")
    bridge({}, {placement={"anchor","hud"}})
    rejects("placement must be singular",bad,"SCENE_NATIVE_PLACEMENT","scene3d.native.placement")
    bridge({{state="n",object="cube",property="X",direction="in"}})
    bad.scene3d.motions={{object="cube",kind="spin",axis="Y",rate=30}}
    rejects("position writer cannot share motion",bad,"SCENE_NATIVE_MOTION_CONFLICT","scene3d.native.bindings[1].property")
    bad.scene3d.motions=nil
    local bridgePanel=bridge({}).panel
    bridgePanel.derived={{id="d",expr={ref="d"}}}
    local accepted,_,detail=scene.validate(bad,48)
    verify("derived reference failure keeps nested Native path",not accepted and detail.path:find("scene3d.native.panel.derived",1,true))
    trace.set(true)
    trace.inspectNext=true
    local raw='{"fixture":"capture"}'
    local faulty={title="PRIVATE TITLE",scene3d={nodes={{id="secret",class="Part"}},camera={speed=50}}}
    s.HttpService.JSONDecode=function(_,value) assert(value==raw); return faulty end
    local request=plan("458-fresh",promptB)
    local _,_,failure,issue=api.ResolveUIResponse("[[ARCSEN_UI:"..raw.."]]",nil,request)
    verify("resolver keeps typed camera issue",failure and issue.code==speed.code and request.diagnosticBytes==#raw)
    local captured=trace.export()
    verify("optional local descriptor inspection is one-shot and redacted",not trace.inspectNext
        and captured:find("$.scene3d.camera.speed",1,true) and not captured:find("PRIVATE TITLE",1,true) and not captured:find("secret",1,true))
    local user={role="user",text=promptB}
    api.ChatData["458-retry"]={Messages={user},Busy=true,RequestGenerationId=3,RequestMeta=request}
    api.FailGeneration("458-retry",3,1,failure,issue)
    local feedback=trace.feedback(trace.retry[user])
    verify("failure retains original user turn and sanitized Retry feedback",user.canRetry and user.text==promptB
        and not api.ChatData["458-retry"].Busy and feedback:find("scene3d.camera.speed",1,true) and not feedback:find("PRIVATE TITLE",1,true))
    verify("local serialization problems do not become provider retry prompts",
        trace.feedback(trace.issue("Request serialization","JSON_UTF8","$.system","Valid UTF-8",nil))=="")
    for i=1,30 do trace.record({diagnosticRetry=true},"Request construction") end
    verify("diagnostics stay within the local ring budget",#trace.records==24 and trace.export():find("retry=true",1,true))
    trace.set(false)
    s.HttpService.JSONDecode=oldDecode
    api.ProviderByModel=oldProviderMap
end
