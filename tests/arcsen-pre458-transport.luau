do
    local api=loc.API
    local trace=api.GenerationTrace
    local response={choices={{message={content="Fixture"},finish_reason="stop"}},usage={}}
    local sends,encodes=0,0
    local lastBody
    local config={Model="test",APIKey="synthetic no network",Token=100,Temperature=0.5}
    api.ProviderByModel={test="OpenAI"}
    api.GetModelMaxTokens=function() return 1000 end
    api.GetTemperatureMax=function() return 2 end
    api.SupportsRequestTemperature=function() return true end
    api.RecordDailyTokenUsage=function() end
    api.GetAttachmentInfo=function(path)
        if path=="synthetic.png" then return "image","image/png" end
        if path=="synthetic.pdf" then return "document","application/pdf" end
    end
    s.HttpService.UrlEncode=function(_,value) return value end
    s.HttpService.JSONEncode=function(_,value)
        encodes+=1
        assert(api.ValidateProviderPayload(value))
        lastBody=value
        return "mock outbound object"
    end
    s.HttpService.JSONDecode=function(_,value) assert(value=="mock response object"); return response end
    api.SendHTTP=function(_,_,_,payload)
        assert(payload=="mock outbound object")
        sends+=1
        return "mock response object"
    end
    local thai="วาดภาพปราสาทบนภูเขาในช่วงพระอาทิตย์ตก โดยใช้รูปทรง เส้น สี และ Gradient ด้วย Image by Layout ไม่ใช้ภาพจากอินเทอร์เน็ตหรือสคริปต์"
    local dashboard='[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"Dashboard","states":[],"layout":{"type":"group","children":[{"type":"text","label":"Synthetic"}]}}[[/ARCSEN_NATIVE]]'
    local cyclic={}; cyclic.self=cyclic
    local history={Messages={{role="user",text="Make a dashboard"},{role="assistant",text=dashboard,uiComponent=cyclic,connection=function() end},{role="user",text=thai}}}
    local system=api.GetTaskSummary(thai)
    local function check(label,result) verify(label,result) end
    for _,provider in ipairs({"OpenAI","DeepSeek","Claude","Gemini"}) do
        api.ProviderByModel.test=provider
        if provider=="Claude" then response={content={{type="text",text="Fixture"}},stop_reason="end_turn"}
        elseif provider=="Gemini" then response={candidates={{content={parts={{text="Fixture"}}},finishReason="STOP"}}} end
        history.Messages[3].attachments=provider~="DeepSeek" and {{path="synthetic.png",kind="image",mimeType="image/png"}} or nil
        local messages=api.Workspace.context(history,3,api.ComposeUserContent)
        local meta={}
        local reply,info=api.Request(messages,system,config,meta)
        check("strict request succeeds after dashboard using "..provider,reply=="Fixture" and not info.truncated)
        if provider=="Gemini" then
            check("Gemini keeps history and explicit inline part",lastBody.contents[2].parts[1].text==dashboard
                and lastBody.contents[3].parts[2].inline_data.mime_type=="image/png" and utf8.len(lastBody.systemInstruction.parts[1].text))
        else
            local index=provider=="Claude" and 2 or 3
            check(provider.." projects history to JSON text only",lastBody.messages[index].content==dashboard
                and not lastBody.messages[index].uiComponent and not lastBody.messages[index].connection)
            local current=lastBody.messages[index+1].content
            check(provider.." formats following text/attachment",provider=="DeepSeek" and current==thai
                or provider=="OpenAI" and current[1].text==thai and current[2].image_url.url:find("^data:image/png;base64,")
                or provider=="Claude" and current[1].text==thai and current[2].source.media_type=="image/png")
        end
    end
    check("one encode and one transport call per successful inference",sends==4 and encodes==4)
    local invalidSystem=thai:sub(1,177)
    local malformed={diagnosticRetry=true}
    local ok,err=pcall(api.Request,{{role="user",content=thai}},invalidSystem,config,malformed)
    check("old Thai boundary fails locally at the actual Gemini system path",not ok and tostring(err):find("JSON_UTF8",1,true)
        and malformed.diagnosticFailure.path=="$.systemInstruction.parts[1].text" and sends==4 and encodes==4 and not api.RequestBusy)
    local tests={
        {{messages={{role="user",content=math.huge}}},"JSON_NON_FINITE","$.messages[1].content"},
        {{messages={{role="user",content=cyclic}}},"JSON_CYCLE","$.messages[1].content.<field>"},
        {{messages={{role="user",content=function() end}}},"JSON_VALUE_TYPE","$.messages[1].content"},
        {{messages={[1]="x",[3]="y"}},"JSON_SPARSE","$.messages"},
        {{messages={[1]="x",kind="mixed"}},"JSON_MIXED","$.messages"},
        {{messages={{content=setmetatable({}, {})}}},"JSON_RUNTIME_TABLE","$.messages[1].content"},
        {{messages={{content=coroutine.create(function() end)}}},"JSON_VALUE_TYPE","$.messages[1].content"},
        {{messages={[0]="bad"}},"JSON_KEY","$.messages"},
    }
    for _,case in ipairs(tests) do
        local success,issue=api.ValidateProviderPayload(case[1])
        check("bounded payload rejects "..case[2],not success and issue.code==case[2] and issue.path==case[3])
    end
    local issueMeta={}
    ok=pcall(api.Request,{{role="user",content="text",attachments={flag=true}}},system,config,issueMeta)
    check("malformed attachment collection stops before transport",not ok and issueMeta.diagnosticFailure.code=="INVALID_ATTACHMENTS" and sends==4)
    api.SendHTTP=function() sends+=1; error("simulated service 503",0) end
    local transport={}
    ok=pcall(api.Request,{{role="user",content=thai}},system,config,transport)
    check("Gemini transport failure does not auto-resend",not ok and sends==5 and transport.diagnosticStage=="HTTP transport" and not api.RequestBusy)
    api.SendHTTP=function() sends+=1; return "broken" end
    local decoding={}
    ok=pcall(api.Request,{{role="user",content=thai}},system,config,decoding)
    check("provider response decoding is distinct from request encoding",not ok and sends==6
        and decoding.diagnosticFailure.code=="PROVIDER_RESPONSE_JSON" and not api.RequestBusy)
    s.HttpService.JSONEncode=function() error("simulated encoder failure with private details",0) end
    local serialization={}
    ok,err=pcall(api.Request,{{role="user",content=thai}},system,config,serialization)
    check("native encoder errors are sanitized and never sent",not ok and sends==6 and serialization.diagnosticFailure.code=="JSON_ENCODE_FAILED"
        and not tostring(err):find("private details",1,true))
end
