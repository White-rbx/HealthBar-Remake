-- Explicit GET-only public-data adapter. Never sends chat text, files, identifiers, or credentials.
local S=if script then require(script.Parent.Sandbox) else require("./Sandbox")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Guard=if script then require(script.Parent.DataGuard) else require("./DataGuard")
local C={MAX_BYTES=24576,MAX_DOWNLOAD=512*1024,MAX_STORAGE=2*1024*1024,CACHE_LIMIT=8,TTL=30,MAX_ACTIVE=2}
C.__index=C
local function count(t)local n=0;for _ in pairs(t)do n+=1 end;return n end
local function dispose(fn) if type(fn)=="function" then pcall(fn) end end
local function safeText(v,max)
    return type(v)=="string" and #v<=max and utf8.len(v)~=nil and not v:find("[%z\1-\8\11\12\14-\31\127]") and not Attachments.sensitive(v)
end
local function cursor(v) return v==nil or (type(v)=="string" and #v<=24 and v:match("^[%w_%-]+$")~=nil) end
local types={txt="text/plain",csv="text/csv",json="application/json",png="image/png"}
function C.file(meta)
    if type(meta)~="table" or type(meta.name)~="string" or #meta.name>64 or not meta.name:match("^[%w_%-][%w_%.%-]*$")
        or meta.name:find("..",1,true) or Attachments.sensitive(meta.name) or meta.name:lower():find("config",1,true)
        or meta.name:lower():find("credential",1,true) or meta.name:lower():find("secret",1,true)
        or type(meta.size)~="number" or meta.size%1~=0 or meta.size<1 or meta.size>C.MAX_DOWNLOAD then return nil,"INVALID_FILE" end
    local mime=types[meta.name:lower():match("%.([a-z]+)$")]
    if mime~=meta.mime or not mime then return nil,"INVALID_FILE" end
    return {name=meta.name,mime=mime,size=meta.size}
end
local function be(s,i) local a,b,c,d=s:byte(i,i+3);if not d then return nil end;return ((a*256+b)*256+c)*256+d end
local function pngFile(data)
    if data:sub(1,8)~="\137PNG\r\n\26\n" then return false end
    local i,header,image,ended=9,false,false,false
    while i<=#data do
        if i+11>#data then return false end
        local len=be(data,i);local typ=data:sub(i+4,i+7)
        if len>#data-i-11 or ended then return false end
        if not header then
            if typ~="IHDR" or len~=13 then return false end
            local w,h=be(data,i+8),be(data,i+12);if w<1 or h<1 or w>2048 or h>2048 then return false end
            header=true
        elseif typ=="IDAT" then image=true
        elseif typ=="PLTE" and not image then if len<3 or len>768 or len%3~=0 then return false end
        elseif typ=="IEND" and len==0 and image then ended=true
        else return false end -- reject metadata/unknown chunks; no image decode performed here
        i+=len+12
    end
    return ended and i==#data+1
end
function C.validateFile(meta,data,mime)
    local f=C.file(meta)
    if not f or type(data)~="string" or #data~=f.size or mime~=f.mime then return nil,"INVALID_FILE" end
    if mime=="image/png" then if not pngFile(data) then return nil,"INVALID_SIGNATURE" end
    else
        if not safeText(data,C.MAX_DOWNLOAD) then return nil,"CREDENTIAL_OR_TEXT_BLOCKED" end
        if mime=="application/json" then local parsed=Json.decode(data);if parsed==nil then return nil,"INVALID_JSON"end;if not Guard.clean(parsed)then return nil,"CREDENTIAL_OR_TEXT_BLOCKED"end end
    end
    return {name=f.name,mime=f.mime,size=f.size,data=data}
end
function C.new(sandbox,env,options)
    return setmetatable({sandbox=sandbox,env=env,adapter=options.publicTransport,sink=options.downloadSink,active={},cache={},serial=0,
        rate={},saved={},storage=0,reserved=0,peakActive=0,peakCache=0,dead=false},C)
end
function C:now()return self.env.now and self.env.now() or os.clock()end
function C:boundary(url)
    if not S.url(url) or not self.adapter or type(self.adapter.validateDestination)~="function" then return false end
    local ok,allowed=pcall(self.adapter.validateDestination,url);return ok and allowed==true
end
function C:identity(kind,meta)
    if kind=="download" then
        local f=C.file(meta);return f and (f.name.."-"..f.size.."-"..f.mime:gsub("[^%w]","-"))
    end
    if table.find({"json","text","metadata"},kind) then return kind end
end
function C:review(chat,raw,kind,meta)
    local identity=self:identity(kind,meta);if not identity then return nil,"INVALID_REQUEST" end
    return self.sandbox:request(chat,kind=="download" and "download" or "public-read",raw,identity)
end
function C:_finish(job,status,result)
    if self.active[job.id]~=job then return end
    self.active[job.id]=nil
    if job.file then self.reserved-=job.file.size end
    self.sandbox:finish(job.token,status)
    dispose(job.timer);dispose(job.cancel);job.timer=nil;job.cancel=nil
    if job.callback then pcall(job.callback,status,result) end
end
function C:cancel(id)
    local j=self.active[id];if not j then return false end; self:_finish(j,"CANCELLED");return true
end
function C:_cache(key,value)
    if count(self.cache)>=C.CACHE_LIMIT and not self.cache[key] then
        local oldest,when;for k,v in pairs(self.cache)do if not when or v.at<when then oldest,when=k,v.at end end;self.cache[oldest]=nil
    end
    self.cache[key]={at=self:now(),value=value};self.peakCache=math.max(self.peakCache,count(self.cache))
end
function C:clearChat(chat)
    for id,j in pairs(table.clone(self.active))do if j.chat==chat then self:cancel(id) end end
    for k in pairs(self.cache)do if k:sub(1,#chat+1)==chat.."|" then self.cache[k]=nil end end
end
function C:start(chat,raw,kind,grant,callback,opts)
    opts=opts or {}
    local u=S.url(raw);local identity=self:identity(kind,opts.file)
    if self.dead or not u or not identity or not cursor(opts.cursor) then return nil,"DESTINATION_DENIED" end
    local file=kind=="download" and C.file(opts.file) or nil
    if count(self.active)>=2 then return nil,"BUSY" end
    if file then
        if not self.sink or self.sink.nonOverwrite~=true or self.saved[file.name:lower()] or self.storage+self.reserved+file.size>C.MAX_STORAGE then return nil,"DOWNLOAD_LIMIT" end
        for _,j in pairs(self.active)do if j.file and j.file.name:lower()==file.name:lower() then return nil,"DUPLICATE_FILE" end end
    end
    local time=self:now()
    local kept={};for _,t in ipairs(self.rate)do if time-t<60 then table.insert(kept,t) end end;self.rate=kept
    if #self.rate>=12 then return nil,"RATE_LIMIT" end
    self.serial+=1;local id=self.serial;local op=file and "download" or "public-read"
    local token,err=self.sandbox:begin(chat,op,u.url,identity,grant,function()self:cancel(id)end)
    if not token then return nil,err end
    if not self:boundary(u.url) then self.sandbox:finish(token);return nil,"DESTINATION_DENIED" end
    local key=chat.."|"..u.url.."|"..kind.."|"..(opts.cursor or "")
    local cached=self.cache[key]
    if not file and not opts.refresh and cached and time-cached.at<=C.TTL and self.sandbox:valid(token,cached.value.source) and self:boundary(cached.value.source) then
        self.sandbox:finish(token);pcall(callback,"CACHED",cached.value);return id
    end
    if not self.env.after then self.sandbox:finish(token);return nil,"SCHEDULER_UNAVAILABLE" end
    local j={id=id,chat=chat,token=token,callback=callback,file=file,final=u.url,redirects=0}
    self.active[id]=j; self.peakActive=math.max(self.peakActive,count(self.active))
    if file then self.reserved+=file.size end
    table.insert(self.rate,time)
    local function current()return self.active[id]==j and self.sandbox:valid(token) end
    local function redirect(url)
        if not current() then return false end
        local dest=S.url(url)
        if j.redirects>=3 or not dest or not self.sandbox:valid(token,dest.url) or not self:boundary(dest.url) then self:_finish(j,"REDIRECT_DENIED");return false end
        j.redirects+=1;j.final=dest.url;return true
    end
    local function success(response)
        if not current() then return end
        if type(response)~="table" or response.status~=200 or response.finalUrl~=j.final or not self:boundary(j.final) or not self.sandbox:valid(token,j.final) then self:_finish(j,"INVALID_RESPONSE");return end
        if file then
            local value,why=C.validateFile(file,response.body,response.mime)
            if not value then self:_finish(j,why);return end
            -- Host must atomically create only in its dedicated downloads collection, never overwrite.
            local ok,saved=pcall(self.sink.save,{name=value.name,mime=value.mime,size=value.size,data=value.data,destination="downloads"})
            if not current() then return end
            if not ok or saved~=true then self:_finish(j,"SAVE_UNAVAILABLE");return end
            self.saved[file.name:lower()]=true;self.storage+=file.size
            self:_finish(j,"SAVED",{name=file.name,size=file.size,source=j.final,fixture=self.adapter.kind=="fixture" or self.sink.kind=="fixture"});return
        end
        local text=response.body
        if not safeText(text,C.MAX_BYTES) or not cursor(response.nextCursor) then self:_finish(j,"INVALID_RESPONSE");return end
        local data
        if kind=="json" or kind=="metadata" then
            if response.mime~="application/json" then self:_finish(j,"INVALID_MIME");return end
            data=Json.decode(text);if data==nil then self:_finish(j,"MALFORMED_JSON");return end
            if not Guard.clean(data) then self:_finish(j,"INVALID_RESPONSE");return end
        elseif response.mime~="text/plain" then self:_finish(j,"INVALID_MIME");return end
        local value={source=j.final,retrievedAt=self:now(),fixture=self.adapter.kind=="fixture",kind=kind,text=text,data=data,nextCursor=response.nextCursor}
        self:_cache(key,value);self:_finish(j,"COMPLETED",value)
    end
    local ok,timer=pcall(self.env.after,15,function()self:_finish(j,"TIMEOUT")end)
    if not ok or type(timer)~="function" then self:_finish(j,"SCHEDULER_UNAVAILABLE");return id end
    j.timer=timer
    local started,handle=pcall(self.adapter.start,{url=u.url,method="GET",kind=kind,cursor=opts.cursor,maxBytes=file and file.size or C.MAX_BYTES},
        {redirect=redirect,success=success,failure=function()self:_finish(j,"TRANSPORT_ERROR")end,
        progress=function(bytes)if current() and file and type(bytes)=="number" and bytes==bytes and bytes>=0 and bytes<=file.size then j.progress=bytes;if opts.progress then pcall(opts.progress,bytes,file.size) end end end})
    if self.active[id]~=j then dispose(handle)
    elseif not started or type(handle)~="function" then self:_finish(j,"TRANSPORT_ERROR")
    else j.cancel=handle end
    return id
end
-- Only construct data-only table/chart nodes from validated scalar JSON, never trust remote descriptor objects.
function C.visual(result,chart)
    if type(result)~="table" or type(result.data)~="table" or not Json.isArray(result.data) then return nil,"UNSUPPORTED_DATA" end
    local rows,points={},{}
    for i,v in ipairs(result.data)do
        if i>16 then break end
        if type(v)=="number" and v==v and math.abs(v)<=1e9 then
            table.insert(rows,Json.array({tostring(i),v}));table.insert(points,{label=tostring(i),value=v})
        else return nil,"UNSUPPORTED_DATA" end
    end
    if #rows==0 then return nil,"UNSUPPORTED_DATA" end
    local n
    if chart=="illustration"then
        local largest=1;for _,p in ipairs(points)do largest=math.max(largest,math.abs(p.value))end
        local shapes=Json.array({{kind="line",x=0,y=.5,x2=1,y2=.5,color="#A0A0A0",thickness=2}})
        for i,p in ipairs(points)do
            local h=.45*math.abs(p.value)/largest
            if h>=.001 then table.insert(shapes,{kind="rect",x=(i-1)/#points+.01,y=p.value>=0 and .5-h or .5,w=math.max(.01,1/#points-.02),h=h,color=p.value>=0 and "#69B9FF" or "#FFBC72"})end
        end
        n={id="data",kind="illustration",title="Retrieved numeric data — schematic",width=320,height=180,shapes=shapes}
    elseif chart=="exercise"then
        n={id="data",kind="knowledge-check",mode="numeric",question="How many displayed numeric data points are in the retrieved table?",answer=#rows,tolerance=0,explanation="The displayed dataset contains "..#rows.." numeric items."}
    elseif chart then n={id="data",kind="chart",chart="bar",title="Retrieved numeric data",points=Json.array(points)}
    else n={id="data",kind="table",headings=Json.array({"Index","Value"}),rows=Json.array(rows)}end
    local nodes=Json.array({{id="source",kind="text",text=(result.fixture and "Fixture source: " or "Retrieved source: ")..result.source..(#result.data>16 and " (first 16 numeric entries)"or "")}})
    if chart=="exercise"then table.insert(nodes,{id="exercise_table",kind="table",headings=Json.array({"Index","Value"}),rows=Json.array(rows)})end
    table.insert(nodes,n);return {version=1,nodes=nodes}
end
function C:destroy() self.dead=true;for id in pairs(table.clone(self.active))do self:cancel(id) end;table.clear(self.cache)end
return C
