-- Own resources explicitly; errors never prevent later disposals.
local Cleanup = {}
Cleanup.__index = Cleanup
function Cleanup.new()
    return setmetatable({items = {}, closed = false, failures = 0}, Cleanup)
end
function Cleanup:add(dispose)
    assert(type(dispose) == "function", "Expected disposal callback")
    if self.closed then
        if not pcall(dispose) then self.failures += 1 end
    else table.insert(self.items, dispose) end
end
function Cleanup:connect(signal, callback)
    local connection = signal:Connect(callback)
    self:add(function() connection:Disconnect() end)
    return connection
end
function Cleanup:destroy()
    if self.closed then return end
    self.closed = true
    for i = #self.items, 1, -1 do
        if not pcall(self.items[i]) then self.failures += 1 end
    end
    table.clear(self.items)
end
return Cleanup
