-- Actual server Script source in a lexical native API double; no provider/network.
local run=require("./ServerRelayTest")
local Json=require("../src/Core/Json")
local pass,fail=0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local GUID="00000000-0000-4000-8000-000000000001"
local NONCE="00000000-0000-4000-8000-000000000002"
local function boot(disable)
    local api={calls={},events={},clock=1,listeners=0,secretCalls=0}
    local function signal()
        local callbacks={}
        local s={}
        function s:Connect(fn)
            local c={active=true};api.listeners+=1
            function c:Disconnect()if self.active then self.active=false;api.listeners-=1 end end
            table.insert(callbacks,{f=fn,c=c});return c
        end
        function s:Fire(...)for _,v in ipairs(table.clone(callbacks))do if v.c.active then v.f(...)end end end
        return s
    end
    local attrs={LiveEnabled=true,GuardianConsentConfirmed=true,BillingApproved=true,ApprovedUniverseId=1,ApprovedPlaceId=2,AuthorizedTesterId=100,BackendOrigin="https://qa.example.invalid"}
    if disable then attrs[disable]=false end
    local as={}
    api.script={Destroying=signal()}
    function api.script:GetAttribute(k)return attrs[k]end
    function api.script:GetAttributeChangedSignal(k)as[k]=as[k] or signal();return as[k]end
    function api.set(k,v)attrs[k]=v;if as[k] then as[k]:Fire()end end
    local players={PlayerRemoving=signal()};local player={UserId=100,Parent=players};local stranger={UserId=200,Parent=players};api.player=player;api.stranger=stranger
    local rep={};function rep:FindFirstChild()if api.folder and api.folder.Parent==self then return api.folder end end
    api.Instance={new=function(kind)
        local v={ClassName=kind,Dead=false}
        function v:Destroy()self.Dead=true;self.Parent=nil end
        if kind=="Folder" then api.folder=v
        else api.wire=v;v.OnServerEvent=signal()
            function v:FireClient(p,...)table.insert(api.events,{player=p,args={...}})end
        end
        return v
    end}
    local http={}
    function http:GetSecret(k)eq(k,"ARCSEN_QA_RELAY_TOKEN");api.secretCalls+=1;return "synthetic-relay-secret" end
    function http:GenerateGUID()return GUID end
    function http:JSONEncode(t)return assert(Json.encode(t))end
    function http:JSONDecode(t)return assert(Json.decode(t))end
    function http:RequestAsync(req)
        table.insert(api.calls,req)
        eq(req.Headers["X-Arcsen-Relay-Token"],"synthetic-relay-secret")
        eq(req.Headers["X-Arcsen-Subject"],"100")
        if api.hook then api.hook(req) end
        local value
        if req.Method=="GET" then value={ok=true,models={{id="openai:gpt-5.4-mini",model="gpt-5.4-mini",format="openai-chat"}},ttlSeconds=300,maxConcurrent=1}
        else value={ok=true,response={choices={{finish_reason="stop",message={role="assistant",content="synthetic"}}}},usage={totalTokens=10}} end
        return {Success=true,StatusCode=200,Body=assert(Json.encode(value))}
    end
    local services={RunService={IsServer=function()return true end},Players=players,ReplicatedStorage=rep,HttpService=http}
    api.game={GameId=1,PlaceId=2,GetService=function(_,n)return assert(services[n])end};api.os={clock=function()return api.clock end};api.warn=function()end
    run(api)
    function api:discover(p)self.wire.OnServerEvent:Fire(p or self.player,"discover",NONCE)end
    function api:req(id,p,body)
        local envelope=body or {requestId=id,format="openai-chat",model="gpt-5.4-mini",body={model="gpt-5.4-mini"}}
        self.wire.OnServerEvent:Fire(p or self.player,"request",GUID,id,envelope)
    end
    return api
end
check("server denies disabled, guardian/billing absent and mismatched place before secret or network",function()
    for _,field in ipairs({"LiveEnabled","GuardianConsentConfirmed","BillingApproved","ApprovedPlaceId"})do
        local a=boot(field);eq(a.secretCalls,0);eq(#a.calls,0);eq(a.wire,nil)
    end
end)
check("authorized Roblox identity only; catalogue and request route, no client subject override",function()
    local a=boot();a:discover(a.stranger);eq(#a.calls,0);a:discover();eq(#a.calls,1)
    local first=a.events[1];eq(first.player,a.player);eq(first.args[1],"catalog");eq(first.args[3],GUID)
    a:req("request-1",a.stranger);eq(#a.calls,1)
    a:req("request-1");eq(#a.calls,2);local body=assert(Json.decode(a.calls[2].Body));eq(body.session,GUID);eq(body.requestId,"request-1")
    eq(a.events[2].args[1],"result");eq(a.events[2].args[4].usage.totalTokens,10)
    a.script.Destroying:Fire();assert(a.folder.Dead)
end)
check("relay rejects forged format/model, extra fields, replay, stale session IDs",function()
    local a=boot();a:discover()
    a:req("request-1",nil,{requestId="request-1",format="other",model="any",body={}});eq(#a.calls,1)
    a.clock+=1;a:req("request-2",nil,{requestId="request-2",format="openai-chat",model="gpt-5.4-mini",subject=200,body={}});eq(#a.calls,1)
    a.clock+=1;a:req("request-3");eq(#a.calls,2);a.clock+=1;a:req("request-3");eq(#a.calls,2);eq(a.events[#a.events].args[4].code,"DUPLICATE_REQUEST")
    a.clock+=301;a:req("request-4");eq(#a.calls,2);eq(a.events[#a.events].args[4].code,"SESSION_EXPIRED")
    a.script.Destroying:Fire()
end)
check("in-flight cancellation suppresses result, retains concurrency slot and rejects overlapping request",function()
    local a=boot();a:discover()
    a.hook=function(req)
        if req.Method=="POST" then
            a.wire.OnServerEvent:Fire(a.player,"cancel",GUID,"request-1")
            a:req("request-2")
        end
    end
    a:req("request-1");eq(#a.calls,2);eq(#a.events,2);eq(a.events[2].args[3],"request-2");eq(a.events[2].args[4].code,"BUSY")
    a.hook=nil;a.clock+=1;a:req("request-3");eq(#a.calls,3);eq(a.events[3].args[4].ok,true)
    a.script.Destroying:Fire()
end)
check("server configuration revocation suppresses late result and further HTTP",function()
    local a=boot();a:discover()
    a.hook=function(req)if req.Method=="POST" then a.set("LiveEnabled",false) end end
    a:req("request-1");eq(#a.calls,2);eq(#a.events,2);eq(a.events[2].args[1],"revoked")
    a:discover();a:req("request-2");eq(#a.calls,2);a.script.Destroying:Fire()
end)
print("SERVER RELAY DOUBLE RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
