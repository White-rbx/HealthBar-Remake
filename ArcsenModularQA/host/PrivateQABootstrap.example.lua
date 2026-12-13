-- Server Script under ServerScriptService in the owner's authorized QA place.
-- PrivateQAConfig is populated separately, never committed or replicated.
local RunService=game:GetService("RunService")
if not RunService:IsServer() then warn("[ Arcsen QA ] QA_SERVER_ONLY_REQUIRED");return end
local parent=script.Parent
local identityModule=parent and parent:FindFirstChild("PrivateQAIdentity")
local configModule=parent and parent:FindFirstChild("PrivateQAConfig")
if not identityModule or not identityModule:IsA("ModuleScript") then
    warn("[ Arcsen QA ] QA_SERVER_IDENTITY_MODULE_REQUIRED");return
end
if not configModule or not configModule:IsA("ModuleScript") then
    warn("[ Arcsen QA ] QA_SERVER_PRIVATE_CONFIG_REQUIRED");return
end
local ok,authorization=pcall(function()
    local Identity=require(identityModule)
    local privateConfig=require(configModule)
    return Identity.start(privateConfig)
end)
if not ok or not authorization then
    warn("[ Arcsen QA ] QA_SERVER_IDENTITY_CONFIG_INVALID");return
end
script.Destroying:Connect(function() authorization:destroy() end)
print("[ Arcsen QA ] Server tester authorization initialized (host readiness separate)")
-- Protected server operations must independently call authorization:isAuthorized(player).
-- A replicated Player attribute or LocalScript diagnostic is not a credential.
