-- Session-scoped capability authority. No network, file access, or code execution.
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local S={}
S.__index=S
S.keys={AI="AllowAI",URL="URLConnection",Explorer="OpenExplorer",Cam="AllowCam",Download="AllowDownloadFile",Media="AllowMedia",AssetSearch="AllowAssetSearch",Drawing="AllowDrawing"}
S.dependencies={Cam={"Explorer"},Download={"URL"},AssetSearch={"URL"}}
S.operations={
 ["public-read"]={"URL"},["download"]={"Download","URL"},["asset-search"]={"AssetSearch","URL"},
 ["decal-resolve"]={"AssetSearch","URL"},["owned-explore"]={"Explorer"},["host-explore"]={"Explorer"},
 ["owned-camera"]={"Cam","Explorer"},["play-media"]={"Media"},["provider-search"]={"AI","URL"},
 ["drawing"]={"Drawing"},["preview-image"]={"Media"},
}
local function count(t) local n=0;for _ in pairs(t) do n+=1 end;return n end
local function simple(v,n) return type(v)=="string" and #v>=1 and #v<=n and v:match("^[%w_.%-]+$")~=nil end
-- Deliberately no arbitrary query strings, credentials, ports, IP literals, encoded paths or fragments.
-- Actual host must additionally attest DNS/IP, public routing and redirect boundary checks per request.
function S.url(raw)
    if type(raw)~="string" or #raw>384 or raw:find("[%c%s]") then return nil,"INVALID_DESTINATION" end
    local host,path=raw:match("^https://([^/]+)(/.*)$")
    if not host then host=raw:match("^https://([^/]+)$"); path="/" end
    if not host or #host>253 or not host:match("^[%w%.%-]+$") or host:find("..",1,true) then return nil,"INVALID_DESTINATION" end
    host=host:lower()
    if not host:match("^[a-z][a-z0-9.%-]*%.[a-z][a-z]+$") or host:match("^%d") or host:find("xn%-%-") then return nil,"INVALID_DESTINATION" end
    for part in host:gmatch("[^.]+") do if #part>63 or part:match("^%-") or part:match("%-$") then return nil,"INVALID_DESTINATION" end end
    local last=host:match("%.([a-z]+)$")
    if table.find({"local","localhost","internal","lan","home","test","invalid","onion"},last) then return nil,"INVALID_DESTINATION" end
    if not path:match("^/[%w_%.%-%~/]*$") or path:find("..",1,true) or path:find("//",1,true) then return nil,"INVALID_DESTINATION" end
    if Attachments.sensitive(path) then return nil,"INVALID_DESTINATION" end
    local lower=path:lower()
    for _,k in ipairs({"token","password","secret","credential","apikey","api-key","session","auth"}) do
        if lower:find(k,1,true) then return nil,"INVALID_DESTINATION" end
    end
    for part in path:gmatch("[^/]+") do if #part>48 then return nil,"INVALID_DESTINATION" end end
    return {url="https://"..host..path,domain=host}
end
local function adapter(a) return type(a)=="table" and a.authorized==true and (a.kind=="host" or a.kind=="fixture") end
function S.new(state,options,changed)
    options=options or {}
    local transport=options.publicTransport
    local public=adapter(transport) and transport.publicBoundary==true and type(transport.start)=="function" and type(transport.validateDestination)=="function"
    local media=options.mediaAdapter
    local providerSearch=false
    if type(options.provider)=="table" and type(options.provider.models)=="table" and (options.provider.kind=="fixture" or options.provider.searchBoundary==true and type(options.provider.validateSearchDestination)=="function") then
        for _,m in ipairs(options.provider.models) do if type(m)=="table" and m.search==true and S.url(m.searchEndpoint) then providerSearch=true end end
    end
    return setmetatable({state=state,options=options,changed=changed,serial=0,pending={},grants={},active={},recent={},dead=false,
        public=public,providerSearch=providerSearch,support={AI=options.provider~=nil,URL=public or providerSearch,Explorer=true,Cam=true,Download=public and adapter(options.downloadSink) and type(options.downloadSink.save)=="function",
            Media=true,AssetSearch=public and adapter(options.assetSearchAdapter) and type(options.assetSearchAdapter.start)=="function",
            Drawing=adapter(options.drawingAdapter) and type(options.drawingAdapter.mount)=="function"},danger=false,dangerStep=0},S)
end
function S:notify() if self.changed then pcall(self.changed) end end
function S:publicAvailable()
    local a=self.options.publicTransport
    return adapter(a) and a.publicBoundary==true and type(a.start)=="function" and type(a.validateDestination)=="function"
end
function S:effective(cap)
    if self.dead or not self.support[cap] or self.state.settings[S.keys[cap]]~=true then return false end
    if cap=="URL" and not self:publicAvailable() and not self.providerSearch then return false end
    if cap=="Download" and (not self:publicAvailable() or not adapter(self.options.downloadSink) or self.options.downloadSink.nonOverwrite~=true)then return false end
    if cap=="AssetSearch" and (not self:publicAvailable() or not adapter(self.options.assetSearchAdapter))then return false end
    if cap=="Drawing" and not adapter(self.options.drawingAdapter)then return false end
    for _,d in ipairs(S.dependencies[cap] or {}) do if not self:effective(d) then return false end end
    return true
end
function S:eligible(op)
    if not S.operations[op] then return false end
    for _,cap in ipairs(S.operations[op]) do if not self:effective(cap) then return false end end
    if op=="public-read" and not self:publicAvailable() or op=="provider-search" and not self.providerSearch then return false end
    if op=="play-media" then return (adapter(self.options.mediaAdapter) and type(self.options.mediaAdapter.open)=="function") or self.options.nativeMediaAuthorized==true end
    if op=="host-explore" then return adapter(self.options.explorerSnapshot) and type(self.options.explorerSnapshot.read)=="function" end
    return true
end
function S:_claim(chat,op,url,identity)
    if self.dead or not self.state.chats[chat] or not self:eligible(op) or not simple(identity or op,192) then return nil,"CAPABILITY_UNAVAILABLE" end
    local remote=op=="public-read" or op=="download" or op=="asset-search" or op=="decal-resolve" or op=="provider-search"
    local u
    if remote then u=S.url(url); if not u then return nil,"INVALID_DESTINATION" end
    elseif url~=nil then return nil,"INVALID_DESTINATION" end
    return {chatId=chat,op=op,url=u and u.url,domain=u and u.domain,identity=identity or op}
end
function S:request(chat,op,url,identity)
    local c,err=self:_claim(chat,op,url,identity); if not c then return nil,err end
    if count(self.pending)>=16 then return nil,"PERMISSION_LIMIT" end
    self.serial+=1; local id=self.serial; self.pending[id]=c
    return {id=id,chatId=chat,operation=op,url=c.url,domain=c.domain,capabilities=table.clone(S.operations[op]),identity=c.identity}
end
function S:decide(id,scope)
    local c=self.pending[id]; self.pending[id]=nil
    if not c or not self.state.chats[c.chatId] or not self:eligible(c.op) then return nil,"STALE_PERMISSION" end
    if scope=="deny" then self:notify(); return nil,"DENIED" end
    if not table.find({"once","chat","domain","script"},scope) then return nil,"INVALID_SCOPE" end
    if (scope=="domain" or scope=="chat") and c.op~="public-read" and c.op~="asset-search" and c.op~="decal-resolve" then return nil,"INVALID_SCOPE" end
    if scope=="domain" and not c.domain or scope=="script" and c.domain then return nil,"INVALID_SCOPE" end
    if count(self.grants)>=64 then return nil,"PERMISSION_LIMIT" end
    self.serial+=1; local grant=self.serial; c.scope=scope; c.id=grant; self.grants[grant]=c; self:notify()
    return grant
end
local function matches(g,c)
    if g.op~=c.op or g.identity~=c.identity then return false end
    if g.scope~="domain" and g.chatId~=c.chatId then return false end
    if g.scope=="once" or g.scope=="script" then return c.url==g.url end
    return c.domain==g.domain
end
function S:find(chat,op,url,identity)
    local c=self:_claim(chat,op,url,identity); if not c then return nil end
    for id,g in pairs(self.grants) do if matches(g,c) and not g.consumed then return id end end
end
function S:begin(chat,op,url,identity,grant,onCancel)
    local c,err=self:_claim(chat,op,url,identity); if not c then return nil,err end
    local g=self.grants[grant]
    if not g or g.consumed or not matches(g,c) then return nil,"PERMISSION_REQUIRED" end
    if count(self.active)>=8 then return nil,"ACTIVE_LIMIT" end
    if g.scope=="once" then g.consumed=true end
    self.serial+=1; local token=self.serial
    self.active[token]={claim=c,grant=grant,cancel=onCancel}; self:notify();return token
end
function S:valid(token,url)
    local a=self.active[token]; if not a or not self:eligible(a.claim.op) or not self.state.chats[a.claim.chatId] then return false end
    local g=self.grants[a.grant]; if not g then return false end
    if url~=nil then
        local c=self:_claim(a.claim.chatId,a.claim.op,url,a.claim.identity); if not c or not matches(g,c) then return false end
    end
    return true
end
function S:finish(token,status)
    local a=self.active[token]; if not a then return false end
    self.active[token]=nil
    local code=type(status)=="string" and #status<=32 and status:match("^[A-Z_]+$") and status or "RELEASED"
    table.insert(self.recent,1,{operation=a.claim.op,domain=a.claim.domain or "local",status=code});while #self.recent>8 do table.remove(self.recent)end
    local g=self.grants[a.grant]; if g and g.scope=="once" then self.grants[a.grant]=nil end
    self:notify();return true
end
function S:cancel(token)
    local a=self.active[token]; if not a then return false end
    self:finish(token,"CANCELLED"); if type(a.cancel)=="function" then pcall(a.cancel) end; return true
end
function S:revoke(id)
    self.grants[id]=nil
    for t,a in pairs(table.clone(self.active)) do if a.grant==id then self:cancel(t) end end
    self:notify()
end
function S:revalidate()
    for id,g in pairs(table.clone(self.grants)) do if not self:eligible(g.op) then self:revoke(id) end end
    for id,p in pairs(self.pending) do if not self:eligible(p.op) then self.pending[id]=nil end end
    self:notify()
end
function S:revokeOperation(chat,op)
    for id,g in pairs(table.clone(self.grants))do if g.chatId==chat and g.op==op then self:revoke(id)end end
    for id,c in pairs(self.pending)do if c.chatId==chat and c.op==op then self.pending[id]=nil end end
end
function S:dropChat(chat)
    for t,a in pairs(table.clone(self.active)) do if a.claim.chatId==chat then self:cancel(t) end end
    for id,g in pairs(table.clone(self.grants)) do if g.chatId==chat then self:revoke(id) end end
    for id,c in pairs(self.pending) do if c.chatId==chat then self.pending[id]=nil end end
end
function S:reset()
    table.clear(self.pending); table.clear(self.grants); for t in pairs(table.clone(self.active)) do self:cancel(t) end;table.clear(self.recent); self:notify()
end
function S:inspect()
    local out={grants={},active={},recent={}};for i,v in ipairs(self.recent)do out.recent[i]=table.clone(v)end
    for id,g in pairs(self.grants) do table.insert(out.grants,{id=id,operation=g.op,scope=g.scope,domain=g.domain or "local",chatId=g.chatId,used=g.consumed==true}) end
    for id,a in pairs(self.active) do table.insert(out.active,{id=id,operation=a.claim.op,domain=a.claim.domain or "local",chatId=a.claim.chatId}) end
    table.sort(out.grants,function(a,b) return a.id<b.id end); table.sort(out.active,function(a,b) return a.id<b.id end);return out
end
function S:dangerConfirm()
    if self.danger then self.danger=false;self.dangerStep=0; self:reset();return "Disabled" end
    self.dangerStep+=1; if self.dangerStep==2 then self.danger=true;self.dangerStep=0; return "Enabled — bounded diagnostics only" end
    return "Confirm again — no safety caps are removed"
end
function S:destroy() self:reset();self.dead=true;self.danger=false;self.dangerStep=0; self.changed=nil end
return S
