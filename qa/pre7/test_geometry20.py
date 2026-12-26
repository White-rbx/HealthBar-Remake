"""Exercise actual geometry validation and renderer functions in a mock Roblox UI."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

src = Path("Arcsen.lua").read_text(encoding="utf-8")
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]

suite=r'''
local api={}
local loc={API=api}
local s={HttpService={}}
local nodes={}
local function tup(...)return {...}end
local UDim2={new=tup,fromScale=tup,fromOffset=tup}
local UDim={new=tup}
local Vector2={new=tup}
local Color3={new=tup,fromRGB=tup}
local Enum={ScaleType={Stretch="Stretch",Fit="Fit"},ApplyStrokeMode={Border="Border"}}
local Instance={}
function Instance.new(class)
    local a={ClassName=class,ZIndex=1,AbsoluteSize={X=200},IsLoaded=false,signals={}}
    function a:GetPropertyChangedSignal(key)return {Connect=function(_,fn)a.signals[key]=fn end}end
    nodes[#nodes+1]=a
    return a
end
loc.ResolveArcsenIcon=function()return "rbxassetid://1"end
''' + part("loc.API.LayoutUnits={}","loc.API.NativeResponseFullPrompt") + part("loc.API.NativeSchema = {","-- Shared offline lexer.") + r'''
local n=0
local function check(ok)n+=1;assert(ok,"art check "..n)end
local art=api.NativeIllustration
local function box(kind)
    return {type=kind,x=1,y=2,width=50,height=25,rotation=30,fill={12,34,56},opacity=.8}
end
local triangle=box("triangle-box")
local ellipse=box("ellipse")
local capsule=box("capsule")
local image=box("image");image.assetId="12345"
local icon=box("icon");icon.icon="info"
local shapeSet={type="illustration",label="fixture",viewBox={100,100},shapes={triangle,ellipse,capsule,image,icon}}
local function validate(d)
    return art.validate(d,"$",function()return false end,{})
end
local ok,cost=validate(shapeSet)
check(ok and cost==29)
local function connect(signal,fn)signal:Connect(fn)end
local host={}
art.render(host,shapeSet,"font",{255,255,255},connect,function()end,function()end,{},function()end)
local function find(name)
    for _,node in ipairs(nodes) do if node.Name==name then return node end end
end
local t=find("Illustration_triangle-box")
check(t.ClassName=="ImageLabel" and t.Image=="rbxassetid://71111054673615" and t.ScaleType=="Stretch")
check(t.Rotation==30 and t.ImageColor3[1]==12 and math.abs(t.ImageTransparency-.2)<.001)
local e=find("Illustration_ellipse")
check(e.ClassName=="ImageLabel" and e.Image=="rbxassetid://132538558276679" and e.ScaleType=="Stretch")
local function mask(obj,expected,count)
    local n=0
    for _,node in ipairs(nodes) do if node.Parent==obj then n+=1;check(node.Visible==expected)end end
    check(n==count)
end
mask(t,true,8);t.IsLoaded=true;t.signals.IsLoaded();mask(t,false,8)
t.IsLoaded=false;t.signals.IsLoaded();mask(t,true,8)
mask(e,true,16);e.IsLoaded=true;e.signals.IsLoaded();mask(e,false,16)
local c=find("Illustration_capsule")
check(c.ClassName=="Frame")
for _,node in ipairs(nodes)do if node.Parent==c then check(node.ClassName=="UICorner" and node.CornerRadius[1]==1)end end
check(find("Illustration_image").ScaleType=="Stretch")
check(find("Illustration_icon").ScaleType=="Fit")
triangle.assetId="1234";check(not validate(shapeSet));triangle.assetId=nil
image.assetId="https://example.com/image";check(not validate(shapeSet));image.assetId="12345"
triangle.stroke={0,0,0};check(not validate(shapeSet));triangle.stroke=nil
capsule.width=0;check(not validate(shapeSet));capsule.width=50
check(validate(shapeSet))
local shapes={}
for i=1,25 do shapes[i]=box("triangle-box")end
shapeSet.shapes=shapes;check(not validate(shapeSet))
print(n,"geometry validation and rendering fixture checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"art.luau"
    path.write_text(suite,encoding="utf-8")
    subprocess.run(["luau",str(path)],check=True)
