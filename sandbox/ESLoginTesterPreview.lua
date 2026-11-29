-- ArcScriptCenter ESLogin tester preview | STAGING UI ONLY
-- Local tester ID: 8728964745. Cloudflare never uses it for authentication.
local host = ...
local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
if not localPlayer or localPlayer.UserId ~= 8728964745 then
    warn("[ESLogin Tester] This UI preview is reserved for the configured tester.")
    return false
end

local testerClient = {
    website = "https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/signin",
    isolatedQA = true,
    accountMode = false,
    testerPreview = true,
}
function testerClient.canRemember() return false end
function testerClient.hasSession() return false end
function testerClient.refresh() return nil, "tester_preview_only" end
function testerClient.profile() return nil end
function testerClient.begin() return nil, "tester_preview_only" end
function testerClient.poll()
    error("Tester UI preview must never initiate an account pairing")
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
    if type(login) ~= "function" then error("Mount the reviewed ESLogin UI module in this preview host.") end
    return login(testerClient, parent, "tester_preview_only")
end)
if not ok then
    warn("[ESLogin Tester] UI preview failed: " .. tostring(result))
end
-- The tester can inspect the UI, website handoff, and X button, but cannot
-- advance the ExperienceSettings main loader without a verified account session.
return false
