"""Pre.7.25 production helper checks with local Luau fixtures only."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]

suite=r'''
local api={ChatPreferences={NewAIResponse=true},ChatData={},Workspace={}}
local loc={API=api,CharacterArt={}}
local n=0
local function check(ok) n+=1;assert(ok,"check "..n) end
local art=loc.CharacterArt
'''+part('    function art.assetID(value)','    function art.frameSlots(')+part('loc.API.NativeSchema = {','-- Shared offline lexer.')+part('loc.API.VisualIntent={}', 'loc.API.GetResponseRoute = function')+part('loc.API.ProductManual=function','loc.API.BuildSystemPrompt = function')+part('loc.API.NormalizeMemoryResult =','-- Only balanced, harmless')+r'''
local v=api.VisualIntent
local header="[[ARCSEN_STATE:Good|#2E8B57|#FFFFFF]]"
check(v.textOnlyReply(header.."\nHi!")== "Hi!")
check(v.textOnlyReply(header.."Draw what?[[ARCSEN_MESSAGE_BREAK]]Any subject?")=="Draw what?\nAny subject?")
local _,allowed=v.textOnlyReply(header.."[[ARCSEN_LUA_SCRIPT]]")
check(not allowed)
check(v.followup("makr it spin")=="animate")
check(v.motionKind("Makr it spin 😭")=="spin")
check(not v.motionKind("do not make it spin"))
check(v.textOnArt("Draw a box with text on it"))
check(v.textOnArt("วาดภาพพร้อมข้อความบนวัตถุ"))
check(not v.textOnArt("draw a fox"))
check(api.ProductManual("What is ProfileStatus?"):find("account age"))
check(api.ProductManual("hello")=="")
check(api.ProductManual("ExperienceSettings About"):find("FAQ"))
check(api.NormalizeMemoryResult(header.."\n```md\n• Project\n- ทดสอบ\n```")=="• Project\n - ทดสอบ")
check(not pcall(api.NormalizeMemoryResult,"• Title\n- [[ARCSEN_FAKE]]"))
local tab,grants={},{}
'''+part('    function tab.allowed(chat)','    local function path(id,v)')+r'''
local chat={}
check(tab.inspect(chat) and not tab.mayShare(chat))
tab.grant(chat,true)
check(tab.mayShare(chat))
chat.NoSessionMemory=true
check(not tab.inspect(chat) and not tab.mayShare(chat))
check(not tab.inspect({IsHereChat=true}))
local draw=api.NativeIllustration
local leaf={type="illustration",label="Box",viewBox={100,100},shapes={
    {type="rectangle",x=10,y=10,width=80,height=80,fill={255,0,0}},
    {type="text",x=25,y=30,width=50,height=40,fill={255,255,255},text="Hi",layer=1}}}
local panel={type="interactive-panel",states={},layout={type="group",children={leaf}}}
check(api.NativeSchema.panelKind(panel)=="Image by Layout")
check(api.NativeSchema.panelKind({layout={type="group",children={{type="graph"}}}})=="Simulated data")
local spin=draw.motionPanel(panel,"spin")
check(spin and api.NativeSchema.panelKind(spin)=="Animation")
check(draw.hasText(spin.layout.children[1].shapes))
local messages={{role="assistant",text="[[ARCSEN_NATIVE]]fixture"},{role="assistant",text="caption"},{role="user",text="Make it bounce"}}
api.ParseNativeResponse=function()return {{kind="block",data=spin,panel={},validated=true}} end
local bounce=v.localMotion({Messages=messages},messages[3].text,3)
check(bounce and draw.hasMotion(bounce,bounce.layout.children[1],true,"bounce"))
check(bounce.layout.children[1].shapes[1].children==leaf.shapes)
check(bounce.layout.children[2].bind=="play" and bounce.layout.children[3].op=="reset-all")
check(api.NativeSchema.animationValue(bounce.animations[1],1.5)>0)
do
    local clock,queued=0,nil
    local os={clock=function()return clock end}
    local task={delay=function(_,fn)queued=fn;return fn end,cancel=function(fn)if queued==fn then queued=nil end end}
    local d,schema=bounce,api.NativeSchema
    local defs={motion=d.states[1],play=d.states[2]}
    local values={motion=0,play=true}
    local p={Parent={IsA=function()return false end},Visible=true,IsA=function(_,name)return name=="GuiObject" end}
    local cleanups,signals={},{}
    local policy,destroyed,resetAnimation,update
    local function observe(_,key,fn)signals[key]=fn end
    local function watch(fn)update=fn end
'''+part('        if d.animations then\n            local elapsed,ended=', '        if hasSlider then\n            connections')+r'''
    update()
    check(queued and signals.AbsolutePosition)
    for i=1,15 do clock+=.1;queued() end
    check(values.motion==20)
    values.play=false;update()
    check(not queued)
    resetAnimation();values.motion=0;update()
    check(not queued and values.motion==0)
    values.play=true;update()
    check(queued~=nil)
    p.Visible=false;signals.Visible()
    check(not queued)
    p.Visible=true;signals.Visible()
    check(queued~=nil)
    cleanups[1]()
    check(not queued)
end
spin.layout.children[3].label="different controls"
check(not v.localMotion({Messages=messages},messages[3].text,3))
local commands={}
api.Workspace.redact=function(t)return t end
'''+part('    function commands.assetQuery(raw)','    function commands.parse(text)')+r'''
check(commands.assetIntent("Find roblox music jazz")=="jazz")
check(not commands.assetIntent("find a whale decal"))
local scope,query=commands.assetQuery("music jazz")
check(scope=="Audio" and query=="jazz")
local enabled=true
api.NativeTools={allowed=function(k)return enabled and k=="Audio" end}
local task={spawn=function(fn)fn()end,delay=function()end}
local Enum={AudioSubType={Music="Music"}}
local Instance={new=function()return {}end}
local game={}
local calls=0
function game:GetService(name)
    check(name=="AssetService")
    return {SearchAudioAsync=function(_,params)
        calls+=1
        check(params.AudioSubType=="Music" and params.SearchKeyword=="jazz")
        return {IsFinished=false,GetCurrentPage=function()return {
            {Id=123,Title="Jazz",AudioType="Music",Creator={Name="A"},IsEndorsed=true},
            {Id=789,Title="Effect",AudioType="SoundEffect",IsEndorsed=true},
            {Id=456,IsEndorsed=false}
        }end}
    end}
end
'''+part('loc.API.NativeAssetSearch={}', '    local categories={Decal=')+r'''
end
local result,more
api.NativeAssetSearch.start("jazz",function(items,_,nextPage)result=items;more=nextPage end,{subtype="Music"})
check(result and #result==1 and result[1].id=="123" and result[1].creator=="A")
enabled=false
check(more and not more(function()error("unauthorized")end) and calls==1)
local frame={Parent=true,SetAttribute=function()end}
api.ChatData.a={ThinkingStage="Repairing UI Response",Busy=true}
api.ActiveChatID="a"
api.Workspace.renderEpoch=1
api.LayoutUnits={width=function()return 200 end}
art.responseStatus=function(stage)return stage end
art.createResponseStatus=function()art.activeStatus={frame=frame};return art.activeStatus end
art.updateResponseStatus=function()end
local Color3={fromRGB=function()end}
'''+part('loc.API.RefreshThinkingStatus = function','loc.API.SetThinkingStatus = function')+r'''
api.RefreshThinkingStatus("a")
loc.ChatRenderLayoutIndex=700
api.RefreshThinkingStatus("a")
check(frame.LayoutOrder>700)
frame.LayoutOrder=0
api.RefreshThinkingStatus("b")
check(frame.LayoutOrder==0)
print(n,"Pre.7.25 offline checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"stability25.luau"
    path.write_text(suite)
    subprocess.run(["luau",str(path)],check=True)
