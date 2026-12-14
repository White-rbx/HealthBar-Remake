do
    local schema=loc.API.NativeSchema
    local document={type="interactive-panel",states={{id="show",kind="boolean",value=false}},layout={
        type="responsive",style={breakpoint=290,gap=nil,padding=4,background={12,24,36}},children={
            {type="checkbox",bind="show"},
            {type="group",when={ref="show"},style={flex=2},children={{type="text",label="Visible group"}}}
        }
    }}
    local defs,_,issue=loc.API.ValidateNativeInteractivePanel(document)
    assert(defs,issue and issue.code)
    local rows=schema.layoutLines(220,{{style={}},{style={}}},"responsive",1,4,document.layout.style)
    assert(#rows==2 and #rows[1]==1)
    rows=schema.layoutLines(360,{{style={width=100,flex=1}},{style={width=100,flex=2}}},"responsive",1,4,document.layout.style)
    assert(#rows==1 and rows[1][2].width>rows[1][1].width)
    local bad=table.clone(document.layout.style)
    bad.minWidth=320; bad.maxWidth=200
    document.layout.style=bad
    local rejected,_,detail=loc.API.ValidateNativeInteractivePanel(document)
    assert(not rejected and detail.code=="LAYOUT_STYLE_RANGE")
    document.layout.style={padding=4}
    document.layout.children[2].when={ref="unknown"}
    rejected,_,detail=loc.API.ValidateNativeInteractivePanel(document)
    assert(not rejected and detail.code=="BOOLEAN_REFERENCE")
    document.layout.children[2].when={ref="show"}
    local host=Instance.new("Frame")
    local function find(root,predicate)
        for _,node in ipairs(root:GetChildren()) do
            if predicate(node) then return node end
            local found=find(node,predicate)
            if found then return found end
        end
    end
    local function render()
        return loc.API.RenderNativeResponse(host,{{kind="block",data=document}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans)
    end
    local first,second=render(),render()
    local visible=function(node) return node.Name=="NativeLayoutItem" and node.Visible==false end
    local group,otherGroup=find(first,visible),find(second,visible)
    local button=find(first,function(node) return node.Name=="NativePanelCheckbox" end)
    assert(group and otherGroup and button)
    button.Activated:Fire()
    assert(group.Visible and not otherGroup.Visible)
    first:Destroy()
    assert(button.Activated:Count()==0)
    host:Destroy()
    print("PASS 8 responsive composition checks")
end
do
    local art=loc.API.NativeIllustration
    local illustration={type="illustration",label="Moonlit mountain",viewBox={800,400},shapes={
        {type="gradient",x=0,y=0,width=800,height=400,fill={25,38,90},endColor={150,95,170}},
        {type="circle",x=505,y=45,width=60,height=60,fill={255,240,215},layer=2},
        {type="triangle",points={{0,380},{220,135},{570,380}},fill={42,57,86}},
        {type="path",points={{360,380},{520,230},{660,265},{800,130}},stroke={210,218,235},strokeWidth=3},
        {type="ellipse",x=520,y=45,width=60,height=20,layer=3}
    }}
    local doc={type="interactive-panel",states={},layout={type="group",children={illustration}}}
    local defs,_,detail=loc.API.ValidateNativeInteractivePanel(doc)
    assert(defs,detail and detail.code)
    assert(#art.fillStrips(illustration.shapes[3].points)==12)
    local glow=illustration.shapes[1]
    glow.endColor="rainbow"
    local rejected,_,issue=loc.API.ValidateNativeInteractivePanel(doc)
    assert(not rejected and issue.code=="ART_PROPERTY")
    glow.endColor={150,95,170}
    local original=illustration.shapes
    illustration.shapes=table.create(8,original[5])
    rejected,_,issue=loc.API.ValidateNativeInteractivePanel(doc)
    assert(not rejected and issue.code=="ART_BUDGET")
    illustration.shapes=original
    local parent=Instance.new("Frame")
    local root=loc.API.RenderNativeResponse(parent,{{kind="block",data=doc}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans)
    local function find(object,name)
        for _,child in ipairs(object:GetChildren()) do
            if child.Name==name then return child end
            local nested=find(child,name)
            if nested then return nested end
        end
    end
    assert(not find(root,"NativeIllustration"),"RC124: collapsed illustration must not allocate geometry")
    local open=find(root,"NativeIllustrationToggle")
    assert(open and open.Text=="Open Moonlit mountain Image by Layout")
    open.Activated:Fire()
    local sky=find(root,"Illustration_gradient")
    local moon=find(root,"Illustration_circle")
    local canvas=find(root,"NativeIllustration")
    assert(sky and moon and moon.ZIndex>sky.ZIndex and canvas.ClipsDescendants)
    canvas.AbsoluteSize=Vector2.new(240,120)
    assert(canvas.Size.Y.Offset==120 and moon.Size.X.Offset==18)
    assert(open.Text=="Close Moonlit mountain Image by Layout")
    local resized=canvas:GetPropertyChangedSignal("AbsoluteSize")
    for _=1,4 do
        open.Activated:Fire()
        assert(not find(root,"NativeIllustration") and resized:Count()==0)
        assert(open.Text=="Open Moonlit mountain Image by Layout")
        open.Activated:Fire()
        canvas=find(root,"NativeIllustration")
        assert(canvas and find(root,"Illustration_circle"))
        resized=canvas:GetPropertyChangedSignal("AbsoluteSize")
        assert(resized:Count()==1)
    end
    parent:Destroy()
    assert(resized:Count()==0)
    print("PASS RC124 illustration opens lazily, closes and recreates bounded geometry without stale connections")
    print("PASS 6 illustration checks")
end
do
    local shape={type="rectangle",x=0,y=5,width=20,height=30,bindings={width="size",fill="tint"},onActivate={op="increment",bind="size"}}
    local document={type="interactive-panel",states={
        {id="size",kind="number",value=20,min=10,max=120,step=10},
        {id="play",kind="boolean",value=false},
        {id="tint",kind="choice",value="Blue",options={"Blue","Amber"}}
    },animations={{bind="size",playBind="play",from=20,to=100,duration=2,loop=true,easing="smooth"}},
        layout={type="group",children={{type="checkbox",bind="play"},{type="illustration",label="Resizable block",viewBox={200,100},shapes={shape}}}}}
    local defs,_,detail=loc.API.ValidateNativeInteractivePanel(document)
    assert(defs,detail and detail.code)
    assert(loc.API.NativeSchema.animationValue(document.animations[1],1)==60)
    document.animations[2]=table.clone(document.animations[1])
    local rejected,_,issue=loc.API.ValidateNativeInteractivePanel(document)
    assert(not rejected and issue.code=="ANIMATION_BIND")
    document.animations[2]=nil
    local host=Instance.new("Frame")
    local bridge={values={},publish=function(values) bridgeValue=values.size end}
    local panel=loc.API.RenderNativeResponse(host,{{kind="block",data=document}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans,{sceneBridge=bridge})
    local function find(object,name)
        for _,child in ipairs(object:GetChildren()) do
            if child.Name==name then return child end
            local nested=find(child,name)
            if nested then return nested end
        end
    end
    local open=find(panel,"NativeIllustrationToggle")
    assert(open and not find(panel,"NativeIllustration"))
    open.Activated:Fire()
    local canvas=find(panel,"NativeIllustration")
    local rectangle=find(panel,"Illustration_rectangle")
    assert(canvas and rectangle and rectangle.ClassName=="TextButton")
    canvas.AbsoluteSize=Vector2.new(200,100)
    rectangle.Activated:Fire()
    assert(bridgeValue==30 and rectangle.Size.X.Offset==30)
    open.Activated:Fire()
    assert(not find(panel,"NativeIllustration") and rectangle.Activated:Count()==0)
    bridge.receive("size",40)
    open.Activated:Fire()
    canvas=find(panel,"NativeIllustration")
    rectangle=find(panel,"Illustration_rectangle")
    canvas.AbsoluteSize=Vector2.new(200,100)
    assert(rectangle.Size.X.Offset==40)
    print("PASS RC124 reopened illustration restores current shared panel values and releases old events")
    local queuedBefore=taskCount()
    bridge.receive("play",true)
    assert(taskCount()==queuedBefore+1)
    host.Visible=false
    assert(taskCount()==queuedBefore)
    host.Visible=true
    assert(taskCount()==queuedBefore+1)
    host:Destroy()
    assert(not bridge.receive and taskCount()==queuedBefore and rectangle.Activated:Count()==0)
    print("PASS 9 local binding and animation checks")
end
do
    -- A private illustration-only track remains dormant until its geometry is opened.
    local doc={type="interactive-panel",states={{id="size",kind="number",value=20,min=10,max=120,step=10},
        {id="play",kind="boolean",value=false}},
        animations={{bind="size",playBind="play",from=20,to=100,duration=2,loop=true,easing="smooth"}},
        layout={type="group",children={{type="checkbox",bind="play"},
            {type="illustration",label="Local animation",viewBox={200,100},shapes={
                {type="rectangle",x=0,y=0,width=20,height=30,bindings={width="size"}}}}}}}
    local host=Instance.new("Frame")
    local root=loc.API.RenderNativeResponse(host,{{kind="block",data=doc}},Color3.fromRGB(255,255,255),14,Enum.Font.SourceSans)
    local function named(n)
        return findAll(root,function(node) return node.Name==n end)[1]
    end
    local base=taskCount()
    local toggle=named("NativeIllustrationToggle")
    named("NativePanelCheckbox").Activated:Fire()
    assert(taskCount()==base and not named("NativeIllustration"))
    toggle.Activated:Fire()
    assert(taskCount()==base+1 and named("NativeIllustration"))
    toggle.Activated:Fire()
    assert(taskCount()==base and not named("NativeIllustration"))
    toggle.Activated:Fire()
    assert(taskCount()==base+1)
    host:Destroy()
    assert(taskCount()==base)
    print("PASS RC124 illustration-only animation stops while collapsed and cancels on teardown")
end
do
    local sceneDocument={title="Never executes",scene3d={nodes={{id="cube",class="Part"}}}}
    local panel={type="interactive-panel",states={},layout={type="group",children={{type="text",label="Local only"}}}}
    local originalMode,originalScope,originalSunc=loc.API.AllowAIMode,loc.API.ChatLuaAccessMode,loc.API.SUNCMode
    for _,grant in ipairs({false,true}) do
        loc.API.AllowAIMode=grant and "Unrestricted" or "Don't"
        loc.API.ChatLuaAccessMode=grant and "Allow (All Instance access)" or "Don't"
        loc.API.SUNCMode=grant and "Enable" or "Disable"
        panel.LocalScriptLua={{id="side",Lua="return 1"}}
        sceneDocument.scene3d.scripts={}
        local valid,_,issue=loc.API.ValidateNativeInteractivePanel(panel)
        assert(not valid and issue.code=="NATIVE_EXEC_DISABLED")
        local accepted,reason=scene.validate(sceneDocument,48)
        assert(not accepted and reason:find("SCENE_EXEC_DISABLED",1,true))
    end
    loc.API.AllowAIMode,loc.API.ChatLuaAccessMode,loc.API.SUNCMode=originalMode,originalScope,originalSunc
    print("PASS 4 Native and scene execution denial checks")
end
do
    loc.API.PolicyReadOnly=false
    loc.API.ChatUIMode="Allow"
    loc.API.ChatPreferences={NewAIResponse=true}
    loc.API.ActiveChatID="A"
    loc.IsArcsenChatOpen=function() return true end
    local doc=cube("Responsive side")
    doc.scene3d.native={placement="beside",panel={type="interactive-panel",states={},layout={
        type="responsive",style={breakpoint=280},children={{type="text",label="Measurements"}}
    }}}
    assert(scene.validate(doc,48))
    local body,open=mount(doc)
    assert(#findAll(body,function(node) return node:IsA("ViewportFrame") end)==0)
    open.Activated:Fire()
    local active=scene.active
    local dock=findAll(body,function(node) return node.Name=="SceneNativeDock" end)[1]
    local side=findAll(body,function(node) return node.Name=="SceneNativeSide" end)[1]
    assert(active and dock and side and active.visual.Parent==dock)
    dock.AbsoluteSize=Vector2.new(600,200)
    assert(side.Position.X.Scale==0.59 and active.visual.Size.X.Scale==0.59)
    dock.AbsoluteSize=Vector2.new(320,200)
    assert(side.Position.X.Scale==0 and side.Position.Y.Offset>0 and active.visual.Size.X.Scale==1)
    body:Destroy()
    assert(not scene.active and dock._dead)
    print("PASS 6 responsive scene bridge checks")
end
do
    local data=cube("Walkable geometry")
    data.scene3d.camera={mode="free",position={0,2,5},focus={0,2,0},speed=20,
        bounds={min={-6,0,-6},max={6,8,6}},keybinds={forward="I"}}
    data.scene3d.interaction={AllowMove=true,AllowRotation=true,AllowZoom=true,AllowVertical=true,ResetView=true}
    assert(scene.validate(data,48))
    data.scene3d.camera.keybinds={forward="A"}
    assert(not scene.validate(data,48))
    data.scene3d.camera.keybinds={forward="I"}
    local body,open=mount(data)
    open.Activated:Fire()
    local ctx=scene.active
    local function named(name) return findAll(body,function(item) return item.Name==name end)[1] end
    assert(ctx and named("SceneMoveJoystick") and ctx.cameraInputMode=="Mobile")
    ctx.viewport.AbsolutePosition=Vector2.new(0,10)
    ctx.viewport.AbsoluteSize=Vector2.new(300,200)
    local camera=ctx.viewport.CurrentCamera
    local stick=named("SceneMoveJoystick")
    local touch={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(30,4)}
    stick.InputBegan:Fire(touch)
    heartbeat:Fire(0.05)
    assert(camera.CFrame.Position.Z<5)
    local z=camera.CFrame.Position.Z
    named("SceneInputPC").Activated:Fire()
    assert(ctx.cameraInputMode=="PC" and camera.CFrame.Position.Z==z and heartbeat:Count()==0)
    named("SceneCameraFocus").Activated:Fire()
    local callback=s.ContextActionService.active
    assert(callback and callback(nil,Enum.UserInputState.Begin,{KeyCode=Enum.KeyCode.I})==Enum.ContextActionResult.Sink)
    for _=1,30 do heartbeat:Fire(0.05) end
    assert(camera.CFrame.Position.Z==-6)
    s.UserInputService.TextBoxFocused:Fire()
    assert(not s.ContextActionService.active and heartbeat:Count()==0)
    ctx.resetCamera()
    assert(camera.CFrame.Position.Z==5)
    body:Destroy()
    assert(not scene.active and not s.ContextActionService.active and heartbeat:Count()==0)
    print("PASS 10 camera input and ownership checks")
end
do
    local data=cube("Projected monitor")
    data.scene3d.camera={position={0,0,5},focus={0,0,0},mode="static"}
    data.scene3d.labels={{text="Monitor",object="cube",face="Back",occlusion=true}}
    data.scene3d.native={placement="anchor",anchor={object="cube",offset={0,-1,0}},
        panel={type="interactive-panel",states={{id="level",kind="number",value=2,min=1,max=5,step=1}},
            layout={type="group",children={{type="button",op="increment",bind="level",label="Grow"}}}},
        bindings={{state="level",object="cube",property="Size",direction="in"}}}
    assert(scene.validate(data,48))
    data.scene3d.labels[1].object="Workspace"
    assert(not scene.validate(data,48))
    data.scene3d.labels[1].object="cube"
    local x,y,depth=scene.projectPoint(Vector3.new(0,0,-5),320,240,50)
    assert(x==160 and y==120 and depth==5 and not scene.projectPoint(Vector3.new(0,0,5),320,240,50))
    local body,open=mount(data)
    open.Activated:Fire()
    local ctx=scene.active
    local function named(name) return findAll(body,function(item) return item.Name==name end)[1] end
    ctx.viewport.AbsoluteSize=Vector2.new(320,240)
    ctx.viewport.AbsolutePosition=Vector2.new(0,12)
    runTasks()
    assert(named("SceneSpatialLabel").Visible and named("SceneAnchoredPanel").Visible)
    named("NativePanelButton").Activated:Fire()
    assert(ctx.objects.cube.Size.X==3)
    ctx.world.hit={Instance=Instance.new("Part")}
    ctx.viewport.CurrentCamera.FieldOfView=55
    runTasks()
    assert(not named("SceneSpatialLabel").Visible and named("SceneAnchoredPanel").Visible)
    local queueBefore=taskCount()
    ctx.viewport.CurrentCamera.FieldOfView=60
    assert(taskCount()==queueBefore+1)
    body:Destroy()
    assert(not scene.active and taskCount()==queueBefore)
    print("PASS 8 projected spatial and cleanup checks")
end
