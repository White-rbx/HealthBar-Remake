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
local pose={__mul=function(a) return a end}
function CFrame.new(x,y,z)
    return setmetatable({Position=type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)},pose)
end
CFrame.Angles=CFrame.new
function CFrame.lookAt(position,focus)
    return {Position=position,Focus=focus,RightVector=Vector3.new(1,0,0),UpVector=Vector3.new(0,1,0)}
end
function methods:GetBoundingBox() return CFrame.new(0,0,0),Vector3.new(4,4,4) end
function methods:ScaleTo(scale) self.Scale=scale end
function methods:PivotTo(position) self.Pivot=position end
local originalNew=Instance.new
function Instance.new(class)
    local item=originalNew(class)
    item.InputChanged=signal()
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
verify("one scene at a time and exact FOV",first.viewport._dead and nextContext.viewport.CurrentCamera.FieldOfView==68 and heartbeat:Count()==1)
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
