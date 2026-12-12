-- Stable history query and notification formatting. No provider/cross-chat retrieval.
local H={}
H.SORTS={"Recent Activity","Oldest Activity","Newest Created","Oldest Created","Name A–Z","Name Z–A"}
H.FILTERS={"All Chats","Pinned Chats","Unread Chats","Generating Chats"}
function H.countText(n,cap)
    return n>cap and tostring(cap).."+" or tostring(n)
end
function H.total(state)
    local n=state.here and state.here.unread or 0
    for _,id in ipairs(state.order) do local c=state.chats[id]; if c then n+=c.unread or 0 end end
    return n
end
function H.date(value,format)
    if type(value)~="number" or value~=value or value<0 or value>253402300799 then return "Unknown" end
    if format then local ok,text=pcall(format,value); if ok and type(text)=="string" and #text<=64 and utf8.len(text)~=nil then return text end end
    local ok,t=pcall(os.date,"%Y-%m-%d",value); return ok and t or "Unknown"
end
local function contains(chat,q)
    if q=="" or chat.title:lower():find(q,1,true) then return true end
    for _,m in ipairs(chat.messages) do if m.text:lower():find(q,1,true) then return true end end
    return false
end
function H.query(state,query,sort,filter,generating)
    local q=type(query)=="string" and query:lower():match("^%s*(.-)%s*$") or ""
    local all={}
    for _,id in ipairs(state.order) do
        local c=state.chats[id]
        if c and contains(c,q) then
            local matched=filter=="All Chats" or filter=="Pinned Chats" and c.pinned or filter=="Unread Chats" and (c.unread or 0)>0
                or filter=="Generating Chats" and generating and generating(id)
            if matched then table.insert(all,c) end
        end
    end
    local useSequence=true
    for _,c in ipairs(all) do if (c.lastMessageAt or c.createdAt)~=nil and (c.activityOrder or 0)<=0 then useSequence=false; break end end
    local function compare(a,b)
        if sort=="Name A–Z" or sort=="Name Z–A" then
            local x,y=a.title:lower(),b.title:lower()
            if x~=y then return sort=="Name A–Z" and x<y or sort=="Name Z–A" and x>y end
        else
            local created=sort=="Newest Created" or sort=="Oldest Created"
            local x,y
            if created then x,y=a.createdAt,b.createdAt else x,y=a.lastMessageAt or a.createdAt,b.lastMessageAt or b.createdAt end
            if x==nil and y~=nil then return false elseif x~=nil and y==nil then return true end
            local descending=sort=="Recent Activity" or sort=="Newest Created"
            -- Accepted activity sequence is monotonic even if the local clock moves backwards.
            if x~=nil and useSequence and not created and a.activityOrder~=b.activityOrder then
                return descending and a.activityOrder>b.activityOrder or not descending and a.activityOrder<b.activityOrder
            end
            if x~=y then return descending and x>y or not descending and x<y end
            if x~=nil and created and a.creationOrder~=b.creationOrder then
                return descending and a.creationOrder>b.creationOrder or not descending and a.creationOrder<b.creationOrder
            end
        end
        return a.id<b.id
    end
    table.sort(all,compare)
    local pinned,normal={},{}
    for _,c in ipairs(all) do table.insert(c.pinned and pinned or normal,c) end
    return pinned,normal
end
return H
