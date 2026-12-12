-- Strict v1 schema. Invalid subtrees become inert diagnostic nodes; valid siblings survive.
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Education=if script then require(script.Parent.EducationSchema) else require("./EducationSchema")
local Schema={MAX_NODES=64,MAX_DEPTH=8,MAX_STATE=24,MAX_GEOMETRY=128}
local function check(v,code) if not v then error(code or "INVALID_COMPONENT",0) end end
local function object(v) return type(v)=="table" and v~=Json.null and not Json.isArray(v) and getmetatable(v)==nil end
local function keys(v,allowed)
    check(object(v),"OBJECT_REQUIRED")
    for k in pairs(v) do check(type(k)=="string" and allowed[k],"UNKNOWN_PROPERTY") end
end
local function fields(s) local t={}; for k in s:gmatch("%S+") do t[k]=true end; return t end
local function arr(v,max,min)
    check(Json.isArray(v) and #v<=max and #v>=(min or 0),"ARRAY_LIMIT"); return v
end
local function num(v,lo,hi)
    check(type(v)=="number" and v==v and v>=lo and v<=hi,"NUMBER_BOUNDS"); return v
end
local function integer(v,lo,hi) num(v,lo,hi); check(v%1==0,"INTEGER_REQUIRED"); return v end
local function str(v,max,empty)
    check(type(v)=="string" and #v<=max and utf8.len(v)~=nil and not v:find("[%z\1-\8\11\12\14-\31\127]") and (empty or #v>0),"TEXT_LIMIT")
    return v
end
local function id(v) check(type(v)=="string" and #v<=40 and v:match("^[%a][%w_%-]*$"),"INVALID_ID"); return v end
local function color(v,default) if v==nil then return default end; check(type(v)=="string" and v:match("^#%x%x%x%x%x%x$"),"INVALID_COLOR"); return v:upper() end
local function primitive(v) if type(v)=="number" then return num(v,-1e9,1e9) elseif type(v)=="string" then return str(v,1024,true) elseif type(v)=="boolean" then return v else error("INVALID_STATE_VALUE",0) end end
local function vec(v,lo,hi,n)
    arr(v,n,n); local out={}; for _,x in ipairs(v) do table.insert(out,num(x,lo,hi)) end; return out
end
local function bool(v,default) if v==nil then return default end; check(type(v)=="boolean","BOOLEAN_REQUIRED"); return v end
local function optStr(v,max,default) if v==nil then return default end; return str(v,max,true) end
local function optNum(v,lo,hi,default) if v==nil then return default end; return num(v,lo,hi) end
local function scalar(v)
    if v==Json.null then return {missing=true} end
    return primitive(v)
end
local specs={
    text="text rich size color binding",icon="name",image="asset alt height",row="children",column="children",card="title children",
    divider="",table="headings rows",expand="title children",progress="label value bind min max",status="text color binding",
    button="label action",toggle="label bind",slider="label bind min max step",dropdown="label bind options",
    input="label bind maxLength",chart="title chart points xLabel yLabel unit",math="latex",
    illustration="title width height shapes",scene="title camera objects animation",
}
for k,v in pairs(Education.fields) do specs[k]=v end
for k,v in pairs(specs) do specs[k]=fields("id kind visibleWhen "..v) end
local function stateRef(state,key,kind)
    id(key); check(state[key]~=nil and (not kind or type(state[key])==kind),"STATE_REFERENCE"); return key
end
local function binding(v,state)
    keys(v,fields("key prefix suffix")); return {key=stateRef(state,v.key),prefix=optStr(v.prefix,80,""),suffix=optStr(v.suffix,80,"")}
end
local function visibility(v,state)
    keys(v,fields("key equals")); local key=stateRef(state,v.key)
    check(type(v.equals)==type(state[key]),"STATE_TYPE"); return {key=key,equals=primitive(v.equals)}
end
local function validateAction(v,state)
    keys(v,fields("op key value")); local key=stateRef(state,v.key)
    local op=v.op; check(op=="set" or op=="toggle" or op=="add","INVALID_ACTION")
    if op=="toggle" then check(type(state[key])=="boolean" and v.value==nil,"STATE_TYPE"); return {op=op,key=key} end
    check(type(v.value)==type(state[key]),"STATE_TYPE")
    if op=="add" then return {op=op,key=key,value=num(v.value,-1e6,1e6)} end
    return {op=op,key=key,value=primitive(v.value)}
end
local function range(v,state)
    local lo,hi=num(v.min,-1e9,1e9),num(v.max,-1e9,1e9)
    check(hi>lo,"INVALID_RANGE")
    if v.bind~=nil then stateRef(state,v.bind,"number"); check(state[v.bind]>=lo and state[v.bind]<=hi,"STATE_RANGE") end
    return lo,hi
end
local function chart(v)
    local kind=v.chart
    local caps={bar=16,["horizontal-bar"]=16,line=40,scatter=40,pie=8,candlestick=24}
    check(caps[kind],"CHART_KIND")
    local points={}
    for i,p in ipairs(arr(v.points,caps[kind],1)) do
        if kind=="candlestick" then
            keys(p,fields("label open high low close"))
            local o,h,l,c=num(p.open,-1e9,1e9),num(p.high,-1e9,1e9),num(p.low,-1e9,1e9),num(p.close,-1e9,1e9)
            check(l<=math.min(o,c) and h>=math.max(o,c),"OHLC_RANGE")
            points[i]={label=str(p.label,32),open=o,high=h,low=l,close=c}
        elseif kind=="scatter" or kind=="line" then
            keys(p,fields("x y label"))
            local y; if p.y~=Json.null then y=num(p.y,-1e9,1e9) end
            points[i]={x=num(p.x,-1e9,1e9),y=y,label=optStr(p.label,32,"")}
        else
            keys(p,fields("label value"))
            local value; if p.value~=Json.null then value=num(p.value,kind=="pie" and 0 or -1e9,1e9) end
            points[i]={label=str(p.label,32),value=value}
        end
    end
    return points
end
local function shapes(v)
    local out={}; local cost=0
    for i,s in ipairs(arr(v,48,1)) do
        local kind=s.kind
        check(kind=="rect" or kind=="rounded" or kind=="circle" or kind=="line" or kind=="polygon" or kind=="text","SHAPE_KIND")
        local common="kind color transparency layer rotation "
        local tail=kind=="line" and "x y x2 y2 thickness" or (kind=="polygon" and "points" or "x y w h text radius gradient")
        keys(s,fields(common..tail))
        local t={kind=kind,color=color(s.color,"#66C8FF"),transparency=optNum(s.transparency,0,1,0),
            layer=s.layer and integer(s.layer,1,20) or math.min(20,i),rotation=optNum(s.rotation,-360,360,0)}
        if kind=="polygon" then
            t.points={}; for _,p in ipairs(arr(s.points,8,3)) do table.insert(t.points,vec(p,0,1,2)) end
            cost+=96
        elseif kind=="line" then
            t.x,t.y,t.x2,t.y2=num(s.x,0,1),num(s.y,0,1),num(s.x2,0,1),num(s.y2,0,1)
            t.thickness=optNum(s.thickness,1,12,2); cost+=1
        else
            t.x,t.y,t.w,t.h=num(s.x,0,1),num(s.y,0,1),num(s.w,.001,1),num(s.h,.001,1)
            check(t.x+t.w<=1.001 and t.y+t.h<=1.001,"SHAPE_BOUNDS")
            if kind=="text" then t.text=str(s.text,256,true) else check(s.text==nil,"UNKNOWN_PROPERTY") end
            if kind=="rounded" then t.radius=optNum(s.radius,0,40,8) else check(s.radius==nil,"UNKNOWN_PROPERTY") end
            if s.gradient~=nil then
                check(kind~="text","GRADIENT_KIND"); keys(s.gradient,fields("from to rotation"))
                t.gradient={from=color(s.gradient.from),to=color(s.gradient.to),rotation=optNum(s.gradient.rotation,-360,360,0)}
                check(t.gradient.from and t.gradient.to,"INVALID_COLOR")
            end
            cost+=1
        end
        check(cost<=Schema.MAX_GEOMETRY,"GEOMETRY_BUDGET"); out[i]=t
    end
    return out,cost
end
local function scene(v,state)
    local cam=v.camera
    keys(cam,fields("target radius yaw pitch fov"))
    local camera={target=vec(cam.target,-32,32,3),radius=num(cam.radius,3,80),yaw=optNum(cam.yaw,-360,360,35),
        pitch=optNum(cam.pitch,-75,75,20),fov=optNum(cam.fov,25,70,45)}
    local objects,seen={},{}
    local materials={Plastic=true,SmoothPlastic=true,Neon=true,Glass=true,Metal=true,Wood=true}
    for i,o in ipairs(arr(v.objects,32,1)) do
        keys(o,fields("id shape position size rotation color material transparency binding"))
        local ident=id(o.id); check(not seen[ident],"DUPLICATE_ID"); seen[ident]=true
        check(o.shape=="block" or o.shape=="ball" or o.shape=="cylinder" or o.shape=="wedge","PRIMITIVE_KIND")
        local mat=o.material or "SmoothPlastic"; check(materials[mat],"MATERIAL")
        local obj={id=ident,shape=o.shape,position=vec(o.position,-32,32,3),size=vec(o.size,.1,20,3),
            rotation=vec(o.rotation,-360,360,3),color=color(o.color,"#66C8FF"),material=mat,transparency=optNum(o.transparency,0,1,0)}
        if o.binding~=nil then
            keys(o.binding,fields("key property scale offset"))
            local property=o.binding.property
            check(property=="positionX" or property=="positionY" or property=="positionZ" or property=="rotationY" or property=="sizeX" or property=="transparency","BINDING_PROPERTY")
            obj.binding={key=stateRef(state,o.binding.key,"number"),property=property,scale=optNum(o.binding.scale,-20,20,1),offset=optNum(o.binding.offset,-360,360,0)}
        end
        objects[i]=obj
    end
    local animation
    if v.animation~=nil then
        keys(v.animation,fields("object axis degreesPerSecond seconds"))
        check(seen[v.animation.object] and (v.animation.axis=="x" or v.animation.axis=="y" or v.animation.axis=="z"),"ANIMATION_TARGET")
        animation={object=v.animation.object,axis=v.animation.axis,degreesPerSecond=num(v.animation.degreesPerSecond,-90,90),seconds=num(v.animation.seconds,.1,15)}
    end
    return camera,objects,animation
end
function Schema.validate(raw,assets)
    local result,issues
    local ok,reason=pcall(function()
        keys(raw,fields("version title state nodes"))
        check(raw.version==1,"SCHEMA_VERSION")
        local state={}
        if raw.state~=nil then
            check(object(raw.state),"STATE_OBJECT"); local n=0
            for k,v in pairs(raw.state) do n+=1; check(n<=Schema.MAX_STATE,"STATE_LIMIT"); state[id(k)]=primitive(v) end
        end
        local count,seen=0,{}; issues={}
        local function recover(code,index)
            if #issues<64 then table.insert(issues,{code=code,index=index}) end
            return {kind="fallback",id="_fallback"..index,code=code}
        end
        local parse
        function parse(v,depth)
            count+=1; local index=count
            if count>Schema.MAX_NODES or depth>Schema.MAX_DEPTH then return recover("NODE_BUDGET",index) end
            local passed,node=pcall(function()
                check(object(v),"OBJECT_REQUIRED"); local kind=v.kind; check(type(kind)=="string" and specs[kind],"UNKNOWN_COMPONENT")
                keys(v,specs[kind]); local name=id(v.id); check(not seen[name],"DUPLICATE_ID"); seen[name]=true
                local n={id=name,kind=kind}
                if v.visibleWhen~=nil then n.visibleWhen=visibility(v.visibleWhen,state) end
                if kind=="text" or kind=="status" then
                    n.text=optStr(v.text,4096,""); n.color=color(v.color,nil)
                    if kind=="text" then n.rich=bool(v.rich,false); n.size=v.size and integer(v.size,11,26) or 16 end
                    if v.binding~=nil then n.binding=binding(v.binding,state) end
                elseif kind=="icon" then check(Icons.resolve(v.name,assets),"UNKNOWN_ICON"); n.name=v.name
                elseif kind=="image" then check(Icons.image(v.asset,assets),"ASSET_NOT_APPROVED"); n.asset=v.asset; n.alt=optStr(v.alt,128,"Image"); n.height=optNum(v.height,20,200,80)
                elseif kind=="row" or kind=="column" or kind=="card" or kind=="expand" then
                    if kind=="card" or kind=="expand" then n.title=str(v.title,100) end
                    n.children={}; for _,child in ipairs(arr(v.children,kind=="row" and 4 or 24,1)) do
                        if count>=Schema.MAX_NODES then recover("NODE_BUDGET",count+1); break end
                        table.insert(n.children,parse(child,depth+1))
                    end
                elseif kind=="table" then
                    n.headings={}; for _,h in ipairs(arr(v.headings,8,1)) do table.insert(n.headings,str(h,64)) end
                    n.rows={}; for _,r in ipairs(arr(v.rows,40,0)) do
                        local row={}; for _,cell in ipairs(arr(r,#n.headings,#n.headings)) do table.insert(row,scalar(cell)) end
                        table.insert(n.rows,row)
                    end
                elseif kind=="progress" or kind=="slider" then
                    n.label=str(v.label,100); n.min,n.max=range(v,state); n.bind=v.bind
                    if kind=="slider" then check(v.bind~=nil,"STATE_REFERENCE"); n.step=num(v.step,.000001,n.max-n.min)
                    else
                        check((v.bind~=nil)~=(v.value~=nil),"VALUE_OR_BIND")
                        if v.value~=nil then n.value=num(v.value,n.min,n.max) end
                    end
                elseif kind=="button" then n.label=str(v.label,100); n.action=validateAction(v.action,state)
                elseif kind=="toggle" then n.label=str(v.label,100); n.bind=stateRef(state,v.bind,"boolean")
                elseif kind=="dropdown" then
                    n.label=str(v.label,100); n.bind=stateRef(state,v.bind,"string"); n.options={}
                    for _,s in ipairs(arr(v.options,12,1)) do local t=str(s,80); check(not table.find(n.options,t),"DUPLICATE_OPTION"); table.insert(n.options,t) end
                    check(table.find(n.options,state[n.bind]),"STATE_OPTION")
                elseif kind=="input" then
                    n.label=str(v.label,100); n.bind=stateRef(state,v.bind,"string"); n.maxLength=integer(v.maxLength,1,512)
                    check(#state[n.bind]<=n.maxLength,"STATE_RANGE")
                elseif kind=="chart" then
                    n.title=optStr(v.title,100,"Chart"); n.chart=v.chart; n.points=chart(v)
                    n.xLabel=optStr(v.xLabel,48,""); n.yLabel=optStr(v.yLabel,48,""); n.unit=optStr(v.unit,24,"")
                elseif kind=="math" then n.latex=str(v.latex,2048)
                elseif kind=="illustration" then
                    n.title=str(v.title,100); n.width=integer(v.width,100,1000); n.height=integer(v.height,60,600)
                    n.shapes,n.geometryCost=shapes(v.shapes)
                elseif kind=="scene" then n.title=str(v.title,100); n.camera,n.objects,n.animation=scene(v,state)
                elseif Education.fields[kind] then Education.validate(v,n) end
                return n
            end)
            if passed then return node end
            return recover(type(node)=="string" and node:match("^[A-Z_]+$") and node or "INVALID_COMPONENT",index)
        end
        local nodes={}
        for _,node in ipairs(arr(raw.nodes,Schema.MAX_NODES,1)) do
            if count>=Schema.MAX_NODES then recover("NODE_BUDGET",count+1); break end
            table.insert(nodes,parse(node,1))
        end
        result={version=1,title=optStr(raw.title,100,""),initial=state,nodes=nodes,nodeCount=math.min(count,Schema.MAX_NODES),issues=issues}
    end)
    if not ok then return nil,type(reason)=="string" and reason:match("^[A-Z_]+$") and reason or "INVALID_DESCRIPTOR" end
    return result
end
function Schema.decode(text,assets)
    local raw,reason=Json.decode(text); if not raw then return nil,reason end
    return Schema.validate(raw,assets)
end
return Schema
