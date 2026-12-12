local R=require("../src/Animation/AnimationRegistry")
local Pack=require("../src/Animation/AnimationPack")
local Player=require("../src/Animation/AnimationPlayer")
local Art=require("../src/Animation/CharacterArt")
local Audio=require("../src/Animation/BoopAudio")
local Preferences=require("../src/Personalization/Preferences")
local State=require("../src/Core/State")
local Persist=require("../src/Core/Persistence")
local Json=require("../src/Core/Json")
local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Fixture=require("../src/QA/FixtureProvider")
local UI=require("../src/Personalization/CharacterSettings")
local pass,fail=0,0
local peakInstances,peakJobs,totalFrameAlloc=0,0,0
local function check(name,fn)
    local ok,err=pcall(fn)
    if ok then pass+=1; print("PASS | "..name) else fail+=1; print("FAIL | "..name.." | "..tostring(err)) end
end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function boot(options)
    local m=Mock.new(); m.env.inputEnded=m.globalInputEnded; m.env.random=function() return .05 end
    local a,e=Arcsen._new(m.env,m.parent,options or {}); assert(a,e); assert(a:open()); return a,m
end
local function metrics(m)
    peakInstances=math.max(peakInstances,m:peakCount()); peakJobs=math.max(peakJobs,m:peakTimerCount())
end
local function done(a,m)
    metrics(m); a:destroy(); m:drain(); eq(m:instanceCount(),1); eq(m:count(),0); eq(m:timerCount(),0); eq(m:tweenCount(),0); eq(a.view.renderer.live,0)
end
local function find(root,name)
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
local function fire(root,name)
    local button=assert(find(root,name),name); button.Activated:Fire(); return button
end
local function group(a,id)
    local m=a.view.settingsMounted[id]; assert(m,id)
    if not a.view.state.settingsExpanded[id] then m.header.Activated:Fire() end
end
local function settings(a)
    if not a.view.settingsOpen then a.view:toggleSettings() end
    group(a,"Personalization"); group(a,"MascotPet")
end
local function spec(char,action) return Art.resolve(char,action,Art.FURSUIT) end
local function last(a)
    local c=a.state:active()
    for i=#c.messages,1,-1 do if c.messages[i].role=="assistant" then return c.messages[i] end end
end
local function pointer(m,s,kind)
    local pos=s.frame.AbsolutePosition
    return {UserInputType=m.env.Enum.UserInputType[kind or "Touch"],Position={X=pos.X+10,Y=pos.Y+10},UserInputState=m.env.Enum.UserInputState.End}
end
local function asset(s) return s.image.Image end
local function ref(char,action,i) return "rbxassetid://"..R[char][action].frames[i or 1] end
check("registry counts, action order, fixed FPS and four exact repeat positions",function()
    local ids,n={},0
    for _,c in ipairs({"Mascot","Pet"}) do
        eq(#R.order[c],c=="Mascot" and 9 or 7)
        for _,a in ipairs(R.order[c]) do
            local d=R[c][a]; eq(d.fps,a=="Idle" and 0 or (a=="When Click" or a=="When Hold") and 10 or 3)
            for _,id in ipairs(d.frames) do assert(Pack.validId(id)); ids[id]=true; n+=1 end
        end
    end
    local unique=0; for _ in pairs(ids) do unique+=1 end
    eq(n,60); eq(unique,56)
    eq(R.Mascot["Alt Idle"].frames[3],R.Mascot.Idle.frames[1])
    eq(R.Mascot.Happy.frames[4],R.Mascot.Happy.frames[2])
    eq(R.Pet["Alt Idle"].frames[3],R.Pet.Idle.frames[1])
    eq(R.Pet.Working.frames[4],R.Pet.Working.frames[2])
    eq(R.Pet["When Click"],nil); eq(R.Mascot["When Double Click"],nil)
end)
check("all 16 action sequences resolve directly without remap or lookup",function()
    for _,c in ipairs({"Mascot","Pet"}) do
        for _,a in ipairs(R.order[c]) do
            local s=Art.resolve(c,a,Art.FURSUIT,nil,function() error("Built-in must not query asset status") end); eq(#s.frames,#R[c][a].frames)
            for i,id in ipairs(s.frames) do eq(id,ref(c,a,i)) end
            eq(s.tint,false); eq(s.fps,R[c][a].fps)
        end
    end
end)
check("static one-frame Idle never schedules a frame job",function()
    local m=Mock.new(); local index
    local p=Player.new(m.env,function(_,i) index=i end)
    p:set(spec("Mascot","Idle"),true,true); eq(index,1); eq(m:timerCount(),0)
    m:advance(60); eq(index,1); p:destroy()
end)
check("3 FPS loop selects elapsed-time frames under irregular scheduling",function()
    local m=Mock.new(); local p=Player.new(m.env,function() end)
    p:set(spec("Mascot","Working"),true,true); eq(p.index,1)
    m:advance(.34); eq(p.index,2); eq(m:timerCount(),1)
    m:advance(.48); eq(p.index,3); eq(m:timerCount(),1)
    m:advance(3.51); eq(p.index,1+math.floor(m.time*3)%3); eq(m:timerCount(),1)
    p:destroy(); eq(m:timerCount(),0)
end)
check("10 FPS one-shot completes in one second with no duplicate callbacks",function()
    local m=Mock.new(); local finish=0
    local p=Player.new(m.env,function() end,function() finish+=1 end)
    p:set(spec("Mascot","When Click"),true,true)
    m:advance(.1); eq(p.index,2); m:advance(.8); eq(p.index,10); eq(finish,0)
    m:advance(.1); eq(finish,1); eq(m:timerCount(),0); m:advance(5); eq(finish,1)
    p:destroy()
end)
check("pause/resume, reverse/forward inspection, restart and disabled animation",function()
    local m=Mock.new(); local p=Player.new(m.env,function() end)
    p:set(spec("Pet","Working"),true,true); m:advance(.34); p:pause(); eq(p.index,2)
    m:advance(8); eq(p.index,2); eq(m:timerCount(),0)
    p:step(-1); eq(p.index,1); p:step(-1); eq(p.index,4); p:step(1); eq(p.index,1)
    p:resume(); m:advance(.35); eq(p.index,2)
    p:restart(true); eq(p.index,1); p:set(spec("Pet","Working"),false,true); eq(m:timerCount(),0)
    p:destroy()
end)
check("repeated state/variant switches cancel stale jobs",function()
    local m=Mock.new(); local p=Player.new(m.env,function() end)
    for _=1,60 do p:set(spec("Mascot","When Click"),true,true); p:set(spec("Mascot","Working"),true,true); eq(m:timerCount(),1) end
    m:advance(1); eq(p.index,1); p:set(nil,false,false); eq(m:timerCount(),0); p:destroy()
end)
check("custom pack validated edit operations and independent character/action configuration",function()
    local s=Pack.DEFAULT
    local function edit(op,index,v) s=assert(Pack.edit(s,"Mascot","Working",op,index,v)) end
    edit("add",1,"123"); edit("add",2,"456"); edit("reuse",1); edit("move",3,-1)
    local p=assert(Pack.decode(s)); eq(table.concat(p.Mascot.Working.frames,","),"123,456,123")
    edit("replace",2,"789"); edit("remove",1); edit("fps",1,"11"); edit("loop",1,false)
    p=assert(Pack.decode(s)); eq(table.concat(p.Mascot.Working.frames,","),"789,123"); eq(p.Mascot.Working.fps,11); eq(p.Mascot.Working.loop,false); eq(#p.Pet.Working.frames,0)
    edit("restore",1); p=assert(Pack.decode(s)); eq(table.concat(p.Mascot.Working.frames,","),table.concat(R.Mascot.Working.frames,",")); eq(p.Mascot.Working.fps,3)
    eq(Pack.encode(p),s)
end)
check("pack rejects URL/code/numeric IDs, unknown fields/actions, malformed JSON and out-of-range FPS",function()
    local function mutate(fn)
        local p=Pack.empty(); fn(p); local raw=assert(Json.encode(p)); assert(not Pack.decode(raw))
    end
    for _,id in ipairs({"rbxassetid://123","https://example.test/a","loadstring(x)","0","-1","01",123,"123456789012345678901"}) do
        mutate(function(p) p.Mascot.Idle.frames=Json.array({id}) end)
    end
    mutate(function(p) p.version=2 end)
    mutate(function(p) p.Pet["When Click"]={frames=Json.array({}),fps=3,loop=true} end)
    mutate(function(p) p.Mascot.Idle.code="return 1" end)
    mutate(function(p) p.Mascot.Idle.fps=21 end)
    mutate(function(p) p.Mascot.Idle.fps=1.5 end)
    mutate(function(p) p.Pet.Idle.frames={} end)
    mutate(function(p) p.Pet.Idle.loop="true" end)
    mutate(function(p) p.Mascot.Idle=nil end)
    assert(not Pack.decode('{"version":1,"version":1}'))
    assert(not Pack.decode(string.rep(" ",Pack.MAX_BYTES+1)))
    assert(not Pack.decode(string.rep("[",30)..string.rep("]",30)))
end)
check("pack 32-frame resource limit; repeated references are intentionally retained",function()
    local raw=Pack.DEFAULT
    for _=1,32 do raw=assert(Pack.edit(raw,"Pet","Idle","add",1,"123")) end
    local p=assert(Pack.decode(raw)); eq(#p.Pet.Idle.frames,32)
    assert(not Pack.edit(raw,"Pet","Idle","add",1,"123")); eq(Pack.encode(p),raw)
end)
check("empty, one and multi-valid custom fallback; unavailable frames do not overwrite selection",function()
    local p=Pack.empty()
    local s=Art.resolve("Mascot","Idle","Custom",p); eq(s.tint,true); eq(s.fps,0)
    p.Mascot.Idle.frames=Json.array({"123"}); s=Art.resolve("Mascot","Idle","Custom",p); eq(s.frames[1],"rbxassetid://123"); eq(s.fps,0)
    p.Mascot.Idle.frames=Json.array({"123","456","123"}); p.Mascot.Idle.fps=7
    s=Art.resolve("Mascot","Idle","Custom",p); eq(s.fps,7); eq(#s.frames,3)
    s=Art.resolve("Mascot","Idle","Custom",p,function(id) return id=="456" end); eq(s.fps,0); eq(s.frames[1],"rbxassetid://456")
    s=Art.resolve("Mascot","Idle","Custom",p,function() return false end); eq(s.tint,true); eq(#p.Mascot.Idle.frames,3)
end)
check("independent defaults disabled, default Fursuit and animation enabled",function()
    local a,m=boot(); local s=a:getSettings()
    eq(s.MascotEnabled,false); eq(s.PetEnabled,false); eq(s.MascotAnimation,true); eq(s.PetAnimation,true)
    eq(s.MascotVariant,Art.FURSUIT); eq(s.PetVariant,Art.FURSUIT); eq(s.MascotSoundEnabled,false)
    eq(a.view.characters.mascot,nil); eq(a.view.characters.pet,nil); eq(m:timerCount(),0)
    assert(a:setSetting("MascotEnabled",true)); eq(a:getSettings().PetEnabled,false)
    assert(a:setSetting("PetVariant","Custom")); eq(a:getSettings().MascotVariant,Art.FURSUIT)
    done(a,m)
end)
check("Welcome 110×110 centered Fit, no text overlap, suppression on narrow/short/keyboard surface",function()
    local a,m=boot({settings={MascotEnabled=true}}); local v=a.view; local s=v.characters.mascot
    assert(s.visible); eq(s.frame.Parent,v.welcome); eq(s.frame.Size.X.Offset,110); eq(s.image.ScaleType,m.env.Enum.ScaleType.Fit)
    eq(asset(s),ref("Mascot","Idle")); eq(s.image.ImageColor3.R,255)
    assert(s.frame.AbsolutePosition.Y+s.frame.AbsoluteSize.Y<=v.greeting.AbsolutePosition.Y)
    assert(v.greeting.AbsolutePosition.Y+v.greeting.AbsoluteSize.Y<=v.subtitle.AbsolutePosition.Y)
    m:resize(300,325); eq(s.visible,false); eq(v.greeting.Visible,true); eq(a:getSettings().MascotEnabled,true)
    m:resize(1000,700); eq(s.visible,true); eq(v.characters.mascot,s)
    m.keyboard=50; m.env.keyboardChanged:Fire(); eq(s.visible,false); eq(v.welcome.Visible,true)
    m.keyboard=nil; m.env.keyboardChanged:Fire(); eq(s.visible,true)
    done(a,m)
end)
check("unexpected loading failure displays icon/glyph, actual IsLoaded removes fallback",function()
    local a,m=boot({settings={MascotEnabled=true}}); local s=a.view.characters.mascot
    eq(s.fallback.Visible,true); eq(s.glyph.Visible,true)
    s.fallback.IsLoaded=true; eq(s.glyph.Visible,false)
    s.image.IsLoaded=true; eq(s.fallback.Visible,false); eq(s.glyph.Visible,false)
    s.image.IsLoaded=false; eq(s.fallback.Visible,true); eq(asset(s),ref("Mascot","Idle"))
    done(a,m)
end)
check("rapid pointer Boop restarts one-shot with stable instance and no frame allocation",function()
    local a,m=boot({settings={MascotEnabled=true}}); local c=a.view.characters; local s=c.mascot
    local function click()
        local input=pointer(m,s)
        s.image.InputBegan:Fire(input); m.globalInputEnded:Fire(input)
    end
    click(); eq(c.interaction,"When Click"); eq(asset(s),ref("Mascot","When Click"))
    m:advance(.21); eq(s.player.index,3); click(); eq(s.player.index,1); eq(m:timerCount(),1); metrics(m)
    local created=m:createdCount(); local image=s.image
    for _=1,10 do m:advance(.1) end
    eq(c.interaction,nil); eq(s.image,image); eq(m:createdCount(),created); eq(asset(s),ref("Mascot","Idle"))
    totalFrameAlloc+=m:createdCount()-created
    done(a,m)
end)
check("touch hold threshold and looping, release outside, no click or stuck interaction",function()
    local a,m=boot({settings={MascotEnabled=true}}); local c=a.view.characters; local s=c.mascot
    local input=pointer(m,s); s.image.InputBegan:Fire(input); m:advance(.34); eq(c.interaction,nil)
    m:advance(.02); eq(c.interaction,"When Hold"); eq(asset(s),ref("Mascot","When Hold"))
    m:advance(1.13); eq(s.player.index,2); input.Position={X=-500,Y=-500}; m.globalInputEnded:Fire(input)
    eq(c.interaction,nil); eq(c.press,nil); eq(asset(s),ref("Mascot","Idle"))
    input=pointer(m,s); s.image.InputBegan:Fire(input); input.Position={X=-1,Y=-1}; m.globalInputEnded:Fire(input)
    eq(c.interaction,nil); eq(c.press,nil)
    done(a,m)
end)
check("pointer cancel/focus loss and navigation invalidate hold; disabled animation static",function()
    local a,m=boot({settings={MascotEnabled=true}}); local c=a.view.characters; local s=c.mascot
    local input=pointer(m,s,"MouseButton1"); s.image.InputBegan:Fire(input); input.UserInputState=m.env.Enum.UserInputState.Cancel; m.globalInputEnded:Fire(input)
    m:advance(.5); eq(c.interaction,nil); eq(c.press,nil)
    input=pointer(m,s); s.image.InputBegan:Fire(input); m.env.inputFocusLost:Fire(); m:advance(.4); eq(c.press,nil)
    input=pointer(m,s); s.image.InputBegan:Fire(input); a.view:toggleSettings(); m:advance(1); eq(c.press,nil); eq(m:timerCount(),0)
    a.view:toggleSettings(); assert(a:setSetting("MascotAnimation",false)); eq(m:timerCount(),0)
    assert(c:click()); eq(c.interaction,nil); eq(asset(s),ref("Mascot","Idle"))
    done(a,m)
end)
check("Eligible Alt Idle one-shot after 12 seconds; frame changes don't allocate or alter layout",function()
    local a,m=boot({settings={MascotEnabled=true}}); local c=a.view.characters; local s=c.mascot
    local img=s.image; local created=m:createdCount(); local pos=s.frame.Position.Y.Offset
    m:advance(12.1); eq(asset(s),ref("Mascot","Alt Idle")); eq(m:timerCount(),1); eq(s.player.spec.loop,false)
    for _=1,3 do m:advance(.34); eq(m:timerCount(),1) end
    eq(asset(s),ref("Mascot","Idle")); eq(s.player.running,false)
    for _=1,100 do m:advance(.34); eq(m:timerCount(),1) end
    eq(s.image,img); eq(s.frame.Position.Y.Offset,pos); eq(m:createdCount(),created); totalFrameAlloc+=m:createdCount()-created
    done(a,m)
end)
check("Lucide rotation follows theme and only the inner image rotates; animation Off resets it",function()
    local a,m=boot({settings={MascotEnabled=true,MascotVariant=Art.LUCIDE}}); local c=a.view.characters; local s=c.mascot
    eq(asset(s),"rbxassetid://70979486241131"); eq(s.image.ImageColor3.G,a.view.colors.assistant.G)
    m:advance(12.1); m:advance(.25); assert(s.image.Rotation>0); eq(s.frame.Rotation,nil)
    local i=s.image; assert(a:setSetting("AssistantColor","#48EEBB")); eq(i.ImageColor3.R,a.view.colors.assistant.R); eq(s.image,i)
    assert(a:setSetting("MascotAnimation",false)); eq(i.Rotation,0); eq(m:timerCount(),0)
    done(a,m)
end)
check("custom live fallback auto-recovers upon adding valid frame and survives built-in switch",function()
    local a,m=boot({settings={MascotEnabled=true,MascotVariant="Custom"}}); local s=a.view.characters.mascot
    eq(s.player.spec.tint,true)
    local raw=assert(Pack.edit(a:getSettings().CustomAnimationPack,"Mascot","Idle","add",1,"123"))
    assert(a:setSetting("CustomAnimationPack",raw)); eq(asset(s),"rbxassetid://123"); eq(s.player.spec.fps,0)
    assert(a:setSetting("MascotVariant",Art.FURSUIT)); eq(asset(s),ref("Mascot","Idle"))
    assert(a:setSetting("MascotVariant","Custom")); eq(asset(s),"rbxassetid://123"); eq(a:getSettings().CustomAnimationPack,raw)
    done(a,m)
end)
check("Boop sound authorization, cooldown and overlap protection independent of animation",function()
    local m=Mock.new(); local played=0; local ended; local stopped=0
    local a=Audio.new({authorized=true,verified=true,play=function(id,finish) eq(id,R.boop.id); played+=1; ended=finish; return function() stopped+=1 end end},m.env.now)
    assert(not a:play(false)); assert(a:play(true)); eq(played,1); ended(); m:advance(.19); assert(not a:play(true))
    m:advance(.01); assert(a:play(true)); m:advance(.3); assert(not a:play(true)); a:stop(); eq(stopped,2)
    assert(a:play(true)); a:stop(); eq(played,3)
    local silent=Audio.new({authorized=true,play=function() error("must never play") end},m.env.now)
    assert(not silent:play(true))
end)
check("silent Boop when rights/playback unverified, still animates",function()
    local a,m=boot({settings={MascotEnabled=true,MascotSoundEnabled=true},boopAudio={authorized=true,play=function() error("unverified") end}})
    local c=a.view.characters; assert(c:click()); eq(c.interaction,"When Click"); eq(c.audio.cancel,nil)
    m:advance(1); eq(c.interaction,nil); done(a,m)
end)
check("generation, completion/error cues and independent ChatID state; no reasoning inference",function()
    local f=Fixture.new()
    local a,m=boot({settings={PetEnabled=true,MascotEnabled=true},provider=f.config}); local c=a.view.characters
    assert(a:newChat()); local one=a.state.activeId; assert(a:appendLocalMessage(one,"assistant","First response"))
    eq(asset(c.pet),ref("Pet","Happy")); m:advance(2.1); eq(asset(c.pet),ref("Pet","Idle"))
    assert(a:updateDraft("Follow-up")); assert(a:setReasoning("High")); assert(a:submit()); eq(asset(c.pet),ref("Pet","Working"))
    assert(a:newChat()); local two=a.state.activeId; assert(a:appendLocalMessage(two,"assistant","Other response")); eq(asset(c.pet),ref("Pet","Happy"))
    m:advance(2.1); eq(asset(c.pet),ref("Pet","Idle"))
    f:success(1,"Background fixture"); eq(asset(c.pet),ref("Pet","Idle")); eq(c.petMeta.chatId,two)
    assert(a:selectChat(one)); eq(asset(c.pet),ref("Pet","Happy")); eq(c.petMeta.chatId,one)
    assert(a:updateDraft("Next")); assert(a:submit()); f:failure(2,"TRANSPORT_ERROR"); eq(asset(c.pet),ref("Pet","Sad"))
    done(a,m)
end)
check("actual draft preview maps to Preview; temporary Boop restores latest valid preview state",function()
    local a,m=boot({settings={MascotEnabled=true}}); local c=a.view.characters
    assert(a:updateDraft("Draft")); a.view.more.Activated:Fire(); eq(asset(c.mascot),ref("Mascot","Preview"))
    assert(c:click()); eq(asset(c.mascot),ref("Mascot","When Click")); a.view.more.Activated:Fire()
    m:advance(1.01); eq(c.interaction,nil); eq(asset(c.mascot),ref("Mascot","Idle"))
    done(a,m)
end)
check("Pet single latest assistant header; newest assistant change and pagination reuse same ImageLabel",function()
    local a,m=boot({settings={PetEnabled=true}}); local v=a.view; local c=v.characters
    assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant","One")); local pet=c.pet; local image=pet.image
    assert(c.petMeta.message==last(a)); eq(pet.frame.Size.X.Offset,28); eq(pet.image.ClassName,"ImageLabel")
    for i=1,35 do assert(a:appendLocalMessage(id,i%2==0 and "assistant" or "user","Message "..i)) end
    eq(c.pet,pet); eq(pet.image,image); eq(c.petMeta.message,last(a)); eq(c.petHeader.Parent,c.petMeta.row)
    local n=0; for _,o in ipairs(v.current:GetDescendants()) do if o.Name=="Pet" then n+=1 end end; eq(n,1)
    v.current:FindFirstChild("OlderMessages").Activated:Fire(); eq(c.petMeta,nil); eq(pet.visible,false)
    v.current:FindFirstChild("NewerMessages").Activated:Fire(); eq(c.petMeta.message,last(a)); eq(c.pet,pet)
    done(a,m)
end)
check("Pet retained only beside actual latest assistant, hidden on old page if background message arrives",function()
    local a,m=boot({settings={PetEnabled=true}}); assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant","Older assistant"))
    for i=1,31 do assert(a:appendLocalMessage(id,"user","User "..i)) end
    local v=a.view; v.current:FindFirstChild("OlderMessages").Activated:Fire(); local c=v.characters
    assert(c.petMeta and c.petMeta.message==last(a))
    assert(a:appendLocalMessage(id,"assistant","Latest")); eq(c.petMeta,nil); eq(c.pet.visible,false)
    done(a,m)
end)
check("Settings hierarchy integrates search, categories and independent controls",function()
    local a,m=boot(); settings(a); local v=a.view
    group(a,"MascotSettings"); v.settingFields.MascotEnabled.Activated:Fire(); eq(a:getSettings().MascotEnabled,true); eq(a:getSettings().PetEnabled,false)
    v.settingsSearch.Text="pet editor working"; eq(v.settingsMounted.PetEditor3Edit.shell.Visible,true)
    eq(v.settingsMounted.MascotEditor3Edit.shell.Visible,false)
    eq(v.settingsMounted.PetEditor.body.Visible,true)
    v.settingsSearch.Text=""; eq(v.settingsMounted.PetEditor.body.Visible,false)
    for i=1,9 do assert(v.settingsMounted["MascotEditor"..i]) end
    for i=1,7 do assert(v.settingsMounted["PetEditor"..i]) end
    eq(v.settingsMounted.PetEditor8,nil); done(a,m)
end)
check("independent native animation preview playback/frame inspection and closure",function()
    local a,m=boot(); settings(a); local v=a.view; group(a,"AnimationPreview")
    v.settingFields.OpenAnimationPreview.Activated:Fire(); local p=assert(v.characterPanel); local root=p.root
    eq(a:getSettings().MascotEnabled,false); eq(v.characters.mascot,nil)
    fire(root,"PreviewAction"); eq(p.preview.player.spec.fps,3); fire(root,"PreviewPlay"); eq(m:timerCount(),1)
    m:advance(.35); eq(p.preview.player.index,2); fire(root,"PreviewPause"); eq(m:timerCount(),0)
    fire(root,"PreviewNext"); eq(p.preview.player.index,3); fire(root,"PreviewPrevious"); eq(p.preview.player.index,2)
    fire(root,"PreviewRestart"); eq(p.preview.player.index,1); fire(root,"PreviewLoop")
    fire(root,"PreviewCharacter"); eq(p.preview.player.spec.frames[1],ref("Pet","Idle"))
    fire(root,"PreviewSource"); eq(p.preview.player.spec.tint,true)
    fire(root,"CloseCharacterPanel"); eq(v.characterPanel,nil); eq(m:timerCount(),0); done(a,m)
end)
check("native editor frame editing, reuse/reorder/FPS/loop/restore and preserved pack",function()
    local a,m=boot(); settings(a); local v=a.view; group(a,"CustomAnimationEditor"); group(a,"MascotEditor"); group(a,"MascotEditor3")
    v.settingFields.MascotEditor3Edit.Activated:Fire(); local root=assert(v.characterPanel).root
    local field=assert(find(root,"CustomFrameId")); field.Text="123"; fire(root,"EditorAdd")
    field.Text="456"; fire(root,"EditorAdd"); fire(root,"EditorEarlier"); fire(root,"EditorReuse")
    local p=assert(Pack.decode(a:getSettings().CustomAnimationPack)); eq(table.concat(p.Mascot.Working.frames,","),"456,456,123")
    field.Text="789"; fire(root,"EditorReplace"); fire(root,"EditorRemove")
    find(root,"CustomFPS").Text="9"; fire(root,"EditorFPS"); fire(root,"EditorLoop")
    p=assert(Pack.decode(a:getSettings().CustomAnimationPack)); eq(p.Mascot.Working.fps,9); eq(p.Mascot.Working.loop,false)
    fire(root,"PreviewPlay"); eq(m:timerCount(),1)
    fire(root,"EditorRestore"); p=assert(Pack.decode(a:getSettings().CustomAnimationPack)); eq(table.concat(p.Mascot.Working.frames,","),table.concat(R.Mascot.Working.frames,","))
    fire(root,"EditorLocalImage"); assert(v.notice.Text:find("unavailable"))
    v.settingsMounted.MascotEditor3.header.Activated:Fire(); eq(v.characterPanel,nil); eq(m:timerCount(),0)
    group(a,"PetEditor"); group(a,"PetEditor1"); v.settingFields.PetEditor1Edit.Activated:Fire()
    root=assert(v.characterPanel).root; find(root,"CustomFrameId").Text="999"; fire(root,"EditorAdd")
    p=assert(Pack.decode(a:getSettings().CustomAnimationPack)); eq(p.Pet.Idle.frames[1],"999"); eq(#p.Mascot.Working.frames,3)
    done(a,m)
end)
check("authorized image selection returns validated persisted ID; stale/unavailable selection guarded",function()
    local a,m=boot({animationImagePicker={authorized=true,selectImageId=function() return "789" end}})
    settings(a); local v=a.view; group(a,"CustomAnimationEditor"); group(a,"PetEditor"); group(a,"PetEditor1")
    v.settingFields.PetEditor1Edit.Activated:Fire(); fire(v.characterPanel.root,"EditorLocalImage")
    eq(assert(Pack.decode(a:getSettings().CustomAnimationPack)).Pet.Idle.frames[1],"789")
    a.options.animationImagePicker.selectImageId=function() return "https://bad.test" end
    fire(v.characterPanel.root,"EditorLocalImage"); eq(#assert(Pack.decode(a:getSettings().CustomAnimationPack)).Pet.Idle.frames,1)
    done(a,m)
end)
check("pack import review before confirmation; malformed and changed text cannot overwrite existing data",function()
    local a,m=boot(); settings(a); local v=a.view; group(a,"AnimationPackManagement"); v.settingFields.OpenAnimationPacks.Activated:Fire()
    local p=assert(v.characterPanel); local root=p.root; local tb=find(root,"PackJSON"); local before=a:getSettings().CustomAnimationPack
    tb.Text="not json"; fire(root,"PackReview"); fire(root,"PackConfirm"); eq(a:getSettings().CustomAnimationPack,before)
    local raw=assert(Pack.edit(before,"Mascot","Idle","add",1,"123")); tb.Text=raw
    fire(root,"PackReview"); eq(a:getSettings().CustomAnimationPack,before); eq(asset(p.preview),"rbxassetid://123")
    tb.Text=before; fire(root,"PackConfirm"); eq(a:getSettings().CustomAnimationPack,before)
    tb.Text=raw; fire(root,"PackReview"); fire(root,"PackConfirm"); eq(a:getSettings().CustomAnimationPack,raw)
    fire(root,"PackExport"); eq(tb.Text,raw); done(a,m)
end)
check("persistence v2 roundtrip and older snapshots receive defaults; invalid packs rejected atomically",function()
    local s=State.new(); local raw=assert(Pack.edit(Pack.DEFAULT,"Pet","Working","restore",1))
    assert(s:setSetting("MascotEnabled",true)); assert(s:setSetting("PetAnimation",false)); assert(s:setSetting("PetVariant","Custom")); assert(s:setSetting("CustomAnimationPack",raw))
    local b=assert(Persist.serialize(s)); local t=assert(Persist.restore(b))
    eq(t.settings.MascotEnabled,true); eq(t.settings.PetEnabled,false); eq(t.settings.PetAnimation,false); eq(t.settings.PetVariant,"Custom"); eq(t.settings.CustomAnimationPack,raw)
    local manifest=assert(Json.decode(b.manifest,131072))
    for _,key in ipairs({"MascotEnabled","PetEnabled","MascotAnimation","PetAnimation","MascotVariant","PetVariant","CustomAnimationPack","MascotSoundEnabled"}) do manifest.settings[key]=nil end
    b.manifest=assert(Json.encode(manifest)); t=assert(Persist.restore(b))
    eq(t.settings.MascotEnabled,false); eq(t.settings.PetAnimation,true); eq(t.settings.CustomAnimationPack,Pack.DEFAULT)
    manifest.settings.CustomAnimationPack="{\"version\":99}"; b.manifest=assert(Json.encode(manifest)); assert(not Persist.restore(b))
end)
check("preview resources released on collapse, search, navigation and repeated application close/open",function()
    local a,m=boot({settings={MascotEnabled=true}}); local v=a.view; settings(a); group(a,"AnimationPreview")
    local baseline=m:instanceCount(); local connections=m:count()
    for i=1,8 do
        v.settingFields.OpenAnimationPreview.Activated:Fire(); local p=assert(v.characterPanel)
        fire(p.root,"PreviewAction"); fire(p.root,"PreviewPlay"); metrics(m)
        if i%2==0 then v.settingsSearch.Text="identity"; v.settingsSearch.Text="" else fire(p.root,"CloseCharacterPanel") end
        eq(v.characterPanel,nil); eq(m:timerCount(),0); eq(m:instanceCount(),baseline); eq(m:count(),connections)
    end
    for _=1,5 do assert(a:close()); eq(m:timerCount(),0); assert(a:open()) end
    done(a,m)
end)
check("deleting current chat, shutdown during hold/preview and late callbacks clean resources",function()
    local a,m=boot({settings={MascotEnabled=true,PetEnabled=true}}); assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant","fixture local")); assert(a:confirmRemoval(assert(a:previewRemoval(id,"delete")).token))
    local c=a.view.characters; eq(c.events[id],nil); assert(c.mascot.visible); c.mascot.image.InputBegan:Fire(pointer(m,c.mascot)); metrics(m)
    done(a,m); m:advance(5); eq(m:timerCount(),0); eq(m:count(),0)
end)
check("one-frame custom Boop stays static for one second, then restores latest state",function()
    local raw=assert(Pack.edit(Pack.DEFAULT,"Mascot","When Click","add",1,"123"))
    local a,m=boot({settings={MascotEnabled=true,MascotVariant="Custom",CustomAnimationPack=raw}})
    local c=a.view.characters; local s=c.mascot; assert(c:click()); eq(asset(s),"rbxassetid://123"); eq(s.player.running,false)
    m:advance(.5); eq(asset(s),"rbxassetid://123"); assert(c:click()); m:advance(.9); eq(c.interaction,"When Click")
    m:advance(.11); eq(c.interaction,nil); eq(s.player.spec.tint,true)
    done(a,m)
end)
check("character settings and animation frames do not remount chat message rows or jump scroll",function()
    local a,m=boot({settings={PetEnabled=true}}); assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant","Local assistant")); m:drain()
    local v=a.view; local c=v.characters; local row=c.petMeta.row; local epoch=v.renderEpoch
    v.current.CanvasPosition=m.env.Vector2.new(0,18)
    local created=m:createdCount(); m:advance(.34); m:advance(.35)
    eq(v.current.CanvasPosition.Y,18); eq(c.petMeta.row,row); eq(v.renderEpoch,epoch); eq(m:createdCount(),created)
    assert(a:setSetting("PetVariant",Art.LUCIDE)); assert(a:setSetting("AssistantColor","#48EEBB")); eq(v.renderEpoch,epoch); eq(c.petMeta.row,row)
    assert(a:setSetting("PetEnabled",false)); eq(c.petMeta,nil); eq(v.renderEpoch,epoch); eq(row:FindFirstChild("Name")~=nil,true)
    done(a,m)
end)
check("preview pauses while outside scroller, resumes only if requested and closes on navigation",function()
    local a,m=boot(); settings(a); group(a,"AnimationPreview"); local v=a.view
    v.settingFields.OpenAnimationPreview.Activated:Fire(); local p=v.characterPanel
    fire(p.root,"PreviewAction"); fire(p.root,"PreviewPlay"); eq(m:timerCount(),1)
    local frame=p.preview.frame
    local old=frame.Position; frame.Position=m.env.UDim2.fromOffset(0,-5000); frame:GetPropertyChangedSignal("AbsolutePosition"):Fire()
    eq(m:timerCount(),0); frame.Position=old; frame:GetPropertyChangedSignal("AbsolutePosition"):Fire(); eq(m:timerCount(),1)
    v:toggleSettings(); eq(v.characterPanel,nil); eq(m:timerCount(),0); done(a,m)
end)
check("native destroy signal during active animation releases all owned Instances, listeners and jobs",function()
    local a,m=boot({settings={MascotEnabled=true}}); assert(a.view.characters:click())
    a.view.root:Destroy(); eq(a.destroyed,true); m:advance(2); eq(m:timerCount(),0); eq(m:count(),0); eq(m:instanceCount(),1)
end)
check("every original action plays each ordered frame and preserves repeat references",function()
    for _,char in ipairs({"Mascot","Pet"}) do
        for _,action in ipairs(R.order[char]) do
            local m=Mock.new(); local current
            local p=Player.new(m.env,function(s,i) current=s.frames[i] end)
            local spec=Art.resolve(char,action,Art.FURSUIT)
            p:set(spec,true,true); eq(current,ref(char,action,1))
            if spec.fps>0 then for i=2,#spec.frames do m:advance(1/spec.fps+.00001); eq(current,ref(char,action,i)) end end
            p:destroy(); eq(m:timerCount(),0)
        end
    end
end)
check("offscreen Pet pauses frame and idle/expression jobs and resumes fresh state on reentry",function()
    local a,m=boot({settings={PetEnabled=true}}); assert(a:newChat()); local id=a.state.activeId
    assert(a:appendLocalMessage(id,"assistant","Local fixture")); local c=a.view.characters; local f=c.pet.frame
    assert(c.pet.player.running); local old=f.Position
    f.Position=m.env.UDim2.fromOffset(0,-5000); f:GetPropertyChangedSignal("AbsolutePosition"):Fire()
    eq(c.pet.player.running,false); eq(m:timerCount(),0)
    m:advance(13); f.Position=old; f:GetPropertyChangedSignal("AbsolutePosition"):Fire()
    eq(asset(c.pet),ref("Pet","Alt Idle")); eq(c.pet.player.running,true); done(a,m)
end)
print("METRIC | Peak native-double live Instances (including host + existing app): "..peakInstances)
print("METRIC | Peak active scheduled jobs (including request/idle/hold/player): "..peakJobs)
print("METRIC | Frame-only Instance allocations across measured playback: "..totalFrameAlloc)
print("M5 RESULT: "..pass.." PASS / "..fail.." FAIL")
assert(fail==0,"Milestone 5 failures")
