-- Optional text and structured wire adapters for an explicitly authorized, caller-owned transport.
-- No URL, credential, HTTP request, endpoint discovery, or external transfer implementation.
-- The host supplies a nonblocking send(envelope, callbacks) and its own secure authorization.
local Grounding=if script then require(script.Parent.Grounding) else require("./Grounding")
local Structured=if script then require(script.Parent.StructuredOutput) else require("./StructuredOutput")
local Adapters={}
local function integer(value,min,max)
    return type(value)=="number" and value%1==0 and value>=min and value<=max
end
local function validateReasoning(format,value)
    if format=="openai-chat" then return value=="medium" or value=="high" end
    -- Gemini exposes model-specific thinking levels and budgets. Never infer support.
    if type(value)=="table" then
        if value.level=="MEDIUM" or value.level=="HIGH" or value.level=="LOW" or value.level=="MINIMAL" then
            return value.budget==nil
        end
        return value.level==nil and integer(value.budget,0,32768)
    end
    return false
end
local function encode(format,payload,model)
    if payload.structuredOutput~=nil and (payload.structuredOutput~=Structured.VERSION or model.structuredOutput~=Structured.VERSION or payload.reasoning~="Off" or payload.searchMode and payload.searchMode~="Off") then return nil,"INVALID_REQUEST" end
    if #payload.attachments~=0 then return nil,"UNSUPPORTED_ATTACHMENTS" end
    local level=payload.reasoning~="Off" and model.reasoning[payload.reasoning] or nil
    if payload.reasoning~="Off" and not level then return nil,"UNSUPPORTED_REASONING" end
    if format=="openai-chat" then
        local body={model=model.id,messages={{role=model.instructionsRole,content=payload.instruction}},
            max_completion_tokens=model.maxTokens,stream=false,store=false,n=1}
        for _,m in ipairs(payload.messages) do
            table.insert(body.messages,{role=m.role,content=m.content})
        end
        if level then body.reasoning_effort=level end
        if payload.structuredOutput then Structured.apply(format,body) end
        return body
    end
    local body={systemInstruction={parts={{text=payload.instruction}}},contents={},
        generationConfig={maxOutputTokens=model.maxTokens,candidateCount=1}}
    for _,m in ipairs(payload.messages) do
        table.insert(body.contents,{role=m.role=="assistant" and "model" or "user",parts={{text=m.content}}})
    end
    if payload.searchMode and payload.searchMode~="Off" then
        if not model.search then return nil,"SEARCH_UNSUPPORTED" end
        body.tools={{googleSearch={}}}
    end
    if level then
        body.generationConfig.thinkingConfig=level.level and {thinkingLevel=level.level,includeThoughts=false}
            or {thinkingBudget=level.budget,includeThoughts=false}
    end
    if payload.structuredOutput then Structured.apply(format,body) end
    return body
end
local function decode(format,body,limit)
    if type(body)~="table" then return nil,"INVALID_RESPONSE" end
    if format=="openai-chat" then
        local choice=type(body.choices)=="table" and body.choices[1]
        if type(choice)~="table" then return nil,"INVALID_RESPONSE" end
        if choice.finish_reason=="content_filter" then return nil,"DENIED" end
        if choice.finish_reason~="stop" then return nil,"INCOMPLETE_RESPONSE" end
        local m=choice.message
        if type(m)~="table" or m.role~="assistant" or m.tool_calls~=nil or m.function_call~=nil then return nil,"INVALID_RESPONSE" end
        if m.refusal~=nil and type(m.refusal)=="string" and m.refusal~="" then return nil,"REFUSAL" end
        if type(m.content)~="string" or #m.content>limit then return nil,"INVALID_RESPONSE" end
        return m.content
    end
    local candidate=type(body.candidates)=="table" and body.candidates[1]
    if type(candidate)~="table" then return nil,body.promptFeedback and "DENIED" or "INVALID_RESPONSE" end
    if candidate.finishReason=="SAFETY" or candidate.finishReason=="RECITATION" or candidate.finishReason=="BLOCKLIST" or candidate.finishReason=="PROHIBITED_CONTENT" or candidate.finishReason=="SPII" then return nil,"DENIED" end
    if candidate.finishReason~="STOP" then return nil,"INCOMPLETE_RESPONSE" end
    local c=candidate.content
    if type(c)~="table" or c.role~="model" or type(c.parts)~="table" or #c.parts>128 then return nil,"INVALID_RESPONSE" end
    local pieces,total={},0
    for _,part in ipairs(c.parts) do
        if type(part)~="table" or part.functionCall~=nil or part.executableCode~=nil or part.codeExecutionResult~=nil then
            return nil,"INVALID_RESPONSE"
        end
        if part.thought~=true then
            if type(part.text)~="string" then return nil,"INVALID_RESPONSE" end
            total+=#part.text; if total>limit then return nil,"INVALID_RESPONSE" end
            table.insert(pieces,part.text)
        end
    end
    return table.concat(pieces)
end
function Adapters.create(format,options)
    if (format~="openai-chat" and format~="gemini-generate") or type(options)~="table"
        or type(options.send)~="function" or type(options.authorize)~="function" or type(options.models)~="table" then
        return nil,"INVALID_REQUEST"
    end
    local send,authorize=options.send,options.authorize
    local searchAllowed=options.searchBoundary==true and type(options.validateSearchDestination)=="function"
    local maps,models={},{}
    for _,m in ipairs(options.models) do
        if #models>=32 or type(m)~="table" or type(m.id)~="string" or maps[m.id]
            or not integer(m.maxTokens,1,8192) or (m.reasoning~=nil and type(m.reasoning)~="table") then return nil,"INVALID_REQUEST" end
        local role=m.instructionsRole or "system"
        if role~="system" and role~="developer" then return nil,"INVALID_REQUEST" end
        local modes,wire={},{}
        for _,level in ipairs({"Medium","High"}) do
            local setting=m.reasoning and m.reasoning[level]
            if setting~=nil then
                if not validateReasoning(format,setting) then return nil,"INVALID_REQUEST" end
                wire[level]=type(setting)=="table" and table.clone(setting) or setting
                table.insert(modes,level)
            end
        end
        if m.structuredOutput~=nil and (m.structuredOutput~=Structured.VERSION or options.structuredBoundary~=true) then return nil,"INVALID_REQUEST" end
        maps[m.id]={id=m.id,structuredOutput=m.structuredOutput,maxTokens=m.maxTokens,instructionsRole=role,reasoning=wire,search=searchAllowed and format=="gemini-generate" and m.search==true}
        table.insert(models,{id=m.id,structuredOutput=m.structuredOutput,reasoning=modes,contextBytes=m.contextBytes,
            maxMessages=m.maxMessages,maxOutputBytes=m.maxOutputBytes,search=searchAllowed and format=="gemini-generate" and m.search==true,searchEndpoint=m.searchEndpoint})
    end
    if not maps[options.defaultModel] then return nil,"INVALID_REQUEST" end
    return {kind="host",id=options.id or format,defaultModel=options.defaultModel,models=models,
        timeout=options.timeout,maxConcurrent=options.maxConcurrent,authorize=authorize,structuredBoundary=options.structuredBoundary==true,searchBoundary=searchAllowed,validateSearchDestination=options.validateSearchDestination,
        transport={start=function(payload,callbacks)
            local model=maps[payload.model]
            if not model then callbacks.failure("INVALID_REQUEST"); return function() end end
            if payload.searchMode and payload.searchMode~="Off" then
                local ok,allowed=pcall(options.validateSearchDestination,payload.searchEndpoint,model.id)
                if not searchAllowed or not ok or allowed~=true then callbacks.failure("DENIED");return function()end end
            end
            local body,code=encode(format,payload,model)
            if not body then callbacks.failure(code); return function() end end
            -- Envelope routing metadata belongs to the trusted host, not the provider body.
            local envelope={format=format,model=payload.model,body=body,requestId=payload.requestId,searchEndpoint=payload.searchEndpoint}
            local gateway=format=="openai-chat" and options.gatewayBoundary==true
            if gateway and payload.memoryConsent then envelope.memory=payload.memoryConsent end
            return send(envelope,
                {success=function(response,metrics)
                    local ok,text,err=pcall(decode,format,response,payload.maxOutputBytes)
                    if not ok or not text then callbacks.failure(ok and err or "INVALID_RESPONSE")
                    elseif payload.structuredOutput then
                        local converted,why=Structured.extract(text,payload.maxOutputBytes)
                        if converted then callbacks.success(converted,gateway and metrics or nil) else callbacks.failure(why) end
                    else callbacks.success(payload.searchMode and payload.searchMode~="Off" and Grounding.gemini(response,text) or text,gateway and metrics or nil) end
                end,failure=callbacks.failure})
        end}}
end
-- Native private-QA catalogue: only server-discovered, documented and approved profiles.
-- Gemini's existing deterministic contract above is unchanged; there is no live
-- Gemini route in this candidate. Never pass API keys or arbitrary endpoints.
local liveProfiles={["openai:gpt-5.4-mini"]="gpt-5.4-mini",["openai:gpt-5.4-nano"]="gpt-5.4-nano"}
function Adapters.createLive(catalog,bridge)
    if type(catalog)~="table" or catalog.ok~=true or type(catalog.models)~="table" or #catalog.models<1 or #catalog.models>2
        or not integer(catalog.ttlSeconds,30,300) or catalog.maxConcurrent~=1 or type(bridge)~="table"
        or type(bridge.send)~="function" or type(bridge.authorize)~="function" then return nil,"MODEL_UNAVAILABLE" end
    local wireModels,appModels,byId={}, {},{}
    for _,m in ipairs(catalog.models) do
        if type(m)~="table" or not liveProfiles[m.id] or byId[m.id] or m.model~=liveProfiles[m.id]
            or m.format~="openai-chat" or m.off~="none" or not integer(m.maxTokens,128,8192)
            or type(m.reasoning)~="table" or #m.reasoning>2
            or m.structuredOutput~=nil and m.structuredOutput~=Structured.VERSION then return nil,"MODEL_UNAVAILABLE" end
        local reasoning,levels,seen={}, {},{}
        for _,level in ipairs(m.reasoning) do
            if (level~="Medium" and level~="High") or seen[level] then return nil,"MODEL_UNAVAILABLE" end
            seen[level]=true;reasoning[level]=level:lower();table.insert(levels,level)
        end
        local wm={id=m.model,instructionsRole="developer",maxTokens=m.maxTokens,reasoning=reasoning,
            structuredOutput=m.structuredOutput,contextBytes=32768,maxMessages=64,maxOutputBytes=32768}
        byId[m.id]=m.model;table.insert(wireModels,wm)
        table.insert(appModels,{id=m.id,reasoning=levels,structuredOutput=m.structuredOutput,contextBytes=32768,maxMessages=64,maxOutputBytes=32768})
    end
    local adapter,why=Adapters.create("openai-chat",{id="private-qa-openai",defaultModel=wireModels[1].id,models=wireModels,
        structuredBoundary=true,gatewayBoundary=true,maxConcurrent=1,timeout=60,
        authorize=bridge.authorize,send=bridge.send})
    if not adapter then return nil,why end
    return {kind="host",id="private-qa-live",gateway=true,structuredBoundary=true,defaultModel=appModels[1].id,models=appModels,
        maxConcurrent=1,timeout=60,authorize=bridge.authorize,transport={start=function(payload,callbacks)
            local raw=byId[payload.model]
            if not raw then callbacks.failure("MODEL_UNAVAILABLE");return function() end end
            local ok,allowed,code=pcall(bridge.authorize,{model=payload.model})
            if not ok or allowed~=true then callbacks.failure(ok and code or "DENIED");return function() end end
            local routed=table.clone(payload);routed.model=raw
            return adapter.transport.start(routed,callbacks)
        end}}
end
return Adapters
