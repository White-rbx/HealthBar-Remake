-- ArcScriptCenter ESLogin tester preview | STAGING UI ONLY
-- Local tester ID: 8728964745. Cloudflare never uses it for authentication.
local host = ...
local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
if not localPlayer or localPlayer.UserId ~= 8728964745 then
    warn("[ESLogin Tester] This UI preview is reserved for the configured tester.")
    return false
end

local ok, result = pcall(function()
    local login, parent
    if type(host) == "table" and type(host.loadReviewedModule) == "function" then
        login = host.loadReviewedModule("ESLogin.lua")
        parent = host.guiParent
    elseif typeof(script) == "Instance" and script.Parent then
        local sibling = script.Parent:FindFirstChild("ESLogin")
        if sibling and sibling:IsA("ModuleScript") then login = require(sibling) end
    end
    if type(login) ~= "function" then
        warn("[ESLogin Tester] For a standalone preview, install sandbox/ESLogin.lua as a LocalScript in StarterPlayerScripts.")
        return
    end
    login({ testerPreview = true }, parent)
end)
if not ok then
    warn("[ESLogin Tester] UI preview failed: " .. tostring(result))
end
-- The tester entry always stops here, even if a host-provided UI returns true.
return false
