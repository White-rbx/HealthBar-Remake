-- Strict educational node fields; no general expressions or executable fields.
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Physics=if script then require(script.Parent.EducationPhysics) else require("./EducationPhysics")
local Medical=if script then require(script.Parent.EducationMedical) else require("./EducationMedical")
local E={}
E.fields={["medical-simulation"]="scenario window duration",["physics-simulation"]="scenario parameters duration",
    anatomy="topic",["knowledge-check"]="title question mode options answer tolerance hint explanation progress"}
E.lazy={["medical-simulation"]=true,["physics-simulation"]=true,anatomy=true}
local function check(v,code) if not v then error(code,0) end end
local function text(v,max,optional)
    if v==nil and optional then return nil end
    check(type(v)=="string" and #v>=1 and #v<=max and utf8.len(v)~=nil and v:match("%S") and not v:find("[%z\1-\8\11\12\14-\31\127]"),"EDU_TEXT")
    -- Text is literal, no embedded links or code blocks. This is not a general semantic filter.
    local s=v:lower()
    check(not s:find("://",1,true) and not s:find("www.",1,true) and not s:find("```",1,true),"EDU_TEXT")
    return v
end
local function finite(v,lo,hi) check(Physics.finite(v) and v>=lo and v<=hi,"EDU_NUMBER"); return v end
local function array(v,max,min) check(Json.isArray(v) and #v>=min and #v<=max,"EDU_ARRAY"); return v end
function E.validate(v,n)
    local kind=n.kind
    if kind=="medical-simulation" then
        check(type(v.scenario)=="string" and Medical.profiles[v.scenario],"MEDICAL_SCENARIO")
        n.scenario=v.scenario; n.title=Medical.profiles[v.scenario].name
        n.window=v.window
        if v.window~=nil then check(table.find({2,4,6},v.window),"MEDICAL_WINDOW") end
        n.duration=v.duration==nil and 60 or finite(v.duration,5,120)
    elseif kind=="physics-simulation" then
        local s=type(v.scenario)=="string" and Physics.scenarios[v.scenario]
        check(s,"PHYSICS_SCENARIO")
        check(v.parameters==nil or (type(v.parameters)=="table" and v.parameters~=Json.null and not Json.isArray(v.parameters)),"PHYSICS_PARAMETERS")
        local p,why=Physics.params(v.scenario,v.parameters==nil and {} or v.parameters); check(p,why)
        n.scenario=v.scenario; n.parameters=p; n.title=s.title
        if s.static then check(v.duration==nil,"STATIC_DURATION"); n.duration=0
        else n.duration=v.duration==nil and s.duration or finite(v.duration,1,s.duration) end
    elseif kind=="anatomy" then
        local topic=type(v.topic)=="string" and Medical.topics[v.topic]; check(topic,"ANATOMY_TOPIC")
        n.topic=v.topic; n.title=topic.title
    elseif kind=="knowledge-check" then
        n.title=v.title==nil and "Knowledge check" or text(v.title,80)
        n.question=text(v.question,400); n.explanation=text(v.explanation,600)
        n.hint=text(v.hint,200,true); n.progress=v.progress~=false
        check(v.progress==nil or type(v.progress)=="boolean","EDU_PROGRESS")
        n.mode=v.mode; check(table.find({"single","multiple","numeric"},v.mode),"EDU_QUESTION_MODE")
        if n.mode=="numeric" then
            check(v.options==nil,"EDU_OPTIONS")
            n.answer=finite(v.answer,-1e6,1e6); n.tolerance=finite(v.tolerance,0,1e3)
        else
            check(v.tolerance==nil,"EDU_TOLERANCE"); n.options={}
            for _,option in ipairs(array(v.options,6,2)) do
                local t=text(option,160); check(not table.find(n.options,t),"EDU_DUPLICATE_OPTION"); table.insert(n.options,t)
            end
            if n.mode=="single" then n.answer=finite(v.answer,1,#n.options); check(n.answer%1==0,"EDU_INDEX")
            else
                n.answer={}
                for _,index in ipairs(array(v.answer,#n.options,1)) do
                    finite(index,1,#n.options); check(index%1==0 and not table.find(n.answer,index),"EDU_INDEX"); table.insert(n.answer,index)
                end
                table.sort(n.answer)
            end
        end
    end
    return n
end
function E.numeric(textValue)
    if type(textValue)~="string" or #textValue>40 or not textValue:match("^%s*[+-]?%d*%.?%d+%s*$") then return nil end
    local n=tonumber(textValue); if Physics.finite(n) and math.abs(n)<=1e6 then return n end
end
function E.answer(n,value)
    if n.mode=="numeric" then
        local x=type(value)=="number" and value or E.numeric(value)
        if not Physics.finite(x) or math.abs(x)>1e6 then return nil,"Enter a finite decimal number." end
        return math.abs(x-n.answer)<=n.tolerance
    elseif n.mode=="single" then
        if type(value)~="number" or value%1~=0 or value<1 or value>#n.options then return nil,"Select an answer." end
        return value==n.answer
    else
        if type(value)~="table" or #value==0 then return nil,"Select at least one answer." end
        local seen={}; local count=0
        for k in pairs(value) do
            if type(k)~="number" or k%1~=0 or k<1 or k>#value then return nil,"Invalid choices." end
            count+=1
        end
        if count~=#value or count>#n.options then return nil,"Invalid choices." end
        for _,i in ipairs(value) do if type(i)~="number" or i%1~=0 or i<1 or i>#n.options or seen[i] then return nil,"Invalid choices." end; seen[i]=true end
        if #value~=#n.answer then return false end
        for _,i in ipairs(n.answer) do if not seen[i] then return false end end
        return true
    end
end
return E
