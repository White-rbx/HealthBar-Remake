-- Install only in an owner-controlled STAGING test place with HTTP requests enabled.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local newClient = require(script.Parent:WaitForChild("ASCAccountClientPreview"))
local states = {}
local bridge = Instance.new("RemoteFunction")
bridge.Name = "ASCAccountStudioQA"
local authorization = Instance.new("BindableFunction")
authorization.Name = "ASCAccountLoaderAuthorization"
local allowed = {begin=true, poll=true, session=true, heartbeat=true, logout=true, cancel=true}
local waitBetween = {begin=3, poll=2}
local heartbeatInterval, lease = 25, 34
local gatewayHeartbeat = "https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev/api/v1/accounts/heartbeat"
local hasActivityProof, activityProof = pcall(function()
    return HttpService:GetSecret("ASC_QA_ACTIVITY_PROOF")
end)

local function verified(state)
    local expiresAt = state and state.client.expiresAt()
    if expiresAt and expiresAt > os.time() and state.validUntil and state.validUntil > os.clock() then
        return state.profile
    end
    return nil
end

authorization.OnInvoke = function(player)
    local profile = verified(states[player])
    return profile and profile.status or nil
end

local function newServerClient()
    local sequence = 0
    return newClient(function(options)
        local headers = options.Headers
        if options.Url == gatewayHeartbeat then
            headers["X-ASC-Owner-Progress"] = "1"
            if hasActivityProof and activityProof then
                sequence += 1
                headers["X-ASC-Activity-Proof"] = activityProof
                headers["X-ASC-Activity-Sequence"] = tostring(sequence)
            end
        end
        return HttpService:RequestAsync({
            Url=options.Url, Method=options.Method, Headers=headers, Body=options.Body,
        })
    end)
end

local function refresh(state)
    local started = os.clock()
    local ok, profile, reason = pcall(state.client.heartbeat)
    if state.cancelled or not ok or not profile or profile.status == "banned" then
        state.profile, state.validUntil = nil, nil
        return false, state.cancelled and "cancelled" or (ok and reason or "unavailable")
    end
    state.profile, state.validUntil = profile, started + lease
    return true
end

local function runHeartbeats(player, state)
    task.spawn(function()
        while states[player] == state and not state.cancelled do
            task.wait(math.max(0, state.validUntil - lease + heartbeatInterval - os.clock()))
            if states[player] ~= state or state.cancelled then break end
            state.busy = true
            if not refresh(state) then
                state.cancelled = true
                if states[player] == state then states[player] = nil end
                if state.client.hasSession() then state.client.logout() end
                state.busy = false
                break
            end
            state.busy = false
        end
    end)
end

local function handle(player, state, op)
    local client = state.client
    if op == "begin" then
        if client.hasSession() then return nil, "already_signed_in" end
        if state.pair and state.pair.expiresAt > os.time() then
            return {code=state.pair.code, expiresAt=state.pair.expiresAt}
        end
        local pair, reason = client.begin()
        if state.cancelled then return nil, "cancelled" end
        state.pair = pair
        if pair then return {code=pair.code, expiresAt=pair.expiresAt} end
        return nil, reason
    elseif op == "poll" then
        if not state.pair then return nil, "session_expired" end
        local result, reason = client.poll(state.pair, false, function()
            return not state.cancelled and player.Parent == Players
        end)
        if (result and result.state == "ready") or reason == "session_expired" then
            state.pair = nil
        end
        if result and result.state == "ready" then
            local ok, failure = refresh(state)
            if not ok then
                if client.hasSession() then client.logout() end
                return nil, failure or "session_expired"
            end
            runHeartbeats(player, state)
        end
        return result and {state=result.state, saved=false}, reason
    end
end

bridge.OnServerInvoke = function(player, op)
    if player.Parent ~= Players or type(op) ~= "string" or not allowed[op] then
        return nil, "invalid_input"
    end
    local state = states[player]
    if op == "session" or op == "heartbeat" then
        local profile = verified(state)
        return profile, not profile and "session_expired" or nil
    end
    if not state then
        if op == "logout" or op == "cancel" then return true end
        if op ~= "begin" then return nil, "no_session" end
        state = {client=newServerClient(), nextAt={}}
        states[player] = state
    end
    if op == "cancel" or op == "logout" then
        states[player] = nil
        state.cancelled = true
        state.pair, state.profile, state.validUntil = nil, nil, nil
        if not state.busy and state.client.hasSession() then
            state.busy = true
            local revoked = state.client.logout()
            state.busy = false
            return revoked
        end
        return true, state.busy and "revocation_pending" or nil
    end
    local now = os.clock()
    if state.busy or now < (state.nextAt[op] or 0) then return nil, "rate_limited" end
    state.nextAt[op] = now + waitBetween[op]
    state.busy = true
    if op == "begin" then state.cancelled = false end
    local ok, result, reason = pcall(handle, player, state, op)
    if state.cancelled then
        if state.client.hasSession() then state.client.logout() end
        state.pair = nil
        result, reason = nil, "cancelled"
    end
    state.busy = false
    if not ok then
        state.pair = nil
        return nil, "unavailable"
    end
    return result, reason
end

Players.PlayerRemoving:Connect(function(player)
    local state = states[player]
    states[player] = nil
    if not state then return end
    state.cancelled = true
    if not state.busy and state.client.hasSession() then task.spawn(state.client.logout) end
end)

bridge.Parent = ReplicatedStorage
authorization.Parent = ServerScriptService
