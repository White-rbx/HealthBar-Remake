return function(api)
local game,script,Instance,os,warn=api.game,api.script,api.Instance,api.os,api.warn
-- Optional server-only Script. Import under ServerScriptService, disabled by default.
-- No provider keys, endpoint selection by client, production deployment or privileged APIs.
local RunService=game:GetService("RunService")
if not RunService:IsServer() then return end
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local HttpService=game:GetService("HttpService")
local function int(v,min,max) return type(v)=="number" and v%1==0 and v>=min and v<=max end
local function enabled()
    return script:GetAttribute("LiveEnabled")==true and script:GetAttribute("GuardianConsentConfirmed")==true
        and script:GetAttribute("BillingApproved")==true
        and int(script:GetAttribute("ApprovedUniverseId"),1,1e15) and game.GameId==script:GetAttribute("ApprovedUniverseId")
        and int(script:GetAttribute("ApprovedPlaceId"),1,1e15) and game.PlaceId==script:GetAttribute("ApprovedPlaceId")
        and int(script:GetAttribute("AuthorizedTesterId"),1,1e15)
end
local origin=script:GetAttribute("BackendOrigin")
if not enabled() or type(origin)~="string" or #origin>253 or not origin:match("^https://[a-zA-Z0-9][a-zA-Z0-9%.%-]+%.%a%a+$") or origin:find("..",1,true) then
    warn("Arcsen QA server: LIVE_DISABLED");return
end
local ok,secret=pcall(function()return HttpService:GetSecret("ARCSEN_QA_RELAY_TOKEN")end)
if not ok or not secret then warn("Arcsen QA server: SECRET_UNAVAILABLE");return end
if ReplicatedStorage:FindFirstChild("ArcsenPrivateQARelay") then warn("Arcsen QA server: RELAY_ALREADY_EXISTS");return end
local folder=Instance.new("Folder");folder.Name="ArcsenPrivateQARelay"
local wire=Instance.new("RemoteEvent");wire.Name="Wire";wire.Parent=folder
local sessions,jobs,discovering,nextDiscover={},{},{},{}
local closed=false
local codes={LIVE_DISABLED=true,MODEL_UNAVAILABLE=true,SESSION_EXPIRED=true,DUPLICATE_REQUEST=true,UNAVAILABLE=true,QUOTA=true,COST_LIMIT=true,
    RATE_LIMIT=true,DENIED=true,TRANSPORT_ERROR=true,TIMEOUT=true,INVALID_RESPONSE=true,INCOMPLETE_RESPONSE=true,INVALID_REQUEST=true,
    CONTEXT_TOO_LARGE=true,BUSY=true,REFUSAL=true,MEMORY_REVOKED=true,UNSUPPORTED_REASONING=true}
local function failure(code) return {ok=false,code=codes[code] and code or "TRANSPORT_ERROR"} end
local function authorized(player) return not closed and enabled() and player.Parent==Players and player.UserId==script:GetAttribute("AuthorizedTesterId") end
local function guid(s) return type(s)=="string" and #s==36 and s:match("^[%x%-]+$")~=nil end
local function requestId(s) return type(s)=="string" and #s<=20 and s:match("^request%-[1-9]%d*$")~=nil end
local function send(player,...)
    if player.Parent==Players and not closed then pcall(wire.FireClient,wire,player,...) end
end
local function bounded(v,depth,budget)
    local t=type(v)
    if t=="string" then budget.bytes+=#v;return budget.bytes<=196608 and utf8.len(v)~=nil end
    if t=="boolean" or t=="nil" then return true end
    if t=="number" then return v==v and math.abs(v)<=1e15 end
    if t~="table" or depth>12 then return false end
    for k,x in pairs(v) do
        budget.nodes+=1
        if budget.nodes>12000 or not bounded(k,depth+1,budget) or not bounded(x,depth+1,budget) then return false end
    end
    return true
end
local function backend(player,path,body)
    if not authorized(player) then return failure("LIVE_DISABLED") end
    local req={Url=origin..path,Method=body and "POST" or "GET",Headers={
        ["Accept"]="application/json",["X-Arcsen-Relay-Token"]=secret,["X-Arcsen-Subject"]=tostring(player.UserId)}}
    if body then
        local encodedOK,encoded=pcall(HttpService.JSONEncode,HttpService,body)
        if not encodedOK or #encoded>196608 then return failure("CONTEXT_TOO_LARGE") end
        req.Body=encoded;req.Headers["Content-Type"]="application/json"
    end
    local success,res=pcall(HttpService.RequestAsync,HttpService,req)
    if not success or type(res)~="table" or type(res.Body)~="string" or #res.Body>524288 then return failure("TRANSPORT_ERROR") end
    local parsed,value=pcall(HttpService.JSONDecode,HttpService,res.Body)
    if not parsed or type(value)~="table" or not bounded(value,0,{bytes=0,nodes=0}) then return failure("INVALID_RESPONSE") end
    if not res.Success or value.ok~=true then return failure(value.code or (res.StatusCode==429 and "RATE_LIMIT" or "UNAVAILABLE")) end
    return value
end
local con
con=wire.OnServerEvent:Connect(function(player,op,a,b,body)
    if not authorized(player) then return end
    local uid=player.UserId
    if op=="discover" then
        if not guid(a) then return end
        if discovering[uid] or jobs[uid] or os.clock()<(nextDiscover[uid] or 0) then send(player,"catalog",a,"",failure("BUSY"));return end
        discovering[uid]=true;nextDiscover[uid]=os.clock()+10
        local result=backend(player,"/v1/catalog")
        discovering[uid]=nil
        if not authorized(player) then return end
        if result.ok~=true then send(player,"catalog",a,"",failure(result.code));return end
        if type(result.models)~="table" or #result.models<1 or #result.models>2 or not int(result.ttlSeconds,30,300) or result.maxConcurrent~=1 then
            send(player,"catalog",a,"",failure("INVALID_RESPONSE"));return
        end
        local modelSet={}
        for _,m in ipairs(result.models) do
            if type(m)~="table" or m.format~="openai-chat" or (m.model~="gpt-5.4-mini" and m.model~="gpt-5.4-nano") or m.id~="openai:"..m.model then
                send(player,"catalog",a,"",failure("MODEL_UNAVAILABLE"));return
            end
            modelSet[m.model]=true
        end
        local session={id=HttpService:GenerateGUID(false),expires=os.clock()+result.ttlSeconds,models=modelSet,seen={},count=0,player=player,last=0}
        sessions[uid]=session
        send(player,"catalog",a,session.id,result)
        return
    end
    local s=sessions[uid]
    if not s or s.player~=player or a~=s.id or not requestId(b) then return end
    if op=="cancel" then
        local job=jobs[uid]
        if job and job.s==s and job.id==b then job.cancelled=true end
        return
    end
    if op~="request" then return end
    local function fail(code) send(player,"result",s.id,b,failure(code)) end
    if os.clock()>=s.expires then fail("SESSION_EXPIRED");return end
    if jobs[uid] or os.clock()-s.last<.25 and s.count>0 then fail("BUSY");return end
    if s.seen[b] then fail("DUPLICATE_REQUEST");return end
    if s.count>=30 then fail("COST_LIMIT");return end
    s.last=os.clock();s.count+=1;s.seen[b]=true
    if type(body)~="table" or not bounded(body,0,{bytes=0,nodes=0}) or body.requestId~=b or body.format~="openai-chat" or not s.models[body.model] or type(body.body)~="table" then fail("INVALID_REQUEST");return end
    for k in pairs(body) do if k~="requestId" and k~="format" and k~="model" and k~="body" and k~="memory" then fail("INVALID_REQUEST");return end end
    -- Identity and session come from the Roblox server, not from client JSON.
    local envelope={session=s.id,requestId=b,format=body.format,model=body.model,body=body.body,memory=body.memory}
    local job={s=s,id=b,cancelled=false};jobs[uid]=job
    local result=backend(player,"/v1/chat",envelope)
    if jobs[uid]==job then jobs[uid]=nil end
    if not job.cancelled and sessions[uid]==s and authorized(player) and os.clock()<s.expires then
        if result.ok==true then send(player,"result",s.id,b,{ok=true,response=result.response,usage=result.usage})
        else fail(result.code) end
    end
    -- RequestAsync cannot abort an upstream request already accepted; cancelled
    -- results are suppressed and the in-flight slot stays occupied until return.
end)
folder.Parent=ReplicatedStorage
local removing=Players.PlayerRemoving:Connect(function(p)
    local uid=p.UserId; sessions[uid]=nil;nextDiscover[uid]=nil
    if jobs[uid] then jobs[uid].cancelled=true end
end)
local attrConnections={}
local function revoke()
    -- Any configuration change invalidates existing sessions. Reimport/restart
    -- for a new approved backend origin or identity.
    for uid,s in pairs(sessions) do
        send(s.player,"revoked",s.id,"",failure("SESSION_EXPIRED"))
        if jobs[uid] then jobs[uid].cancelled=true end
    end
    table.clear(sessions)
end
for _,attr in ipairs({"LiveEnabled","GuardianConsentConfirmed","BillingApproved","AuthorizedTesterId","ApprovedUniverseId","ApprovedPlaceId","BackendOrigin"}) do
    table.insert(attrConnections,script:GetAttributeChangedSignal(attr):Connect(function()
        revoke()
        if attr=="BackendOrigin" or attr=="AuthorizedTesterId" or attr=="ApprovedUniverseId" or attr=="ApprovedPlaceId" then closed=true;folder:Destroy() end
    end))
end
script.Destroying:Connect(function()
    revoke();closed=true;con:Disconnect();removing:Disconnect()
    for _,c in ipairs(attrConnections) do c:Disconnect() end
    folder:Destroy()
end)

end
