-- Explicit host-selected text attachments only. No ambient filesystem access or external transfer.
local Attachments={}
Attachments.__index=Attachments
Attachments.MAX_FILE=65536
Attachments.MAX_PER_CHAT=4
Attachments.MAX_CHAT_BYTES=131072
Attachments.MAX_TOTAL_BYTES=1048576
local types={txt="text/plain",md="text/markdown",csv="text/csv",json="application/json",log="text/plain"}
local messages={
    UNAVAILABLE="File selection is unavailable in this host.", INVALID_FILE="File type, name, size or encoding is unsupported.",
    CREDENTIAL_BLOCKED="Attachment blocked: potential credential or sensitive key detected.",
    LIMIT="Attachment storage limit reached.", CANCELLED="File selection cancelled.",
    PICKER_TIMEOUT="File selection timed out.", PICKER_ERROR="File selection failed safely.",
    PICKER_BUSY="A file selection is already open.", POLICY="Chat is read-only.",
}
function Attachments.message(code) return messages[code] or messages.PICKER_ERROR end
-- Conservative local credential screening; ambiguous potential secrets fail closed.
-- Not a comprehensive DLP guarantee. Never log, return, or transmit a matched substring.
local function suspect(text)
    local lower=text:lower()
    if lower:find("-----begin",1,true) and lower:find("private key",1,true) then return true end
    local direct={"authorization","api[%s_%-]*key","access[%s_%-]*token","refresh[%s_%-]*token",
        "client[%s_%-]*secret","password","passwd","secret[%s_%-]*key","private[%s_%-]*key",
        "session[%s_%-]*token","session[%s_%-]*cookie","credential","token","secret","access[%s_%-]*key"}
    for _,key in ipairs(direct) do
        if lower:find("%f[%w]"..key.."[\"']?%s*[:=]%s*[^%s]") then return true end
    end
    if lower:find("%f[%w]bearer%s+[%w%._%-]+") then return true end
    if text:find("sk%-[%w_%-]+") or text:find("gh[pousr]_[%w]+") or text:find("github_pat_[%w_]+")
        or text:find("AKIA[%u%d]+") or text:find("eyJ[%w_%-]+%.[%w_%-]+%.[%w_%-]+") then return true end
    -- High-entropy-looking opaque identifiers are treated conservatively.
    for piece in text:gmatch("[%w_+/=%-%.]+") do
        if #piece>=32 and piece:find("%d") and piece:find("%a") then
            local seen,n={},0
            for i=1,#piece do local ch=piece:sub(i,i); if not seen[ch] then seen[ch]=true; n+=1 end end
            if n>=16 then return true end
        end
    end
    return false
end
function Attachments.sensitive(text) return type(text)~="string" or #text>131072 or suspect(text) end
function Attachments.validate(file)
    if type(file)~="table" or type(file.name)~="string" or type(file.content)~="string"
        or type(file.mime)~="string" or #file.name<1 or #file.name>128
        or utf8.len(file.name)==nil or file.name:find("[/%\\%c]") or file.name:find("..",1,true)
        or #file.content==0 or #file.content>Attachments.MAX_FILE
        or utf8.len(file.content)==nil or file.content:find("[%z\1-\8\11\12\14-\31\127]")
        or (file.size~=nil and file.size~=#file.content) then return nil,"INVALID_FILE" end
    local ext=file.name:lower():match("%.([a-z0-9]+)$")
    local mime=types[ext]
    if not mime or (file.mime~=mime and not (mime~="application/json" and file.mime=="text/plain")) then return nil,"INVALID_FILE" end
    if suspect(file.name) or suspect(file.content) then return nil,"CREDENTIAL_BLOCKED" end
    return {name=file.name,mime=file.mime,content=file.content,size=#file.content}
end
local function dispose(fn) if type(fn)=="function" then pcall(fn) end end
function Attachments.new(state,picker,scheduler,changed)
    return setmetatable({state=state,picker=picker,scheduler=scheduler,changed=changed,items={},bytes=0,nextId=0,job=nil,dead=false},Attachments)
end
function Attachments:_notify(chatId,code)
    if self.changed then pcall(self.changed,chatId,code) end
end
function Attachments:list(chatId)
    local out={}
    for _,f in ipairs(self.items[chatId] or {}) do table.insert(out,{id=f.id,name=f.name,mime=f.mime,size=f.size}) end
    return out
end
-- Local, explicitly requested textual preview only; no filesystem or image loader.
function Attachments:preview(chatId,id)
    if self.dead or not self.state.chats[chatId] then return nil,"INVALID_FILE" end
    for _,f in ipairs(self.items[chatId] or {}) do if f.id==id then
        local value,code=Attachments.validate(f);if not value then return nil,code end
        local stop=math.min(#value.content,512)
        while stop<#value.content and string.byte(value.content,stop+1)>=128 and string.byte(value.content,stop+1)<192 do stop-=1 end
        return value.content:sub(1,stop)..(stop<#value.content and "…" or "")
    end end
    return nil,"INVALID_FILE"
end
function Attachments:snapshot(chatId)
    local out={}
    for _,f in ipairs(self.items[chatId] or {}) do
        -- Revalidate immediately before a request. External hosts never receive this data.
        local valid,code=Attachments.validate(f)
        if not valid then return nil,code end
        valid.id=f.id; table.insert(out,valid)
    end
    return out
end
function Attachments:add(chatId,file)
    if self.dead or self.state.readOnly then return false,"POLICY" end
    if not self.state.chats[chatId] then return false,"INVALID_FILE" end
    local valid,code=Attachments.validate(file)
    if not valid then return false,code end
    local items=self.items[chatId] or {}
    local size=0; for _,f in ipairs(items) do size+=f.size end
    if #items>=self.MAX_PER_CHAT or size+valid.size>self.MAX_CHAT_BYTES or self.bytes+valid.size>self.MAX_TOTAL_BYTES then return false,"LIMIT" end
    self.nextId+=1; valid.id="attachment-"..self.nextId
    table.insert(items,valid); self.items[chatId]=items; self.bytes+=valid.size
    return true,valid.id
end
function Attachments:remove(chatId,id)
    if self.dead or self.state.readOnly then return false,"POLICY" end
    local items=self.items[chatId] or {}
    for i,f in ipairs(items) do
        if f.id==id then self.bytes-=f.size; table.remove(items,i); return true end
    end
    return false,"INVALID_FILE"
end
function Attachments:consume(chatId,snapshot)
    for _,f in ipairs(snapshot) do self:remove(chatId,f.id) end
end
function Attachments:_finish(job,code,file)
    if self.job~=job or self.dead then return end
    self.job=nil
    local timer,cancel=job.timer,job.cancel; job.timer=nil; job.cancel=nil
    dispose(timer); dispose(cancel)
    if file~=nil then
        local ok,result=self:add(job.chatId,file)
        if ok then code=nil else code=result end
    end
    self:_notify(job.chatId,code)
end
function Attachments:start(chatId)
    if self.dead or self.state.readOnly then return false,"POLICY" end
    if not self.state.chats[chatId] then return false,"INVALID_FILE" end
    if type(self.picker)~="table" or type(self.picker.start)~="function" or not self.scheduler then return false,"UNAVAILABLE" end
    if self.job then return false,"PICKER_BUSY" end
    local job={chatId=chatId}
    self.job=job
    local ok,timer=pcall(self.scheduler.after,60,function() self:_finish(job,"PICKER_TIMEOUT") end)
    if not ok or type(timer)~="function" then self:_finish(job,"PICKER_ERROR"); return false,"PICKER_ERROR" end
    if self.job~=job then dispose(timer); return true end
    job.timer=timer
    self:_notify(chatId)
    local started,release=pcall(self.picker.start,function(file) self:_finish(job,file==nil and "CANCELLED" or nil,file) end)
    if self.job~=job then dispose(release)
    elseif not started or type(release)~="function" then self:_finish(job,"PICKER_ERROR")
    else job.cancel=release end
    return true
end
function Attachments:cancel()
    if self.job then self:_finish(self.job,"CANCELLED"); return true end
    return false
end
function Attachments:removeChat(id)
    if self.job and self.job.chatId==id then self:cancel() end
    local items=self.items[id]
    if items then for _,f in ipairs(items) do self.bytes-=f.size end; self.items[id]=nil end
end
function Attachments:destroy()
    if self.dead then return end
    self.dead=true
    local job=self.job; self.job=nil
    if job then dispose(job.timer); dispose(job.cancel); job.timer=nil; job.cancel=nil end
    table.clear(self.items); self.bytes=0; self.picker=nil; self.changed=nil
end
return Attachments
