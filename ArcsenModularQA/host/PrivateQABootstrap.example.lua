-- Example server Script, under ServerScriptService in an authorized QA place.
-- Create your private server-only PrivateQAConfig separately; default deny all.
local Identity=require(script.Parent.PrivateQAIdentity)
local privateConfig=require(script.Parent.PrivateQAConfig)
local authorization=Identity.start(privateConfig)
script.Destroying:Connect(function() authorization:destroy() end)
-- Server-side protected operations must call authorization:isAuthorized(player)
-- independently; replicated Player attributes are not credentials.
