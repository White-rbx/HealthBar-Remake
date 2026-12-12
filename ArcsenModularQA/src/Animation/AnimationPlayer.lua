-- Deterministic elapsed-time playback. One cancellable job per moving player.
local Player={}
Player.__index=Player
function Player.new(env,draw,finished)
    return setmetatable({env=env,draw=draw,finished=finished,epoch=0,elapsed=0,index=1,running=false,dead=false},Player)
end
function Player:now() return self.env.now and self.env.now() or os.clock() end
function Player:_cancel()
    self.epoch+=1
    if self.job then local cancel=self.job; self.job=nil; cancel() end
end
function Player:_elapsed() return self.elapsed+(self.running and math.max(0,self:now()-self.started) or 0) end
function Player:_render()
    local s=self.spec; if not s then return end
    local steps=s.steps or #s.frames
    local count=math.floor(self:_elapsed()*s.fps+1e-7)
    local done=count>=steps and not s.loop
    local index=if s.loop then count%steps+1 else math.min(steps,count+1)
    self.index=index; self.draw(s,index,steps)
    return done
end
function Player:_schedule()
    if self.dead or not self.running or not self.env.after then return end
    local epoch=self.epoch; local step=1/self.spec.fps
    local elapsed=self:_elapsed()
    local delay=math.max(.001,(math.floor(elapsed/step+1e-7)+1)*step-elapsed)
    self.job=self.env.after(delay,function()
        if self.dead or epoch~=self.epoch then return end
        self.job=nil
        if self:_render() then
            self:pause()
            if self.finished then self.finished() end
        else self:_schedule() end
    end)
end
function Player:pause()
    self.elapsed=self:_elapsed(); self.running=false; self:_cancel()
end
function Player:resume()
    if self.dead or self.running or not self.spec or not self.enabled or self.spec.fps<=0 or (self.spec.steps or #self.spec.frames)<=1 or not self.env.after then return end
    local s=self.spec
    if not s.loop and self.elapsed>=((s.steps or #s.frames)/s.fps) then return end
    self.started=self:now(); self.running=true; self:_render(); self:_schedule()
end
function Player:set(spec,enabled,play)
    self:pause(); self.spec=spec; self.enabled=enabled; self.elapsed=0; self.index=1
    if spec then self:_render(); if play then self:resume() end end
end
function Player:restart(play)
    if self.dead or not self.spec then return end
    self:pause(); self.elapsed=0; self:_render(); if play then self:resume() end
end
function Player:step(delta)
    if self.dead or not self.spec then return end
    self:pause()
    local s=self.spec; local n=s.steps or #s.frames
    local i=(self.index-1+delta)%n+1
    self.elapsed=s.fps>0 and (i-1)/s.fps or 0; self:_render()
end
function Player:destroy()
    if self.dead then return end
    self:pause(); self.dead=true; self.spec=nil; self.draw=nil; self.finished=nil
end
return Player
