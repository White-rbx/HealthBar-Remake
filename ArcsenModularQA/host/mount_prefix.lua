-- Explicit owner-controlled native boundary. Requiring the bundle has no
-- host side effects. Only a client running in its authorized PlayerGui may
-- start fixture mode by default or explicitly approved live mode. No arbitrary adapter.
local Bundle = {mode = "LOCAL TEST FIXTURE", sourceCount = 65, bundledCount = 76}
local mounting = setmetatable({}, {__mode = "k"})
