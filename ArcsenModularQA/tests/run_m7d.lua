local State=require("../src/Core/State")
local S=require("../src/Sandbox/Sandbox")
local A=require("../src/HostIntegration/MediaAssets")
local M=require("../src/HostIntegration/MediaPlayer")
local P=require("../src/HostIntegration/Playlists")
local D=require("../src/HostIntegration/DrawingBridge")
local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Registry=require("../src/Animation/AnimationRegistry")
local Persistence=require("../src/Core/Persistence")
local pass,fail,peakSamples,peakJobs,peakCache=0,0,0,0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local function get(root,name)if root.Name==name then return root end;for _,o in ipairs(root:GetDescendants())do if o.Name==name then return o end end end
local function fire(root,name)local b=assert(get(root,name),name);b.Activated:Fire();return b end
local function asset(id,kind)return {id=id,type=kind or "Audio",name="Fixture asset "..id,available=true,permission=true,creator="Fixture creator"}end
local function setup()
 local m=Mock.new();local state=State.new(nil,{URLConnection=true,AllowAssetSearch=true,AllowMedia=true,AllowDrawing=true});assert(state:newChat())
 local calls,plays={},{}
 local opts={approvedMedia={asset("123"),asset("456","Video")},publicTransport={kind="fixture",authorized=true,publicBoundary=true,start=function()end,validateDestination=function()return true end},
 assetSearchAdapter={kind="fixture",authorized=true,endpoint="https://example.com/assets",start=function(req,cb)local t={request=req,cb=cb};table.insert(calls,t);return function()t.cancelled=true end end},
 mediaAdapter={kind="fixture",authorized=true,open=function(req,cb)local t={request=req,cb=cb,controls={}};table.insert(plays,t)
  return {dispose=function()t.closed=true end,control=function(op,x)table.insert(t.controls,{op,x});return true end}end},
 drawingAdapter={kind="fixture",authorized=true,mount=function()return {dispose=function()end,update=function()return true end}end}}
 local s=S.new(state,opts);local a=A.new(s,m.env,opts);local p=M.new(s,m.env,a,opts.mediaAdapter);return m,state,s,a,p,calls,plays,opts
end
local function grant(s,r,scope)return assert(s:decide(assert(r).id,scope or "once"))end
local function clean(m,s,a,p)peakSamples=math.max(peakSamples,p.peakSamples);peakJobs=math.max(peakJobs,p.peakJobs);peakCache=math.max(peakCache,a.peakCache);p:close();a:destroy();s:destroy();eq(m:timerCount(),0)end
check("approved asset metadata, unsupported IDs, original 56 direct images assigned without lookup or remapping",function()
 local m,state,s,a,p=setup();local count=0;local ids={}
 for _,char in ipairs({"Mascot","Pet"})do for _,action in ipairs(Registry.order[char])do
  for _,id in ipairs(Registry[char][action].frames)do eq(a:resolve(state.activeId,"Image",id),"rbxassetid://"..id);ids[id]=true;count+=1 end
 end end
 eq(count,60);local n=0;for _ in pairs(ids)do n+=1 end;eq(n,56);assert(not a:resolve(state.activeId,"Decal","123"))
 assert(not A.validate({id="rbxassetid://123",type="Image",name="x",permission=true,available=true}))
 assert(not A.validate({id="123",type="Script",name="x",permission=true,available=true}))
 clean(m,s,a,p)
end)
check("asset search explicit consent, actual fixture metadata, next page/cache and no fictional live claims",function()
 local m,state,s,a,p,calls=setup();local chat=state.activeId
 local r=assert(a:review(chat,"Audio","rock"));local g=grant(s,r,"chat");local code,data
 assert(a:start(chat,"Audio","rock",g,function(x,y)code=x;data=y end))
 calls[1].cb.success({items={asset("789")},nextCursor="page2"});eq(code,"COMPLETED");assert(data.fixture);eq(data.items[1].id,"789")
 assert(a:approvedAsset(chat,"Audio","789"));assert(a:start(chat,"Audio","rock",g,function(x,y)code=x;data=y end));eq(code,"CACHED")
 assert(a:start(chat,"Audio","rock",g,function(x,y)code=x;data=y end,"page2"));calls[2].cb.success({items={asset("999")}})
 eq(code,"COMPLETED");eq(a:approvedAsset(chat,"Audio","789"),nil)
 assert(not a:start(chat,"Audio","rock-music",g,function()end));eq(A.musicQuery("Play me some rock music."),"rock")
 clean(m,s,a,p)
end)
check("Decal only resolves through authorized metadata; invalid redirect or revoked late callback rejected",function()
 local m,state,s,a,p,calls=setup();local chat=state.activeId
 local g=grant(s,a:review(chat,"Decal","880",true));local code
 assert(a:start(chat,"Decal","880",g,function(x)code=x end,nil,true))
 local d=asset("880","Decal");d.imageId="881";calls[1].cb.success({items={d}});eq(code,"COMPLETED");eq(a:resolve(chat,"Decal","880"),"rbxassetid://881")
 g=grant(s,a:review(chat,"Image","cats"));assert(a:start(chat,"Image","cats",g,function(x)code=x end));s:revoke(g);eq(code,"CANCELLED")
 calls[2].cb.success({items={asset("999","Image")}});eq(a:approvedAsset(chat,"Image","999"),nil);clean(m,s,a,p)
end)
check("audio transitions, confirmed ready/duration, seek/volume/speed bounds, completion and cancellation",function()
 local m,state,s,a,p,_,plays=setup();local chat=state.activeId
 local g=grant(s,p:review(chat,"Audio","123"));assert(p:load(chat,"Audio","123",g));eq(p.state,"loading");assert(not p:control("play"))
 plays[1].cb.ready(60);eq(p.state,"ready");assert(p:control("play"));eq(p.state,"playing")
 assert(p:control("seek",30));eq(p.position,30);assert(not p:control("seek",61));assert(not p:control("speed",math.huge));assert(p:control("speed",1.5));assert(p:control("volume",.25))
 assert(p:control("pause"));eq(p.state,"paused");plays[1].cb.ended();eq(p.state,"ended");eq(p.position,60)
 s:revoke(g);eq(p.state,"revoked");assert(plays[1].closed);plays[1].cb.ready(20);eq(p.state,"revoked")
 clean(m,s,a,p)
end)
check("video speed unsupported, timeout unavailable, revocation and no unauthorized playback",function()
 local m,state,s,a,p,_,plays=setup();local chat=state.activeId
 assert(not p:load(chat,"Video","456",nil));local g=grant(s,p:review(chat,"Video","456"));assert(p:load(chat,"Video","456",g))
 m:advance(13);eq(p.state,"unavailable");assert(plays[1].closed)
 g=grant(s,p:review(chat,"Video","456"));assert(p:load(chat,"Video","456",g));plays[2].cb.ready(10);assert(not p:control("speed",1.5));assert(p:control("play"));assert(p:control("stop"))
 clean(m,s,a,p)
end)
check("audio visualization actual classification, fixture label, bounds and no generated random bars",function()
 eq(M.samples({kind="amplitude",values={.4}},false).label,"Amplitude / loudness")
 eq(M.samples({kind="waveform",values={-1,0,1}},false).label,"Time-domain waveform")
 eq(M.samples({kind="frequency",values={0,.5}},false).label,"Frequency bands")
 assert(M.samples({kind="frequency",values={0,.5}},true).label:find("not live analysis"));assert(not M.samples({kind="frequency",values={-1}},false))
 local m,state,s,a,p,_,plays=setup();local chat=state.activeId;assert(p:load(chat,"Audio","123",grant(s,p:review(chat,"Audio","123"))));plays[1].cb.ready(20)
 local values=table.create(64,.5);plays[1].cb.samples({kind="frequency",values=values});eq(#p.analysis.values,64);eq(p.peakSamples,64)
 clean(m,s,a,p)
end)
check("playlist lifecycle, exact track IDs, reorder, navigation repeat/shuffle, strict export restore",function()
 local p=P.new();local id=assert(p:create("Fictional playlist"));assert(p:rename(id,"My list"))
 for _,i in ipairs({"1","2","3","4"})do assert(p:add(id,asset(i)))end
 assert(not p:add(id,asset("1")));assert(p:move(id,1,2));eq(p:select(id,1).id,"2")
 p.lists[id].repeatMode=true;eq(p:next(id,-1).id,"4");p.lists[id].shuffle=true
 local seen={};for _=1,4 do seen[p:next(id,1).id]=true end;local n=0;for _ in pairs(seen)do n+=1 end;eq(n,4)
 assert(p:remove(id,3));local restored=assert(P.restore(p:export()));eq(#restored.lists[id].tracks,3)
 local state=State.new();state.playlists=p;local saved=assert(Persistence.restore(assert(Persistence.serialize(state))));eq(saved.playlists.lists[id].title,"My list")
end)
check("legacy music maps only validated data controls, no script or file commands",function()
 eq(M.legacy("/Music play:ID(123)").id,"123");eq(M.legacy("/Music do:Pause").op,"pause")
 eq(M.legacy("/Music do:Loop(3 times)").value,3);eq(M.legacy("/Music change:Vol(0.5)").value,.5)
 eq(M.legacy("/Music change:Playback(1.5)").op,"speed");assert(not M.legacy("/Music do:Execute"));assert(not M.legacy("/Music change:Vol(10)"))
end)
check("bounded drawing bridge, native fallback and revocation disposer",function()
 local m,state,s,a,p,_,_,opts=setup();local chat=state.activeId;local closed=0
 opts.drawingAdapter.mount=function(plan)eq(#plan.lines,1);return {dispose=function()closed+=1 end,update=function()return true end}end
 local plan={width=100,height=80,lines={{x=0,y=0,x2=1,y2=1,color="#FFFFFF"}}}
 local g=grant(s,s:request(chat,"drawing",nil,"drawing-spec-v1"));local h=assert(D.mount(s,chat,g,plan,opts.drawingAdapter));assert(h.update(plan))
 assert(not h.update({width=100,height=80,lines={{x=-1,y=0,x2=1,y2=1,color="#FFFFFF"}}}));s:revoke(g);eq(closed,1);assert(not h.update(plan));clean(m,s,a,p)
end)
check("native media panel lazy image/fixture audio and analysis pool reuse, revoke/close clean resources",function()
 local m=Mock.new();local callbacks;local closed=0
 local a=assert(Arcsen._new(m.env,m.parent,{settings={AllowMedia=true},approvedMedia={asset("123")},mediaAdapter={kind="fixture",authorized=true,open=function(_,cb)callbacks=cb;return {control=function()return true end,dispose=function()closed+=1 end}end}}))
 assert(a:open());assert(a:newChat());local v=a.view;v:toggleSettings();v.settingFields.MediaPanel.Activated:Fire();local root=v.toolPanel.root
 eq(get(root,"OwnedMediaImage"),nil);get(root,"SelectedAssetID").Text="123";fire(root,"ReviewMedia");fire(root,"OpenMedia");callbacks.ready(20);fire(root,"MediaPlay")
 callbacks.samples({kind="waveform",values={-1,0,1}});local line=assert(get(root,"AnalysisLine_1"));local n=m:createdCount()
 m:advance(.2);callbacks.samples({kind="waveform",values={1,0,-1}});eq(get(root,"AnalysisLine_1"),line);eq(m:createdCount(),n)
 assert(a:setSetting("AllowMedia",false));eq(closed,1);assert(get(root,"MediaStatus").Text:find("revoked"))
 assert(a:setSetting("AllowMedia",true));fire(root,"AssetType");get(root,"SelectedAssetID").Text=Registry.Mascot.Idle.frames[1];fire(root,"ReviewMedia");fire(root,"OpenMedia")
 assert(get(root,"OwnedMediaImage"));fire(root,"CloseMedia");eq(get(root,"OwnedMediaImage"),nil)
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end)
print("METRIC | Media active session peak="..peakJobs.."; analysis samples="..peakSamples.."; asset cache="..peakCache)
print("M7D RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
