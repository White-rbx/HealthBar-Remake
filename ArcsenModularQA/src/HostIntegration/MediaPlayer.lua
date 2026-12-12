-- Authorized playback session, guarded by Sandbox token, never downloads audio/video.
local Assets=if script then require(script.Parent.MediaAssets) else require("./MediaAssets")
local M={MAX_SAMPLES=64};M.__index=M
local function finite(x,a,b)return type(x)=="number" and x==x and x>=a and x<=b end
local function dispose(f)if type(f)=="function"then pcall(f)end end
function M.samples(raw,fixture)
    if type(raw)~="table" or not table.find({"waveform","frequency","amplitude","synthetic"},raw.kind) or type(raw.values)~="table" or #raw.values<1 or #raw.values>M.MAX_SAMPLES then return nil end
    if raw.kind=="amplitude" and #raw.values~=1 then return nil end
    local values={};for i,v in ipairs(raw.values)do if not finite(v,raw.kind=="waveform" and -1 or 0,1)then return nil end;values[i]=v end
    local label=(fixture or raw.kind=="synthetic") and "Synthetic/fixture demonstration — not live analysis" or
       ({waveform="Time-domain waveform",frequency="Frequency bands",amplitude="Amplitude / loudness"})[raw.kind]
    return {kind=raw.kind,values=values,label=label}
end
function M.new(sandbox,env,assets,adapter)
    return setmetatable({sandbox=sandbox,env=env,assets=assets,adapter=adapter,state="idle",position=0,duration=0,volume=.5,speed=1,
        serial=0,session=nil,job=nil,peakJobs=0,peakSamples=0},M)
end
function M:_notify()if self.changed then pcall(self.changed,self)end end
function M:close(reason)
    local job=self.job;self.job=nil;self.serial+=1
    if job then self.sandbox:finish(job.token);dispose(job.timer);if job.session then dispose(job.session.dispose)end end
    self.session=nil;self.analysis=nil;self.state=reason or "idle";self.position=0;self.duration=0;self:_notify()
end
function M:review(chat,kind,id)
    local asset=self.assets:approvedAsset(chat,kind,id);if not asset or not table.find({"Audio","Video"},kind)then return nil,"ASSET_UNAVAILABLE"end
    if not self.adapter or asset.fixture and self.adapter.kind~="fixture" then return nil,"PLAYBACK_UNAVAILABLE"end
    return self.sandbox:request(chat,"play-media",nil,kind.."-"..id)
end
function M:load(chat,kind,id,grant)
    local asset=self.assets:approvedAsset(chat,kind,id)
    if not asset or not self.adapter or asset.fixture and self.adapter.kind~="fixture" then return false,"ASSET_UNAVAILABLE"end
    if not table.find({"Audio","Video"},kind)then return false,"INVALID_ASSET"end
    self:close()
    local token,why=self.sandbox:begin(chat,"play-media",nil,kind.."-"..id,grant,function()self:close("revoked")end);if not token then return false,why end
    self.serial+=1;local j={token=token,serial=self.serial};self.job=j;self.state="loading";self.asset=asset;self.peakJobs=math.max(self.peakJobs,1)
    local function current()return self.job==j and self.sandbox:valid(token)end
    local function failure()if current()then self:close("unavailable")end end
    if not self.env.after then failure();return false,"UNAVAILABLE"end
    local timerOK,timer=pcall(self.env.after,12,failure);if not timerOK or type(timer)~="function"then failure();return false,"UNAVAILABLE"end;j.timer=timer
    local ok,session=pcall(self.adapter.open,{kind=kind,id=id},{ready=function(duration)
        if not current() or self.state~="loading" then return end
        if not finite(duration,.01,7200)then failure();return end
        dispose(j.timer);j.timer=nil;self.duration=duration;self.position=0;self.state="ready";self:_notify()
    end,time=function(t)
        if current() and finite(t,0,self.duration)then self.position=t;self:_notify()end
    end,ended=function()
        if current()then self.state="ended";self.position=self.duration;self:_notify()end
    end,samples=function(raw)
        if not current() or self.state=="loading" then return end
        local now=self.env.now and self.env.now()or os.clock()
        if j.lastSample and now-j.lastSample<.09 then return end;j.lastSample=now
        local data=M.samples(raw,self.adapter.kind=="fixture");if data then self.analysis=data;self.peakSamples=math.max(self.peakSamples,#data.values);self:_notify()end
    end,failure=failure})
    if self.job~=j then if type(session)=="table"then dispose(session.dispose)end;return false,"UNAVAILABLE"end
    if not ok or type(session)~="table" or type(session.dispose)~="function" or type(session.control)~="function"then if type(session)=="table"then dispose(session.dispose)end;failure();return false,"UNAVAILABLE"end
    j.session=session;self.session=session;self:_notify();return true
end
function M:control(op,value)
    local j=self.job;if not j or not self.sandbox:valid(j.token) or not self.session or self.state=="loading"then return false,"PLAYBACK_UNAVAILABLE"end
    if op=="seek" then if not finite(value,0,self.duration)then return false,"INVALID_VALUE"end
    elseif op=="volume" then if not finite(value,0,1)then return false,"INVALID_VALUE"end
    elseif op=="speed" then if self.asset.type=="Video" or not finite(value,.5,2)then return false,"UNSUPPORTED_SPEED"end
    elseif not table.find({"play","pause","stop"},op)then return false,"INVALID_CONTROL"end
    local ok,accepted=pcall(self.session.control,op,value)
    if not ok or accepted~=true or self.job~=j or not self.sandbox:valid(j.token)then return false,"CONTROL_UNAVAILABLE"end
    if op=="play"then self.state="playing" elseif op=="pause"then self.state="paused"elseif op=="stop"then self.state="ready";self.position=0
    elseif op=="seek"then self.position=value elseif op=="volume"then self.volume=value elseif op=="speed"then self.speed=value end
    self:_notify();return true
end
function M.legacy(command)
    if type(command)~="string" or #command>120 then return nil end
    local id=command:match("^/Music play:ID%((%d+)%)$");if Assets.id(id)then return {op="select",id=id}end
    local d=command:match("^/Music do:(%a+)$")
    local ops={Play="play",Pause="pause",Stop="stop",Restart="restart",Loop="repeat",UnLoop="unrepeat"}
    if d and ops[d]then return {op=ops[d]}end
    local n=tonumber(command:match("^/Music do:Loop%((%d+) times%)$"));if finite(n,1,20) and n%1==0 then return {op="repeat-count",value=n}end
    local key,v=command:match("^/Music change:(%a+)%(([0-9.]+)%)$");v=tonumber(v)
    if key=="Vol" and finite(v,0,1)then return {op="volume",value=v}end
    if key=="Playback" and finite(v,.5,2)then return {op="speed",value=v}end
end
return M
