-- STAGING UI-only entry. The original ESLogin GUI opens with pairing disabled.
local host = ...
if type(host) == "table" and type(host.loadReviewedModule) == "function" then
    host.loadReviewedModule("ESLoginTesterPreview.lua")(host)
end
return false
