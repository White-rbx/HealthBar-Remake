-- Isolated Sandbox entry. The host supplies reviewed modules and authorized HTTPS.
local host = ...
if type(host) ~= "table" or type(host.loadReviewedModule) ~= "function" then
    warn("[ES][AccountQA] An authorized Sandbox host is required. Use the ESLogin tester for UI-only review.")
    return false, "transport_unavailable"
end
if type(host.requestHTTPS) ~= "function" then
    local openLogin = host.loadReviewedModule("ESLogin.lua")
    local newClient = host.loadReviewedModule("ASCAccountClientPreview.lua")
    openLogin(newClient(nil), host.guiParent, "transport_unavailable")
    return false, "transport_unavailable"
end
local accountHost = {
    loadReviewedModule = host.loadReviewedModule,
    requestHTTPS = host.requestHTTPS,
    openWebsite = host.openWebsite,
    guiParent = host.guiParent,
    legacyMigrationNotice = host.legacyMigrationNotice == true,
}
function accountHost.restartLoader()
    return accountHost.loadReviewedModule("LoaderMainPreview.lua")("account_qa", accountHost)
end
return accountHost.restartLoader()
