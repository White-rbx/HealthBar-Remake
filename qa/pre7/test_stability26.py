"""Pre.7.26. Execute production helpers with offline transport, frame and clock fixtures."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
mock=Path("qa/pre7/test_graphics21.py").read_text().split("suite=r'''",1)[1].split("''' + part",1)[0]
suite=mock+part("loc.API.LayoutUnits={}","loc.API.NativeResponseFullPrompt")+part("loc.API.NativeSchema = {","-- Shared offline lexer.")+r'''
local n=0
local function check(ok)n+=1;assert(ok,"test 26 #"..n)end
local cfg={RasterResolution="256"}
api.RenderPolicy={settings=function()return cfg end,effective=function()return {detail=16}end,enabled=function()return true end}
local function connect(signal,fn)signal:Connect(fn)end
local modifier=Instance.new("UIScale")
modifier.Scale=1
local host={FindFirstChildOfClass=function()return modifier end}
local artwork={type="illustration",viewBox={200,100},label="Mixed",shapes={
  {type="group",x=0,y=0,width=200,height=100,children={
    {type="group",x=10,y=10,width=160,height=60,children={
      {type="rectangle",x=10,y=10,width=120,height=40,fill={255,0,0}},
      {type="text",x=10,y=10,width=120,height=40,fill={255,255,255},text="QA",layer=1},
      {type="ellipse",x=10,y=10,width=120,height=40,fill={1,1,1},layer=2}
    }}
  }}
}}
local canvas=api.NativeIllustration.render(host,artwork,"font",{1,1,1},connect,function()end,function()end,{},function()end)
local items={}
for _,obj in ipairs(nodes)do if obj.Name then items[obj.Name]=obj end end
local rect,txt,oval=items.Illustration_rectangle,items.Illustration_text,items.Illustration_ellipse
for _,scale in ipairs({.5,.75,1,1.25}) do
    modifier.Scale=scale
    modifier.signals.Scale()
    check(math.abs(rect.Size[1]*scale-120)<.001)
    check(math.abs(txt.Position[1]*scale-10)<.001)
    check(oval.Size[1]==txt.Size[1] and rect.Position[1]==oval.Position[1])
end
local task={defer=function(fn)fn()end}
local Vector2={new=function(x,y)return {X=x,Y=y}end}
''' + part('loc.API.CreateChatScrollController=function','do\n    local layout=c_scr:FindFirstChildOfClass') + r'''
api.ChatData={here={IsHereChat=true},regular={}}
local tick,id=nil,"here"
local heartbeat={Connect=function(_,fn)tick=fn;return {Disconnect=function()tick=nil end}end}
local frame={Parent={},AbsoluteCanvasSize={Y=710},AbsoluteWindowSize={Y=210},CanvasPosition={X=0,Y=0}}
local layout={AbsoluteContentSize={Y=710}}
local controller=api.CreateChatScrollController(frame,layout,heartbeat,function()return 1,id end)
for i=1,10 do
    frame.AbsoluteCanvasSize.Y+=25
    controller.seek("bottom")
    tick(1/30)
    check(frame.CanvasPosition.Y==500+25*i and tick==nil)
end
controller.cancel(true)
controller.seek("bottom")
check(not tick)
id="regular"
controller.seek("bottom",nil,true)
tick(.02)
check(tick~=nil)
controller.cancel()
local delayed,saves,commits,drawn=0,0,0,0
local pending
task.delay=function(_,fn)pending=fn;delayed+=1 end
local function escapeHeaderText(v)return v end
api.SaveChats=function()saves+=1 end
api.ActiveChatID="here"
api.ChatData.here.Messages={}
api.EnsureHereChatTab=function()return "here" end
api.DrawMessage=function()drawn+=1 end
api.CommitChatCanvas=function()commits+=1 end
api.PendingNewMessageMarkers={}
''' + part('        local dirtyCount\n        local savePending=false\n        local function queueHereSave','        commandCore.setOutput(')+r'''
for i=1,12 do api.AppendHereChatMessage("test",{displayName="fixture"}) end
check(#api.ChatData.here.Messages==12 and drawn==12 and commits==12)
check(saves==0 and delayed==1)
pending()
check(saves==1)
api.ActiveChatID="regular"
api.AppendHereChatMessage("background",{})
check(drawn==12 and commits==12)
-- Incoming messages while a sliced write yields require a second flush.
local serial=delayed
api.SaveChats=function(reason)
    check(reason=="HereChat")
    saves+=1
    if saves==2 then api.AppendHereChatMessage("mid-write",{}) end
end
pending()
check(saves==2 and delayed==serial+1)
pending()
check(saves==3 and delayed==serial+1)
api.PolicyReadOnly=true
queueHereSave(5000)
pending()
check(saves==3)
api.PolicyReadOnly=false
local request,waits
api.ResponseGuard={RequestSeconds=30,HTTPAttemptLimit=9}
api.CheckRequestAlive=function(meta)assert(not meta.Cancelled)end
api.RequestUsagePurpose="Chat"
api.SetThinkingStatus=function()end
api.SetMemoryStage=function()end
api.RequestStage=function()return {}end
api.ProviderHTTPFailure=function(status)return "FAIL",tostring(status) end
api.BoundedTransport=function(work,_,_,prepare)prepare();return work()end
task.wait=function(seconds)waits+=seconds end
''' + part('loc.API.SendHTTP = function','loc.API.ContentText = function') +r'''
for _,status in ipairs({502,503,504,403}) do
    for _,memory in ipairs({true,false}) do
        local calls=0
        waits=0
        request=function()
            calls+=1
            return {StatusCode=calls==1 and status or 200,Body="ok"}
        end
        local meta={MemoryRequest=memory}
        if not memory then meta.ChatID="a" end
        local ok,body=pcall(api.SendHTTP,"fixture","POST",nil,"",meta)
        check(status==403 and not ok and calls==1 or status~=403 and ok and body=="ok" and calls==2 and waits==2)
    end
end
local calls=0
request=function()calls+=1;return {StatusCode=503}end
check(not pcall(api.SendHTTP,"fixture","POST",nil,"",{ChatID="a"}) and calls==2)
local tab,cache,grants,folder={},{},{},"fixture"
local w={shareText=function(v)return v end,messageID=function(m)return m.WorkspaceID end}
''' + part('    function tab.allowed(chat)','    local function read(file,id,v)')+part('    function tab.intent(raw)','    function tab.timeline(')+r'''
local current={ID="now",Messages={}}
local other={ID="prev",Title="Orchard",Messages={{role="user",text="My apple is green",WorkspaceID="1"}}}
api.ChatData={now=current,prev=other}
for _,q in ipairs({"Can you inspect other chats about apple?", "ช่วยดูแชทอื่นเรื่อง apple","Check previous chat orchard","inspect other chats"}) do
    check(tab.intent(q)=="once")
    local hit=tab.matches(current,q)
    check(hit and hit[1].Content=="My apple is green")
end
check(tab.intent("Check my chatbot")=="auto")
check(tab.intent("Look in the other table")=="auto")
check(tab.intent("Check our previous chat")=="once")
check(tab.intent("Inspect other tablets")=="auto")
other.NoGlobalMemory=true
check(not tab.matches(current,"inspect other chats"))
other.NoGlobalMemory=false
check(not tab.matches(current,"don't inspect other chats"))
print(n,"Pre.7.26 graphics, HereChat, network and recall checks passed")
'''
with TemporaryDirectory() as tmp:
    f=Path(tmp)/"test26.luau"
    f.write_text(suite)
    subprocess.run(["luau",str(f)],check=True)
