-- Per-chat request ownership, bounded retry snapshots, and terminal-state guards.
local Provider=if script then require(script.Parent.Parent.Providers.Provider) else require("../Providers/Provider")
local Context=if script then require(script.Parent.Context) else require("./Context")
local Grounding=if script then require(script.Parent.Parent.Providers.Grounding) else require("../Providers/Grounding")
local Attachments=if script then require(script.Parent.Attachments) else require("./Attachments")
local Memory=if script then require(script.Parent.Parent.Memory.Memory) else require("../Memory/Memory")
local Recall=if script then require(script.Parent.Parent.Memory.MemoryRetrieval) else require("../Memory/MemoryRetrieval")
local Engine={}
Engine.__index=Engine
Engine.MAX_SNAPSHOT_BYTES=4*1024*1024
local function dispose(fn) if type(fn)=="function" then pcall(fn) end end
local function clonePayload(payload)
    local out=table.clone(payload)
    out.messages={}; for _,m in ipairs(payload.messages) do table.insert(out.messages,table.clone(m)) end
    out.attachments={}; for _,f in ipairs(payload.attachments) do table.insert(out.attachments,table.clone(f)) end
    return out
end
function Engine.new(state,attachments,config,scheduler,changed,memoryOptions)
    local provider,code=Provider.new(config)
    local self=setmetatable({state=state,attachments=attachments,provider=provider,providerError=code,
        model=provider and provider.defaultModel or nil,scheduler=scheduler,changed=changed,
        records={},active=0,nextId=state.requestSequence or 0,snapshotBytes=0,notificationErrors=0,dead=false},Engine)
    self.memory=Memory.new(state,scheduler,memoryOptions,function(id) self:_notify(id,"memory") end)
    self.memory.revoked=function()
        for _,r in pairs(self.records) do if r.memory then self:_finish(r,"cancelled","MEMORY_REVOKED") end end
    end
    return self
end
function Engine:capabilities()
    return self.provider and self.provider:capabilities(self.model) or nil
end
function Engine:setModel(model)
    if self.dead or not self.provider or not self.provider.models[model] then return false,"INVALID_REQUEST" end
    if self.model~=model then self.memory:invalidate() end
    self.model=model; return true
end
function Engine:status(id)
    local r=self.records[id]
    if not r then return {state=self.provider and "idle" or "unavailable",retryable=false,memory=self.memory:status(id)} end
    return {state=r.state,requestId=r.requestId,turnId=r.turnId,attempt=r.attempt,
        memory=self.memory:status(id) or r.memoryStatus,structuredOutput=r.structuredOutput,code=r.code,provider=r.providerId,model=r.model,fixture=r.fixture==true,
        startedAt=r.startedAt,finishedAt=r.finishedAt,usage=r.usage and table.clone(r.usage),retryable=r.payload~=nil and r.state~="generating"}
end
function Engine:_notify(id,event)
    if self.changed and not self.dead then
        local ok=pcall(self.changed,id,event,self:status(id))
        if not ok then self.notificationErrors+=1 end
    end
end
function Engine:_current(r)
    return not self.dead and self.records[r.chatId]==r and r.state=="generating"
end
function Engine:_free(r)
    if r and r.payload then self.snapshotBytes-=r.cost; r.payload=nil; r.cost=0 end
end
function Engine:_now()
    return self.scheduler and self.scheduler.now and self.scheduler.now() or os.clock()
end
function Engine:_finish(r,state,code,response,metrics)
    if not self:_current(r) then return false end
    if state=="completed" and (not self.memory:owned() or self.state.readOnly or self.sandbox and not self.sandbox:effective("AI")) then state="cancelled";code="DENIED" end
    if state=="completed" and r.searchToken and not self.sandbox:valid(r.searchToken) then state="failed";code="DENIED" end
    if r.memory and not self.memory:valid(r.memory.review,true) and state=="completed" then state="cancelled";code="MEMORY_REVOKED" end
    -- Invalidate ownership first: cancel/dispose callbacks can be synchronous.
    r.state=state; r.code=code; r.finishedAt=self:_now()
    self.active-=1
    local timer,cancel=r.timer,r.cancel; r.timer=nil; r.cancel=nil
    dispose(timer); dispose(cancel)
    if r.searchToken and self.sandbox then self.sandbox:finish(r.searchToken);r.searchToken=nil end
    if state=="completed" and (self.dead or self.records[r.chatId]~=r or not self.state.chats[r.chatId] or not self.memory:owned()) then
        r.state="cancelled";r.code="DENIED";state="cancelled"
    end
    if state=="completed" then
        if self.provider.gateway then r.usage=Provider.usage(metrics) end
        local model=self.provider.models[r.model]
        if r.payload and r.payload.searchMode then response=Grounding.render(response,model.maxOutputBytes,r.fixture) end
        if not self.provider:validResponse(response,model) then
            r.state="failed"; r.code="INVALID_RESPONSE"
        else
            local safe,ok=pcall(self.state.append,self.state,r.chatId,"assistant",response,false,{fixture=r.fixture,requestId=r.requestId,replyToTurn=r.turnId,attempt=r.attempt,memoryRefs=r.memoryRefs})
            if not safe or not ok then r.state="failed"; r.code="STORAGE_LIMIT" end
        end
        if r.state=="completed" then self:_free(r) end
    end
    r.memory=nil;r.memoryRefs=nil
    self:_notify(r.chatId,"terminal")
    return true
end
function Engine:_authorize(payload)
    local p=self.provider
    return p:authorized({chatId=payload.chatId,model=payload.model,reasoning=payload.reasoning,
        messageCount=#payload.messages,attachmentCount=#payload.attachments,provider=p.id,searchMode=payload.searchMode,searchEndpoint=payload.searchEndpoint,structuredOutput=payload.structuredOutput})
end
function Engine:_start(id,payload,cost,turnId,attempt,submitted,searchToken,memory,wire,memoryRefs,memoryStatus)
    local old=self.records[id]
    self:_free(old)
    self.nextId+=1; self.state.requestSequence=self.nextId
    local r={chatId=id,requestId="request-"..self.nextId,turnId=turnId,attempt=attempt,
        providerId=self.provider.id,model=payload.model,fixture=self.provider.kind=="fixture",
        state="generating",structuredOutput=payload.structuredOutput,payload=payload,cost=cost,startedAt=self:_now(),searchToken=searchToken,memory=memory,memoryRefs=memoryRefs,memoryStatus=memoryStatus or (memory and "Memory Ready") or (not submitted and old and old.hadMemory and "Retry: historical memory omitted; fresh consent required" or nil),hadMemory=memory~=nil or not submitted and old and old.hadMemory}
    self.records[id]=r; self.snapshotBytes+=cost; self.active+=1
    self:_notify(id,submitted and "submitted" or "retry")
    -- Protect against synchronous re-entrant cancellation before the transport starts.
    if not self:_current(r) then return true end
    if searchToken and not self.sandbox:valid(searchToken) then self:_finish(r,"failed","DENIED");return true end
    local ok,timer=pcall(self.scheduler.after,self.provider.timeout,function()
        self:_finish(r,"timed_out","TIMEOUT")
    end)
    if not ok or type(timer)~="function" then self:_finish(r,"failed","TRANSPORT_ERROR"); return true end
    if not self:_current(r) then dispose(timer); return true end
    r.timer=timer
    if memory and not self.memory:permit(memory,self.provider.id,payload.model,r.requestId,true) then self:_finish(r,"failed","MEMORY_REVOKED");return true end
    if not self:_current(r) then return true end
    if not self.memory:owned() or self.state.readOnly or self.sandbox and not self.sandbox:effective("AI") then self:_finish(r,"cancelled","DENIED");return true end
    local sent=clonePayload(wire or payload); sent.requestId=r.requestId; sent.attempt=attempt
    -- Only after the existing explicit review and per-request permit succeeded.
    -- Never store this proof in retry snapshots or conversation history.
    if memory and self.provider.gateway then
        local excerpts={}
        for _,entry in ipairs(memory.entries) do table.insert(excerpts,entry.text) end
        sent.memoryConsent={reviewId=memory.review.id,provider=self.provider.id,model=payload.model,
            chatId=id,requestId=r.requestId,purpose="answer current request with selected historical evidence",excerpts=excerpts}
    end
    local callbacks={
        success=function(value,metrics) self:_finish(r,"completed",nil,value,metrics) end,
        failure=function(code) self:_finish(r,"failed",Provider.errorCode(code)) end,
    }
    -- Trusted transport must be nonblocking and return an idempotent disposer.
    -- A synchronous callback is allowed; its returned handle is still disposed.
    local started,handle=pcall(self.provider.transport.start,sent,callbacks)
    if not self:_current(r) then dispose(handle)
    elseif not started or type(handle)~="function" then self:_finish(r,"failed","TRANSPORT_ERROR")
    else r.cancel=handle end
    return true
end
function Engine:_preflight(id)
    if self.dead or self.state.readOnly or not self.memory:owned() then return nil,"POLICY" end
    local chat=self.state.chats[id]
    if not chat then return nil,"INVALID_REQUEST" end
    local existing=self.records[id]
    if existing and existing.state=="generating" then return nil,"ACTIVE" end
    if self.sandbox and not self.sandbox:effective("AI") then return nil,"DENIED" end
    if not self.provider or not self.scheduler or type(self.scheduler.after)~="function" then return nil,"UNAVAILABLE" end
    if self.active>=self.provider.maxConcurrent then return nil,"BUSY" end
    return chat
end
function Engine:_searchPlan(chat,model)
    local mode=chat.searchMode or "Off"
    if mode=="Off" then return nil end
    if mode=="Auto" and not chat.draft:lower():find("search",1,true) and not chat.draft:lower():find("look up",1,true) then return nil end
    if not model or not model.search then if mode=="Auto" then return nil end;return nil,"SEARCH_UNSUPPORTED" end
    local ordinal=table.find(self.provider.modelOrder,model.id) or 0
    return {searchMode=mode,searchEndpoint=model.searchEndpoint,searchIdentity="search-"..chat.revision.."-"..ordinal.."-"..mode}
end
function Engine:searchReview(id,retry)
    local chat=self.state.chats[id];if not chat or not self.sandbox or not self.provider then return nil,"SEARCH_UNSUPPORTED" end
    local plan,why
    if retry then local r=self.records[id];plan=r and r.payload and r.payload.searchMode and r.payload
    else plan,why=self:_searchPlan(chat,self.provider.models[self.model]) end
    if not plan then return nil,why or "SEARCH_UNSUPPORTED" end
    return self.sandbox:request(id,"provider-search",plan.searchEndpoint,plan.searchIdentity)
end
function Engine:_searchToken(id,payload)
    if not payload.searchMode then return false end
    if not self.sandbox or #payload.attachments>0 then return nil,"SEARCH_PERMISSION" end
    for _,m in ipairs(payload.messages) do if Attachments.sensitive(m.content) then return nil,"DENIED" end end
    local grant=self.sandbox:find(id,"provider-search",payload.searchEndpoint,payload.searchIdentity)
    if not grant then return nil,"SEARCH_PERMISSION" end
    local token,why=self.sandbox:begin(id,"provider-search",payload.searchEndpoint,payload.searchIdentity,grant,function()self:cancel(id)end)
    if not token then return nil,why end
    if not self.provider:searchDestination(payload.searchEndpoint,payload.model) or not self.sandbox:valid(token)then self.sandbox:finish(token);return nil,"DENIED"end
    return token
end
function Engine:memoryReview(id)
    if self.dead or self.state.readOnly or self.records[id] and self.records[id].state=="generating" then return false,"ACTIVE" end
    return self.memory:begin(id,self.provider and self.provider.id,self.model,self.provider and self.provider.kind)
end
function Engine:submit(id)
    local chat,code=self:_preflight(id)
    if not chat then return false,code end
    if self.attachments.job and self.attachments.job.chatId==id then return false,"ATTACHMENT_SELECTION_PENDING" end
    local attachments,attachCode=self.attachments:snapshot(id)
    if not attachments then return false,attachCode end
    local model,err=self.provider:check(self.model,chat.reasoning,#attachments)
    if not model then return false,err end
    local plan,searchError=self:_searchPlan(chat,model);if searchError then return false,searchError end
    local intent,global=self.memory:plan(id)
    local memory
    if intent or global then
        local why
        memory,why=self.memory:take(id,self.provider.id,model.id)
        if why then
            if not self.memory.jobs[id] and not self.memory:review(id) then self:memoryReview(id) end
            return false,"MEMORY_REVIEW"
        end
    end
    local ctx,ctxErr=Context.build(chat,chat.draft,model,self.provider.kind=="fixture",self.state.settings,nil,not plan and #attachments==0 and chat.reasoning=="Off")
    if not ctx then return false,ctxErr end
    local payload={chatId=id,provider=self.provider.id,model=model.id,reasoning=chat.reasoning,
        instruction=ctx.instruction,structuredOutput=ctx.structuredOutput,messages=ctx.messages,sessionHasPriorTurns=ctx.sessionHasPriorTurns,
        priorTurnCount=ctx.priorTurnCount,continuity=ctx.continuity,historyMissing=ctx.historyMissing,contextTruncated=ctx.contextTruncated,
        attachments=attachments,maxOutputBytes=model.maxOutputBytes}
    if plan then for k,v in pairs(plan)do payload[k]=v end end
    local wire,refs,memoryStatus
    if memory then
        local enriched,why=Context.withMemory(ctx,model,memory)
        if not enriched then return false,why end
        if enriched.memoryBytes>0 then
            wire=table.clone(payload);wire.messages=enriched.messages;wire.instruction=enriched.instruction;refs=enriched.memoryRefs;memory.entries=enriched.memoryEntries
            memoryStatus=(enriched.memoryOmitted+memory.omitted>0) and "Memory partially included (context limit)" or "Memory Ready"
            -- Never combine memory with provider-native search or attachment transfer.
            if plan or #attachments>0 then return false,"MEMORY_COMBINATION" end
        else memory=nil;memoryStatus="Memory omitted (context limit)" end
    elseif intent or global then memoryStatus="Memory omitted or unavailable"
    elseif Recall.intent(chat.draft,chat,false) then memoryStatus="Memory unavailable under current privacy settings" end
    local cost=ctx.estimatedBytes
    for _,file in ipairs(attachments) do cost+=file.size+256 end
    if cost>model.contextBytes then return false,"CONTEXT_TOO_LARGE" end
    local old=self.records[id]
    if self.snapshotBytes-(old and old.cost or 0)+cost>self.MAX_SNAPSHOT_BYTES then return false,"SNAPSHOT_LIMIT" end
    local turnCount=chat.eligibleTurnCount
    local messageCount=#chat.messages
    local authorized,authCode=self:_authorize(wire or payload)
    if not authorized then return false,authCode or "DENIED" end
    -- Authorization may be provided by a host; recheck the immutable draft and active ownership.
    local current,again=self:_preflight(id)
    if not current then return false,again end
    if current.draft~=ctx.messages[#ctx.messages].content or current.reasoning~=payload.reasoning
        or self.model~=payload.model or current.eligibleTurnCount~=turnCount or #current.messages~=messageCount then return false,"INVALID_REQUEST" end
    if self.attachments.job and self.attachments.job.chatId==id then return false,"ATTACHMENT_SELECTION_PENDING" end
    local latest=self.attachments:snapshot(id)
    if not latest or #latest~=#attachments then return false,"INVALID_REQUEST" end
    for i,f in ipairs(latest) do if f.id~=attachments[i].id or f.content~=attachments[i].content then return false,"INVALID_REQUEST" end end
    if memory and not self.memory:valid(memory.review,false) then return false,"MEMORY_REVIEW" end
    local searchToken,searchWhy=self:_searchToken(id,payload);if searchToken==nil then return false,searchWhy end
    if memory and not self.memory:valid(memory.review,false) then if searchToken then self.sandbox:finish(searchToken) end;return false,"MEMORY_REVIEW" end
    local ok,user=self.state:append(id,"user",current.draft,true,{attachments=attachments})
    if not ok then if searchToken then self.sandbox:finish(searchToken) end;return false,"STORAGE_LIMIT" end
    self.attachments:consume(id,attachments)
    self.memory:cancel(id,true)
    self:_start(id,payload,cost,user.id,1,true,searchToken,memory,wire,refs,memoryStatus)
    return true,user
end
function Engine:cancel(id)
    if self.memory.jobs[id] or self.memory.reviews[id] then self.memory:cancel(id);return true end
    local r=self.records[id]
    if not r or not self:_current(r) then return false,"INVALID_REQUEST" end
    self:_finish(r,"cancelled","CANCELLED")
    return true
end
function Engine:retry(id)
    local chat,code=self:_preflight(id)
    if not chat then return false,code end
    local r=self.records[id]
    if not r or not r.payload or r.providerId~=self.provider.id then return false,"NO_RETRY" end
    self.memory:cancel(id,true)
    local payload=r.payload
    local model,err=self.provider:check(payload.model,payload.reasoning,#payload.attachments)
    if not model then return false,err end
    local authorized,authCode=self:_authorize(payload)
    if not authorized then return false,authCode or "DENIED" end
    local current,again=self:_preflight(id)
    if not current then return false,again end
    if self.records[id]~=r or r.payload~=payload then return false,"NO_RETRY" end
    -- Retried context and reasoning are exactly the original accepted request,
    -- independent of later messages, selected model, draft or active chat.
    local searchToken,why=self:_searchToken(id,payload);if searchToken==nil then return false,why end
    return self:_start(id,payload,r.cost,r.turnId,r.attempt+1,false,searchToken)
end
function Engine:discardRetry(id)
    local r=self.records[id]
    if not r or r.state=="generating" then return false,"NO_RETRY" end
    self:_free(r); self:_notify(id,"discarded"); return true
end
-- A confirmed chat deletion invalidates request ownership before releasing transport.
function Engine:removeChat(id)
    self.memory:cancel(id,true)
    local r=self.records[id]
    self.records[id]=nil
    if not r then return end
    if r.state=="generating" then self.active-=1; r.state="cancelled" end
    dispose(r.timer); dispose(r.cancel); r.timer=nil; r.cancel=nil; if r.searchToken and self.sandbox then self.sandbox:finish(r.searchToken) end;self:_free(r)
end
function Engine:destroy()
    if self.dead then return end
    self.memory:destroy()
    self.dead=true
    for _,r in pairs(self.records) do
        if r.state=="generating" then r.state="cancelled" end
        dispose(r.timer); dispose(r.cancel); r.timer=nil; r.cancel=nil
        self:_free(r)
    end
    table.clear(self.records); self.active=0; self.snapshotBytes=0; self.changed=nil; self.provider=nil
end
return Engine
