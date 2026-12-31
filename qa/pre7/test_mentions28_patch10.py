"""Real prefix dispatch, route selection and picker with isolated service doubles."""
from pathlib import Path
import tempfile,subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
code=r'''
local count=0
local function check(value) count+=1;assert(value,"case "..count) end
local function noop()end
local active={ID="one",Messages={}}
local mode="Off"
local enabled=true
local last,localName,localArg,webCalls
local api={ChatData={one=active},ActiveChatID="one",Active={APIKey="fixture",Model="g"},
    ProviderByModel={g="Gemini"},WebSearchMode="Allow",WebTurn={},ChatUIMode="Allow",
    ChatPreferences={NewAIResponse=true},RenderPolicy={enabled=function()return true end},
    NativeTools={allowed=function()return enabled end},PendingInputFiles={},MaxAttachmentsPerRequest=3,
    AttachmentQuotaLimit=15,PruneAttachmentQuota=function()return 0 end,RefreshPendingAttachmentUI=noop,
    ComposeAttachmentPrompt=function()return "" end,ComposerEditor={reset=noop,submitted=noop},
    Workspace={redact=function(x)return x end,refreshWelcome=noop},TabMemory={toolAllowed=function()return enabled end,toolOptOut=function()return false end}}
local loc={API=api}
local function ding(t)last=t end
local function meg(t)last=t end
local web=api.WebTurn
web.get=function()return mode end
web.target=function()return active end
web.confirm=noop
web.reserve=function()webCalls+=1;return true end
api.imageCapabilities=function()return {renderer=true} end
api.OpenLocalCommand=function(name,q)localName,localArg=name,q;return true end
api.OpenLocalSettingsTool=function()return true end
api.Workspace.searchHistory=function(q)localName,localArg="history",q end
api.Workspace.recordSubmission=function(c,msg)table.insert(c.Messages,msg);return true end
api.VisualIntent={normalize=function(x)return x end}
api.Portrait={intent=function()return false end}
api.ShouldSearchImages=function(q)return q:find("cat") end
api.GetResponseRoute=function()return "Standard",false,false end
api.FailGeneration=function()error("unexpected rejection")end
'''+part('    function web.query(raw)','    function web.currentRequest(meta)')+part('loc.API.GetSceneIntent=function','\ndo\n    local flags={"graph"')+part('-- Prefix dispatch is limited','-- Chat persistence stores messages')+r'''
local m=api.Mentions
local sent
function api.GenerateResponse(chatID,userIndex)
    local startingChat=active
    local routeText=active.Messages[userIndex].text
    local workspaceRetry,manualRetry=false,false
    local responseRoute,expectsGenerativeUI,includeGenerativeGuide,sceneIntent,nativeIntent,intentAnalysis=api.GetResponseRoute()
'''+part('    local mention=loc.API.Mentions.pending[startingChat.Messages[userIndex]]','    local routeMessage = startingChat.Messages[userIndex]')+r'''
    sent={text=routeText,tool=mention,web=turnWeb,route=responseRoute,image=imageTurn,kind=nativeIntent,scene=sceneIntent}
    return true
end
check(#m.matches("@")==10)
check(#m.matches("@M")==2)
check(m.matches("@SE")[1].name=="search")
check(#m.matches("@search ")==0)
check(not m.parse("mail@site.com") and not m.parse("hi @search cat") and not m.parse("@search.io"))
check(not m.parse("@unknown") and not m.parse("@searcher f"))
for _,it in ipairs(m.items)do
    check(m.parse(" @"..it.name.." ")==it)
end
webCalls=0
api.SendMessage("@search Dream channel.")
check(sent.tool=="search" and sent.web=="Search" and sent.text=="Dream channel." and mode=="Off")
check(not m.pending[active.Messages[1]])
local meta={Message=active.Messages[1],WebSearchMode="Allow",AttachmentCount=0}
check(not web.prepareNative(meta,sent.text) and meta.NativeQuery=="Dream channel." and webCalls==1)
local original=sent
api.WebSearchMode="Don't"
check(api.SendMessage("@search cats")==false and sent==original and api.WebSearchMode=="Don't")
api.WebSearchMode="Allow"
check(api.SendMessage("@search https://example.org")==false)
check(api.SendMessage("@search @draw cat")==false)
check(api.SendMessage("@draw")==false)
api.SendMessage("@image แมว")
check(sent.image and sent.web=="Off" and sent.text=="แมว")
mode="Search"
api.SendMessage("@draw cat")
check(not sent.image and sent.route=="Native" and sent.kind=="illustration" and sent.web=="Off" and mode=="Search")
api.SendMessage("@native calculator")
check(sent.route=="Native" and sent.kind=="composition")
api.SendMessage("@3d Solar system")
check(sent.route=="Generative" and sent.scene~=nil)
api.SendMessage("@memory project")
check(sent.tool=="memory" and sent.web=="Off" and sent.text=="project")
mode="Off"
local length=#active.Messages
check(api.SendMessage("@music Jazz") and localName=="/assetbrowser" and localArg=="music Jazz")
check(api.SendMessage("@explorer") and localName=="/explorer")
check(api.SendMessage("@history แมว") and localName=="history" and localArg=="แมว")
check(api.SendMessage("@help") and localName=="/help" and #active.Messages==length)
enabled=false
for _,text in ipairs({"@memory project","@explorer","@music jazz","@image fox"})do check(api.SendMessage(text)==false)end
enabled=true
api.PendingInputFiles={{}}
check(api.SendMessage("@search Dream channel.")==false and api.SendMessage("@history")==false)
api.PendingInputFiles={}
api.PolicyReadOnly=true
check(api.SendMessage("@help")==false)
api.PolicyReadOnly=false
api.SendMessage("ordinary message")
check(not sent.tool and sent.text=="ordinary message" and sent.route=="Standard")
api.SendMessage("mail@site.com")
check(not sent.tool and sent.text=="mail@site.com")
local function signal()
    return {Connect=function(self,f) self.fire=f end}
end
local changed=signal()
local c_box={Text="@",TextEditable=true,Focused=signal(),GetPropertyChangedSignal=function()return changed end,
    IsFocused=function()return true end}
local chat={AbsoluteSize={Y=350},GetPropertyChangedSignal=signal}
local controls={}
local Instance={new=function(kind)
    local o={Activated=signal()};table.insert(controls,o);return o end}
local function dim(...)return {...}end
local UDim2,Color3,Vector2,Corner={new=dim,fromOffset=dim},{fromRGB=dim},{new=dim},noop
local Enum={ScrollingDirection={},TextXAlignment={}}
api.ComposerEditor.reset=function(x)c_box.Text=x;changed.fire()end
'''+part('-- Tool suggestions are composer controls','loc.API.SavedResponsesFrame=addset(')+r'''
changed.fire()
check(#controls==11 and controls[1].Visible and controls[1].CanvasSize[2]==440)
c_box.Text="@se";changed.fire()
check(controls[2].Visible and not controls[3].Visible)
controls[2].Activated.fire()
check(c_box.Text=="@search " and not controls[1].Visible)
active.IsHereChat=true;c_box.Text="@";changed.fire()
check(not controls[1].Visible)
api.EditingMessage={};active.IsHereChat=false;changed.fire()
check(not controls[1].Visible)
print(count,"Pre.7.28-p10 Tool Mentions checks passed")
'''
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/"mentions.luau"
    f.write_text(code)
    subprocess.run(["luau",str(f)],check=True)
