"""Local-only Pre.7.24 regression: production schema, renderer and intent helpers.
Roblox objects and provider responses are explicit mocks; no live service calls."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess,json,re,os
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
old=Path("qa/pre7/test_graphics21.py").read_text()
mock=old.split("suite=r'''",1)[1].split("''' + part",1)[0]
suite=mock+r'''
Enum.Font={Code="Code",GothamBold="GothamBold"}
Enum.TextXAlignment={Left="Left",Right="Right",Center="Center"}
Enum.TextYAlignment={Top="Top",Bottom="Bottom",Center="Center"}
Enum.TextDirection={Auto="Auto",LeftToRight="LTR",RightToLeft="RTL"}
Enum.TextTruncate={None="None",AtEnd="AtEnd"}
Enum.ZIndexBehavior={Global="Global",Sibling="Sibling"}
local ColorSequence={new=tup}
''' + part("loc.API.LayoutUnits={}","loc.API.NativeResponseFullPrompt")+part("loc.API.NativeSchema = {","-- Shared offline lexer.")+part("loc.API.VisualIntent={}","loc.API.GetResponseRoute = function")+r'''
local index={}
''' + part("    function index.priorityOrder(siblings)","    function index.order()")+r'''
local n=0
local function check(ok,msg)n+=1;assert(ok,msg or ("Pre.7.24 check "..n))end
local art,vis=api.NativeIllustration,api.VisualIntent
local cfg={RasterResolution="256"}
api.RenderPolicy={settings=function()return cfg end,effective=function()return {detail=16}end,enabled=function()return true end}
local function connect(signal,fn)signal:Connect(fn)end
local function find(name,from)
    for i=(from or 1),#nodes do if nodes[i].Name==name then return nodes[i] end end
end
local function child(parent,class)
    for _,node in ipairs(nodes) do if node.Parent==parent and node.ClassName==class then return node end end
end
local function validate(doc,defs)
    local problem
    local ok,cost=art.validate(doc,"$",function(path,code)problem=code;return false end,defs or {})
    return ok,cost,problem
end
local label={type="text",x=20,y=30,width=60,height=30,anchorX=.5,anchorY=.5,text="<b>Local label</b>\nline 2",
    font="Code",richText=true,textScaled=true,textWrapped=true,textXAlignment="Center",textYAlignment="Bottom",
    textDirection="LeftToRight",textTruncate="AtEnd",textSize=18,fill={255,255,255},textStroke={1,2,3},
    textStrokeTransparency=.2,textTransparency=.25,backgroundColor={15,20,25},backgroundTransparency=.5,
    opacity=.8,lineHeight=1.3,padding=3,gradientEndColor={220,120,10},gradientRotation=45,layer=1}
local body={type="rectangle",x=10,y=20,width=80,height=60,fill={25,35,50}}
local drawing={type="illustration",label="Generic label",viewBox={100,100},shapes={body,label}}
local ok,cost=validate(drawing)
check(ok and cost==5)
local c=art.render({},drawing,"default",{255,255,255},connect,function()end,function()end,{},function()end)
local text=find("Illustration_text")
check(text.ClassName=="TextLabel" and text.Font=="Code" and text.Text==label.text and text.RichText)
check(text.TextScaled and text.TextWrapped and text.TextXAlignment=="Center" and text.TextYAlignment=="Bottom")
check(text.TextDirection=="LTR" and text.TextTruncate=="AtEnd" and text.LineHeight==1.3)
check(text.AnchorPoint[1]==.5 and text.AnchorPoint[2]==.5 and text.Position[1]==100 and text.Position[2]==90)
check(text.Size[1]==120 and text.Size[2]==60 and text.TextSize==36)
check(math.abs(text.TextTransparency-.4)<.0001)
check(math.abs(text.BackgroundTransparency-.6)<.0001)
check(math.abs(text.TextStrokeTransparency-.36)<.0001)
check(text.ZIndex>find("Illustration_rectangle").ZIndex)
check(child(text,"UITextSizeConstraint").MaxTextSize==36)
check(child(text,"UIPadding").PaddingLeft[2]==6)
check(child(text,"UIGradient").Rotation==45)
c.AbsoluteSize.X=100;c.signals.AbsoluteSize()
check(text.Size[1]==60 and text.Position[1]==50 and text.TextSize==18)
check(child(text,"UIPadding").PaddingLeft[2]==3 and child(text,"UITextSizeConstraint").MaxTextSize==18)
-- Invalid enum, arbitrary fields, unbalanced markup and malformed bindings are rejected.
for _,case in ipairs({
    {"font","Montserrat"},{"font","rbxassetid://123"},{"textXAlignment","Bottom"},{"textYAlignment","Left"},
    {"anchorX",2},{"textSize",1000},{"padding",100},{"text","<font face='x'>x</font>"},
    {"text","<b><i>x</b></i>"},{"text",string.rep("a",481)},{"Parent","game"},
    {"LocalScriptLua","print(1)"},{"bindings",true},{"gradientRotation",181},
}) do
    local key,value=case[1],case[2]
    local prior=label[key]
    label[key]=value
    local ran,valid=pcall(validate,drawing)
    check(ran and not valid,key)
    label[key]=prior
end
label.visible=false
local start=#nodes+1
art.render({},drawing,"default",{255,255,255},connect,function()end,function()end,{},function()end)
check(find("Illustration_text",start).Visible==false)
label.visible=nil
-- Triangle mask fallback can use the antialiased raster while PNG is loading.
local tri={type="illustration",label="Triangle",viewBox={100,100},shapes={{type="triangle-box",x=0,y=0,width=100,height=100,fill={1,2,3}}}}
check(validate(tri))
start=#nodes+1
art.render({},tri,"font",{255,255,255},connect,function()end,function()end,{},function()end)
local obj=find("Illustration_triangle-box",start)
local bitmap=find("NativeRasterPolygon",start)
check(bitmap and obj.ImageTransparency==1 and bitmap.Size[1]==1 and bitmap.Size[2]==1)
local live=art.graphics.liveBytes
obj.IsLoaded=true;obj.signals.IsLoaded()
check(bitmap.destroyed and art.graphics.liveBytes<live and obj.ImageTransparency==0)
obj.IsLoaded=false;obj.signals.IsLoaded()
local fallback=0
for _,node in ipairs(nodes) do if node.Parent==obj and node.ClassName=="Frame" and node.Visible then fallback+=1 end end
check(fallback==8)
-- Stable bounds for all angles and both portrait/landscape canvas layouts.
for _,dims in ipairs({{100,100,120,80},{160,90,160,90},{90,160,90,160}}) do
    local pw,ph,w,h=table.unpack(dims)
    local x,y,fw,fh=art.fitSpin(0,0,w,h,1,pw,ph)
    for _,angle in ipairs({0,30,45,90,135,180,270}) do
        local a=math.rad(angle)
        local rw=(fw*math.abs(math.cos(a))+fh*math.abs(math.sin(a)))/2
        local rh=(fw*math.abs(math.sin(a))+fh*math.abs(math.cos(a)))/2
        check(x+fw/2-rw>=-.00001 and x+fw/2+rw<=pw+.00001)
        check(y+fh/2-rh>=-.00001 and y+fh/2+rh<=ph+.00001)
    end
end
local panel={type="interactive-panel",states={},layout={type="group",children={drawing}}}
check(api.ValidateNativeInteractivePanel(panel)~=nil)
local spin=art.motionPanel(panel,"spin")
check(spin and api.ValidateNativeInteractivePanel(spin)~=nil)
local leaf=spin.layout.children[1]
check(leaf.shapes[1].children==drawing.shapes and drawing.shapes[1]==body and #drawing.shapes==2)
check(art.hasMotion(spin,leaf,true,"spin") and not art.hasMotion(spin,leaf,true,"bounce") and spin.states[2].value and spin.animations[1].loop)
check(spin.animations[1].from==-180 and spin.animations[1].to==180 and leaf.shapes[1].bindings.rotation=="motion")
spin.states[2].value=false
check(not art.hasMotion(spin,leaf,true) and art.hasMotion(spin,leaf,false))
spin.states[2].value=true
leaf.shapes[1].bindings.rotation="somethingElse"
check(not art.hasMotion(spin,leaf,true))
leaf.shapes[1].bindings.rotation="motion"
spin.animations[1].to=spin.animations[1].from
check(not art.hasMotion(spin,leaf,true))
local bounce=art.motionPanel(panel,"bounce")
check(bounce and api.ValidateNativeInteractivePanel(bounce)~=nil)
check(art.hasMotion(bounce,bounce.layout.children[1],true,"bounce") and not art.hasMotion(bounce,bounce.layout.children[1],true,"spin"))
check(bounce.animations[1].keyframes[2].value==20 and bounce.animations[1].to==0)
check(api.NativeSchema.animationValue(bounce.animations[1],1.5)==20)
check(art.motionPanel(spin,"spin")==nil and art.motionPanel(panel,"unsupported")==nil)
local bigShapes={}
for i=1,48 do bigShapes[i]={type="rectangle",x=0,y=0,width=10,height=10,fill={1,2,3}} end
local heavy={type="interactive-panel",states={},layout={type="group",children={{type="illustration",label="48 shapes",viewBox={100,100},shapes=bigShapes}}}}
check(api.ValidateNativeInteractivePanel(heavy)~=nil and art.motionPanel(heavy,"spin")==nil)
local boundText=table.clone(label)
boundText.gradientEndColor=nil;boundText.gradientRotation=nil
boundText.bindings={rotation="angle",opacity="opacity",fill="color"}
local textArt={type="illustration",label="Text binding",viewBox={100,100},shapes={boundText}}
local defs={angle={kind="number"},opacity={kind="number"},color={kind="color"}}
check(validate(textArt,defs))
local boundValues={angle=10,opacity=.5,color={10,20,30}}
start=#nodes+1
art.render({},textArt,"font",{255,255,255},connect,function()end,function(id)return boundValues[id]end,{},function()end)
local bound=find("Illustration_text",start)
check(bound.Rotation==10 and bound.TextColor3[1]==10 and math.abs(bound.TextTransparency-.625)<.001)

local validRaw="[[ARCSEN_NATIVE]]fixture"
api.ParseNativeResponse=function(raw)
    if raw==validRaw then return {{kind="text",text="Drawing"},{kind="block",validated=true,panel={},data=panel}},true end
    return {},false,{}
end
local chatData={Messages={{role="user",text="Draw a sample"},{role="assistant",text=validRaw},{role="user",text="Make it spin"}}}
check(vis.localMotion(chatData,"Make it spin",3)~=nil)
chatData.NoSessionMemory=true;check(vis.localMotion(chatData,"Make it spin",3)==nil);chatData.NoSessionMemory=false
chatData.IsHereChat=true;check(vis.localMotion(chatData,"Make it spin",3)==nil);chatData.IsHereChat=false
chatData.IsOpenChat=true;check(vis.localMotion(chatData,"Make it spin",3)==nil);chatData.IsOpenChat=false
api.PolicyReadOnly=true;check(vis.localMotion(chatData,"Make it spin",3)==nil);api.PolicyReadOnly=false
check(vis.localMotion(chatData,"Make it blue",3)==nil)
chatData.Messages[3].text="Make it bounce"
check(vis.localMotion(chatData,"Make it bounce",3)~=nil)
chatData.Messages[2].text="[[ARCSEN_NATIVE]]invalid";check(vis.localMotion(chatData,"Make it bounce",3)==nil)
check(vis.followup("make it bounce")=="animate")
local reply,usable=vis.textOnlyReply("Okay. TOKEN",{{token="TOKEN",text="[[ARCSEN_NATIVE]]data"}})
check(reply=="Okay." and usable)
reply,usable=vis.textOnlyReply("TOKEN",{{token="TOKEN",text="[[ARCSEN_NATIVE]]data"}})
check(not usable and reply:find("No visual",1,true))
reply,usable=vis.textOnlyReply("Hello [[ARCSEN_UI:bad]]",nil)
check(not usable)
reply,usable=vis.textOnlyReply("https://example.com/x",nil)
check(not usable)
reply,usable=vis.textOnlyReply("TOKEN",{{token="TOKEN",text="Plain prose",displayProse=true}})
check(usable and reply=="Plain prose")
-- Global overlay isolation leaves Sibling policy untouched.
local function overlay(behavior)
    local child={ZIndex=2,IsA=function()return true end}
    local root={ZIndex=1,IsA=function()return true end,FindFirstAncestorWhichIsA=function()return {ZIndexBehavior=behavior}end,
        GetDescendants=function()return {child}end}
    root.DescendantAdded={Connect=function(_,fn)root.new=fn end}
    return root,child
end
local root,child=overlay("Global")
art.raiseGlobalOverlay(root,512)
check(root.ZIndex==513 and child.ZIndex==514)
local extra={ZIndex=4,IsA=function()return true end};root.new(extra);check(extra.ZIndex==516)
root,child=overlay("Sibling");art.raiseGlobalOverlay(root,512)
check(root.ZIndex==1 and child.ZIndex==2 and root.new==nil)
local categories={{id="native",order=4,count=900},{id="api",order=1,count=0},{id="chat",order=2,count=1}}
local ordered=index.priorityOrder(categories)
check(ordered[1].id=="api" and ordered[2].id=="chat" and ordered[3].id=="native" and categories[1].id=="native")
print(n,"Pre.7.24 local renderer, motion, intent and priority checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"stability24.luau";path.write_text(suite)
    subprocess.run(["luau",str(path)],check=True)
# Cached official-class metadata checks; no new download required.
cache=Path(os.environ.get("ROBLOX_API_DUMP",".api-cache/Mini-API-Dump.json"))
count=0
if cache.is_file():
    dump=json.loads(cache.read_text())
    classes={x["Name"]:x for x in dump["Classes"]}
    enums={x["Name"]:{i["Name"] for i in x["Items"]} for x in dump["Enums"]}
    fields={"TextLabel":["Text","Font","TextWrapped","RichText","TextColor3","TextTransparency","TextScaled","TextXAlignment","TextYAlignment","TextDirection","TextTruncate","LineHeight","TextStrokeColor3","TextStrokeTransparency"],
    "GuiObject":["AnchorPoint","Position","Size","Visible","BackgroundColor3","BackgroundTransparency","ZIndex"],
    "UIGradient":["Color","Rotation"],"UIPadding":["PaddingLeft","PaddingRight","PaddingTop","PaddingBottom"],"UITextSizeConstraint":["MinTextSize","MaxTextSize"]}
    for c,props in fields.items():
        for prop in props:
            m=next(x for x in classes[c]["Members"] if x["Name"]==prop and x["MemberType"]=="Property")
            assert "ReadOnly" not in m.get("Tags",[]) and m["Security"]["Write"]=="None",(c,prop)
            count+=1
    fonts=re.search(r"local fontNames=\{(.*?)\}",src,re.S).group(1)
    for f in re.findall(r"(\w+)=true",fonts):
        assert f in enums["Font"],f
        count+=1
else:
    print("Roblox API metadata check SKIPPED: provide ROBLOX_API_DUMP or cached Mini-API-Dump.json")
assert all(s in src for s in ('requestMeta.LocalArtworkTransform=true','{localTransform=true}','art.raiseGlobalOverlay(c_input,256)','loc.API.NativeIllustration.raiseGlobalOverlay(viewport,896)','art.raiseGlobalOverlay(settingsPage,1024)'))
assert 'SettingsUsage.json' not in src and 'for i=1,5 do ui.AddSelect("Loop: "..i) end' in src
assert 'line.Font=Enum.Font.Code' in src
print(count+3,"Pre.7.24 API metadata and integration assertions passed")
