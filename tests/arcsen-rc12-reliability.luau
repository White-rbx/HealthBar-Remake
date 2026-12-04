do
    local api=loc.API
    local old=api.ChatPreferences
    api.ChatPreferences={NewAIResponse=true}
    api.ChatUIMode="Allow"
    local function route(request, id)
        local r,required,gen,scene,intent=api.GetResponseRoute(id or "rc12",request)
        local prompt,parts,profile=api.BuildSystemPrompt(id or "rc12",request,r,gen,scene,intent)
        return r,intent,profile,#prompt,parts,prompt
    end
    for _,request in ipairs({"Hi","🔥🔥","What is 8+2?","8 + 2","อธิบาย Native UI","Create an interactive table, plain text only."}) do
        local r,_,_,size,parts=route(request)
        assert(r=="Standard" and not parts.Native and not parts.Generative,request)
        print("PASS ordinary response has no descriptor guide · "..request)
        print("RC12_PROMPT_BYTES",request,size,"Standard")
    end
    local groups={
        {{"Calculator","Make a calculator","Make a calculator with two numeric inputs and local arithmetic","เครื่องคิดเลข"},"composition","Calculated Panels"},
        {{"Pie chart","Make a pie chart using A=2 and B=3","สร้างกราฟวงกลม"},"","Static Displays"},
        {{"Native UI","Build a Native UI for monitoring project status","สร้าง native ui"},"","Combined"},
        {{"Interactive table","Build an interactive table with local search","ตารางโต้ตอบ"},"","Interactive Tables"},
    }
    for _,group in ipairs(groups) do
        for _,request in ipairs(group[1]) do
            local r,i,p,size,parts,prompt=route(request)
            assert(r=="Native" and (i or "")==group[2] and p==group[3],request..":"..r.."/"..tostring(i).."/"..tostring(p))
            assert(parts.Native and not parts.Generative)
            if p=="Calculated Panels" then assert(prompt:find("Derived:",1,true) and prompt:find("Layout:",1,true)) end
            if p=="Interactive Tables" then assert(prompt:find("Interactive table:",1,true)) end
            print("PASS equivalent intent selects the same Native route and schema · "..request)
            print("RC12_PROMPT_BYTES",request,size,p)
        end
    end
    assert(select(3,route("Make a calculator with a chart"))=="Combined")
    api.ChatData.rc12={Messages={{role="user",text="Make a calculator",uiResponseRoute="Native",uiNativeIntent="composition"},
        {role="assistant",text="a calculator"}}}
    assert(route("Add a reset button to it")=="Native" and select(3,route("Add a reset button to it"))=="Calculated Panels")
    assert(route("Add milk to my shopping list")=="Standard")
    assert(route("โอเค")=="Standard")
    print("PASS contextual revision retains its Native component; acknowledgement and unrelated add requests do not")
    assert(api.GetProviderFinishReason("Gemini",{candidates={{finishReason="MAX_TOKENS"}}})=="MAX_TOKENS")
    assert(api.IsProviderOutputTruncated("Claude","model_context_window_exceeded"))
    assert(api.IsProviderOutputTruncated("OpenAI","length") and not api.IsProviderOutputTruncated("OpenAI","stop"))
    assert(api.IsProviderRefusal(api.GetProviderFinishReason("OpenAI",{choices={{finish_reason="stop",message={refusal="fixture"}}}})))
    assert(api.IsProviderRefusal("SAFETY") and not api.IsProviderRefusal("MAX_TOKENS"))
    print("PASS provider finish adapters distinguish normal completion, truncation and refusal")
    local valid='{"type":"heading","text":"Kept heading"}'
    local decoded=s.HttpService.JSONDecode
    s.HttpService.JSONDecode=function(_,raw)
        if raw==valid then return {type="heading",text="Kept heading"} end
        error("invalid sample")
    end
    local broken="[[ARCSEN_NATIVE]]{\"type\":]"
    local response="Before\n[[ARCSEN_NATIVE]]"..valid.."[[/ARCSEN_NATIVE]]\nMiddle\n"..broken
        .."\n[[/ARCSEN_NATIVE]]\nEnd"
    local raw,protected=api.ProtectNativeResponse(response,{finishReason="MAX_TOKENS",truncated=true})
    local _,prose,fail,issue,partial=api.ResolveUIResponse(raw,{truncated=true},{
        NativeIntent="composition",ResponseRoute="Native",ChatUIMode="Allow",NativeResponseEnabled=true,
    },protected)
    local display=api.RestoreNativeResponse(prose,protected)
    assert(fail and partial and display:find("Kept heading",1,true) and display:find("End",1,true)
        and not display:find(broken,1,true))
    assert(select(5,api.ResolveUIResponse(raw,{truncated=true},{ExpectsChatUI=true,ChatUIMode="Allow"},protected))==false)
    print("PASS truncated Native answer keeps validated components and prose without accepting a partial Generative descriptor")
    local pure,pureParts=api.ProtectNativeResponse(broken,{finishReason="MAX_TOKENS",truncated=true})
    local _,_,_,_,preserve=api.ResolveUIResponse(pure,{truncated=true},{NativeResponseEnabled=true,ChatUIMode="Allow"},pureParts)
    assert(not preserve)
    print("PASS a malformed-only Native response still fails")
    local tail,tailParts=api.ProtectNativeResponse(broken.."\n[[/ARCSEN_NATIVE]]\nKeep this trailing explanation.",
        {finishReason="MAX_TOKENS",truncated=true})
    local _,tailProse,_,_,tailSafe=api.ResolveUIResponse(tail,{truncated=true},{
        NativeIntent="composition",ResponseRoute="Native",ChatUIMode="Allow",NativeResponseEnabled=true,
    },tailParts)
    assert(tailSafe and api.RestoreNativeResponse(tailProse,tailParts):find("Keep this trailing explanation.",1,true))
    print("PASS prose after a broken component survives as display-only text")
    s.HttpService.JSONDecode=decoded
    api.ChatPreferences=old
end

do
    local api=loc.API
    local mount=api.ContentPreview.mount
    api.ContentPreview.mount=function() error("synthetic host failure") end
    local host=Instance.new("Frame")
    local root=api.RenderNativeResponse(host,{{kind="text",text="first prose"},
        {kind="block",data={type="code-block",title="Sample",content="sample"},index=1},
        {kind="text",text="last prose"}},Color3.fromRGB(200,200,200),16,Enum.Font.SourceSans,{})
    api.ContentPreview.mount=mount
    local function has(text)
        return #findAll(root,function(node) return node:IsA("TextLabel") and node.Text:find(text,1,true) end)>0
    end
    assert(has("first prose") and has("last prose") and has("RENDER_ERROR") and not has("synthetic host failure"))
    print("PASS an independent renderer exception leaves surrounding prose and a sanitized diagnostic")
end
