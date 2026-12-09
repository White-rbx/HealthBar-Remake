local currentChatFrame=Instance.new("ScrollingFrame")
currentChatFrame.Parent=Instance.new("Frame")
local c_scr=currentChatFrame
c_scr.AbsoluteWindowSize=Vector2.new(420,460)
local function WorkspaceButton(parent,text)
    local button=Instance.new("TextButton")
    button.Text=text
    button.Parent=parent
    return button
end
loc.WorkspaceButton=WorkspaceButton
loc.IsArcsenChatOpen=function() return true end
loc.API.ChatUIMode="Allow"
loc.API.ActiveChatID="A"
loc.API.Workspace={redact=function(text) return text end}
loc.API.ChatData={A={Messages={}}}
local heartbeat=signal()
s.RunService={Heartbeat=heartbeat}
local Vector3={}
local vector={}
function Vector3.new(x,y,z)
    return setmetatable({X=x,Y=y,Z=z},vector)
end
function vector.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
    if k=="Unit" then return a*(1/a.Magnitude) end
end
function vector.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function vector.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function vector.__mul(a,b) return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
function vector.__unm(a) return a*(-1) end
local CFrame={}
local pose={}
function pose.__mul(a,b) return setmetatable({Position=a.Position,product=b},pose) end
pose.__index={Inverse=function(a) return a end,PointToWorldSpace=function(a,v) return a.Position+v end}
function CFrame.new(x,y,z)
    return setmetatable({Position=type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)},pose)
end
CFrame.Angles=CFrame.new
function CFrame.lookAt(position,focus)
    return setmetatable({Position=position,Focus=focus,RightVector=Vector3.new(1,0,0),
        UpVector=Vector3.new(0,1,0),PointToObjectSpace=function(_,v) return v-position end},pose)
end
function methods:Raycast() return self.hit end
function methods:GetBoundingBox() return CFrame.new(0,0,0),Vector3.new(4,4,4) end
function methods:ScaleTo(scale) self.Scale=scale end
function methods:PivotTo(position) self.Pivot=position end
local originalNew=Instance.new
function Instance.new(class)
    local item=originalNew(class)
    item.InputChanged=signal()
    if class=="Part" then item.CFrame=CFrame.new(0,0,0) end
    return item
end

-- PRODUCTION

local scene=loc.API.Scene3D
local function verify(name,result)
    assert(result,name)
    print("PASS",name)
end
local function cube(title)
    return {title=title,scene3d={nodes={{class="Part",id="cube",properties={Color={1,2,3},Size={2,2,2}}}}}}
end
local function mount(data)
    local message={role="assistant",uiComponent=data}
    table.insert(loc.API.ChatData.A.Messages,message)
    local body=Instance.new("Frame")
    body.Parent=c_scr
    scene.mount("A",message,body)
    return body,body:FindFirstChild("Scene3DLauncher"):FindFirstChildOfClass("TextButton")
end
local body,opener=mount(cube("Owner's cube"))
verify("pre-open creates no 3D and no heartbeat",not scene.active and heartbeat:Count()==0
    and #findAll(body,function(x) return x:IsA("ViewportFrame") or x:IsA("Camera") or x:IsA("WorldModel") end)==0)
verify("free title label",opener.Text=="Open Owner's cube 3D model")
opener.Activated:Fire()
local first=scene.active
verify("build after explicit open",first and first.objects.cube.Anchored and first.viewport.CurrentCamera.ClassName=="Camera")
verify("static uses no Heartbeat",heartbeat:Count()==0)
local moving=cube("Moving specimen")
moving.scene3d.interaction={AutoRotate=true,ResetView=true}
moving.scene3d.camera={position={4,2,5},focus={0,0,0},fieldOfView=68}
local nextBody,other=mount(moving)
other.Activated:Fire()
local nextContext=scene.active
verify("one scene at a time and exact FOV",first.viewport._dead and nextContext.viewport.CurrentCamera.FieldOfView==68 and heartbeat:Count()==0)
nextContext.viewport.AbsolutePosition=Vector2.new(0,10)
nextContext.viewport.AbsoluteSize=Vector2.new(400,200)
local angle=nextContext.viewport.CurrentCamera.CFrame.Position.X
heartbeat:Fire(0.05)
verify("auto motion while visible",nextContext.viewport.CurrentCamera.CFrame.Position.X~=angle)
nextContext.viewport.AbsolutePosition=Vector2.new(0,700)
angle=nextContext.viewport.CurrentCamera.CFrame.Position.X
heartbeat:Fire(0.05)
verify("off-screen motion is suspended",nextContext.viewport.CurrentCamera.CFrame.Position.X==angle)
other.Activated:Fire()
verify("close removes camera and disconnects animation",heartbeat:Count()==0 and nextContext.viewport._dead)
other.Activated:Fire()
verify("reopen from stored descriptor",scene.active and scene.active~=nextContext)
nextBody:Destroy()
verify("owner destruction removes mounted scene",not scene.active and heartbeat:Count()==0)
local wrong=cube("Wrong")
wrong.scene3d.nodes[1].properties.Size={-2,2,2}
verify("negative dimensions rejected",not scene.validate(wrong,48))
wrong=cube("Wrong")
wrong.scene3d.nodes[1].properties.Parent="Workspace"
verify("cannot reparent model into Workspace",not scene.validate(wrong,48))
wrong=cube("Wrong")
wrong.scene3d.nodes[1].class="LocalScript"
verify("script nodes rejected",not scene.validate(wrong,48))
wrong=cube("Wrong")
wrong.scene3d.camera=false
verify("boolean camera rejected",not scene.validate(wrong,48))
wrong=cube("Wrong")
wrong.LocalScriptLua={{Lua="untrusted"}}
verify("hybrid executable sidecar rejected",not scene.validate(wrong,48))
wrong=cube("Wrong")
for i=2,49 do wrong.scene3d.nodes[i]={class="Part",id="node"..i} end
verify("mobile budget strict and Unlimited stays bounded",not scene.validate(wrong,48) and scene.validate(wrong,120))

loc.API.ChatPreferences={NewAIResponse=true}
local panelScene=cube("Bidirectional")
panelScene.scene3d.camera={fieldOfView=50}
panelScene.scene3d.interaction={ResetView=true}
panelScene.scene3d.native={
    panel={type="interactive-panel",states={
        {id="fov",kind="number",value=50,min=20,max=100,step=1},
        {id="width",kind="number",value=2,min=1,max=8,step=1}
    },rows={
        {{type="button",bind="width",op="increment",label="Grow"}},
        {{type="value",bind="fov",label="Camera FOV"}}
    }},
    bindings={
        {state="fov",object="@camera",property="FieldOfView",direction="both"},
        {state="width",object="cube",property="Size",direction="in"}
    }
}
verify("integrated panel schema validates",scene.validate(panelScene,48))
local integrated,openBridge=mount(panelScene)
openBridge.Activated:Fire()
local ctx=scene.active
verify("mounted Native panel and state bridge",ctx and ctx.bridge and ctx.bridge.receive)
local grow=findAll(integrated,function(i) return i.Name=="NativePanelButton" end)[1]
grow.Activated:Fire()
verify("production Native button updates part dimensions",ctx.objects.cube.Size.X==3)
ctx.viewport.CurrentCamera.FieldOfView=71
local fov=findAll(integrated,function(i) return i:IsA("TextLabel") and i.Text=="Camera FOV: 71" end)[1]
verify("scene property updates production Native state and label",ctx.bridge.values.fov==71 and fov)
ctx.resetCamera()
verify("camera reset notifies the Native panel without recursion",ctx.viewport.CurrentCamera.FieldOfView==50 and ctx.bridge.values.fov==50)
local oldBridge=ctx.bridge
openBridge.Activated:Fire()
verify("Native controls and subscriptions released on close",oldBridge.receive==nil and heartbeat:Count()==0)
openBridge.Activated:Fire()
verify("scene-local lightweight state persists across reopen",scene.active and scene.active.objects.cube.Size.X==3)
scene.close()
loc.API.ChatUIMode="Don't"
openBridge.Activated:Fire()
verify("revoked Chat UI permission blocks reopen",not scene.active)
loc.API.ChatUIMode="Allow"
local broken=table.clone(panelScene)
broken.scene3d=table.clone(panelScene.scene3d)
broken.scene3d.native=table.clone(panelScene.scene3d.native)
broken.scene3d.native.bindings={{state="width",object="OutOfScene",property="Size",direction="in"}}
verify("cross-scene binding is rejected",not scene.validate(broken,48))

local animated=cube("Motion")
animated.scene3d.motions={{object="cube",kind="spin",axis="Y",rate=45}}
animated.scene3d.interaction={AllowRotation=true,AllowZoom=true,AutoRotate=true}
local animatedBody,animationButton=mount(animated)
animationButton.Activated:Fire()
local player=scene.active
player.viewport.AbsoluteSize=Vector2.new(350,240)
player.viewport.AbsolutePosition=Vector2.new(0,10)
local old=player.objects.cube.CFrame
heartbeat:Fire(0.05)
verify("camera and object motion share one heartbeat",heartbeat:Count()==1 and player.objects.cube.CFrame~=old)
player.setPlaying(false)
player.setAutoRotate(false)
verify("declared motion pauses without an idle heartbeat",heartbeat:Count()==0)
local mobile={UserInputType=Enum.UserInputType.Touch,Position={X=100,Y=80}}
local eye=player.viewport.CurrentCamera.CFrame.Position.X
c_scr.ScrollingEnabled=true
player.viewport.InputBegan:Fire(mobile)
mobile.Position={X=120,Y=80}
s.UserInputService.InputChanged:Fire(mobile)
verify("touch gesture orbits and claims parent scrolling",player.viewport.CurrentCamera.CFrame.Position.X~=eye and c_scr.ScrollingEnabled==false)
s.UserInputService.InputEnded:Fire(mobile)
verify("touch release restores manual chat scroll",c_scr.ScrollingEnabled==true)
player.viewport.InputBegan:Fire(mobile)
animatedBody:Destroy()
verify("closing during a gesture restores scrolling and disconnects globals",
    c_scr.ScrollingEnabled==true and s.UserInputService.InputChanged:Count()==0 and not scene.active)
local large=cube("Cancelled mount")
for i=2,20 do large.scene3d.nodes[i]={class="Part",id="n"..i} end
local largeBody,largeButton=mount(large)
local originalWait=task.wait
task.wait=function() largeBody:Destroy() end
largeButton.Activated:Fire()
task.wait=originalWait
verify("interrupted batched build does not leave a visible or active viewport",
    not scene.active and heartbeat:Count()==0 and largeBody._dead)

local custom=cube("Approval does not enable scene Lua")
custom.scene3d.scripts={{Lua="print('blocked')"}}
loc.API.AllowAIMode="Allow (Auto)"
local accepted,reason=scene.validate(custom,48)
verify("executable scene requests fail closed even with existing Lua mode enabled",
    not accepted and reason:find("SCENE_EXEC_DISABLED",1,true))
local physics=cube("Deny unsupported physics")
physics.scene3d.nodes[1].properties.Anchored=false
verify("clients cannot simulate parts as Workspace physics",not scene.validate(physics,48))
local asset=cube("Untrusted content ID")
asset.scene3d.nodes[2]={class="Decal",id="mark",parent="cube",properties={Texture="https://example.com/pixel"}}
verify("arbitrary content URI rejected",not scene.validate(asset,48))
