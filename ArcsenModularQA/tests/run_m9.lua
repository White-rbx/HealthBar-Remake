local A=require("../src/Core/Arcsen")
local Adapter=require("../src/Providers/ProviderAdapters")
local Provider=require("../src/Providers/Provider")
local Structured=require("../src/Providers/StructuredOutput")
local Context=require("../src/Chat/Context")
local Visual=require("../src/IntelligentUI/VisualData")
local Schema=require("../src/IntelligentUI/Schema")
local Json=require("../src/Core/Json")
local State=require("../src/Core/State")
local Attachments=require("../src/Chat/Attachments")
local Ground=require("../src/Providers/Grounding")
local Inline=require("../src/IntelligentUI/Inline")
local Icons=require("../src/UI/Icons")
local Persist=require("../src/Core/Persistence")
local Seed=require("./MemoryFixtures")
local H=require("../src/QA/NativeAcceptance")
local Fixture=require("../src/QA/FixtureProvider")
local Mock=require("./MockNative")
local D=require("../src/QA/Descriptors")
local Guard=require("../src/Sandbox/DataGuard")
local Media=require("../src/HostIntegration/MediaPlayer")
local Explorer=require("../src/Sandbox/Explorer")
local Projects=require("../src/IntelligentUI/Projects")
local Pack=require("../src/Animation/AnimationPack")
local pass,fail=0,0
local function check(name,fn)
    local ok,why=pcall(fn);if ok then pass+=1;print("PASS | "..name) else fail+=1;print("FAIL | "..name.." | "..tostring(why)) end
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function find(root,name)
    if root.Name==name then return root end
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
local function fire(root,name) local b=assert(find(root,name),name);b.Activated:Fire();return b end
local peakNative,peakRenderer,peakJobs,peakOwned=0,0,0,0
local function sample(a,m)
    local r=a.view.renderer
    peakNative=math.max(peakNative,m:peakCount());peakRenderer=math.max(peakRenderer,r.peak);peakJobs=math.max(peakJobs,m:peakTimerCount())
    local n=0;for _ in pairs(r.owned) do n+=1 end;peakOwned=math.max(peakOwned,n);eq(n,r.live);assert(r.live<=r.MAX_INSTANCES)
end
local function cleanup(a,m)
    sample(a,m);local renderer=a.view.renderer
    a:destroy();m:drain();eq(renderer.live,0);eq(m:timerCount(),0);eq(m:instanceCount(),1);eq(m:count(),0)
    eq(a.engine.active,0);eq(next(a.engine.memory.jobs),nil);eq(next(a.engine.memory.reviews),nil)
end
local function boot(config,extra)
    local m=Mock.new();local options=extra or {};options.provider=config
    local a=assert(A._new(m.env,m.parent,options));assert(a:open());return a,m
end
local function envelope(parts)
    return assert(Json.encode({version=Structured.VERSION,parts=Json.array(parts)}))
end
local mixed=envelope({{kind="text",content="Thai ไทย [[icon:heart]] $x^2$"},{kind="descriptor",content=D.recovery},{kind="text",content="After"}})
local function response(format,text)
    if format=="openai-chat" then return {choices={{finish_reason="stop",message={role="assistant",content=text}}}} end
    return {candidates={{finishReason="STOP",content={role="model",parts={{text=text}}}}}}
end
local function adapter(format,enabled)
    local calls,meta={},{}
    local cfg=assert(Adapter.create(format,{id="synthetic-wire",defaultModel="fixture-model",structuredBoundary=enabled==true,
        models={{id="fixture-model",maxTokens=2048,structuredOutput=enabled and Structured.VERSION or nil},{id="plain-model",maxTokens=512}},
        authorize=function(v)table.insert(meta,v);return true end,
        send=function(v,cb)table.insert(calls,{wire=v,cb=cb});return function()end end}))
    return cfg,calls,meta
end
for _,format in ipairs({"openai-chat","gemini-generate"}) do
    check(format.." explicitly declared structured wire, ordered output, local schema validation",function()
        local cfg,calls,meta=adapter(format,true);local a,m=boot(cfg);assert(a:updateDraft("Make a chart and interactive UI"));local id=a.state.activeId
        assert(a:submit());eq(#calls,1);eq(meta[1].structuredOutput,Structured.VERSION)
        local wire=calls[1].wire.body;local schema
        if format=="openai-chat" then eq(wire.response_format.type,"json_schema");eq(wire.response_format.json_schema.strict,true);schema=wire.response_format.json_schema.schema
        else eq(wire.generationConfig.responseFormat.text.mimeType,"APPLICATION_JSON");schema=wire.generationConfig.responseFormat.text.schema;eq(wire.generationConfig.responseSchema,nil);eq(wire.generationConfig.responseMimeType,nil) end
        eq(schema.additionalProperties,false);eq(schema.properties.parts.items.additionalProperties,false)
        assert(schema.properties.parts.items.properties.kind.enum[2]=="descriptor")
        calls[1].cb.success(response(format,mixed));eq(a.engine:status(id).state,"completed")
        local msg=a.state.chats[id].messages[2];assert(msg.text:find("After",1,true));assert(msg.visuals and msg.visuals.nodes==5)
        local descriptor=msg.visuals.segments[2].descriptor;eq(descriptor.nodes[1].kind,"text");eq(descriptor.nodes[2].kind,"fallback");eq(descriptor.nodes[3].kind,"text")
        assert(find(a.view.root,"Node_good2"));cleanup(a,m)
    end)
end
check("strict native capability opt-in, unsupported model and ordinary user prose fall back",function()
    assert(not Adapter.create("openai-chat",{models={{id="x",maxTokens=512,structuredOutput=Structured.VERSION}},defaultModel="x",send=function()end,authorize=function()return true end}))
    local cfg,calls=adapter("openai-chat",true);local a,m=boot(cfg);assert(a:setModel("plain-model"));assert(a:updateDraft("Make a chart"));assert(a:submit())
    eq(calls[1].wire.body.response_format,nil);calls[1].cb.success(response("openai-chat","Plain supported response"));assert(a:setModel("fixture-model"))
    assert(a:updateDraft("Hello"));assert(a:submit());eq(calls[2].wire.body.response_format,nil);calls[2].cb.success(response("openai-chat","Hello fixture"));cleanup(a,m)
end)
check("structured schema reserve respects context bound, plain fallback for insufficient budget",function()
    local s=State.new();local _,id=s:newChat();local c=s.chats[id]
    local model={maxMessages=200,contextBytes=49152,structuredOutput=Structured.VERSION}
    local ctx=assert(Context.build(c,"make a chart",model,false,s.settings));eq(ctx.structuredOutput,Structured.VERSION);assert(ctx.estimatedBytes<=model.contextBytes)
    local tight=assert(Context.build(c,"chart",{maxMessages=1,contextBytes=1024,structuredOutput=Structured.VERSION},false,s.settings));eq(tight.structuredOutput,nil)
    print("METRIC | structured routed instructions="..#ctx.instruction.." bytes; context estimate with schema reserve="..ctx.estimatedBytes)
end)
check("outer JSON mismatch, duplicate keys, invalid type, extra fields and output limits",function()
    for _,v in ipairs({"broken",'{"version":"arcsen-v1","version":"arcsen-v1","parts":[]}', '{"version":"wrong","parts":[]}', '{"version":"arcsen-v1","parts":{}}', '{"version":"arcsen-v1","parts":[{"kind":"script","content":"data"}]}', '{"version":"arcsen-v1","parts":[{"kind":"text","content":"ok","code":"x"}]}'}) do
        local txt,why=Structured.extract(v,32768);assert(not txt);assert(why=="STRUCTURED_JSON" or why=="STRUCTURED_MISMATCH")
    end
    assert(not Structured.extract(mixed,10));assert(not Structured.extract(envelope({{kind="text",content=D.fence(D.controls)}}),32768))
    local many={};for i=1,5 do table.insert(many,{kind="descriptor",content=D.cheap}) end
    assert(not Structured.extract(envelope(many),32768))
end)
check("invalid inner descriptor preserves surrounding prose and valid siblings without repair request",function()
    local raw=envelope({{kind="text",content="Before"},{kind="descriptor",content="not JSON"},{kind="descriptor",content=D.cheap},{kind="text",content="After"}})
    local txt=assert(Structured.extract(raw,32768));assert(txt:find("invalid descriptor JSON",1,true) and txt:find("After",1,true));local visuals=assert(Visual.parse(txt));eq(visuals.nodes,1)
    local p=Visual.parse("Before\n```arcsen-ui\n{broken\n"..D.fence(D.cheap).."\nAfter")
    eq(p.segments[2].code,"UNCLOSED_DESCRIPTOR");eq(p.segments[3].kind,"descriptor");eq(p.nodes,1)
    local v=Visual.parse(D.fence(D.cheap).."\n"..D.fence(D.controls));Visual.limit(v,#D.cheap,1);eq(v.nodes,1);eq(v.segments[1].kind,"descriptor");eq(v.segments[2].kind,"fallback")
end)
check("refusal, incomplete response, malformed JSON and cancellation diagnostics never leak provider payload",function()
    local cfg,calls=adapter("openai-chat",true);local a,m=boot(cfg);assert(a:updateDraft("Make a chart"));local id=a.state.activeId;assert(a:submit())
    calls[1].cb.success({choices={{finish_reason="stop",message={role="assistant",refusal="synthetic private refusal"}}}})
    eq(a.engine:status(id).code,"REFUSAL");assert(not a.view.notice.Text:find("synthetic private"))
    assert(a:retry(id));calls[2].cb.success({choices={{finish_reason="length",message={role="assistant",content=mixed}}}});eq(a.engine:status(id).code,"INCOMPLETE_RESPONSE")
    assert(a:retry(id));calls[3].cb.success(response("openai-chat","{bad"));eq(a.engine:status(id).code,"STRUCTURED_JSON")
    assert(a:retry(id));assert(a:cancelRequest(id));calls[4].cb.success(response("openai-chat",mixed));eq(#a.state.chats[id].messages,1)
    cleanup(a,m)
end)
check("Gemini blocked/partial final response is rejected and malformed schema diagnostic is fixed",function()
    local cfg,calls=adapter("gemini-generate",true);local a,m=boot(cfg);assert(a:updateDraft("chart"));local id=a.state.activeId;assert(a:submit())
    calls[1].cb.success({promptFeedback={blockReason="SAFETY"}});eq(a.engine:status(id).code,"DENIED")
    assert(a:retry(id));calls[2].cb.success({candidates={{finishReason="MAX_TOKENS",content={role="model",parts={{text=mixed}}}}}});eq(a.engine:status(id).code,"INCOMPLETE_RESPONSE")
    assert(a:retry(id));calls[3].cb.success(response("gemini-generate",'{"version":"wrong","parts":[]}'));eq(a.engine:status(id).code,"STRUCTURED_MISMATCH");cleanup(a,m)
end)
check("grounding exact multipart UTF-8 spans only; rejected URLs and wrong offsets not cited",function()
    local thai="ไทย"
    local b={candidates={{content={parts={{text=thai},{text=" sample"}}},groundingMetadata={groundingChunks={{web={uri="https://example.com/valid",title="Benign"}},{web={uri="https://example.com/auth",title="Rejected"}}},
        groundingSupports={{segment={partIndex=0,startIndex=0,endIndex=#thai,text=thai},groundingChunkIndices={0,1}},{segment={partIndex=1,startIndex=1,endIndex=7,text="wrong!"},groundingChunkIndices={0}}}}}}}
    local g=Ground.gemini(b,thai.." sample");eq(#g.supports,1)
    local t=assert(Ground.render(g,4096,true));assert(t:find(thai.." [1] sample",1,true));assert(not t:find("/auth",1,true));assert(not t:find("[2]",1,true))
    local fenced=D.fence(D.cheap);assert(Ground.render({text=fenced,sources=g.sources,supports=g.supports},4096,true):find(fenced,1,true))
end)
check("mixed RTL text and inline tokens preserve native logical order, not reversed strings",function()
    local txt="ภาษาไทย English שלום مرحبا [[icon:heart]]"
    assert(Inline.hasRTL(txt));local lines,why=Inline.flow(txt,nil,Icons.new(),300,function(x,s)return #x*s/4 end,16);eq(lines,nil);eq(why,"NATIVE_BIDI")
    assert(not Inline.hasRTL("ภาษาไทย English [[icon:heart]]"))
    local a,m=boot(nil);assert(a:newChat());assert(a:appendLocalMessage(a.state.activeId,"assistant",txt))
    local body=a.view.messageRows[1].body;eq(body.Text,txt);eq(body.TextDirection,m.env.Enum.TextDirection.Auto);eq(body.Size.X.Scale,.9);cleanup(a,m)
end)
check("BF-01 preview bounded, UTF-8, credential revalidation, no stale cross-chat preview",function()
    local fx=Fixture.new();local a,m=boot(fx.config);assert(a:updateDraft("Attachment review"))
    local id=a.state.activeId;local ok,file=a:addSelectedAttachment({name="notes.txt",content=string.rep("ภาษาไทย ",100),mime="text/plain"});assert(ok)
    local value=assert(a.attachments:preview(id,file));assert(#value<=515 and utf8.len(value)~=nil)
    assert(not a:addSelectedAttachment({name="bad.txt",mime="text/plain",content="password: synthetic-only"}))
    fire(a.view.attachmentRows,"Preview_"..file);assert(find(a.view.attachmentRows,"AttachmentPreview_"..file).Visible)
    assert(a:newChat());assert(not a.attachments:preview(a.state.activeId,file));assert(not find(a.view.attachmentRows,"AttachmentPreview_"..file));cleanup(a,m)
end)
check("BF-02 same-page response does not reset scroll; newer user scroll wins; reopening keeps chat",function()
    local fx=Fixture.new();local a,m=boot(fx.config);assert(a:updateDraft("First question"));local id=a.state.activeId;assert(a:submit());m:drain()
    local v=a.view;v.current.AbsoluteCanvasSize=m.env.Vector2.new(400,2000);v.current.CanvasPosition=m.env.Vector2.new(0,45)
    fx:success(1,"Fixture response");eq(v.current.CanvasPosition.Y,45);m:drain();eq(v.current.CanvasPosition.Y,45)
    v:renderMessages();v.current.CanvasPosition=m.env.Vector2.new(0,90);m:drain();eq(v.current.CanvasPosition.Y,90)
    assert(a:close());assert(a:open());m:drain();eq(a.state.activeId,id);eq(v.welcome.Visible,false);eq(v.current.CanvasPosition.Y,90);cleanup(a,m)
end)
check("visual contract original measured borders, title, context More, equal input controls, landscape/portrait",function()
    local a,m=boot(nil);local v=a.view
    eq(v.root.BorderSizePixel,5);eq(v.root.BackgroundTransparency,.2);eq(v.bar.Size.Y.Offset,50);eq(v.version.Size.Y.Offset,15);eq(v.root.Size.X.Scale,.8)
    assert(v.topic.RichText and v.topic.Text:find("stroke",1,true));assert(a:newChat());local r=v.historyRows[a.state.activeId];eq(r.more.Size.X.Offset,30);eq(r.rename.Visible,false);r.more.Activated:Fire();eq(r.rename.Visible,true);r.more.Activated:Fire();eq(r.rename.Visible,false)
    m:resize(360,800);m.scaleValue=.8;m.env.keyboardChanged:Fire();assert(v.narrow);eq(v.send.Size.X.Offset,v.more.Size.X.Offset)
    local text=string.rep("ไทย multiline\n",650);assert(a:updateDraft(text));v.more.Activated:Fire();assert(v.preview.Text==text);eq(a.state:active().draft,text);cleanup(a,m)
end)
check("seed snapshot mount signature preserves validated persistence and rejects ambiguous restore",function()
    local s=State.new();local _,id=s:newChat();assert(s:append(id,"user","Seed synthetic",false));local bundle=assert(Persist.serialize(s))
    local options=assert(A.mountOptions(bundle,{settings={AINickname="Ignored seed settings"}}));eq(options.seedSnapshot,bundle);assert(not A.mountOptions(bundle,{restoreOnMount=true}))
    local m=Mock.new();local a=assert(A._new(m.env,m.parent,options));assert(a:open());eq(a.state.chats[id].messages[1].text,"Seed synthetic");cleanup(a,m)
    local result=A._new(Mock.new().env,Mock.new().parent,{seedSnapshot={version=999}});eq(result,nil)
end)
check("authorization changed during plain request cancels late response and prevents cross-account transfer",function()
    local fx=Fixture.new();local account="synthetic-A";local a,m=boot(fx.config,{memoryAccount=function()return account end})
    assert(a:updateDraft("Test request"));local id=a.state.activeId;assert(a:submit());account="synthetic-B";fx:success(1,"Late response");eq(a.engine:status(id).state,"cancelled");eq(#a.state.chats[id].messages,1)
    assert(not a:retry(id));cleanup(a,m)
end)
check("integrated native acceptance fixture: chart, math, controls, lazy 3D, education and project lifecycle",function()
    local m=Mock.new();local facade={mount=function(host,seed,opts)return A._new(m.env,host,assert(A.mountOptions(seed,opts))) end}
    local a=assert(H.mountFixture(facade,m.parent,m.env.after));local id=a.state.activeId;assert(a:updateDraft("fixture visual"));assert(a:submit());m:advance(2)
    assert(a.state.chats[id].messages[2].fixture);assert(find(a.view.current,"Node_amount") or find(a.view.current,"DeclarativeUI"));assert(find(a.view.current,"InlineIcon_heart"))
    local scene=assert(find(a.view.current,"Node_scene"));fire(scene,"LazyToggle");assert(find(scene,"Viewport"));sample(a,m)
    assert(a:updateDraft("fixture charts"));assert(a:submit());m:advance(2);assert(find(a.view.current,"Node_bar"));assert(find(a.view.current,"Node_eq"))
    assert(a:newChat());assert(a:updateDraft("fixture education"));assert(a:submit());m:advance(2)
    local sim=assert(find(a.view.current,"Node_p"));fire(sim,"LazyToggle");fire(sim,"SimPlay");eq(a.view.renderer.educationActive,1);sample(a,m)
    eq(#a.state.projects.order,1);assert(a:close());eq(a.view.renderer.educationActive,0);assert(a:open());eq(a.view.renderer.educationActive,0);cleanup(a,m)
end)
check("integrated concurrent ChatID requests, memory review, attachment and retry ownership",function()
    local fx=Fixture.new({maxConcurrent=4});local a,m=boot(fx.config,{settings={MascotEnabled=true,PetEnabled=true}})
    local source,_,_,_,one=Seed.seed(a.state);assert(a:selectChat(one));assert(a:updateDraft("ordinary request"));assert(a:addSelectedAttachment({name="safe.txt",mime="text/plain",content="synthetic notes"}));assert(a:submit())
    assert(a:newChat());local two=a.state.activeId;assert(a:setMemoryPrivacy(two,false,true));assert(a:updateDraft("Recall our solar garden"));assert(not a:submit())
    for _=1,100 do m:advance(.02) end
    local r=assert(a.engine.memory:review(two));assert(a.engine.memory:decide(two,r.id,true));assert(a:submit());eq(a.engine.active,2);sample(a,m)
    assert(a:selectChat(one));fx:success(1,H.reply("fixture visual"));assert(a.state.chats[one].messages[2].fixture)
    assert(a:setMemoryPrivacy(source,false,false));eq(a.engine:status(two).state,"cancelled");fx:success(2,"Late historical response");eq(#a.state.chats[two].messages,1)
    assert(a:retry(two));eq(#fx.calls,3);for _,msg in ipairs(fx.calls[3].payload.messages) do assert(not msg.content:find("Historical reference data",1,true)) end
    fx:success(3,"Synthetic retry");eq(#a.state.chats[two].messages,2);assert(a:selectChat(two));assert(a:close());assert(a:open());cleanup(a,m)
end)
check("combined permissions, media, owned Explorer, saved projects and transient persistence",function()
    local fx=Fixture.new();local callbacks,net;local disposed=0
    local a,m=boot(fx.config,{settings={AllowMedia=true,OpenExplorer=true,AllowCam=true,PetEnabled=true},
        publicTransport={kind="fixture",authorized=true,publicBoundary=true,validateDestination=function()return true end,start=function(_,cb)net=cb;return function()end end},
        approvedMedia={{id="123",type="Audio",name="Fixture audio",available=true,permission=true}},
        mediaAdapter={kind="fixture",authorized=true,open=function(_,cb)callbacks=cb;return {control=function()return true end,dispose=function()disposed+=1 end}end}})
    assert(a:newChat());local id=a.state.activeId;assert(not a.sandbox:effective("URL"))
    assert(a:setSetting("URLConnection",true));local url="https://example.com/data";local review=assert(a.connectivity:review(id,url,"json"));local allow=assert(a.sandbox:decide(review.id,"once"));local publicResult
    assert(a.connectivity:start(id,url,"json",allow,function(status)publicResult=status end))
    assert(not a.connectivity:review(id,"https://127.0.0.1/data","json"))
    local player=Media.new(a.sandbox,m.env,a.mediaAssets,a.options.mediaAdapter)
    local req=assert(player:review(id,"Audio","123"));local grant=assert(a.sandbox:decide(req.id,"once"));assert(player:load(id,"Audio","123",grant));callbacks.ready(20);assert(player:control("play"))
    assert(a:updateDraft("fixture education"));assert(a:submit());fx:success(1,H.reply("fixture education"));fire(assert(find(a.view.current,"Node_p")),"LazyToggle");fire(assert(find(a.view.current,"Node_p")),"SimPlay")
    local ex=Explorer.new(a.view.renderer,a.view.root);assert(ex:owned()>0);local rows=ex:rows("",0,10);assert(#rows>0 and #rows<=10)
    for _,row in ipairs(rows) do local info=ex:inspect(row.id);if info then eq(info.properties.Text,nil) end end
    callbacks.samples({kind="frequency",values=table.create(64,.3)});eq(player.peakSamples,64)
    net.success({status=200,finalUrl=url,body="[1,2,3]",mime="application/json"});eq(publicResult,"COMPLETED")
    local projectId=assert(a.state.projects:save({version=1,type="ui",title="Safe",descriptor=D.controls}));assert(a.state.projects:open(projectId));assert(not a.state.projects:save({version=1,type="ui",title="Bad",descriptor='{"version":1,"state":{"apiKey":"synthetic"},"nodes":[]}'}))
    assert(not Guard.clean({secret="synthetic"}));local snapshot=assert(a:exportState());local restored=assert(Persist.restore(snapshot));eq(#restored.projects.order,1);eq(snapshot.active,nil)
    local animation=a.view.characters.pet.image;local pack=assert(Pack.edit(Pack.DEFAULT,"Pet","Idle","restore",1))
    assert(a:setSetting("CustomAnimationPack",pack));assert(not a:setSetting("CustomAnimationPack",'{"version":1,"script":"unsafe"}'))
    local before=m:createdCount();m:advance(.3);local delta=m:createdCount()-before;eq(a.view.characters.pet.image,animation)
    local r=a.view.renderer
    print("METRIC | integrated connection peak="..a.connectivity.peakActive.."; cache="..a.connectivity.peakCache.."; media sessions peak="..player.peakJobs.."; samples="..player.peakSamples.."; Explorer rows="..#rows.."; educational owned peak="..r.educationPeakOwned.."; interval allocations="..delta)
    sample(a,m);assert(a:setSetting("AllowMedia",false));eq(disposed,1);assert(a:close());eq(a.view.renderer.educationActive,0);player:close();cleanup(a,m)
end)
check("repeated navigation and mount teardown with materialized history and project pages",function()
    local a,m=boot(nil,{settings={MascotEnabled=true,PetEnabled=true}})
    local ids={}
    for i=1,22 do assert(a:newChat());ids[i]=a.state.activeId;assert(a:updateDraft("Local draft "..i));assert(a:commitDraft())
        assert(a.state.projects:save({version=1,type="ui",title="Project "..i,descriptor=D.cheap})) end
    local rows=0;for _ in pairs(a.view.historyRows)do rows+=1 end;eq(rows,10)
    local projects,total=a.state.projects:list("","Recent","All",0);eq(#projects,10);eq(total,22)
    for i=1,12 do assert(a:selectChat(ids[(i%22)+1]));assert(a:setSetting("Theme",i%2==0 and "Dark" or "Light"));assert(a:close());assert(a:open());m:drain();sample(a,m);assert(not a.view.welcome.Visible) end
    print("METRIC | repeated navigation=12 cycles; history rows="..rows.."; project rows="..#projects)
    cleanup(a,m)
end)
check("display-only fallback never exposes descriptor internals and explicit source remains copyable",function()
    local copied;local a,m=boot(nil,{clipboard={write=function(t)copied=t;return true end}})
    assert(a:newChat());local id=a.state.activeId;local raw="Prose before\n"..D.fence(D.recovery).."\nProse after"
    assert(a:appendLocalMessage(id,"assistant",raw));assert(a:setSetting("ChatTextLimit",50))
    local body=a.view.messageRows[1].body;assert(body.Text:find("Prose before",1,true));assert(not body.Text:find("nodes",1,true));assert(not body.Text:find("script",1,true))
    fire(a.view.current,"CopyOriginal");eq(copied,raw);fire(a.view.current,"DisplayFull");assert(find(a.view.current,"Node_good2"));cleanup(a,m)
end)
check("explicit model reasoning combination falls back to plain path; unsupported schema field not sent",function()
    local cfg,calls={},{}
    cfg=assert(Adapter.create("openai-chat",{id="synthetic-combination",defaultModel="fixture-model",structuredBoundary=true,
        models={{id="fixture-model",maxTokens=1024,reasoning={High="high"},structuredOutput=Structured.VERSION}},authorize=function()return true end,
        send=function(v,cb)table.insert(calls,{wire=v,cb=cb});return function()end end}))
    local a,m=boot(cfg);assert(a:updateDraft("Make a chart"));assert(a:setReasoning("High"));assert(a:submit())
    eq(calls[1].wire.body.reasoning_effort,"high");eq(calls[1].wire.body.response_format,nil)
    calls[1].cb.success(response("openai-chat","Fixture plain fallback"));cleanup(a,m)
end)
print("METRIC | M9 native double peak="..peakNative.."; renderer peak="..peakRenderer.."/1800; sampled owned="..peakOwned.."; timer peak="..peakJobs)
print("M9 RESULT: "..pass.." PASS / "..fail.." FAIL")
assert(fail==0)
