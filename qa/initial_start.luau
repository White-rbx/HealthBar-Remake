-- Arcsen RC.1.2.3 / initial native QA. Direct LocalScript, no external transport.
-- Source: 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753, blob 6d524df9d85a601eb5e77170fa274f50ada1b56f.
-- Install under the approved ExperienceSettings ScreenGui in an owned test experience.
-- Server provisions the QA grant. This script only consumes it; it never grants access.
local ver={sion=" UIs 7.3.52-rc.1.2.3 · QA2.3 ",channel="Private QA"}
local entry=script
local s={Players=game:GetService("Players"),TweenService=game:GetService("TweenService"),
    TextService=game:GetService("TextService"),UserInputService=game:GetService("UserInputService"),RunService=game:GetService("RunService")}
local player=s.Players.LocalPlayer
local root=entry.Parent
local function testerStatus()
    if not player or not player:IsA("Player") then return "QA_IDENTITY_PLAYER_REQUIRED" end
    local id=player.UserId
    if type(id)~="number" or id<1 or id%1~=0 then return "QA_IDENTITY_USERID_INVALID" end
    local grant=player:GetAttribute("ArcsenPrivateQAAuthorized")
    return grant==true and "QA_IDENTITY_VERIFIED" or grant==false and "QA_TESTER_NOT_AUTHORIZED" or "QA_IDENTITY_SERVER_PENDING"
end
local Menu, gpt, vAI, top, holder
local function hostStatus(initial)
    if not root or not root:IsA("ScreenGui") or root.Name~="ExperienceSettings"
        or entry.Parent~=root then return "QA_SCREEN_APPROVAL_REQUIRED" end
    local pg=player and player:FindFirstChildOfClass("PlayerGui")
    if not pg or not root:IsDescendantOf(pg) then return "QA_HOST_OWNERSHIP_REQUIRED" end
    if root:GetAttribute("PrivateQAApproved")~=true or root:GetAttribute("NativeArcsenHost")~=true then
        return "QA_SCREEN_APPROVAL_REQUIRED"
    end
    if (root:GetAttribute("ProviderMode") or "Fixture")~="Fixture" then return "QA_ORIGINAL_FIXTURE_ONLY" end
    if initial then
        Menu=root:FindFirstChild("Menu")
        gpt=Menu and Menu:FindFirstChild("ChatGPT")
        top=Menu and Menu:FindFirstChild("TopBar")
        holder=top and top:FindFirstChild("Holder")
        vAI=holder and holder:FindFirstChild("z8_ChatGPT")
    end
    -- Existing incompatible objects are not treated as pending replication.
    if (Menu and (not Menu:IsA("GuiObject") or Menu.Parent~=root))
        or (gpt and (not gpt:IsA("Frame") or gpt.Parent~=Menu))
        or (top and (not top:IsA("GuiObject") or top.Parent~=Menu))
        or (holder and (not holder:IsA("GuiObject") or holder.Parent~=top))
        or (vAI and (not vAI:IsA("GuiButton") or vAI.Parent~=holder)) then
        return "QA_NATIVE_HIERARCHY_REQUIRED",false
    end
    if not Menu or not gpt or not top or not holder or not vAI then
        return "QA_NATIVE_HIERARCHY_REQUIRED",initial==true
    end
    if initial and #gpt:GetChildren()>0 then return "QA_NATIVE_FRAME_NOT_EMPTY" end
    return "QA_HOST_AUTHORIZED"
end
local function report(state,code,identity,host)
    entry:SetAttribute("ArcsenQATesterStatus",identity)
    entry:SetAttribute("ArcsenQAHostStatus",host)
    entry:SetAttribute("ArcsenQAStartupCode",code)
    entry:SetAttribute("ArcsenQAStartupState",state)
    local status=root and root:FindFirstChild("QAStatus")
    if status and status:IsA("TextLabel") then
        status.Text="Arcsen "..state.." · "..code.."\nTester: "..identity.."\nHost: "..host.."\nLocal Fixture • no network"
        status.Visible=state~="Ready"
    end
    if state=="Ready" then print("[Arcsen] QA_READY (Local Fixture)") else warn("[Arcsen] "..state.." · "..code) end
end
local identity=testerStatus()
local host,hierarchyPending=hostStatus(true)
-- One shared two-second readiness window. Only an approved, owned host can wait
-- for missing GUI children; an explicit denial is never reinterpreted.
for _=1,10 do
    local pendingIdentity=identity=="QA_IDENTITY_SERVER_PENDING"
    local pendingHierarchy=identity=="QA_IDENTITY_VERIFIED" and hierarchyPending==true
    if not pendingIdentity and not pendingHierarchy then break end
    task.wait(.2)
    identity=testerStatus()
    host,hierarchyPending=hostStatus(true)
end
if identity=="QA_IDENTITY_SERVER_PENDING" then identity="QA_IDENTITY_SERVER_UNAVAILABLE" end
if identity~="QA_IDENTITY_VERIFIED" or host~="QA_HOST_AUTHORIZED" then
    report("Failed",identity~="QA_IDENTITY_VERIFIED" and identity or host,identity,host)
    return
end
local connections,tweens,tweenByObject={},{},{}
local ownedRoots
local stopped=false
local snapshot={}
for _,key in ipairs({"Name","BackgroundTransparency","Size","Position","BorderMode","BorderSizePixel","Visible"}) do
    snapshot[key]=gpt[key]
end
local function connect(signal,fn)
    local c=signal:Connect(fn)
    connections[#connections+1]=c
    return c
end
local function ownTween(tween,obj)
    local previous=tweenByObject[obj]
    if previous then previous:Cancel() end
    tweenByObject[obj]=tween
    local completed
    completed=tween.Completed:Connect(function()
        tweens[tween]=nil
        if tweenByObject[obj]==tween then tweenByObject[obj]=nil end
        completed:Disconnect()
    end)
    tweens[tween]=completed
end
local function stop(code,state)
    if stopped then return end
    stopped=true
    for _,c in ipairs(connections) do c:Disconnect() end
    table.clear(connections)
    for motion,c in pairs(tweens) do c:Disconnect(); motion:Cancel() end
    table.clear(tweens)
    table.clear(tweenByObject)
    for _,child in ipairs(ownedRoots or gpt:GetChildren()) do pcall(function() child:Destroy() end) end
    if gpt.Parent==Menu then
        for key,value in pairs(snapshot) do pcall(function() gpt[key]=value end) end
    end
    pcall(report,state or "Stopped",code,testerStatus(),hostStatus(false))
end
local function check()
    if stopped then return false end
    local i,h=testerStatus(),hostStatus(false)
    if i~="QA_IDENTITY_VERIFIED" or h~="QA_HOST_AUTHORIZED" then
        stop(i~="QA_IDENTITY_VERIFIED" and i or h)
        return false
    end
    return true
end
local function mount()
