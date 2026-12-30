"""Run the actual model-selected memory controller with synthetic private tabs and a fake provider/approval boundary."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]

suite=r'''
local n=0
local function check(x) n+=1;assert(x,"memory tool case "..n) end
local api,tab,cache,grants,toolGrants,toolEpoch={},{},{},{},{},{}
local loc={API=api}
local folder="fixture"
local w={shareText=function(t)return t end,messageID=function(m)return m.WorkspaceID end,
    chatCore=function()return "AI policy"end,personalPrompt=function()return " style"end}
api.Workspace=w;api.TabMemory=tab;api.GetRuntimeIdentity=function()return " identity"end
api.ThinkingPreference={instruction=function()return ""end}
api.IsProviderRefusal=function(reason)return reason=="SAFETY" end
api.ProviderByModel={one="Gemini",two="OpenAI",three="Claude",four="DeepSeek"}
api.SetThinkingStatus=function()end
api.ReplyQuality={memory=w.shareText};api.WebTurn={snippet=w.shareText}
local decoded
local function flatten(t)
    if type(t)~="table" then return tostring(t) end
    local parts={}
    for k,v in pairs(t)do table.insert(parts,tostring(k).."="..flatten(v))end
    return table.concat(parts," ")
end
local s={HttpService={
    JSONDecode=function(_,raw)
        if decoded then return decoded end
        local name,q=raw:match('^{"name":"([^"]+)","query":"([^"]*)"}$')
        if not name then error("fixture malformed JSON")end
        return {name=name,query=q}
    end,
    JSONEncode=function(_,t)return flatten(t)end}}
'''+part('    function tab.allowed(chat)','    local function read(file,id,v)')+part(
    '    function tab.intent(raw)','    function tab.report(d)'
)+r'''
local a={ID="a",Title="Gogulu Project Overview",Messages={
    {role="user",text="My project is called Gogulu",WorkspaceID="a1",timestamp=100},
    {role="assistant",text="Fabricated project is BadCanary",WorkspaceID="a2",timestamp=101},
    {role="user",text="project password ghost-key",WorkspaceID="a3",timestamp=102},
    {role="user",text="project attachment secret",WorkspaceID="a4",timestamp=103,attachmentCount=1}
}}
local sourceOff={ID="off",Title="Excluded project",NoGlobalMemory=true,Messages={{role="user",text="project OFF_CANARY",WorkspaceID="off1"}}}
local sourceDraft={ID="draft",IsDraft=true,Title="draft project",Messages={{role="user",text="project DRAFT_CANARY",WorkspaceID="draft1"}}}
local sourceHere={ID="here",IsHereChat=true,Title="HereChat",Messages={{role="user",text="project HERE_CANARY",WorkspaceID="here1"}}}
local sourceSessionOff={ID="sessionOff",NoSessionMemory=true,Title="project",Messages={{role="user",text="project SESSION_CANARY",WorkspaceID="session1"}}}
local thai={ID="thai",Title="โครงการ",Messages={{role="user",text="ชื่อโครงการคือ ต้นมะม่วง",WorkspaceID="thai1"}}}
local titleOnly={ID="title",Title="Orchid Garden Overview",Messages={{role="user",text="My first prototype is ready",WorkspaceID="title1"}}}
local b={ID="b",Title="New tab",IsDraft=true,RequestConfig={Model="one"},Messages={{role="user",text="What was my project called?",WorkspaceID="b1"}}}
api.ChatData={a=a,b=b,off=sourceOff,draft=sourceDraft,here=sourceHere,sessionOff=sourceSessionOff,thai=thai,title=titleOnly}
api.Active={Model="one"};api.ActiveChatID="b"
local options={ResponseRoute="Standard",AttachmentCount=0,WebChoice="Auto"}
check(tab.toolAllowed(b)) -- New destination drafts are eligible; sources never are.
check(tab.toolOffer(b,b.Messages[1].text,options))
check(tab.intent(b.Messages[1].text)=="auto") -- Not a legacy recall trigger.
check(tab.toolOffer(b,"I don't remember my project name",options))
check(tab.toolOffer(b,"ชื่อโครงการของผมคืออะไร",options))
check(tab.toolOffer(b,"¿Cómo se llamaba mi proyecto?",options))
check(tab.toolOffer(b,"Hello",options)) -- Advertised, never executed unless a model requests it.
check(not tab.toolOffer(b,"Only this chat, please",options))
check(not tab.toolOffer(b,"Don't search other chats",options))
check(not tab.toolOffer(b,"Don't inspect my other chats",options))
check(not tab.toolOffer(b,"Don't use any data from previous chats",options))
check(not tab.toolOffer(b,"Use only what I said in this chat",options))
check(tab.toolOffer(b,"I don't remember the name from the previous chat",options))
check(not tab.toolOffer(b,"ไม่ต้องค้นแชทอื่น",options))
for _,k in ipairs({"Retry","Image","Visual","Editor","Explorer"})do
    local copy=table.clone(options);copy[k]=true;check(not tab.toolOffer(b,"What was my project called?",copy))
end
for k,v in pairs({ResponseRoute="Native",AttachmentCount=1,WebChoice="Search"})do
    local copy=table.clone(options);copy[k]=v;check(not tab.toolOffer(b,"What was my project called?",copy))
end
check(not tab.toolOffer(b,"Read https://example.org",options))
local function marker(name,q) return '[[ARCSEN_MEMORY:{"name":"'..name..'","query":"'..q..'"}]]' end
local raw=marker("memory.search","project name")
local inspect=marker("memory.inspect","")
check(tab.toolCandidate(raw))
check(tab.toolCandidate("[[ARCSEN_STATE:Good|#FFFFFF|#000000]]\n"..raw))
check(not tab.toolCandidate("Example: "..raw))
check(not tab.toolCandidate('[[ARCSEN_NATIVE]]{"text":"'..raw..'"}[[/ARCSEN_NATIVE]]'))
check(tab.toolParse(raw).query=="project name")
check(tab.toolParse(inspect).name=="memory.inspect")
check(not tab.toolParse(raw..raw))
check(not tab.toolParse(raw.." hello"))
check(not tab.toolParse("hello "..raw))
check(not tab.toolParse(marker("memory.search","")))
check(not tab.toolParse(marker("memory.execute","project")))
check(not tab.toolParse(marker("memory.search",string.rep("a",241))))
check(not tab.toolParse(marker("memory.search","https://example.org")))
check(not tab.toolParse(marker("memory.search","password")))
decoded={name="memory.search",query="project",extra=true}
check(not tab.toolParse(raw));decoded=nil
local hits=tab.toolFind(b,tab.toolParse(raw),{})
check(#hits==1 and hits[1].Content=="My project is called Gogulu")
check(hits[1].ChatTitle=="Gogulu Project Overview")
check(tab.toolFind(b,tab.toolParse(marker("memory.search","โครงการ")),{} )[1].Content:find("ต้นมะม่วง",1,true))
check(tab.toolFind(b,tab.toolParse(marker("memory.search","Orchid")),{} )[1].ChatTitle=="Orchid Garden Overview")
check(#tab.toolFind(b,tab.toolParse(inspect),{})<=3)
local dated={ID="dated",Title="Today notes",Messages={{role="user",text="We named a test tree Cypress",WorkspaceID="dated1",timestamp=os.time()}}}
api.ChatData.dated=dated
local dateHits=tab.toolFind(b,tab.toolParse(marker("memory.inspect","today")),{})
check(#dateHits==1 and dateHits[1].Content:find("Cypress"))
api.ChatData.dated=nil
check(not tab.toolFind(b,tab.toolParse(marker("memory.search","BadCanary")),{}))
check(not tab.toolFind(b,tab.toolParse(marker("memory.search","NotInAnyChat")),{}))
local calls,reviewed=0,0
local reply="Your project is Gogulu."
local before,after
local wire
local function provider(messages,prompt,config,meta,purpose)
    calls+=1;wire=prompt
    check(purpose=="Memory lookup" and config.Model==api.Active.Model)
    check(not prompt:find("OFF_CANARY") and not prompt:find("SESSION_CANARY") and not prompt:find("HERE_CANARY")
        and not prompt:find("DRAFT_CANARY") and not prompt:find("ghost-key") and not prompt:find("BadCanary"))
    if before then before()end
    check(meta.CheckChatAccess())
    if after then after()end
    return reply,{finishReason="STOP"}
end
api.Request=provider
local live=true
local function run(decision,rawCall,mutate,msg,finish)
    b.Messages[1].text=msg or "What was my project called?"
    local diagnostics={scanned=0,excluded=0,matched=0,selected=0}
    local meta={ChatID="b",MemoryToolOffered=true,Message=b.Messages[1],UserIndex=1,
        MemoryToolUserText=b.Messages[1].text,AttachmentCount=0,ResponseRoute="Standard",WebChoice="Auto",
        MemoryDiagnostics=diagnostics,WorkspaceSections={Context=12}}
    local out={{role="user",content=meta.Message.text}}
    local session={model=b.RequestConfig.Model}
    local oldCalls=calls
    local ok,result=tab.toolFollow(b,meta,rawCall or raw,function()return live end,session,out,function(chat,model,h,valid)
        reviewed+=1
        check(chat==b and model==api.Active.Model and valid() and h[1].Content:find("Gogulu"))
        if mutate then mutate()end
        return decision
    end,finish)
    return ok,result,calls-oldCalls,meta
end
local ok,result,used,meta=run("deny")
check(ok and used==0 and result:find("No other%-chat") and reviewed==1 and meta.MemoryToolReply)
ok,result,used,meta=run("once")
check(ok and used==1 and result==reply and wire:find("otherChatQuotes") and wire:find("Gogulu"))
check(not tab.toolAuto(b,"one") and reviewed==2 and meta.MemoryDiagnostics.selected==1)
check(meta.WebChoice=="Off" and meta.RecoveryLimit==0 and meta.NativeResponseEnabled==false)
local repeatCalls=calls
local success,repeatReply=tab.toolFollow(b,meta,raw,function()return true end,{model="one"},{},nil)
check(success and repeatReply:find("unavailable") and calls==repeatCalls)
ok,result,used=run("session")
check(ok and used==1 and tab.toolAuto(b,"one") and reviewed==3)
ok,result,used=run("deny")
check(ok and used==1 and reviewed==3) -- no repeated approval after explicit session grant
for _,model in ipairs({"two","three","four"})do
    api.Active.Model=model;b.RequestConfig.Model=model
    check(not tab.toolAuto(b,model))
    ok,result,used=run("once")
    check(ok and used==1)
end
api.Active.Model="one";b.RequestConfig.Model="one"
tab.toolRevoke(b)
check(not tab.toolAuto(b,"one"))
ok,result,used=run("once",nil,function()a.NoGlobalMemory=true end)
check(ok and used==0 and result:find("changed"))
a.NoGlobalMemory=false
ok,result,used=run("once",nil,function()tab.toolRevoke(b)end)
check(ok and used==0)
ok,result,used=run("once",nil,function()a.Messages[1].text="My project is called Changed" end)
check(ok and used==0)
a.Messages[1].text="My project is called Gogulu"
ok,result,used=run("once",nil,function()api.Active.Model="two"end)
check(ok and used==0)
api.Active.Model="one"
ok,result,used=run("once",nil,function()api.ActiveChatID="a"end)
check(ok and used==0)
api.ActiveChatID="b"
ok,result,used=run("once",nil,function()b.Messages[1].text="Edited question"end)
check(ok and used==0)
ok,result,used=run("once",nil,function()live=false end)
check(ok and used==0);live=true
b.NoGlobalMemory=true
check(not tab.toolOffer(b,"Question",options))
ok,result,used=run("once")
check(ok and used==0);b.NoGlobalMemory=false
b.NoSessionMemory=true
ok,result,used=run("once")
check(ok and used==0);b.NoSessionMemory=false
b.IsHereChat=true
ok,result,used=run("once")
check(ok and used==0);b.IsHereChat=false
api.PolicyReadOnly=true
ok,result,used=run("once")
check(ok and used==0);api.PolicyReadOnly=false
ok,result,used=run("once",raw,nil,"Only this chat")
check(ok and used==0)
ok,result,used=run("once",raw,nil,nil,{truncated=true})
check(ok and used==0)
ok,result,used=run("once",raw,nil,nil,{finishReason="SAFETY"})
check(ok and used==0)
ok,result,used=run("once",raw..raw)
check(ok and used==0)
reply="No matching memory."
ok,result,used=run("once",marker("memory.search","NotInAnyChat"))
check(ok and used==1 and result==reply and wire:find("not_found") and not wire:find("Gogulu"))
reply=raw
ok,result,used=run("once")
check(ok and used==1 and result:find("invalid") and not result:find("ARCSEN_MEMORY"))
reply="Your project is Gogulu."
after=function()a.NoGlobalMemory=true end
ok,result,used=run("once")
check(not ok and used==1 and result:find("changed"));after=nil;a.NoGlobalMemory=false
after=function()tab.toolRevoke(b)end
ok,result,used=run("once")
check(not ok and used==1);after=nil
local core=tab.compactPrompt(b,{localOnly=true},{})
check(not core:find("Prior summary"))
-- Exercise the real existing provider adapters with fixture JSON/transport.
''' + part('loc.API.ContentText = function','-- Serialize shared provider scratch fields') + r'''
local decodeCall=s.HttpService.JSONDecode
local adapterSends=0
local outboundWires={}
s.HttpService.UrlEncode=function(_,v)return v end
s.HttpService.JSONDecode=function(self,value)
    if value~="fixture-response" then return decodeCall(self,value) end
    local resultText=api.RequestUsagePurpose=="Chat" and raw or "Your project is Gogulu."
    if api.RequestProvider=="Gemini" then return {candidates={{finishReason="STOP",content={parts={{text="ignored",thought=true},{text=resultText}}}}}}
    elseif api.RequestProvider=="Claude" then return {stop_reason="end_turn",content={{type="text",text=resultText}}}
    else return {choices={{finish_reason="stop",message={content=resultText}}}} end
end
api.GetModelMaxTokens=function()return 4096 end
api.GetTemperatureMax=function()return 1 end
api.SupportsRequestTemperature=function()return false end
api.ThinkingPreference.apply=function()end
api.RequestStage=function()end
api.BuildProviderMessageContent=function(item)return item.content end
api.EncodeProviderPayload=flatten
api.RecordDailyTokenUsage=function()end
api.SendHTTP=function(_,method,_,payload,meta)
    adapterSends+=1
    check(method=="POST")
    table.insert(outboundWires,payload)
    if api.RequestUsagePurpose=="Memory lookup" then
        check(meta.CheckChatAccess())
        check(payload:find("otherChatQuotes") and payload:find("Gogulu") and not payload:find("OFF_CANARY"))
    else
        check(payload:find("MEMORY TOOLS",1,true) and not payload:find("Gogulu"))
    end
    return "fixture-response"
end
api.Request=function(messages,prompt,config,meta,purpose)
    calls+=1
    return api.PerformRequest(messages,prompt,config,meta,purpose)
end
for _,model in ipairs({"one","two","three","four"})do
    api.Active.Model=model;b.RequestConfig={Model=model,APIKey="fixture"}
    tab.toolRevoke(b)
    local initial,info=api.PerformRequest({{role="user",content="What was my project called?"}},tab.toolGuide(),b.RequestConfig,{ChatID="b"},"Chat")
    check(initial==raw and info.provider==api.ProviderByModel[model])
    ok,result,used,meta=run("once",initial)
    check(ok and used==1 and result=="Your project is Gogulu.")
    check(meta.MemoryDiagnostics.delivery=="Quotes in payload")
end
check(adapterSends==8 and #outboundWires==8)
print(n,"Pre.7.28 patch 2 memory tool runtime checks passed")
'''
with TemporaryDirectory() as tmp:
    file=Path(tmp)/"memorytool.luau"
    file.write_text(suite)
    subprocess.run(["luau",str(file)],check=True)

# Integration assertions check actual wiring, not just the helper in isolation.
flow=part("    local recallOnly=responseRoute==", "        local localMotion")
send=part('    local target=loc.API.WebTurn.target()','    local confirmed=loc.API.WebTurn.confirm(target,url)')
assert 'memory.toolOffer(startingChat,routeText' in flow
assert 'MemoryToolOffered=memoryOffered' in flow and 'memory.toolGuide()' in flow
assert 'recallOnly and not memoryOffered and memory.emptyRecall' in flow
assert 'session.otherChatQuotes=matches' not in flow and 'memory.matches(startingChat,routeText' not in flow
assert 'confirmQuery(' not in send
assert 'responseOK and memory.toolCandidate(responseText)' in src
assert src.index('memory.toolFollow(startingChat,requestMeta')<src.index('loc.API.Manual26.follow(startingChat,requestMeta')
assert 'return requestMeta.MemoryToolReply or requestMeta.GuideUsed' in src
assert 'requestMeta.CheckChatAccess and not requestMeta.CheckChatAccess()' in src
assert 'tab.toolAuto(chat,model)' in flow or 'if tab.toolAuto(chat,model) then decision="auto"' in src
assert 'loc.API.TabMemory.toolRevoke(chat)' in src
assert 'toolOptOut(userText)' in src
print("12 Pre.7.28 patch 2 source wiring checks passed")
