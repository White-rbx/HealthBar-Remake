-- TEMPORARY ARCSEN ACCOUNT QA ONLY. ServerScriptService; never a LocalScript.
-- Consumes a trusted, already-authenticated server session source. It neither
-- logs in nor accepts a token, user-provided ArcID, client RemoteEvent or URL.
local Gate={}
local STATUS="ArcsenQAAccountStatus"
local MODE="ArcScriptCenterTemporaryQA"
local MAX_GRANT_SECONDS=3600
local MAX_PROOF_AGE=15
local REFRESH_SECONDS=5
local function positiveInteger(n)
    return type(n)=="number" and n>=1 and n<=9007199254740991 and n%1==0
end
local function arcIdShape(s)
    return type(s)=="string" and #s==36 and s:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")~=nil
end
local function policyConfig(cfg, now)
    if type(cfg)~="table" or getmetatable(cfg)~=nil or cfg.mode~=MODE then return nil,"QA_ACCOUNT_CONFIG_INVALID" end
    if cfg.enabled~=true then return nil,"QA_ACCOUNT_DISABLED" end
    local expires=cfg.grantExpiresAt
    if not arcIdShape(cfg.arcId) or not positiveInteger(cfg.robloxUserId)
        or not positiveInteger(cfg.placeId) or not positiveInteger(cfg.universeId)
        or not positiveInteger(expires) or expires<=now or expires>now+MAX_GRANT_SECONDS then
        return nil,"QA_ACCOUNT_CONFIG_INVALID"
    end
    return {arcId=string.lower(cfg.arcId),robloxUserId=cfg.robloxUserId,placeId=cfg.placeId,
        universeId=cfg.universeId,expiresAt=expires},nil
end
-- This must be a trusted server-only cached verifier for the actual Player.
-- A valid row or session on another device is not an authenticated native
-- player session. A yielding or failing resolver is denied.
local function snapshot(source, player)
    if type(source)~="table" or type(source.getVerifiedSessionForPlayer)~="function" then return nil end
    local co=coroutine.create(function() return source:getVerifiedSessionForPlayer(player) end)
    local ok,value=coroutine.resume(co)
    if coroutine.status(co)~="dead" then pcall(coroutine.close,co);return nil end
    if not ok or type(value)~="table" or getmetatable(value)~=nil then return nil end
    return value
end
function Gate.start(identityService, config, trustedSessionSource)
    assert(game:GetService("RunService"):IsServer(),"Server-only authorization")
    local players=game:GetService("Players")
    local policy,configCode=policyConfig(config,os.time())
    local identity=identityService.start({}) -- no fallback to the old numeric allowlist
    local leaving=setmetatable({}, {__mode="k"})
    local closed,revoked=false,false
    local timer=nil
    local connections={}
    local function isPlayer(player)
        return typeof(player)=="Instance" and player:IsA("Player") and player.Parent==players and not leaving[player]
    end
    local function evaluate(player)
        if closed or revoked then return false,"QA_ACCOUNT_REVOKED" end
        if not isPlayer(player) then return false,"QA_ACCOUNT_PLAYER_INVALID" end
        if not policy then return false,configCode end
        if game.PlaceId~=policy.placeId or game.GameId~=policy.universeId then return false,"QA_ACCOUNT_SCOPE_MISMATCH" end
        if player.UserId~=policy.robloxUserId then return false,"QA_ACCOUNT_NOT_TARGET" end
        local now=os.time()
        if now>=policy.expiresAt then return false,"QA_ACCOUNT_GRANT_EXPIRED" end
        local principal=snapshot(trustedSessionSource,player)
        if not principal then return false,"QA_ACCOUNT_SESSION_UNAVAILABLE" end
        if principal.active~=true or principal.sessionBoundToPlayer~=true
            or not positiveInteger(principal.sessionExpiresAt) or principal.sessionExpiresAt<=now
            or not positiveInteger(principal.checkedAt) or principal.checkedAt>now
            or now-principal.checkedAt>MAX_PROOF_AGE then return false,"QA_ACCOUNT_SESSION_INVALID" end
        if principal.accountStatus~="normal" then return false,"QA_ACCOUNT_INACTIVE" end
        if not arcIdShape(principal.arcId) or string.lower(principal.arcId)~=policy.arcId
            or principal.robloxUserId~=player.UserId then return false,"QA_ACCOUNT_LINK_MISMATCH" end
        if principal.robloxLinkVerified~=true then return false,"QA_ACCOUNT_LINK_UNVERIFIED" end
        return true,"QA_ACCOUNT_AUTHORIZED"
    end
    local function setStatus(player,code)
        -- A small fixed code only; never replicate identity, session data or errors.
        pcall(function() player:SetAttribute(STATUS,code) end)
    end
    local function refresh()
        if closed then return end
        local allowed={}
        for _,player in ipairs(players:GetPlayers()) do
            local ok,code=evaluate(player)
            setStatus(player,code)
            if ok then allowed[player.UserId]=true end
        end
        identity:replaceAllowlist(allowed)
    end
    local function cancelTimer()
        if timer~=nil then pcall(task.cancel,timer);timer=nil end
    end
    local function schedule()
        if closed or revoked or not policy then return end
        timer=task.delay(math.max(0,math.min(REFRESH_SECONDS,policy.expiresAt-os.time())),function()
            timer=nil;refresh()
            if not closed and not revoked and os.time()<policy.expiresAt then schedule() end
        end)
    end
    local function revoke()
        if closed or revoked then return end
        revoked=true;cancelTimer();refresh()
    end
    local function destroy()
        if closed then return end
        revoke();closed=true;cancelTimer()
        for _,c in ipairs(connections) do c:Disconnect() end
        table.clear(connections)
        identity:destroy()
        policy=nil;trustedSessionSource=nil
    end
    local ok=pcall(function()
        table.insert(connections,players.PlayerAdded:Connect(function(player) leaving[player]=nil;refresh() end))
        table.insert(connections,players.PlayerRemoving:Connect(function(player)
            leaving[player]=true;setStatus(player,"QA_ACCOUNT_PLAYER_INVALID");refresh()
        end))
        refresh();schedule()
    end)
    if not ok then destroy();error("QA_ACCOUNT_START_FAILED",0) end
    local api={}
    function api:isAuthorized(player)
        -- Authoritative for server QA operations, never trusts the replicated UI attribute.
        local allowed=evaluate(player)
        return allowed and identity:isAuthorized(player)
    end
    function api:refresh() if not closed then refresh() end end
    function api:revoke() revoke() end
    function api:destroy() destroy() end
    return table.freeze(api)
end
return table.freeze(Gate)
