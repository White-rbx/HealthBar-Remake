-- Parse exact fenced blocks; normalized descriptors and state are plain data.
local Schema=if script then require(script.Parent.Schema) else require("./Schema")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Visual={}
Visual.MAX_BLOCKS=4
Visual.MAX_VISUAL_BYTES=1024*1024
Visual.MAX_VISUAL_NODES=4096
-- Fence detection only at line starts, with exact opener/closer. Original string is never altered.
local function opener(text,position)
    local a,b=text:find("```arcsen%-ui[ \t]*\r?\n",position)
    while a and a>1 and text:sub(a-1,a-1)~="\n" do a,b=text:find("```arcsen%-ui[ \t]*\r?\n",b+1) end
    return a,b
end
function Visual.parse(text,assets)
    if type(text)~="string" or not text:find("```arcsen-ui",1,true) then return nil end
    local segments,position,blocks,bytes,nodes={},1,0,0,0
    while position<=#text do
        local a,b=opener(text,position)
        if not a then table.insert(segments,{kind="text",start=position,finish=#text+1}); break end
        if a>position then table.insert(segments,{kind="text",start=position,finish=a}) end
        local ca,cb=text:find("\n```[ \t]*\r?\n",b+1)
        if not ca then
            local tailStart=text:find("\n```[ \t]*\r?$",b+1)
            if tailStart then ca=tailStart; cb=#text end
        end
        local nextOpen=opener(text,b+1)
        blocks+=1
        if nextOpen and (not ca or nextOpen<ca+1) and blocks<=Visual.MAX_BLOCKS then
            table.insert(segments,{kind="fallback",code="UNCLOSED_DESCRIPTOR"});position=nextOpen;continue
        end
        if not ca then table.insert(segments,{kind="fallback",code="UNCLOSED_DESCRIPTOR"}); break end
        if blocks>Visual.MAX_BLOCKS then
            table.insert(segments,{kind="fallback",code="BLOCK_BUDGET"})
            if cb<#text then table.insert(segments,{kind="text",start=cb+1,finish=#text+1}) end
            break
        end
        local data,reason=Schema.decode(text:sub(b+1,ca-1),assets)
        if data then
            nodes+=data.nodeCount; bytes+=ca-b-1
            table.insert(segments,{kind="descriptor",descriptor=data,raw=text:sub(b+1,ca-1),localState={values=table.clone(data.initial),open={},cameras={},animations={}}})
        else table.insert(segments,{kind="fallback",code=reason}) end
        position=cb+1
    end
    return {segments=segments,bytes=bytes,nodes=nodes,blocks=blocks}
end
function Visual.limit(v,bytes,nodes)
    if not v or (v.bytes<=bytes and v.nodes<=nodes) then return v end
    local keptBytes,keptNodes=0,0
    for _,seg in ipairs(v.segments) do
        if seg.kind=="descriptor" then
            local b,n=#seg.raw,seg.descriptor.nodeCount
            if keptBytes+b<=bytes and keptNodes+n<=nodes then keptBytes+=b;keptNodes+=n
            else seg.kind="fallback";seg.code="HISTORY_VISUAL_BUDGET";seg.descriptor=nil;seg.raw=nil;seg.localState=nil end
        end
    end
    v.bytes=keptBytes; v.nodes=keptNodes; return v
end
-- Display-only fallback: never expose internal descriptor JSON by default.
-- Explicit Copy Original retains the untouched source.
function Visual.fallbackText(text,visuals)
    if not visuals then return text end
    local pieces={}
    for _,seg in ipairs(visuals.segments) do
        if seg.kind=="text" then table.insert(pieces,text:sub(seg.start,seg.finish-1))
        elseif seg.kind=="descriptor" then table.insert(pieces,"[Visual component unavailable in this display.]")
        else table.insert(pieces,"[Visual component unavailable: invalid or limited descriptor.]") end
    end
    return table.concat(pieces,"\n")
end
-- Educational runtime state is owned by mounted scopes, not localState; only its validated raw descriptor is persisted.
-- State and local actions are bounded and typed; all dependent controls are refreshed locally.
function Visual.update(descriptor,state,key,value)
    local original=descriptor.initial[key]
    if original==nil or type(original)~=type(value) then return false end
    if type(value)=="number" and (value~=value or value< -1e9 or value>1e9) then return false end
    if type(value)=="string" and (#value>1024 or utf8.len(value)==nil or value:find("[%z\1-\8\11\12\14-\31\127]")) then return false end
    -- Honor all constraints for a shared binding, not only the control that changed it.
    local function walk(nodes)
        for _,n in ipairs(nodes) do
            if n.bind==key then
                if (n.kind=="slider" or n.kind=="progress") and (value<n.min or value>n.max) then return false end
                if n.kind=="dropdown" and not table.find(n.options,value) then return false end
                if n.kind=="input" and #value>n.maxLength then return false end
            end
            if n.children and not walk(n.children) then return false end
        end
        return true
    end
    if not walk(descriptor.nodes) then return false end
    state.values[key]=value; return true
end
function Visual.action(descriptor,state,action)
    if type(action)~="table" or type(action.key)~="string" then return false end
    local old=state.values[action.key]
    local desired
    if action.op=="set" then desired=action.value elseif action.op=="toggle" then desired=not old
    elseif action.op=="add" then
        if type(old)~="number" or type(action.value)~="number" then return false end
        desired=old+action.value else return false end
    return Visual.update(descriptor,state,action.key,desired)
end
function Visual.copy(value)
    if type(value)~="table" then return value end
    local out={}; for k,v in pairs(value) do out[k]=Visual.copy(v) end; return out
end
-- A separately bounded data-only history envelope. Restore reparses original
-- raw text against current asset approval/schema, then reapplies validated state.
function Visual.serialize(message)
    if type(message)~="table" or message.role~="assistant" or type(message.text)~="string" or #message.text>32768 then return nil,"INVALID_MESSAGE" end
    local state={}
    if message.visuals then
        for i,seg in ipairs(message.visuals.segments) do
            if seg.kind=="descriptor" then table.insert(state,{index=i,localState=seg.localState}) end
        end
    end
    return Json.encode({version=1,role="assistant",text=message.text,state=state})
end
local function validNumber(v,lo,hi) return type(v)=="number" and v==v and v>=lo and v<=hi end
function Visual.restore(encoded,assets)
    local raw,reason=Json.decode(encoded,131072)
    if not raw or type(raw)~="table" or raw.version~=1 or raw.role~="assistant" or type(raw.text)~="string" or #raw.text>32768
        or utf8.len(raw.text)==nil or type(raw.state)~="table" then return nil,reason or "INVALID_HISTORY" end
    local visuals=Visual.parse(raw.text,assets)
    if visuals then
        local seen={}
        for _,saved in ipairs(raw.state) do
            if type(saved)=="table" and validNumber(saved.index,1,#visuals.segments) and saved.index%1==0 and not seen[saved.index]
                and type(saved.localState)=="table" then
                seen[saved.index]=true
                local seg=visuals.segments[saved.index]
                if seg.kind=="descriptor" then
                    local current,old=seg.localState,saved.localState
                    if type(old.values)=="table" then
                        for key,value in pairs(old.values) do Visual.update(seg.descriptor,current,key,value) end
                    end
                    local function walk(nodes)
                        for _,n in ipairs(nodes) do
                            if n.kind=="scene" or n.kind=="illustration" or n.kind=="expand" then
                                if type(old.open)=="table" and type(old.open[n.id])=="boolean" then current.open[n.id]=old.open[n.id] end
                            end
                            if n.kind=="scene" then
                                local c=type(old.cameras)=="table" and old.cameras[n.id]
                                if type(c)=="table" and validNumber(c.radius,3,80) and validNumber(c.yaw,-360,360)
                                    and validNumber(c.pitch,-75,75) and validNumber(c.fov,25,70) then
                                    current.cameras[n.id]={target=table.clone(n.camera.target),radius=c.radius,yaw=c.yaw,pitch=c.pitch,fov=c.fov}
                                end
                                local elapsed=type(old.animations)=="table" and old.animations[n.id]
                                if n.animation and validNumber(elapsed,0,n.animation.seconds) then current.animations[n.id]=elapsed end
                            end
                            if n.children then walk(n.children) end
                        end
                    end
                    walk(seg.descriptor.nodes)
                end
            end
        end
    end
    return {role="assistant",text=raw.text,visuals=visuals}
end
return Visual
