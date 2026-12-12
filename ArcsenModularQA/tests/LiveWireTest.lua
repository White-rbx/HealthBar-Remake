-- Additional bundle glue; not a new application module. Standard Roblox remote only.
-- The server must independently authenticate the player and enforce its own budgets.
local function liveWire(wire,env)
    local bridge={pending={},alive=true,session=nil,expires=0}
    local nonce=env.nonce()
    local catalog,diagnostic,expireCancel
    local destroyed=false
    local function fire(...)
        local ok=pcall(wire.FireServer,wire,...)
        return ok
    end
    function bridge.authorize(_metadata)
        if not bridge.alive or not env.approved() then return false,"LIVE_DISABLED" end
        if not bridge.session or env.now()>=bridge.expires then return false,"SESSION_EXPIRED" end
        return true
    end
    local function invalidate(code,notify)
        if expireCancel then pcall(expireCancel);expireCancel=nil end
        if not bridge.alive then return end
        bridge.alive=false
        local pending=bridge.pending;bridge.pending={}
        for id,callbacks in pairs(pending) do
            if bridge.session then fire("cancel",bridge.session,id) end
            if notify then pcall(callbacks.failure,code) end
        end
        if notify and bridge.onRevoked then pcall(bridge.onRevoked) end
    end
    local connected,connection=pcall(function()
        return wire.OnClientEvent:Connect(function(kind,a,b,result)
            if not bridge.alive then return end
            if kind=="catalog" and a==nonce and not catalog and not diagnostic then
                if type(result)~="table" or result.ok~=true then diagnostic=type(result)=="table" and result.code or "INVALID_RESPONSE";return end
                if type(b)~="string" or #b~=36 or not b:match("^[%x%-]+$") or type(result.ttlSeconds)~="number" or result.ttlSeconds%1~=0 or result.ttlSeconds<30 or result.ttlSeconds>300 then diagnostic="INVALID_RESPONSE";return end
                bridge.session=b; bridge.expires=env.now()+result.ttlSeconds;catalog=result
            elseif kind=="result" and a==bridge.session and type(b)=="string" then
                local callbacks=bridge.pending[b]
                if not callbacks then return end
                local allowed,code=bridge.authorize()
                bridge.pending[b]=nil
                if not allowed then callbacks.failure(code)
                elseif type(result)~="table" then callbacks.failure("INVALID_RESPONSE")
                elseif result.ok~=true then callbacks.failure(result.code)
                else callbacks.success(result.response,result.usage) end
            elseif kind=="revoked" and a==bridge.session then invalidate("SESSION_EXPIRED",true) end
        end)
    end)
    if not connected then return nil,"UNAVAILABLE" end
    function bridge.destroy()
        if destroyed then return end;destroyed=true
        invalidate("SESSION_EXPIRED",false)
        connection:Disconnect()
    end
    function bridge.revoke()
        invalidate("SESSION_EXPIRED",true)
    end
    if not env.approved() or not fire("discover",nonce) then bridge.destroy();return nil,"UNAVAILABLE" end
    local deadline=env.now()+12
    for _=1,240 do
        if catalog or diagnostic or not env.approved() or env.now()>=deadline then break end
        local waited=pcall(env.wait,.05);if not waited then bridge.destroy();return nil,"UNAVAILABLE" end
    end
    if not catalog or not env.approved() then bridge.destroy();return nil,diagnostic or "UNAVAILABLE" end
    if env.after then expireCancel=env.after(math.max(.001,bridge.expires-env.now()),function()
        expireCancel=nil;bridge.revoke()
    end) end
    function bridge.send(envelope,callbacks)
        local allowed,why=bridge.authorize()
        if not allowed then callbacks.failure(why);return function()end end
        local id=envelope.requestId
        if type(id)~="string" or bridge.pending[id] or next(bridge.pending) then callbacks.failure("BUSY");return function()end end
        bridge.pending[id]=callbacks
        if not fire("request",bridge.session,id,envelope) then
            bridge.pending[id]=nil;callbacks.failure("TRANSPORT_ERROR")
        end
        return function()
            if bridge.pending[id]==callbacks then bridge.pending[id]=nil;fire("cancel",bridge.session,id) end
        end
    end
    return bridge,catalog
end
local function connectLive(root)
    local player=game:GetService("Players").LocalPlayer
    local service=game:GetService("ReplicatedStorage")
    local folder=service:FindFirstChild("ArcsenPrivateQARelay")
    local wire=folder and folder:FindFirstChild("Wire")
    if not player or not wire or not wire:IsA("RemoteEvent") then return nil,"UNAVAILABLE" end
    local function approved()
        local pg=player:FindFirstChildOfClass("PlayerGui")
        return pg~=nil and root:IsDescendantOf(pg) and root:GetAttribute("PrivateQAApproved")==true and root:GetAttribute("PrivateQALiveApproved")==true
            and root:GetAttribute("ProviderMode")=="Live" and game:GetService("Players").LocalPlayer==player and wire.Parent==folder and folder.Parent==service
    end
    local HttpService=game:GetService("HttpService")
    local bridge,catalog=liveWire(wire,{nonce=function()return HttpService:GenerateGUID(false)end,approved=approved,now=os.clock,wait=task.wait,after=function(seconds,fn)
        local fired=false
        local thread=task.delay(seconds,function() fired=true;fn() end)
        return function() if not fired then fired=true;pcall(task.cancel,thread) end end
    end})
    if not bridge then return nil,catalog end
    bridge.account=function()
        if bridge.authorize() then return "qa-roblox:"..tostring(player.UserId) end
        return nil
    end
    return bridge,catalog
end
local function startLive(Arcsen,Controller,host,root)
    local connected,bridge,catalog=pcall(connectLive,root)
    if not connected or not bridge then return nil,"QA_LIVE_"..(connected and resolve("src:Provider").errorCode(catalog) or "UNAVAILABLE"),{} end
    local built,cfg,why=pcall(resolve("src:ProviderAdapters").createLive,catalog,bridge)
    if not built or not cfg then bridge.destroy();return nil,"QA_LIVE_"..(built and resolve("src:Provider").errorCode(why) or "INVALID_REQUEST"),{} end
    local ok,app=pcall(Arcsen.mount,host,nil,{provider=cfg,settings={AINickname="Arcsen",UserNickname="QA",MascotEnabled=true,PetEnabled=true},
        memoryAccount=bridge.account,
        -- Memory.permit reaches this only after an explicit selection/decision
        -- and per-request validity check. The bridge transmits exact proof only
        -- from the engine's accepted request, never from this approval callback.
        memoryAuthorize=function(req)
            return bridge.authorize() and type(req)=="table" and req.provider=="private-qa-live"
                and type(req.requestId)=="string" and type(req.excerpts)=="table" and #req.excerpts>0
        end})
    if not ok or not app then bridge.destroy();return nil,"QA_LIVE_MOUNT_FAILED",{} end
    app.cleanup:add(bridge.destroy)
    bridge.onRevoked=function()
        app.engine.memory:invalidate()
        app:_status("LIVE · Session revoked. Reopen the approved host; no fixture substitution.")
    end
    local function revoke()
        if not bridge.authorize() then bridge.revoke() end
    end
    local opened,result=pcall(function()
        for _,name in ipairs({"PrivateQAApproved","PrivateQALiveApproved","ProviderMode"}) do app.cleanup:connect(root:GetAttributeChangedSignal(name),revoke) end
        return app:open()
    end)
    if not opened or result~=true then app:destroy();bridge.destroy();return nil,"QA_LIVE_MOUNT_FAILED",{} end
    -- Existing controller methods and cleanup are reused; no fixture seed.
    return setmetatable({app=app,closed=false,live=true},Controller),nil,{}
end

return liveWire
