-- STAGING UI-only entry. The original ESLogin GUI opens with pairing disabled.
local host = ...
if type(host) == "table" and type(host.loadReviewedModule) == "function" then
    host.loadReviewedModule("ESLoginTesterPreview.lua")(host)
    return false
end
if typeof(script) == "Instance" and script.Parent then
    local login = script.Parent:FindFirstChild("ESLogin")
    if login and login:IsA("ModuleScript") then
        require(login)({ testerPreview = true })
        return false
    end
end
warn("[ESLogin Tester] For a standalone preview, install sandbox/ESLogin.lua as a LocalScript in StarterPlayerScripts.")
return false
