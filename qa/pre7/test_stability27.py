"""Execute production functions with deterministic clocks, transport and GUI fixtures."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
suite=r"""
local api,art={},{}
local loc={API=api}
local n=0
local function check(v) n+=1;assert(v,"case "..n) end
local now=1
local os={clock=function()return now end,date=os.date,time=os.time}
local task={defer=function(fn)fn()end,wait=function(delay)now+=delay end}
local tab,cache,grants,folder={},{},{},"fixture"
local w={shareText=function(v)return v end,messageID=function(m)return m.WorkspaceID end}
"""+part('    function tab.allowed(chat)','    local function read(file,id,v)')+part('    function tab.intent(raw)','    function tab.timeline(')+part('    function tab.sameQuotes','    function tab.compactPrompt')+r"""
local a={ID="a",Messages={{role="user",text="My project name is Juniper",WorkspaceID="msg"}}}
local b={ID="b",Messages={}}
api.ChatData={a=a,b=b}
local q="Inspect my other chats"
check(tab.intent(q)=="once")
check(tab.matches(b,q)[1].Content==a.Messages[1].text)
check(tab.intent("Please inspect my other chats about Juniper")=="once")
check(tab.intent("Don't inspect my other chats")=="local")
check(tab.intent("Inspect my other chatbot")=="auto")
check(tab.intent("Inspect my other chats")=="once")
q="What is my project name?"
local function ask() return tab.confirmQuery(b,q,"one",true) end
check(ask()==false)
now+=16
check(ask()==false)
a.Messages[1].text="My project name is Evergreen"
check(ask()==false)
local approved=ask()
check(approved and approved[1].Content==a.Messages[1].text)
local msg={}
tab.approveOnce(msg,approved,"one")
check(tab.consume(msg,"two")==nil)
tab.approveOnce(msg,approved,"one")
check(tab.consume(msg,"one")==approved and not tab.consume(msg,"one"))
check(ask()==false)
a.NoGlobalMemory=true
check(ask()==nil)
a.NoGlobalMemory=false
b.NoSessionMemory=true
check(ask()==nil)
b.NoSessionMemory=false
check(tab.confirmQuery(b,q,"one",false)==nil)
check(tab.confirmQuery(b,"Hello","one",true)==nil)
local refreshed,shown,removed=0,0,0
api.Workspace={personal={},refreshWelcome=function()refreshed+=1 end}
art.activePet={Parent=true,Destroy=function()removed+=1 end}
art.refreshPet=function()shown+=1 end
"""+part('    function art.hideMessagePet','    function art.createResponseStatus')+r"""
art.applyVisibility("PetVisible",{PetVisible=false},api)
check(not art.activePet and removed==1 and shown==0 and art.petSuppressed)
art.applyVisibility("PetVisible",{PetVisible=true},api)
check(shown==1 and not art.petSuppressed)
art.applyVisibility("MascotVisible",{MascotVisible=false},api)
check(refreshed==1 and not api.Workspace.personal.MascotVisible and shown==1)
local calls,status=0,503
local request=function()calls+=1;return {StatusCode=status,Body="body"}end
api.ResponseGuard={RequestSeconds=30,HTTPAttemptLimit=8}
api.CheckRequestAlive=function(meta)assert(not meta.Cancelled)end
api.RequestUsagePurpose="Chat"
api.RequestProvider="P"
api.RequestModel="A"
api.SetThinkingStatus=function()end
api.RequestStage=function()return {}end
api.ProviderHTTPFailure=function(code)return "HTTP",tostring(code) end
api.BoundedTransport=function(work,_,_,prepare)prepare();return work()end
"""+part('loc.API.SendHTTP = function','loc.API.ContentText = function')+r"""
local function send(meta)return pcall(api.SendHTTP,"fixture","POST",nil,"",meta or {ChatID="b"})end
local before=now
check(not send() and calls==2 and now-before==2)
check(not send() and calls==3)
local meter=api.ProviderBudgets["P/A"]
check(meter.retries==1 and meter.failed==3 and meter.resume-now==15)
check(not send() and meter.blocked==1 and calls==3)
status=200;api.RequestModel="B"
check(send() and calls==4)
api.RequestModel="A";now+=16
check(send() and meter.success==1 and meter.streak==0)
check(not send({ChatID="b",HTTPAttempts=8}) and calls==5)
check(not send({ChatID="b",CheckChatAccess=function()return false end}) and calls==5)
status=503
check(not send({ChatID="b",HTTPAttempts=7}) and calls==6)
local frames=0
local s={RunService={Heartbeat={Wait=function()frames+=1 end}}}
"""+part('loc.API.PanelQueue27=function','loc.API.RenderNativeResponse = function')+r"""
local root={Parent=true}
local add,start=api.PanelQueue27(root)
local out=""
for i=1,4 do
    add({Parent=true},function()out..=i;if i==3 then root.Parent=nil end end)
end
check(out=="1")
start()
check(out=="123" and frames==3)
local nativeOpen="[[ARCSEN_NATIVE]]"
local recovery={}
"""+part('    function recovery.target','    function recovery.prepare')+part('loc.API.NativeFailure={}','loc.API.ProtectNativeResponse = function')+part('loc.API.ParseNativeResponse = function','loc.API.NativeScalar = function')+r"""
local left=nativeOpen..'{"type":"interactive-panel"}[[/ARCSEN_NATIVE]]'
local right=nativeOpen..'{"type":"chart"}[[/ARCSEN_NATIVE]]'
s.HttpService={JSONDecode=function(_,p)
    local name=p:match('^{"type":"([%a%-]+)"}$')
    assert(name)
    return {type=name}
end}
api.NativeComponentIssue=function(d)if d.type=="interactive-panel" then return nil,{geometry=160}end end
api.NativeWireIssue=function(code)return {code=code}end
api.GenerationTrace={native=function(_,issue)return issue end}
api.NativeDiagnosticText=function()return "damaged"end
local parts,found,issue=api.ParseNativeResponse("before"..left.."between"..left..right)
check(found and not issue and #parts==5 and parts[3].text=="between" and parts[5].data.type=="chart")
parts,found,issue=api.ParseNativeResponse(left..nativeOpen..'bad[[/ARCSEN_NATIVE]]'..right)
check(issue.code=="invalid-json" and parts[1].kind=="block" and parts[2].kind=="native-error" and parts[3].data.type=="chart")
check(recovery.target("abc",{{token="a",text=left},{token="b",parseIssue=issue},{token="c",text=right}})==2)
parts,found,issue=api.ParseNativeResponse(left..left..left)
check(issue.code=="illustration-budget" and parts[2].kind=="block")
api.UnknownResponseProtocol=function(t,_,mode,start)if mode=="NATIVE" then return nil,t:find(nativeOpen,start,true) end end
api.GenerationTrace.issue=function(_,code)return {code=code} end
api.GenerationTrace.capture=function()end
api.GenerationTrace.format=function(issue)return issue.code end
api.ValidateRequestedUI=function()return nil end
api.ChatPreferences={NewAIResponse=true}
api.NativeSchema={walkLeaves=function(_,visit)visit({type="illustration"})end}
s.HttpService.JSONDecode=function(_,payload)
    if payload:find("chart",1,true) then return {type="chart"} end
    return {type="interactive-panel",layout={}}
end
"""+part('function loc.API.ResolveUIResponse(','-- Store only sampling options')+r"""
local meta={NativeIntent="illustration",NativeResponseEnabled=true,PictureCount=2}
local list={{token="A",text=left},{token="B",text=right},{token="C",text=left}}
local _,_,err,issue,keep=api.ResolveUIResponse("A between B and C",{},meta,list)
check(not err and not issue)
meta.PictureCount=3
_,_,err,issue,keep=api.ResolveUIResponse("A between B and C",{},meta,list)
check(err and issue.code=="NATIVE_COUNT" and keep)
meta.NativeResponseEnabled=false
_,_,err,issue,keep=api.ResolveUIResponse("A between B and C",{},meta,list)
check(err and not keep)
print(n,"Pre.7.27 consent, character, cooldown, rendering and recovery checks passed")
"""
with TemporaryDirectory() as tmp:
    f=Path(tmp)/"test27.luau"
    f.write_text(suite)
    subprocess.run(["luau",str(f)],check=True)
