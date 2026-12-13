-- TEMPORARY_ACCOUNT_QA_DIAGNOSTICS: QA-only read-only codes.
-- Observer status is not a credential. No account IDs or session material.
local qaAccountCodes={
    QA_ACCOUNT_DISABLED=true,QA_ACCOUNT_CONFIG_INVALID=true,QA_ACCOUNT_REVOKED=true,
    QA_ACCOUNT_PLAYER_INVALID=true,QA_ACCOUNT_SCOPE_MISMATCH=true,QA_ACCOUNT_NOT_TARGET=true,
    QA_ACCOUNT_GRANT_EXPIRED=true,QA_ACCOUNT_SESSION_UNAVAILABLE=true,QA_ACCOUNT_SESSION_INVALID=true,
    QA_ACCOUNT_INACTIVE=true,QA_ACCOUNT_LINK_MISMATCH=true,QA_ACCOUNT_LINK_UNVERIFIED=true,
    QA_ACCOUNT_AUTHORIZED=true,
}
local function temporaryAccountStatus(player)
    local ok,code=pcall(function()
        local p=player or game:GetService("Players").LocalPlayer
        if typeof(p)~="Instance" or not p:IsA("Player") then return "QA_ACCOUNT_NOT_CONFIGURED" end
        local status=p:GetAttribute("ArcsenQAAccountStatus")
        if status==nil then return "QA_ACCOUNT_NOT_CONFIGURED" end
        return type(status)=="string" and qaAccountCodes[status]==true and status or "QA_ACCOUNT_STATUS_INVALID"
    end)
    return ok and code or "QA_ACCOUNT_STATUS_UNAVAILABLE"
end
