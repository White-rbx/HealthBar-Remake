-- Independent Studio QA adapter. A test place Loader can use the module directly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local runGate = require(ReplicatedStorage:WaitForChild("ASCAccountLoaderGate"))
local gate = script:WaitForChild("VerifiedLoaderSession")
local signOut = script:WaitForChild("SignOut")
local signOutConnection
local currentProfile
local presentation = Instance.new("BindableFunction")
presentation.Name = "ASCAccountPresentation"
presentation.OnInvoke = function(command)
    if command == "logout" then signOut:Fire(); return true end
    return currentProfile
end
presentation.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")

local opened, reason = runGate({
    start = function(profile, logout)
        currentProfile = profile
        signOutConnection = signOut.Event:Connect(logout)
        gate:Fire(profile.status, profile)
    end,
    update = function(profile)
        currentProfile = profile
        gate:Fire(profile.status, profile)
    end,
    stop = function()
        currentProfile = nil
        if signOutConnection then signOutConnection:Disconnect() end
        gate:Fire(false)
    end,
})
if not opened and reason ~= "cancelled" then warn("ESLogin QA gate stopped", reason) end
