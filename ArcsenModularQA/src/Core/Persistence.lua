-- Explicit host-owned, versioned, chunked data serialization. No storage or network access.
local State=if script then require(script.Parent.State) else require("./State")
local P=if script then require(script.Parent.Parent.Personalization.Preferences) else require("../Personalization/Preferences")
local Json=if script then require(script.Parent.Json) else require("./Json")
local Visual=if script then require(script.Parent.Parent.IntelligentUI.VisualData) else require("../IntelligentUI/VisualData")
local Formatting=if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Playlists=if script then require(script.Parent.Parent.HostIntegration.Playlists) else require("../HostIntegration/Playlists")
local Projects=if script then require(script.Parent.Parent.IntelligentUI.Projects) else require("../IntelligentUI/Projects")
local D=if script then require(script.Parent.Parent.Memory.MemoryData) else require("../Memory/MemoryData")
local Store={VERSION=3,MAX_ENCODED=48*1024*1024}
local function check(v,code) if not v then error(code or "INVALID_SNAPSHOT",0) end end
local function fields(s) local t={}; for k in s:gmatch("%S+") do t[k]=true end; return t end
local function object(t,allowed)
    check(type(t)=="table" and t~=Json.null and getmetatable(t)==nil,"OBJECT_REQUIRED")
    for k in pairs(t) do check(type(k)=="string" and allowed[k],"UNKNOWN_FIELD") end
end
local function array(t,max)
    check(type(t)=="table" and t~=Json.null and (getmetatable(t)==nil or Json.isArray(t)) and #t<=max,"ARRAY_LIMIT")
    local n=0; for k in pairs(t) do check(type(k)=="number" and k%1==0 and k>=1 and k<=#t,"ARRAY_KEYS"); n+=1 end
    check(n==#t,"ARRAY_KEYS"); return t
end
local function integer(v,lo,hi)
    check(type(v)=="number" and v%1==0 and v>=lo and v<=hi,"NUMBER_RANGE"); return v
end
local function optionalTime(t)
    if t==nil then return nil end
    return integer(t,0,253402300799)
end
local function text(v,max,blank)
    check(type(v)=="string" and #v<=max and utf8.len(v)~=nil and (blank or v:match("%S")),"INVALID_TEXT"); return v
end
local function bool(v,default)
    if v==nil then return default end
    check(type(v)=="boolean","BOOLEAN_REQUIRED"); return v
end
local markStyles={Bold=true,Italic=true,Underline=true,Heading1=true,Heading2=true,Heading3=true}
local function marks(raw,source)
    if raw==nil then return {} end
    local out={}
    for _,m in ipairs(array(raw,Formatting.MAX_SPANS)) do
        object(m,fields("start finish style"))
        local a,b=Formatting.range(source,m.start,m.finish)
        check(a and a==m.start and b==m.finish and a<b and markStyles[m.style],"INVALID_FORMATTING")
        table.insert(out,{start=a,finish=b,style=m.style})
    end
    return out
end
local function attachmentMetadata(raw)
    if raw==nil then return nil end
    local out,total={},0
    for _,f in ipairs(array(raw,Attachments.MAX_PER_CHAT)) do
        object(f,fields("name mime size"))
        local name=text(f.name,128,false)
        check(not name:find("[/%\\%c]") and not name:find("..",1,true),"INVALID_ATTACHMENT_META")
        -- Reuse original validation for name/MIME/security with harmless placeholder text.
        check(Attachments.validate({name=name,mime=f.mime,content="metadata"}),"INVALID_ATTACHMENT_META")
        local size=integer(f.size,1,Attachments.MAX_FILE); total+=size
        check(total<=Attachments.MAX_CHAT_BYTES,"ATTACHMENT_LIMIT")
        table.insert(out,{name=name,mime=f.mime,size=size})
    end
    return out
end
local function snapshotMessage(m)
    local out={id=m.id,role=m.role,text=m.text,createdAt=m.createdAt,marks=m.marks and Formatting.copy(m.marks),
        attachments=m.attachments and Visual.copy(m.attachments),fixture=m.fixture,requestId=m.requestId,
        replyToTurn=m.replyToTurn,attempt=m.attempt,memoryRefs=m.memoryRefs and Visual.copy(m.memoryRefs),unread=m.unread==true,saved=m.saved==true and true or nil}
    if m.visuals then
        out.visualState={}
        for i,seg in ipairs(m.visuals.segments) do
            if seg.kind=="descriptor" then table.insert(out.visualState,{index=i,localState=Visual.copy(seg.localState)}) end
        end
    end
    return out
end
-- JSON per record avoids one oversized JSON document, and retains original source.
function Store.serialize(state)
    local ok,result=pcall(function()
        local total=0
        local function encode(value)
            local s,reason=Json.encode(value); check(s,reason); total+=#s; check(total<=Store.MAX_ENCODED,"SNAPSHOT_BYTES"); return s
        end
        local summary={}
        for _,e in ipairs(assert(D.summary(state.memorySummary))) do if not e.source or D.message(state,e.source.chatId,e.source.messageId) then table.insert(summary,e) end end
        local bundle={version=3,memorySummary=encode(summary),manifest=encode({settings=state.settings,expanded=state.settingsExpanded,usage=state.settingsUsage,
            nextId=state.nextId,sequence=state.sequence,requestSequence=state.requestSequence,activeId=state.activeId,hereNextMessageId=state.here.nextMessageId}),
            chats={},here={},playlists=encode(state.playlists:export()),projects={},projectNextId=state.projects.nextId}
        for _,record in ipairs(state.projects:records())do table.insert(bundle.projects,encode(record))end
        for _,id in ipairs(state.order) do
            local c=state.chats[id]
            local row={meta=encode({id=id,title=c.title,draft=c.draft,draftMarks=c.draftMarks,reasoning=c.reasoning,searchMode=c.searchMode,memorySource=c.memorySource==true and not c.private and not c.inaccessible,memoryDestination=c.memoryDestination==true and not c.private and not c.inaccessible,
                eligibleTurnCount=c.eligibleTurnCount,createdAt=c.createdAt,lastMessageAt=c.lastMessageAt,lastOpenedAt=c.lastOpenedAt,
                activityOrder=c.activityOrder,creationOrder=c.creationOrder,nextMessageId=c.nextMessageId,pinned=c.pinned,titleManual=c.titleManual}),
                messages={}}
            for _,m in ipairs(c.messages) do table.insert(row.messages,encode(snapshotMessage(m))) end
            table.insert(bundle.chats,row)
        end
        for _,m in ipairs(state.here.messages) do table.insert(bundle.here,encode(snapshotMessage(m))) end
        return bundle
    end)
    if not ok then return nil,"SNAPSHOT_SERIALIZE_FAILED" end
    return result
end
function Store.restore(bundle,clock,assets)
    local ok,result=pcall(function()
        object(bundle,fields("version manifest chats here playlists projects projectNextId memorySummary"))
        local version=integer(bundle.version,1,3)
        local byteCount=0
        local function decode(raw)
            check(type(raw)=="string","CHUNK_REQUIRED")
            byteCount+=#raw; check(byteCount<=Store.MAX_ENCODED,"SNAPSHOT_BYTES")
            local value,reason=Json.decode(raw,131072); check(value,reason); return value
        end
        local manifest=decode(bundle.manifest)
        object(manifest,fields("settings expanded usage nextId sequence requestSequence activeId hereNextMessageId"))
        if version==1 then
            check(type(manifest.settings)=="table","INVALID_SETTINGS")
            -- Explicit migration removes only the two obsolete, non-sensitive controls.
            manifest.settings.LimitAttachments=nil; manifest.settings.LimitAISendImage=nil
        end
        local settings,why=P.sanitize(manifest.settings,true); check(settings,why)
        local s=State.new(clock,settings); s.rendererAssets=assets
        s.projects.assets=assets
        if bundle.projects~=nil then
            local records={};for _,record in ipairs(array(bundle.projects,Projects.MAX_COUNT))do table.insert(records,decode(record))end
            local projects=Projects.restore(records,bundle.projectNextId,clock,assets);check(projects,"INVALID_PROJECTS");s.projects=projects
        else check(bundle.projectNextId==nil,"INVALID_PROJECTS")end
        if bundle.playlists~=nil then local p=Playlists.restore(decode(bundle.playlists));check(p,"INVALID_PLAYLISTS");s.playlists=p end
        local function prefs(raw,target,usage)
            if raw==nil then return end
            check(type(raw)=="table" and getmetatable(raw)==nil,"INVALID_PREF_META")
            local count=0
            for key,v in pairs(raw) do
                count+=1; check(count<=100 and type(key)=="string" and #key<=48 and key:match("^[%w_%-]+$"),"PREF_META_LIMIT")
                if usage then
                    if P.defaults[key]~=nil or key=="OpenAnimationPreview" or key=="OpenAnimationPacks"
                        or key:match("^MascotEditor[1-9]Edit$") or key:match("^PetEditor[1-7]Edit$") then target[key]=integer(v,0,1000000) end
                else target[key]=bool(v,false) end
            end
        end
        prefs(manifest.expanded,s.settingsExpanded,false); prefs(manifest.usage,s.settingsUsage,true)
        local maxChat,maxSeq,maxRequest=0,0,0
        local usedRequests={}
        local savedCount=0
        local function addMessage(c,source,here)
            local raw=decode(source)
            object(raw,fields("id role text createdAt marks attachments fixture requestId replyToTurn attempt unread visualState memoryRefs saved"))
            local mid=integer(raw.id,1,1e9)
            check(mid>(c.maxMessageId or 0),"DUPLICATE_MESSAGE_ID")
            c.maxMessageId=mid
            local role=raw.role; check(role=="assistant" or (not here and (role=="user" or role=="system")),"INVALID_ROLE")
            local value=text(raw.text,s.MAX_TEXT_BYTES,false)
            local m={id=mid,role=role,text=value,createdAt=optionalTime(raw.createdAt)}
            if raw.marks~=nil then check(role=="user" and not here,"INVALID_MARK_OWNER"); m.marks=marks(raw.marks,value) end
            if raw.attachments~=nil then check(role=="user" and not here,"INVALID_ATTACHMENT_OWNER"); m.attachments=attachmentMetadata(raw.attachments) end
            if raw.saved~=nil then
                check(role=="assistant" and not here and type(raw.saved)=="boolean","INVALID_SAVED_RESPONSE")
                if raw.saved then savedCount+=1;check(savedCount<=State.MAX_SAVED_RESPONSES,"SAVED_RESPONSE_LIMIT");m.saved=true end
            end
            if raw.fixture~=nil then check(role=="assistant" and not here,"INVALID_FIXTURE"); if bool(raw.fixture,false) then m.fixture=true end end
            if raw.requestId~=nil then check(role=="assistant" and not here and type(raw.requestId)=="string" and #raw.requestId<=80 and raw.requestId:match("^[%w_%-]+$"),"INVALID_REQUEST_ID"); check(not usedRequests[raw.requestId],"DUPLICATE_REQUEST_ID"); usedRequests[raw.requestId]=true; m.requestId=raw.requestId; local n=raw.requestId:match("^request%-(%d+)$"); if n then maxRequest=math.max(maxRequest,integer(tonumber(n),1,1e9)) end end
            if raw.replyToTurn~=nil then check(role=="assistant" and not here,"INVALID_REPLY"); m.replyToTurn=integer(raw.replyToTurn,1,mid-1) end
            if raw.attempt~=nil then check(role=="assistant" and not here,"INVALID_ATTEMPT"); m.attempt=integer(raw.attempt,1,1000000) end
            if raw.memoryRefs~=nil then
                check(role=="assistant" and not here,"INVALID_MEMORY_OWNER")
                m.memoryRefs={};local seen={}
                for _,ref in ipairs(array(raw.memoryRefs,D.MAX_REFS)) do
                    local r=D.responseRef(ref);check(r,"INVALID_MEMORY_REF")
                    local key=r.chatId..":"..r.messageId..":"..r.scope;check(not seen[key],"DUPLICATE_MEMORY_REF");seen[key]=true
                    if version>=3 then table.insert(m.memoryRefs,r) end
                end
            end
            if raw.unread~=nil then check(type(raw.unread)=="boolean" and (not raw.unread or role=="assistant"),"INVALID_READ_STATE") end
            if raw.unread then m.unread=true; c.unread+=1 end
            if not here and role=="assistant" then
                if raw.visualState~=nil then
                    array(raw.visualState,Visual.MAX_BLOCKS)
                    local encoded,err=Json.encode({version=1,role="assistant",text=value,state=raw.visualState}); check(encoded,err)
                    local restored=Visual.restore(encoded,assets); check(restored,"INVALID_VISUAL_STATE"); m.visuals=restored.visuals
                else m.visuals=Visual.parse(value,assets) end
                if m.visuals then
                    m.visuals=Visual.limit(m.visuals,Visual.MAX_VISUAL_BYTES-s.visualBytes,Visual.MAX_VISUAL_NODES-s.visualNodes)
                    s.visualBytes+=m.visuals.bytes; s.visualNodes+=m.visuals.nodes
                end
            else check(raw.visualState==nil,"INVALID_VISUAL_OWNER") end
            s.bytes+=#value; s.messageCount+=1; s.markCount+=#(m.marks or {})
            check(s.bytes<=s.MAX_TOTAL_BYTES and s.messageCount<=s.MAX_MESSAGES and s.markCount<=s.MAX_TOTAL_MARKS,"STATE_BUDGET")
            table.insert(c.messages,m)
            if role=="user" or role=="assistant" then c.eligible=(c.eligible or 0)+1; c.lastKnownMessageAt=m.createdAt end
        end
        for _,row in ipairs(array(bundle.chats,s.MAX_CHATS)) do
            object(row,fields("meta messages")); local meta=decode(row.meta)
            object(meta,fields("id title draft draftMarks reasoning searchMode eligibleTurnCount createdAt lastMessageAt lastOpenedAt activityAt activityOrder creationOrder nextMessageId pinned titleManual memorySource memoryDestination"))
            local id=text(meta.id,32,false); local suffix=id:match("^chat%-([1-9]%d*)$"); check(suffix and not s.chats[id],"INVALID_CHAT_ID")
            local ordinal=integer(tonumber(suffix),1,1e9); maxChat=math.max(maxChat,ordinal)
            local title=text(meta.title,480,false); check(not title:find("[%c]"),"INVALID_TITLE")
            local draft=text(meta.draft or "",s.MAX_TEXT_BYTES,true)
            local reasoning=meta.reasoning or "Off"; check(table.find({"Off","Medium","High"},reasoning),"INVALID_REASONING")
            local searchMode=meta.searchMode or "Off";check(table.find({"Off","Auto","Search"},searchMode),"INVALID_SEARCH_MODE")
            local c={id=id,title=title,draft=draft,draftMarks=marks(meta.draftMarks,draft),reasoning=reasoning,searchMode=searchMode,messages={},unread=0,
                createdAt=optionalTime(meta.createdAt),lastMessageAt=optionalTime(meta.lastMessageAt),lastOpenedAt=optionalTime(meta.lastOpenedAt),
                creationOrder=meta.creationOrder and integer(meta.creationOrder,1,1e9) or ordinal,
                activityOrder=meta.activityOrder and integer(meta.activityOrder,0,1e9) or 0,pinned=bool(meta.pinned,false),
                titleManual=bool(meta.titleManual,false),memorySource=version>=3 and bool(meta.memorySource,false),memoryDestination=version>=3 and bool(meta.memoryDestination,false),revision=0}
            s.bytes+=#draft; s.markCount+=#c.draftMarks; check(s.bytes<=s.MAX_TOTAL_BYTES and s.markCount<=s.MAX_TOTAL_MARKS,"STATE_BUDGET")
            for _,source in ipairs(array(row.messages,s.MAX_MESSAGES)) do addMessage(c,source,false) end
            local byId={}; for _,m in ipairs(c.messages) do byId[m.id]=m end
            for _,m in ipairs(c.messages) do if m.replyToTurn and byId[m.replyToTurn] then check(byId[m.replyToTurn].role=="user","INVALID_REPLY_OWNER") end end
            local maxId=c.maxMessageId or 0
            if version>=2 then c.nextMessageId=integer(meta.nextMessageId,maxId,1e9) else c.nextMessageId=meta.nextMessageId and integer(meta.nextMessageId,maxId,1e9) or maxId end
            c.eligibleTurnCount=meta.eligibleTurnCount and integer(meta.eligibleTurnCount,c.eligible or 0,1e9) or (c.eligible or 0)
            if c.lastMessageAt==nil then c.lastMessageAt=c.lastKnownMessageAt end
            c.activityAt=c.lastMessageAt or c.createdAt
            c.maxMessageId=nil; c.eligible=nil; c.lastKnownMessageAt=nil
            maxSeq=math.max(maxSeq,c.activityOrder)
            s.chats[id]=c; table.insert(s.order,id)
        end
        if version>=2 then check(manifest.nextId~=nil and manifest.sequence~=nil and manifest.requestSequence~=nil and manifest.hereNextMessageId~=nil,"MISSING_HIGH_WATERMARK") end
        s.nextId=manifest.nextId and integer(manifest.nextId,maxChat,1e9) or maxChat
        s.sequence=manifest.sequence and integer(manifest.sequence,maxSeq,1e9) or maxSeq
        s.requestSequence=manifest.requestSequence and integer(manifest.requestSequence,maxRequest,1e9) or maxRequest
        if manifest.activeId~=nil then check(type(manifest.activeId)=="string" and s.chats[manifest.activeId],"INVALID_ACTIVE_CHAT"); s.activeId=manifest.activeId end
        for _,source in ipairs(array(bundle.here or {},s.MAX_MESSAGES)) do addMessage(s.here,source,true) end
        s.here.nextMessageId=manifest.hereNextMessageId and integer(manifest.hereNextMessageId,s.here.maxMessageId or 0,1e9) or (s.here.maxMessageId or 0)
        s.here.maxMessageId=nil; s.here.eligible=nil; s.here.lastKnownMessageAt=nil
        if version>=3 and bundle.memorySummary~=nil then
            local raw=decode(bundle.memorySummary);local summary=D.summary(raw);check(summary,"INVALID_MEMORY_SUMMARY")
            s.memorySummary=summary;D.prune(s)
        end
        if version<3 then s.settings.GlobalMemory=false;s.settings.ReferenceChatHistory="On Request" end
        return s
    end)
    if not ok then return nil,type(result)=="string" and result:match("^[A-Z_]+$") and result or "INVALID_SNAPSHOT" end
    return result
end
return Store
