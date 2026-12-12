-- Post-M9 targeted regressions; all fixtures are synthetic. Native API double only.
local Arcsen=require("../src/Core/Arcsen")
local Registry=require("../src/Animation/AnimationRegistry")
local Mock=require("./MockNative")
local Fixture=require("../src/QA/FixtureProvider")
local Seed=require("./MemoryFixtures")
local Acceptance=require("../src/QA/NativeAcceptance")
local pass,fail=0,0
local function check(name,fn)
    local ok,e=pcall(fn)
    if ok then pass+=1;print("PASS | "..name) else fail+=1;print("FAIL | "..name.." | "..tostring(e)) end
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function find(root,name)
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
local function fire(root,name)
    local b=assert(find(root,name),name);b.Activated:Fire();return b
end
local function boot(options,rng)
    local m=Mock.new();m.env.random=rng or m.env.random
    m.env.inputEnded=m.globalInputEnded
    local fx=Fixture.new();options=options or {};options.provider=options.provider or fx.config
    local a=assert(Arcsen._new(m.env,m.parent,options));assert(a:open());return a,m,fx
end
local function done(a,m)
    a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:tweenCount(),0);eq(m:instanceCount(),1);eq(a.view.renderer.live,0)
end
local function pump(m) for _=1,150 do m:advance(.02) end end
local function memory(a,m)
    local source,_,_,excluded,id=Seed.seed(a.state)
    Seed.chat(a.state,"Solar garden reserve",{{"user","The solar garden reserve uses an isolated green indicator."}},true)
    assert(a:selectChat(id));assert(a:updateDraft("Recall our solar garden"))
    a.view.box:CaptureFocus();assert(not a:submit());assert(not a.view.box:IsFocused())
    pump(m);return source,excluded,id,assert(a.engine.memory:review(id))
end
local function ref(char,action,index)
    return "rbxassetid://"..Registry[char][action].frames[index or 1]
end
local function action(c,char) return c[char=="Mascot" and "mascot" or "pet"].player.spec.frames[1] end
check("QA-001 exact NativeAcceptance fixture shows a real review viewport before approval",function()
    local m=Mock.new();m:resize(360,780)
    local facade={mount=function(_,seed,opts)return Arcsen._new(m.env,m.parent,assert(Arcsen.mountOptions(seed,opts))) end}
    local a=assert(Acceptance.mountFixture(facade,m.parent,m.env.after))
    local id=a.state.activeId;assert(a:updateDraft("Recall our solar garden"));assert(not a:submit());pump(m)
    local h=a.view.memoryReviewHost
    assert(h.Visible and h.Parent==a.view.chatFrame and not a.view.inputPanel.Visible)
    assert(h.ClassName=="ScrollingFrame" and h.Size.Y.Offset>=36 and h.ClipsDescendants)
    assert(h.CanvasSize.Y.Offset>0 and h.AutomaticCanvasSize==m.env.Enum.AutomaticSize.None)
    local r=assert(a.engine.memory:review(id));eq(r.status,"Awaiting Authorization")
    local excerpt=assert(find(h,"MemoryExcerpt1"))
    assert(excerpt.Text:find("Solar garden selected blue lights.",1,true))
    assert(find(h,"MemoryDestination").Text:find(id,1,true))
    assert(find(h,"MemoryApprove") and find(h,"MemoryOmit") and find(h,"MemoryCancel"))
    eq(a.state.chats[id].draft,"Recall our solar garden");eq(#a.state.chats[id].messages,0)
    done(a,m)
end)
check("QA-001 mobile viewport uses nonzero explicit rows, measurable wrapping and scrollable approval",function()
    local a,m=boot();m:resize(360,620)
    local _,_,id,r=memory(a,m);local v=a.view;local h=v.memoryReviewHost
    assert(h.Visible and h.AbsoluteSize.Y>0 and #r.rows>=2)
    local y=0
    for _,row in ipairs(v.memoryReviewRows) do
        local o=row.node;assert(o.Visible and o.Position.Y.Offset>=y and o.Size.Y.Offset>=row.minimum)
        eq(o.ZIndex,5);eq(o.AutomaticSize,m.env.Enum.AutomaticSize.None)
        eq(o.TextColor3,v.colors.panelText)
        y=o.Position.Y.Offset+o.Size.Y.Offset
    end
    assert(h.CanvasSize.Y.Offset>=y and h.CanvasSize.Y.Offset>h.AbsoluteSize.Y)
    local old=assert(find(h,"MemoryApprove")).Position.Y.Offset
    m:resize(430,780);assert(h.Visible);assert(find(h,"MemoryApprove").Position.Y.Offset<=old)
    h.CanvasPosition=m.env.Vector2.new(0,100000);v:applyComposer()
    assert(h.CanvasPosition.Y<=math.max(0,h.CanvasSize.Y.Offset-h.AbsoluteWindowSize.Y))
    assert(a.state.chats[id].draft=="Recall our solar garden")
    done(a,m)
end)
check("QA-001 degraded native text metrics still leave multi-line evidence readable",function()
    local a,m=boot();m:resize(360,620);local _,_,id=memory(a,m)
    local h=a.view.memoryReviewHost;local e=assert(find(h,"MemoryExcerpt1"))
    m.env.measure=function(_,size)return size end
    a.view:applyComposer()
    assert(h.Visible and e.Size.Y.Offset>e.TextSize*3)
    assert(h.CanvasSize.Y.Offset>h.Size.Y.Offset and find(h,"MemoryApprove"))
    eq(a.state.chats[id].draft,"Recall our solar garden");done(a,m)
end)
check("QA-001 async status to excerpt render, selected/omitted toggle and explicit approve",function()
    local a,m,f=boot();local _,_,id,r=memory(a,m);local h=a.view.memoryReviewHost
    eq(#f.calls,0);eq(r.status,"Awaiting Authorization")
    local original=a.state.chats[id].draft
    local e=assert(find(h,"MemoryExcerpt1"));assert(e.Text:find("[Selected]",1,true))
    local oldY=math.min(40,h.CanvasSize.Y.Offset-h.AbsoluteSize.Y);h.CanvasPosition=m.env.Vector2.new(0,math.max(0,oldY))
    e.Activated:Fire()
    local changed=assert(a.engine.memory:review(id));eq(changed.selected[1],false)
    assert(find(h,"MemoryExcerpt1").Text:find("[Omitted]",1,true))
    assert(h.Visible and h.CanvasPosition.Y>=0);eq(a.state.chats[id].draft,original)
    eq(#f.calls,0);fire(h,"MemoryApprove")
    eq(a.engine.memory:review(id).status,"Memory Ready");eq(#f.calls,0);assert(not h.Visible)
    eq(a.state.chats[id].draft,original);assert(a:submit());eq(#f.calls,1)
    local contains=false
    for _,msg in ipairs(f.calls[1].payload.messages) do if msg.content:find(r.rows[1].text,1,true) then contains=true end end
    eq(contains,false);f:success(1,"Fixture answer")
    local answer=a.state.chats[id].messages[2];assert(answer.fixture and #answer.memoryRefs>=1)
    for _,rr in ipairs(answer.memoryRefs) do assert(rr.chatId~=r.rows[1].chatId or rr.messageId~=r.rows[1].messageId) end
    done(a,m)
end)
check("QA-001 omit all never auto-submits; explicit send contains no reviewed historical evidence",function()
    local a,m,f=boot();local _,_,id,r=memory(a,m)
    fire(a.view.memoryReviewHost,"MemoryOmit");eq(#f.calls,0)
    eq(a.engine.memory:review(id).status,"Memory Omitted");eq(a.state.chats[id].draft,"Recall our solar garden")
    assert(not a.view.memoryReviewHost.Visible and a:submit());eq(#f.calls,1)
    for _,row in ipairs(r.rows) do for _,msg in ipairs(f.calls[1].payload.messages) do assert(not msg.content:find(row.text,1,true)) end end
    f:success(1,"Fixture no memory");eq(#(a.state.chats[id].messages[2].memoryRefs or {}),0);done(a,m)
end)
check("QA-001 stale control, chat switch, privacy revocation and draft edit cannot authorize",function()
    local a,m,f=boot();local source,_,id,r=memory(a,m);local h=a.view.memoryReviewHost
    local old=assert(find(h,"MemoryApprove"));assert(a:selectChat(source));assert(not h.Visible)
    old.Activated:Fire();eq(a.engine.memory:review(id).status,"Awaiting Authorization");eq(#f.calls,0)
    assert(a:selectChat(id));assert(not a:submit());assert(h.Visible)
    local stale=assert(find(h,"MemoryApprove"));assert(a:setMemoryPrivacy(source,false,false))
    stale.Activated:Fire();assert(not a.engine.memory:review(id));eq(#f.calls,0);assert(not h.Visible)
    assert(a:updateDraft("New text"));eq(a.state.chats[id].draft,"New text")
    assert(not a.engine.memory:decide(id,r.id,true));done(a,m)
end)
check("QA-001 cancel keeps draft; close and hide remove review controls and jobs",function()
    local a,m,f=boot();local _,_,id=memory(a,m);local v=a.view;local h=v.memoryReviewHost
    fire(h,"MemoryCancel");eq(a.state.chats[id].draft,"Recall our solar garden");assert(not h.Visible and not a.engine.memory:review(id));eq(#f.calls,0)
    assert(not a:submit());pump(m);assert(h.Visible)
    assert(a:close());assert(not h.Visible and #h:GetChildren()==0);eq(next(a.engine.memory.jobs),nil);eq(next(a.engine.memory.reviews),nil)
    assert(a:open());assert(not h.Visible);eq(a.state.chats[id].draft,"Recall our solar garden");done(a,m)
end)
check("QA-001 keyboard recovery and resize cannot turn panel into zero-height nested frame",function()
    local a,m=boot();m:resize(360,620);local _,_,id=memory(a,m);local h=a.view.memoryReviewHost
    m.keyboard=100;m.env.keyboardChanged:Fire();assert(not h.Visible or h.Size.Y.Offset>=36)
    m.keyboard=nil;m.env.keyboardChanged:Fire();assert(h.Visible and h.Size.Y.Offset>=36)
    assert(find(h,"MemoryApprove"));eq(a.state.chats[id].draft,"Recall our solar garden");done(a,m)
end)
check("QA-002 probability boundary, 12-second threshold, 3-second misses, no resize re-roll",function()
    local rolls={.1,.5,.0999};local i=0
    local a,m=boot({settings={MascotEnabled=true}},function()i+=1;return rolls[i] or .99 end)
    local c=a.view.characters;local s=c.mascot;eq(action(c,"Mascot"),ref("Mascot","Idle"))
    m:advance(11.99);eq(i,0);m:advance(.02);eq(i,1);eq(action(c,"Mascot"),ref("Mascot","Idle"))
    for _=1,20 do c:sync() end;eq(i,1)
    m:advance(2.99);eq(i,1);m:advance(.02);eq(i,2);m:advance(3.01);eq(i,3)
    eq(action(c,"Mascot"),ref("Mascot","Alt Idle"));eq(s.player.spec.loop,false);eq(s.player.spec.fps,3)
    done(a,m)
end)
check("QA-002 100 deterministic eligible rolls produce exactly ten Alt Idle and ninety normal checks",function()
    local trials,alt=0,0
    local a,m=boot({settings={MascotEnabled=true}},function()trials+=1;return (trials%10)==0 and .05 or .8 end)
    local c=a.view.characters;m:advance(12.001)
    for n=1,100 do
        eq(trials,n)
        if action(c,"Mascot")==ref("Mascot","Alt Idle") then
            alt+=1;m:advance(1.001);eq(action(c,"Mascot"),ref("Mascot","Idle"))
            m:advance(5.999);eq(trials,n)
            if n<100 then m:advance(.002) end
        elseif n<100 then m:advance(3.001) end
    end
    eq(alt,10);eq(trials-alt,90);done(a,m)
end)
check("QA-002 Mascot one-shot ordered frames at 3 FPS, cooldown and same image instance",function()
    local rolls=0;local a,m=boot({settings={MascotEnabled=true}},function()rolls+=1;return .01 end)
    local c=a.view.characters;local s=c.mascot;local image=s.image;local created=m:createdCount()
    m:advance(12.001);eq(image.Image,ref("Mascot","Alt Idle",1));eq(m:timerCount(),1)
    m:advance(.334);eq(image.Image,ref("Mascot","Alt Idle",2))
    m:advance(.334);eq(image.Image,ref("Mascot","Alt Idle",3))
    m:advance(.334);eq(action(c,"Mascot"),ref("Mascot","Idle"));eq(s.player.running,false)
    m:advance(5.99);eq(rolls,1);m:advance(.02);eq(rolls,2)
    eq(s.image,image);eq(m:createdCount(),created);eq(m:timerCount(),1);done(a,m)
end)
check("QA-002 Pet one-shot, offscreen interruption and no overlapping jobs",function()
    local rolls=0;local a,m=boot({settings={PetEnabled=true}},function()rolls+=1;return .05 end)
    assert(a:newChat());assert(a:appendLocalMessage(a.state.activeId,"assistant","Local fixture"))
    local c=a.view.characters;local p=c.pet;local image=p.image
    m:advance(12.01);eq(rolls,1);eq(action(c,"Pet"),ref("Pet","Alt Idle"));eq(p.player.spec.loop,false);eq(p.player.spec.fps,3)
    m:advance(1.01);eq(action(c,"Pet"),ref("Pet","Idle"));eq(p.player.running,false)
    m:advance(6.01);eq(rolls,2);assert(p.player.running)
    local old=p.frame.Position;p.frame.Position=m.env.UDim2.fromOffset(0,-5000);p.frame:GetPropertyChangedSignal("AbsolutePosition"):Fire()
    eq(p.player.running,false);eq(m:timerCount(),0);m:advance(4);eq(rolls,2)
    p.frame.Position=old;p.frame:GetPropertyChangedSignal("AbsolutePosition"):Fire()
    eq(action(c,"Pet"),ref("Pet","Idle"));m:advance(2.01);eq(rolls,3)
    eq(p.image,image);assert(m:timerCount()<=1);done(a,m)
end)
check("QA-002 priority click interrupts Alt Idle, disable and hide cancel pending work",function()
    local a,m=boot({settings={MascotEnabled=true}},function()return .01 end)
    local c=a.view.characters;local s=c.mascot;m:advance(12.1);eq(action(c,"Mascot"),ref("Mascot","Alt Idle"))
    assert(c:click());eq(action(c,"Mascot"),ref("Mascot","When Click"));assert(not c.idle.Mascot.active)
    assert(a:setSetting("MascotAnimation",false));eq(action(c,"Mascot"),ref("Mascot","Idle"));eq(m:timerCount(),0)
    assert(a:setSetting("MascotAnimation",true));assert(a:close());eq(m:timerCount(),0)
    m:advance(30);eq(m:timerCount(),0);done(a,m)
end)
check("QA-002 generating state interrupts Pet Alt Idle, cancellation returns bounded idle",function()
    local a,m=boot({settings={PetEnabled=true}},function()return .01 end)
    assert(a:newChat());assert(a:appendLocalMessage(a.state.activeId,"assistant","Local fixture"));m:advance(12.1)
    local c=a.view.characters;eq(action(c,"Pet"),ref("Pet","Alt Idle"))
    assert(a:updateDraft("hello"));assert(a:submit());eq(action(c,"Pet"),ref("Pet","Working"));assert(not c.idle.Pet.active)
    assert(a:cancelRequest());assert(action(c,"Pet")~=ref("Pet","Alt Idle"));done(a,m)
end)
check("QA-003 absent adapter disables draft Copy/Paste and leaves original draft intact",function()
    local a,m=boot();assert(a:updateDraft("ภาษาไทย fixture"))
    local v=a.view;for _,key in ipairs({"Copy","Paste"}) do local b=assert(find(v.inputPanel,key));eq(b.Active,false);assert(b.Text:find("clipboard unavailable",1,true));b.Activated:Fire() end
    assert(not a:copyDraft());assert(not a:pasteDraft());eq(a.state:active().draft,"ภาษาไทย fixture");done(a,m)
end)
check("QA-003 partial read/write capabilities are independent and authorized copy still works",function()
    local copied;local a,m=boot({clipboard={write=function(t)copied=t;return true end}})
    assert(a:updateDraft("response source"));local v=a.view
    assert(find(v.inputPanel,"Copy").Active~=false);eq(find(v.inputPanel,"Paste").Active,false)
    assert(a:copyDraft());eq(copied,"response source");done(a,m)
    a,m=boot({clipboard={read=function()return "pasted" end}})
    eq(find(a.view.inputPanel,"Copy").Active,false);assert(find(a.view.inputPanel,"Paste").Active~=false)
    assert(a:pasteDraft());eq(a.state:active().draft,"pasted");done(a,m)
end)
check("QA-003 limited response still retains exact source and reports unavailable original-copy action",function()
    local a,m=boot();assert(a:newChat());local id=a.state.activeId
    local original=string.rep("fixture source ",100);assert(a:appendLocalMessage(id,"assistant",original))
    assert(a:setSetting("ChatTextLimit",500));local b=assert(find(a.view.root,"CopyOriginal"));eq(b.Active,false)
    assert(b.Text:find("clipboard unavailable",1,true));assert(not a:copyMessage(id,1))
    eq(a.state.chats[id].messages[1].text,original);fire(a.view.root,"DisplayFull");eq(a.state.chats[id].messages[1].text,original);done(a,m)
end)
check("QA-003 all remaining tool clipboard actions visibly disable without adapter; JSON export remains",function()
    local a,m=boot({settings={OpenExplorer=true}});local v=a.view;v:toggleSettings()
    v.settingFields.ExplorerPanel.Activated:Fire()
    local copy=assert(find(v.toolPanel.root,"ExplorerCopy"));eq(copy.Active,false)
    assert(copy.Text:find("clipboard unavailable",1,true))
    v.settingFields.ProjectPanel.Activated:Fire()
    copy=assert(find(v.toolPanel.root,"CopyProjectJSON"));eq(copy.Active,false)
    assert(find(v.toolPanel.root,"ExportProject").Active~=false)
    local function group(id)
        local entry=v.settingsMounted[id];if not v.state.settingsExpanded[id] then entry.header.Activated:Fire() end
    end
    group("Personalization");group("MascotPet");group("AnimationPackManagement")
    v.settingFields.OpenAnimationPacks.Activated:Fire()
    copy=assert(find(v.characterPanel.root,"PackCopy"));eq(copy.Active,false)
    fire(v.characterPanel.root,"PackExport");eq(find(v.characterPanel.root,"PackJSON").Text,a.state.settings.CustomAnimationPack)
    done(a,m)
end)
print("STABILIZATION RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
