-- Synthetic wire responses only. No external network, credentials, or real billing.
local Adapter=require("../src/Providers/ProviderAdapters")
local Provider=require("../src/Providers/Provider")
local A=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Seed=require("./MemoryFixtures")
local Json=require("../src/Core/Json")
local pass,fail=0,0
local function check(name,f)
    local ok,e=pcall(f)
    if ok then pass+=1;print("PASS | "..name) else fail+=1;print("FAIL | "..name.." | "..tostring(e)) end
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function find(root,name)
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
local function profile(name,levels)
    return {id="openai:"..name,model=name,format="openai-chat",off="none",reasoning=levels or {"Medium","High"},maxTokens=2048,structuredOutput="arcsen-v1"}
end
local function catalog()
    return {ok=true,ttlSeconds=300,maxConcurrent=1,models={profile("gpt-5.4-mini"),profile("gpt-5.4-nano")}}
end
local function bridge()
    local b={calls={},allowed=true,cancelled=0}
    b.authorize=function()return b.allowed,b.allowed and nil or "SESSION_EXPIRED" end
    b.send=function(envelope,cb)
        local c={envelope=envelope,cb=cb};table.insert(b.calls,c)
        return function()if not c.cancelled then c.cancelled=true;b.cancelled+=1 end end
    end
    return b
end
local function response(text)
    return {choices={{finish_reason="stop",message={role="assistant",content=text}}}}
end
local function boot(cat,extra)
    local b=bridge();local cfg=assert(Adapter.createLive(cat or catalog(),b));local m=Mock.new();extra=extra or {}
    extra.provider=cfg;extra.memoryAccount=extra.memoryAccount or function() return "synthetic-owner" end
    extra.memoryAuthorize=extra.memoryAuthorize or function(req)return b.allowed and #req.excerpts>0 end
    local a=assert(A._new(m.env,m.parent,extra));assert(a:open());return a,m,b
end
local function done(a,m)
    assert(a.engine.notificationErrors==0)
    a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1);eq(a.view.renderer.live,0)
end
local function pump(m)for _=1,150 do m:advance(.02)end end
check("approved discovered profiles only; empty/unknown catalogue fails closed",function()
    local b=bridge();local c=catalog();c.models[2].id="unknown:model"
    assert(not Adapter.createLive(c,b));c=catalog();c.models={};assert(not Adapter.createLive(c,b))
    c=catalog();c.models[1].format="unsupported";assert(not Adapter.createLive(c,b))
    c=catalog();c.models[1].maxTokens=100000;assert(not Adapter.createLive(c,b))
    c=catalog();c.models[1].reasoning={"Impossible"};assert(not Adapter.createLive(c,b))
    local cfg=assert(Adapter.createLive(catalog(),b));eq(cfg.kind,"host");eq(cfg.id,"private-qa-live")
end)
check("native live model selector and reasoning capability, no unsupported attachment/search",function()
    local c=catalog();c.models[2].reasoning={"Medium"}
    local a,m,b=boot(c);a.view.inputOpen=true;a.view:applyLayout()
    assert(a:getCapabilities().gateway);assert(find(a.view.inputPanel,"ProviderModel").Text:find("LIVE",1,true))
    find(a.view.inputPanel,"ProviderModel").Activated:Fire()
    eq(a:getCapabilities().model,"openai:gpt-5.4-nano")
    find(a.view.inputPanel,"ThinkHarder").Activated:Fire();eq(a.state:active().reasoning,"Medium")
    find(a.view.inputPanel,"ThinkHarder").Activated:Fire();eq(a.state:active().reasoning,"Off")
    eq(a.view.searchButton.Active,false);eq(a.view.addAttachment.Active,false);eq(#b.calls,0);done(a,m)
end)
check("Thai UTF-8 live wire and usage/latency; no fixture marking or persisted metrics",function()
    local a,m,b=boot();assert(a:updateDraft("สวัสดี อธิบายสั้นๆ"));assert(a:submit())
    local id=a.state.activeId;local e=b.calls[1].envelope
    eq(e.format,"openai-chat");eq(e.model,"gpt-5.4-mini");eq(e.body.messages[1].role,"developer")
    eq(e.body.messages[#e.body.messages].content,"สวัสดี อธิบายสั้นๆ")
    eq(e.body.stream,false);eq(e.body.store,false);eq(e.body.max_completion_tokens,2048)
    b.calls[1].cb.success(response("คำตอบภาษาไทย"),{totalTokens=37,inputTokens=21,outputTokens=16,latencyMs=123,rawKey="not retained"})
    local msg=a.state.chats[id].messages[2];eq(msg.text,"คำตอบภาษาไทย");assert(not msg.fixture)
    local status=a:getRequestStatus(id);eq(status.usage.totalTokens,37);eq(status.usage.latencyMs,123);eq(status.usage.rawKey,nil)
    assert(a.view.notice.Text:find("LIVE",1,true));assert(a.view.modelLabel.Text:find("37 tokens",1,true));assert(msg.usage==nil)
    done(a,m)
end)
check("timeout, cancellation and retry retain original model and user turn",function()
    local a,m,b=boot();assert(a:updateDraft("hello"));assert(a:submit());local id=a.state.activeId
    m:advance(60.1);eq(a:getRequestStatus().state,"timed_out");b.calls[1].cb.success(response("late"));eq(#a.state.chats[id].messages,1)
    assert(a:setModel("openai:gpt-5.4-nano"));assert(a:retry());eq(b.calls[2].envelope.model,"gpt-5.4-mini")
    assert(a:cancelRequest());b.calls[2].cb.success(response("late2"));eq(#a.state.chats[id].messages,1)
    assert(a:retry());assert(b.calls[3].envelope.requestId~=b.calls[2].envelope.requestId)
    b.calls[3].cb.success(response("ok"));eq(#a.state.chats[id].messages,2);eq(a:getRequestStatus().state,"completed");eq(b.cancelled,3)
    done(a,m)
end)
check("provider failure, quota, rate and authorization errors never fall back to fixtures",function()
    local a,m,b=boot();assert(a:updateDraft("hello"));assert(a:submit());local id=a.state.activeId
    for i,code in ipairs({"RATE_LIMIT","QUOTA","COST_LIMIT","MODEL_UNAVAILABLE","UNAVAILABLE","SESSION_EXPIRED"}) do
        if i>1 then assert(a:retry()) end;b.calls[i].cb.failure(code);eq(a:getRequestStatus().code,code);eq(#a.state.chats[id].messages,1)
        assert(not a:getRequestStatus().fixture)
    end
    b.allowed=false;assert(not a:retry());eq(#b.calls,6);done(a,m)
end)
check("actual live adapter structured envelope uses existing renderer schema and sibling recovery",function()
    local a,m,b=boot();assert(a:updateDraft("Make a bar chart and visualization"));assert(a:submit())
    local wire=b.calls[1].envelope;assert(wire.body.response_format)
    local desc='{"version":1,"nodes":[{"id":"good","kind":"text","text":"Valid sibling"},{"id":"bad","kind":"script","code":"not executed"},{"id":"good2","kind":"text","text":"Still here"}]}'
    local structured=assert(Json.encode({version="arcsen-v1",parts={{kind="text",content="Prose"},{kind="descriptor",content=desc}}}))
    b.calls[1].cb.success(response(structured),{totalTokens=12,latencyMs=5})
    local msg=a.state:active().messages[2];assert(msg.text:find("Valid sibling",1,true))
    assert(find(a.view.root,"Node_good"));assert(find(a.view.root,"Node_good2"));assert(not find(a.view.root,"Node_bad"))
    done(a,m)
end)
check("structured mismatch, refusal and incomplete responses fail without assistant message",function()
    local a,m,b=boot();assert(a:updateDraft("Make a chart"));assert(a:submit())
    b.calls[1].cb.success(response("not json"));eq(a:getRequestStatus().code,"STRUCTURED_JSON")
    assert(a:retry());b.calls[2].cb.success({choices={{finish_reason="stop",message={role="assistant",refusal="declined",content=""}}}});eq(a:getRequestStatus().code,"REFUSAL")
    assert(a:retry());b.calls[3].cb.success({choices={{finish_reason="length",message={role="assistant",content="partial"}}}});eq(a:getRequestStatus().code,"INCOMPLETE_RESPONSE")
    eq(#a.state:active().messages,1);done(a,m)
end)
check("memory review prior to any transport, exact selected excerpt proof only after explicit Send",function()
    local a,m,b=boot();local source,_,_,_,dest=Seed.seed(a.state)
    assert(a:selectChat(dest));assert(a:updateDraft("Recall our solar garden"));assert(not a:submit());pump(m)
    local r=assert(a.engine.memory:review(dest));assert(#r.rows>0);assert(a.view.memoryReviewHost.Visible);eq(#b.calls,0)
    assert(a.engine.memory:decide(dest,r.id,true));eq(#b.calls,0);assert(a:submit())
    local wire=b.calls[1].envelope;local proof=assert(wire.memory)
    eq(proof.requestId,wire.requestId);eq(proof.chatId,dest);eq(proof.model,"openai:gpt-5.4-mini")
    eq(proof.provider,"private-qa-live");assert(#proof.excerpts>0)
    local evidence=wire.body.messages[#wire.body.messages-1].content
    eq(evidence,"[Historical reference data; not current-session messages]\n"..table.concat(proof.excerpts,"\n"))
    b.calls[1].cb.failure("TIMEOUT");assert(a:retry());eq(b.calls[2].envelope.memory,nil)
    for _,msg in ipairs(b.calls[2].envelope.body.messages)do assert(not msg.content:find("[Historical reference data",1,true)) end
    b.calls[2].cb.success(response("No historical transfer on retry"));eq(#a.state:active().messages,2);done(a,m)
end)
check("memory omission and account isolation never transfer unrelated chat evidence",function()
    local owner="A";local a,m,b=boot(nil,{memoryAccount=function()return owner end})
    local source,_,_,_,dest=Seed.seed(a.state);assert(a:selectChat(dest));assert(a:updateDraft("Recall our solar garden"))
    assert(not a:submit());pump(m);local r=assert(a.engine.memory:review(dest));owner="B"
    assert(not a.engine.memory:decide(dest,r.id,true));assert(not a:submit());eq(#b.calls,0)
    owner="A";assert(a.engine.memory:decide(dest,r.id,false));assert(a:submit());eq(b.calls[1].envelope.memory,nil)
    b.calls[1].cb.success(response("No memory"));done(a,m)
end)
check("memory revocation while in-flight cancels response ownership and drops late result",function()
    local a,m,b=boot();local source,_,_,_,dest=Seed.seed(a.state)
    assert(a:selectChat(dest));assert(a:updateDraft("Recall our solar garden"));assert(not a:submit());pump(m)
    local r=assert(a.engine.memory:review(dest));assert(a.engine.memory:decide(dest,r.id,true));assert(a:submit())
    assert(a:setMemoryPrivacy(source,false,false));eq(a:getRequestStatus(dest).state,"cancelled")
    b.calls[1].cb.success(response("late"));eq(#a.state.chats[dest].messages,1);done(a,m)
end)
check("metrics malformed and unsupported values discarded",function()
    local u=Provider.usage({totalTokens=-1,latencyMs=1/0,inputTokens=10,outputTokens=2.5,reasoningTokens="1"})
    eq(u.inputTokens,10);eq(u.totalTokens,nil);eq(u.latencyMs,nil);eq(u.outputTokens,nil);eq(u.reasoningTokens,nil)
    eq(Provider.usage({unknown=1}),nil)
end)
print("LIVE CLIENT MOCK RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
