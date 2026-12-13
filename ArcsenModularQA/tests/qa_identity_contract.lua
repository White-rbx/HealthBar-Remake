local Identity=require("./QAIdentityTest")
local Mock=require("./MockNativeHost")
local count=0
local function check(n,f) f();count+=1;print("PASS | "..n) end
local function boot()
    local m=Mock.new()
    local players=m.env.Instance.new("Players")
    local p1=m.env.Instance.new("Player");p1.UserId=100;p1.Name="SyntheticOwner";p1.Parent=players
    local p2=m.env.Instance.new("Player");p2.UserId=200;p2.Name="SyntheticOwner";p2.Parent=players
    players.PlayerAdded=players.Activated;players.PlayerRemoving=players.InputBegan
    local services={Players=players,RunService={IsServer=function() return true end}}
    -- Native Player collection double
    players.GetPlayers=function(self) return self:GetChildren() end
    local game={GetService=function(_,name) return assert(services[name]) end}
    local function typeof(v) return type(v)=="table" and v._props and "Instance" or type(v) end
    return Identity(game,typeof),m,players,p1,p2,services
end
local function clean(a,m,players) a:destroy();assert(m:count()==0);players:Destroy();m.parent:Destroy();assert(m:instanceCount()==0) end
check("PRIVATE default deny and numeric allowlist, not username",function()
    local I,m,ps,p1,p2=boot();local a=I.start({})
    assert(not a:isAuthorized(p1) and p1:GetAttribute("ArcsenPrivateQAAuthorized")==false)
    assert(a:replaceAllowlist({[100]=true}));assert(a:isAuthorized(p1) and not a:isAuthorized(p2))
    assert(p1:GetAttribute("ArcsenPrivateQAAuthorized")==true and p2:GetAttribute("ArcsenPrivateQAAuthorized")==false)
    clean(a,m,ps)
end)
check("forged table and UI attribute do not grant protected server access",function()
    local I,m,ps,p1,p2=boot();local a=I.start({[100]=true})
    assert(not a:isAuthorized({UserId=100,Parent=ps}))
    p2:SetAttribute("ArcsenPrivateQAAuthorized",true);assert(not a:isAuthorized(p2))
    local foreign=m.env.Instance.new("Player");foreign.UserId=100;assert(not a:isAuthorized(foreign));foreign:Destroy()
    clean(a,m,ps)
end)
check("revocation, PlayerRemoving and server-only installation",function()
    local I,m,ps,p1,p2,services=boot();local a=I.start({[100]=true})
    assert(a:replaceAllowlist({}) and not a:isAuthorized(p1))
    assert(a:replaceAllowlist({[100]=true}));ps.PlayerRemoving:Fire(p1);assert(not a:isAuthorized(p1))
    a:destroy();services.RunService.IsServer=function() return false end
    assert(not pcall(I.start,{[100]=true}));clean(a,m,ps)
end)
check("invalid identity config fails atomically and copies caller data",function()
    local I,m,ps,p1,p2=boot();local source={[100]=true};local a=I.start(source);source[100]=nil
    assert(a:isAuthorized(p1))
    assert(not pcall(a.replaceAllowlist,a,{["100"]=true}));assert(a:isAuthorized(p1))
    clean(a,m,ps)
end)
print("PRIVATE IDENTITY CONTRACT RESULT: "..count.." PASS / 0 FAIL (server API double only)")
