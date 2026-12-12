-- Strict bounded JSON decoder for provider data; no code execution or host dependencies.
local Json={}
Json.null=table.freeze({})
local arrayTag={}
function Json.isArray(t) return type(t)=="table" and getmetatable(t)==arrayTag end
function Json.array(t) return setmetatable(t or {},arrayTag) end
function Json.decode(source,historyLimit)
    local limit=historyLimit==131072 and 131072 or 24576
    if type(source)~="string" or #source>limit or utf8.len(source)==nil then return nil,"JSON_SIZE_OR_UTF8" end
    local p,n,count=1,#source,0
    local function fail() error("INVALID_JSON",0) end
    local function ws() while p<=n and source:sub(p,p):match("[ \t\r\n]") do p+=1 end end
    local function hex()
        local h=source:sub(p,p+3); if #h~=4 or not h:match("^%x%x%x%x$") then fail() end
        p+=4; return tonumber(h,16)
    end
    local function str()
        if source:sub(p,p)~='"' then fail() end
        p+=1; local pieces={}
        while p<=n do
            local b=source:byte(p)
            if b==34 then p+=1; return table.concat(pieces) end
            if b<32 then fail() end
            if b==92 then
                p+=1; local c=source:sub(p,p); p+=1
                local escapes={['"']='"',['\\']='\\',['/']='/',b="\b",f="\f",n="\n",r="\r",t="\t"}
                if c=="u" then
                    local v=hex()
                    if v>=0xD800 and v<=0xDBFF then
                        if source:sub(p,p+1)~="\\u" then fail() end
                        p+=2; local low=hex(); if low<0xDC00 or low>0xDFFF then fail() end
                        v=0x10000+(v-0xD800)*1024+low-0xDC00
                    elseif v>=0xDC00 and v<=0xDFFF then fail() end
                    table.insert(pieces,utf8.char(v))
                elseif escapes[c] then table.insert(pieces,escapes[c]) else fail() end
            else
                local start=p
                repeat p+=1; b=source:byte(p) until not b or b==34 or b==92 or b<32
                table.insert(pieces,source:sub(start,p-1))
            end
        end
        fail()
    end
    local parse
    function parse(depth)
        count+=1; if depth>22 or count>8192 then fail() end
        ws(); local c=source:sub(p,p)
        if c=='"' then return str()
        elseif c=="{" or c=="[" then
            local arr=c=="["; local close=arr and "]" or "}"
            local result=arr and Json.array({}) or {}; p+=1; ws()
            if source:sub(p,p)==close then p+=1; return result end
            while true do
                ws()
                local key
                if not arr then key=str(); if result[key]~=nil then fail() end; ws(); if source:sub(p,p)~=":" then fail() end; p+=1 end
                local v=parse(depth+1)
                if arr then table.insert(result,v) else result[key]=v end
                ws(); local tail=source:sub(p,p); p+=1
                if tail==close then return result end
                if tail~="," then fail() end
            end
        elseif source:sub(p,p+3)=="true" then p+=4; return true
        elseif source:sub(p,p+4)=="false" then p+=5; return false
        elseif source:sub(p,p+3)=="null" then p+=4; return Json.null
        else
            local start=p
            if c=="-" then p+=1 end
            local a=source:sub(p,p)
            if a=="0" then p+=1
            elseif a:match("[1-9]") then repeat p+=1 until not source:sub(p,p):match("%d") else fail() end
            if source:sub(p,p)=="." then p+=1; if not source:sub(p,p):match("%d") then fail() end; repeat p+=1 until not source:sub(p,p):match("%d") end
            if source:sub(p,p):match("[eE]") then
                p+=1; if source:sub(p,p):match("[+-]") then p+=1 end
                if not source:sub(p,p):match("%d") then fail() end; repeat p+=1 until not source:sub(p,p):match("%d")
            end
            local v=tonumber(source:sub(start,p-1)); if not v or v~=v or math.abs(v)==math.huge then fail() end
            return v
        end
    end
    local ok,value=pcall(function() local v=parse(1); ws(); if p<=n then fail() end; return v end)
    if not ok then return nil,"INVALID_JSON" end
    return value
end
-- Bounded deterministic serialization for trusted history snapshots.
function Json.encode(value)
    local visited,count,bytes={},0,0
    local parts={}
    local function emit(s)
        bytes+=#s; if bytes>131072 then error("HISTORY_SIZE",0) end
        table.insert(parts,s)
    end
    local function quote(s)
        if utf8.len(s)==nil then error("INVALID_UTF8",0) end
        return '"'..s:gsub('[%z\1-\31\\"]',function(c)
            if c=='"' or c=="\\" then return "\\"..c end
            return string.format("\\u%04x",c:byte())
        end)..'"'
    end
    local function write(v,depth)
        count+=1; if count>8192 or depth>22 then error("HISTORY_LIMIT",0) end
        if v==Json.null then emit("null")
        elseif type(v)=="string" then emit(quote(v))
        elseif type(v)=="boolean" then emit(v and "true" or "false")
        elseif type(v)=="number" then
            if v~=v or math.abs(v)==math.huge then error("INVALID_NUMBER",0) end
            emit(string.format("%.17g",v))
        elseif type(v)=="table" and (getmetatable(v)==nil or Json.isArray(v)) then
            if visited[v] then error("CYCLIC_DATA",0) end
            visited[v]=true
            local n,strings,numbers=0,false,false
            for key in pairs(v) do
                n+=1; if type(key)=="number" then numbers=true else strings=true end
            end
            if Json.isArray(v) or numbers then
                if strings or n~=#v then error("INVALID_ARRAY",0) end
                emit("["); for i=1,#v do if i>1 then emit(",") end; write(v[i],depth+1) end; emit("]")
            else
                local keys={}; for k in pairs(v) do if type(k)~="string" then error("INVALID_KEY",0) end; table.insert(keys,k) end
                table.sort(keys); emit("{")
                for i,k in ipairs(keys) do if i>1 then emit(",") end; emit(quote(k)); emit(":"); write(v[k],depth+1) end
                emit("}")
            end
            visited[v]=nil
        else error("NON_DATA_VALUE",0) end
    end
    local ok,reason=pcall(write,value,1)
    if not ok then return nil,type(reason)=="string" and reason or "HISTORY_ENCODE" end
    return table.concat(parts)
end
return Json
