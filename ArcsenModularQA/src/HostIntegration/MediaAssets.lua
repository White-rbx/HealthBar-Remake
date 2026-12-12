-- Metadata only. Explicit public search adapter, no automatic Creator Store requests.
local S=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Registry=if script then require(script.Parent.Parent.Animation.AnimationRegistry) else require("../Animation/AnimationRegistry")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local A={TYPES={"Audio","Image","Decal","Video"},MAX_CACHE=8};A.__index=A
local builtins={}
local function queryIdentity(kind,q) return kind.."-"..q:gsub(".",function(c)return string.format("%02x",c:byte())end) end
for _,char in ipairs({"Mascot","Pet"})do for _,action in ipairs(Registry.order[char])do for _,id in ipairs(Registry[char][action].frames)do builtins[id]=true end end end
function A.id(v)return type(v)=="string" and #v<=20 and v:match("^[1-9]%d*$")~=nil and (#v<20 or v<="18446744073709551615") end
local function text(v,n)return type(v)=="string" and #v>=1 and #v<=n and utf8.len(v)~=nil and not v:find("[%c]") and not Attachments.sensitive(v) end
function A.validate(m)
    if type(m)~="table" or not A.id(m.id) or not table.find(A.TYPES,m.type) or not text(m.name,100) or type(m.available)~="boolean" or type(m.permission)~="boolean" then return nil,"INVALID_ASSET" end
    local out={id=m.id,type=m.type,name=m.name,available=m.available,permission=m.permission}
    if m.fixture~=nil then if type(m.fixture)~="boolean"then return nil,"INVALID_ASSET"end;out.fixture=m.fixture end
    if m.creator~=nil then if not text(m.creator,80)then return nil,"INVALID_ASSET"end;out.creator=m.creator end
    if m.imageId~=nil then if m.type~="Decal" or not A.id(m.imageId)then return nil,"INVALID_ASSET"end;out.imageId=m.imageId end
    return out
end
function A.new(sandbox,env,options,assets)
    local self=setmetatable({sandbox=sandbox,env=env,adapter=options.assetSearchAdapter,public=options.publicTransport,assets=assets,
        approved={},results={},cache={},order={},job=nil,serial=0,rate={},peakCache=0,dead=false},A)
    for i,m in ipairs(type(options.approvedMedia)=="table" and options.approvedMedia or {})do if i>128 then break end;local x=A.validate(m);if x and x.available and x.permission then self.approved[x.type.."|"..x.id]=x end end
    return self
end
function A:approvedAsset(chat,kind,id)
    if not A.id(id) then return nil end
    if kind=="Image" and (builtins[id] or Icons.image(id,self.assets)) then return {id=id,type="Image",name="Approved direct image",available=true,permission=true} end
    local key=kind.."|"..id
    local page=self.results[chat];local now=self.env.now and self.env.now() or os.clock()
    local m=self.approved[key] or (page and now<=page.expires and page.items[key])
    if m and m.available and m.permission then return table.clone(m) end
end
function A:resolve(chat,kind,id)
    local m=self:approvedAsset(chat,kind,id);if not m then return nil,"UNAVAILABLE_OR_UNAPPROVED" end
    if kind=="Image" then return "rbxassetid://"..id end
    if kind=="Decal" and m.imageId then return "rbxassetid://"..m.imageId end
    return nil,"UNSUPPORTED_IMAGE_TYPE"
end
function A.musicQuery(textValue)
    if not text(textValue,120)then return nil end
    local q=textValue:match("^[Pp]lay me some (.+) music%.?$") or textValue:match("^[Pp]lay (.+) music%.?$")
    if q and #q<=80 and q:match("^[%w%s%-]+$")then return q end
end
function A:review(chat,kind,query,resolve)
    if not table.find(A.TYPES,kind) or not text(query,80) or not self.adapter then return nil,"ASSET_SEARCH_UNAVAILABLE" end
    if resolve and (kind~="Decal" or not A.id(query))then return nil,"INVALID_ASSET"end
    local identity=queryIdentity(kind,query)
    return self.sandbox:request(chat,resolve and "decal-resolve" or "asset-search",self.adapter.endpoint,identity)
end
local function dispose(fn)if type(fn)=="function"then pcall(fn)end end
function A:cancel()
    local j=self.job;self.job=nil;if not j then return end
    self.sandbox:finish(j.token);dispose(j.timer);dispose(j.cancel);pcall(j.callback,"CANCELLED")
end
function A:start(chat,kind,query,grant,callback,cursor,resolve)
    if self.dead or self.job or not self.adapter or not text(query,80) or not table.find(A.TYPES,kind) or cursor and (type(cursor)~="string" or #cursor>24 or not cursor:match("^[%w_%-]+$"))then return false,"INVALID_REQUEST"end
    if resolve and (kind~="Decal" or not A.id(query))then return false,"INVALID_ASSET"end
    local dest=S.url(self.adapter.endpoint);if not dest then return false,"INVALID_DESTINATION"end
    local identity=queryIdentity(kind,query)
    local token,why=self.sandbox:begin(chat,resolve and "decal-resolve" or "asset-search",dest.url,identity,grant,function()self:cancel()end)
    if not token then return false,why end
    local ok,allowed=pcall(self.public.validateDestination,dest.url);if not ok or allowed~=true then self.sandbox:finish(token);return false,"DESTINATION_DENIED"end
    local key=chat.."|"..kind.."|"..query.."|"..(cursor or "").."|"..tostring(resolve==true)
    local now=self.env.now and self.env.now() or os.clock()
    local hit=self.cache[key]
    if hit and now-hit.at<=30 then
        local approved={};for _,m in ipairs(hit.value.items)do if m.available and m.permission then approved[m.type.."|"..m.id]=m end end
        self.results[chat]={items=approved,expires=hit.at+30};self.sandbox:finish(token);callback("CACHED",hit.value);return true
    end
    local rate={};for _,t in ipairs(self.rate)do if now-t<60 then table.insert(rate,t)end end;self.rate=rate
    if #rate>=12 then self.sandbox:finish(token);return false,"RATE_LIMIT"end;table.insert(rate,now)
    self.serial+=1;local j={token=token,callback=callback,id=self.serial,chat=chat};self.job=j
    local function finish(code,value)
        if self.job~=j then return end;self.job=nil;self.sandbox:finish(token);dispose(j.timer);dispose(j.cancel);pcall(callback,code,value)
    end
    if not self.env.after then finish("UNAVAILABLE");return false,"UNAVAILABLE"end
    local timerOK,timer=pcall(self.env.after,15,function()finish("TIMEOUT")end);if not timerOK or type(timer)~="function"then finish("UNAVAILABLE");return false,"UNAVAILABLE"end;j.timer=timer
    local started,handle=pcall(self.adapter.start,{type=kind,query=query,cursor=cursor,resolve=resolve==true,endpoint=dest.url,limit=20},{
        redirect=function(url) if url~=dest.url then finish("REDIRECT_DENIED");return false end;return self.sandbox:valid(token,dest.url) end,
        success=function(raw)
            if self.job~=j or not self.sandbox:valid(token,dest.url) then return end
            if type(raw)~="table" or type(raw.items)~="table" or #raw.items>20 or raw.nextCursor and (type(raw.nextCursor)~="string" or #raw.nextCursor>24 or not raw.nextCursor:match("^[%w_%-]+$"))then finish("INVALID_RESPONSE");return end
            local result={items={},fixture=self.adapter.kind=="fixture",nextCursor=raw.nextCursor};local approved={}
            local seen={}
            for _,v in ipairs(raw.items)do local m=A.validate(v);if not m or m.type~=kind or resolve and m.id~=query or seen[m.id]then finish("INVALID_RESPONSE");return end
                seen[m.id]=true;m.fixture=result.fixture;table.insert(result.items,m);if m.available and m.permission then approved[m.type.."|"..m.id]=m end
            end
            -- Approval metadata is per ChatID and replaced on each completed page. Fresh playback consent still required.
            self.results[chat]={items=approved,expires=now+30}
            if not self.cache[key] then if #self.order>=A.MAX_CACHE then self.cache[table.remove(self.order,1)]=nil end;table.insert(self.order,key)end
            self.cache[key]={at=now,value=result};self.peakCache=math.max(self.peakCache,#self.order);finish("COMPLETED",result)
        end,failure=function()finish("UNAVAILABLE")end})
    if self.job~=j then dispose(handle)elseif not started or type(handle)~="function"then finish("UNAVAILABLE")else j.cancel=handle end
    return true
end
function A:clearChat(chat) if self.job and self.job.chat==chat then self:cancel()end; self.results[chat]=nil;for i=#self.order,1,-1 do local k=self.order[i];if k:sub(1,#chat+1)==chat.."|"then self.cache[k]=nil;table.remove(self.order,i)end end end
function A:destroy()self.dead=true;self:cancel();table.clear(self.cache);table.clear(self.order);table.clear(self.results)end
return A
