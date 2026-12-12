-- Independent versioned local project collection. No runtime handles or inherited grants.
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Schema=if script then require(script.Parent.Schema) else require("./Schema")
local Visual=if script then require(script.Parent.VisualData) else require("./VisualData")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Playlists=if script then require(script.Parent.Parent.HostIntegration.Playlists) else require("../HostIntegration/Playlists")
local Sandbox=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Guard=if script then require(script.Parent.Parent.Sandbox.DataGuard) else require("../Sandbox/DataGuard")
local P={MAX_COUNT=100,MAX_ITEM=65536,MAX_TOTAL=2*1024*1024,TYPES={"ui","illustration","scene","educational","playlist","data"}};P.__index=P
local function object(t,keys)
    if type(t)~="table"or t==Json.null or getmetatable(t)~=nil then return false end
    for k in pairs(t)do if type(k)~="string"or not keys[k]then return false end end;return true
end
local function fields(str)local x={};for v in str:gmatch("%S+")do x[v]=true end;return x end
local function integer(v,a,b)return type(v)=="number"and v%1==0 and v>=a and v<=b end
local function title(v)return type(v)=="string"and #v>=1 and #v<=100 and utf8.len(v)~=nil and not v:find("[%c]")and not Attachments.sensitive(v)end
local function validSource(s)
    if s==nil then return nil,true end
    if not object(s,fields("chatId messageId url fixture"))then return nil,false end
    local out={}
    if s.chatId~=nil then if type(s.chatId)~="string"or not s.chatId:match("^chat%-[1-9]%d*$")or #s.chatId>24 then return nil,false end;out.chatId=s.chatId end
    if s.messageId~=nil then if not integer(s.messageId,1,1e9)then return nil,false end;out.messageId=s.messageId end
    if s.url~=nil then local u=Sandbox.url(s.url);if not u then return nil,false end;out.url=u.url end
    if s.fixture~=nil then if type(s.fixture)~="boolean"then return nil,false end;out.fixture=s.fixture end
    return out,true
end
local function hasKind(nodes,kinds)
    for _,n in ipairs(nodes)do if kinds[n.kind]or n.children and hasKind(n.children,kinds)then return true end end;return false
end
local typeKinds={illustration={illustration=true},scene={scene=true},educational={["medical-simulation"]=true,["physics-simulation"]=true,anatomy=true,["knowledge-check"]=true},data={table=true,chart=true}}
function P.validate(raw,assets)
    if not object(raw,fields("version type title descriptor config source"))or raw.version~=1 or not table.find(P.TYPES,raw.type)or not title(raw.title)
       or type(raw.descriptor)~="string"or #raw.descriptor>24576 or utf8.len(raw.descriptor)==nil or Attachments.sensitive(raw.descriptor)then return nil,"INVALID_PROJECT"end
    local decoded=Json.decode(raw.descriptor);if not decoded or not Guard.clean(decoded) or raw.config~=nil and not Guard.clean(raw.config)then return nil,"CREDENTIAL_OR_DATA_BLOCKED"end
    local source,valid=validSource(raw.source);if not valid then return nil,"INVALID_SOURCE"end
    local config={}
    if raw.type=="playlist" then
        if raw.config~=nil and (type(raw.config)~="table"or next(raw.config)~=nil)then return nil,"INVALID_CONFIG"end
        local data=Json.decode(raw.descriptor);local playlists=data and Playlists.restore(data)
        if not playlists or #playlists.order~=1 then return nil,"INVALID_PLAYLIST"end
    else
        local d=Schema.decode(raw.descriptor,assets)
        if not d or #d.issues>0 or typeKinds[raw.type] and not hasKind(d.nodes,typeKinds[raw.type])then return nil,"INVALID_DESCRIPTOR"end
        local state={values=table.clone(d.initial)}
        if raw.config~=nil then
            if not object(raw.config,fields("values"))or type(raw.config.values)~="table"or raw.config.values==Json.null or Json.isArray(raw.config.values)then return nil,"INVALID_CONFIG"end
            local n=0
            for k,v in pairs(raw.config.values)do
                n+=1;if n>24 or type(k)~="string"or type(v)=="string"and Attachments.sensitive(v)or not Visual.update(d,state,k,v)then return nil,"INVALID_CONFIG"end
            end
        end
        config={values=state.values}
    end
    local clean={version=1,type=raw.type,title=raw.title,descriptor=raw.descriptor,config=config,source=source}
    local encoded=Json.encode(clean);if not encoded or #encoded>P.MAX_ITEM then return nil,"PROJECT_SIZE"end
    return clean,encoded
end
function P.new(clock,assets)return setmetatable({clock=clock or os.time,assets=assets,nextId=0,items={},order={},bytes=0,revision=0,deleteSerial=0},P)end
function P:save(raw)
    local clean,encoded=P.validate(raw,self.assets);if not clean then return nil,encoded end
    if #self.order>=P.MAX_COUNT or self.nextId>=1e9 or self.bytes+#encoded>P.MAX_TOTAL then return nil,"PROJECT_LIMIT"end
    local now=self.clock();if not integer(now,0,253402300799)then return nil,"INVALID_DATE"end
    self.nextId+=1;local id="project-"..self.nextId
    self.items[id]={id=id,data=clean,createdAt=now,modifiedAt=now,size=#encoded,encoded=encoded}
    table.insert(self.order,id);self.bytes+=#encoded;self.revision+=1;return id
end
function P:import(text)
    if type(text)~="string"or #text>P.MAX_ITEM then return nil,"PROJECT_SIZE"end
    local raw=Json.decode(text,131072);if not raw then return nil,"INVALID_JSON"end;return self:save(raw)
end
function P:export(id)local p=self.items[id];return p and p.encoded or nil end
function P:open(id)
    local p=self.items[id];if not p then return nil,"NOT_FOUND"end
    local raw=Json.decode(p.encoded,131072);local clean,err=P.validate(raw,self.assets);if not clean then return nil,err end
    if clean.type=="playlist"then return {type="playlist",playlist=assert(Playlists.restore(assert(Json.decode(clean.descriptor))))}end
    local d=Schema.decode(clean.descriptor,self.assets)
    -- Images are validated on import but not automatically loaded by a saved project.
    local function sanitize(nodes)
        for i,n in ipairs(nodes)do
            if n.kind=="image"then nodes[i]={id=n.id,kind="text",text="Image reference "..n.asset.." — review in Media before loading.",size=14,rich=false,visibleWhen=n.visibleWhen}
            elseif n.children then sanitize(n.children)end
        end
    end
    sanitize(d.nodes)
    return {type=clean.type,descriptor=d,localState={values=table.clone(clean.config.values or d.initial),open={},cameras={},animations={}}}
end
function P:_replace(id,raw)
    local item=self.items[id];if not item then return false,"NOT_FOUND"end
    local clean,encoded=P.validate(raw,self.assets);if not clean then return false,encoded end
    if self.bytes-item.size+#encoded>P.MAX_TOTAL then return false,"PROJECT_LIMIT"end
    local now=self.clock();if not integer(now,0,253402300799)then return false,"INVALID_DATE"end
    self.bytes+=#encoded-item.size;item.data=clean;item.encoded=encoded;item.size=#encoded;item.modifiedAt=math.max(item.createdAt,item.modifiedAt,now)
    self.revision+=1;return true
end
function P:rename(id,value)local item=self.items[id];if not item then return false,"NOT_FOUND"end;local raw=assert(Json.decode(item.encoded,131072));raw.title=value;return self:_replace(id,raw)end
function P:saveConfig(id,values)
    local item=self.items[id];if not item or item.data.type=="playlist"then return false,"INVALID_CONFIG"end
    local raw=assert(Json.decode(item.encoded,131072));raw.config={values=values};return self:_replace(id,raw)
end
function P:duplicate(id)
    local item=self.items[id];if not item then return nil,"NOT_FOUND"end
    local raw=assert(Json.decode(item.encoded,131072));if #raw.title<=93 then raw.title..=" (copy)"end;return self:save(raw)
end
function P:reviewDelete(id)
    if not self.items[id]then return nil,"NOT_FOUND"end;self.deleteSerial+=1
    self.pendingDelete={id=id,revision=self.revision,token=self.deleteSerial};return self.deleteSerial
end
function P:delete(token)
    local r=self.pendingDelete;self.pendingDelete=nil
    if not r or r.token~=token or r.revision~=self.revision or not self.items[r.id]then return false,"REVIEW_REQUIRED"end
    self.bytes-=self.items[r.id].size;self.items[r.id]=nil;table.remove(self.order,table.find(self.order,r.id));self.revision+=1;return true
end
function P:list(query,sort,filter,offset)
    query=type(query)=="string"and query:sub(1,100):lower()or "";local found={}
    for _,id in ipairs(self.order)do local item=self.items[id]
        if (filter=="All"or filter==nil or item.data.type==filter)and (query==""or (item.data.title.." "..id.." "..item.data.type):lower():find(query,1,true))then table.insert(found,item)end
    end
    table.sort(found,function(a,b)
        if sort=="Name"then local x,y=a.data.title:lower(),b.data.title:lower();if x~=y then return x<y end
        elseif sort=="Oldest"then if a.createdAt~=b.createdAt then return a.createdAt<b.createdAt end
        else if a.modifiedAt~=b.modifiedAt then return a.modifiedAt>b.modifiedAt end end
        local x,y=tonumber(a.id:match("%d+")),tonumber(b.id:match("%d+"));if sort=="Oldest"then return x<y end;return x>y
    end)
    local rows={};for i=(offset or 0)+1,math.min(#found,(offset or 0)+10)do local x=found[i];rows[#rows+1]={id=x.id,title=x.data.title,type=x.data.type,createdAt=x.createdAt,modifiedAt=x.modifiedAt,size=x.size}end
    return rows,#found
end
function P:records()
    local out={};for _,id in ipairs(self.order)do local x=self.items[id];table.insert(out,{id=id,createdAt=x.createdAt,modifiedAt=x.modifiedAt,data=x.encoded})end;return out
end
function P.restore(records,nextId,clock,assets)
    if type(records)~="table"or #records>P.MAX_COUNT or not integer(nextId,0,1e9)then return nil,"INVALID_PROJECTS"end
    local p=P.new(clock,assets);p.nextId=nextId
    for _,r in ipairs(records)do
        if not object(r,fields("id createdAt modifiedAt data"))or type(r.id)~="string"or not r.id:match("^project%-[1-9]%d*$")or not integer(tonumber(r.id:match("%d+")),1,nextId)or p.items[r.id]
          or not integer(r.createdAt,0,253402300799)or not integer(r.modifiedAt,r.createdAt,253402300799)or type(r.data)~="string"or #r.data>P.MAX_ITEM then return nil,"INVALID_PROJECTS"end
        local raw=Json.decode(r.data,131072);local data,encoded=P.validate(raw,assets)
        if not data or p.bytes+#encoded>P.MAX_TOTAL then return nil,"INVALID_PROJECTS"end
        p.items[r.id]={id=r.id,createdAt=r.createdAt,modifiedAt=r.modifiedAt,data=data,encoded=encoded,size=#encoded};p.bytes+=#encoded;table.insert(p.order,r.id)
    end;return p
end
return P
