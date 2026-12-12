local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local C=require("../src/Sandbox/Connectivity")
local M=require("../src/HostIntegration/MediaPlayer")
local S=require("../src/Sandbox/Sandbox")
local Projects=require("../src/IntelligentUI/Projects")
local Json=require("../src/Core/Json")
local Meta=require("../src/Sandbox/EngineRegistry")
local Schema=require("../src/IntelligentUI/Schema")
local Guard=require("../src/Sandbox/DataGuard")
local Prompt=require("../src/IntelligentUI/RendererPrompt")
local pass,fail=0,0
local peakRenderer,peakNative,peakConnections,peakCache,peakTimers=0,0,0,0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local function get(root,name)if root.Name==name then return root end;for _,o in ipairs(root:GetDescendants())do if o.Name==name then return o end end end
local function fire(root,name)local b=assert(get(root,name),name);b.Activated:Fire();return b end
local function grant(s,r,scope)return assert(s:decide(assert(r).id,scope or "once"))end
local URL="https://example.com/data"
local function response(url,body)return {status=200,finalUrl=url,body=body,mime="application/json"}end
local function dataFixture()
 local m=Mock.new();local calls={};local opts={settings={URLConnection=true,AllowMedia=true,PetEnabled=true,MascotEnabled=true},
 publicTransport={kind="fixture",authorized=true,publicBoundary=true,validateDestination=function()return true end,start=function(req,cb)table.insert(calls,{req=req,cb=cb});return function()end end}}
 return m,opts,calls
end
local function cleanup(a,m)
 local r=a.view.renderer;peakRenderer=math.max(peakRenderer,r.peak);peakNative=math.max(peakNative,m:peakCount());peakConnections=math.max(peakConnections,a.connectivity.peakActive);peakCache=math.max(peakCache,a.connectivity.peakCache);peakTimers=math.max(peakTimers,m:peakTimerCount())
 assert(r.peak<=r.MAX_INSTANCES);a:destroy();m:drain();eq(r.live,0);eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end
check("concurrent connections bounded to two; scope revocation, late callbacks, host capability revocation",function()
 local m,opts,calls=dataFixture();local a=assert(Arcsen._new(m.env,m.parent,opts));assert(a:open());assert(a:newChat());local chat=a.state.activeId;local c,s=a.connectivity,a.sandbox
 local g=grant(s,c:review(chat,URL,"json"),"chat");local outcomes={}
 assert(c:start(chat,URL,"json",g,function(x)table.insert(outcomes,x)end));assert(c:start(chat,"https://example.com/other","json",g,function(x)table.insert(outcomes,x)end))
 assert(not c:start(chat,URL,"json",g,function()end));eq(c.peakActive,2)
 opts.publicTransport.authorized=false;s:revalidate();eq(#outcomes,2);eq(outcomes[1],"CANCELLED");eq(next(c.active),nil)
 calls[1].cb.success(response(URL,"[1]"));eq(#outcomes,2);cleanup(a,m)
end)
check("cache bounded to 8; per-minute request budget and safe retrieval visualization modes",function()
 local m,opts,calls=dataFixture();local a=assert(Arcsen._new(m.env,m.parent,opts));assert(a:open());assert(a:newChat());local chat=a.state.activeId;local c,s=a.connectivity,a.sandbox
 local g=grant(s,c:review(chat,URL,"json"),"chat");local data
 for i=1,12 do
  local u=URL..i;assert(c:start(chat,u,"json",g,function(x,y)eq(x,"COMPLETED");data=y end));calls[#calls].cb.success(response(u,"[-2,0,3]"))
 end
 eq(c.peakCache,8);assert(not c:start(chat,URL.."13","json",g,function()end))
 for _,mode in ipairs({false,true,"illustration","exercise"})do local d=assert(Schema.validate(assert(C.visual(data,mode))));eq(#d.issues,0)end
 cleanup(a,m)
end)
check("decoded escaped credential keys and hostile snapshot metadata rejected",function()
 local escaped=assert(Json.decode('{"passwor\\u0064":"abc"}'));assert(not Guard.clean(escaped))
 local p=Projects.new();local raw='{"version":1,"state":{"apiKey":"abc"},"nodes":[{"id":"a","kind":"text","text":"test"}]}'
 assert(not p:save({version=1,type="ui",title="Unsafe",descriptor=raw}))
 eq(Meta.validateSnapshot({version="invalid",classes={}}),nil)
 assert(Meta.validateSnapshot({version=Meta.VERSION,classes={TextLabel={Visible="boolean"}}}))
 assert(not Meta.validateSnapshot({version=Meta.VERSION,classes={TextLabel={PrivateData="string"}}}))
end)
check("media, Pet and educational controller concurrently own separate fixture lifecycles; revocation and close release all",function()
 local m,opts,calls=dataFixture();local mediaCallback,disposed=0,0
 opts.approvedMedia={{id="123",type="Audio",name="Fixture audio",available=true,permission=true}}
 opts.mediaAdapter={kind="fixture",authorized=true,open=function(_,cb)mediaCallback=cb;return {control=function()return true end,dispose=function()disposed+=1 end}end}
 local a=assert(Arcsen._new(m.env,m.parent,opts));assert(a:open());assert(a:newChat());local chat=a.state.activeId
 assert(a:appendLocalMessage(chat,"assistant",[==[Fixture educational data
```arcsen-ui
{"version":1,"nodes":[{"id":"p","kind":"physics-simulation","scenario":"wave"}]}
```]==]))
 local v=a.view;local pet=v.characters.pet;assert(pet and pet.visible);local n=assert(get(v.current,"Node_p"));fire(n,"LazyToggle");fire(n,"SimPlay")
 eq(v.renderer.educationActive,1)
 local player=M.new(a.sandbox,m.env,a.mediaAssets,opts.mediaAdapter);assert(player:load(chat,"Audio","123",grant(a.sandbox,player:review(chat,"Audio","123"))));mediaCallback.ready(60);assert(player:control("play"))
 local g=grant(a.sandbox,a.connectivity:review(chat,URL,"json"),"chat");assert(a.connectivity:start(chat,URL,"json",g,function()end))
 local image=pet.image;local epoch=v.renderEpoch;m:advance(.2);mediaCallback.samples({kind="frequency",values={.2,.3}});eq(pet.image,image);eq(v.renderEpoch,epoch)
 assert(a:setSetting("URLConnection",false));eq(next(a.connectivity.active),nil);eq(player.state,"playing");eq(v.renderer.educationActive,1)
 assert(a:close());eq(disposed,1);eq(player.state,"revoked");eq(v.renderer.educationActive,0);eq(m:timerCount(),0)
 cleanup(a,m)
end)
check("native URL review exact destination, scoped fixture data insert into draft without auto-send and save project",function()
 local m,opts,calls=dataFixture();local a=assert(Arcsen._new(m.env,m.parent,opts));assert(a:open());assert(a:newChat())
 local v=a.view;v:toggleSettings();v.settingFields.URLPanel.Activated:Fire();local p=v.toolPanel.root
 get(p,"RequestedURL").Text=URL;fire(p,"ReviewConnection");assert(get(p,"RequestReview").Text:find("Destination: example.com"))
 get(p,"RequestedURL").Text="https://other.com/data";fire(p,"AllowOnce");eq(#calls,0)
 get(p,"RequestedURL").Text=URL;fire(p,"AllowChat");eq(#calls,1);calls[1].cb.success(response(URL,"[1,2,3]"))
 fire(p,"DataChart");assert(get(p,"DeclarativeUI"));fire(p,"SaveRetrievedProject");eq(#a.state.projects.order,1)
 fire(p,"UseURLContext");assert(a.state:active().draft:find("Externally retrieved reference data",1,true));eq(#a.state:active().messages,0)
 cleanup(a,m)
end)
print("METRIC | Cross-stage renderer peak="..peakRenderer.."/1800; native double peak="..peakNative.."; active connection peak="..peakConnections.."; cache peak="..peakCache.."; scheduled jobs peak="..peakTimers.."; routed renderer total bytes="..Prompt.byteCounts().total)
print("M7 INTEGRATION RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
