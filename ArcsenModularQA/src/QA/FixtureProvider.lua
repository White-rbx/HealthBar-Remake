-- Explicit deterministic fixture. Never shipped as a configured production provider.
local Fixture={}
function Fixture.new(options)
    options=options or {}
    local self={calls={},disposed=0}
    local function start(payload,callbacks)
        local call={payload=payload,callbacks=callbacks,released=false}
        table.insert(self.calls,call)
        if options.throw then error("synthetic transport diagnostic must not leak") end
        if options.syncReply then callbacks.success(options.syncReply) end
        return function()
            if not call.released then call.released=true; self.disposed+=1 end
            if options.lateOnDispose then callbacks.success("Late disposal fixture") end
        end
    end
    self.config={kind="fixture",id="fixture-local",model="fixture-standard",defaultModel="fixture-standard",
        models={{id="fixture-standard",reasoning={"Medium","High"},attachments=true,
            contextBytes=options.contextBytes or 49152,maxMessages=options.maxMessages or 200,maxOutputBytes=options.maxOutputBytes or 32768},
            {id="fixture-basic",reasoning={},contextBytes=49152,maxMessages=200,maxOutputBytes=4096}},
        transport={start=start},maxConcurrent=options.maxConcurrent or 2,timeout=options.timeout or 5}
    function self:success(i,text) self.calls[i].callbacks.success(text) end
    function self:failure(i,code) self.calls[i].callbacks.failure(code) end
    return self
end
return Fixture
