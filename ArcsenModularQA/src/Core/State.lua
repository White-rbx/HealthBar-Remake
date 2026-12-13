-- Pure Luau state. No network, file I/O, generated code, or global state.
local Formatting = if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Visual=if script then require(script.Parent.Parent.IntelligentUI.VisualData) else require("../IntelligentUI/VisualData")
local Preferences=if script then require(script.Parent.Parent.Personalization.Preferences) else require("../Personalization/Preferences")
local Playlists=if script then require(script.Parent.Parent.HostIntegration.Playlists) else require("../HostIntegration/Playlists")
local Projects=if script then require(script.Parent.Parent.IntelligentUI.Projects) else require("../IntelligentUI/Projects")
local MemoryData=if script then require(script.Parent.Parent.Memory.MemoryData) else require("../Memory/MemoryData")
local State = {}
State.__index = State
State.MAX_CHATS = 500
State.MAX_MESSAGES = 10000 -- total, not a per-chat display limit
State.MAX_TEXT_BYTES = 32768
State.MAX_TOTAL_BYTES = 16 * 1024 * 1024
State.MAX_TOTAL_MARKS = 8192
State.PAGE = 10
local function validText(value, max)
    return type(value) == "string" and #value <= max and utf8.len(value) ~= nil
end
local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end
function State.new(clock, initialSettings)
    local self = setmetatable({
        chats = {}, order = {}, memorySummary={},memoryEpoch=0, playlists=Playlists.new(),projects=Projects.new(clock), nextId = 0, sequence = 0, activeId = nil,
        settings = Preferences.sanitize(initialSettings,false), clock = clock or os.time, bytes = 0, messageCount = 0,
        settingsExpanded={}, settingsUsage={}, visibleChatId=nil, removalSerial=0, requestSequence=0,
        here={id="here-chat",messages={},unread=0,nextMessageId=0,available=false},
        readOnly = false, markCount = 0, visualBytes=0, visualNodes=0,
    }, State)
    return self
end
function State:setSetting(key, value)
    local normalized,ok=Preferences.normalize(key,value)
    if not ok then return false, "Invalid setting." end
    if self.settings[key]~=normalized then
        self.settings[key]=normalized
        self.settingsUsage[key]=math.min(1000000,(self.settingsUsage[key] or 0)+1)
        if key=="GlobalMemory" or key=="ReferenceChatHistory" or key=="MaximumReferencedChats" then self:invalidateMemory() end
    end
    return true
end
function State:newChat()
    if self.readOnly then return false, "Chat is read-only." end
    if #self.order >= self.MAX_CHATS or self.nextId>=1e9 then return false, "Session chat capacity reached. No history was removed." end
    self.nextId += 1
    self.sequence += 1
    local id = "chat-" .. self.nextId
    local now = self.clock()
    self.chats[id] = {id = id, title = "New Chat", draft = "", draftMarks = {}, reasoning = "Off", searchMode="Off", eligibleTurnCount = 0, messages = {},
        createdAt = now, activityAt = now, activityOrder = self.sequence, creationOrder=self.nextId,
        memorySource=false,memoryDestination=false,nextMessageId=0, unread=0, pinned=false, revision=0, titleManual=false}
    table.insert(self.order, id)
    self.activeId = id
    return true, id
end
function State:select(id)
    if id ~= nil and not self.chats[id] then return false, "Chat not found." end
    self.activeId = id
    if id then self.chats[id].lastOpenedAt=self.clock() end
    return true
end
function State:active()
    return self.chats[self.activeId]
end
function State:setDraft(id, value, replaceStart, replaceEnd)
    if self.readOnly then return false, "Chat is read-only." end
    local chat = self.chats[id]
    if not chat then return false, "Chat not found." end
    if not validText(value, self.MAX_TEXT_BYTES) then return false, "Draft exceeds the safe text budget or is invalid UTF-8." end
    local bytes = self.bytes - #chat.draft + #value
    if bytes > self.MAX_TOTAL_BYTES then return false, "Session storage capacity reached." end
    local nextMarks=Formatting.replace(chat.draft,value,chat.draftMarks,replaceStart,replaceEnd)
    local count=self.markCount-#chat.draftMarks+#nextMarks
    if count>self.MAX_TOTAL_MARKS then return false,"Session formatting capacity reached." end
    self.bytes = bytes
    self.markCount=count
    chat.draftMarks = nextMarks
    if chat.draft~=value then chat.revision+=1;if self.memoryDraftChanged then self.memoryDraftChanged(id) end end
    chat.draft = value
    return true
end
function State:append(id, role, value, consumeDraft, metadata)
    if self.readOnly then return false, "Chat is read-only." end
    local chat = self.chats[id]
    if not chat then return false, "Chat not found." end
    if role ~= "user" and role ~= "assistant" and role ~= "system" then return false, "Invalid message role." end
    if not validText(value, self.MAX_TEXT_BYTES) or not value:match("%S") then return false, "Message is empty, too long, or invalid UTF-8." end
    if consumeDraft and (role ~= "user" or value ~= chat.draft) then return false, "Draft changed." end
    if self.messageCount >= self.MAX_MESSAGES or chat.nextMessageId>=1e9 then return false, "Session message capacity reached. No history was removed." end
    local bytes = self.bytes + #value - (consumeDraft and #chat.draft or 0)
    if bytes > self.MAX_TOTAL_BYTES then return false, "Session storage capacity reached." end
    local now = self.clock()
    chat.nextMessageId+=1
    local message = {id = chat.nextMessageId, role = role, text = value, createdAt = now}
    if consumeDraft then message.marks=Formatting.copy(chat.draftMarks) end
    if consumeDraft and metadata and metadata.attachments then
        message.attachments={}
        for _,f in ipairs(metadata.attachments) do table.insert(message.attachments,{name=f.name,mime=f.mime,size=f.size}) end
    end
    if metadata and role=="assistant" then
        if metadata.memoryRefs then
            message.memoryRefs={};local seen={}
            for _,ref in ipairs(metadata.memoryRefs) do
                if #message.memoryRefs>=MemoryData.MAX_REFS then break end
                local r=MemoryData.responseRef(ref)
                if r then local key=r.chatId..":"..r.messageId..":"..r.scope;if not seen[key] then seen[key]=true;table.insert(message.memoryRefs,r) end end
            end
        end
        if metadata.fixture==true then message.fixture=true end
        if type(metadata.requestId)=="string" then message.requestId=metadata.requestId end
        if type(metadata.replyToTurn)=="number" then message.replyToTurn=metadata.replyToTurn end
        if type(metadata.attempt)=="number" then message.attempt=metadata.attempt end
    end
    if role=="assistant" then
        local ok,visuals=pcall(Visual.parse,value,self.rendererAssets)
        if ok and visuals then
            visuals=Visual.limit(visuals,Visual.MAX_VISUAL_BYTES-self.visualBytes,Visual.MAX_VISUAL_NODES-self.visualNodes)
            message.visuals=visuals; self.visualBytes+=visuals.bytes; self.visualNodes+=visuals.nodes
        end
    end
    if role=="assistant" and self.visibleChatId~=id then message.unread=true; chat.unread+=1 end
    table.insert(chat.messages,message)
    chat.revision+=1
    if role=="user" or role=="assistant" then chat.eligibleTurnCount=(chat.eligibleTurnCount or 0)+1 end
    self.messageCount += 1
    self.bytes = bytes
    if consumeDraft then chat.draft = ""; chat.draftMarks={} end
    if role == "user" then
        if not chat.titleManual and chat.title == "New Chat" then
            local title = value:gsub("[%c%s]+", " "):match("^%s*(.-)%s*$")
            if title=="" then title="New Chat" end
            local endAt = utf8.offset(title, 41)
            chat.title = endAt and title:sub(1, endAt-1) .. "…" or title
        end
    end
    if role=="user" or role=="assistant" then
        self.sequence+=1; chat.lastMessageAt=now; chat.activityAt=now; chat.activityOrder=self.sequence
    end
    local result=copy(message); if message.marks then result.marks=Formatting.copy(message.marks) end
    if message.attachments then result.attachments={}; for _,f in ipairs(message.attachments) do table.insert(result.attachments,table.clone(f)) end end
    if message.visuals then result.visuals=Visual.copy(message.visuals) end
    if message.memoryRefs then result.memoryRefs=Visual.copy(message.memoryRefs) end
    return true, result
end
function State:commitDraft()
    local chat = self:active()
    if not chat then return false, "Open a new chat first." end
    return self:append(chat.id, "user", chat.draft, true)
end
function State:history()
    local result = {}
    for _, id in ipairs(self.order) do table.insert(result, self.chats[id]) end
    table.sort(result, function(a, b) return a.activityOrder > b.activityOrder end)
    return result
end
function State:sessionHasPriorTurns(id)
    local chat = self.chats[id]
    if not chat then return false end
    if (chat.eligibleTurnCount or 0)>0 then return true end
    for _, message in ipairs(chat.messages or {}) do
        if message.role == "user" or message.role == "assistant" then return true end
    end
    return false
end
function State:formatDraft(id,style,a,b)
    if self.readOnly then return false,"Chat is read-only." end
    local chat=self.chats[id]; if not chat then return false,"Chat not found." end
    local marks,reason=Formatting.apply(chat.draft,chat.draftMarks,style,a,b)
    if not marks then return false,reason end
    local count=self.markCount-#chat.draftMarks+#marks
    if count>self.MAX_TOTAL_MARKS then return false,"Session formatting capacity reached." end
    self.markCount=count; chat.draftMarks=marks; chat.revision+=1
    return true
end
function State:setReasoning(id,level)
    if self.readOnly then return false,"Chat is read-only." end
    local chat=self.chats[id]
    if not chat or (level~="Off" and level~="Medium" and level~="High") then return false,"Invalid reasoning setting." end
    if chat.reasoning~=level then chat.reasoning=level; chat.revision+=1 end; return true
end
function State:findMessage(id,messageId)
    local chat=id=="here-chat" and self.here or self.chats[id]
    if not chat then return nil end
    for _,m in ipairs(chat.messages) do if m.id==messageId then return m end end
    return nil
end
-- Original Saved Responses workflow: bookmarks refer to the original assistant
-- message, never duplicate its content or transfer it to provider context.
State.MAX_SAVED_RESPONSES=100
function State:setSavedResponse(chatId,messageId,value)
    if self.readOnly or type(value)~="boolean" then return false,"Saved response action unavailable." end
    local chat=self.chats[chatId]
    local message=chat and self:findMessage(chatId,messageId)
    if not message or message.role~="assistant" or chat.private or chat.inaccessible then return false,"Response unavailable." end
    if (message.saved==true)==value then return true end
    if value then
        local count=0
        for _,id in ipairs(self.order) do
            for _,m in ipairs(self.chats[id].messages) do
                if m.saved==true then count+=1;if count>=self.MAX_SAVED_RESPONSES then return false,"Saved response limit reached." end end
            end
        end
    end
    message.saved=value and true or nil
    return true
end
function State:savedResponses(query)
    if type(query)~="string" or #query>160 or utf8.len(query)==nil then return {} end
    local needle=query:lower()
    local results={}
    for i=#self.order,1,-1 do
        local chat=self.chats[self.order[i]]
        if chat and not chat.private and not chat.inaccessible then
            for j=#chat.messages,1,-1 do
                local m=chat.messages[j]
                if m.role=="assistant" and m.saved==true and (needle=="" or chat.title:lower():find(needle,1,true) or m.text:lower():find(needle,1,true)) then
                    table.insert(results,{chatId=chat.id,messageId=m.id,title=chat.title,text=m.text,index=j,fixture=m.fixture==true})
                    if #results>=self.MAX_SAVED_RESPONSES then return results end
                end
            end
        end
    end
    return results
end
function State:acknowledge(id)
    local chat=id=="here-chat" and self.here or self.chats[id]
    if not chat then return false end
    if chat.unread>0 then
        for _,m in ipairs(chat.messages) do m.unread=nil end
        chat.unread=0
    end
    return true
end
function State:setVisibleChat(id)
    if id~=nil and id~="here-chat" and not self.chats[id] then id=nil end
    local changed=self.visibleChatId~=id
    self.visibleChatId=id
    if id then
        local c=id=="here-chat" and self.here or self.chats[id]
        if c and c.unread>0 then self:acknowledge(id); changed=true end
    end
    return changed
end
function State:appendHere(text)
    if self.readOnly or not self.here.available then return false,"HereChat unavailable." end
    if not validText(text,self.MAX_TEXT_BYTES) or not text:match("%S") then return false,"Invalid HereChat message." end
    if self.messageCount>=self.MAX_MESSAGES or self.here.nextMessageId>=1e9 or self.bytes+#text>self.MAX_TOTAL_BYTES then return false,"Session capacity reached." end
    self.here.nextMessageId+=1
    local m={id=self.here.nextMessageId,role="assistant",text=text,createdAt=self.clock()}
    if self.visibleChatId~="here-chat" then m.unread=true; self.here.unread+=1 end
    table.insert(self.here.messages,m); self.bytes+=#text; self.messageCount+=1
    return true
end
function State:rename(id,title)
    if self.readOnly then return false,"Chat is read-only." end
    local c=self.chats[id]
    if not c or not validText(title,480) or title:find("[%c]") or not title:match("%S") then return false,"Invalid chat title." end
    title=title:match("^%s*(.-)%s*$")
    if title~=c.title or not c.titleManual then c.title=title; c.titleManual=true; c.revision+=1;self:invalidateMemory() end
    return true
end
function State:pin(id,value)
    if self.readOnly then return false,"Chat is read-only." end
    local c=self.chats[id]
    if not c or type(value)~="boolean" then return false,"Invalid pin." end
    if c.pinned~=value then c.pinned=value; c.revision+=1 end
    return true
end
-- Preview is confirmation-bound to the exact revision and ordered message IDs.
function State:previewRemoval(id,kind,retain)
    if self.readOnly then return nil,"Chat is read-only." end
    local c=self.chats[id]; if not c then return nil,"Chat not found." end
    local count
    if kind=="delete" then count=#c.messages
    elseif kind=="retention" then
        if type(retain)~="number" or retain%1~=0 or retain<150 or retain>10000 then return nil,"Retention must be 150–10000." end
        count=math.max(0,#c.messages-retain)
        if count==0 then return nil,"No messages exceed the retention setting." end
    else return nil,"Unknown removal." end
    self.removalSerial+=1
    local plan={token=self.removalSerial,id=id,kind=kind,revision=c.revision,count=count,title=c.title,
        draftBytes=#c.draft,retain=retain,entries={}}
    for i=1,count do
        local m=c.messages[i]
        local endAt=utf8.offset(m.text,101)
        local excerpt=endAt and m.text:sub(1,endAt-1).."…" or m.text
        table.insert(plan.entries,{id=m.id,role=m.role,createdAt=m.createdAt,excerpt=excerpt})
    end
    self.pendingRemoval=plan
    return Visual.copy(plan)
end
function State:validateRemoval(token)
    local p=self.pendingRemoval
    if not p or token~=p.token or self.readOnly then return nil,"Confirmation missing or invalid." end
    local c=self.chats[p.id]
    if not c or c.revision~=p.revision or #c.messages<p.count then self.pendingRemoval=nil; return nil,"Chat changed. Review a fresh preview." end
    for i,e in ipairs(p.entries) do if c.messages[i].id~=e.id then self.pendingRemoval=nil; return nil,"History changed. Review a fresh preview." end end
    return p
end
function State:cancelRemoval() self.pendingRemoval=nil end
function State:confirmRemoval(token)
    local p,reason=self:validateRemoval(token); if not p then return false,reason end
    self.pendingRemoval=nil
    local c=self.chats[p.id]
    for i=1,p.count do
        local m=c.messages[i]
        self.bytes-=#m.text; self.markCount-=#(m.marks or {}); self.messageCount-=1
        if m.visuals then self.visualBytes-=m.visuals.bytes; self.visualNodes-=m.visuals.nodes end
        if m.unread then c.unread-=1 end
    end
    if p.kind=="delete" then
        self.bytes-=#c.draft; self.markCount-=#c.draftMarks
        self.chats[p.id]=nil
        local pos=table.find(self.order,p.id); if pos then table.remove(self.order,pos) end
        if self.activeId==p.id then self.activeId=nil end
        if self.visibleChatId==p.id then self.visibleChatId=nil end
    else
        local keep={}; for i=p.count+1,#c.messages do table.insert(keep,c.messages[i]) end
        c.messages=keep; c.revision+=1
        -- nextMessageId and eligibleTurnCount remain monotonic; a removed reply target is never reused.
    end
    self:invalidateMemory()
    return true,p
end

function State:invalidateMemory()
    self.memoryEpoch+=1;MemoryData.prune(self)
    if self.memoryChanged then self.memoryChanged() end
end
function State:setMemoryPrivacy(id,source,destination)
    local c=self.chats[id]
    if self.readOnly or not c or type(source)~="boolean" or type(destination)~="boolean" then return false,"Invalid memory privacy." end
    if c.memorySource~=source or c.memoryDestination~=destination then
        c.memorySource=source;c.memoryDestination=destination;c.revision+=1;self:invalidateMemory()
    end
    return true
end
function State:saveMemorySummary(entries)
    if self.readOnly then return false,"Read-only." end
    local summary=MemoryData.summary(entries)
    if not summary then return false,"Invalid or sensitive saved summary." end
    for _,entry in ipairs(summary) do if entry.source and not MemoryData.message(self,entry.source.chatId,entry.source.messageId) then return false,"Source unavailable." end end
    if #summary==0 and #self.memorySummary>1 then return false,"Confirm clearing the summary." end
    self.memorySummary=summary;self:invalidateMemory();return true
end
function State:previewMemoryClear()
    self.memoryClearEpoch=self.memoryEpoch;return self.memoryEpoch
end
function State:clearMemorySummary(token)
    if self.readOnly or token~=self.memoryEpoch or token~=self.memoryClearEpoch then return false,"Review summary clearing again." end
    self.memoryClearEpoch=nil;self.memorySummary={};self:invalidateMemory();return true
end
-- Individual message deletion uses the existing confirmation/revision mechanism.
function State:previewMessageRemoval(id,messageId)
    if self.readOnly or not self.chats[id] then return nil end
    local m=self:findMessage(id,messageId);if not m then return nil end
    self.removalSerial+=1
    self.pendingMessageRemoval={token=self.removalSerial,id=id,messageId=messageId,revision=self.chats[id].revision}
    return table.clone(self.pendingMessageRemoval)
end
function State:confirmMessageRemoval(token)
    local p=self.pendingMessageRemoval;self.pendingMessageRemoval=nil
    local c=p and self.chats[p.id]
    if self.readOnly or not p or token~=p.token or not c or c.revision~=p.revision then return false,"Review message removal again." end
    for i,m in ipairs(c.messages) do if m.id==p.messageId then
        self.bytes-=#m.text;self.markCount-=#(m.marks or {});self.messageCount-=1
        if m.visuals then self.visualBytes-=m.visuals.bytes;self.visualNodes-=m.visuals.nodes end
        if m.unread then c.unread-=1 end
        table.remove(c.messages,i);c.revision+=1;self:invalidateMemory();return true
    end end
    return false,"Message unavailable."
end
return State
