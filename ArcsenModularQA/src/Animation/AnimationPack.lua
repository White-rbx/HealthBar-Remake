-- Bounded, strict data-only custom animation format. IDs are direct image references, never URLs/code.
local Registry=if script then require(script.Parent.AnimationRegistry) else require("./AnimationRegistry")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Pack={VERSION=1,MAX_BYTES=24576,MAX_FRAMES=32,MAX_FPS=20}
function Pack.validId(id)
    return type(id)=="string" and #id<=20 and id:match("^[1-9]%d*$")~=nil and (#id<20 or id<="18446744073709551615")
end
local function object(t,allowed)
    if type(t)~="table" or t==Json.null or getmetatable(t)~=nil then return false end
    for k in pairs(t) do if not allowed[k] then return false end end
    return true
end
function Pack.empty()
    local p={version=1,Mascot={},Pet={}}
    for _,char in ipairs({"Mascot","Pet"}) do
        for _,action in ipairs(Registry.order[char]) do
            p[char][action]={frames=Json.array({}),fps=math.max(1,Registry[char][action].fps),loop=Registry[char][action].loop}
        end
    end
    return p
end
function Pack.validate(raw)
    if not object(raw,{version=true,Mascot=true,Pet=true}) or raw.version~=1 then return nil,"PACK_VERSION_OR_FIELDS" end
    local out=Pack.empty()
    for _,char in ipairs({"Mascot","Pet"}) do
        local actions=raw[char]
        if not object(actions,Registry[char]) then return nil,"PACK_ACTIONS_"..char end
        for _,action in ipairs(Registry.order[char]) do
            local a=actions[action]
            if not object(a,{frames=true,fps=true,loop=true}) then return nil,"PACK_ACTION_FIELDS" end
            if type(a.fps)~="number" or a.fps%1~=0 or a.fps<1 or a.fps>Pack.MAX_FPS or type(a.loop)~="boolean" then return nil,"PACK_FPS_OR_LOOP" end
            local f=a.frames
            if type(f)~="table" or f==Json.null or (getmetatable(f)~=nil and not Json.isArray(f)) or #f>Pack.MAX_FRAMES then return nil,"PACK_FRAME_LIMIT" end
            local n=0
            for k,id in pairs(f) do
                if type(k)~="number" or k%1~=0 or k<1 or k>#f or not Pack.validId(id) then return nil,"PACK_FRAME_ID" end
                n+=1
            end
            if n~=#f then return nil,"PACK_FRAME_ORDER" end
            out[char][action]={frames=Json.array(table.clone(f)),fps=a.fps,loop=a.loop}
        end
    end
    return out
end
function Pack.decode(text)
    if type(text)~="string" or #text>Pack.MAX_BYTES then return nil,"PACK_SIZE" end
    local value,reason=Json.decode(text); if not value then return nil,reason end
    -- Require the serialized array shape, even for zero frames.
    if type(value)=="table" then
        for _,char in ipairs({"Mascot","Pet"}) do
            if type(value[char])=="table" then
                for _,a in pairs(value[char]) do
                    if type(a)=="table" and not Json.isArray(a.frames) then return nil,"PACK_FRAME_ARRAY" end
                end
            end
        end
    end
    return Pack.validate(value)
end
function Pack.encode(value)
    local clean,reason=Pack.validate(value); if not clean then return nil,reason end
    local text,err=Json.encode(clean)
    if not text or #text>Pack.MAX_BYTES then return nil,err or "PACK_SIZE" end
    return text
end
-- Edits are atomic; no direct mutations to the saved pack.
function Pack.edit(raw,char,action,op,index,value)
    local p,err=Pack.decode(raw); if not p then return nil,err end
    local a=p[char] and p[char][action]; if not a then return nil,"PACK_ACTION" end
    local frames=a.frames
    local exists=type(index)=="number" and index%1==0 and index>=1 and index<=#frames
    if op=="add" then
        if #frames>=Pack.MAX_FRAMES or not Pack.validId(value) then return nil,"PACK_FRAME_ID_OR_LIMIT" end
        table.insert(frames,value)
    elseif op=="remove" and exists then table.remove(frames,index)
    elseif op=="reuse" and exists and #frames<Pack.MAX_FRAMES then table.insert(frames,index+1,frames[index])
    elseif op=="replace" and exists and Pack.validId(value) then frames[index]=value
    elseif op=="move" and exists and (value==-1 or value==1) and frames[index+value] then frames[index],frames[index+value]=frames[index+value],frames[index]
    elseif op=="fps" then a.fps=tonumber(value)
    elseif op=="loop" and type(value)=="boolean" then a.loop=value
    elseif op=="restore" then
        local d=Registry[char][action]; a.frames=Json.array(table.clone(d.frames)); a.fps=math.max(1,d.fps); a.loop=d.loop
    else return nil,"PACK_EDIT_INVALID" end
    return Pack.encode(p)
end
Pack.DEFAULT=assert(Pack.encode(Pack.empty()))
return Pack
