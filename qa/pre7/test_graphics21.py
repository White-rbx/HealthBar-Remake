"""Production raster, vector and keyframes; Roblox objects are explicit offline mocks."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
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
local Path2DControlPoint={new=tup}
local Content={fromObject=function(im)return im end}
local mode="ok"
local images={}
local game={GetService=function(_,service)
    assert(service=="AssetService")
    return {CreateEditableImage=function(_,options)
        if mode=="denied" then error("denied") end
        if mode=="nil" then return nil end
        local im={size=options.Size,destroyed=false}
        function im:WritePixelsBuffer(pos,size,pixels)
            if mode=="write-error" then error("write failed") end
            assert(buffer.len(pixels)==size[1]*size[2]*4)
            self.pixels=pixels
        end
        function im:Destroy()self.destroyed=true end
        images[#images+1]=im
        return im
    end}
end}
local Instance={}
function Instance.new(class)
    if class=="Path2D" and mode=="vector-denied" then error("denied") end
    local a={ClassName=class,ZIndex=1,AbsoluteSize={X=200},IsLoaded=false,signals={}}
    function a:GetPropertyChangedSignal(key)return {Connect=function(_,fn)a.signals[key]=fn end}end
    a.Destroying={Connect=function(_,fn)a.onDestroy=fn end}
    function a:Destroy()if self.onDestroy then self.onDestroy()end;self.Parent=nil;self.destroyed=true end
    function a:SetControlPoints(p)if mode=="vector-resize-error" and self.points then error("resize failure") end;self.points=p end
    nodes[#nodes+1]=a
    return a
end
loc.ResolveArcsenIcon=function()return "rbxassetid://1"end
''' + part("loc.API.LayoutUnits={}","loc.API.NativeResponseFullPrompt") + part("loc.API.NativeSchema = {","-- Shared offline lexer.") + r'''
local n=0
local function check(ok)n+=1;assert(ok,"graphics check "..n)end
local art=api.NativeIllustration
local cfg={RasterResolution="256"}
api.RenderPolicy={settings=function()return cfg end,effective=function()return {detail=16}end,enabled=function()return true end}
local function connect(signal,fn)signal:Connect(fn)end
local function validate(d,defs)
    return art.validate(d,"$",function()return false end,defs or {})
end
local poly={type="polygon",points={{0,0},{100,0},{100,100},{0,100}},fill={10,20,30},stroke={0,0,0}}
local curve={type="bezier",points={{0,0},{100,100}},tangents={{0,0,20,0},{-20,0,0,0}},stroke={30,40,50},strokeWidth=2}
local desc={type="illustration",label="fixture",viewBox={100,100},shapes={poly,curve}}
check(validate(desc))
check(art.rasterResolution("256")==256 and art.rasterResolution("1024")==1024 and art.rasterResolution("bad")==512)
local px=art.polygonPixels(poly.points,0,0,100,100,8,8)
for i=0,63 do check(buffer.readu32(px,i*4)==0xFFFFFFFF) end
local triangle={{0,0},{100,0},{0,100}}
px=art.polygonPixels(triangle,0,0,100,100,8,8)
check(buffer.readu8(px,3)==255)
check(buffer.readu8(px,63*4+3)==0)
check(buffer.readu8(px,7*4+3)>0 and buffer.readu8(px,7*4+3)<255)
local points=art.curvePoints(curve)
check(#points==5 and points[1][1]==0 and points[5][2]==100 and points[2][1]~=25)
curve.tangents[1][3]=1001;check(not validate(desc));curve.tangents[1][3]=20
curve.fill={0,0,0};check(not validate(desc));curve.fill=nil
curve.tangents[2]=nil;check(not validate(desc));curve.tangents[2]={-20,0,0,0}
local closed=table.clone(curve);closed.points={{10,10},{90,10},{50,90}};closed.tangents={{0,0,10,-5},{-10,-5,0,10},{0,10,-10,0}};closed.closed=true;closed.fill={120,150,180}
desc.shapes={closed};check(validate(desc));check(#art.curvePoints(closed,16)==49)
closed.closed=false;check(not validate(desc));desc.shapes={poly,curve}
local c=art.render({},desc,"font",{255,255,255},connect,function()end,function()end,{},function()end)
check(c.Name=="NativeIllustration")
local raster,path
for _,node in ipairs(nodes) do
    if node.Name=="NativeRasterPolygon" then raster=node end
    if node.Name=="NativeVectorPath" and node.Parent.Name=="Illustration_bezier" then path=node end
end
check(raster and raster.ImageContent==images[1] and raster.ImageColor3[1]==10)
check(path and path.points[2][1][2]==200 and path.points[1][3][1]==40)
check(art.graphics.liveBytes==256*256*4 and art.graphics.liveImages==1 and art.graphics.vectorBuilt==2)
c.AbsoluteSize.X=100;c.signals.AbsoluteSize()
check(path.points[2][1][2]==100 and raster.Size[1]==100 and #images==1)
mode="vector-resize-error"
c.AbsoluteSize.X=150;c.signals.AbsoluteSize()
check(path.destroyed and art.graphics.vectorFallback==2)
raster:Destroy();raster:Destroy()
check(images[1].destroyed and art.graphics.liveBytes==0 and art.graphics.liveImages==0)
local parent={ZIndex=1}
for _,failure in ipairs({"denied","nil","write-error"}) do
    mode=failure
    check(not art.tryRaster(parent,poly.points,desc.viewBox,"256",{1,1,1},1))
    check(art.graphics.liveImages==0 and art.graphics.liveBytes==0)
end
check(images[#images].destroyed)
mode="ok";art.graphics.liveBytes=art.graphics.maxBytes
check(not art.tryRaster(parent,poly.points,desc.viewBox,"256",{1,1,1},1))
art.graphics.liveBytes=0;art.graphics.liveImages=art.graphics.maxImages
check(not art.tryRaster(parent,poly.points,desc.viewBox,"256",{1,1,1},1))
art.graphics.liveImages=0
mode="vector-denied";check(not art.tryPath(parent,curve,{1,1,1}))
mode="ok";cfg.NativeRaster=false;cfg.NativeVector=false
local before=#images
local old=art.graphics.vectorBuilt
art.render({},desc,"font",{255,255,255},connect,function()end,function()end,{},function()end)
check(#images==before and art.graphics.vectorBuilt==old)
local schema=api.NativeSchema
local track={bind="angle",playBind="play",from=0,to=180,duration=2,loop=true,keyframes={{at=0,value=0},{at=.25,value=90},{at=1,value=180}}}
local defs={angle={kind="number",min=0,max=180},play={kind="boolean"}}
local function validTrack()return schema.validateAnimations({track},defs,function()return false end)end
check(validTrack())
check(schema.animationValue(track,.5)==90 and schema.animationValue(track,0)==0 and schema.animationValue(track,2)==180)
check(math.abs(schema.animationValue(track,1.25)-135)<.001)
track.keyframes[2].at=0;check(not validTrack());track.keyframes[2].at=.25
track.keyframes[3].value=100;check(not validTrack());track.keyframes[3].value=180
local group={type="group",x=0,y=0,width=100,height=100,bindings={rotation="angle"},children={curve}}
desc.shapes={group};check(validate(desc,defs))
group.clip=true;check(not validate(desc,defs));group.clip=false
group.bindings={opacity="angle"};check(not validate(desc,defs))
print(n,"graphics buffer/vector/keyframe checks passed")
''' + part("loc.API.RenderPolicy={}","    function policy.name(value)") + r'''
end

local p=api.RenderPolicy
assert(p.normalize({}).RasterResolution=="512")
assert(p.normalize({RasterResolution="1024",NativeRaster=false},true).NativeRaster==false)
assert(p.normalize({RasterResolution="bad"},true)==nil)
assert(p.normalize({NativeVector="true"},true)==nil)
print("4 graphics policy checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"graphics.luau"
    path.write_text(suite)
    subprocess.run(["luau",str(path)],check=True)
