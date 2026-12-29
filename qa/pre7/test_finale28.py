"""Run production functions with a local provider boundary, fake frames and a deterministic JSON fixture."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
suite=r'''
local api,tab,w,v,recovery={},{},{},{},{}
local loc={API=api}
local ver={sion="-pre.QA"}
local function warn(...)end
local n=0
local function check(x) n+=1;assert(x,"case "..n) end
local s={HttpService={}}
local cache,grants,folder={},{},'fixture'
api.TabMemory=tab
api.Workspace=w
w.shareText=function(t)return t end
w.messageID=function(m)return m.WorkspaceID end
w.redact=w.shareText
w.chatCore=function()return "policy"end
w.personalPrompt=function()return ""end
api.GetRuntimeIdentity=w.personalPrompt
api.ThinkingPreference={instruction=w.personalPrompt}
api.ReplyQuality={memory=w.shareText}
api.WebTurn={snippet=w.shareText}
local function flatten(t)
    if type(t)~="table" then return tostring(t) end
    local parts={}
    for k,v in pairs(t)do table.insert(parts,tostring(k).."="..flatten(v))end
    return table.concat(parts," ")
end
s.HttpService.JSONEncode=function(_,t)return flatten(t)end
s.HttpService.UrlEncode=function(_,v)return v end
s.HttpService.JSONDecode=function()return {}end
api.RequestStage=function()end
api.GetModelMaxTokens=function()return 4096 end
api.GetTemperatureMax=function()return 1 end
api.BuildProviderMessageContent=function(m)return m.content end
api.ProviderByModel={test="Gemini"}
api.EncodeProviderPayload=flatten
local wire
api.SendHTTP=function(_,_,_,p)wire=p;return "{}"end
api.GetProviderFinishReason=function()return "STOP" end
api.IsProviderOutputTruncated=function()return false end
api.ReadGeminiResponse=function()return "ok"end
api.RecordDailyTokenUsage=function()end
'''+part('    function tab.allowed(chat)','    local function read(file,id,v)')+part('    function tab.intent(raw)','    function tab.report(')+part('loc.API.CollectMemoryTranscript =','loc.API.HasConfiguredAPI =')+part('loc.API.PerformRequest =','-- Serialize shared provider scratch fields')+r'''
local a={ID="a",CreatedAt=10,Title="CanaryTab",Messages={{role="user",text="My fictional planet is KaloPear",WorkspaceID="ma"}}}
local b={ID="b",Title="Question",Messages={{role="user",text="Inspect my other chats",WorkspaceID="mb"}}}
api.ChatData={a=a,b=b}
local sources={}
check(api.CollectMemoryTranscript(nil,nil,sources):find("KaloPear") and sources.a and sources.b)
api.GlobalMemory={Content="KaloPear",UpdatedAt=20,Sources=sources}
local function capture()
    local session={otherChatQuotes=tab.matches(b,b.Messages[1].text)}
    local prompt=tab.compactPrompt(b,session,{})
    api.PerformRequest({{role="user",content=b.Messages[1].text}},prompt..flatten(session),{Model="test",APIKey="fixture"},{})
    return wire
end
check(capture():find("KaloPear") and wire:find("CanaryTab"))
cache[a]=project("a",a)
a.NoGlobalMemory=true
check(not api.CollectMemoryTranscript():find("KaloPear"))
check(not capture():find("KaloPear") and not wire:find("CanaryTab"))
check(api.GlobalMemory.Content=="KaloPear")
local legacy={Content="KaloPear",UpdatedAt=20}
check(not tab.summaryAllowed(legacy))
check(tab.summaryAllowed({Content="earlier",UpdatedAt=5}))
check(tab.summaryAllowed({Content="unrelated",UpdatedAt=20,Sources={b=true}}))
a.NoGlobalMemory=false
check(tab.summaryAllowed(legacy))
a.NoSessionMemory=true
check(not capture():find("KaloPear"))
a.NoSessionMemory=false
b.NoGlobalMemory=true
check(not capture():find("KaloPear"))
b.NoGlobalMemory=false
api.ChatData.a=nil
check(not capture():find("KaloPear"))
api.ChatData.a=a
local startingChat,session,sections,summaryAtStart,requestMeta=b,{}, {Memory=8},api.GlobalMemory,{}
local routeText=b.Messages[1].text
local chatID,runID,userIndex="b",1,1
local function install()
'''+part('        if session.otherChatQuotes or (sections.Memory or 0)>0 then','        local localMotion')+r'''
end
install()
check(requestMeta.CheckChatAccess())
a.NoGlobalMemory=true
check(not requestMeta.CheckChatAccess())
a.NoGlobalMemory=false
api.GlobalMemory={Content="changed"}
check(not requestMeta.CheckChatAccess())
'''+part('    w.historyPage=function','    w.loadedMessages=function')+part('loc.API.HereWindow=function','loc.API.RenderChat = function')+r'''
local destroyed,updates=0,0
local function row()return {body={Parent=true,Destroy=function()destroyed+=1 end}}end
local function refresh()updates+=1 end
for _,size in ipairs({1,120,121,1000,10000})do
    local first,last=w.historyPage(size)
    local rows={}
    for i=first,last do rows[i]=row() end
    local window=api.HereWindow("here",first,last,true,rows,refresh)
    local mounted=0
    for i=size+1,size+500 do
        assert(window.advance(i,true));rows[i]=row()
    end
    for index in pairs(rows)do mounted+=1;assert(index>=window.first and index<=window.last)end
    check(mounted==120 and window.last==size+500)
    check(not window.advance(size+501,false) and not window.live and window.last==size+500)
    check(not window.advance(size+502,true))
    local prior=window.first
    while prior>1 do
        local left,right=w.historyPage(size+502,prior-1)
        assert(right==prior-1 and right-left<120)
        prior=left
    end
    check(prior==1)
    print("HereChat",size,"+500 messages,",mounted,"rows mounted")
end
local old=api.HereWindow("x",1,120,false,{},refresh)
check(not old.advance(999,true))
local jumped=api.HereWindow("x",1,120,true,{},refresh)
check(jumped.advance(550,true) and jumped.first==431)
'''+part('    function v.pictureCount(t)','    function v.creation(t)')+r'''
local q13="Draw two separate images of an apple and a banana"
local q14="Draw three separate pictures of a fox, wolf and cat"
local function names(t)return v.pictureSubjects(t,v.pictureCount(t))end
check(table.concat(names(q13),",")=="apple,banana")
check(table.concat(names(q14),",")=="fox,wolf,cat")
check(not names("Draw three apples in one image"))
check(not names("Draw two separate images of a dog and dog"))
check(not names("Draw 3 separate pictures of fruit and a bar chart"))
local function wirePic(subject)
    return '[[ARCSEN_NATIVE]]{"type":"interactive-panel","title":"'..subject..'"}[[/ARCSEN_NATIVE]]'
end
api.UnknownResponseProtocol=nil
'''+part("loc.API.NativeSchema = {","-- Shared offline lexer.")+part(
    "loc.API.ValidateNativeRecoveryObject = function","loc.API.NativeScalar = function"
)+part("loc.API.NativeComponentIssue = function","loc.API.NativeResponsePlain = function")+part(
    '    function recovery.pictureBatch','    function recovery.guide('
)+part('function loc.API.ResolveUIResponse(','-- Store only sampling options')+part(
    'loc.API.NativeResponsePrompt = [=[',']=]\n'
)+']=]\n'+r'''
api.ChatPreferences={NewAIResponse=true}
api.GenerationTrace={capture=function()end,issue=function(_,code)return {code=code}end}
api.UnknownResponseProtocol=function(t,_,mode,start)if mode=="NATIVE" then return nil,t:find("[[ARCSEN_NATIVE]]",start,true) end end
api.ValidateRequestedUI=function()end
api.SetThinkingStatus=function()end
api.IsProviderRefusal=function()return false end
local count=1
s.HttpService.JSONDecode=function(_,val)
    local name=assert(val:match('"title":"(%a+)"'))
    local shapes={}
    for i=1,count do shapes[i]={type="ellipse",x=i,y=3,width=20,height=10,fill={20,40,80}} end
    local leaf={type="illustration",label=name,viewBox={100,100},shapes=shapes}
    return {type="interactive-panel",title=name,states={},layout={type="group",children={leaf}}}
end
local function run(q,original,answer,expected,flags)
    local meta={NativeIntent="illustration",PictureCount=v.pictureCount(q),PictureSubjects=names(q),NativeResponseEnabled=true,AttachmentCount=0}
    local raw,entries=api.ProtectNativeResponse(original,{finishReason="STOP"})
    local _,_,err,issue,keep=api.ResolveUIResponse(raw,{},meta,entries)
    assert(err and keep and issue.code=="NATIVE_COUNT")
    local calls=0
    api.Request=function(msg,guide,config,owner,purpose)
        assert(not guide:find("Keep the required state marker first",1,true))
        calls+=1;assert(owner==meta and purpose=="UI recovery" and config.Token==4096)
        assert(msg[1].content=="Draw separately: "..expected)
        if not answer then error("503")end
        return answer,{finishReason="STOP"}
    end
    local function live()return flags~="off"end
    local fixed=recovery.fillPictures(raw,entries,meta,{Token=9000},live)
    if flags=="off" then check(calls==0) else
        check(calls==1 and not meta.Recovering)
        check(not recovery.fillPictures(raw,entries,meta,{},live) and calls==1)
    end
    check(api.RestoreNativeResponse(raw,entries)==original)
    return fixed and api.RestoreNativeResponse(fixed.prose,fixed.protected)
end
local apple,banana=wirePic("apple"),wirePic("banana")
local fox,wolf,cat=wirePic("fox"),wirePic("wolf"),wirePic("cat")
check(run(q13,apple,banana,"banana")==apple.."\n"..banana)
check(run(q14,fox.."\n"..cat,wolf,"wolf")==fox.."\n"..wolf.."\n"..cat)
check(run(q14,cat,wolf.."\n"..fox,"fox, wolf")==fox.."\n"..wolf.."\n"..cat)
check(not run(q13,apple,nil,"banana"))
check(not run(q13,apple,apple,"banana"))
check(not run(q13,apple,"extra "..banana,"banana"))
check(not run(q13,apple,banana,"banana","off"))
count=18 -- 216 units per panel, so two fit and three overflow.
check(run(q13,apple,banana,"banana")==apple.."\n"..banana)
check(not run(q14,fox.."\n"..cat,wolf,"wolf"))
-- One malformed panel between valid siblings, with protected whitespace.
api.GenerationTrace.json=function(_,_)return {code="JSON_SYNTAX",stage="JSON Syntax"}end
api.GenerationTrace.native=function(_,issue)return {code=issue.code,stage="Marker extraction"}end
api.GenerationTrace.format=function(issue)return issue.code end
count=1
local broken='[[ARCSEN_NATIVE]]{"type":"interactive-panel", "title":"wolf", ]}[[/ARCSEN_NATIVE]]'
local original=fox.."\n"..broken.."\n"..cat
local function namedRepair(answer)
    local meta={NativeIntent="illustration",PictureCount=3,PictureSubjects=names(q14),NativeResponseEnabled=true,AttachmentCount=0}
    local raw,entries=api.ProtectNativeResponse(original,{finishReason="STOP"})
    local _,_,err,issue,keep=api.ResolveUIResponse(raw,{},meta,entries)
    assert(err and keep and issue)
    local calls=0
    api.Request=function(msg,guide,_,owner,purpose)
        calls+=1
        check(msg[1].content=="Draw separately: wolf" and owner==meta and purpose=="UI recovery")
        check(guide:find("Maximum remaining geometry: 406",1,true)~=nil)
        if not answer then error("503")end
        return answer,{finishReason="STOP"}
    end
    local fixed=recovery.fillPictures(raw,entries,meta,{Token=4096},function()return true end)
    check(calls==1 and not meta.Recovering and meta.RecoveryAttempt==1)
    if not fixed then
        local retained=api.RestoreNativeResponse(raw,entries)
        check(retained:find(fox,1,true) and retained:find(cat,1,true))
        return
    end
    local rendered=api.RestoreNativeResponse(fixed.prose,fixed.protected)
    check(rendered:find(fox,1,true) and rendered:find(wolf,1,true) and rendered:find(cat,1,true))
    check(not rendered:find("ARCSEN_NATIVE_DATA_PLACEHOLDER",1,true) and not rendered:find("JSON Extraction",1,true))
    check(rendered:find(fox,1,true)<rendered:find(wolf,1,true) and rendered:find(wolf,1,true)<rendered:find(cat,1,true))
    return true
end
check(namedRepair(wolf))
check(not namedRepair(nil))
check(not namedRepair(cat))
local task={wait=function()end,spawn=function(fn)fn()end}
local function ding()end
local persisted
local function writefile(_,raw)persisted=raw end
local function readfile()return persisted end
api.EnsureArcsenStorage=function()end
s.HttpService.JSONEncode=function(_,row)return row.user or table.clone(row)end
s.HttpService.JSONDecode=function(_,row)return row end
api.Active={}
api.HasConfiguredAPI=function()return true end
api.SetMemoryStage=function()end
api.NormalizeMemoryResult=function(text)return text end
'''+part('loc.API.SaveGlobalMemory =','loc.API.CollectMemoryTranscript =')+part('loc.API.ReviewCurrentMemory =','loc.API.AskMemoryToModify =')+r'''
a.NoGlobalMemory=true
local previous={Sources={a=true},Content="KaloPear",UpdatedAt=20}
api.GlobalMemory=previous
api.AutoSummary={}
local calls,change=0,false
api.RequestMemoryText=function(text,_,purpose,guard)
    calls+=1
    check(guard() and not text:find("KaloPear",1,true) and text:find("Inspect my other chats",1,true))
    if change then b.NoGlobalMemory=true;check(not guard()) end
    return "new summary"
end
api.ReviewCurrentMemory(api.AutoSummary)
check(not persisted and calls==0 and not api.RebuildSummary)
api.ReviewCurrentMemory()
check(api.RebuildSummary==previous and calls==0 and not persisted)
api.RebuildUntil=0
api.ReviewCurrentMemory()
check(not persisted and calls==0)
change=true
api.ReviewCurrentMemory()
check(calls==1 and api.GlobalMemory==previous and not persisted and not api.MemoryBusy)
change=false
b.NoGlobalMemory=false
api.ReviewCurrentMemory()
api.ReviewCurrentMemory()
check(calls==2 and persisted.Content=="new summary" and not persisted.Legacy)
check(not persisted.Sources.a and persisted.Sources.b and tab.summaryAllowed(persisted))
b.NoGlobalMemory=true
check(not tab.summaryAllowed(persisted))
-- Production save loop with a deterministic yield after each source row.
local os={}
local elapsed=0
os.clock=function()elapsed+=.01;return elapsed end
local syncs,waits=0,0
tab.sync=function()syncs+=1 end
api.NormalizeChatPreferences=w.shareText
api.Active.Model="test"
w.cloneData,w.readVariants,w.contextSetting,w.clean,w.storageData=w.shareText,w.shareText,w.shareText,w.shareText,w.shareText
w.reactions,w.stickers={},{}
api.InputFormatting={messageRuns=function()end}
api.ChatData={here={Title="HereChat",IsHereChat=true,Messages={}},other={Messages={},NoGlobalMemory=true}}
for i=1,241 do api.ChatData.here.Messages[i]={role="herechat",text=tostring(i)} end
'''+part('    w.dates=function(chat)','    w.rename=function(')+part('loc.API.SaveChats = function(reason)','loc.API.LoadChats = function')+r'''
task.wait=function()waits+=1 end
check(api.SaveChats("HereChat"))
check(waits==241 and syncs==0 and #persisted.Chats.here.Messages==241 and persisted.Chats.other.NoGlobalMemory)
local last=persisted
task.wait=function()w.saveSerial+=1 end
check(not api.SaveChats("HereChat") and persisted==last)
task.wait=function()api.PolicyReadOnly=true end
check(not api.SaveChats("HereChat") and persisted==last)
api.PolicyReadOnly=false
check(api.SaveChats() and syncs==2 and persisted~=last)
print(n,"Pre.7.28 memory, paging and missing-picture checks passed")
'''
with TemporaryDirectory() as tmp:
    f=Path(tmp)/"test28.luau"
    f.write_text(suite)
    subprocess.run(["luau",str(f)],check=True)
