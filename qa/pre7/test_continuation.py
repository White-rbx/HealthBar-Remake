"""Exercise the single-file implementation using real Luau with local fixtures."""
from pathlib import Path
import subprocess
import tempfile

source = Path("Arcsen.lua").read_text(encoding="utf-8")


def section(start, end):
    i = source.index(start)
    return source[i:source.index(end, i)]


suite = r'''
local n=0
local function check(ok)
    n+=1
    assert(ok,"check "..n)
end
local w={clean=function(x)return x end,redact=function(x)return x end}
local loc={API={Default={},Workspace=w},CharacterArt={variant=function(v)return v end}}
local api=loc.API
local images=true
api.NativeTools={allowed=function(scope)return images and scope=="Image" end}
api.RenderPolicy={enabled=function(k)return k=="Illustrations" end}
api.CorePrompt=''' + section('    CorePrompt = [=[', ']=],').split(' = ',1)[1] + ''']=]
''' + section('    w.choices={', '    local file=w.read(w.personalPath') + section(
    '    function w.chatCore(', '    w.personalPrompt=function()'
) + r'''
local original=api.CorePrompt
check(w.personalize({Personality="bad"}).Personality=="Default")
for _,name in ipairs(w.choices.Personality)do
    w.personal=w.personalize({Personality="Literally Friend"})
    local f=w.chatCore(false)
    check(f:find("an AI in Roblox",1,true) and f:find("IMPORTANT SECURITY RULES",1,true) and not f:find("discord.gg",1,true))
    check(w.chatCore(true):find("Chat casually",1,true) and not w.chatCore(true):find("RESPONSE FORMAT",1,true))
    check(f:find("ARCSEN_DOWNLOAD",1,true) and api.CorePrompt==original)
    w.personal=w.personalize({Personality=name})
    check(w.personal.Personality==name)
    if name~="Literally Friend" then
        check(w.chatCore(false)==original and not w.chatCore(true):find("Chat casually",1,true))
        check(not w.extras():find("[sticker:",1,true))
    end
end
local guide,r,k=w.extras()
check(r and k and guide:find("sticker",1,true))
local line,emoji,sticker=w.parseExtras("[[ARCSEN_STATE:Good]] [react:laugh] [sticker:happy] hello",r,k)
check(line=="[[ARCSEN_STATE:Good]] hello" and emoji=="laugh" and sticker=="happy")
local _,a,b=w.parseExtras("[react:unknown] [sticker:remote] hi",r,k)
check(not a and not b)
check(w.parseExtras("print('[react:yes]')",true,true)=="print('[react:yes]')")
local _,x,y=w.parseExtras("[react:yes] [sticker:sad] [[ARCSEN_WEB_SEARCH:x]]",true,true)
check(not x and not y)
images=false
w.personal.EmojiUsage="Off"
check(w.extras()=="")
local _,rx,sx=w.parseExtras("[react:laugh] [sticker:sad] hi",false,false)
check(not rx and not sx)
local commands={}
''' + section('    local catalog={\n        {name="/cal"', '    local aliases={') + section(
    '    function commands.parse(text)', '    function commands.suggestions'
) + section('function loc.API.cameraDraft(', 'loc.API.OpenLocalCommand=') + r'''
check(commands.parse("/AllowCam")=="/allowcam" and not commands.parse("/AllowCamXYZ"))
check(not commands.parse("/openchat"))
local preview=api.cameraDraft({{direction="center",distance=12.3,material="Wood",name="private",position={99}}})
check(preview:find("center Wood 12 studs",1,true) and not preview:find("private",1,true))
check(not api.cameraDraft({{direction="center",distance=81,material="Rock"}}))
local schema={}
api.NativeSchema=schema
schema.initial=function(defs)return {a=false,b=0,c=defs.c.value} end
local combined=false
schema.recompute=function(v)if v.a and v.b==2 then combined=true end end
schema.walkLeaves=function(_,fn)fn({})end
schema.condition=function(_,v)v.c[1]=99;return true end
schema.branch=function()end
''' + section('function loc.API.NativeSchema.probePanel','loc.API.ValidateNativeInteractivePanel =') + r'''
local defs={c={id="c",kind="color",value={1,2,3}}}
local panel={states={{id="a",kind="boolean",value=false},{id="b",kind="number",min=0,max=2,value=0},defs.c}}
check(schema.probePanel(panel,defs,{})==6 and combined)
check(defs.c.value[1]==1)
local recovery={}
local nativeOpen="[[ARCSEN_NATIVE]]"
local function envelope(x)return x end
api.UnknownResponseProtocol=function()end
''' + section('    function recovery.target(', '    function recovery.guide(') + r'''
local ok={token="A",text=nativeOpen.."good"}
local bad={token="B",text=nativeOpen.."bad",parseIssue={}}
local siblings={ok,bad}
check(recovery.target("A B",siblings)==2)
check(not recovery.target("A B B",siblings))
check(not recovery.target("A",siblings))
check(not recovery.target("A B",{ok,ok}))
check(not recovery.target("A B",{bad,bad}))
local validate=recovery.prepare("A B",siblings,{NativeResponseEnabled=true})
api.ResolveUIResponse=function(p,_,_,items)
    if items[2].text=="broken" then items[2].parseIssue={} end
    return {},p
end
local fixed=validate("new",{})
check(fixed.protected[1]==ok and fixed.protected[2].text=="new" and siblings[2]==bad)
check(not validate("broken",{}))
local task={defer=function(fn)fn()end,delay=function(_,fn)taskTimeout=fn end}
local button,scene,chatID={Parent=true},{},1
local message={role="assistant",uiComponent={scene3d={}}}
local chat={Messages={message}}
api.ChatData={chat}
local policy={NoLazyRender=false}
api.RenderPolicy.settings=function()return policy end
local launches=0
local function launch() launches+=1 end
local function render()
''' + section('        if loc.API.RenderPolicy.settings().NoLazyRender then','\n    end\nend') + r'''
end
render()
check(launches==0)
policy.NoLazyRender=true
render()
check(launches==1)
table.insert(chat.Messages,table.clone(message))
render()
check(launches==1)
table.remove(chat.Messages)
message.uiComponent.scene3d.motions={{kind="spin"}}
render()
check(launches==1)
message.uiComponent.scene3d.motions=nil
message.uiComponent.scene3d.interaction={AutoRotate=true}
render()
check(launches==1)
message.uiComponent.scene3d.interaction=nil
render()
check(launches==2)
local gradient={Parent=true,Color="normal"}
local bar={FindFirstChildOfClass=function()return gradient end}
local topic={Parent=true,Text="original"}
local signal={Connect=function()end}
local panel={Parent=true,GetPropertyChangedSignal=function()return signal end,Destroying=signal}
local function addset(_,_,_,_,_,fn)fn(panel)end
local function ListLayout()end
local tools={watch=function()end}
local Instance={new=function()return {} end}
local UDim2,Color3,ColorSequence={new=function()end},{fromRGB=function()end},{new=function()return "red" end}
loc.CharacterArt.visibleTree=function()return true end
local tap
local function o(...)
    if not tap then tap=select(11,...) end
    return {Button={}}
end
''' + section('    loc.API.PermissionReview=addset(', '    loc.API.DangerZone=addset(') + r'''
tap(nil,"button")
check(gradient.Color=="normal")
taskTimeout()
tap(nil,"button")
check(gradient.Color=="normal")
tap(nil,"button")
check(gradient.Color=="red")
taskTimeout()
check(gradient.Color=="red")
tap(nil,"button")
check(gradient.Color=="normal" and topic.Text=="original")
print(n,"continuation checks passed")
'''
with tempfile.TemporaryDirectory() as tmp:
    test = Path(tmp) / "test.luau"
    test.write_text(suite, encoding="utf-8")
    subprocess.run(["luau", str(test)], check=True)
