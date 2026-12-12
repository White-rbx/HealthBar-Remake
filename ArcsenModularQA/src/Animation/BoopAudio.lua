-- Explicit verified/authorized playback contract; default silent. No Sound creation or audio download.
local Registry=if script then require(script.Parent.AnimationRegistry) else require("./AnimationRegistry")
local Audio={}; Audio.__index=Audio
function Audio.new(adapter,now)
    return setmetatable({adapter=adapter,now=now,last=-math.huge,epoch=0},Audio)
end
function Audio:stop()
    self.epoch+=1
    if self.cancel then local cancel=self.cancel; self.cancel=nil; pcall(cancel) end
end
function Audio:play(enabled)
    local a=self.adapter
    if self.invalid or not enabled or type(a)~="table" or a.authorized~=true or a.verified~=true or type(a.play)~="function" then return false end
    local now=self.now()
    if self.cancel or now-self.last+1e-7<Registry.boop.cooldown then return false end
    self.last=now; self.epoch+=1; local epoch=self.epoch
    local completed=false
    local ok,cancel=pcall(a.play,Registry.boop.id,function()
        completed=true
        if self.epoch==epoch then
            local release=self.cancel; self.cancel=nil
            if release then pcall(release) end
        end
    end)
    if ok and type(cancel)=="function" then
        if not completed and self.epoch==epoch then self.cancel=cancel else pcall(cancel) end
        return true
    end
    self.invalid=true -- malformed host adapter: do not attempt repeated playback
    return false
end
return Audio
