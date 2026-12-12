-- Data-only memory primitives. Source identifiers never carry copied history.
local Guard=if script then require(script.Parent.Parent.Sandbox.DataGuard) else require("../Sandbox/DataGuard")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local D={MAX_SUMMARY=16,MAX_SUMMARY_BYTES=4096,MAX_ENTRY=512,MAX_REFS=10,MAX_EXCERPT=512,MAX_CONTEXT=6144}
function D.safe(s,max)
    return type(s)=="string" and #s<=max and utf8.len(s)~=nil and s:match("%S")~=nil and not s:find("[%z\1-\8\11\12\14-\31\127]") and Guard.clean(s)
end
function D.source(state,id)
    local c=state.chats[id]
    return c and c.memorySource==true and not c.private and not c.inaccessible and c or nil
end
function D.message(state,id,mid)
    local c=D.source(state,id)
    if not c then return nil end
    -- Stable monotonic IDs: binary search without scanning the entire chat.
    local lo,hi=1,#c.messages
    while lo<=hi do
        local i=math.floor((lo+hi)/2); local m=c.messages[i]
        if m.id==mid then
            if (m.role=="user" or m.role=="assistant") and not m.fixture and not m.attachments
                and D.safe(m.text,32768) and D.safe(c.title,480) then return m,c end
            return nil
        elseif m.id<mid then lo=i+1 else hi=i-1 end
    end
    return nil
end
function D.clip(s,start,limit)
    start=math.clamp(start or 1,1,#s+1)
    while start>1 and start<=#s and string.byte(s,start)>=128 and string.byte(s,start)<192 do start-=1 end
    local stop=math.min(#s,start+limit-1)
    while stop>=start and stop<#s and string.byte(s,stop+1)>=128 and string.byte(s,stop+1)<192 do stop-=1 end
    return s:sub(start,stop),start,stop
end
function D.ref(r)
    if type(r)~="table" or type(r.chatId)~="string" or #r.chatId>32 or not r.chatId:match("^chat%-[1-9]%d*$")
        or type(r.messageId)~="number" or r.messageId%1~=0 or r.messageId<1 or r.messageId>1e9 then return nil end
    for k in pairs(r) do if k~="chatId" and k~="messageId" then return nil end end
    return {chatId=r.chatId,messageId=r.messageId}
end
function D.responseRef(r)
    if type(r)~="table" or (r.scope~=nil and r.scope~="global" and r.scope~="cross") then return nil end
    for k in pairs(r) do if k~="chatId" and k~="messageId" and k~="scope" then return nil end end
    local ref=D.ref({chatId=r.chatId,messageId=r.messageId})
    if ref then ref.scope=r.scope or "cross";return ref end
end
function D.summary(raw)
    if type(raw)~="table" or raw==Json.null or (getmetatable(raw)~=nil and not Json.isArray(raw)) or #raw>D.MAX_SUMMARY then return nil end
    local out,bytes,n={},0,0
    for k in pairs(raw) do if type(k)~="number" or k%1~=0 or k<1 or k>#raw then return nil end; n+=1 end
    if n~=#raw then return nil end
    for _,e in ipairs(raw) do
        if type(e)~="table" or not D.safe(e.text,D.MAX_ENTRY) then return nil end
        for k in pairs(e) do if k~="text" and k~="source" then return nil end end
        local ref=e.source and D.ref(e.source)
        if e.source~=nil and not ref then return nil end
        bytes+=#e.text
        if bytes>D.MAX_SUMMARY_BYTES then return nil end
        table.insert(out,{text=e.text,source=ref})
    end
    return out
end
function D.prune(state)
    local out={}
    for _,e in ipairs(state.memorySummary or {}) do
        if not e.source or D.message(state,e.source.chatId,e.source.messageId) then table.insert(out,e) end
    end
    state.memorySummary=out
end
function D.contextEntry(entry)
    if type(entry)~="table" or not D.safe(entry.text,2048) then return false end
    local label,raw=entry.text:match("^([^:]+): (.+)$")
    if not label or not raw then return false end
    local value=Json.decode(raw,2048)
    if type(value)~="table" or not Guard.clean(value) then return false end
    if label=="Fallible saved summary" then
        local items=D.summary({value})
        if not items then return false end
        local source=items[1].source
        return (not source and entry.ref==nil) or source and D.ref(entry.ref) and source.chatId==entry.ref.chatId and source.messageId==entry.ref.messageId
    elseif label=="Exact historical excerpt" then
        for k in pairs(value) do if not table.find({"chatId","messageId","title","role","timestamp","text"},k) then return false end end
        local ref=D.ref(entry.ref)
        return ref and ref.chatId==value.chatId and ref.messageId==value.messageId and D.safe(value.text,D.MAX_EXCERPT)
            and D.safe(value.title,480) and (value.role=="user" or value.role=="assistant")
            and (value.timestamp==nil or type(value.timestamp)=="number" and value.timestamp%1==0 and value.timestamp>=0 and value.timestamp<=253402300799)
    end
    return false
end
function D.references(state,refs,destination)
    local out={}
    local dest=state.chats[destination]
    if not dest or dest.memoryDestination~=true or dest.private or dest.inaccessible then return out end
    for _,r in ipairs(refs or {}) do
        local m,c
        local summaryAllowed=false
        if r.scope=="global" and state.settings.GlobalMemory==true then
            for _,e in ipairs(state.memorySummary) do
                if e.source and e.source.chatId==r.chatId and e.source.messageId==r.messageId then summaryAllowed=true;break end
            end
        end
        if summaryAllowed or (r.scope~="global" and state.settings.ReferenceChatHistory~="Off") then m,c=D.message(state,r.chatId,r.messageId) end
        table.insert(out,{chatId=r.chatId,messageId=r.messageId,title=c and c.title or "Source unavailable",role=m and m.role,
            timestamp=m and m.createdAt,scope=r.scope or "cross",available=m~=nil})
    end
    return out
end
return D
