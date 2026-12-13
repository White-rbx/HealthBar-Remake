-- Owner-controlled Roblox LocalScript host only. No credentials, network,
-- executor/injection or automatic environment discovery. Native tests remain
-- unexecuted until the owner supplies a compatible, authorized PlayerGui host.
local D=if script then require(script.Parent.Descriptors) else require("./Descriptors")
local S1=if script then require(script.Parent.NativeSmoke) else require("./NativeSmoke")
local S2=if script then require(script.Parent.NativeSmokeM2) else require("./NativeSmokeM2")
local S3=if script then require(script.Parent.NativeSmokeM3) else require("./NativeSmokeM3")
local S4=if script then require(script.Parent.NativeSmokeM4) else require("./NativeSmokeM4")
local S5=if script then require(script.Parent.NativeSmokeM5) else require("./NativeSmokeM5")
local S6=if script then require(script.Parent.NativeSmokeM6) else require("./NativeSmokeM6")
local S7=if script then require(script.Parent.NativeSmokeM7) else require("./NativeSmokeM7")
local H={}
local education=[=[{"version":1,"nodes":[{"id":"p","kind":"physics-simulation","scenario":"pendulum"},{"id":"m","kind":"medical-simulation","scenario":"sample-a"},{"id":"a","kind":"anatomy","topic":"heart"},{"id":"q","kind":"knowledge-check","mode":"numeric","question":"1 + 1?","answer":2,"tolerance":0,"explanation":"Two."}]}]=]
function H.reply(target)
    local label="LOCAL TEST FIXTURE — synthetic data, no external AI.\n"
    local q=type(target)=="string" and target:lower() or ""
    if q:find("fixture charts",1,true) then return label..D.fence(D.charts).."\n"..D.fence(D.math)
    elseif q:find("fixture education",1,true) then return label..D.fence(education)
    elseif q:find("fixture visual",1,true) then return label.."ภาษาไทย [[icon:heart]] $x^2$\n"..D.fence(D.controls).."\n"..D.fence(D.illustration).."\n"..D.fence(D.scene)
    elseif q:find("fixture recovery",1,true) then return label..D.fence(D.recovery)
    else return label.."This is the deliberately fixed response for testing chat ownership, retries and memory review." end
end
function H.runSmoke(Arcsen,host,Registry)
    local results={}
    for i,smoke in ipairs({S1,S2,S3,S4,S5,S6,S7,H.smokeMemory}) do
        if host:FindFirstChild("Arcsen") then table.insert(results,{id="M"..i,status="PENDING",reason="Existing Arcsen mount; no interference."});break end
        local ok=pcall(smoke,Arcsen,host,Registry)
        table.insert(results,{id="M"..i,status=ok and "PASS" or "FAIL",reason=ok and "Native smoke assertions completed; separate visual/mobile acceptance." or "Smoke failed; inspect locally without exposing private data."})
    end
    return results
end
local function nativeDelay(seconds,fn)
    local fired=false
    local thread=task.delay(seconds,function() fired=true;fn() end)
    return function() if not fired then fired=true;pcall(task.cancel,thread) end end
end
-- Optional supplied delay is for deterministic CLI-double tests, or a trusted
-- host scheduler with the same idempotent cancellation contract.
local function fixtureConfig(delay)
    delay=delay or nativeDelay
    return {kind="fixture",id="native-acceptance-local",defaultModel="local-fixture",
        maxConcurrent=3,timeout=10,models={{id="local-fixture",reasoning={"Medium","High"},attachments=true,contextBytes=49152,maxMessages=200,maxOutputBytes=32768}},
        transport={start=function(payload,callbacks)
            local alive=true
            local target=payload.messages[#payload.messages].content
            local cancel=delay(1.5,function() if alive then alive=false;callbacks.success(H.reply(target)) end end)
            return function() alive=false;if type(cancel)=="function" then cancel() end end
        end}}
end
function H.mountOriginal(Arcsen,host,delay,adoptRoot)
    local app,why=Arcsen.mount(host,nil,{provider=fixtureConfig(delay),adoptRoot=adoptRoot==true})
    if not app then return nil,why end
    if not app:open() then app:destroy();return nil,"Original initialization failed." end
    return app
end
function H.mountFixture(Arcsen,host,delay)
    local app,why=Arcsen.mount(host,nil,{provider=fixtureConfig(delay),settings={AINickname="Arcsen",UserNickname="QA Fixture",MascotEnabled=true,PetEnabled=true}})
    if not app then return nil,why end
    local ok=pcall(function()
        assert(app:open());assert(app:newChat())
        local source=app.state.activeId
        assert(app:renameChat(source,"Fixture history — solar garden"))
        assert(app:appendLocalMessage(source,"user","SYNTHETIC FIXTURE: Solar garden selected blue lights."))
        assert(app:setMemoryPrivacy(source,true,false))
        assert(app:newChat());local dest=app.state.activeId
        assert(app:renameChat(dest,"Fixture acceptance chat"))
        assert(app:setMemoryPrivacy(dest,false,true))
        assert(app.state.projects:save({version=1,type="ui",title="LOCAL FIXTURE PROJECT",descriptor=D.controls}))
        assert(not app.sandbox:effective("URL") and not app.sandbox:effective("Download"))
    end)
    if not ok then app:destroy();return nil,"Fixture initialization failed." end
    return app
end
function H.smokeMemory(Arcsen,host)
    local app,why=H.mountFixture(Arcsen,host);assert(app,why)
    local ok,result=pcall(function()
        local id=app.state.activeId
        assert(app:updateDraft("Recall our solar garden"))
        assert(not app:submit())
        local review
        for _=1,60 do
            review=app.engine.memory:review(id)
            if review then break end
            task.wait(.05)
        end
        assert(review and #review.rows>0)
        assert(app.engine.memory:decide(id,review.id,true));assert(app:submit())
        for _=1,80 do
            if app:getRequestStatus(id).state~="generating" then break end
            task.wait(.05)
        end
        assert(app:getRequestStatus(id).state=="completed")
        local msg=app.state.chats[id].messages[2]
        assert(msg.fixture and #msg.memoryRefs>0)
        assert(app:close());assert(app:open());assert(app.state.activeId==id)
        return "Native fixture memory lifecycle assertions; actual visual and external acceptance separate."
    end)
    app:destroy();assert(ok,result);return result
end
return H
