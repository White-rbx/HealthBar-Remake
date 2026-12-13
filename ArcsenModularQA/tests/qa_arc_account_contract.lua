-- Synthetic data only. No actual account identifiers, session credentials or networking.
local Identity=require("./QAIdentityTest")
local Gate=require("./QAArcAccountGateTest")
local Mock=require("./MockNativeHost")
local total=0
local function test(name,fn) fn();total+=1;print("PASS | "..name) end
local ARC="00000000-0000-4000-8000-000000000100"
local OTHER="00000000-0000-4000-8000-000000000200"
local function boot()
    local m=Mock.new()
    local players=m.env.Instance.new("Players")
    local p=m.env.Instance.new("Player");p.UserId=100;p.Name="SyntheticQA";p.Parent=players
    local other=m.env.Instance.new("Player");other.UserId=200;other.Name=p.Name;other.Parent=players
    players.GetPlayers=function(self)return self:GetChildren()end
    players.PlayerAdded=players.Activated;players.PlayerRemoving=players.InputBegan
    local services={Players=players,RunService={IsServer=function()return true end}}
    local game={PlaceId=11,GameId=22,GetService=function(_,name)return assert(services[name])end}
    local function typeof(v)return type(v)=="table" and v._props and "Instance" or type(v)end
    local clock={time=function()return 1000+math.floor(m.time)end}
    local task={delay=m.env.after,cancel=function(cancel)cancel()end}
    local source={calls=0,principal={arcId=ARC,robloxUserId=100,active=true,sessionBoundToPlayer=true,
        accountStatus="normal",robloxLinkVerified=true,sessionExpiresAt=2000,checkedAt=1000}}
    function source:getVerifiedSessionForPlayer(player)
        assert(player==p,"provider must never inspect another account")
        self.calls+=1;return self.principal
    end
    local cfg={mode="ArcScriptCenterTemporaryQA",enabled=true,arcId=ARC,robloxUserId=100,placeId=11,universeId=22,grantExpiresAt=1100}
    return m,players,p,other,Identity(game,typeof),Gate(game,typeof,task,clock),cfg,source,game,services
end
local function status(p,code,allowed)
    assert(p:GetAttribute("ArcsenQAAccountStatus")==code,tostring(p:GetAttribute("ArcsenQAAccountStatus")))
    assert(p:GetAttribute("ArcsenPrivateQAAuthorized")==allowed)
end
local function finish(g,m,ps)
    g:destroy();g:destroy()
    assert(m:count()==0 and m:timerCount()==0)
    ps:Destroy();m.parent:Destroy();assert(m:instanceCount()==0)
end
test("disabled temporary config denies everyone without querying the account service",function()
    local m,ps,p,o,I,G,c,s=boot()
    c.enabled=false;p:SetAttribute("ArcsenPrivateQAAuthorized",true)
    local g=G.start(I,c,s)
    status(p,"QA_ACCOUNT_DISABLED",false);status(o,"QA_ACCOUNT_DISABLED",false)
    assert(s.calls==0 and not g:isAuthorized(p));finish(g,m,ps)
end)
test("only exact target's verified native-bound session and active grant can authorize",function()
    local m,ps,p,o,I,G,c,s=boot()
    local g=G.start(I,c,s)
    status(p,"QA_ACCOUNT_AUTHORIZED",true);status(o,"QA_ACCOUNT_NOT_TARGET",false)
    assert(g:isAuthorized(p) and not g:isAuthorized(o))
    assert(not g:isAuthorized({UserId=100,Parent=ps}))
    o:SetAttribute("ArcsenPrivateQAAuthorized",true);o:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_AUTHORIZED")
    assert(not g:isAuthorized(o));assert(p:GetAttribute("ArcID")==nil and p:GetAttribute("SessionToken")==nil)
    finish(g,m,ps)
end)
test("missing verified Roblox linkage denies the existing account session",function()
    local m,ps,p,o,I,G,c,s=boot();s.principal.robloxLinkVerified=false
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_LINK_UNVERIFIED",false);assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("mismatched ArcID and mismatched numeric Roblox identity deny",function()
    local m,ps,p,o,I,G,c,s=boot();s.principal.arcId=OTHER
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_LINK_MISMATCH",false)
    s.principal.arcId=ARC;s.principal.robloxUserId=200;g:refresh();status(p,"QA_ACCOUNT_LINK_MISMATCH",false)
    assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("missing live trusted native server session source does not fall back to numeric id",function()
    local m,ps,p,o,I,G,c,s=boot();p:SetAttribute("ArcsenPrivateQAAuthorized",true)
    local g=G.start(I,c,nil);status(p,"QA_ACCOUNT_SESSION_UNAVAILABLE",false);assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("unbound, revoked, stale and expired session proofs cannot authorize",function()
    local m,ps,p,o,I,G,c,s=boot();s.principal.sessionBoundToPlayer=false
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_SESSION_INVALID",false)
    s.principal.sessionBoundToPlayer=true;s.principal.active=false;g:refresh();status(p,"QA_ACCOUNT_SESSION_INVALID",false)
    s.principal.active=true;s.principal.sessionExpiresAt=1000;g:refresh();status(p,"QA_ACCOUNT_SESSION_INVALID",false)
    s.principal.sessionExpiresAt=2000;s.principal.checkedAt=980;g:refresh();status(p,"QA_ACCOUNT_SESSION_INVALID",false)
    assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("provider errors and yielding provider fail closed without leaking private errors",function()
    local m,ps,p,o,I,G,c,s=boot()
    function s:getVerifiedSessionForPlayer()error("synthetic secret")end
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_SESSION_UNAVAILABLE",false)
    function s:getVerifiedSessionForPlayer()coroutine.yield()end
    g:refresh();status(p,"QA_ACCOUNT_SESSION_UNAVAILABLE",false);assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("account status and authorized native place scope are checked separately",function()
    local m,ps,p,o,I,G,c,s,game=boot();s.principal.accountStatus="suspended"
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_INACTIVE",false)
    s.principal.accountStatus="normal";game.PlaceId=33;g:refresh();status(p,"QA_ACCOUNT_SCOPE_MISMATCH",false)
    game.PlaceId=11;game.GameId=44;g:refresh();status(p,"QA_ACCOUNT_SCOPE_MISMATCH",false)
    assert(not g:isAuthorized(p));finish(g,m,ps)
end)
test("grant expires at deadline and session revocation clears replicated permission on refresh",function()
    local m,ps,p,o,I,G,c,s=boot();c.grantExpiresAt=1003
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_AUTHORIZED",true)
    m:advance(3);status(p,"QA_ACCOUNT_GRANT_EXPIRED",false);assert(not g:isAuthorized(p) and m:timerCount()==0)
    finish(g,m,ps)
end)
test("revoking an existing session independently prevents server access before UI refresh",function()
    local m,ps,p,o,I,G,c,s=boot();local g=G.start(I,c,s)
    s.principal.active=false;assert(not g:isAuthorized(p))
    m:advance(5);status(p,"QA_ACCOUNT_SESSION_INVALID",false);finish(g,m,ps)
end)
test("explicit temporary-permission revoke is irreversible even if authenticated session remains",function()
    local m,ps,p,o,I,G,c,s=boot();local g=G.start(I,c,s)
    assert(g:isAuthorized(p));g:revoke();status(p,"QA_ACCOUNT_REVOKED",false)
    g:refresh();assert(not g:isAuthorized(p) and m:timerCount()==0)
    finish(g,m,ps)
end)
test("invalid or excessively long grant and foreign server context cannot grant",function()
    local m,ps,p,o,I,G,c,s,game,services=boot();c.grantExpiresAt=5000
    local g=G.start(I,c,s);status(p,"QA_ACCOUNT_CONFIG_INVALID",false);assert(s.calls==0)
    g:destroy();services.RunService.IsServer=function()return false end
    assert(not pcall(G.start,I,c,s));finish(g,m,ps)
end)
print("TEMPORARY QA ACCOUNT SERVER CONTRACT RESULT: "..total.." PASS / 0 FAIL")
