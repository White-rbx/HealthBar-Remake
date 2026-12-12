-- Review-bound local memory orchestration. No external I/O, no durable consent.
local D=if script then require(script.Parent.MemoryData) else require("./MemoryData")
local R=if script then require(script.Parent.MemoryRetrieval) else require("./MemoryRetrieval")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Visual=if script then require(script.Parent.Parent.IntelligentUI.VisualData) else require("../IntelligentUI/VisualData")
local M={};M.__index=M
local function identity(fn)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn);if ok and type(v)=="string" and #v>0 and #v<=128 then return v end
end
function M.new(state,scheduler,options,notify)
    options=options or {}
    local self=setmetatable({state=state,scheduler=scheduler,notify=notify,account=options.memoryAccount,
        owner=identity(options.memoryAccount),authorize=options.memoryAuthorize,auto=false,jobs={},reviews={},serial=0,dead=false,metrics={peakJobs=0,peakReviews=0}},M)
    state.memoryChanged=function() self:invalidate() end
    state.memoryDraftChanged=function(id) self:cancel(id) end
    return self
end
function M:owned()
    return not self.dead and (not self.account or self.owner~=nil and identity(self.account)==self.owner)
end
function M:emit(id) if self.notify and not self.dead then self.notify(id) end end
function M:cancel(id,quiet)
    local job=self.jobs[id];local had=job or self.reviews[id];self.jobs[id]=nil;self.reviews[id]=nil
    if job and job.timer then pcall(job.timer) end
    if had and not quiet then self:emit(id) end
end
function M:invalidate()
    if self.state.settings.ReferenceChatHistory~="Auto" then self.auto=false end
    local affected={};for id in pairs(self.jobs) do affected[id]=true end;for id in pairs(self.reviews) do affected[id]=true end
    for id in pairs(affected) do self:cancel(id,true) end
    if self.revoked then self.revoked() end
    for id in pairs(affected) do self:emit(id) end
end
function M:setAuto(value)
    if type(value)~="boolean" or not self:owned() or self.state.readOnly or value and self.state.settings.ReferenceChatHistory~="Auto" then return false end
    self:invalidate();self.auto=value;return true
end
function M:plan(id)
    local c=self.state.chats[id]
    if not c or not self:owned() or c.memoryDestination~=true or c.private or c.inaccessible then return nil,false end
    local mode=self.state.settings.ReferenceChatHistory
    local intent=mode~="Off" and R.intent(c.draft,c,mode=="Auto" and self.auto) or nil
    local global=self.state.settings.GlobalMemory==true and #self.state.memorySummary>0
    return intent,global
end
function M:status(id)
    if not self:owned() then return "Memory Unavailable" end
    if self.jobs[id] then return "Retrieving Relevant Chats" end
    local r=self.reviews[id]
    return r and (self:valid(r,false) and r.status or "Memory Unavailable") or nil
end
function M:begin(id,provider,model,kind)
    local c=self.state.chats[id];local intent,global=self:plan(id)
    if not c or (not intent and not global) then return false,"MEMORY_UNAVAILABLE" end
    if self.jobs[id] then return false,"MEMORY_PENDING" end
    local n=0;for _ in pairs(self.jobs) do n+=1 end
    local reviews=0; for key in pairs(self.reviews) do if key~=id then reviews+=1 end end
    if n+reviews>=R.MAX_JOBS then return false,"BUSY" end
    self:cancel(id,true);self.serial+=1
    local r={id=self.serial,chatId=id,revision=c.revision,draft=c.draft,provider=provider,model=model,kind=kind,
        intent=intent~=nil,explicit=intent and intent.explicit,global=global,status="Checking Memory",summary={},rows={},selected={},epoch=self.state.memoryEpoch or 0}
    if global then
        for i,e in ipairs(self.state.memorySummary) do
            if not e.source or D.message(self.state,e.source.chatId,e.source.messageId) then table.insert(r.summary,{index=i,text=e.text,source=e.source and table.clone(e.source)}) end
        end
    end
    local function finish(rows,metrics)
        r.rows=rows;r.metrics=metrics;r.status=(#rows+#r.summary>0) and "Awaiting Authorization" or "Memory Unavailable"
        for i=1,#rows+#r.summary do r.selected[i]=true end
        self.jobs[id]=nil;self.reviews[id]=r
        local count=0;for _ in pairs(self.reviews) do count+=1 end;self.metrics.peakReviews=math.max(self.metrics.peakReviews,count)
        self:emit(id)
    end
    if not intent then finish({}, {scanned=0,ticks=0,candidates=0});return true end
    if not self.scheduler or type(self.scheduler.after)~="function" then return false,"MEMORY_UNAVAILABLE" end
    local job={review=r,scan=R.new(self.state,id,intent,self.state.settings.MaximumReferencedChats)}
    self.jobs[id]=job;self.metrics.peakJobs=math.max(self.metrics.peakJobs,n+1)
    local tick
    local function schedule()
        local fired=false
        local ok,timer=pcall(self.scheduler.after,0.01,function() fired=true;job.timer=nil;tick() end)
        if not ok or type(timer)~="function" then self:cancel(id);return false end
        if fired or self.jobs[id]~=job then pcall(timer) else job.timer=timer end
        return true
    end
    tick=function()
        if self.jobs[id]~=job then return end
        local current=self.state.chats[id]
        if not self:owned() or not current or current.revision~=r.revision or self.state.memoryEpoch~=r.epoch then self:cancel(id);return end
        local rows,metrics=R.step(job.scan)
        if rows then finish(rows,metrics) else schedule() end
    end
    if not schedule() then return false,"MEMORY_UNAVAILABLE" end
    self:emit(id);return true
end
function M:review(id)
    local r=self.reviews[id]
    if not r or not self:valid(r,false) then return nil end
    return {id=r.id,chatId=id,provider=r.provider,model=r.model,status=r.status,rows=Visual.copy(r.rows),summary=Visual.copy(r.summary),selected=table.clone(r.selected),metrics=table.clone(r.metrics)}
end
function M:valid(r,accepted)
    local c=self.state.chats[r.chatId]
    if not self:owned() or not c or c.memoryDestination~=true or c.private or c.inaccessible or self.state.memoryEpoch~=r.epoch then return false end
    if r.intent and (self.state.settings.ReferenceChatHistory=="Off" or not r.explicit and (self.state.settings.ReferenceChatHistory~="Auto" or not self.auto)
        or #r.rows>self.state.settings.MaximumReferencedChats) then return false end
    if r.global and self.state.settings.GlobalMemory~=true then return false end
    if not accepted and (c.revision~=r.revision or c.draft~=r.draft) then return false end
    for i,row in ipairs(r.rows) do if r.selected[i] then
        local m,source=D.message(self.state,row.chatId,row.messageId)
        if not m or source.title~=row.title or m.role~=row.role or m.createdAt~=row.timestamp or m.text:sub(row.start,row.stop)~=row.text then return false end
    end end
    for i,e in ipairs(r.summary) do if r.selected[#r.rows+i] then
        local current=self.state.memorySummary[e.index]
        if not current or current.text~=e.text or e.source and not D.message(self.state,e.source.chatId,e.source.messageId) then return false end
    end end
    return true
end
function M:toggle(id,reviewId,index)
    local r=self.reviews[id]
    if not r or r.id~=reviewId or not self:valid(r,false) or r.status~="Awaiting Authorization" or r.selected[index]==nil then return false end
    r.selected[index]=not r.selected[index];self:emit(id);return true
end
function M:decide(id,reviewId,allow)
    local r=self.reviews[id]
    if not r or r.id~=reviewId or not self:valid(r,false) or type(allow)~="boolean" then return false end
    if r.status~="Awaiting Authorization" and r.status~="Memory Unavailable" then return false end
    if allow and (not r.provider or r.kind~="fixture" and (not self.owner or type(self.authorize)~="function")) then return false,"MEMORY_TRANSFER_UNAVAILABLE" end
    r.status=allow and "Memory Ready" or "Memory Omitted"
    if not allow then table.clear(r.rows);table.clear(r.summary);table.clear(r.selected) end
    self:emit(id);return true
end
function M:take(id,provider,model)
    local r=self.reviews[id]
    if not r or r.provider~=provider or r.model~=model or not self:valid(r,false) then return nil,"MEMORY_REVIEW" end
    if r.status=="Memory Unavailable" or r.status=="Memory Omitted" then return false end
    if r.status~="Memory Ready" then return nil,"MEMORY_REVIEW" end
    local global,cross,refs={}, {},{}
    for i,row in ipairs(r.rows) do if r.selected[i] then
        local item={chatId=row.chatId,messageId=row.messageId,title=row.title,role=row.role,timestamp=row.timestamp,text=row.text}
        table.insert(cross,item);table.insert(refs,{chatId=row.chatId,messageId=row.messageId})
    end end
    for i,row in ipairs(r.summary) do if r.selected[#r.rows+i] then table.insert(global,{text=row.text,source=row.source}) end end
    if #global+#cross==0 then return false end
    local entries={};local used=0;local selectedCount=#global+#cross
    -- Individually encoded records allow exact context budgeting and provenance for only included rows.
    for _,pair in ipairs({{label="Fallible saved summary",items=global},{label="Exact historical excerpt",items=cross}}) do
        for _,item in ipairs(pair.items) do
            local encoded=Json.encode(item)
            if encoded and used+#encoded+80<=D.MAX_CONTEXT then
                local entry={text=pair.label..": "..encoded,ref=pair.items==cross and {chatId=item.chatId,messageId=item.messageId} or item.source}
                if D.contextEntry(entry) then used+=#encoded+80;table.insert(entries,entry) end
            end
        end
    end
    return {entries=entries,review=r,refs=refs,omitted=selectedCount-#entries}
end
function M:permit(memory,provider,model,requestId,accepted)
    local r=memory.review
    if not self:valid(r,accepted) or r.provider~=provider or r.model~=model then return false end
    if r.kind=="fixture" then return true end
    if not self.owner or type(self.authorize)~="function" then return false end
    local approved={}
    for _,entry in ipairs(memory.entries) do table.insert(approved,entry.text) end
    local ok,value=pcall(self.authorize,{reviewId=r.id,provider=provider,model=model,chatId=r.chatId,requestId=requestId,purpose="answer current request with selected historical evidence",excerpts=approved})
    return ok and value==true and self:valid(r,accepted)
end
function M:destroy()
    if self.dead then return end
    self:invalidate();self.dead=true;self.state.memoryChanged=nil;self.state.memoryDraftChanged=nil;self.notify=nil;self.revoked=nil
end
return M
