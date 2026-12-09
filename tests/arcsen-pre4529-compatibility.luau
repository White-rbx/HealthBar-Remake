do
    local api=loc.API
    local original=api.ChatPreferences
    local decode=s.HttpService.JSONDecode
    local descriptor
    for raw,document in pairs(nativeExamples) do
        if document.title=="Example" and document.type=="code-block" then descriptor=raw end
    end
    s.HttpService.JSONDecode=function(_,raw) return assert(nativeExamples[raw]) end
    local source="### History fixture\n**Thai ไทย** $x^2$\n~~~html\n<div>literal</div>\n~~~"
        .."\n[[ARCSEN_NATIVE]]"..descriptor.."[[/ARCSEN_NATIVE]]\nConclusion"
    local history={role="assistant",text=source,richText=false}
    local function project()
        local prefs=api.ChatPreferences
        return api.ResponseView.project(history.text,{SpeakerType="ai",Native=prefs.NewAIResponse,RichText=history.richText})
    end
    for mask=0,7 do
        local native=mask%2==1
        local markdown=math.floor(mask/2)%2==1
        local mathematics=math.floor(mask/4)%2==1
        local saved={NewAIResponse=native,MarkdownRendering=markdown,MathRendering=mathematics,Preview={Theme="Dracula",Wrap=true}}
        api.ChatPreferences=api.NormalizeChatPreferences(saved)
        local view=project()
        assert((view.native==true)==native and (view.markdown==true)==markdown and (view.math==true)==mathematics)
        api.ChatPreferences=api.NormalizeChatPreferences(api.ChatPreferences)
        local reopened=project()
        assert(history.text==source and #view.parts==#reopened.parts)
        assert(api.ChatPreferences.Preview.Theme=="Dracula" and api.ChatPreferences.Preview.Wrap)
        print("PASS stored response compatibility for Native/Markdown/Math mask "..mask)
    end
    local defaults=api.NormalizeChatPreferences({})
    assert(not defaults.NewAIResponse and defaults.MarkdownRendering and defaults.MathRendering and defaults.JSONRecovery==0)
    assert(defaults.Preview.Theme=="Arcsen Default" and defaults.Preview.Height=="300 px" and defaults.ErrorDetail=="Standard")
    local invalid=api.NormalizeChatPreferences({JSONRecovery=99,ErrorDetail="Unknown",Preview={Height="4000",Detection="Invalid"}})
    assert(invalid.JSONRecovery==0 and invalid.ErrorDetail=="Standard" and invalid.Preview.Height=="300 px" and invalid.Preview.Detection=="Auto Detect")
    print("PASS default and legacy preference migrations preserve the existing opt-in boundaries")

    api.ChatPreferences=api.NormalizeChatPreferences({NewAIResponse=true,Rendering={Quality="Low",Budget="Lite"}})
    local callbacks=s.UserInputService.InputEnded:Count()
    local host=Instance.new("Frame")
    for turn=1,30 do
        local view=project()
        local mounted=api.RenderNativeResponse(host,view.parts,Color3.fromRGB(245,245,245),16,Enum.Font.SourceSans,{
            markdown=view.markdown,scope=api.NativeMath.newRenderScope(),
        })
        assert(mounted and #host:GetChildren()==1)
        assert(#findAll(mounted,function(n) return n.Name=="ContentPreview" end)==2)
        mounted:Destroy()
        assert(#host:GetChildren()==0)
        assert(history.text==source and s.UserInputService.InputEnded:Count()==callbacks)
        if turn%10==0 then api.ChatPreferences.Preview.Theme="Monokai" end
    end
    assert(history.text==source and #host:GetChildren()==0)
    print("PASS thirty bounded mock mounts release their owned roots and keep archived source across theme changes")

    local meta={RecoveryLimit=3,ChatUIMode="Allow"}
    local clean="~~~json\n[[ARCSEN_UI:{malformed]]\n~~~"
    local _,output,failure=api.ResolveUIResponse(clean,nil,meta)
    assert(not failure and output==clean and api.UIRecovery.prepare(clean,nil,meta)==nil)
    local _,reopenedFailure=api.ParseNativeResponse("Plain response composed after cancelled recovery")
    assert(not reopenedFailure)
    print("PASS display-only examples cannot acquire a recovery job or contaminate the next response")
    api.ChatPreferences=original
    s.HttpService.JSONDecode=decode
end
