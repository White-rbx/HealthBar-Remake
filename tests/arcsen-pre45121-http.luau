local time=0
local os={clock=function() return time end}
local yieldWork={}
local task={}
function task.spawn(callback)
    local worker=coroutine.create(callback)
    assert(coroutine.resume(worker))
    return worker
end
function task.wait()
    coroutine.yield()
end
local requests=0
local function request()
    requests+=1
    local worker=coroutine.running()
    yieldWork[#yieldWork+1]=worker
    coroutine.yield()
    return {StatusCode=200,Body="response"}
end
-- PRODUCTION
local api=loc.API
local function check(label,result) assert(result,label); print("PASS",label) end
local function run(work,seconds,meta,prepare)
    local record={}
    record.thread=task.spawn(function()
        record.ok,record.value=pcall(api.BoundedTransport,work,seconds,meta,prepare)
    end)
    return record
end
local function resume(thread)
    assert(coroutine.resume(thread))
end
check("a synchronous success frees its physical slot",run(function() return 42 end,10,{}).value==42 and api.TransportStatus()==0)
local failed={}
local failure=run(function() error("private host details") end,10,failed)
check("host errors free slots and omit underlying private errors",not failure.ok and api.TransportStatus()==0
    and failed.diagnosticFailure.code=="HTTP_CALL_FAILED" and not failure.value:find("private",1,true))
local refused=run(function() error("unexpected send") end,10,{},function() error("local gate") end)
check("preparation failure releases the reservation before sending",not refused.ok and api.TransportStatus()==0)
local one,two={ChatID="one"},{ChatID="two"}
local first=run(request,5,one)
local second=run(request,10,two)
check("two genuinely pending calls occupy exactly two slots",requests==2 and api.TransportStatus()==2)
local busy={}
local prepared=0
local third=run(request,10,busy,function() prepared+=1 end)
check("physical admission failure does not run quota or HTTP preparation",not third.ok and prepared==0 and requests==2
    and busy.diagnosticFailure.code=="HTTP_SLOTS_BUSY")
one.Cancelled=true
resume(first.thread)
local total,detached=api.TransportStatus()
check("cancellation only stops waiting and retains physical ownership",not first.ok and total==2 and detached==1)
local retry={ChatID="one"}
check("manual same-chat retry is blocked until its detached call returns",not run(request,5,retry).ok and requests==2
    and retry.diagnosticFailure.code=="HTTP_PREVIOUS_PENDING")
time=10
resume(second.thread)
check("a timeout while outstanding distinguishes the physical state",not second.ok and two.diagnosticFailure.code=="HTTP_STILL_PENDING")
resume(yieldWork[1])
resume(yieldWork[2])
check("late results release slots without modifying the abandoned result",api.TransportStatus()==0 and not first.ok and not second.ok)
check("a fresh manual attempt after late completion succeeds",run(function() return "new result" end,10,retry).value=="new result")
local late={}
local lateRun=run(request,1,late)
time=12
resume(yieldWork[3])
resume(lateRun.thread)
check("completed late responses are distinguished from still-pending work",not lateRun.ok and api.TransportStatus()==0
    and late.diagnosticFailure.code=="HTTP_LATE_RESPONSE")
local earlier=task.spawn
task.spawn=function() error("scheduler failed") end
local ok=pcall(api.BoundedTransport,request,1,{})
task.spawn=earlier
check("a worker launch failure cannot leave a stale reservation",not ok and api.TransportStatus()==0)
api.ChatData={a={RequestGenerationId=2}}
local owned={ChatID="a",GenerationId=2}
api.ChatData.a.RequestMeta=owned
local stale=run(request,10,owned)
api.ChatData.a.RequestGenerationId=3
resume(stale.thread)
check("a superseded generation stops waiting without cancelling native work",not stale.ok and api.TransportStatus()==1)
resume(yieldWork[4])
check("completion after a generation switch releases exactly its own slot",api.TransportStatus()==0)
