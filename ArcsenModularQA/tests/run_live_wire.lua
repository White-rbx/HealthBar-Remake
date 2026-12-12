-- Exact client bridge with deterministic RemoteEvent, time and approval doubles.
local liveWire=require("./LiveWireTest")
local Mock=require("./MockNative")
local pass,fail=0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local SESSION="00000000-0000-4000-8000-000000000001"
local NONCE="00000000-0000-4000-8000-000000000002"
local function make(mode)
    local m=Mock.new();local approved=true;local sends={}
    local event=m.parent.Activated
    local wire={OnClientEvent=event}
    function wire:FireServer(op,a,b,c)
        table.insert(sends,{op,a,b,c})
        if op=="discover" and mode~="timeout" then
            if mode=="denied" then event:Fire("catalog",a,"",{ok=false,code="LIVE_DISABLED"})
            else event:Fire("catalog","wrong-nonce",SESSION,{ok=true,ttlSeconds=30});event:Fire("catalog",a,SESSION,{ok=true,ttlSeconds=30,models={}}) end
        end
    end
    local b,c=liveWire(wire,{nonce=function()return NONCE end,approved=function()return approved end,now=m.env.now,wait=function(s)m:advance(s)end,after=m.env.after})
    return b,c,m,event,sends,function()approved=false end
end
check("live remote catalogue timeout and denial fail closed without request or listener leak",function()
    local b,why,m,_,s=make("timeout");eq(b,nil);eq(why,"UNAVAILABLE");eq(#s,1);eq(m:count(),0)
    b,why,m,_,s=make("denied");eq(b,nil);eq(why,"LIVE_DISABLED");eq(#s,1);eq(m:count(),0)
end)
check("nonce/session ownership, nonblocking send and one accepted terminal callback",function()
    local b,c,m,event,s=make();assert(b and c);local success,failures=0,0
    local cancel=b.send({requestId="request-1"},{success=function(r,u)eq(r.text,"ok");eq(u.totalTokens,5);success+=1 end,failure=function()failures+=1 end})
    eq(s[2][1],"request");eq(s[2][2],SESSION)
    event:Fire("result","wrong","request-1",{ok=true,response={text="bad"}});eq(success,0)
    event:Fire("result",SESSION,"request-2",{ok=true,response={text="bad"}});eq(success,0)
    event:Fire("result",SESSION,"request-1",{ok=true,response={text="ok"},usage={totalTokens=5}})
    event:Fire("result",SESSION,"request-1",{ok=true,response={text="late"}});eq(success,1);eq(failures,0)
    cancel();eq(#s,2);b.destroy();eq(m:count(),0);eq(m:timerCount(),0)
end)
check("cancel and dispose are idempotent; late result suppressed; retry fresh ID",function()
    local b,_,m,event,s=make();local success=0
    local cb={success=function()success+=1 end,failure=function()error("unexpected")end}
    local cancel=b.send({requestId="request-1"},cb);cancel();cancel();eq(s[3][1],"cancel")
    event:Fire("result",SESSION,"request-1",{ok=true,response={}});eq(success,0)
    b.send({requestId="request-2"},cb);event:Fire("result",SESSION,"request-2",{ok=true,response={}});eq(success,1)
    b.destroy();b.destroy();eq(m:count(),0);eq(m:timerCount(),0)
end)
check("session revocation, approval change and expiry stop pending work",function()
    local b,_,m,event,s=make();local code=nil
    b.send({requestId="request-1"},{success=function()error("unexpected")end,failure=function(c)code=c end})
    event:Fire("revoked",SESSION,"",{});eq(code,"SESSION_EXPIRED");eq(s[3][1],"cancel")
    assert(not b.authorize());b.destroy();eq(m:count(),0);eq(m:timerCount(),0)
    local revoke;b,_,m,event,s,revoke=make();revoke();assert(not b.authorize());b.revoke();b.destroy();eq(m:count(),0)
    b,_,m,event,s=make();b.send({requestId="request-3"},{success=function()error("unexpected")end,failure=function(c)code=c end})
    m:advance(30.1);eq(code,"SESSION_EXPIRED");assert(not b.authorize());b.destroy();eq(m:timerCount(),0);eq(m:count(),0)
end)
print("LIVE WIRE DOUBLE RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
