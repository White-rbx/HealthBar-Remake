-- Temporary QA-only server Script. Install INSTEAD OF the numeric-allowlist
-- bootstrap in a private owner-controlled native experience. Never both.
local RunService=game:GetService("RunService")
if not RunService:IsServer() then warn("[ Arcsen QA ] QA_SERVER_ONLY_REQUIRED");return end
local parent=script.Parent
local function module(name)
    local child=parent and parent:FindFirstChild(name)
    return child and child:IsA("ModuleScript") and child or nil
end
local identityModule=module("PrivateQAIdentity")
if not identityModule then warn("[ Arcsen QA ] QA_SERVER_IDENTITY_MODULE_REQUIRED");return end
local okIdentity,Identity=pcall(require,identityModule)
if not okIdentity then warn("[ Arcsen QA ] QA_SERVER_IDENTITY_CONFIG_INVALID");return end
local valid,authorization=pcall(function()
    local gate=module("PrivateQAArcAccountGate")
    local config=module("PrivateQAConfig")
    if not gate or not config then error("QA_ACCOUNT_GATE_OR_CONFIG_REQUIRED",0) end
    local privateConfig=require(config)
    assert(type(privateConfig)=="table" and privateConfig.mode=="ArcScriptCenterTemporaryQA","QA_ACCOUNT_CONFIG_INVALID")
    local Gate=require(gate)
    -- This is an existing trusted SERVER session source, not the ESLogin
    -- client. Do not create an unverified adapter or copy a client token here.
    local sessionModule=module("ArcScriptCenterVerifiedSessionSource")
    local source
    if privateConfig.enabled==true and sessionModule then
        local verified,result=pcall(require,sessionModule)
        if verified then source=result end
    end
    return Gate.start(Identity,privateConfig,source)
end)
if not valid or not authorization then
    warn("[ Arcsen QA ] QA_ACCOUNT_INITIALIZATION_UNAVAILABLE")
    -- Explicit default deny; never fall back to the numeric allowlist.
    authorization=Identity.start({})
end
script.Destroying:Connect(function() authorization:destroy() end)
-- Protected operations, if any, must consult the server authorization object.
-- This temporary policy is not an authorization for a live model provider.
