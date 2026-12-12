-- Explicit, caller-owned transport contract. This module has no network or credentials.
-- Host adapters are text-only until an authorized transfer implementation is reviewed.
local Provider={}
Provider.__index=Provider
local errors={
    STRUCTURED_JSON="Provider returned invalid structured JSON.", STRUCTURED_MISMATCH="Provider output did not match the supported structured envelope.", REFUSAL="Provider declined this request.",
    MEMORY_REVIEW="Review historical memory in My Input, then Send again. You can omit memory.", MEMORY_PENDING="Retrieving relevant chats.", MEMORY_UNAVAILABLE="No authorized memory available.", MEMORY_TRANSFER_UNAVAILABLE="Historical transfer unavailable; omit memory to continue.", MEMORY_REVOKED="Memory authorization changed; historical transfer cancelled or omitted on retry.", MEMORY_COMBINATION="Memory cannot be combined with attachment transfer or provider search. Omit memory to continue.",
    LIVE_DISABLED="Live provider disabled. Check authorized server, guardian and billing approvals; no fixture substitution.",
    MODEL_UNAVAILABLE="No approved discovered model. Check backend catalogue and provider account access.",
    SESSION_EXPIRED="Live QA session expired or revoked. Reopen the authorized host.",
    DUPLICATE_REQUEST="Request already accepted by the gateway. Retry manually as a new attempt.",
    UNAVAILABLE="AI provider unavailable.", SEARCH_UNSUPPORTED="Native search is unavailable for this model.", SEARCH_PERMISSION="Review and approve Search in My Input before sending.", QUOTA="Provider quota exhausted.", COST_LIMIT="Host cost limit reached.", UNSUPPORTED_REASONING="Selected model does not support this reasoning level.",
    UNSUPPORTED_ATTACHMENTS="Attachment transfer is unavailable for this provider.",
    ATTACHMENT_SELECTION_PENDING="Finish or cancel file selection before sending.",
    BUSY="Provider concurrency limit reached. Draft kept.",
    RATE_LIMIT="Provider rate limit reached. Retry manually.", DENIED="Provider denied the request.",
    TRANSPORT_ERROR="Provider request failed.", TIMEOUT="Request timed out.", CANCELLED="Request cancelled.",
    INVALID_RESPONSE="Provider returned invalid or oversized text.", INCOMPLETE_RESPONSE="Provider response was incomplete or unsupported.", CONTEXT_TOO_LARGE="Message exceeds the selected model's context budget.",
    INVALID_CONTEXT="Could not construct the request context.", STORAGE_LIMIT="Response could not be stored safely.",
    INVALID_REQUEST="Request is invalid.", POLICY="Chat is read-only.", NO_RETRY="No eligible request to retry.",
    ACTIVE="This chat already has a generating request.", SNAPSHOT_LIMIT="Request memory budget reached. Draft kept.",
}
function Provider.message(code) return errors[code] or errors.TRANSPORT_ERROR end
function Provider.errorCode(code)
    if type(code)=="string" and errors[code] then return code end
    return "TRANSPORT_ERROR" -- do not display arbitrary provider payload, stack or credentials
end
local levels={Off=true,Medium=true,High=true}
local function bounded(n,default,min,max)
    if n==nil then return default end
    if type(n)~="number" or n~=n or n%1~=0 or n<min or n>max then return nil end
    return n
end
local function validId(s) return type(s)=="string" and #s<=80 and s:match("^[%w_.:/%-]+$")~=nil end
function Provider.new(config)
    if config==nil then return nil,"UNAVAILABLE" end
    if type(config)~="table" or (config.kind~="host" and config.kind~="fixture")
        or not validId(config.id) or type(config.transport)~="table" or type(config.transport.start)~="function"
        or type(config.models)~="table" or (config.kind=="host" and type(config.authorize)~="function") then return nil,"INVALID_REQUEST" end
    -- Fixture designation is explicit, never inferred from a successful callback.
    local models,modelOrder={},{}
    local structuredAllowed=config.kind=="fixture" or config.structuredBoundary==true
    local searchAllowed=config.kind=="fixture" or config.searchBoundary==true and type(config.validateSearchDestination)=="function"
    for _,m in ipairs(config.models) do
        if #modelOrder>=32 or type(m)~="table" or not validId(m.id) or models[m.id] then return nil,"INVALID_REQUEST" end
        local reasoning={Off=true}
        if m.reasoning~=nil and type(m.reasoning)~="table" then return nil,"INVALID_REQUEST" end
        if type(m.reasoning)=="table" then
            for _,level in ipairs(m.reasoning) do if levels[level] then reasoning[level]=true else return nil,"INVALID_REQUEST" end end
        end
        local contextBytes=bounded(m.contextBytes,49152,1024,65536)
        local maxMessages=bounded(m.maxMessages,200,1,200)
        local maxOutputBytes=bounded(m.maxOutputBytes,32768,1,32768)
        if not contextBytes or not maxMessages or not maxOutputBytes then return nil,"INVALID_REQUEST" end
        if m.structuredOutput~=nil and (m.structuredOutput~="arcsen-v1" or not structuredAllowed) then return nil,"INVALID_REQUEST" end
        models[m.id]={id=m.id,structuredOutput=m.structuredOutput,reasoning=reasoning,contextBytes=contextBytes,
            maxMessages=maxMessages,maxOutputBytes=maxOutputBytes,
            attachments=config.kind=="fixture" and m.attachments==true,search=searchAllowed and m.search==true and type(m.searchEndpoint)=="string",searchEndpoint=m.searchEndpoint}
        table.insert(modelOrder,m.id)
    end
    local maxConcurrent=bounded(config.maxConcurrent,1,1,4)
    local timeout=bounded(config.timeout,60,1,180)
    if not models[config.defaultModel] or not maxConcurrent or not timeout then return nil,"INVALID_REQUEST" end
    return setmetatable({id=config.id,kind=config.kind,transport={start=config.transport.start},models=models,
        modelOrder=modelOrder,defaultModel=config.defaultModel,
        authorize=config.authorize,validateSearchDestination=config.validateSearchDestination,maxConcurrent=maxConcurrent,timeout=timeout,
        gateway=config.kind=="host" and config.gateway==true},Provider)
end
function Provider:capabilities(model)
    local m=self.models[model]
    if not m then return nil end
    local levelsOut={}
    for _,level in ipairs({"Off","Medium","High"}) do if m.reasoning[level] then table.insert(levelsOut,level) end end
    return {provider=self.id,kind=self.kind,model=m.id,gateway=self.gateway,reasoning=levelsOut,attachments=m.attachments,search=m.search==true,structuredOutput=m.structuredOutput,
        contextBytes=m.contextBytes,maxMessages=m.maxMessages,maxOutputBytes=m.maxOutputBytes,maxConcurrent=self.maxConcurrent}
end
function Provider:check(model,reasoning,attachmentCount)
    local m=self.models[model]
    if not m then return nil,"INVALID_REQUEST" end
    if not m.reasoning[reasoning] then return nil,"UNSUPPORTED_REASONING" end
    if attachmentCount>0 and not m.attachments then return nil,"UNSUPPORTED_ATTACHMENTS" end
    return m
end
function Provider:authorized(metadata)
    if self.kind=="fixture" then return true end
    local ok,allowed,code=pcall(self.authorize,metadata)
    if ok and allowed==true then return true end
    return false,self.gateway and Provider.errorCode(code or "DENIED") or "DENIED"
end
function Provider:searchDestination(endpoint,model)
    if self.kind=="fixture"then return true end
    if type(self.validateSearchDestination)~="function"then return false end
    local ok,allowed=pcall(self.validateSearchDestination,endpoint,model);return ok and allowed==true
end
function Provider.usage(raw)
    if type(raw)~="table" then return nil end
    local out={}
    for _,key in ipairs({"inputTokens","outputTokens","totalTokens","reasoningTokens","latencyMs"}) do
        local value=raw[key];local cap=key=="latencyMs" and 300000 or 10000000
        if type(value)=="number" and value==value and value%1==0 and value>=0 and value<=cap then out[key]=value end
    end
    return next(out) and out or nil
end
function Provider:validResponse(value,model)
    return type(value)=="string" and #value<=model.maxOutputBytes and utf8.len(value)~=nil and value:match("%S")~=nil
end
return Provider
