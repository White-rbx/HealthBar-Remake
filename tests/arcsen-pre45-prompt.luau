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
