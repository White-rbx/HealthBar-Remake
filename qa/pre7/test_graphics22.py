"""Pre.7.22 actual production functions with explicit offline Roblox mocks."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
# Reuse the previous suite's mock definitions, not its assertions.
old=Path("qa/pre7/test_graphics21.py").read_text()
mock=old.split("suite=r'''",1)[1].split("''' + part",1)[0]
suite=mock+part("loc.API.LayoutUnits={}","loc.API.NativeResponseFullPrompt")+part("loc.API.NativeSchema = {","-- Shared offline lexer.")+part("loc.API.RenderPolicy={}","    function policy.name(value)")+r'''
end
api.Workspace={prefix=function(s,n)return s:sub(1,n)end}
api.GenerationTrace={issue=function(stage,code,path,expected)return {stage=stage,code=code,path=path,expected=expected}end}
local recovery={}
''' + part("    local function allowed(why,issue)","    local function envelope(raw,native)") + part("    function recovery.run(meta,first,issue,send,current,status,validate)","    local function scientificData(doc)") + r'''
local n=0
local function check(ok,msg)n+=1;assert(ok,msg or ("check "..n))end
local art=api.NativeIllustration
local policy=api.RenderPolicy
for _,v in ipairs({1,2,3,4,5}) do check(policy.recoveryLimit(v)==v) end
for _,v in ipairs({-1,0,6,1.5,"5",math.huge}) do check(policy.recoveryLimit(v)==0) end
local function run(meta,repeatIssue,previous)
    local count=0
    local issue={stage="Descriptor validation",code="ART_BUDGET",path="shapes[9]"}
    local function send() count+=1;return true,"invalid",{} end
    local function validate()
        return nil,"bad",{stage="Descriptor validation",code="ART_BUDGET",path=repeatIssue and issue.path or "shapes["..count.."]"}
    end
    local _,_,report=recovery.run(meta,"bad",issue,send,function()return true end,function()end,validate)
    check(count==previous)
    if report.recoveryLimit then check(report.recoveryLimit==5 and report.recoveryAttempt<=5) end
end
run({RecoveryLimit=5},false,5)
run({RecoveryLimit=5},true,1)
run({RecoveryLimit=5,RecoveryAttempt=1},false,4)
run({RecoveryLimit=5,RecoveryAttempt=2},false,3)
run({RecoveryLimit=5,RecoveryAttempt=5},false,0)
do
    local meta={RecoveryLimit=5}
    local i=0
    local issue={stage="Descriptor validation",code="ART_PROPERTY",path="shapes[1].text",expected="A valid text value"}
    local function send(diagnostic)
        i+=1
        if i==2 then check(diagnostic:find("Earlier validation failures",1,true) and diagnostic:find("A valid text value",1,true)) end
        if i==3 then check(diagnostic:find("A bounded text size",1,true)) end
        return true,"candidate",{}
    end
    local function validate()
        if i==3 then return {valid=true} end
        return nil,"bad",{stage="Descriptor validation",code=issue.code,path=issue.path,expected=i==1 and "A bounded text size" or "A safe font"}
    end
    local result=recovery.run(meta,"bad",issue,send,function()return true end,function()end,validate)
    check(result and result.valid and meta.RecoveryAttempt==3)
end
local function curve(i)
    local points,tangents={},{}
    for j=1,10 do
        local a=(j-1)*math.pi*2/10
        points[j]={100+80*math.cos(a),100+60*math.sin(a)}
        tangents[j]={10,-3,-10,3}
    end
    return {type="bezier",points=points,tangents=tangents,closed=true,fill={i,30,100},layer=i}
end
local d={type="illustration",label="Synthetic filled landscape stress fixture",viewBox={200,200},shapes={curve(1),curve(2),curve(3),curve(4)}}
local function validate(doc,defs)
    local failure
    local ok,cost=art.validate(doc,"$",function(path,code)failure=code;return false end,defs or {})
    return ok,cost,failure
end
local ok,cost=validate(d)
check(ok and cost==100)
local panel={type="interactive-panel",states={},layout={type="group",children={d}}}
local defs,_,err,panelCost=api.ValidateNativeInteractivePanel(panel)
check(defs and panelCost==100)
for i=5,9 do d.shapes[i]=curve(i) end
local ok,_,errorCode=validate(d)
check(not ok and errorCode=="ART_BUDGET")
for i=9,5,-1 do d.shapes[i]=nil end
validate(d)
for _,shape in ipairs(d.shapes) do
    for detail=8,16 do
        local strips,bands=art.boundedCurveFill(art.curvePoints(shape),detail)
        check(#strips<=24 and bands>=1 and bands<=12)
    end
end
local cfg={RasterResolution="1024",NativeRaster=true,NativeVector=true}
policy.settings=function()return cfg end
policy.effective=function()return {detail=16}end
policy.enabled=function()return true end
local function connect(signal,fn)signal:Connect(fn)end
local watchers={}
local function watch(fn)watchers[#watchers+1]=fn end
local value={x=0,y=0,angle=0}
local function read(id)return value[id] end
local function hostWithScale(factor,parent)
    return {Parent=parent,FindFirstChildOfClass=function(_,kind)
        if kind=="UIScale" then return {Scale=factor} end
    end}
end
local host=hostWithScale(.5,hostWithScale(.8))
local before=#nodes
local c=art.render(host,d,"font",{255,255,255},connect,watch,read,{},function()end)
-- Absolute width 200 at effective scale .4 means logical width 500, capped height 360.
check(math.abs(api.LayoutUnits.scale(c)-.4)<.0001)
check(c.Size[4]==360 and c.ClipsDescendants)
local drawing=nodes[before+2]
check(drawing.ClipsDescendants and drawing.Size[1]==360 and drawing.Size[2]==360)
local previousRaster=art.graphics.rasterBuilt
local fallback=art.graphics.rasterFallback
check(previousRaster>0 and fallback>0 and art.graphics.rasterQuota>0)
local count=0
for i=before+1,#nodes do
    local node=nodes[i]
    if node.Name=="IllustrationSegment" then count+=1 end
    if node.Name=="NativeRasterPolygon" then
        check(node.Size[1]<=360 and node.ZIndex==node.Parent.ZIndex)
    end
end
check(count<=4*art.maxCurveRows)
c.AbsoluteSize.X=80
c.signals.AbsoluteSize()
check(c.Size[4]==200 and drawing.Size[1]==200)
check(art.graphics.rasterBuilt==previousRaster)
-- Nested animated group, rotated rectangle bounds and scaling of children remain coherent.
local leaf={type="rectangle",x=20,y=20,width=80,height=30,fill={1,2,3}}
local group={type="group",x=0,y=0,width=140,height=100,bindings={x="x",y="y",rotation="angle"},children={leaf}}
local motion={type="illustration",label="Motion",viewBox={100,100},shapes={group}}
local states={x={kind="number"},y={kind="number"},angle={kind="number"}}
check(validate(motion,states))
cfg.NativeRaster=false;cfg.NativeVector=false
local start=#nodes
local canvas=art.render({},motion,"font",{255,255,255},connect,watch,read,{},function()end)
local g,b=nodes[start+3],nodes[start+4]
check(g.Name=="Illustration_group" and b.Name=="Illustration_rectangle")
local function frameInside(obj,rotation,box)
    local w,h=obj.Size[1],obj.Size[2]
    local x,y=obj.Position[1],obj.Position[2]
    local t=math.rad(rotation);local co,si=math.abs(math.cos(t)),math.abs(math.sin(t))
    local rw,rh=(co*w+si*h)/2,(si*w+co*h)/2
    return x+w/2-rw>=-.001 and x+w/2+rw<=box+.001 and y+h/2-rh>=-.001 and y+h/2+rh<=box+.001
end
for _,angle in ipairs({0,30,45,90,135,180}) do
    value.x=1000;value.y=1000;value.angle=angle
    watchers[#watchers]()
    check(frameInside(g,angle,200))
    check(math.abs(b.Size[1]/80-g.Size[1]/140)<.001)
    check(math.abs(b.Position[1]/20-g.Size[1]/140)<.001)
end
-- Fallback outline must draw above fill, and next authored layer above both.
local polygon={type="polygon",points={{0,0},{100,0},{100,100},{0,100}},fill={1,2,3},stroke={0,0,0}}
local nextShape={type="rectangle",x=10,y=10,width=10,height=10,layer=1,fill={5,6,7}}
local layered={type="illustration",label="layers",viewBox={100,100},shapes={nextShape,polygon}}
check(validate(layered))
start=#nodes
art.render({},layered,"font",{255,255,255},connect,watch,read,{},function()end)
local fillZ,strokeZ,nextZ
for i=start+1,#nodes do
    local node=nodes[i]
    if node.Name=="IllustrationSegment" then
        if node.BackgroundColor3[1]==1 then fillZ=node.ZIndex else strokeZ=node.ZIndex end
    elseif node.Name=="Illustration_rectangle" then nextZ=node.ZIndex end
end
check(fillZ and strokeZ and nextZ and fillZ<strokeZ and strokeZ<nextZ)
check(art.graphics.rasterDisabled>0 and art.graphics.vectorDisabled>0)
print(n,"Pre.7.22 graphics and recovery checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"graphics22.luau"
    path.write_text(suite)
    subprocess.run(["luau",str(path)],check=True)
# Screen coordinates still used for hit-testing, logical units for writing geometry.
assert "local width=loc.API.LayoutUnits.width(shell)" in src
assert "(loc.API.LayoutUnits.height(content)+2*pad)" in src
assert "height-loc.API.LayoutUnits.height(item.cell)" in src
assert 'for i=1,5 do ui.AddSelect("Loop: "..i) end' in src
assert 'math.clamp((x-dragRail.AbsolutePosition.X)/w' in src
print("5 Pre.7.22 source checks passed")
