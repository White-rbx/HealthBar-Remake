do
    local api=loc.API
    local preferences,permission=api.ChatPreferences,api.ChatUIMode
    api.ChatUIMode="Allow"
    api.ChatPreferences={NewAIResponse=true}
    local markdownRequest="Create a Markdown formatting demonstration. Do not use Generative UI."
    local route,expected=api.GetResponseRoute("fresh",markdownRequest)
    assert(route=="Standard" and not expected)
    local raw="### Heading\n**bold** ไทย"
    local cleaned,protected=api.ProtectNativeResponse(raw,{finishReason="STOP"})
    local _,prose,failed=api.ResolveUIResponse(cleaned,nil,{ChatUIMode="Allow",RecoveryLimit=3},protected)
    assert(prose==raw and not failed and api.UIRecovery.prepare(raw,nil,{ChatUIMode="Allow"})==nil)
    print("PASS Markdown request with a UI negation remains ordinary even when recovery is enabled")

    local trace=api.GenerationTrace
    local issue=trace.issue("Descriptor validation","UNSUPPORTED_FIELD","$.layout.children[1].columns","An allowed field",nil)
    local replacement=trace.issue("Marker extraction","INVALID_RECOVERY_ENVELOPE","$","One envelope",nil)
    local _,reason,detail=api.UIRecovery.run({RecoveryLimit=1},"Original issue",issue,
        function() return true,"new prose" end,function() return true end,function() end,
        function() return nil,"Replacement invalid",replacement end)
    assert(reason=="Original issue" and detail.code==issue.code and detail.recovery.code==replacement.code)
    local formatted=trace.format(detail)
    assert(formatted:find(issue.path,1,true) and formatted:find(replacement.code,1,true) and formatted:find("1/1",1,true))
    assert(issue.recovery==nil)
    print("PASS recovery separately retains the original diagnostic, replacement failure and attempt cap")

    local lesson="Create an interactive lesson about quadratic functions. Include Markdown headings, LaTeX equations, a native interactive graph of y = ax² + bx + c with sliders for a, b and c, a Python code preview, and a conclusion."
    local lessonRoute,expects,_,_,kind=api.GetResponseRoute("fresh",lesson)
    assert(lessonRoute=="Native" and not expects and kind=="plot")
    local wrong={type="interactive-panel",states={},layout={type="group",children={{type="graph",bogusOption=true}}}}
    local fault=api.NativeComponentIssue(wrong)
    assert(fault.code=="UNSUPPORTED_FIELD" and fault.path:find(".bogusOption",1,true),fault.path)
    print("PASS combined graph lesson selects function guide and reports an unsupported nested field")
    local damaged,entries=api.ProtectNativeResponse("### Before\n[[ARCSEN_NATIVE]]{]\n[[/ARCSEN_NATIVE]]\n### After",{finishReason="STOP"})
    local _,partial,partialFail=api.ResolveUIResponse(damaged,nil,{
        ChatUIMode="Allow",NativeResponseEnabled=true,NativeIntent="plot",AllowPartialNative=true,
    },entries)
    local roundtrip=api.RestoreNativeResponse(partial,entries)
    assert(not partialFail and roundtrip:find("### Before",1,true) and roundtrip:find("### After",1,true) and roundtrip:find("Native UI unavailable",1,true))
    print("PASS a malformed embedded graph retains neighboring lesson sections and diagnostics")

    local testSource="### Mixed $x^2$\n**Before $x^2$ after** and <b>bold</b><br/>\n```\n<div>hi</div>\n```"
    local projection=api.ResponseView.project(testSource,{SpeakerType="ai",RichText=true})
    assert(projection.markdown and projection.math and projection.parts[1].data.kind=="heading")
    local tokens=api.Markdown.mathRuns((api.NativeMath.prepare({{kind="text",text="**Before $x^2$ after**"}})))
    assert(tokens[1].text=="<b>Before</b>" and tokens[3].kind=="math" and tokens[5].text=="<b>after</b>")
    local heading=api.Markdown.mathRuns((api.NativeMath.prepare({{kind="text",text="Mixed $x^2$"}})),true)
    assert(heading[1].text=="<b>Mixed</b>")
    local rendered=api.RenderNativeResponse(Instance.new("Frame"),projection.parts,
        Color3.fromRGB(230,230,230),16,Enum.Font.SourceSans,{
            markdown=true,scope=api.NativeMath.newRenderScope(),
        })
    assert(rendered and #findAll(rendered,function(n) return n:IsA("TextLabel") and n.Text=="<b>Before</b>" end)>0)
    assert(#findAll(rendered,function(n) return n.Name=="ContentPreview" end)==1)
    assert(not api.ResponseView.project(testSource,{SpeakerType="user"}).markdown)
    print("PASS legacy RichText flag, plain-safe tags, Markdown headings, emphasis and math mount together")

    local examples={
        html='<!doctype html><html><body><div>Example</div></body></html>',
        css='body { color: white; background: #000; }',
        javascript='const say = (x) => console.log(x);',
        luau='local label: TextLabel = Instance.new("TextLabel")',
        rust='fn main() { let mut value = 1; println!("{}", value); }',
        cpp='#include <iostream>\nint main() { std::cout << 2; }'
    }
    for expectedLanguage,source in pairs(examples) do
        local text="```\n"..source.."\n```"
        local parts=api.ResponseView.project(text,{SpeakerType="ai",RichText=true}).parts
        local descriptor=api.ContentPreview.fromFence(parts[1].data)
        assert(not descriptor.language and descriptor.content==source.."\n")
        assert(api.Syntax.detect(descriptor.content,descriptor.language)==expectedLanguage,expectedLanguage)
        print("PASS untagged fence reaches auto detection · "..expectedLanguage)
    end
    local title=api.ContentPreview.fromFence(api.Markdown.blocks('~~~python {title="quadratic_plot.py"}\r\n# ไทย\r\n~~~')[1])
    assert(title.title=="quadratic_plot.py" and title.content=="# ไทย\r\n")
    local titleOnly=api.ContentPreview.fromFence(api.Markdown.blocks('~~~{title="Report"}\nline\n~~~')[1])
    assert(titleOnly.title=="Report" and not titleOnly.language)
    local ownBody=api.ContentPreview.fromFence(api.Markdown.blocks('~~~python\n{title="code-data"}\n~~~')[1])
    assert(ownBody.title=="Content Preview" and ownBody.content=='{title="code-data"}\n')
    print("PASS exact opening-fence titles never remove title-like code lines or change CRLF")

    local mountain="Make an interactive native 3D wireframe mountain with orbit camera controls, zoom, and Reset View. Keep the mountain stationary. Do not use a 2D illustration or automatic object motion tracks."
    local mountainsRoute,required,_,scene=api.GetResponseRoute("fresh",mountain)
    assert(mountainsRoute=="Generative" and required and scene.graph and scene.syntheticTerrain and scene.orbitCamera and scene.zoom and scene.resetView and not scene.motion)
    local body
    for source,document in pairs(promptExamples) do
        if document.title=="Wireframe mountain (illustrative)" then body=source end
    end
    local oldDecode=s.HttpService.JSONDecode
    s.HttpService.JSONDecode=function(_,source) return assert(promptExamples[source]) end
    local meta={ChatUIMode="Allow",ExpectsChatUI=true,SceneIntent=scene,NativeResponseEnabled=true}
    local wire="[[ARCSEN_UI:"..body.."]]"
    local spec,_,errorText=api.ResolveUIResponse(wire,nil,meta)
    assert(spec and not errorText and spec.scene3d.graph.kind=="surface" and not spec.scene3d.motions)
    local repair=api.UIRecovery.prepare("[[ARCSEN_UI:{]",nil,meta)
    assert(repair(wire,{finishReason="STOP"}).spec.scene3d.graph.kind=="surface")
    s.HttpService.JSONDecode=oldDecode
    print("PASS stationary mountain validates a graph surface, camera controls and strict recovery replacement")

    local mathOnly=api.ResponseView.project([=[$\unknown{x}$ followed by $x^2$]=],{SpeakerType="ai"})
    assert(mathOnly.math and mathOnly.parts[1].text==[=[$\unknown{x}$]=] and mathOnly.parts[#mathOnly.parts].kind=="math-warning")
    print("PASS unsupported math preserves original source and gives an independent warning")
    api.ChatPreferences,api.ChatUIMode=preferences,permission
end

do
    local api=loc.API
    local saved=api.ChatPreferences
    api.ChatPreferences={NewAIResponse=true}
    local raw
    for source,document in pairs(nativeExamples) do
        if document.title=="Quadratic coefficients" then raw=source end
    end
    local oldDecode=s.HttpService.JSONDecode
    s.HttpService.JSONDecode=function(_,source) return assert(nativeExamples[source]) end
    local lesson="### Quadratic lesson\n**Formula $y=ax^2+bx+c$ with sliders**\n"
        .."[[ARCSEN_NATIVE]]"..raw.."[[/ARCSEN_NATIVE]]"
        ..'\n~~~python {title="quadratic_plot.py"}\nprint("Thai ไทย")\n~~~\n### Conclusion'
    local view=api.ResponseView.project(lesson,{SpeakerType="ai",Native=true})
    assert(view.math and view.markdown and view.native)
    local host=Instance.new("Frame")
    local controlCount=s.UserInputService.InputEnded:Count()
    local root=api.RenderNativeResponse(host,view.parts,Color3.fromRGB(240,240,240),16,Enum.Font.SourceSans,{
        markdown=true,scope=api.NativeMath.newRenderScope(),
    })
    local plots=findAll(root,function(n) return n.Name=="NativeGraphArea" end)
    local previews=findAll(root,function(n) return n.Name=="ContentPreview" end)
    assert(#plots==1 and #previews==1 and plots[1]:FindFirstChild("NativeGraphPlot"))
    assert(#findAll(root,function(n) return n:IsA("TextLabel") and n.Text:find("Conclusion",1,true) end)==1)
    local sliders=findAll(root,function(n) return n.Name=="NativePanelSlider" end)
    assert(#sliders==3)
    for _,slider in ipairs(sliders) do
        local rail=slider._children[1]
        rail.AbsoluteSize=Vector2.new(100,6); rail.AbsolutePosition=Vector2.new(20,30)
        local input={UserInputType=Enum.UserInputType.Touch,Position={X=120,Y=30}}
        slider.InputBegan:Fire(input)
        s.UserInputService.InputEnded:Fire(input)
    end
    for _,id in ipairs({"a","b","c"}) do
        assert(#findAll(root,function(n) return n:IsA("TextLabel") and n.Text:find(id..": 2",1,true)==1 end)==1,id)
    end
    local reset=assert(findAll(root,function(n) return n:IsA("TextButton") and n.Text=="Reset coefficients" end)[1])
    reset.Activated:Fire()
    assert(#findAll(root,function(n) return n:IsA("TextLabel") and n.Text:find("b: 0",1,true)==1 end)==1)
    host:Destroy()
    assert(s.UserInputService.InputEnded:Count()==controlCount)
    s.HttpService.JSONDecode=oldDecode
    api.ChatPreferences=saved
    print("PASS full quadratic lesson mounts with three working sliders, reset, preview and cleanup")
end
