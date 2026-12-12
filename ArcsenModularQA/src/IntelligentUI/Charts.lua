-- Pure chart geometry. Coordinates normalized to [0,1]; no invented values.
local Charts={}
Charts.palette={"#49BFFF","#FFB454","#79D9A2","#DF9CFF","#FF8686","#D9D77B","#7FC9CC","#C4CFFF"}
function Charts.format(n,unit)
    if n==nil then return "—" end
    local t
    if math.abs(n)>=1e6 or (math.abs(n)<.001 and n~=0) then t=string.format("%.3g",n)
    else t=string.format("%.3f",n):gsub("0+$",""):gsub("%.$","") end
    if t=="-0" then t="0" end
    return t..(unit or "")
end
local function extent(a,b,zero)
    if a==math.huge then return 0,1 end
    if zero then a=math.min(a,0); b=math.max(b,0) end
    if a==b then
        if a==0 then return 0,1 end
        local p=math.max(math.abs(a)*.05,.001); return a-p,b+p
    end
    return a,b
end
local function map(v,a,b) return (v-a)/(b-a) end
function Charts.plan(n)
    local kind,points=n.chart,n.points
    local plan={kind=kind,marks={},ticks={},xTicks={},legend={},empty=false}
    if kind=="pie" then
        local total=0
        for _,p in ipairs(points) do total+=p.value or 0 end
        if total==0 then plan.empty=true; return plan end
        local slices={}; local angle=0
        for i,p in ipairs(points) do
            if p.value~=nil then
                local share=p.value/total; local finish=angle+share*2*math.pi
                table.insert(plan.legend,{label=p.label,value=p.value,share=share,color=Charts.palette[i]})
                if p.value>0 then table.insert(slices,{start=angle,finish=finish,color=Charts.palette[i]}) end
                angle=finish
            end
        end
        plan.slices=slices; plan.total=total
        -- Native scanline approximation to circular wedges (bounded 32x32 grid).
        local resolution=32
        local function at(x,y)
            local a,b=(x+.5)/resolution*2-1,(y+.5)/resolution*2-1
            if a*a+b*b>1 then return nil end
            local theta=(math.atan2(a,-b)+2*math.pi)%(2*math.pi)
            for _,s in ipairs(slices) do if theta<s.finish then return s.color end end
            return slices[#slices].color
        end
        for y=0,resolution-1 do
            local start,previous=0,nil
            for x=0,resolution do
                local c=x<resolution and at(x,y) or nil
                if c~=previous then
                    if previous then table.insert(plan.marks,{kind="rect",x=start/resolution,y=y/resolution,w=(x-start)/resolution,h=1/resolution,color=previous}) end
                    start=x; previous=c
                end
            end
        end
        return plan
    end
    local a,b,xlo,xhi=math.huge,-math.huge,math.huge,-math.huge
    local valid=0
    for _,p in ipairs(points) do
        if kind=="candlestick" then a=math.min(a,p.low); b=math.max(b,p.high); valid+=1
        elseif kind=="line" or kind=="scatter" then
            xlo=math.min(xlo,p.x); xhi=math.max(xhi,p.x)
            if p.y~=nil then a=math.min(a,p.y); b=math.max(b,p.y); valid+=1 end
        elseif p.value~=nil then a=math.min(a,p.value); b=math.max(b,p.value); valid+=1 end
    end
    if valid==0 then plan.empty=true; return plan end
    a,b=extent(a,b,kind=="bar" or kind=="horizontal-bar")
    plan.min,plan.max=a,b
    local horizontal=kind=="horizontal-bar"
    for i=0,4 do
        local f=i/4; table.insert(plan.ticks,{position=horizontal and f or 1-f,value=a+(b-a)*f})
    end
    if kind=="line" or kind=="scatter" then
        xlo,xhi=extent(xlo,xhi,false); plan.xMin,plan.xMax=xlo,xhi
        for i=0,4 do table.insert(plan.xTicks,{position=i/4,label=Charts.format(xlo+(xhi-xlo)*i/4)}) end
        local last
        for _,p in ipairs(points) do
            if p.y==nil then last=nil
            else
                local x,y=map(p.x,xlo,xhi),1-map(p.y,a,b)
                if kind=="line" and last then table.insert(plan.marks,{kind="line",x=last.x,y=last.y,x2=x,y2=y,color=Charts.palette[1]}) end
                table.insert(plan.marks,{kind="point",x=x,y=y,color=Charts.palette[1],label=p.label})
                last={x=x,y=y}
            end
        end
        table.insert(plan.legend,{label=n.yLabel~="" and n.yLabel or "Value",color=Charts.palette[1]})
    elseif kind=="candlestick" then
        local stride=1/#points
        for i,p in ipairs(points) do
            local x=(i-.5)*stride; local o,c=1-map(p.open,a,b),1-map(p.close,a,b)
            local color=p.close>=p.open and "#79D9A2" or "#FF8686"
            table.insert(plan.marks,{kind="line",x=x,y=1-map(p.high,a,b),x2=x,y2=1-map(p.low,a,b),color=color})
            table.insert(plan.marks,{kind="rect",x=x-stride*.28,y=math.min(o,c),w=stride*.56,h=math.abs(o-c),color=color,minPixels=1})
            if #points<=8 or i==1 or i==#points or i%math.ceil(#points/6)==0 then table.insert(plan.xTicks,{position=x,label=p.label}) end
        end
        table.insert(plan.legend,{label="Close ≥ open",color="#79D9A2"}); table.insert(plan.legend,{label="Close < open",color="#FF8686"})
    else
        local zero=map(0,a,b); plan.zero=horizontal and zero or 1-zero
        local stride=1/#points
        for i,p in ipairs(points) do
            local center=(i-.5)*stride
            if p.value~=nil then
                local q=map(p.value,a,b); local color=p.value>=0 and Charts.palette[1] or "#FF8686"
                if horizontal then table.insert(plan.marks,{kind="rect",x=math.min(zero,q),y=center-stride*.32,w=math.abs(q-zero),h=stride*.64,color=color})
                else table.insert(plan.marks,{kind="rect",x=center-stride*.32,y=1-math.max(zero,q),w=stride*.64,h=math.abs(q-zero),color=color}) end
            end
            if horizontal or #points<=8 or i==1 or i==#points or i%math.ceil(#points/6)==0 then table.insert(plan.xTicks,{position=center,label=p.label}) end
        end
        table.insert(plan.legend,{label="Positive / zero",color=Charts.palette[1]}); table.insert(plan.legend,{label="Negative",color="#FF8686"})
    end
    return plan
end
return Charts
