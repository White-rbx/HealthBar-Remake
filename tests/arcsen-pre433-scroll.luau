local frame=Instance.new("ScrollingFrame")
frame.Parent=Instance.new("Frame")
frame.CanvasPosition=Vector2.new(13,100)
frame.AbsoluteCanvasSize=Vector2.new(200,800)
frame.AbsoluteWindowSize=Vector2.new(200,200)
local layout={AbsoluteContentSize=Vector2.new(200,800)}
local heartbeat=signal()
local epoch,chat=1,"A"
local controller=createController(frame,layout,heartbeat,function() return epoch,chat end)
local function ticks(count)
    for _=1,count do heartbeat:Fire(1/60) end
end
controller.seek("bottom")
ticks(1)
assert(frame.CanvasPosition.Y==100,"first layout sample should not write")
frame.AbsoluteCanvasSize=Vector2.new(200,950)
layout.AbsoluteContentSize=Vector2.new(200,950)
ticks(1)
assert(frame.CanvasPosition.Y==100,"layout change restarts settlement")
ticks(3)
assert(frame.CanvasPosition.Y>100 and frame.CanvasPosition.Y<750,"smooth travel")
ticks(50)
assert(frame.CanvasPosition.Y==750 and frame.CanvasPosition.X==13 and heartbeat:Count()==0,"bottom, preserved X, cleanup")
controller.cancel(true)
frame.CanvasPosition=Vector2.new(13,100)
controller.changed()
controller.seek("bottom")
ticks(10)
assert(frame.CanvasPosition.Y==100 and heartbeat:Count()==0,"manual scrolling disables passive follow")
controller.seek("bottom",nil,true)
epoch,chat=2,"B"
ticks(10)
assert(frame.CanvasPosition.Y==100 and heartbeat:Count()==0,"stale view cannot move new chat")
controller.seek("keep",140,true)
ticks(40)
assert(frame.CanvasPosition.Y==140 and frame.CanvasPosition.X==13,"same-chat redraw restores vertical offset")
print("PASS 7 scroll controller checks")

controller.cancel(true)
controller.viewportChanging()
frame.AbsoluteWindowSize=Vector2.new(200,380)
frame.CanvasPosition=Vector2.new(13,570)
controller.changed()
runTasks()
ticks(5)
assert(not controller.following and frame.CanvasPosition.Y==570 and heartbeat:Count()==0,
    "native clamp after viewport growth must not reenable bottom-follow for an older reader")
print("PASS viewport resizing preserves reader ownership after a native clamp")

controller.following=true
controller.viewportChanging()
frame.AbsoluteWindowSize=Vector2.new(200,230)
runTasks()
ticks(50)
assert(controller.following and frame.CanvasPosition.Y==720 and frame.CanvasPosition.X==13,
    "a following reader tracks the new bottom through the existing controller")
print("PASS viewport resizing preserves bottom-follow")

controller.viewportChanging()
epoch,chat=3,"C"
frame.CanvasPosition=Vector2.new(13,90)
runTasks()
ticks(10)
assert(frame.CanvasPosition.Y==90 and heartbeat:Count()==0,"a queued layout update must not scroll a new chat")
print("PASS stale viewport resize cannot scroll a switched conversation")

do
    local ancestor=Instance.new("Frame")
    local scale=Instance.new("UIScale")
    scale.Scale=1
    scale.Parent=ancestor
    frame.Parent=ancestor
    frame.AbsolutePosition=Vector2.new(0,100)
    frame.CanvasPosition=Vector2.new(13,35)
    local visible=Instance.new("Frame")
    visible.Visible=true
    visible.AbsolutePosition=Vector2.new(0,95)
    visible.AbsoluteSize=Vector2.new(100,80)
    visible:SetAttribute("ArcsenViewMessageIndex",1)
    visible.Parent=frame
    controller.changed()
    runTasks()
    scale.Scale=0.5
    frame.AbsoluteCanvasSize=Vector2.new(100,400)
    frame.AbsoluteWindowSize=Vector2.new(100,100)
    visible.AbsolutePosition=Vector2.new(0,110)
    controller.viewportChanging()
    runTasks()
    assert(controller.owner()=="anchor@3")
    ticks(5)
    assert(frame.CanvasPosition.Y>35 and frame.CanvasPosition.Y<60 and not controller.following)
    controller.cancel(true)
    ticks(30)
    assert(heartbeat:Count()==0)
    print("PASS scale reflow keeps the visible message anchor through the existing cancellable scroll owner")
end
