-- Server-only ModuleScript. Private allowlist belongs in ServerScriptService.
-- Attribute replication is for fixture UI presentation only; server checks
-- the actual Player independently for any protected operation.
local Identity={}
local ATTRIBUTE="ArcsenPrivateQAAuthorized"
local function copyAllowlist(allowlist)
    assert(type(allowlist)=="table" and getmetatable(allowlist)==nil,"Invalid private allowlist")
    local out={}
    for id,allowed in pairs(allowlist) do
        assert(type(id)=="number" and id>=1 and id%1==0 and id<=9007199254740991 and allowed==true,"Invalid private allowlist")
        out[id]=true
    end
    return out
end
function Identity.start(allowlist)
    assert(game:GetService("RunService"):IsServer(),"Server-only authorization")
    local players=game:GetService("Players")
    local authorized=copyAllowlist(allowlist)
    local closed=false
    local leaving=setmetatable({}, {__mode="k"})
    local function isAuthorized(player)
        return not closed and typeof(player)=="Instance" and player:IsA("Player") and player.Parent==players
            and not leaving[player] and type(player.UserId)=="number" and authorized[player.UserId]==true
    end
    local function sync(player) player:SetAttribute(ATTRIBUTE,isAuthorized(player)) end
    local added=players.PlayerAdded:Connect(function(player) leaving[player]=nil;sync(player) end)
    local removing=players.PlayerRemoving:Connect(function(player) leaving[player]=true;player:SetAttribute(ATTRIBUTE,false) end)
    for _,player in ipairs(players:GetPlayers()) do sync(player) end
    local api={}
    function api:isAuthorized(player) return isAuthorized(player) end
    function api:replaceAllowlist(nextList)
        if closed then return false end
        authorized=copyAllowlist(nextList)
        for _,player in ipairs(players:GetPlayers()) do sync(player) end
        return true
    end
    function api:destroy()
        if closed then return end
        closed=true;added:Disconnect();removing:Disconnect()
        for _,player in ipairs(players:GetPlayers()) do player:SetAttribute(ATTRIBUTE,false) end
        table.clear(authorized)
    end
    return table.freeze(api)
end
return table.freeze(Identity)
