local State=require("../src/Core/State")
local S=require("../src/Sandbox/Sandbox")
local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Fixture=require("../src/QA/FixtureProvider")
local Persistence=require("../src/Core/Persistence")
local Json=require("../src/Core/Json")
local pass,fail=0,0
local function check(name,fn) local ok,err=pcall(fn);if ok then pass+=1;print("PASS | "..name)else fail+=1;print("FAIL | "..name.." | "..tostring(err))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local opts={publicTransport={kind="fixture",authorized=true,publicBoundary=true,start=function()end,validateDestination=function()return true end},downloadSink={kind="fixture",authorized=true,nonOverwrite=true,save=function()end}}
local function setup()
 local s=State.new();assert(s:newChat());local a=s.activeId;assert(s:newChat());local b=s.activeId
 local p=S.new(s,opts);return s,p,a,b
end
local function grant(p,id,op,url,identity,scope) local req=assert(p:request(id,op,url,identity));return assert(p:decide(req.id,scope))end
check("default-deny and capability availability; preferences do not confer host access",function()
 local s,p,a=setup();assert(not p:effective("URL"));assert(not p:request(a,"public-read","https://example.com/info"))
 assert(s:setSetting("URLConnection",true));assert(p:effective("URL"));assert(not S.new(s,{}):effective("URL"));assert(not p:effective("Download"))
end)
check("capability dependencies and cross-capability escalation denied",function()
 local s,p,a=setup();s:setSetting("AllowCam",true);assert(not p:eligible("owned-camera"));s:setSetting("OpenExplorer",true);assert(p:eligible("owned-camera"))
 local g=grant(p,a,"owned-explore",nil,"scope-a","script");assert(not p:begin(a,"owned-camera",nil,"scope-a",g));assert(not p:begin(a,"owned-explore",nil,"scope-b",g))
 local t=assert(p:begin(a,"owned-explore",nil,"scope-a",g));assert(p:valid(t));p:finish(t)
end)
check("one-time consent exact destination, ChatID, operation and consumed once",function()
 local s,p,a,b=setup();s:setSetting("URLConnection",true)
 local g=grant(p,a,"public-read","https://example.com/a",nil,"once")
 assert(not p:begin(b,"public-read","https://example.com/a",nil,g));assert(not p:begin(a,"public-read","https://example.com/b",nil,g))
 local t=assert(p:begin(a,"public-read","https://example.com/a",nil,g));assert(not p:valid(t,"https://example.com/b"));assert(not p:begin(a,"public-read","https://example.com/a",nil,g));p:finish(t);assert(not p.grants[g])
end)
check("chat and domain scope exact operation; validated redirects; no download escalation",function()
 local s,p,a,b=setup();s:setSetting("URLConnection",true);s:setSetting("AllowDownloadFile",true)
 local g=grant(p,a,"public-read","https://example.com/a",nil,"chat")
 assert(not p:begin(b,"public-read","https://example.com/a",nil,g));local t=assert(p:begin(a,"public-read","https://example.com/b",nil,g))
 assert(p:valid(t,"https://example.com/c"));assert(not p:valid(t,"https://other.com/c"));assert(not p:begin(a,"download","https://example.com/a",nil,g))
 local d=grant(p,a,"public-read","https://example.com/a",nil,"domain");assert(p:begin(b,"public-read","https://example.com/b",nil,d))
 local req=assert(p:request(a,"download","https://example.com/a","file-a"));assert(not p:decide(req.id,"domain"))
end)
check("invalid URLs rejected including private/loopback credentials and encoded paths",function()
 for _,u in ipairs({"http://example.com/","https://127.0.0.1/","https://[::1]/","https://localhost/","https://foo.local/","https://user@example.com/","https://example.com:443/","https://example.com/a?token=x","https://example.com/%2e%2e/x","https://example.com/../x","file:///a","https://example.com/secret"}) do assert(not S.url(u),u) end
 eq(assert(S.url("https://EXAMPLE.com/data")).domain,"example.com")
end)
check("concurrent scope revocation invalidates before callbacks; reset and chat deletion",function()
 local s,p,a,b=setup();s:setSetting("URLConnection",true); local g=grant(p,a,"public-read","https://example.com/a",nil,"domain");local hits=0;local t1,t2
 t1=assert(p:begin(a,"public-read","https://example.com/a",nil,g,function()hits+=1;assert(not p:valid(t1));assert(not p:begin(a,"public-read","https://example.com/a",nil,g))end))
 t2=assert(p:begin(b,"public-read","https://example.com/b",nil,g,function()hits+=1;assert(not p:valid(t2))end))
 p:revoke(g);eq(hits,2);eq(next(p.active),nil)
 g=grant(p,a,"public-read","https://example.com/a",nil,"chat");t1=assert(p:begin(a,"public-read","https://example.com/a",nil,g));s:setSetting("URLConnection",false);p:revalidate();assert(not p:valid(t1))
end)
check("danger double confirmation and immediate reset; preferences migrate with no grants",function()
 local s,p,a=setup();assert(not p.danger);p:dangerConfirm();assert(not p.danger);p:dangerConfirm();assert(p.danger);p:dangerConfirm();assert(not p.danger)
 local bundle=assert(Persistence.serialize(s));local manifest=assert(Json.decode(bundle.manifest,131072));manifest.settings.URLConnection=nil;manifest.settings.AllowAI=nil
 bundle.manifest=assert(Json.encode(manifest));local old=assert(Persistence.restore(bundle));eq(old.settings.URLConnection,false);eq(old.settings.AllowAI,true);eq(next(S.new(old,opts).grants),nil)
end)
check("native Sandbox controls and red Danger Zone, disable AI revokes active request, cleanup",function()
 local m=Mock.new();local f=Fixture.new();local a=assert(Arcsen._new(m.env,m.parent,{provider=f.config}));assert(a:open());assert(a:newChat())
 assert(a:updateDraft("hello"));assert(a:submit());assert(a:setSetting("AllowAI",false));eq(a.engine.active,0);f:success(1,"late");eq(#a.state:active().messages,1)
 a.view:toggleSettings();local v=a.view;v.settingFields.DangerZone.Activated:Fire();local root=v.toolPanel.root
 root:FindFirstChild("DangerConfirm").Activated:Fire();assert(not a.sandbox.danger);root:FindFirstChild("DangerConfirm").Activated:Fire();assert(a.sandbox.danger)
 root:FindFirstChild("DangerRows").Activated:Fire();eq(a:getSettings().InspectionRows,20)
 assert(a:close());assert(not a.sandbox.danger);a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end)
print("M7A RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
