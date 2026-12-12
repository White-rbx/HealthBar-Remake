-- Monotonic elapsed-time sampling, clamped stalls, no backlog/catch-up loop.
local C={INTERVAL=1/12,MAX_DELTA=.25,SPEEDS={.5,1,2}}
C.__index=C
function C.new(env,duration,render,acquire,release,changed)
    return setmetatable({env=env,duration=duration,render=render,acquire=acquire,release=release,changed=changed,
        t=0,speed=1,running=false,dead=false,epoch=0},C)
end
function C:now() return self.env.now and self.env.now() or os.clock() end
function C:draw()
    if self.dead then return false end
    local ok=pcall(self.render,self.t)
    if not ok then self:pause(); return false end
    return true
end
function C:pause()
    self.epoch+=1
    if self.cancel then local cancel=self.cancel; self.cancel=nil; pcall(cancel) end
    if self.running then self.running=false; self.release() end
    if self.changed then self.changed(self.running) end
end
function C:schedule()
    local epoch=self.epoch
    local ok,handle=pcall(self.env.after,C.INTERVAL,function()
        if self.dead or not self.running or self.epoch~=epoch then return end
        self.cancel=nil; local now=self:now()
        local delta=now-self.last
        if delta~=delta or math.abs(delta)==math.huge then delta=0 end
        self.last=now; self.t=math.min(self.duration,self.t+math.clamp(delta,0,C.MAX_DELTA)*self.speed)
        if not self:draw() or self.t>=self.duration then self:pause() else self:schedule() end
    end)
    if not ok or type(handle)~="function" then self:pause(); return false end
    self.cancel=handle; return true
end
function C:play()
    if self.dead or self.duration<=0 or not self.env.after then return false,"Playback unavailable or static model." end
    if self.running then return true end
    if not self.acquire() then return false,"Animation budget busy. Pause another simulation or scene." end
    if self.t>=self.duration then self.t=0 end
    self.running=true; self.epoch+=1; self.last=self:now()
    if self.changed then self.changed(true) end
    if not self:draw() then return false,"Simulation unavailable." end
    if not self:schedule() then return false,"Simulation scheduler unavailable." end; return true
end
function C:setSpeed(speed)
    if self.dead or not table.find(C.SPEEDS,speed) then return false end
    self.speed=speed; if self.running then self.last=self:now() end; return true
end
function C:step()
    if self.dead or self.duration<=0 then return false end
    self:pause(); self.t=math.min(self.duration,self.t+C.INTERVAL*self.speed); return self:draw()
end
function C:reset()
    if self.dead then return false end
    self:pause(); self.t=0; return self:draw()
end
function C:destroy()
    if self.dead then return end
    self:pause(); self.dead=true; self.render=nil; self.changed=nil
end
return C
