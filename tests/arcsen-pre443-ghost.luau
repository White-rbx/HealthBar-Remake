local c_scr=Instance.new("ScrollingFrame")
c_scr.Parent=Instance.new("Frame")
c_scr.CanvasSize=UDim2.fromOffset(20,800)
c_scr.CanvasPosition=Vector2.new(9,520)
c_scr.AbsoluteCanvasSize=Vector2.new(220,800)
c_scr.AbsoluteWindowSize=Vector2.new(220,220)
local layout=Instance.new("UIListLayout")
layout.AbsoluteContentSize=Vector2.new(220,800)
layout.Parent=c_scr
loc.IsArcsenChatOpen=function() return true end
s.RunService={Heartbeat=signal()}
local first={role="assistant",text="immutable private message"}
local second={role="assistant",text="replacement"}
loc.API.Workspace={renderEpoch=1}
loc.API.ChatData={["secret-chat-key"]={Messages={first}}}
loc.API.ActiveChatID="secret-chat-key"

-- PRODUCTION EXCERPTS

local function check(name,value)
    assert(value,name)
    print("PASS",name)
end
loc.API.GhostTrace.set(true)
local started
loc.API.DrawMessageCore=function(_,index,message,mount)
    local body=Instance.new("Frame")
    body:SetAttribute("ArcsenViewEpoch",loc.API.Workspace.renderEpoch)
    body:SetAttribute("ArcsenViewMessageIndex",index)
    body.Parent=c_scr
    mount.body=body
    if message==first then started=body; coroutine.yield() end
    return body
end
local stale=coroutine.create(function() return loc.API.DrawMessage("secret-chat-key",1,first) end)
assert(coroutine.resume(stale))
loc.API.ChatData["secret-chat-key"].Messages[1]=second
local new=loc.API.DrawMessage("secret-chat-key",1,second)
local ok,result=coroutine.resume(stale)
check("same index replacement retires the pending old root",ok and not result and started._dead and new.Parent==c_scr)
check("same row mount reuses its committed instance",loc.API.DrawMessage("secret-chat-key",1,second)==new)

loc.API.ChatScrollMounting=true
for height=0,240 do layout.AbsoluteContentSize=Vector2.new(220,height) end
runTasks()
check("canvas extent held through transient reconstruction",c_scr.CanvasSize.Y.Offset==800)
loc.API.ChatScrollMounting=false
layout.AbsoluteContentSize=Vector2.new(220,1500)
loc.API.CommitChatCanvas()
runTasks()
check("final layout measured after render commit",c_scr.CanvasSize.Y.Offset==1500 and c_scr.CanvasSize.X.Offset==20)
local bounded=true
for i=1,90 do
    loc.API.Workspace.renderEpoch=i
    loc.API.ChatScroll.seek("bottom",nil,true)
    layout.AbsoluteContentSize=Vector2.new(220,1500+i)
    runTasks()
    c_scr.AbsoluteCanvasSize=Vector2.new(220,1500+i)
    s.RunService.Heartbeat:Fire(1/60)
    bounded=bounded and c_scr.CanvasPosition.X==9 and s.RunService.Heartbeat:Count()<=1
end
check("90 rapid updates preserve x and at most one scroll owner",bounded)
loc.API.ChatScroll.cancel(true)
loc.API.GhostTrace.audit()
local diagnostics=loc.API.GhostTrace.export()
check("local diagnostics include aliases, sizes and overlap audit",diagnostics:find("chat=1",1,true)
    and diagnostics:find("duplicates=0",1,true) and diagnostics:find("pending=",1,true))
check("local diagnostics exclude chat and message content",not diagnostics:find("secret-chat-key",1,true)
    and not diagnostics:find("immutable private message",1,true))
for _=1,120 do loc.API.GhostTrace.record("ring-fixture") end
local _,rows=loc.API.GhostTrace.export():gsub("\n","\n")
check("diagnostic buffer stays at 100 records",rows==100)
