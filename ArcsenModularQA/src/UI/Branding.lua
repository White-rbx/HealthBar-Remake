-- Existing QA source references: Arcsen.lua L828, 841, 877.
-- TopBar refs verified in Functions.lua L1091–1094, loadstring branch.
-- Actual Roblox asset loadability is not verified; host can supply authorized refs.
local Branding = {
    openImage = "rbxassetid://102724716852923",
    closedImage = "rbxassetid://121188910611346",
    accent = {0, 255, 255},
    settings = "rbxassetid://109951202940492",
    settingsOpen = "rbxassetid://99070092445366",
    newChat = "rbxassetid://73984153023004",
    fallback = "✦",
}
function Branding.validAsset(value)
    return type(value) == "string" and #value <= 40 and value:match("^rbxassetid://%d+$") ~= nil
end
return Branding
