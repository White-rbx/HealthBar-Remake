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

-- RC.1.2.3 original lines 231-348
-- =====>> Saved Functions <<=====
-- ====FUNCTION CORNER===== Example: Corner(Scale, Offset, Parent)
local function Corner(Scale, Offset, Parent)
  local Corner = Instance.new("UICorner")
  Corner.CornerRadius = UDim.new(Scale or 0, Offset or 0)
  Corner.Parent = Parent
  return Corner
end
-- =====END FUNCTION CORNER====

-- =====FUNCTION UILISTLAYOUT===== Example: ListLayout(parent, scale, offset, HZ, VT, SO, FILL)
local ListUI = {
 HCenter = Enum.HorizontalAlignment.Center,
 VCenter = Enum.VerticalAlignment.Center,
 HLeft = Enum.HorizontalAlignment.Left,
 VTop = Enum.VerticalAlignment.Top,
 HRight = Enum.HorizontalAlignment.Right,
 VBottom = Enum.VerticalAlignment.Bottom,
 FillH = Enum.FillDirection.Horizontal,
 FillV = Enum.FillDirection.Vertical,
 SCustom = Enum.SortOrder.Custom,
 SLayout = Enum.SortOrder.LayoutOrder,
 SName = Enum.SortOrder.Name
}

local function ListLayout(parent, scale, offset, HZ, VT, SO, FILL)
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(scale or 0, offset or 0)
    list.FillDirection = ListUI[FILL] or ListUI.FillH
    list.HorizontalAlignment = ListUI[HZ] or ListUI.HCenter
    list.VerticalAlignment = ListUI[VT] or ListUI.VCenter
    list.SortOrder = ListUI[SO] or ListUI.SName
    list.Parent = parent
    return list
end
-- =====END FUNCTION UILISTLAYOUT=====

-- ====FUNCTION UISTROKE===== Example: Stroke(parent, ASM, R, G, B, LJM, Tn, Transy)
local StrokeUI = {
 ASMBorder = Enum.ApplyStrokeMode.Border,
 ASMContextual = Enum.ApplyStrokeMode.Contextual,

 LJMBevel = Enum.LineJoinMode.Bevel,
 LJMMiter = Enum.LineJoinMode.Miter,
 LJMRound = Enum.LineJoinMode.Round
}

local function Stroke(parent, ASM, R, G, B, LJM, Tn, Transy)
    local stroke = parent:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
    stroke.ApplyStrokeMode = StrokeUI[ASM] or StrokeUI.ASMBorder
    stroke.Color = Color3.fromRGB(R or 255, G or 255, B or 255)
    stroke.LineJoinMode = StrokeUI[LJM] or StrokeUI.LJMRound
    stroke.Thickness = Tn or 1
    stroke.Transparency = Transy or 0
    stroke.Parent = parent
    return stroke
end
-- =====END FUNCTION UISTROKE=====

-- ====FUNCTION UIGRADIENT===== Example: Gradient(parent, rotation, offsetX, offsetY, {...}, {...})
local function Gradient(parent, rotation, offsetX, offsetY, colors, transparencies)
    local grad = parent:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")

    grad.Rotation = rotation or 0
    grad.Offset = Vector2.new(offsetX or 0, offsetY or 0)

    -- Color
    local colorKeypoints = {}

    if not colors or #colors == 0 then
        colorKeypoints = {
            ColorSequenceKeypoint.new(0, Color3.new(1,1,1)),
            ColorSequenceKeypoint.new(1, Color3.new(1,1,1))
        }
    elseif #colors == 1 then
        colorKeypoints = {
            ColorSequenceKeypoint.new(0, colors[1]),
            ColorSequenceKeypoint.new(1, colors[1])
        }
    else
        for i, c in ipairs(colors) do
            local t = (i-1) / (#colors-1)
            table.insert(colorKeypoints, ColorSequenceKeypoint.new(t, c))
        end
    end

    grad.Color = ColorSequence.new(colorKeypoints)


    -- Transparency
    local transparencyKeypoints = {}

    if not transparencies or #transparencies == 0 then
        transparencyKeypoints = {
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 0)
        }
    elseif #transparencies == 1 then
        transparencyKeypoints = {
            NumberSequenceKeypoint.new(0, transparencies[1]),
            NumberSequenceKeypoint.new(1, transparencies[1])
        }
    else
        for i, tValue in ipairs(transparencies) do
            local t = (i-1) / (#transparencies-1)
            table.insert(
                transparencyKeypoints,
                NumberSequenceKeypoint.new(t, tValue)
            )
        end
    end

    grad.Transparency = NumberSequence.new(transparencyKeypoints)

    grad.Parent = parent
    return grad
end
-- =====END FUNCTION UIGRADIENT=====

-- RC.1.2.3 original lines 511-546
local loc = {
  -- v Local V

}



local tweenStyle = {
    Linear = Enum.EasingStyle.Linear,
    Sine = Enum.EasingStyle.Sine,
    Back = Enum.EasingStyle.Back,
    Quad = Enum.EasingStyle.Quad,
    Quart = Enum.EasingStyle.Quart,
    Quint = Enum.EasingStyle.Quint,
    Bounce = Enum.EasingStyle.Bounce,
    Elastic = Enum.EasingStyle.Elastic,
    Exponential = Enum.EasingStyle.Exponential,
    Circular = Enum.EasingStyle.Circular,
    Cubic = Enum.EasingStyle.Cubic
}

local function Tween(obj, propertie, time, style)
    local properties = propertie or {}

    local selectedStyle = tweenStyle[style] or style or Enum.EasingStyle.Quad

    local tweenInfo = TweenInfo.new(
        time or 0.5,
        selectedStyle,
        Enum.EasingDirection.Out
    )

    local tween = s.TweenService:Create(obj, tweenInfo, properties)
    if loc.NativeTweenOwner then loc.NativeTweenOwner(tween,obj) end
    tween:Play()
    return tween
end

local ASMBorder,LJMRound = "ASMBorder","LJMRound"
loc.NativeTweenOwner=ownTween
loc.API = {PolicyReadOnly=false, Workspace={}, ChatData={}, ChatList={}, ChatPreferences={InputTextSize=22,AutoResizeInput=true,UserRichText=false}, PendingInputFiles={},
    NewMessageMarkerStates={},PendingNewMessageMarkers={},MaxAttachmentsPerRequest=3,AttachmentQuotaLimit=15}
local api=loc.API
local w=api.Workspace
gpt.Name = "Arcsen"
gpt.BackgroundTransparency = 0.2
gpt.Size = UDim2.new(0.8,0,0.8,0)
gpt.Position = UDim2.new(0.1,0,1,0) -- Open: Y(0.22,0)
gpt.BorderMode = Enum.BorderMode.Inset
gpt.BorderSizePixel = 5
do
    local corner=gpt:FindFirstChildOfClass("UICorner")
    if corner then corner.CornerRadius=UDim.new(0,8) else Corner(0,8,gpt) end
end

local f1 = Instance.new("Frame")
f1.Name = "List"
f1.Active = false
f1.ClipsDescendants = true
f1.Size = UDim2.new(0.3,0,1,0)
f1.BackgroundColor3 = Color3.fromRGB(89, 89, 89)
f1.BorderMode = gpt.BorderMode
f1.BorderSizePixel = 5
f1.Parent = gpt
Corner(0,8,f1)
Gradient(f1, 90,0,0,{Color3.fromRGB(85,85,255),Color3.fromRGB(0,0,127)})

local f2 = Instance.new("Frame")
f2.Name = "Window"
f2.Active = false
f2.ClipsDescendants = true
f2.Size = UDim2.new(0.7,-5,1,0)
f2.Position = UDim2.new(0.3,5,0,0)
f2.BackgroundTransparency = 1
f2.BorderMode = gpt.BorderMode
f2.BorderSizePixel = 5
f2.Parent = gpt
Corner(0,8,f2)

--—————————————————————————————————————————————

local bar = Instance.new("Frame")
bar.Name = "BarUI"
bar.Size = UDim2.new(1,0,0,50)
bar.BorderMode = gpt.BorderMode
bar.BorderSizePixel = 5
bar.Parent = f1
Corner(0,8,bar)
Gradient(bar, 45, 0,0, {Color3.fromRGB(85,170,255), Color3.fromRGB(0,85,255)})

local topic = Instance.new("TextLabel")
topic.Name = "Topic"
topic.Size = UDim2.new(0.5,0,1,0)
topic.BackgroundTransparency = 1
topic.BackgroundColor3 = Color3.fromRGB(0,85,255)
topic.TextSize = 16
topic.TextScaled = true
topic.TextWrapped = true
topic.RichText = true
topic.TextXAlignment = Enum.TextXAlignment.Left
topic.TextColor3 = Color3.new(1,1,1)
topic.Text = '<u><b><stroke color="rgb(0,255,255)" thickness="1">Arcsen</stroke></b></u>'
topic.Parent = bar

local vers = Instance.new("TextLabel")
vers.Name = "Version"
vers.Size = UDim2.new(0.9,0,0,15)
vers.Position = UDim2.new(0.05,0,0,52)
vers.BackgroundColor3 = Color3.fromRGB(85,85,255)
vers.TextSize = 16
vers.TextScaled = true
vers.TextWrapped = true
vers.RichText = true
vers.TextXAlignment = Enum.TextXAlignment.Center
vers.TextColor3 = Color3.new(1,1,1)
vers.Text = '<b><stroke color="rgb(0,150,255)">'.. ver.sion ..'</stroke></b>'
vers.Parent = f1
Corner(0,3,vers)

local set = Instance.new("ImageButton")
set.Name = "Settings"
set.Size = UDim2.new(0,40,0,40)
set.Position = UDim2.new(1,-40,0,0)
set.BackgroundColor3 = Color3.fromRGB(255,255,255)
set.BackgroundTransparency = 0.75
set.Image = "rbxassetid://109951202940492"
set.Parent = bar
Corner(0,5,set)
Stroke(set, ASMBorder, 255,255,255, LJMRound, 1, 0)
local set_g = Gradient(set, 45,0,0,{Color3.new(1,1,1),Color3.new(1,1,1),},{0,1,0})
set_g.Parent = set.UIStroke

local new = Instance.new("ImageButton")
new.Name = "new"
new.Size = UDim2.new(0,40,0,40)
new.Position = UDim2.new(1,-85,0,0)
new.BackgroundColor3 = Color3.fromRGB(255,255,255)
new.BackgroundTransparency = 0.75
new.Image = "rbxassetid://73984153023004"
new.Parent = bar
Corner(0,5,new)
Stroke(new, ASMBorder, 255,255,255, LJMRound, 1, 0)
local set_n =Gradient(new, 45,0,0,{Color3.new(1,1,1),Color3.new(1,1,1),},{0,1,0})
set_n.Parent = new.UIStroke

local scr = Instance.new("ScrollingFrame")
scr.Name = "History"
scr.Position = UDim2.new(0,0,0,72)
scr.Size = UDim2.new(1,0,1,-72)
scr.BackgroundTransparency = 1
scr.ScrollBarThickness = 0
scr.AutomaticCanvasSize = Enum.AutomaticSize.Y
scr.ScrollingDirection = Enum.ScrollingDirection.Y
scr.CanvasSize = UDim2.new(0,0,0,0)
scr.BorderMode = gpt.BorderMode
scr.BorderSizePixel = 5
scr.Parent = f1
ListLayout(scr,0,8,"HCenter", "VTop", "SLayout", "FillV")

local inf2 = Instance.new("Frame")
inf2.Name = "InsideWindow"
inf2.Size = UDim2.new(1,0,1,0)
inf2.BackgroundTransparency = 1
inf2.Active = false
inf2.Parent = f2
ListLayout(inf2, 0, 5, "HCenter", "VTop", "SLayout", "FillV")

local oset = false

set.MouseButton1Click:Connect(function()
  -- Signed UI Policy may restrict chat, but must never restrict Settings/Appeal.
  if loc.API.PolicyReadOnly == true then
    oset = true
    if loc.SettingsIndex then loc.SettingsIndex.lifecycle(true) end
    set.Image = "rbxassetid://99070092445366"
    Tween(inf2, {Position = UDim2.new(0,0,-1,-5)})
    return
  end
  if oset == false then
    oset = true
    if loc.SettingsIndex then loc.SettingsIndex.lifecycle(true) end
    set.Image = "rbxassetid://99070092445366"
    Tween(inf2, {Position = UDim2.new(0,0,-1,-5)})
  else
    oset = false
    if loc.SettingsIndex then loc.SettingsIndex.lifecycle(false) end
      set.Image = "rbxassetid://109951202940492"
    Tween(inf2, {Position = UDim2.new(0,0,0,0)})
  end
end)

local chat = Instance.new("Frame")
chat.Name = "Chat"
chat.Size = UDim2.new(1,0,1,0)
chat.BackgroundTransparency = 1
chat.Active = false
chat.Parent = inf2

--————————————————————————————————————————————

local c_state = false
chat.LayoutOrder = 0

local c_fr = Instance.new("Frame")
c_fr.Name = "ChatFrame"
c_fr.Size = UDim2.new(1,0,1,-55)
c_fr.BackgroundTransparency = 1
c_fr.ClipsDescendants = true
c_fr.Parent = chat

local c_scr = Instance.new("ScrollingFrame")
c_scr.Name = "CurrentChat"
c_scr.Size = UDim2.new(1,0,1,0)
c_scr.BackgroundColor3 = Color3.fromRGB(0,0,0)
c_scr.ScrollBarThickness = 0
c_scr.AutomaticCanvasSize = Enum.AutomaticSize.None
c_scr.ScrollingDirection = Enum.ScrollingDirection.Y
c_scr.ClipsDescendants = true
c_scr.CanvasSize = UDim2.new(0,0,0,0)
c_scr.BorderMode = gpt.BorderMode
c_scr.BorderSizePixel = 5
c_scr.Parent = c_fr
ListLayout(c_scr,0,5,"HLeft", "VTop", "SLayout", "FillV")
Corner(0,8,c_scr)

local c_input = Instance.new("Frame")
c_input.Name = "ChatInput"
c_input.Size = UDim2.new(1,0,0,50)
c_input.Position = UDim2.new(0,0,1,-50)
c_input.BackgroundColor3 = Color3.fromRGB(64,64,64)
c_input.BorderMode = Enum.BorderMode.Inset
c_input.BorderSizePixel = 5
c_input.Active = false
c_input.Parent = chat
Corner(0,8,c_input)

local c_box = Instance.new("TextBox")
c_box.Name = "ChatTextBox"
c_box.Size = UDim2.new(1,-90,1,0)
c_box.BorderMode = Enum.BorderMode.Inset
c_box.BorderSizePixel = 5
c_box.BackgroundTransparency = 1
c_box.TextScaled = false
c_box.TextSize = 22
c_box.TextColor3 = Color3.new(1,1,1)
c_box.TextXAlignment = Enum.TextXAlignment.Left
c_box.Text = ""
c_box.PlaceholderText = "Type /Help or say something..."
c_box.PlaceholderColor3 = Color3.fromRGB(150,150,150)
c_box.ClearTextOnFocus = false
c_box.MultiLine = true
c_box.Parent = c_input

local c_b_send = Instance.new("TextButton")
c_b_send.Name = "ChatSend"
c_b_send.Size = UDim2.new(0,40,0,40)
c_b_send.Position = UDim2.new(1,-130,0,0)
c_b_send.BorderMode = Enum.BorderMode.Inset
c_b_send.BorderSizePixel = 5
c_b_send.BackgroundColor3 = Color3.new(0,0.5,0)
c_b_send.TextColor3 = Color3.new(0,1,0)
c_b_send.TextScaled = true
c_b_send.Text = "✓"
c_b_send.Parent = c_input
Corner(0,8,c_b_send)

local c_b_more = Instance.new("TextButton")
c_b_more.Name = "ChatMore"
c_b_more.Size = UDim2.new(0,40,0,40)
c_b_more.Position = UDim2.new(1,-40,0,0)
c_b_more.BorderMode = Enum.BorderMode.Inset
c_b_more.BorderSizePixel = 5
c_b_more.BackgroundColor3 = Color3.new(0.4,0.4,0.4)
c_b_more.TextColor3 = Color3.new(1,1,1)
c_b_more.TextScaled = true
c_b_more.Text = "•••"
c_b_more.Parent = c_input
Corner(0,8,c_b_more)

local c_options = Instance.new("ScrollingFrame")
c_options.Name = "ChatOptions"
c_options.Position = UDim2.new(1,-305, 0, 5)
c_options.Size = UDim2.new(0,300,0,-10)
c_options.BackgroundColor3 = Color3.fromRGB(50,50,50)
c_options.ScrollBarThickness = 0
c_options.AutomaticCanvasSize = Enum.AutomaticSize.Y
c_options.ScrollingDirection = Enum.ScrollingDirection.Y
c_options.CanvasSize = UDim2.new(0,0,0,0)
c_options.BorderMode = gpt.BorderMode
c_options.BorderSizePixel = 5
c_options.Visible = false
c_options.Parent = c_fr
ListLayout(c_options,0,3,"HCenter", "VTop", "SLayout", "FillV")
Corner(0,8,c_options)

loc.CloseComposerMore=function()
    if loc.ComposerLayout and c_state then loc.ComposerLayout.more(false) end
end
c_b_more.MouseButton1Click:Connect(function()
    if loc.ComposerLayout then loc.ComposerLayout.more(not c_state) end
end)


-- RC.1.2.3 original lines 997-1018
loc.CloseComposerMore=function()
    if loc.ComposerLayout and c_state then loc.ComposerLayout.more(false) end
end
c_b_more.MouseButton1Click:Connect(function()
    if loc.ComposerLayout then loc.ComposerLayout.more(not c_state) end
end)

local c_attach = Instance.new("ScrollingFrame")
c_attach.Name = "Attach"
c_attach.Position = UDim2.new(0,0,0,0)
c_attach.Size = UDim2.new(1,0,0,50)
c_attach.BackgroundColor3 = Color3.fromRGB(50,50,50)
c_attach.ScrollBarThickness = 0
c_attach.AutomaticCanvasSize = Enum.AutomaticSize.X
c_attach.ScrollingDirection = Enum.ScrollingDirection.X
c_attach.CanvasSize = UDim2.new(0,0,0,0)
c_attach.BorderMode = gpt.BorderMode
c_attach.BorderSizePixel = 5
c_attach.Visible = false
c_attach.Parent = c_fr
ListLayout(c_attach,0,3,"HLeft", "VTop", "SLayout", "FillH")
Corner(0,8,c_attach)
local function meg(txt, per, direction, issys, r, g, b, imageSource, messageOptions)
  messageOptions = type(messageOptions) == "table" and messageOptions or {}
  local system = issys == true
  if not system and messageOptions.CommandChat ~= true and type(messageOptions.ChatColor) == "table" then
    r, g, b = messageOptions.ChatColor[1], messageOptions.ChatColor[2], messageOptions.ChatColor[3]
  end
  local dir = tostring(direction or "Left")
  local align = Enum.TextXAlignment[dir] or Enum.TextXAlignment.Left

  local b_body = Instance.new("Frame")
  b_body.Name = "Body"
  b_body.AutomaticSize = Enum.AutomaticSize.Y
  b_body.Size = UDim2.new(1,0,0,0)
  b_body.BackgroundTransparency = 1
  b_body.BackgroundColor3 = Color3.fromRGB(r or 255, g or 255, b or 255)
  local presentationParent=messageOptions.PresentationParent
  if loc.API and loc.API.NativeFixture and not presentationParent then
    presentationParent=c_scr
    loc.ChatRenderLayoutIndex=(loc.ChatRenderLayoutIndex or 0)+1
    messageOptions.PresentationOrder=loc.ChatRenderLayoutIndex
  end
  local workspace=loc.API and loc.API.Workspace
  local viewEpoch=workspace and workspace.renderEpoch
  local viewChat=loc.API and tostring(loc.API.ActiveChatID or "") or ""
  local mount=messageOptions.MountOwner
  local function viewAlive()
    if presentationParent then return b_body.Parent==presentationParent end
    return (not mount or mount.current()) and b_body.Parent==c_scr and (not workspace or (workspace.renderEpoch==viewEpoch and tostring(loc.API.ActiveChatID or "")==viewChat))
  end
  if presentationParent then
    b_body.LayoutOrder=messageOptions.PresentationOrder or 0
    b_body.Parent=presentationParent
  else
    loc.ChatRenderLayoutIndex = (tonumber(loc.ChatRenderLayoutIndex) or 0) + 1
    b_body.LayoutOrder = loc.ChatRenderLayoutIndex
    b_body:SetAttribute("ArcsenViewEpoch",tonumber(viewEpoch) or 0)
    b_body:SetAttribute("ArcsenViewChat",viewChat)
    if mount then
      if not mount.current() then b_body:Destroy(); return nil end
      mount.body=b_body
      b_body:SetAttribute("ArcsenViewMessageIndex",mount.index)
    end
    b_body.Parent = c_scr
  end
  ListLayout(b_body, 0,0, "H"..dir, "VTop", "SLayout", "FillH")

  local RL = Instance.new("Frame")
  RL.Name = "Direction"
  RL.AutomaticSize = Enum.AutomaticSize.Y
  RL.Size = UDim2.new(system and 0.8 or 0.9,0,0,0)
  RL.BackgroundTransparency = system and 0.9 or 1
  RL.BackgroundColor3 = b_body.BackgroundColor3
  RL.Parent = b_body
  Corner(0,8,RL)
  ListLayout(RL, 0,0, "H"..dir, "VTop", "SLayout", "FillH")

  local meg1 = Instance.new("Frame")
  meg1.Name = "MessageOut"
  meg1.AutomaticSize = Enum.AutomaticSize.XY
  if loc.API and loc.API.NativeFixture then
    meg1.Size=UDim2.new(1,0,0,0)
    meg1.AutomaticSize=Enum.AutomaticSize.Y
  end
  meg1.BackgroundTransparency = 1
  meg1.Parent = RL
  ListLayout(meg1, 0,5, "H"..dir, "VTop", "SLayout", "FillV")

  local m_name = Instance.new("TextLabel")
  m_name.Name = "Name"
  m_name.AutomaticSize = Enum.AutomaticSize.XY
  m_name.BackgroundTransparency = 1
  m_name.TextSize = 12
  m_name.TextColor3 = b_body.BackgroundColor3
  m_name.Text = tostring(per or "Person")
  m_name.RichText = messageOptions.NameRichText == true
  m_name.TextWrapped = true
  m_name.TextXAlignment = Enum.TextXAlignment[dir] or Enum.TextXAlignment.Left
  m_name.TextYAlignment = Enum.TextYAlignment.Top
  m_name.Parent = meg1

  local nativeBeta = not system and messageOptions.SpeakerType == "ai" and messageOptions.CommandChat ~= true
      and loc.API and loc.API.ChatPreferences and loc.API.ChatPreferences.NewAIResponse == true
  if nativeBeta then
    meg1.Size = UDim2.new(1,0,0,0)
    meg1.AutomaticSize = Enum.AutomaticSize.Y
    m_name.BackgroundColor3 = b_body.BackgroundColor3
    m_name.BackgroundTransparency = 0.82
    m_name.LayoutOrder = 0
    Corner(0,5,m_name)
  end
  local main = Instance.new("TextBox")
  main.Name = "Message"
  main.AutomaticSize = Enum.AutomaticSize.Y
  main.BorderMode = Enum.BorderMode.Inset
  main.BorderSizePixel = 3
  main.BackgroundColor3 = b_body.BackgroundColor3
  main.Size = UDim2.new(0,50,0,0)
  if loc.API and loc.API.NativeFixture then
    main.Size=UDim2.new(1,0,0,0)
    main.AutomaticSize=Enum.AutomaticSize.Y
  end
  main.BackgroundTransparency = system and 1 or 0.5
  main.TextColor3 = b_body.BackgroundColor3
  messageOptions.RawText = tostring(txt or "Failed to generate.")
  messageOptions.IsSyn = messageOptions.IsSyn == true
  messageOptions.RichText = messageOptions.RichText == true
  main.RichText = messageOptions.RichText == true -- local escaped formatting only
  main.TextWrapped = true
  main.TextXAlignment = align
  main.TextYAlignment = Enum.TextYAlignment.Top
  main.Active = false
  main.MultiLine = true
  main.TextEditable = false
  main.ClearTextOnFocus = false
  main.PlaceholderText = "Action..."
  main.Text = messageOptions.DisplayRichText or (messageOptions.IsSyn and loc.API and type(loc.API.FormatSyntax) == "function"
      and loc.API.FormatSyntax(messageOptions.RawText) or messageOptions.RawText)
  main.TextSize = 12
  main.LayoutOrder = 1
  main.Parent = meg1
  if presentationParent then
    main.Interactable=false
    main.Selectable=false
    Corner(0,5,main)
    Corner(0,5,m_name)
    local stroke=Stroke(main,ASMBorder,r or 255,g or 255,b or 255,LJMRound,1,0)
    return b_body,{Body=b_body,Direction=RL,Out=meg1,Name=m_name,Message=main,Stroke=stroke}
  end
  return nil
end

-- RC.1.2.3 original lines 2313-2415
local settingsPage=Instance.new("Frame")
settingsPage.Name="SettingsPage"
settingsPage.Size=UDim2.fromScale(1,1)
settingsPage.LayoutOrder=1
settingsPage.BackgroundTransparency=1
settingsPage.Parent=inf2

local settings  = Instance.new("ScrollingFrame")
settings.Name = "Settings"
settings.Size = UDim2.new(1,0,1,-42)
settings.Position = UDim2.fromOffset(0,42)
settings.BackgroundTransparency = 1
settings.BorderMode = Enum.BorderMode.Inset
settings.BorderSizePixel = 5
settings.CanvasSize = UDim2.new(0,0,0,0)
settings.ScrollingDirection = Enum.ScrollingDirection.Y
settings.ScrollBarThickness = 0
settings.AutomaticCanvasSize = Enum.AutomaticSize.Y
settings.Parent = settingsPage
ListLayout(settings, 0,5, "HLeft", "VTop", "SLayout", "FillV")

-- Static Roblox asset references from https://www.icons.rest/ (Lucide icon artwork: https://lucide.dev/).
-- Starter snapshot, not the complete catalog. No HTTP requests or executable third-party module.
loc.ArcsenLucideIcons = {
    ["activity"] = "137527339160230",
    ["alert-circle"] = "74115333842618",
    ["alert-triangle"] = "112102474509324",
    ["alarm-clock"] = "118636480109240",
    ["badge-check"] = "76305757263548",
    ["bell"] = "84691420588185",
    ["book-open"] = "84762150530577",
    ["bot"] = "70979486241131",
    ["brain"] = "116902501990569",
    ["brush"] = "113475652218451",
    ["bug"] = "75649814233484",
    ["calculator"] = "107281102048400",
    ["calendar"] = "126460151885084",
    ["camera"] = "114084146151777",
    ["code"] = "75851496262862",
    ["command"] = "90385430770591",
    ["compass"] = "73836660434977",
    ["copy"] = "116378866141355",
    ["cpu"] = "105237370909681",
    ["database"] = "99154172590159",
    ["file-text"] = "92774566080911",
    ["file-sliders"] = "133181135528313",
    ["filter"] = "100930784445785",
    ["fingerprint"] = "109514257830136",
    ["folder"] = "77937190465422",
    ["gamepad"] = "81482768981191",
    ["gamepad-2"] = "99293705721130",
    ["globe"] = "125685532120024",
    ["heart"] = "88525382655929",
    ["history"] = "70375455140492",
    ["home"] = "109841253338329",
    ["image"] = "114022611279795",
    ["info"] = "120620848266512",
    ["joystick"] = "75024649968329",
    ["key"] = "83474888140571",
    ["layout-dashboard"] = "70433574792490",
    ["layout-grid"] = "89644754139307",
    ["lightbulb"] = "98419938500979",
    ["line-chart"] = "115214641333880",
    ["link"] = "86131768436965",
    ["list"] = "101699539545687",
    ["list-checks"] = "133109875194066",
    ["loader"] = "132295854994374",
    ["lock"] = "119765975153029",
    ["log-in"] = "82241120685313",
    ["log-out"] = "140299936053191",
    ["message-square-text"] = "128095657789286",
    ["messages-square"] = "112345482432498",
    ["minus"] = "95070996149109",
    ["monitor"] = "70520152532392",
    ["moon"] = "98353636264918",
    ["music"] = "132132095360900",
    ["palette"] = "127369887384101",
    ["paperclip"] = "101144735754292",
    ["pause"] = "79610666871575",
    ["pencil"] = "113132794872298",
    ["play"] = "76386816441302",
    ["plus"] = "101123124881873",
    ["power"] = "89331085993646",
    ["refresh-cw"] = "106497040962250",
    ["save"] = "122894934359450",
    ["search"] = "72296609649861",
    ["shield-check"] = "71867984579031",
    ["timer"] = "120164083411828",
    ["toggle-left"] = "105639191695402",
    ["toggle-right"] = "129483325318573",
    ["trash-2"] = "126010725826757",
    ["trophy"] = "113055182645565",
    ["upload"] = "118488857289315",
    ["user"] = "114567720540659",
    ["users"] = "85332511060401",
}
loc.ResolveArcsenIcon = function(name)
    if type(name) ~= "string" or #name > 64 then return nil end
    local normalized = name:lower()
    if not normalized:match("^[a-z0-9][a-z0-9%-]*$") then return nil end
    local id = loc.ArcsenLucideIcons[normalized]
    return id and ("rbxassetid://" .. id) or nil
end

-- RC.1.2.3 original lines 2416-3086
-- Settings discovery only reads authored category and row captions.
loc.SettingsIndex = {}
do
    local index=loc.SettingsIndex
    local defaultOrder={"API","ChatSettings","NativeRendering","Personalization","Memory","WorkspaceHistory",
        "SavedResponses","WorkspaceUsage","AllowAI","ArcsenSandbox","AllowAIFileDownloads","Commands","Updates","ArcScriptCenter"}
    local known={}
    for order,id in ipairs(defaultOrder) do known[id]=order end
    local aliases={
        API="provider model",ChatSettings="composer text appearance",NativeRendering="graphics performance",
        Personalization="profile welcome nickname",Memory="memory summary",WorkspaceHistory="history management",
        SavedResponses="bookmarks",WorkspaceUsage="context tokens",ArcsenSandbox="sandbox permissions",
        ArcScriptCenter="feedback appeal account",Commands="command slash",Updates="updates release notes",
    }
    local rowAliases={
        ["Put API here"]="api key provider credential",["Token limit"]="output tokens",
        ["Adjust Input Text Size"]="composer font size",["Restore Default Input Text Size"]="reset composer font",
        ["Auto Resize Input"]="composer height",["Check JSON Structure After Failed Response"]="json recovery retry",
        ["Intelligent UI (New AI Response)"]="native response",["Image by Layout"]="illustration",
        ["Native 3D Rendering"]="viewport",["Rendering Quality"]="resolution graphics quality",
        ["Generation Debug Mode"]="debug diagnostics",
        ["Ghosting Debug Mode"]="debug diagnostics scroll position canvas",
        ["Ghosting Diagnostics"]="scroll trace canvas",
    }
    local optionIcons={
        ["Select Model"]="file-sliders",
        ["Temperature"]="file-sliders",
        ["Personality"]="file-sliders",
        ["Style Type"]="file-sliders",
        ["Chat Style"]="file-sliders",
        ["Export Format"]="file-sliders",
        ["Sort"]="file-sliders",
        ["Rendering Quality"]="file-sliders",
        ["Active GUI Budget"]="file-sliders",
        ["Resource Budget"]="file-sliders",
        ["Curve Resolution"]="file-sliders",
        ["UI Limit"]="file-sliders",
        ["Level"]="file-sliders",
        ["Put API here"]="key",
        ["Tavily Search API Key"]="key",
        ["Token limit"]="calculator",
        ["Open Chat Context Budget"]="calculator",
        ["Adjust Input Text Size"]="calculator",
        ["Submit"]="save",
        ["Save"]="save",
        ["Save Preset"]="save",
        ["Export Preset"]="save",
        ["Export Open Chat"]="save",
        ["Export Selected Response"]="save",
        ["Set to Default"]="refresh-cw",
        ["Restore Default"]="refresh-cw",
        ["Restore Default Input Text Size"]="refresh-cw",
        ["Restore Default Input Size"]="refresh-cw",
        ["Restore Rendering Defaults"]="refresh-cw",
        ["Check JSON Structure After Failed Response"]="refresh-cw",
        ["Live Web Search"]="globe",
        ["Response Language"]="globe",
        ["Create Lua Script"]="code",
        ["sUNC Enable"]="code",
        ["Create Lua Script In The Chat"]="code",
        ["Control your character"]="gamepad",
        ["Modify File"]="file-text",
        ["Native Math Rendering"]="file-text",
        ["Native Markdown Rendering"]="file-text",
        ["Error Detail Level"]="alert-circle",
        ["Syntax Highlighting"]="code",
        ["Language Detection"]="search",
        ["Syntax Theme"]="palette",
        ["Line Numbers"]="list",
        ["Word Wrap"]="file-text",
        ["Copy Button"]="copy",
        ["Show Language"]="globe",
        ["Collapse Long Content"]="layout-grid",
        ["Maximum Preview Height"]="monitor",
        ["Restore Preview Defaults"]="history",
        ["Allow User message use RichText"]="file-text",
        ["Response Length"]="file-text",
        ["Custom Instructions"]="file-text",
        ["All File access"]="folder",
        ["Media path"]="folder",
        ["Load Preset"]="folder",
        ["Import Preset JSON"]="folder",
        ["Source Conversation"]="folder",
        ["Allow this file / folder"]="shield-check",
        ["Revoke file / folder"]="shield-check",
        ["Feedback & Appeal (Beta Feature)"]="shield-check",
        ["Violation"]="shield-check",
        ["Check Existing Case"]="shield-check",
        ["Remove all local media permissions"]="trash-2",
        ["Erase Memory"]="trash-2",
        ["Delete Preset"]="trash-2",
        ["Clear Search"]="trash-2",
        ["File Downloads"]="upload",
        ["Review Current Memory"]="brain",
        ["Open Chat Global Memory"]="brain",
        ["AI Nickname"]="brain",
        ["Modify Memory"]="pencil",
        ["Rename Open Chat"]="pencil",
        ["Rename Preset"]="pencil",
        ["User Nickname"]="user",
        ["Preset name"]="user",
        ["Welcome Message"]="message-square-text",
        ["Dynamic Greeting Messages"]="message-square-text",
        ["Dynamic Subtitle Messages"]="message-square-text",
        ["Feedback"]="message-square-text",
        ["Emoji Usage"]="heart",
        ["Welcome Animation"]="play",
        ["Animation Style"]="play",
        ["UI Animations"]="play",
        ["Search"]="search",
        ["Search Saved Responses"]="search",
        ["Arcsen message color"]="palette",
        ["User message color"]="palette",
        ["UI Gradients"]="palette",
        ["Allow copy comes with RichText"]="copy",
        ["Copy Generation Diagnostics"]="copy",
        ["Ghosting Diagnostics"]="copy",
        ["Chat UI Generator"]="layout-grid",
        ["Intelligent UI (New AI Response)"]="layout-grid",
        ["Auto Resize Input"]="layout-grid",
        ["Native Charts"]="line-chart",
        ["Smooth Curves"]="line-chart",
        ["Image by Layout"]="image",
        ["Illustration Detail"]="image",
        ["Native 3D Rendering"]="camera",
        ["3D Detail"]="camera",
        ["UI Strokes"]="brush",
        ["Adaptive Performance"]="cpu",
        ["Performance Monitor"]="monitor",
        ["Animation FPS Cap"]="timer",
        ["Rendering Benchmark"]="timer",
        ["Stop Benchmark"]="pause",
        ["Generation Debug Mode"]="bug",
        ["Ghosting Debug Mode"]="bug",
        ["Capture Next Failed Descriptor Structure"]="alert-circle",
    }
    function index.icon(category,caption)
        if not category then return nil end
        return optionIcons[caption] or (category.id=="Commands" and "command")
            or (category.id=="ArcScriptCenter" and "shield-check")
    end
    local categories,byBody,records,containers={},{},{},{}
    local counts={}
    local active,query=false,""
    local words={}
    local job,saveJob,restoreBounds
    local savedScroll
    local searchConnection
    local publish
    local usageFile="ExperienceSettings/Arcsen/SettingsUsage.json"

    local function folded(text)
        return text:gsub("<[^>]*>"," "):lower()
    end
    function index.keywords(text)
        local normalized=text:sub(1,256)
        if not utf8.len(normalized) then
            local edge=utf8.offset(text,0,257)
            normalized=edge and text:sub(1,edge-1) or ""
        end
        local result={}
        for word in normalized:lower():gmatch("%S+") do result[#result+1]=word end
        return result
    end
    local function matches(caption)
        for _,word in ipairs(words) do if not caption:find(word,1,true) then return false end end
        return true
    end
    function index.normalizeUsage(raw)
        local out={}
        if type(raw)~="table" or raw.version~=1 or type(raw.counts)~="table" then return out end
        for id in pairs(known) do
            local n=raw.counts[id]
            if type(n)=="number" and n%1==0 and n>0 then out[id]=math.min(n,1000000) end
        end
        return out
    end
    function index.order()
        local ordered=table.clone(categories)
        table.sort(ordered,function(a,b)
            local left,right=counts[a.id] or 0,counts[b.id] or 0
            if left~=right then return left>right end
            return a.order<b.order
        end)
        for order,category in ipairs(ordered) do category.body.LayoutOrder=order end
    end
    local function storeUsage()
        local workspace=loc.API and loc.API.Workspace
        -- QA session-only: no persistent settings usage writer.
    end
    function index.loadUsage()
        local workspace=loc.API.Workspace
        counts=index.normalizeUsage(workspace.read(usageFile,4096))
        index.order()
    end
    function index.used(category)
        if not active or not category or not known[category.id] then return end
        counts[category.id]=math.min(1000000,(counts[category.id] or 0)+1)
        if saveJob then return end
        saveJob=task.delay(0.4,function()
            saveJob=nil
            storeUsage()
        end)
    end
    local function queue()
        if job or #words==0 then return end
        job=task.defer(function()
            job=nil
            if active and #words>0 then index.apply() end
        end)
    end
    local function setVisible(record,value)
        record.applied=value
        if record.object.Visible~=value then record.object.Visible=value end
    end
    local function observe(object)
        local record=records[object]
        if record then return record end
        record={object=object,available=object.Visible,applied=object.Visible}
        records[object]=record
        record.signal=object:GetPropertyChangedSignal("Visible"):Connect(function()
            if object.Visible==record.applied then return end
            record.available=object.Visible
            record.applied=object.Visible
            queue()
        end)
        record.destroy=object.Destroying:Connect(function()
            record.signal:Disconnect()
            record.destroy:Disconnect()
            local list=containers[object]
            if list then
                list.add:Disconnect()
                list.remove:Disconnect()
                containers[object]=nil
            end
            if record.captionSignal then record.captionSignal:Disconnect() end
            if record.category then
                local at=table.find(record.category.options,record)
                if at then table.remove(record.category.options,at) end
            end
            records[object]=nil
            queue()
        end)
        return record
    end
    function index.setAvailable(object,value)
        local record=records[object]
        if not record then object.Visible=value; return end
        record.available=value
        -- Availability changes during filtering can remove a result even when
        -- the current Visible property already equals false.
        local category=index.categoryFor(object)
        if #words==0 or (category and category.manual) then
            setVisible(record,value)
            local selector=loc.ActiveSelectUI
            if not value and selector and selector.Frame:IsDescendantOf(object) then selector.CloseSelect() end
        else
            if not value then
                setVisible(record,false)
                local selector=loc.ActiveSelectUI
                if selector and (selector.Frame==object or selector.Frame:IsDescendantOf(object)) then selector.CloseSelect() end
            end
            queue()
        end
    end
    local function observeChildren(parent)
        if containers[parent] then return end
        local list={children={}}
        containers[parent]=list
        local function add(child)
            local owner=records[parent]
            local ui=owner and owner.ui
            if child:IsA("GuiObject") and (not ui or child==ui.Inside) then
                list.children[child]=observe(child)
                queue()
            end
        end
        for _,child in ipairs(parent:GetChildren()) do add(child) end
        list.add=parent.ChildAdded:Connect(add)
        list.remove=parent.ChildRemoved:Connect(function(child) list.children[child]=nil; queue() end)
    end
    function index.categoryFor(parent)
        while parent and parent~=settings do
            if byBody[parent] then return byBody[parent] end
            parent=parent.Parent
        end
    end
    function index.category(id,body,inside,caption)
        local category={id=id,body=body,inside=inside,options={},order=known[id] or #defaultOrder+#categories+1,
            manual=id=="ArcScriptCenter"}
        byBody[body]=category
        categories[#categories+1]=category
        body.LayoutOrder=category.order
        category.record=observe(body)
        local content=observe(inside)
        content.expandable=true
        category.content=content
        if not category.manual then observeChildren(inside) end
        local function readCaption()
            category.caption=folded(caption.Text.." "..(aliases[id] or ""))
            queue()
        end
        readCaption()
        category.record.captionSignal=caption:GetPropertyChangedSignal("Text"):Connect(readCaption)
        body.Destroying:Connect(function()
            local at=table.find(categories,category)
            if at then table.remove(categories,at) end
            byBody[body]=nil
        end)
        return category
    end
    function index.register(category,object,caption,base,ui)
        if not category or category.manual then return end
        local row=observe(object)
        row.category=category
        row.ui=ui
        row.path={}
        local id={base}
        local parent=object.Parent
        while parent and parent~=category.inside do
            local ancestor=observe(parent)
            row.path[#row.path+1]=ancestor
            id[#id+1]=ancestor.id or parent.Name
            observeChildren(parent)
            parent=parent.Parent
        end
        row.id=category.id.."/"..table.concat(id,"/")
        category.options[#category.options+1]=row
        local function readCaption()
            row.caption=folded(base.." "..(caption and caption.Text or "").." "..(rowAliases[base] or ""))
            queue()
        end
        readCaption()
        if caption then row.captionSignal=caption:GetPropertyChangedSignal("Text"):Connect(readCaption) end
    end
    function index.heading(object)
        observe(object).heading=true
    end
    function index.expandable(object)
        observe(object).expandable=true
    end
    function index.isVisible(object)
        while object and object~=settings do
            if object:IsA("GuiObject") and not object.Visible then return false end
            object=object.Parent
        end
        return object==settings
    end
    function index.apply()
        local allow={}
        local reached={}
        local resultCount=0
        local searching=#words>0
        if searching then
            for _,category in ipairs(categories) do
                if not category.record.available then continue end
                local matched=matches(category.caption)
                if category.manual then
                    if matched then allow[category.body]=true; resultCount+=1 end
                    continue
                end
                reached[category.inside]=matched
                for _,row in ipairs(category.options) do
                    if not row.available or not (matched or matches(row.caption)) then continue end
                    local eligible=true
                    for _,ancestor in ipairs(row.path) do
                        if not ancestor.available and not ancestor.expandable then eligible=false; break end
                    end
                    if not eligible then continue end
                    resultCount+=1
                    allow[category.body]=true
                    allow[row.object]=true
                    for _,ancestor in ipairs(row.path) do
                        allow[ancestor.object]=true
                        reached[ancestor.object]=matched
                    end
                end
                if matched and #category.options==0 then
                    allow[category.body]=true
                    resultCount+=1
                end
                if allow[category.body] then allow[category.inside]=true end
            end
        end
        -- Visibility of the actual row remains the application's source of truth.
        -- Search may temporarily expand container records only; it cannot enable rows.
        for _,category in ipairs(categories) do
            setVisible(category.record,category.record.available and (not searching or allow[category.body]==true))
            if not category.manual then
                setVisible(category.content,searching and allow[category.inside]==true or (not searching and category.content.available))
            end
        end
        for parent,list in pairs(containers) do
            for object,record in pairs(list.children) do
                local included=allow[object]==true or record.heading and allow[parent]==true
                    or (reached[parent]==true and not record.category)
                local visible
                if record.expandable then visible=searching and included or (not searching and record.available)
                else visible=record.available and (not searching or included) end
                setVisible(record,visible)
            end
        end
        local selected=loc.ActiveSelectUI
        if selected and selected.Frame:IsDescendantOf(settings) and not index.isVisible(selected.Frame) then
            selected.CloseSelect()
        end
        if publish then publish(searching,resultCount) end
    end
    local function stopJob()
        if job then task.cancel(job); job=nil end
        if restoreBounds then restoreBounds:Disconnect(); restoreBounds=nil end
    end
    function index.search(text)
        local nextWords=index.keywords(text)
        local wasSearching=#words>0
        if not wasSearching and #nextWords>0 then
            savedScroll=settings.CanvasPosition
            settings.CanvasPosition=Vector2.new(0,0)
        end
        words=nextWords
        query=text
        stopJob()
        index.apply()
        if wasSearching and #words==0 and savedScroll then
            local position=savedScroll
            savedScroll=nil
            local function restore()
                stopJob()
                if not active or #words>0 or not settings.Parent then return end
                local max=math.max(0,settings.AbsoluteCanvasSize.Y-settings.AbsoluteWindowSize.Y)
                settings.CanvasPosition=Vector2.new(0,math.clamp(position.Y,0,max))
            end
            restoreBounds=settings:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
                if settings.AbsoluteCanvasSize.Y-settings.AbsoluteWindowSize.Y>=position.Y then restore() end
            end)
            job=task.delay(0.12,function()
                job=nil
                restore()
            end)
        end
    end
    function index.clear()
        index.searchBox.Text=""
        if #words>0 then index.search("") end
    end
    function index.hasQuery() return #words>0 end
    function index.isActive() return active end
    function index.lifecycle(open)
        if active==open then return end
        active=open
        if open then
            searchConnection=index.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if index.searchBox.Text~=query then index.search(index.searchBox.Text) end
            end)
            index.order()
            index.apply()
            return
        end
        if searchConnection then searchConnection:Disconnect(); searchConnection=nil end
        index.search("")
        stopJob()
        index.searchBox.Text=""
        if index.searchBox:IsFocused() then index.searchBox:ReleaseFocus(false) end
        local selected=loc.ActiveSelectUI
        if selected and selected.Frame:IsDescendantOf(settings) then selected.CloseSelect() end
        if saveJob then task.cancel(saveJob); saveJob=nil; storeUsage() end
    end
    function index.attach(page,box,render)
        index.searchBox,publish=box,render
        page.Destroying:Connect(function()
            index.lifecycle(false)
            stopJob()
        end)
    end
end

-- The search bar is a sibling of the scrolling list, so it stays in reach.
do
    local index=loc.SettingsIndex
    local bar=Instance.new("Frame")
    bar.Name="SettingsSearchBar"
    bar.Size=UDim2.new(1,-8,0,25)
    bar.Position=UDim2.fromOffset(4,0)
    bar.BackgroundColor3=Color3.fromRGB(42,50,65)
    bar.BorderSizePixel=0
    bar.Parent=settingsPage
    Corner(0,5,bar)

    local function searchIcon(parent,size)
        local glyph=Instance.new("ImageLabel")
        glyph.Name="SearchIcon"
        glyph.Size=UDim2.fromOffset(size,size)
        glyph.BackgroundTransparency=1
        glyph.Image=loc.ResolveArcsenIcon("search")
        glyph.ImageColor3=Color3.fromRGB(184,207,238)
        glyph.Active=false
        glyph.Interactable=false
        glyph.Parent=parent
        return glyph
    end
    searchIcon(bar,16).Position=UDim2.fromOffset(5,4)
    local box=Instance.new("TextBox")
    box.Name="SearchSettings"
    box.Size=UDim2.new(1,-34,1,0)
    box.Position=UDim2.fromOffset(25,0)
    box.BackgroundTransparency=1
    box.TextColor3=Color3.fromRGB(226,238,254)
    box.PlaceholderColor3=Color3.fromRGB(176,194,217)
    box.PlaceholderText="Search Settings..."
    box.Text=""
    box.RichText=false
    box.ClearTextOnFocus=false
    box.TextSize=15
    box.TextXAlignment=Enum.TextXAlignment.Left
    box.Parent=bar

    local clear=Instance.new("TextButton")
    clear.Name="ClearSettingsQuery"
    clear.Size=UDim2.fromOffset(28,25)
    clear.Position=UDim2.new(1,-28,0,0)
    clear.BackgroundTransparency=1
    clear.TextColor3=box.TextColor3
    clear.TextSize=19
    clear.Text="×"
    clear.Visible=false
    clear.Parent=bar
    clear.Activated:Connect(index.clear)

    local function text(parent,value,size)
        local label=Instance.new("TextLabel")
        label.Size=UDim2.new(1,0,0,size+3)
        label.BackgroundTransparency=1
        label.TextColor3=box.TextColor3
        label.TextSize=size
        label.Text=value
        label.Parent=parent
        return label
    end
    local count=text(settingsPage,"",12)
    count.Name="SettingsSearchCount"
    count.Position=UDim2.fromOffset(5,26)
    count.TextXAlignment=Enum.TextXAlignment.Left
    count.Visible=false

    local empty=Instance.new("Frame")
    empty.Name="SettingsNoResults"
    empty.BackgroundTransparency=1
    empty.Size=UDim2.new(1,-10,0,96)
    empty.LayoutOrder=0
    empty.Visible=false
    empty.Parent=settings
    ListLayout(empty,0,4,"HCenter","VTop","SLayout","FillV")
    searchIcon(empty,17).LayoutOrder=1
    text(empty,"No matching settings",15).LayoutOrder=2
    text(empty,"Try another keyword.",13).LayoutOrder=3
    local reset=Instance.new("TextButton")
    reset.Size=UDim2.fromOffset(96,24)
    reset.LayoutOrder=4
    reset.BackgroundColor3=bar.BackgroundColor3
    reset.TextColor3=box.TextColor3
    reset.TextSize=13
    reset.Text="Clear Search"
    reset.Parent=empty
    Corner(0,4,reset)
    reset.Activated:Connect(index.clear)
    index.attach(settingsPage,box,function(searching,total)
        clear.Visible=box.Text~=""
        box.Size=UDim2.new(1,clear.Visible and -55 or -34,1,0)
        count.Visible=searching
        count.Text=string.format("%d %s",total,total==1 and "match" or "matches")
        empty.Visible=searching and total==0
    end)
    local function fitActiveSelector()
        local ui=loc.ActiveSelectUI
        if ui and ui.Frame:IsDescendantOf(settings) and ui.FitSelect then ui.FitSelect() end
    end
    settings:GetPropertyChangedSignal("CanvasPosition"):Connect(fitActiveSelector)
    settings:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitActiveSelector)
    index.window=function(open) index.lifecycle(open and oset) end
end

local function addset(name, gname, r, g, b, uiandfunction)

  local Body_s = Instance.new("Frame")
  Body_s.Name = tostring(name or "UnknownGroup")
  Body_s.AutomaticSize = Enum.AutomaticSize.Y
  Body_s.BackgroundColor3 = Color3.fromRGB(r or 255, g or 255, b or 255)
  Body_s.Size = UDim2.new(1,0,0,0)
  Body_s.BorderMode = Enum.BorderMode.Inset
  Body_s.BorderSizePixel = 5
  Body_s.BackgroundTransparency = 0.75
  Body_s.Active = false
  Body_s.Parent = settings
  Corner(0,5,Body_s)
  Stroke(Body_s, ASMBorder, r or 255,g or 255,b or 255, LJMRound, 1, 0)
  Gradient(Body_s, 90,0,0, {Color3.fromRGB(r or 255, g or 255, b or 255), Color3.new(1,1,1)}, {0,1})

  local tp = Instance.new("TextLabel")
  tp.Name = "Group"
  tp.Size = UDim2.new(1,-25,0,20)
  tp.BackgroundTransparency = 1
  tp.TextXAlignment = Enum.TextXAlignment.Left
  tp.TextScaled = true
  tp.RichText = true
  tp.TextColor3 = Color3.fromRGB(r or 255, g or 255, b or 255)
  tp.Text = tostring(gname or "Unknown Group")
  tp.Parent = Body_s
  local iconNames = {API="file-sliders", AllowAI="bot", ArcsenSandbox="lock",
      AllowAIFileDownloads="folder", Memory="brain", Updates="history",
      Commands="command", ChatSettings="messages-square", NativeRendering="layout-grid", ArcScriptCenter="shield-check",
      Personalization="user", WorkspaceHistory="history", SavedResponses="save", WorkspaceUsage="line-chart"}
  local iconAsset = loc.ResolveArcsenIcon(iconNames[name])
  if iconAsset then
    local icon = Instance.new("ImageLabel")
    icon.Name = "CategoryIcon"
    icon.Size = UDim2.new(0,16,0,16)
    icon.Position = UDim2.new(0,2,0,2)
    icon.BackgroundTransparency = 1
    icon.Image = iconAsset
    icon.ImageColor3 = tp.TextColor3
    icon.Parent = Body_s
    tp.Position = UDim2.new(0,22,0,0)
    tp.Size = UDim2.new(1,-47,0,20)
  end

  local btn_s = Instance.new("ImageButton")
  btn_s.Name = "more"
  btn_s.Size = UDim2.new(0,20,0,20)
  btn_s.Position = UDim2.new(1,-20,0,0)
  btn_s.BackgroundTransparency = 0.75
  btn_s.BackgroundColor3 = Color3.fromRGB(r or 255, g or 255, b or 255)
  btn_s.Image = "rbxassetid://106910450665586"
  btn_s.Parent = Body_s
  Corner(0,3,btn_s)

  local fm = Instance.new("Frame")
  fm.Name = "Inside"
  fm.Position = UDim2.new(0,0,0,25)
  fm.Size = UDim2.new(1,0,0,0)
  fm.AutomaticSize = Enum.AutomaticSize.Y
  fm.BackgroundTransparency = 1
  fm.BorderMode = Enum.BorderMode.Inset
  fm.BorderSizePixel = 5
  fm.Visible = false
  fm.Parent = Body_s

  local index=loc.SettingsIndex
  index.category(tostring(name),Body_s,fm,tp)
  local function updateArrow()
    btn_s.Image=fm.Visible and "rbxassetid://76063966669126" or "rbxassetid://106910450665586"
  end
  fm:GetPropertyChangedSignal("Visible"):Connect(updateArrow)
  btn_s.MouseButton1Click:Connect(function()
    if not index.hasQuery() or name=="ArcScriptCenter" then index.setAvailable(fm,not fm.Visible) end
  end)

  if type(uiandfunction) == "function" then
    uiandfunction(fm)
  elseif type(uiandfunction) == "table" then
    for _, item in ipairs(uiandfunction) do
      if typeof(item) == "Instance" then
        item.Parent = fm
      elseif type(item) == "function" then
        item(fm)
      end
    end
  end

  return fm

end

-- RC.1.2.3 original lines 3704-3706
loc.API.EscapeRichText = function(value)
    return tostring(value or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
end

-- RC.1.2.3 original lines 3752-3926
-- Composer formatting is stored as sorted, nonoverlapping byte ranges into UTF-8 source.
do
    local model={maxRuns=128,style={Bold=1,Italic=2,Underline=4,Heading1=8,Heading2=16,Heading3=24}}
    loc.API.InputFormatting=model
    local function boundary(text,index)
        local byte=text:byte(index)
        return byte==nil or byte<128 or byte>=192
    end
    local function snap(text,index,forward)
        index=math.clamp(math.floor(index),1,#text+1)
        local delta=forward and 1 or -1
        while not boundary(text,index) do index+=delta end
        return index
    end
    function model.range(text,cursor,anchor)
        cursor=type(cursor)=="number" and cursor>=1 and cursor or #text+1
        anchor=type(anchor)=="number" and anchor>=1 and anchor or cursor
        if cursor==anchor then local pos=snap(text,cursor,false); return pos,pos end
        local first,last=snap(text,math.min(cursor,anchor),false),snap(text,math.max(cursor,anchor),true)
        if utf8.graphemes and utf8.len(text) then
            for a,b in utf8.graphemes(text) do
                if a<first and first<=b then first=a end
                if a<last and last<=b then last=b+1 end
                if a>=last then break end
            end
        end
        return first,last
    end
    local function append(output,first,last,mask)
        if first>=last or mask==0 then return end
        local previous=output[#output]
        if previous and previous[2]==first and previous[3]==mask then previous[2]=last
        else output[#output+1]={first,last,mask} end
    end
    function model.valid(text,runs)
        if type(text)~="string" or type(runs)~="table" or #runs<1 or #runs>model.maxRuns or not utf8.len(text) then return nil end
        local output={}
        local ending=1
        for key in pairs(runs) do
            if type(key)~="number" or key%1~=0 or key<1 or key>#runs then return nil end
        end
        for index=1,#runs do
            local run=runs[index]
            if type(run)~="table" then return nil end
            local first,last,mask=run[1],run[2],run[3]
            if type(first)~="number" or first%1~=0 or first<ending or type(last)~="number" or last%1~=0
                or last<=first or last>#text+1 or not boundary(text,first) or not boundary(text,last)
                or type(mask)~="number" or mask%1~=0 or mask<1 or mask>31 then return nil end
            append(output,first,last,mask)
            ending=last
        end
        return output
    end
    local function segments(runs,first,last,visit,firstRun)
        local at=first
        for index=firstRun or 1,#runs do
            local run=runs[index]
            if run[1]>=last then break end
            local a,b=math.max(at,run[1]),math.min(last,run[2])
            if a<b then
                if at<a then visit(at,a,0) end
                visit(a,b,run[3])
                at=b
            end
            if at>=last then break end
        end
        if at<last then visit(at,last,0) end
    end
    function model.maskAt(runs,position)
        for _,run in ipairs(runs) do
            if run[1]<=position and position<run[2] then return run[3] end
            if run[1]>position then break end
        end
        return 0
    end
    function model.paragraph(text,first,last)
        local before=text:sub(1,first-1):match(".*()\n")
        local ending=text:find("\n",math.max(first,last-1),true)
        return before and before+1 or 1,ending or #text+1
    end
    local function has(mask,flag)
        return flag>=8 and bit32.band(mask,24)==flag or flag<8 and bit32.band(mask,flag)~=0
    end
    function model.selectionState(runs,first,last,pending,flag)
        if first==last then
            return has(pending or model.maskAt(runs,math.max(1,first-1)),flag) and "on" or "off"
        end
        local styled,unstyled=false,false
        segments(runs,first,last,function(_,_,mask)
            if has(mask,flag) then styled=true else unstyled=true end
        end)
        return styled and (unstyled and "mixed" or "on") or "off"
    end
    function model.active(runs,first,last,pending,flag)
        return model.selectionState(runs,first,last,pending,flag)=="on"
    end
    function model.toggle(runs,first,last,pending,flag)
        local remove=model.active(runs,first,last,pending,flag)
        local function change(mask)
            local bits=flag>=8 and 24 or flag
            return bit32.bor(bit32.band(mask,bit32.bnot(bits)),remove and 0 or flag)
        end
        if first==last then return runs,change(pending or model.maskAt(runs,math.max(1,first-1))) end
        local output={}
        for _,run in ipairs(runs) do append(output,run[1],math.min(run[2],first),run[3]) end
        segments(runs,first,last,function(a,b,mask) append(output,a,b,change(mask)) end)
        for _,run in ipairs(runs) do append(output,math.max(run[1],last),run[2],run[3]) end
        if #output>model.maxRuns then return nil end
        return output,pending
    end
    function model.splice(runs,first,last,length,mask)
        local output={}
        local offset=first+length-last
        for _,run in ipairs(runs) do append(output,run[1],math.min(run[2],first),run[3]) end
        append(output,first,first+length,mask or 0)
        for _,run in ipairs(runs) do append(output,math.max(run[1],last)+offset,run[2]+offset,run[3]) end
        return output
    end
    function model.reconcile(old,new,runs,pending)
        if old==new then return runs end
        if not utf8.len(new) or new=="" then return {} end
        if #runs==0 and not pending then return runs end
        local shared=math.min(#old,#new)
        local first=1
        while first<=shared and old:byte(first)==new:byte(first) do first+=1 end
        first=math.min(snap(old,first,false),snap(new,first,false))
        local suffix=0
        while suffix<=shared-first and old:byte(#old-suffix)==new:byte(#new-suffix) do suffix+=1 end
        while suffix>0 and (not boundary(old,#old-suffix+1) or not boundary(new,#new-suffix+1)) do suffix-=1 end
        local mask=pending or model.maskAt(runs,math.max(1,first-1))
        if pending==nil and first==1 and old=="" then mask=0 end
        return model.splice(runs,first,#old-suffix+1,#new-suffix-first+1,mask)
    end
    function model.replace(text,runs,first,last,replacement,pending)
        local value=text:sub(1,first-1)..replacement..text:sub(last)
        local base=pending or model.maskAt(runs,first)
        return value,model.splice(runs,first,last,#replacement,base),first+#replacement
    end
    local fontSizes={22,18,15}
    function model.render(text,runs,semantic)
        if not runs or #runs==0 then return semantic and text or loc.API.EscapeRichText(text) end
        local output={}
        local function write(a,b,mask)
            local value=text:sub(a,b-1)
            if not semantic then value=loc.API.EscapeRichText(value) end
            if value:find("%S") then
                if bit32.btest(mask,4) then value="<u>"..value.."</u>" end
                if bit32.btest(mask,2) then value=semantic and ("*"..value.."*") or ("<i>"..value.."</i>") end
                if bit32.btest(mask,1) then value=semantic and ("**"..value.."**") or ("<b>"..value.."</b>") end
                local heading=bit32.rshift(mask,3)
                if not semantic and heading>0 then value='<font size="'..fontSizes[heading]..'"><b>'..value..'</b></font>' end
            end
            output[#output+1]=value
        end
        if not semantic then segments(runs,1,#text+1,write)
        else
            local at,index=1,1
            while at<=#text do
                while runs[index] and runs[index][2]<=at do index+=1 end
                local run=runs[index]
                if not run then output[#output+1]=text:sub(at); break end
                local ending=text:find("\n",at,true) or #text+1
                local heading=run[1]<=at and bit32.rshift(run[3],3) or 0
                if heading>0 and at<ending then output[#output+1]=string.rep("#",heading).." " end
                segments(runs,at,ending,write,index)
                if ending<=#text then output[#output+1]="\n" end
                at=ending+1
            end
        end
        return table.concat(output)
    end
    function model.messageRuns(message)
        if message.role=="user" and message.richText==true then return model.valid(message.text,message.inputFormats) end
    end
end

-- RC.1.2.3 original lines 3943-3952
    w.clean=function(value,maxBytes,multiline)
        if type(value)~="string" or #value>maxBytes or not utf8.len(value) then return nil end
        if multiline then value=value:gsub("\r\n","\n"):gsub("\r","\n") end
        local check=multiline and value:gsub("[\n\t]","") or value
        if check:find("%c") then return nil end
        for _,cp in utf8.codes(check) do
            if (cp>=0x80 and cp<=0x9f) or (cp>=0x202a and cp<=0x202e) or (cp>=0x2066 and cp<=0x2069) then return nil end
        end
        return value:match("^%s*(.-)%s*$")
    end
do local w=loc.API.Workspace
    w.prefix=function(value,limit)
        if #value<=limit then return value end
        local cut=utf8.offset(value,0,limit+1) or limit+1
        return value:sub(1,cut-1)
    end
    w.dates=function(chat)
        local messages=chat.Messages or {}
        local first=messages[1]
        local last=messages[#messages]
        local created=tonumber(chat.CreatedAt) or (first and tonumber(first.timestamp)) or 0
        local updated=math.max(tonumber(chat.UpdatedAt) or 0,(last and (tonumber(last.editedAt) or tonumber(last.timestamp))) or 0,created)
        return created,updated
    end
    w.rename=function(chat,value)
        local title=w.clean(value,120)
        if not title or title=="" then return false end
        chat.Title=w.redact(title); chat.TitleGenerated=true
        if chat.TitleRequestMeta then chat.TitleRequestMeta.Cancelled=true end
        chat.UpdatedAt=os.time()
        local titleBox=chat.Tab and chat.Tab:FindFirstChild("Name")
        if titleBox then titleBox.Text=chat.Title end
        if w.refreshTabs then w.refreshTabs() end
        return true
    end
    w.titleMatches=function(chat,needle)
        return needle=="" or (w.clean(chat.Title,160) or "New Chat"):lower():find(needle,1,true)~=nil
    end
end
do local w=loc.API.Workspace
    w.historyPage=function(count,requestedEnd,hit)
        local last=math.clamp(math.floor(tonumber(requestedEnd) or count),0,count)
        if hit then last=math.min(count,hit+28) end
        return math.max(1,last-119),last
    end
end
loc.WorkspaceButton=function(parent,caption,color,callback,height)
    local button=Instance.new("TextButton")
    button.AutomaticSize=Enum.AutomaticSize.X
    button.Size=UDim2.fromOffset(0,height or 34)
    button.BorderMode=Enum.BorderMode.Inset
    button.BorderSizePixel=3
    button.TextScaled=false
    button.TextSize=13
    button.RichText=false
    button.Text=caption
    button.TextColor3=Color3.fromRGB(245,245,250)
    button.BackgroundColor3=color
    button.BackgroundTransparency=0.5
    local padding=Instance.new("UIPadding")
    padding.PaddingLeft=UDim.new(0,9)
    padding.PaddingRight=UDim.new(0,9)
    padding.Parent=button
    button.Active=callback~=nil
    button.Interactable=callback~=nil
    button.AutoButtonColor=callback~=nil
    button.TextTransparency=callback and 0 or 0.5
    button.Parent=parent
    Corner(0,5,button)
    if callback then button.Activated:Connect(callback) end
    return button,padding
end

loc.WorkspaceMenuPosition=function(viewWidth,viewHeight,x,y,anchorHeight,width,height)
    if width+8>viewWidth or height+8>viewHeight or y>=viewHeight or y+anchorHeight<=0 or x<0 or x>viewWidth then
        return nil
    end
    local below=y+anchorHeight+4
    local top=below+height<=viewHeight-4 and below or y-height-4
    return math.clamp(x-width,4,viewWidth-width-4),math.clamp(top,4,viewHeight-height-4)
end

loc.CloseWorkspaceMenu=function()
    local state=loc.WorkspaceMenu
    if not state then return end
    loc.WorkspaceMenu=nil
    for _,connection in ipairs(state.connections) do connection:Disconnect() end
    state.overlay:Destroy()
end

loc.API.ChatList = {}

do
    local w=loc.API.Workspace
    scr.Position=UDim2.fromOffset(0,112)
    scr.Size=UDim2.new(1,0,1,-112)
    local searchBar=Instance.new("Frame")
    searchBar.Size=UDim2.new(1,-12,0,34)
    searchBar.Position=UDim2.fromOffset(6,74)
    searchBar.BackgroundColor3=Color3.fromRGB(38,41,50)
    searchBar.BorderMode=Enum.BorderMode.Inset
    searchBar.BorderSizePixel=3
    searchBar.BackgroundTransparency=0.5
    searchBar.Parent=f1
    Corner(0,5,searchBar)
    local icon=Instance.new("ImageLabel")
    icon.BackgroundTransparency=1
    icon.Position=UDim2.fromOffset(6,9)
    icon.Size=UDim2.fromOffset(16,16)
    icon.Image=loc.ResolveArcsenIcon("search") or ""
    icon.Parent=searchBar
    local input=Instance.new("TextBox")
    input.Size=UDim2.new(1,-64,1,0)
    input.Position=UDim2.fromOffset(26,0)
    input.BackgroundTransparency=1
    input.PlaceholderText="Search Chats"
    input.PlaceholderColor3=Color3.fromRGB(181,189,211)
    input.TextColor3=Color3.fromRGB(245,245,250)
    input.TextXAlignment=Enum.TextXAlignment.Left
    input.TextTruncate=Enum.TextTruncate.AtEnd
    input.TextSize=14
    input.ClearTextOnFocus=false
    input.Text=""
    input.Parent=searchBar
    local clear=loc.WorkspaceButton(searchBar,"×",searchBar.BackgroundColor3,function() input.Text="" end)
    clear.AnchorPoint=Vector2.new(1,0)
    clear.Position=UDim2.new(1,-1,0,0)
    clear.Visible=false

    local function historyLabel(order,opacity)
        local label=Instance.new("TextLabel")
        label.Size=UDim2.new(1,-12,0,36)
        label.BackgroundColor3=searchBar.BackgroundColor3
        label.BackgroundTransparency=opacity
        label.TextColor3=input.TextColor3
        label.TextSize=14
        label.TextTruncate=Enum.TextTruncate.AtEnd
        label.TextXAlignment=Enum.TextXAlignment.Left
        label.LayoutOrder=order
        local padding=Instance.new("UIPadding")
        padding.PaddingLeft=UDim.new(0,8)
        padding.PaddingRight=UDim.new(0,8)
        padding.Parent=label
        label.Visible=false
        label.Parent=scr
        Corner(0,5,label)
        return label
    end
    local empty=historyLabel(-1999999998,1)
    empty.Text="No matching chats"
    local archive=historyLabel(-1999999997,0.45)
    archive.Name="LegacyDraftArchive"
    archive.Text="Legacy drafts kept in local chat storage"
    function w.refreshArchivedDrafts()
        archive.Visible=w.legacyDrafts~=nil and next(w.legacyDrafts)~=nil
    end
    local revision,job=0,nil
    w.refreshTabs=function()
        revision+=1
        local token=revision
        if job then task.cancel(job) end
        job=task.delay(0.12,function()
            job=nil
            local needle=(w.clean(input.Text,120) or ""):lower()
            clear.Visible=needle~=""
            local found=false
            for index,tab in ipairs(loc.API.ChatList) do
                if index%64==0 then task.wait(); if revision~=token or not scr.Parent then return end end
                local id=tab.Name
                local chat=loc.API.ChatData[id]
                if chat then
                    local matches=w.titleMatches(chat,needle)
                    tab.Visible=matches or chat.IsHereChat==true or id==loc.API.ActiveChatID
                    tab.LayoutOrder=chat.IsHereChat and -1900000000 or (chat.Pinned and -1000000+index or index)
                    found=found or (matches and not chat.IsHereChat)
                end
            end
            empty.Visible=needle~="" and not found
        end)
    end
    input:GetPropertyChangedSignal("Text"):Connect(w.refreshTabs)
    scr.Destroying:Connect(function()
        revision+=1
        if job then task.cancel(job); job=nil end
    end)
    w.syncTabs=function(id)
        local chat=id and loc.API.ChatData[id]
        local tab=chat and chat.Tab
        if w.selectedTab~=tab then
            local previous=w.selectedTab and w.selectedTab:FindFirstChildOfClass("UIScale")
            if previous then previous.Scale=0.8 end
            local nextScale=tab and tab:FindFirstChildOfClass("UIScale")
            if nextScale then nextScale.Scale=1; tab.Visible=true end
            w.selectedTab=tab
        end
        w.refreshArchivedDrafts()
        w.refreshTabs()
    end
end


-- RC.1.2.3 original lines 14067-14345
local function addchat(file, gen, nchat)
  local state = false

  local btn = Instance.new("TextButton")
  btn.Name = tostring(nchat or "Unknown Chat")
  btn.Size = UDim2.new(1,0,0,40)
  btn.BackgroundColor3 = Color3.fromRGB(255,255,255)
  btn.BorderMode = Enum.BorderMode.Inset
  btn.BorderSizePixel = 5
  btn.BackgroundTransparency = 0.75
  btn.AutomaticSize = Enum.AutomaticSize.Y
  btn.Text = ""
  btn.Parent = scr
  Corner(0,5,btn)

  local scale = Instance.new("UIScale")
  scale.Scale = 0.8
  scale.Parent = btn

  local titleBox = Instance.new("TextBox")
  titleBox.Name = "Name"
  titleBox.Size = UDim2.new(1,-34,0,30)
  titleBox.BackgroundTransparency = 1
  titleBox.TextXAlignment = Enum.TextXAlignment.Left
  titleBox.TextYAlignment = Enum.TextYAlignment.Center
  titleBox.TextSize = 22
  titleBox.TextScaled = true
  titleBox.ClearTextOnFocus = false
  titleBox.TextColor3 = Color3.new(1,1,1)
  titleBox.Active = false
  titleBox.TextEditable = false
  titleBox.Text = tostring(gen or "New Chat")
  titleBox.Parent = btn
  if loc.API and loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
    loc.API.ChatData[tostring(nchat)].TitleLabel = titleBox
    if loc.API.StoredRGBToColor then
      loc.API.StoredBackgroundColor = loc.API.StoredRGBToColor(loc.API.ChatData[tostring(nchat)].TabBackgroundRGB)
      loc.API.StoredTextColor = loc.API.StoredRGBToColor(loc.API.ChatData[tostring(nchat)].TabTextRGB)
      if loc.API.StoredBackgroundColor then btn.BackgroundColor3 = loc.API.StoredBackgroundColor end
      if loc.API.StoredTextColor then titleBox.TextColor3 = loc.API.StoredTextColor end
    end
  end
  titleBox.FocusLost:Connect(function()
    titleBox.TextEditable = false
    titleBox.Active = false
    if loc.API and loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
      if not loc.API.Workspace.rename(loc.API.ChatData[tostring(nchat)],titleBox.Text) then
        titleBox.Text=loc.API.ChatData[tostring(nchat)].Title
      end
      if type(loc.API.SaveChats) == "function" then loc.API.SaveChats() end
    end
  end)

  local more = Instance.new("TextButton")
  more.Name = "More"
  more.Size = UDim2.new(0,30,0,30)
  more.Position = UDim2.new(1,-30,0,0)
  more.Text = "•••"
  more.BorderMode = Enum.BorderMode.Inset
  more.BorderSizePixel = 2
  more.BackgroundTransparency = 0.75
  more.TextScaled = true
  more.TextColor3 = Color3.new(1,1,1)
  more.BackgroundColor3 = Color3.fromRGB(255,255,255)
  more.Parent = btn
  Corner(0,3,more)

  Stroke(btn, ASMBorder, 255,255,255, LJMRound, 1, 0)
  local btn_b = Gradient(btn.UIStroke, 45,0,0,{Color3.new(1,1,1),Color3.new(1,1,1)},{0,0})
  btn_b.Transparency = NumberSequence.new(0)
  btn_b.Parent = btn.UIStroke
  local btn_s = Gradient(new, 45,0,0,{Color3.new(1,1,1),Color3.new(1,1,1),},{0,0.8,0})
  btn_s.Parent = btn

  local options = Instance.new("ScrollingFrame")
  options.Name = "Options"
  options.Position = UDim2.new(0,0,0,34)
  options.Size = UDim2.new(1,0,0,0)
  options.BackgroundColor3 = Color3.fromRGB(0,0,0)
  options.ScrollBarThickness = 0
  options.AutomaticCanvasSize = Enum.AutomaticSize.Y
  options.ScrollingDirection = Enum.ScrollingDirection.Y
  options.CanvasSize = UDim2.new(0,0,0,0)
  options.BorderMode = gpt.BorderMode
  options.BorderSizePixel = 5
  options.Visible = false
  options.Parent = btn
  Corner(0,5,options)
  ListLayout(options,0,5,"HCenter","VTop","SLayout","FillV")

  local del = Instance.new("TextButton")
  del.Name = "Delete"
  del.Size = UDim2.new(1,0,0,30)
  del.BackgroundColor3 = Color3.fromRGB(100,0,0)
  del.BorderMode = Enum.BorderMode.Inset
  del.BorderSizePixel = 3
  del.Text = "Delete"
  del.TextScaled = true
  del.TextColor3 = Color3.new(1,0,0)
  del.Parent = options
  Corner(0,5,del)

  local box = Instance.new("TextBox")
  box.Name = "BCInput"
  box.Size = UDim2.new(1,0,0,30)
  box.BackgroundColor3 = Color3.fromRGB(256,255,255)
  box.BackgroundTransparency = 0.8
  box.BorderMode = Enum.BorderMode.Inset
  box.BorderSizePixel = 3
  box.Text = ""
  box.TextSize = 22
  box.PlaceholderText = "BackgroundColor3: 255,255,255"
  box.TextScaled = true
  box.TextColor3 = Color3.new(1,1,1)
  box.Parent = options
  Corner(0,5,box)

  box.FocusLost:Connect(function()
    loc.API.Color = loc.API.ParseRGB(box.Text)
    if loc.API.Color then
      btn.BackgroundColor3 = loc.API.Color
      if loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
        loc.API.ChatData[tostring(nchat)].TabBackgroundRGB = loc.API.ColorToRGB(loc.API.Color)
        if type(loc.API.SaveChats) == "function" then loc.API.SaveChats() end
      end
    end
  end)

  local box2 = Instance.new("TextBox")
  box2.Name = "TCInput"
  box2.Size = UDim2.new(1,0,0,30)
  box2.BackgroundColor3 = Color3.fromRGB(256,255,255)
  box2.BackgroundTransparency = 0.8
  box2.BorderMode = Enum.BorderMode.Inset
  box2.BorderSizePixel = 3
  box2.Text = ""
  box2.TextSize = 22
  box2.PlaceholderText = "TextColor3: 255,255,255"
  box2.TextScaled = true
  box2.TextColor3 = Color3.new(1,1,1)
  box2.Parent = options
  Corner(0,5,box2)

  box2.FocusLost:Connect(function()
    if loc.API.ParseRGB then
      loc.API.Color = loc.API.ParseRGB(box2.Text)
      if loc.API.Color then
        titleBox.TextColor3 = loc.API.Color
        if loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
          loc.API.ChatData[tostring(nchat)].TabTextRGB = loc.API.ColorToRGB(loc.API.Color)
          if type(loc.API.SaveChats) == "function" then loc.API.SaveChats() end
        end
      end
    end
  end)

  local sta = Instance.new("TextLabel")
  sta.Name = "State"
  sta.Size = UDim2.new(1,0,0,30)
  sta.BackgroundColor3 = Color3.fromRGB(150,150,150)
  sta.BorderMode = Enum.BorderMode.Inset
  sta.BorderSizePixel = 3
  sta.Text = "State: Unknown"
  sta.TextScaled = true
  sta.TextColor3 = Color3.new(1,1,1)
  sta.Parent = options
  Corner(0,5,sta)

  local cid = Instance.new("TextLabel")
  cid.Name = "ChatID"
  cid.Size = UDim2.new(1,0,0,30)
  cid.BackgroundColor3 = Color3.fromRGB(255,255,255)
  cid.BorderMode = Enum.BorderMode.Inset
  cid.BorderSizePixel = 3
  cid.Text = "ChatID: " .. tostring(nchat or "Unknown")
  cid.TextScaled = true
  cid.TextColor3 = Color3.new(0,0,0)
  cid.Parent = options
  Corner(0,5,cid)

  if loc.API and loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
    loc.API.ChatData[tostring(nchat)].StateLabel = sta
    loc.API.ChatData[tostring(nchat)].ChatIDLabel = cid
    sta.Text = "State: " .. tostring(loc.API.ChatData[tostring(nchat)].State or "Normal")
    loc.API.StoredStateBackground = loc.API.StoredRGBToColor(loc.API.ChatData[tostring(nchat)].StateBackgroundRGB)
    loc.API.StoredStateText = loc.API.StoredRGBToColor(loc.API.ChatData[tostring(nchat)].StateTextRGB)
    loc.API.DefaultStatePalette = loc.API.StatePalette[loc.API.ChatData[tostring(nchat)].State or "Normal"] or loc.API.StatePalette.Normal
    sta.BackgroundColor3 = loc.API.StoredStateBackground or loc.API.DefaultStatePalette[1]
    sta.TextColor3 = loc.API.StoredStateText or loc.API.DefaultStatePalette[2]
  end

  del.MouseButton1Click:Connect(function()
    scale.Scale = 0
    if loc.API and loc.API.ChatData then
      loc.API.DeleteCandidate = loc.API.ChatData[tostring(nchat)]
      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.RequestMeta then
        loc.API.DeleteCandidate.RequestMeta.Cancelled = true
        loc.API.Workspace.stopWatchdog(loc.API.DeleteCandidate.RequestMeta)
      end
      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.TitleRequestMeta then
        loc.API.DeleteCandidate.TitleRequestMeta.Cancelled = true
      end
      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.IsDraft and loc.API.ActiveChatID == tostring(nchat) then
        loc.API.RestoringDraft = true
        c_box.Text = ""
        loc.API.RestoringDraft = false
        loc.API.PendingInputFiles = {}
        if type(loc.API.RefreshPendingAttachmentUI) == "function" then loc.API.RefreshPendingAttachmentUI() end
      end
      if loc.API.LastRenderedCounts then loc.API.LastRenderedCounts[tostring(nchat)]=nil end
      if loc.API.StopChatTabBlink then loc.API.StopChatTabBlink(tostring(nchat)) end
      loc.API.ChatData[tostring(nchat)] = nil
      if loc.API.ActiveChatID == tostring(nchat) then
        loc.API.ActiveChatID = nil
        if type(loc.API.RenderChat) == "function" then loc.API.RenderChat(nil) end
      end
      if type(loc.API.SaveChats) == "function" then loc.API.SaveChats() end
    end
    for i = #loc.API.ChatList, 1, -1 do
      if loc.API.ChatList[i] == btn then table.remove(loc.API.ChatList, i) end
    end
    btn:Destroy()
    loc.API.Workspace.refreshTabs()
  end)

  more.MouseButton1Click:Connect(function()
    if state == false then
      state = true
      more.Text = "X"
      options.Visible = true
      Tween(options, {Size = UDim2.new(1,0,0,150)}, 0.2)
    else
      state = false
      more.Text = "•••"
      options.Size = UDim2.new(1,0,0,0)
      options.Visible = false
    end
  end)

  table.insert(loc.API.ChatList, btn)

  -- Keep the tab stroke available for message-notification effects.
  btn:SetAttribute("ArcsenChatID", tostring(nchat or ""))

  btn.MouseButton1Click:Connect(function()
    if loc.API.PolicyReadOnly == true then return end
    if loc.API and type(loc.API.EditingMessage) == "table"
      and tostring(loc.API.EditingMessage.ChatID) ~= tostring(nchat)
      and type(loc.API.CancelMessageEdit) == "function" then
      loc.API.CancelMessageEdit(nil, nil, nil, true)
    end
    if loc.API and loc.API.ChatData and loc.API.ChatData[tostring(nchat)] then
      -- Only opening/reading a chat should acknowledge unread notifications.
      -- Selecting a tab while Arcsen itself is closed must not stop its pulse.
      if type(loc.API.RenderChat) == "function" then loc.API.RenderChat(tostring(nchat)) end
    end

    loc.API.LastTabTap = loc.API.LastTabTap or {}
    if loc.API.LastTabTap[tostring(nchat)]
        and os.clock() - loc.API.LastTabTap[tostring(nchat)] <= 0.55 then
      titleBox.TextEditable = true
      titleBox.Active = true
      titleBox:CaptureFocus()
      loc.API.LastTabTap[tostring(nchat)] = nil
    else
      loc.API.LastTabTap[tostring(nchat)] = os.clock()
    end
  end)

  loc.API.Workspace.refreshTabs()
  return btn
end
loc.API.Workspace.sameDraftAttachments=function(previous,attachments)
    if not previous or not previous.attachmentQuotaCharged or #(previous.attachments or {})~=#attachments then return false end
    for index,file in ipairs(attachments) do
        local prior=previous.attachments[index]
        if file.path~=prior.path or file.kind~=prior.kind or file.name~=prior.name then return false end
    end
    return true
end

loc.API.Workspace.recordSubmission=function(chat,message,files)
    if chat.IsDraft then
        local previous=chat.Messages[1]
        message.WorkspaceID=previous and previous.WorkspaceID
        chat.DraftText=message.text
        chat.DraftAttachments=table.clone(files)
        chat.Title=loc.API.DraftChatTitle(message.text)
        chat.Messages[1]=message
        return previous==nil
    end
    table.insert(chat.Messages,message)
    return true
end

loc.API.Workspace.restoreDraft=function(_,chat)
    if not chat.IsDraft then return end
    local user=chat.Messages[1]
    if user and user.role=="user" then
        user.canRetry=true
        if chat.DraftText==nil then chat.DraftText=user.text end
        if chat.DraftAttachments==nil then chat.DraftAttachments=user.attachments end
    end
end

loc.API.Workspace.promoteDraft=function(id,chat)
    if not chat.IsDraft then return false end
    for _,message in ipairs(chat.Messages) do
        if message.role=="assistant" then
            chat.IsDraft=false
            chat.DraftSaved=nil
            chat.DraftText=nil
            chat.DraftAttachments=nil
            chat.Tab=chat.Tab or addchat(nil,chat.Title,id)
            loc.API.Workspace.syncTabs(loc.API.ActiveChatID)
            return true
        end
    end
    return false
end

loc.API.ColorToRGB = function(color)
    return {
        math.floor(color.R * 255 + 0.5),
        math.floor(color.G * 255 + 0.5),
        math.floor(color.B * 255 + 0.5)
    }
end

loc.API.StoredRGBToColor = function(values)
    if type(values) ~= "table" then return nil end
    if not tonumber(values[1]) or not tonumber(values[2]) or not tonumber(values[3]) then return nil end
    return Color3.fromRGB(
        math.clamp(math.floor(tonumber(values[1])), 0, 255),
        math.clamp(math.floor(tonumber(values[2])), 0, 255),
        math.clamp(math.floor(tonumber(values[3])), 0, 255)
    )
end

loc.API.StatePalette = {
    ["Excellent"] = {Color3.fromRGB(28, 130, 75), Color3.fromRGB(255, 255, 255)},
    ["Good"] = {Color3.fromRGB(46, 139, 87), Color3.fromRGB(255, 255, 255)},
    ["Quite good"] = {Color3.fromRGB(80, 145, 100), Color3.fromRGB(255, 255, 255)},
    ["A little bit good"] = {Color3.fromRGB(126, 153, 84), Color3.fromRGB(20, 25, 15)},
    ["Normal"] = {Color3.fromRGB(110, 120, 135), Color3.fromRGB(255, 255, 255)},
    ["Abnormal"] = {Color3.fromRGB(220, 160, 45), Color3.fromRGB(25, 20, 10)},
    ["Bad"] = {Color3.fromRGB(205, 105, 65), Color3.fromRGB(20, 10, 5)},
    ["Very bad"] = {Color3.fromRGB(185, 55, 65), Color3.fromRGB(255, 255, 255)},
    ["Critical"] = {Color3.fromRGB(120, 20, 45), Color3.fromRGB(255, 255, 255)},
    ["Muted"] = {Color3.fromRGB(90, 90, 100), Color3.fromRGB(255, 255, 255)}
}

-- RC.1.2.3 original lines 4904-4922
loc.API.LayoutUnits={}
do
    local units=loc.API.LayoutUnits
    function units.scale(object)
        local scale=1
        while object do
            if object.FindFirstChildOfClass then
                local modifier=object:FindFirstChildOfClass("UIScale")
                local factor=modifier and modifier.Scale
                if type(factor)=="number" and factor>0 and factor<math.huge then scale*=factor end
            end
            object=object.Parent
        end
        return scale
    end
    function units.width(object)
        return object.AbsoluteSize.X/units.scale(object)
    end
end

local function ding(message)
    vers.RichText=false
    vers.Text=tostring(message)
end

-- RC.1.2.3 original lines 20918-21334
-- The native TextBox remains the editable source. The menu shows a local RichText preview.
do
    local model=loc.API.InputFormatting
    local edit={}
    loc.API.ComposerEditor=edit
    local source,runs,pending=c_box.Text,{},nil
    local cursor,anchor=-1,-1
    local writing=false
    local captureJob
    local menu,preview,excerpt,rows
    local connections={}
    local button=Instance.new("ImageButton")
    button.Name="ChatEdit"
    button.Size=UDim2.fromOffset(40,40)
    button.Position=UDim2.new(1,-85,0,0)
    button.BorderMode=Enum.BorderMode.Inset
    button.BorderSizePixel=4
    button.BackgroundColor3=c_b_more.BackgroundColor3
    button.Image=""
    button.ZIndex=1
    button.Parent=c_input
    Corner(0,8,button)
    local icon=Instance.new("ImageLabel")
    icon.Name="EditIcon"
    icon.AnchorPoint=Vector2.new(0.5,0.5)
    icon.Position=UDim2.fromScale(0.5,0.5)
    icon.Size=UDim2.fromOffset(18,18)
    icon.BackgroundTransparency=1
    icon.Image=loc.ResolveArcsenIcon("pencil") or ""
    icon.Active=false
    icon.Interactable=false
    icon.ZIndex=1
    icon.Parent=button

    local function capture()
        if writing or not c_box:IsFocused() then return end
        local nextCursor,nextAnchor=c_box.CursorPosition,c_box.SelectionStart
        if type(nextCursor)~="number" or nextCursor<1 or type(nextAnchor)~="number" then return end
        if nextCursor==cursor and nextAnchor==anchor then return end
        cursor,anchor=nextCursor,nextAnchor
        return true
    end
    local function cancelCapture()
        if captureJob then task.cancel(captureJob); captureJob=nil end
    end
    local function restore()
        if not c_box.TextEditable or loc.API.PolicyReadOnly then return end
        cancelCapture()
        local first,last=model.range(source,cursor,anchor)
        local reverse=anchor>=1 and cursor<anchor
        writing=true
        -- Some IMEs discard programmatic selections. Keep the edit even if native restoration fails.
        pcall(function()
            if not c_box:IsFocused() then c_box:CaptureFocus() end
            c_box.CursorPosition=reverse and first or last
            c_box.SelectionStart=first==last and -1 or (reverse and last or first)
        end)
        writing=false
    end
    function edit.isOpen() return menu~=nil end
    function edit.close()
        if not menu then return end
        local owned=menu
        menu,preview,excerpt,rows=nil,nil,nil,nil
        owned:Destroy()
        if loc.ComposerLayout then loc.ComposerLayout.apply() end
    end
    local function enabled()
        local active=loc.API.ActiveChatID and loc.API.ChatData[loc.API.ActiveChatID]
        return loc.API.ChatPreferences and loc.API.ChatPreferences.UserRichText==true and not (active and active.IsHereChat)
    end
    local stateAppearance={
        on={"✓",135,227,170},off={"×",248,153,159},mixed={"◐",218,215,230},unavailable={"—",169,173,187},
    }
    function edit.refresh()
        if not menu then return end
        local allowed=enabled()
        local editable=allowed and c_box.TextEditable and not loc.API.PolicyReadOnly
        local first,last=model.range(source,cursor,anchor)
        local paragraphStart,paragraphEnd=model.paragraph(source,first,last)
        for _,row in ipairs(rows) do
            local start,stop=first,last
            if row.flag>=8 then start,stop=paragraphStart,paragraphEnd end
            local state=editable and model.selectionState(runs,start,stop,pending,row.flag) or "unavailable"
            local appearance=stateAppearance[state]
            row.indicator.Text=appearance[1]
            row.indicator.TextColor3=Color3.fromRGB(appearance[2],appearance[3],appearance[4])
            row.indicator:SetAttribute("FormattingState",state)
        end
        local snippet=source
        local shown=runs
        local truncated=false
        if #source>600 then
            local start=math.max(1,first-150)
            start=select(1,model.range(source,start,start+1))
            local _,stop=model.range(source,math.min(#source+1,start+450),math.min(#source+1,start+451))
            truncated=true
            shown={}
            if stop-start>700 then
                snippet="…"
            else
                snippet=source:sub(start,stop-1)
                for _,run in ipairs(runs) do
                    local a,b=math.max(run[1],start),math.min(run[2],stop)
                    if a<b then shown[#shown+1]={a-start+1,b-start+1,run[3]} end
                end
            end
        end
        excerpt.Text=truncated and "ChatBox Preview (excerpt)" or "ChatBox Preview"
        if source=="" then
            snippet="Aa"
            shown=pending and {{1,3,pending}} or nil
        end
        local rgb=loc.API.ChatPreferences and loc.API.ChatPreferences.UserColor or {100,180,255}
        local color=Color3.fromRGB(rgb[1],rgb[2],rgb[3])
        preview.Message.RichText=allowed==true
        preview.Message.Text=allowed and model.render(snippet,shown,false) or snippet
        preview.Message.TextColor3=color
        preview.Message.BackgroundColor3=color
        if preview.Stroke then preview.Stroke.Color=color end
    end
    local function write(text,styles,typing,at,selection)
        cancelCapture()
        writing=true
        local ok=pcall(function() c_box.Text=text end)
        if not ok or c_box.Text~=text then
            c_box.Text=source
            writing=false
            return false
        end
        source,runs,pending=text,styles or {},typing
        cursor,anchor=at or #source+1,selection or -1
        writing=false
        edit.refresh()
        return true
    end
    function edit.reset(text,styles,typing,position,selection)
        local written=write(text or "",model.valid(text or "",styles),typing,position,selection)
        if written and c_box:IsFocused() then restore() end
        return written
    end
    function edit.snapshot()
        capture()
        return {runs=model.valid(source,runs),pending=pending,cursor=cursor,anchor=anchor}
    end
    function edit.submitted(text)
        return enabled() and text==source and model.valid(source,runs) or nil
    end
    local function connect(signal,fn)
        connections[#connections+1]=signal:Connect(fn)
    end
    connect(c_box:GetPropertyChangedSignal("Text"),function()
        if writing then return end
        local value=c_box.Text
        if not utf8.len(value) then
            write(source,runs,pending,cursor,anchor)
            return
        end
        runs=model.reconcile(source,value,runs,enabled() and pending or nil)
        source=value
        if #runs>model.maxRuns then
            runs={}
            ding("Formatting range limit reached. Input text was kept.",3,255,190,100)
        end
        edit.refresh()
    end)
    local function captureForAction()
        if capture() then edit.refresh() end
    end
    local function queueCapture()
        if writing or captureJob then return end
        -- Roblox can signal the cursor and anchor separately. Read both after the focus/selection change settles.
        captureJob=task.defer(function()
            captureJob=nil
            captureForAction()
        end)
    end
    for _,key in ipairs({"CursorPosition","SelectionStart"}) do
        connect(c_box:GetPropertyChangedSignal(key),queueCapture)
    end
    connect(c_box.Focused,queueCapture)
    connect(c_box:GetPropertyChangedSignal("TextEditable"),edit.refresh)
    local function copy()
        if loc.API.PolicyReadOnly then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Copy.")
    end
    local function paste()
        if loc.API.PolicyReadOnly or not c_box.TextEditable then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Paste.")
    end
    local function format(flag)
        if not c_box.TextEditable or loc.API.PolicyReadOnly then return end
        if not enabled() then ding("Enable User Message RichText in Chat Settings to format.",3,255,190,100); return end
        local first,last=model.range(source,cursor,anchor)
        if flag>=8 then first,last=model.paragraph(source,first,last) end
        local changed,typing=model.toggle(runs,first,last,pending,flag)
        if not changed then ding("Formatting range limit reached.",3,255,190,100); return end
        runs,pending=changed,typing
        edit.refresh()
        restore()
    end
    function edit.position(size,composerTop,top,otherWidth)
        if not menu then return end
        local bottom=math.clamp(composerTop-4,0,size.Y)
        local height=math.clamp(bottom-top,0,336)
        local right=size.X-5-(otherWidth and otherWidth+5 or 0)
        local width=math.clamp(right-5,0,232)
        menu.Visible=c_input.Visible and not loc.API.PolicyReadOnly and width>36 and height>32
        menu.Size=UDim2.fromOffset(width,height)
        menu.Position=UDim2.fromOffset(right-width,bottom)
    end
    local function open()
        if menu then edit.close(); return end
        if loc.API.PolicyReadOnly or not c_box.TextEditable then return end
        capture()
        menu=Instance.new("ScrollingFrame")
        menu.Name="ComposerEditMenu"
        menu.AnchorPoint=Vector2.new(0,1)
        menu.BackgroundColor3=c_options.BackgroundColor3
        menu.BorderMode=Enum.BorderMode.Inset
        menu.BorderSizePixel=2
        menu.ScrollBarThickness=3
        menu.AutomaticCanvasSize=Enum.AutomaticSize.Y
        menu.ScrollingDirection=Enum.ScrollingDirection.Y
        menu.CanvasSize=UDim2.fromOffset(0,0)
        menu.ClipsDescendants=true
        menu.ZIndex=1
        -- Mount after ChatFrame and ChatInput so sibling ordering puts the panel above the chat background.
        menu.Parent=chat
        local owned=menu
        owned.Destroying:Connect(function()
            if menu==owned then menu,preview,excerpt,rows=nil,nil,nil,nil end
        end)
        Corner(0,5,menu)
        ListLayout(menu,0,2,"HCenter","VTop","SLayout","FillV")
        local order=0
        local function mount(row,height)
            order+=1
            row.LayoutOrder=order
            row.ZIndex=1
            row.Size=UDim2.new(1,-14,0,height)
            row.Parent=menu
            return row
        end
        local function label(parent,name,caption,position,size)
            local item=Instance.new("TextLabel")
            item.Name=name
            item.Text=caption
            item.Position=position
            item.Size=size
            item.BackgroundTransparency=1
            item.Font=Enum.Font.SourceSans
            item.TextSize=15
            item.TextXAlignment=Enum.TextXAlignment.Left
            item.TextTruncate=Enum.TextTruncate.AtEnd
            item.TextColor3=c_box.TextColor3
            item.ZIndex=1
            item.Parent=parent
            return item
        end
        local function category(caption)
            local section=mount(Instance.new("Frame"),22)
            section.BackgroundTransparency=1
            local title=label(section,"Category",caption,UDim2.fromOffset(4,0),UDim2.new(1,-8,1,0))
            title.Font=Enum.Font.SourceSansSemibold
            return title,section
        end
        local function divider()
            local row=mount(Instance.new("Frame"),1)
            row.BorderSizePixel=0
            row.BackgroundColor3=c_box.TextColor3
            row.BackgroundTransparency=0.68
        end
        local function item(name,asset,sample,callback)
            local row=mount(Instance.new("TextButton"),30)
            row.Name=name
            row.Text=""
            row.BorderSizePixel=0
            row.BackgroundColor3=c_b_more.BackgroundColor3
            Corner(0,4,row)
            local flag=model.style[name]
            label(row,"Title",name,UDim2.fromOffset(31,0),UDim2.new(1,flag and -59 or -35,1,0))
            if asset then
                local glyph=Instance.new("ImageLabel")
                glyph.Name="RowIcon"
                glyph.Image=loc.ResolveArcsenIcon(asset) or ""
                glyph.Position=UDim2.new(0,7,0.5,-8)
                glyph.Size=UDim2.fromOffset(16,16)
                glyph.BackgroundTransparency=1
                glyph.ImageColor3=c_box.TextColor3
                glyph.ZIndex=1
                glyph.Parent=row
            else
                local glyph=label(row,"RowIcon",sample,UDim2.fromOffset(6,0),UDim2.new(0,20,1,0))
                glyph.RichText=true
                glyph.TextXAlignment=Enum.TextXAlignment.Center
            end
            if flag then
                local indicator=label(row,"State","",UDim2.new(1,-24,0.5,-9),UDim2.fromOffset(18,18))
                indicator.TextXAlignment=Enum.TextXAlignment.Center
                indicator.TextSize=17
                indicator.BackgroundColor3=c_options.BackgroundColor3
                indicator.BackgroundTransparency=0
                Corner(1,0,indicator)
                rows[#rows+1]={indicator=indicator,flag=flag}
            end
            row.InputBegan:Connect(captureForAction)
            row.Activated:Connect(callback)
            return row
        end
        rows={}
        local title,header=category("My Input")
        header.Size=UDim2.new(1,-14,0,32)
        title.Size=UDim2.new(1,-64,1,0)
        local close=Instance.new("TextButton")
        close.Name="Close"
        close.Text="Close"
        close.Size=UDim2.fromOffset(55,30)
        close.Position=UDim2.new(1,-55,0,0)
        close.TextColor3=c_box.TextColor3
        close.TextSize=14
        close.BackgroundColor3=c_b_more.BackgroundColor3
        close.BorderSizePixel=0
        close.ZIndex=1
        close.Parent=header
        Corner(0,4,close)
        close.Activated:Connect(edit.close)
        item("Copy","copy",nil,copy)
        item("Paste","file-text",nil,paste)
        item("Clear Input","trash-2",nil,function()
            if loc.API.PolicyReadOnly or not c_box.TextEditable then return end
            if edit.reset("",nil,nil,1,-1) then
                ding("Input text cleared.",2,150,210,255)
            end
        end)
        divider()
        category("Formatting")
        for _,style in ipairs({{"Bold","<b>B</b>"},{"Italic","<i>I</i>"},{"Underline","<u>U</u>"}}) do
            local flag=model.style[style[1]]
            item(style[1],nil,style[2],function() format(flag) end)
        end
        divider()
        category("Headings")
        for level=1,3 do
            local name="Heading"..level
            local flag=model.style[name]
            item(name,nil,"H"..level,function() format(flag) end)
        end
        divider()
        excerpt=category("ChatBox Preview")
        local bubble=mount(Instance.new("ScrollingFrame"),78)
        bubble.Name="ChatBoxPreview"
        bubble.BackgroundColor3=c_scr.BackgroundColor3
        bubble.BorderSizePixel=0
        bubble.ScrollBarThickness=3
        bubble.CanvasSize=UDim2.fromOffset(0,0)
        bubble.AutomaticCanvasSize=Enum.AutomaticSize.Y
        bubble.ScrollingDirection=Enum.ScrollingDirection.Y
        Corner(0,5,bubble)
        local _,view=meg("Aa","","Right",false,100,180,255,nil,{PresentationParent=bubble,SpeakerType="user"})
        preview=view
        view.Name.Visible=false
        view.Direction.Size=UDim2.new(1,-8,0,0)
        view.Out.Size=UDim2.fromScale(1,0)
        view.Out.AutomaticSize=Enum.AutomaticSize.Y
        view.Message.Size=UDim2.fromScale(1,0)
        view.Message.AutomaticSize=Enum.AutomaticSize.Y
        for _,child in ipairs(bubble:GetDescendants()) do
            if child:IsA("GuiObject") then child.ZIndex=1 end
        end
        edit.refresh()
        if loc.ComposerLayout then loc.ComposerLayout.apply() end
    end
    c_box.RichText=false
    button.InputBegan:Connect(captureForAction)
    button.Activated:Connect(open)
    c_box.Destroying:Connect(function()
        cancelCapture()
        if menu then menu:Destroy() end
        for _,connection in ipairs(connections) do connection:Disconnect() end
    end)
end

-- RC.1.2.3 original lines 21336-21581
-- Adaptive composer layout keeps the attachment strip above the measured chat viewport.
do
    local controller={}
    loc.ComposerLayout=controller
    local minimum,gap,strip,stripGap=50,5,100,5
    function controller.measure(height,attachment,required,enabled)
        height=math.max(0,math.floor(height))
        local base=math.max(0,height-minimum-gap)
        local attachmentHeight=attachment and math.min(strip,base) or 0
        local offset=attachment and math.min(base,attachmentHeight+stripGap) or 0
        local available=base-offset
        local limit=math.floor(available*0.30)
        local extra=enabled and math.clamp(math.ceil(required)-minimum,0,limit) or 0
        return {
            input=math.min(height,minimum+extra),frame=base-extra,attachment=attachmentHeight,
            offset=offset,available=available,remaining=available-extra,expansion=extra,limit=limit,
        }
    end
    function controller.keyboardInset(y,width,height,x,position,keyboardSize,screen,composerHeight)
        if not position or not keyboardSize or keyboardSize.Y<=0 or keyboardSize.X<=0 then return 0 end
        local bottom=y+height
        local keyboardRight=position.X+keyboardSize.X
        local keyboardBottom=position.Y+keyboardSize.Y
        if position.X>=x+width or keyboardRight<=x or position.Y>=bottom or keyboardBottom<=y then return 0 end
        local screenWidth=screen and screen.X>0 and screen.X or width
        local screenBottom=screen and screen.Y>0 and screen.Y or bottom
        local docked=keyboardSize.X>=screenWidth*0.82 and keyboardBottom>=screenBottom-24
        if docked then return math.clamp(bottom-position.Y,0,height) end
        -- A floating IME only warrants a lift when it intersects the composer itself.
        if keyboardBottom<=bottom-composerHeight then return 0 end
        return math.clamp(bottom-position.Y,0,height*0.30)
    end

    local viewport=Instance.new("ScrollingFrame")
    viewport.Name="ChatInputScroll"
    viewport.BackgroundTransparency=1
    viewport.BorderSizePixel=0
    viewport.ScrollingDirection=Enum.ScrollingDirection.Y
    viewport.AutomaticCanvasSize=Enum.AutomaticSize.None
    viewport.ScrollBarThickness=3
    viewport.ElasticBehavior=Enum.ElasticBehavior.Never
    viewport.CanvasSize=UDim2.fromOffset(0,0)
    viewport.CanvasPosition=Vector2.new(0,0)
    viewport.ClipsDescendants=true
    viewport.Parent=c_input
    c_box.TextScaled=false
    c_box.TextWrapped=true
    c_box.BorderSizePixel=0
    c_box.Parent=viewport

    local left,right,vertical=6,11,7
    local pending,destroyed
    local connections={}
    local current,caret
    local fitSlack=0
    local function connect(signal,fn)
        connections[#connections+1]=signal:Connect(fn)
    end
    local function set(object,key,value)
        if object[key]~=value then object[key]=value end
    end
    local function textHeight(text,width)
        if text=="" then text="Mg" elseif text:sub(-1)=="\n" then text..=" " end
        local ok,value=pcall(function()
            return s.TextService:GetTextSize(text,c_box.TextSize,c_box.Font,Vector2.new(width,1000000))
        end)
        local height=ok and value.Y or (c_box.TextBounds and c_box.TextBounds.Y or c_box.TextSize)
        return math.max(c_box.TextSize,math.ceil(height))
    end
    local function scrollCaret()
        if destroyed or not caret or not c_box:IsFocused() or not current or not viewport.ScrollingEnabled then return end
        local cursor=c_box.CursorPosition
        if not cursor or cursor<1 then return end
        caret=false
        local value=c_box.Text
        local first=loc.API.InputFormatting.range(value,cursor,cursor)
        local above=textHeight(value:sub(1,first-1),current.width)
        local y=viewport.CanvasPosition.Y
        local bottom=current.top+above+vertical
        local top=math.max(0,bottom-c_box.TextSize-vertical*2)
        local desired=y
        if top<y then desired=top
        elseif bottom>y+current.input then desired=bottom-current.input end
        desired=math.clamp(desired,0,math.max(0,current.canvas-current.input))
        if desired~=y then viewport.CanvasPosition=Vector2.new(0,desired) end
    end
    local function keyboardInset(composerHeight)
        local service=s.UserInputService
        local ok,position,size=pcall(function()
            if not service.OnScreenKeyboardVisible then return nil end
            local focus=service:GetFocusedTextBox()
            if not focus or not focus:IsDescendantOf(chat) then return nil end
            return service.OnScreenKeyboardPosition,service.OnScreenKeyboardSize
        end)
        if not ok or not position then return 0 end
        local pos,bounds=chat.AbsolutePosition,chat.AbsoluteSize
        local camera=workspace and workspace.CurrentCamera
        local screen=camera and camera.ViewportSize
        return math.floor(controller.keyboardInset(pos.Y,bounds.X,bounds.Y,pos.X,position,size,screen,composerHeight))
    end
    local tools={c_b_send,c_b_more,c_input:FindFirstChild("ChatEdit")}
    local function toolsWidth(width)
        local start=width
        for _,tool in ipairs(tools) do
            start=math.min(start,tool.Position.X.Scale*width+tool.Position.X.Offset)
        end
        return math.max(1,math.floor(start-5))
    end
    function controller.apply()
        if destroyed then return end
        if pending then task.cancel(pending); pending=nil end
        local scale=loc.API.LayoutUnits and loc.API.LayoutUnits.scale(chat) or 1
        local physical=chat.AbsoluteSize
        if physical.X<1 or physical.Y<1 then return end
        local size=Vector2.new(physical.X/scale,physical.Y/scale)
        local viewportWidth=toolsWidth(size.X)
        local width=math.max(1,viewportWidth-left-right)
        local text=c_box.Text
        local preferences=loc.API.ChatPreferences
        local nextSize=preferences and preferences.InputTextSize
        if nextSize and c_box.TextSize~=nextSize then
            c_box.TextSize=nextSize
            caret=true
        end
        local sameText=current and current.text==text and current.width==width
            and current.font==c_box.Font and current.size==c_box.TextSize
        local oneLine=sameText and current.oneLine or textHeight("Mg",100000)
        local measured=sameText and current.measured or textHeight(text,width)
        local lineHeight=measured
        local nativeSize=c_box.AbsoluteSize
        local sameWidth=math.abs(nativeSize.X/scale-width)<=1
        if not sameText then fitSlack=0 end
        if sameText and sameWidth then
            if c_box.TextBounds then lineHeight=math.max(measured,math.ceil(c_box.TextBounds.Y/scale)) end
            -- TextBounds can omit clipped lines. Only add headroom after Roblox has applied the last box height.
            if current.multi and nativeSize.Y/scale>=current.boxHeight and c_box.TextFits==false then
                fitSlack=math.min(oneLine*3,fitSlack+oneLine)
            end
        end
        local multi=text~="" and (text:find("\n",1,true)~=nil or lineHeight>oneLine)
        local required=multi and lineHeight+2*vertical or oneLine+2*vertical
        local attachments=#(loc.API.PendingInputFiles or {})>0
        local resize=not preferences or preferences.AutoResizeInput~=false
        local natural=controller.measure(size.Y,attachments,required,resize)
        local keyboard=math.floor(keyboardInset(natural.input*scale)/scale)
        local layout=keyboard==0 and natural or controller.measure(size.Y-keyboard,attachments,required,resize)
        local surface=UDim2.new(1,0,0,layout.frame)
        local scrollOffset=UDim2.fromOffset(0,layout.offset)
        local scrollSize=UDim2.new(1,0,1,-layout.offset)
        local composerOffset=-layout.input-keyboard
        local composerTop=size.Y+composerOffset
        local changed=c_fr.Size~=surface or c_scr.Position~=scrollOffset or c_scr.Size~=scrollSize
        if changed and loc.API.ChatScroll and loc.API.ChatScroll.viewportChanging then loc.API.ChatScroll.viewportChanging() end
        set(c_input,"Size",UDim2.new(1,0,0,layout.input))
        set(c_input,"Position",UDim2.new(0,0,1,composerOffset))
        set(c_fr,"Size",surface)
        set(c_attach,"Visible",layout.attachment>0)
        set(c_attach,"Size",UDim2.new(1,0,0,layout.attachment))
        set(c_scr,"Position",scrollOffset)
        set(c_scr,"Size",scrollSize)
        local editor=loc.API.ComposerEditor
        local editorOpen=editor and editor.isOpen and editor.isOpen()
        local menuY=math.max(5,layout.offset)
        local showMore=c_state and layout.frame>menuY+5
        local sideBySide=showMore and editorOpen and size.X>=270
        local menuWidth=math.min(300,math.max(0,math.floor(sideBySide and size.X*0.52 or size.X-10)))
        local menuHeight=showMore and layout.frame-menuY-5 or 0
        local editorTop=menuY
        if showMore and editorOpen and not sideBySide then
            -- Put Options above My Input in a narrow chat. If the keyboard
            -- leaves too little room for two panels, restore Options on close.
            if menuHeight>=112 then
                menuHeight=math.floor(menuHeight*0.45)
                editorTop=menuY+menuHeight+5
            else
                showMore=false
                menuHeight=0
            end
        end
        set(c_options,"Position",UDim2.new(1,-menuWidth-5,0,menuY))
        set(c_options,"Size",UDim2.fromOffset(menuWidth,menuHeight))
        set(c_options,"Visible",showMore)
        local top=multi and vertical or 0
        local boxHeight=multi and lineHeight+1+fitSlack or math.max(layout.input,oneLine+1)
        -- Native auto height is reconciled only for the same width and source. The chat expansion
        -- stays tied to content requirements; slack and actual renderer height only grow the input canvas.
        local renderedHeight=sameText and multi and sameWidth and nativeSize.Y/scale or 0
        local canvas=math.max(layout.input,top+math.max(boxHeight,renderedHeight)+(multi and vertical or 0))
        set(viewport,"Size",UDim2.new(0,viewportWidth,1,0))
        set(viewport,"CanvasSize",UDim2.fromOffset(viewportWidth,canvas))
        set(c_box,"Position",UDim2.fromOffset(left,top))
        set(c_box,"Size",UDim2.fromOffset(width,boxHeight))
        set(c_box,"AutomaticSize",multi and Enum.AutomaticSize.Y or Enum.AutomaticSize.None)
        set(c_box,"TextYAlignment",multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center)
        set(viewport,"ScrollingEnabled",canvas>layout.input)
        set(viewport,"ScrollBarImageTransparency",canvas>layout.input and 0.25 or 1)
        current={text=text,width=width,font=c_box.Font,size=c_box.TextSize,oneLine=oneLine,measured=measured,
            top=top,canvas=canvas,input=layout.input,boxHeight=boxHeight,multi=multi}
        local scroll=viewport.CanvasPosition
        local clamped=math.clamp(scroll.Y,0,canvas-layout.input)
        if scroll.X~=0 or scroll.Y~=clamped then viewport.CanvasPosition=Vector2.new(0,clamped) end
        if editor then editor.position(size,composerTop,editorTop,sideBySide and menuWidth or nil) end
        if changed then
            caret=true
            if loc.API.GhostTrace then loc.API.GhostTrace.record("composer-viewport") end
        end
        scrollCaret()
    end
    function controller.queue()
        if destroyed or pending then return end
        pending=task.defer(function()
            pending=nil
            controller.apply()
        end)
    end
    function controller.more(enabled)
        c_state=enabled==true
        c_b_more.Text=c_state and "X" or "•••"
        controller.apply()
    end
    for _,key in ipairs({"Text","Font","TextSize","CursorPosition"}) do
        connect(c_box:GetPropertyChangedSignal(key),function() caret=true; controller.queue() end)
    end
    for _,key in ipairs({"AbsoluteSize","AbsolutePosition"}) do connect(chat:GetPropertyChangedSignal(key),controller.queue) end
    for _,key in ipairs({"TextBounds","AbsoluteSize","TextFits"}) do
        connect(c_box:GetPropertyChangedSignal(key),controller.queue)
    end
    connect(c_input:GetPropertyChangedSignal("Visible"),controller.queue)
    connect(c_box.Focused,function() caret=true; controller.queue() end)
    connect(c_box.FocusLost,controller.queue)
    connect(viewport:GetPropertyChangedSignal("AbsoluteCanvasSize"),function() if caret then controller.queue() end end)
    local service=s.UserInputService
    for _,key in ipairs({"OnScreenKeyboardVisible","OnScreenKeyboardPosition","OnScreenKeyboardSize"}) do
        local ok,changed=pcall(function() return service:GetPropertyChangedSignal(key) end)
        if ok then connect(changed,controller.queue) end
    end
    local function cleanup()
        if destroyed then return end
        destroyed=true
        if pending then task.cancel(pending); pending=nil end
        for _,connection in ipairs(connections) do connection:Disconnect() end
    end
    connect(viewport.Destroying,cleanup)
    connect(c_box.Destroying,cleanup)
    controller.queue()
end
-- Welcome is a local sibling of the message scroller, outside message layout/canvas sizing.
do
    local w=loc.API.Workspace
    local library={
        Morning={
            {"Morning","Ready for a fresh start?"},{"Good morning","What's first today?"},
            {"Morning","What shall we try today?"},{"Good morning","Have something in mind?"},
            {"Morning","What are you curious about?"},{"Good morning","Let's get started."},
            {"Morning","Any ideas for today?"}
        },
        Afternoon={
            {"Afternoon","What's on your list?"},{"Good afternoon","What are we making today?"},
            {"Afternoon","Where would you like to start?"},{"Good afternoon","Ready to pick up an idea?"},
            {"Afternoon","What could use a fresh look?"},{"Good afternoon","What would you like to explore?"},
            {"Afternoon","What are you working on?"}
        },
        Evening={
            {"Evening","What are we creating today?"},{"Good evening","What's on your mind?"},
            {"Evening","Have an idea to try?"},{"Good evening","How can I help?"},
            {"Evening","What would you like to learn?"},{"Good evening","What are you thinking about?"},
            {"Evening","Want to work through something?"}
        },
        Night={
            {"Night","What would you like to talk about?"},{"Hello","Anything on your mind tonight?"},
            {"Good to see you","What are you curious about tonight?"},{"Hey","What would you like to make?"},
            {"Welcome back","Have a thought to explore?"},{"Night","Where should we begin?"},
            {"Hello","What would you like to figure out?"}
        },
        General={
            {"Welcome back","What's on your mind?"},{"Hello","Every idea starts somewhere."},
            {"Hey","What would you like to build?"},{"Good to see you","Ready to explore something new?"},
            {"Welcome","What shall we work on?"},{"Hello there","What are we trying today?"},
            {"Hey there","Want to try a new idea?"},{"Glad you're here","What would you like to do?"},
            {"Hello","Want to pick up a project?"},{"Welcome back","What can I help with?"}
        }
    }
    local function period(hour)
        return hour<5 and "Night" or hour<12 and "Morning" or hour<17 and "Afternoon" or hour<21 and "Evening" or "Night"
    end
    function w.chooseWelcome(hour,previous,random)
        local choices={}
        for _,group in ipairs({library[period(hour)],library.General}) do
            for _,pair in ipairs(group) do
                if not previous or (pair[1]~=previous[1] and pair[2]~=previous[2]) then choices[#choices+1]=pair end
            end
        end
        return choices[(random or math.random)(1,#choices)]
    end
    w.welcomeCopy=function(hour,personal,displayName,chosen)
        personal=personal or {}
        local name=w.clean(personal.UserNickname,120)
        if not name or name=="" then name=w.clean(displayName,120) end
        if not name or name=="" then name="User" end
        local fallback="What's on your list?"
        local custom=w.clean(personal.WelcomePrompt,120)
        local customActive=personal.WelcomePromptCustom==true or (personal.WelcomePromptCustom==nil and custom~=fallback)
        local title=chosen and personal.DynamicGreeting~=false and chosen[1] or period(hour)
        local subtitle=customActive and custom and custom~="" and custom
            or (chosen and personal.DynamicSubtitle~=false and chosen[2]) or fallback
        return title..", "..name,subtitle
    end
    local frame=Instance.new("Frame")
    frame.Name="ArcsenWelcome"
    frame.ZIndex=1
    frame.BackgroundTransparency=1
    frame.BorderSizePixel=0
    frame.Active=false
    frame.Visible=false
    frame.Parent=c_fr
    local function line(name,y,height,size,font)
        local label=Instance.new("TextLabel")
        label.Name=name
        label.BackgroundTransparency=1
        label.Position=UDim2.new(0,12,0.5,y)
        label.Size=UDim2.new(1,-24,0,height)
        label.Font=font
        label.TextSize=size
        label.TextColor3=c_box.TextColor3
        label.TextWrapped=true
        label.RichText=true
        label.Active=false
        label.ZIndex=1
        label.Parent=frame
        return label
    end
    local title=line("Greeting",-52,55,25,Enum.Font.SourceSansSemibold)
    local subtitle=line("WelcomePrompt",3,48,18,Enum.Font.SourceSans)
    local labels={title,subtitle}
    local targets={0,0.20}
    local positions={title.Position,subtitle.Position}
    local selected,previous,sessionHour,style,playing
    local epoch=0
    local jobs,tweens,gradients={},{},{}
    local destroyed=false
    local function settle()
        for i,label in ipairs(labels) do
            label.TextTransparency=targets[i]
            label.Position=positions[i]
            pcall(function() label.MaxVisibleGraphemes=-1 end)
        end
    end
    local function stop()
        epoch+=1
        for job in pairs(jobs) do pcall(task.cancel,job) end
        table.clear(jobs)
        for _,tween in ipairs(tweens) do tween:Cancel() end
        table.clear(tweens)
        for _,gradient in ipairs(gradients) do gradient:Destroy() end
        table.clear(gradients)
        if not destroyed then settle() end
        playing=false
    end
    local function animate(name,plain)
        stop()
        if name=="Random" then
            local styles=w.welcomeStyles
            name=styles[math.random(1,#styles-1)]
        end
        if name=="Instant" then return end
        playing=true
        local owner=epoch
        local function later(delay,fn)
            local job
            job=task.delay(delay,function()
                jobs[job]=nil
                if owner~=epoch or not frame.Visible or destroyed then return end
                if not pcall(fn) then stop() end
            end)
            jobs[job]=true
        end
        local function tween(object,duration,goal,easing)
            local motion=s.TweenService:Create(object,TweenInfo.new(duration,easing or Enum.EasingStyle.Sine,Enum.EasingDirection.Out),goal)
            tweens[#tweens+1]=motion
            motion:Play()
        end
        local function reveal(label,value,duration)
            local total=0
            if utf8.graphemes then
                for _ in utf8.graphemes(value) do total+=1 end
            else
                total=utf8.len(value) or 0
            end
            label.MaxVisibleGraphemes=0
            local steps=math.max(1,math.min(total,18))
            for step=1,steps do
                later(duration*step/steps,function()
                    label.MaxVisibleGraphemes=math.floor(total*step/steps)
                end)
            end
        end
        local ok=pcall(function()
            for i,label in ipairs(labels) do
                local delay=i==2 and (name=="Each Line" and 0.19 or 0.12) or 0
                label.TextTransparency=1
                if name=="Each Text" or name=="Smooth Reveal" then label.MaxVisibleGraphemes=0 end
                if name=="Bouncy" then
                    local position=positions[i]
                    label.Position=UDim2.new(position.X.Scale,position.X.Offset,position.Y.Scale,position.Y.Offset+8)
                end
                later(delay,function()
                    tween(label,0.24,{TextTransparency=targets[i]})
                    if name=="Each Text" or name=="Smooth Reveal" then
                        reveal(label,plain[i],name=="Each Text" and 0.40 or 0.26)
                    elseif name=="Bouncy" then
                        tween(label,0.34,{Position=positions[i]},Enum.EasingStyle.Back)
                    elseif name=="Gradient Sweep" then
                        local gradient=Instance.new("UIGradient")
                        gradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
                            ColorSequenceKeypoint.new(0.5,Color3.fromRGB(140,188,255)),
                            ColorSequenceKeypoint.new(1,Color3.new(1,1,1))})
                        gradient.Offset=Vector2.new(-1,0)
                        gradient.Parent=label
                        gradients[#gradients+1]=gradient
                        tween(gradient,0.48,{Offset=Vector2.new(1,0)})
                    end
                end)
            end
            later(0.68,stop)
        end)
        if not ok then stop() end
    end
    local function deviceHour()
        local ok,hour=pcall(function() return DateTime.now():ToLocalTime().Hour end)
        return ok and hour or tonumber(os.date("%H")) or 12
    end
    function w.refreshWelcome(preferencesChanged)
        if destroyed then return end
        frame.Position=c_scr.Position
        frame.Size=c_scr.Size
        local visible=c_scr.Visible and loc.API.ActiveChatID==nil and not loc.API.PolicyReadOnly
            and (not loc.IsArcsenChatOpen or loc.IsArcsenChatOpen())
        if not visible then
            if frame.Visible or playing then stop() end
            frame.Visible=false
            selected=nil
            return
        end
        local fresh=selected==nil
        if fresh then
            sessionHour=deviceHour()
            selected=w.chooseWelcome(sessionHour,previous)
            previous=selected
        end
        local justOpened=not frame.Visible or fresh
        frame.Visible=true
        local player=s.Players and s.Players.LocalPlayer
        local greeting,caption=w.welcomeCopy(sessionHour,w.personal,player and player.DisplayName or "User",selected)
        title.Text=loc.API.EscapeRichText(greeting)
        subtitle.Text=loc.API.EscapeRichText(caption)
        title.TextColor3=c_box.TextColor3
        subtitle.TextColor3=c_box.TextColor3
        local prefs=w.personal or {}
        local motion=not loc.API.RenderPolicy or loc.API.RenderPolicy.enabled("Animations")
        local nextStyle=(prefs.WelcomeAnimation==false or not motion) and "Instant" or prefs.WelcomeAnimationStyle or "Smooth Reveal"
        if justOpened then animate(nextStyle,{greeting,caption})
        elseif preferencesChanged==true and (nextStyle~=style or playing) then stop() end
        style=nextStyle
    end
    local connections={}
    for _,property in ipairs({"Position","Size","Visible"}) do
        connections[#connections+1]=c_scr:GetPropertyChangedSignal(property):Connect(w.refreshWelcome)
    end
    connections[#connections+1]=c_box:GetPropertyChangedSignal("TextColor3"):Connect(w.refreshWelcome)
    frame.Destroying:Connect(function()
        destroyed=true
        stop()
        for _,connection in ipairs(connections) do connection:Disconnect() end
    end)
    function w.startWelcome()
        if loc.API.AttachmentPicker then loc.API.AttachmentPicker.close() end
        selected=nil
        stop()
        if loc.API.EditingMessage then loc.API.CancelMessageEdit(nil,nil,nil,true) end
        if loc.API.ComposerEditor then loc.API.ComposerEditor.reset() else c_box.Text="" end
        loc.API.PendingInputFiles={}
        if loc.API.RefreshPendingAttachmentUI then loc.API.RefreshPendingAttachmentUI() end
        for id,entry in pairs(loc.API.ChatData) do
            if entry.IsDraft and not entry.Busy then
                loc.API.ChatData[id]=nil
                if loc.API.LastRenderedCounts then loc.API.LastRenderedCounts[id]=nil end
            end
        end
        loc.API.RenderChat(nil)
    end
    function w.archiveDrafts(data)
        local archive=type(data.LegacyDrafts)=="table" and table.clone(data.LegacyDrafts) or {}
        local conversations={}
        for id,record in pairs(data.Chats) do
            local messages=type(record)=="table" and record.Messages
            if type(messages)=="table" and record.IsDraft==true and not record.IsHereChat
                and (#messages==0 or (#messages==1 and type(messages[1])=="table" and messages[1].role=="user")) then
                archive[tostring(id)]=record
            else
                conversations[id]=record
            end
        end
        return archive,conversations
    end
end

-- A session-only diagnostic buffer. IDs are local serial numbers and no text,
-- request metadata, account identifiers or scene descriptors are recorded.
do
    local trace={enabled=false}
    loc.API.GhostTrace=trace
    local entries,offset,count={},1,0
    local chats,messages={},setmetatable({}, {__mode="k"})
    local nextChat,nextMessage=0,0
    local function aliases(id,message)
        if id and not chats[id] and nextChat<256 then nextChat+=1; chats[id]=nextChat end
        if message and not messages[message] then nextMessage+=1; messages[message]=nextMessage end
        return id and (chats[id] or 0) or 0,message and messages[message] or 0
    end
    function trace.record(event,message,body,extra)
        if not trace.enabled then return end
        local w=loc.API.Workspace
        local chat,msg=aliases(loc.API.ActiveChatID,message)
        local layout=c_scr:FindFirstChildOfClass("UIListLayout")
        local position,canvas,window=c_scr.CanvasPosition,c_scr.AbsoluteCanvasSize,c_scr.AbsoluteWindowSize
        local content=layout and layout.AbsoluteContentSize
        local scroll=loc.API.ChatScroll
        entries[offset]=string.format("%s chat=%d epoch=%d msg=%d root=%d xy=%.0f,%.0f canvas=%.0f,%.0f content=%.0f,%.0f window=%.0f,%.0f pending=%d scroll=%s %s",
            event,chat,w.renderEpoch or 0,msg,body and body:GetAttribute("ArcsenDebugRoot") or 0,
            position.X,position.Y,canvas.X,canvas.Y,content and content.X or 0,content and content.Y or 0,
            window.X,window.Y,trace.pending,scroll and scroll.owner() or "idle",extra or "")
        offset=offset%100+1
        count=math.min(100,count+1)
    end
    function trace.audit()
        if not trace.enabled then return end
        local seen,duplicate,stale,roots={},0,0,0
        local epoch=loc.API.Workspace.renderEpoch or 0
        for _,child in ipairs(c_scr:GetChildren()) do
            local index=child:GetAttribute("ArcsenViewMessageIndex")
            if index then
                roots+=1
                if seen[index] then duplicate+=1 end
                seen[index]=true
                if child:GetAttribute("ArcsenViewEpoch")~=epoch then stale+=1 end
            end
        end
        trace.record("view-audit",nil,nil,string.format("roots=%d duplicates=%d stale=%d",roots,duplicate,stale))
    end
    function trace.set(enabled)
        trace.enabled=enabled
        if enabled then trace.audit() end
    end
    function trace.export()
        local version=ver.sion:match("^%s*(.-)%s*$")
        local lines={"Arcsen "..version.." · local rendering diagnostics"}
        for i=1,count do
            local index=(offset-count+i-2)%100+1
            lines[#lines+1]=entries[index]
        end
        return table.concat(lines,"\n")
    end
    trace.pending=0
    trace.serial=0
end

loc.API.DrawMessageCore = function(chatID, index, message, mount)
    -- The native QA host binds a local presentation capability only. Reuse meg,
    -- the same model-side input formatting and normal row ownership.
    if loc.API.NativeFixture then
        if not loc.API.NativeFixture.authorized() or (mount and not mount.current()) then return nil end
        if message.role~="user" and message.role~="assistant" then return nil end
        local isUser=message.role=="user"
        local formats=isUser and loc.API.InputFormatting.messageRuns(message)
        loc.ChatRenderLayoutIndex=(loc.ChatRenderLayoutIndex or 0)+1
        local body,nodes=meg(message.text,isUser and "You" or "Arcsen · Local Fixture",isUser and "Right" or "Left",false,
            isUser and 100 or 150,isUser and 180 or 220,255,nil,{
                PresentationParent=c_scr,PresentationOrder=loc.ChatRenderLayoutIndex,
                RichText=formats~=nil,DisplayRichText=formats and loc.API.InputFormatting.render(message.text,formats,false) or nil
            })
        if mount then mount.body=body end
        if body and nodes and not isUser and message.rc124IllustrationFixture then
            local descriptor=loc.API.RC124IllustrationFixture(message.rc124IllustrationFixture)
            local function ownsView()
                return loc.API.NativeFixture.authorized() and body.Parent~=nil and (not mount or mount.current())
            end
            if descriptor and ownsView() then
                local defs,order,issue,geometry=loc.API.ValidateNativeInteractivePanel(descriptor)
                if not defs then
                    nodes.Message.Text=message.text.."\n"..loc.API.NativeDiagnosticText("Schema Validation",1,"interactive-panel",issue)
                else
                    local ok,rendered=pcall(loc.API.RenderNativeResponse,nodes.Out,
                        {{kind="block",index=1,data=descriptor,validated=true,panel={defs=defs,order=order,geometry=geometry}}},
                        nodes.Message.TextColor3,nodes.Message.TextSize,nodes.Message.Font,{authorized=ownsView})
                    if ok and rendered and ownsView() then rendered.LayoutOrder=2
                    else
                        if rendered and typeof(rendered)=="Instance" then rendered:Destroy() end
                        for _,child in ipairs(nodes.Out:GetChildren()) do if child.Name=="NativeResponse" then child:Destroy() end end
                        if ownsView() then nodes.Message.Text=message.text.."\nNative illustration unavailable within this authorized host." end
                    end
                end
            end
        end
        return body
    end
    return nil
end
loc.API.DrawMessage=function(chatID,index,message)
    local w=loc.API.Workspace
    local id=tostring(chatID or "")
    local chat=loc.API.ChatData[id]
    local epoch=w.renderEpoch
    if not chat or chat.Messages[index]~=message or tostring(loc.API.ActiveChatID or "")~=id then return nil end
    local rows=w.renderedRows
    if not rows then rows={}; w.renderedRows=rows end
    local previous=rows[index]
    if previous and previous.message==message then
        if previous.pending then return nil end
        if previous.body and previous.body.Parent==c_scr then return previous.body end
    end
    local entry={message=message,pending=true,index=index}
    rows[index]=entry
    if previous and previous.body and previous.body.Parent==c_scr then previous.body:Destroy() end
    entry.current=function()
        return w.renderEpoch==epoch and w.renderedRows==rows and rows[index]==entry
            and tostring(loc.API.ActiveChatID or "")==id and loc.API.ChatData[id]==chat and chat.Messages[index]==message
    end
    local trace=loc.API.GhostTrace
    local tracking=trace.enabled
    if tracking then trace.pending+=1; trace.record("mount-pending",message) end
    local ok,body=pcall(loc.API.DrawMessageCore,id,index,message,entry)
    if tracking then trace.pending-=1 end
    local current=entry.current()
    if not current or not ok or not body or body.Parent~=c_scr then
        if rows[index]==entry then rows[index]=nil end
        local orphan=entry.body or (ok and body)
        if orphan and orphan.Parent then orphan:Destroy() end
        trace.record(current and "mount-failed" or "stale-rejected",message)
        if not ok and current then warn("[Arcsen] A chat message could not mount.") end
        return nil
    end
    entry.pending=false
    entry.body=body
    body:SetAttribute("ArcsenViewMessageIndex",index)
    if tracking then
        trace.serial+=1
        body:SetAttribute("ArcsenDebugRoot",trace.serial)
        trace.record("mounted",message,body)
    end
    return body
end

loc.API.CreateChatScrollController=function(frame,layout,heartbeat,view)
    local controller={following=true}
    local connection,request
    local viewportPending=false
    local function scale()
        return loc.API.LayoutUnits and loc.API.LayoutUnits.scale(frame) or 1
    end
    local function extent()
        return math.max(0,(frame.AbsoluteCanvasSize.Y-frame.AbsoluteWindowSize.Y)/scale())
    end
    local anchor,anchorQueued
    local rememberedScale=scale()
    local function rememberAnchor()
        if anchorQueued or controller.following or not frame.GetChildren then return end
        anchorQueued=true
        local epoch,id=view()
        task.defer(function()
            anchorQueued=false
            local liveEpoch,liveID=view()
            if not frame.Parent or controller.following or epoch~=liveEpoch or id~=liveID or rememberedScale~=scale() then return end
            local first,best
            local top=frame.AbsolutePosition.Y
            for _,child in ipairs(frame:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible and child:GetAttribute("ArcsenViewMessageIndex")~=nil then
                    local offset=child.AbsolutePosition.Y-top
                    if offset+child.AbsoluteSize.Y>0 and (not best or offset<best) then first,best=child,offset end
                end
            end
            if first then anchor={node=first,y=best/rememberedScale,epoch=epoch,id=id} end
        end)
    end
    function controller.cancel(manual)
        if connection then connection:Disconnect(); connection=nil end
        request=nil
        if manual then controller.following=false end
    end
    function controller.owner()
        return request and (request.mode.."@"..tostring(request.epoch)) or "idle"
    end
    function controller.atEnd()
        return extent()-frame.CanvasPosition.Y<=56
    end
    function controller.seek(mode,target,force)
        if mode=="bottom" and not force and not controller.following then return end
        local epoch,id=view()
        if request and request.mode==mode and request.epoch==epoch and request.id==id and request.target==target then return end
        controller.cancel()
        request={epoch=epoch,id=id,mode=mode,target=target,age=0,settled=0}
        controller.following=mode=="bottom"
        connection=heartbeat:Connect(function(dt)
            local liveEpoch,liveID=view()
            if not frame.Parent or liveEpoch~=epoch or liveID~=id or (mode=="match" and target.Parent~=frame)
                or (mode=="anchor" and target.node.Parent~=frame) then
                controller.cancel()
                return
            end
            local size=frame.AbsoluteCanvasSize.Y
            local height=frame.AbsoluteWindowSize.Y
            local content=layout.AbsoluteContentSize.Y
            local stable=request.size==size and request.content==content and request.height==height
            request.settled=stable and request.settled+1 or 0
            request.size,request.content,request.height=size,content,height
            request.age+=math.min(0.1,dt)
            if request.age>=1.5 then controller.cancel(); return end
            if request.settled<2 then return end
            local position=frame.CanvasPosition
            local goal=0
            if mode=="bottom" then
                goal=extent()
            elseif mode=="match" then
                goal=math.clamp(position.Y+(target.AbsolutePosition.Y-frame.AbsolutePosition.Y)/scale(),0,extent())
            elseif mode=="anchor" then
                goal=math.clamp(position.Y+(target.node.AbsolutePosition.Y-frame.AbsolutePosition.Y)/scale()-target.y,0,extent())
            elseif mode=="keep" then
                goal=math.clamp(target,0,extent())
            end
            local difference=goal-position.Y
            local nextY=math.abs(difference)<=1 and goal or position.Y+difference*(1-math.exp(-22*dt))
            if nextY~=position.Y then
                controller.written=nextY
                frame.CanvasPosition=Vector2.new(position.X,nextY)
            end
            if math.abs(difference)<=1 then controller.cancel() end
        end)
    end
    function controller.viewportChanging()
        if viewportPending then return end
        local nextScale=scale()
        local scaled=nextScale~=rememberedScale
        if scaled then rememberedScale=nextScale end
        viewportPending=true
        local epoch,id=view()
        task.defer(function()
            viewportPending=false
            local liveEpoch,liveID=view()
            if not frame.Parent or liveEpoch~=epoch or liveID~=id then return end
            if controller.following and not (request and request.mode~="bottom") then
                controller.seek("bottom")
            elseif scaled and not request and anchor and anchor.node.Parent==frame and anchor.epoch==epoch and anchor.id==id then
                controller.seek("anchor",anchor)
            end
        end)
    end
    function controller.changed()
        if viewportPending then return end
        local y=frame.CanvasPosition.Y
        if controller.written and math.abs(y-controller.written)<2 then return end
        controller.written=nil
        if not request then
            controller.following=controller.atEnd()
            rememberAnchor()
        end
    end
    return controller
end

do
    local layout=c_scr:FindFirstChildOfClass("UIListLayout")
    local controller=loc.API.CreateChatScrollController(c_scr,layout,s.RunService.Heartbeat,function()
        return loc.API.Workspace.renderEpoch,loc.API.ActiveChatID
    end)
    loc.API.ChatScroll=controller
    local queued=false
    local trace=loc.API.GhostTrace
    local function updateCanvas()
        if queued then return end
        queued=true
        task.defer(function()
            queued=false
            if not c_scr.Parent or loc.API.ChatScrollMounting then return end
            local scale=loc.API.LayoutUnits and loc.API.LayoutUnits.scale(c_scr) or 1
            local height=math.max(0,math.ceil(layout.AbsoluteContentSize.Y/scale))
            local size=c_scr.CanvasSize
            if size.Y.Offset~=height then
                c_scr.CanvasSize=UDim2.new(size.X.Scale,size.X.Offset,0,height)
                trace.record("canvas-size")
            end
        end)
    end
    loc.API.CommitChatCanvas=updateCanvas
    updateCanvas()
    local touch,startY
    local inputs=s.UserInputService
    local connections={
        c_scr.InputBegan:Connect(function(input)
            local kind=input.UserInputType
            if kind==Enum.UserInputType.Touch then
                touch,startY=input,input.Position.Y
            elseif kind==Enum.UserInputType.MouseButton1 then
                if input.Position.X>=c_scr.AbsolutePosition.X+c_scr.AbsoluteSize.X-16 then controller.cancel(true) end
            end
        end),
        inputs.InputChanged:Connect(function(input)
            local kind=input.UserInputType
            if input==touch and math.abs(input.Position.Y-startY)>=7 then
                controller.cancel(true)
                touch=nil
            elseif kind==Enum.UserInputType.MouseWheel then
                local p,size=c_scr.AbsolutePosition,c_scr.AbsoluteSize
                if input.Position.X>=p.X and input.Position.X<p.X+size.X and input.Position.Y>=p.Y and input.Position.Y<p.Y+size.Y then
                    controller.cancel(true)
                end
            end
        end),
        inputs.InputEnded:Connect(function(input) if input==touch then touch=nil end end),
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas),
        c_scr:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            controller.changed()
            if trace.enabled then
                local before=trace.last
                local after=c_scr.CanvasPosition
                trace.last=after
                local now=os.clock()
                if not trace.lastPositionAt or now-trace.lastPositionAt>=0.05 then
                    trace.lastPositionAt=now
                    trace.record("canvas-position",nil,nil,before and string.format("from=%.0f,%.0f",before.X,before.Y) or nil)
                end
            end
        end),
        c_scr:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
            if controller.following and not loc.API.ChatScrollMounting and loc.IsArcsenChatOpen() then controller.seek("bottom") end
        end),
        c_scr:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
            if not loc.API.ChatScrollMounting and loc.IsArcsenChatOpen() then controller.viewportChanging() end
        end)
    }
    c_scr.Destroying:Connect(function()
        controller.cancel()
        for _,item in ipairs(connections) do item:Disconnect() end
    end)
end

loc.API.RenderChat = function(chatID, scrollToBottom, requestedEnd)
    if loc.API.NativeFixture and not loc.API.NativeFixture.authorized() then return end
    if loc.API.AttachmentPicker and tostring(chatID or "")~=tostring(loc.API.ActiveChatID or "") then
        loc.API.AttachmentPicker.close()
    end
    if tostring(chatID or "")~=tostring(loc.API.ActiveChatID or "") and loc.API.UIRecovery and loc.API.UIRecovery.cancelActive then
        loc.API.UIRecovery.cancelActive()
    end
    loc.CloseWorkspaceMenu()
    if loc.API.Scene3D then loc.API.Scene3D.close() end
    local w=loc.API.Workspace
    if loc.API.NativeFixture then
        loc.API.NativeFixture.beforeRender(chatID)
    end
    w.renderEpoch=(w.renderEpoch or 0)+1
    local epoch=w.renderEpoch
    w.renderedRows={}
    local scroll=loc.API.ChatScroll
    local oldY=c_scr.CanvasPosition.Y
    local shouldFollow=scroll.following and scroll.atEnd()
    scroll.cancel()
    loc.API.ChatScrollMounting=true
    loc.API.GhostTrace.record("render-begin")
    loc.API.LastRenderedCounts = loc.API.LastRenderedCounts or {}
    local targetID = tostring(chatID or "")
    local targetChat = loc.API.ChatData and loc.API.ChatData[targetID]
    local targetCount = targetChat and #(targetChat.Messages or {}) or 0
    local previousCount = loc.API.LastRenderedCounts[targetID]
    local activeTabChanged = tostring(loc.API.LastRenderedChatID or "") ~= targetID
    local hasNewMessages = previousCount ~= nil and targetCount > previousCount
    loc.API.LastRenderedCounts[targetID] = targetCount
    loc.API.LastRenderedChatID = targetID
    -- Tab switches rebuild message UI from the saved descriptor. This teardown is
    -- expected and must not show a Restore button for UI that will be recreated.
    for _, context in pairs(loc.API.ChatUIContextByMessage or {}) do
        if context and not context.destroyed and context.body and context.body.Parent == c_scr then
            context.suppressRestore = true
        end
    end
    for _, child in ipairs(c_scr:GetChildren()) do
        if child:IsA("Frame") and (child.Name == "Body" or child.Name == "GeneratedUI"
            or child.Name == "GeneratedUIPlaceholder" or child.Name=="WorkspaceHistoryPager") then
            child:Destroy()
        end
    end
    if w.renderEpoch~=epoch then return end
    loc.API.ThinkingFrame=nil
    loc.ChatRenderLayoutIndex = 0
    loc.API.ActiveChatID = targetChat and targetID or nil
    if activeTabChanged and not loc.API.EditingMessage then
        loc.API.RestoringDraft=true
        if loc.API.ComposerEditor then loc.API.ComposerEditor.reset() else c_box.Text="" end
        loc.API.PendingInputFiles={}
        if loc.API.RefreshPendingAttachmentUI then loc.API.RefreshPendingAttachmentUI() end
        loc.API.RestoringDraft=false
    end
    if loc.API.NativeFixture then loc.API.NativeFixture.afterRender(chatID) end
    if loc.API.ComposerEditor then loc.API.ComposerEditor.refresh() end
    w.refreshWelcome()
    if w.renderEpoch~=epoch then return end
    w.syncTabs(loc.API.ActiveChatID)
    if type(loc.API.UpdateSendButton) == "function" then loc.API.UpdateSendButton() end
    if w.renderEpoch~=epoch then return end
    if not loc.API.ActiveChatID or not loc.API.ChatData[loc.API.ActiveChatID] then
        loc.API.ChatScrollMounting=false
        loc.API.CommitChatCanvas()
        return
    end
    if type(loc.API.RenderTimeMarkersAt) == "function" then
        loc.API.RenderTimeMarkersAt(loc.API.ActiveChatID, 0)
    end
    loc.API.RenderChatWindowVisible = type(loc.IsArcsenChatOpen) == "function" and loc.IsArcsenChatOpen()
    -- Mark the chat as read but keep its visual divider for 10 seconds.
    if loc.API.RenderChatWindowVisible and type(loc.API.AcknowledgeChatNotifications) == "function" then
        loc.API.AcknowledgeChatNotifications(loc.API.ActiveChatID)
    end
    if loc.API.Workspace.refreshUsage then loc.API.Workspace.refreshUsage() end
    if w.renderEpoch~=epoch or loc.API.ActiveChatID~=targetID then return end
    local omitted=loc.API.ChatData[loc.API.ActiveChatID].ContextOmitted
    if omitted and omitted>0 then
        meg("Earlier turns were omitted from the last request due to the context budget.",nil,"Center",true,155,185,225,nil,{NoCounter=true})
    end
    local jump=w.jump
    w.jump=nil
    local matchedBody,hitIndex
    local list=targetChat.Messages
    if jump and jump.id==targetID then
        if jump.index and list[jump.index] and list[jump.index].WorkspaceID==jump.messageID then
            hitIndex=jump.index
        else
            for i=#list,math.max(1,#list-199),-1 do
                if list[i].WorkspaceID==jump.messageID then hitIndex=i; break end
            end
        end
    end
    local first,last=w.historyPage(#list,requestedEnd,hitIndex)
    if targetChat.IsHereChat then first,last=1,#list end
    if first>1 or last<#list then
        local pager=Instance.new("Frame")
        pager.Name="WorkspaceHistoryPager"; pager.Size=UDim2.new(1,0,0,29)
        pager.BackgroundTransparency=1; pager.LayoutOrder=loc.ChatRenderLayoutIndex+1; pager.Parent=c_scr
        ListLayout(pager,0,6,"HLeft","VCenter","SLayout","FillH")
        loc.ChatRenderLayoutIndex+=1
        local function page(caption,pageEnd)
            local button=Instance.new("TextButton")
            button.Size=UDim2.fromOffset(100,27); button.Text=caption; button.TextSize=12; button.Parent=pager
            Corner(0,4,button)
            button.Activated:Connect(function()
                if w.renderEpoch==epoch and loc.API.ActiveChatID==targetID then loc.API.RenderChat(targetID,false,pageEnd) end
            end)
        end
        if first>1 then page("Load Earlier",first-1) end
        if last<#list then page("Load Newer",math.min(#list,last+120)); page("Latest",#list) end
    end
    for renderIndex=first,last do
        if w.renderEpoch~=epoch or loc.API.ActiveChatID~=targetID then return end
        local renderMessage=list[renderIndex]
        if not renderMessage then break end
        loc.API.NewMessageMarkerState = loc.API.NewMessageMarkerStates[loc.API.ActiveChatID]
        loc.API.PendingMarkerIndex = loc.API.NewMessageMarkerState
            and tonumber(loc.API.NewMessageMarkerState.FirstMessageIndex)
            or tonumber(loc.API.PendingNewMessageMarkers[loc.API.ActiveChatID])
        if loc.API.PendingMarkerIndex and renderIndex >= loc.API.PendingMarkerIndex
            and loc.API.NewMessageMarkerState
            and os.clock() < (tonumber(loc.API.NewMessageMarkerState.ExpiresAt) or 0)
            and (not loc.API.NewMessageMarkerState.Frame or not loc.API.NewMessageMarkerState.Frame.Parent) then
            -- Keep exactly one temporary divider at the first unread message.
            -- If a redraw destroys its frame, rebuild that same divider once, never once per message.
            loc.API.NewMessageMarkerState.Shown = true
            loc.API.PendingNewMessageMarkers[loc.API.ActiveChatID] = nil
            loc.API.NewMessageMarkerState.Frame = meg(
                "New message", "New message", "Center", true, 115, 190, 255, nil,
                {NoCounter = true, IsNewMessageMarker = true}
            )
        end
        local body=loc.API.DrawMessage(targetID,renderIndex,renderMessage)
        if w.renderEpoch~=epoch or loc.API.ActiveChatID~=targetID then
            if body and body.Parent then body:Destroy() end
            return
        end
        if hitIndex==renderIndex then matchedBody=body end
        if renderIndex==#list and renderMessage.role=="user" and renderMessage.canRetry and renderMessage.requestError and not targetChat.Busy then
            loc.API.GenerationTrace.mount(targetID,renderIndex,renderMessage)
        end
        if type(loc.API.RenderTimeMarkersAt) == "function" then
            loc.API.RenderTimeMarkersAt(loc.API.ActiveChatID, renderIndex)
        end
    end
    if w.renderEpoch~=epoch or loc.API.ActiveChatID~=targetID then return end
    if loc.API.ChatData[loc.API.ActiveChatID].Busy then
        loc.API.RefreshThinkingStatus(loc.API.ActiveChatID)
    end
    loc.API.ChatScrollMounting=false
    loc.API.CommitChatCanvas()
    loc.API.GhostTrace.audit()
    if matchedBody then
        Stroke(matchedBody,ASMBorder,255,213,129,LJMRound,1,0)
        scroll.seek("match",matchedBody,true)
    elseif requestedEnd then
        scroll.seek("top",nil,true)
    elseif activeTabChanged or ((scrollToBottom==true or hasNewMessages) and shouldFollow) then
        scroll.seek("bottom",nil,true)
    elseif not shouldFollow then
        scroll.seek("keep",oldY,true)
    end
end

loc.API.ScrollChatToBottom=function(targetChatID,force)
    if targetChatID and tostring(targetChatID)~=tostring(loc.API.ActiveChatID or "") then return end
    loc.API.ChatScroll.seek("bottom",nil,force==true)
end

loc.API.DraftChatTitle = function(value)
    local title = tostring(value or ""):gsub("[%c]", " "):gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
    if loc.API.StripRichText then title = loc.API.StripRichText(title) end
    local ok, offset = pcall(utf8.offset, title, 49)
    if ok and offset then title = title:sub(1, offset - 1) end
    return title:match("%S") and title or "New Chat"
end

loc.API.CreateChat = function(firstMessage)
    if loc.API.PolicyReadOnly == true then return nil, "Policy restricted" end
    -- HttpService is stored in the shared service table (`s`); the old local declaration is commented out.
    if loc.API.NativeFixture then
        if not loc.API.NativeFixture.authorized() then return nil end
        loc.API.NewChatID=loc.API.NativeFixture.nextID()
        if not loc.API.NewChatID then return nil,"Session chat limit reached" end
        loc.API.GUIDOK=true
    else return nil, "Local Fixture required" end
    loc.API.GUIDOK = nil
    loc.API.ChatData[loc.API.NewChatID] = {
        ID = loc.API.NewChatID,
        CreatedAt = os.time(), UpdatedAt=os.time(),
        Title = loc.API.DraftChatTitle(firstMessage),
        IsDraft = true,
        DraftText = tostring(firstMessage or ""),
        Messages = {},
        State = "Normal",
        StateBackgroundRGB = loc.API.ColorToRGB(loc.API.StatePalette.Normal[1]),
        StateTextRGB = loc.API.ColorToRGB(loc.API.StatePalette.Normal[2]),
        Busy = false,
        TitleGenerated = false
    }
    return loc.API.NewChatID
end

loc.API.UpdateSendButton = function()
    loc.API.SendButtonChat = loc.API.ActiveChatID and loc.API.ChatData[tostring(loc.API.ActiveChatID)] or nil
    loc.API.DefaultChatPlaceholder = "Say something..."
    if loc.API.ChatTipLastChatID ~= tostring(loc.API.ActiveChatID or "") then
        loc.API.ChatTipLastChatID = tostring(loc.API.ActiveChatID or "")
        loc.API.ChatTipRunID = (tonumber(loc.API.ChatTipRunID) or 0) + 1
    end
    if loc.API.SendButtonChat and loc.API.SendButtonChat.IsHereChat then
        c_box.TextEditable = true
        c_box.PlaceholderText = "Message Roblox chat..."
    else
        c_box.TextEditable = true
        c_box.PlaceholderText = loc.API.DefaultChatPlaceholder
    end
    local chat = loc.API.SendButtonChat
    local mode = "Send"
    if loc.API.PolicyReadOnly == true then
        c_box.TextEditable = false
        mode = "Disabled"
    elseif chat and chat.Busy then
        mode = chat.RequestMeta and chat.RequestMeta.Committing and "Finishing" or "Stop"
    elseif chat and (chat.StopDebounceUntil or 0) > os.clock() then
        mode = "Stopped"
    end
    loc.API.ChatSendButtonMode = mode
    if mode == "Stop" then
        c_b_send.Text = "■"
        c_b_send.BackgroundColor3 = Color3.fromRGB(100,0,0)
        c_b_send.TextColor3 = Color3.fromRGB(255,90,90)
    elseif mode == "Send" then
        c_b_send.Text = "✓"
        c_b_send.BackgroundColor3 = Color3.new(0,0.5,0)
        c_b_send.TextColor3 = Color3.new(0,1,0)
    else
        c_b_send.Text = mode == "Stopped" and "■" or "…"
        c_b_send.BackgroundColor3 = Color3.fromRGB(65,65,65)
        c_b_send.TextColor3 = Color3.fromRGB(180,180,180)
    end
    local enabled = mode == "Send" or mode == "Stop"
    c_b_send.Active = enabled
    c_b_send.Interactable = enabled
    c_b_send.AutoButtonColor = enabled
end

loc.API.IsImageCorrection=function(text)
    local known={["wrong image"]=true,["find another one"]=true,["show me a different angle"]=true,
        ["i meant a real photo"]=true,["not an illustration"]=true,["ขออีกรูป"]=true,["เอารูปจริง"]=true,
        ["หาภาพอีกอัน"]=true,["รูปนี้ไม่ตรง"]=true,["รูปไม่ตรง"]=true,["ขอภาพแบบอื่น"]=true,
        ["ขอภาพจริง ไม่เอาภาพวาด"]=true}
    return known[text]==true
end
loc.API.BuildImageQueryIntent=function(raw)
    if type(raw)~="string" or #raw>8192 or not utf8.len(raw) then return nil,"invalid-input" end
    local workspace=loc.API.Workspace
    if workspace.redact(raw)~=raw then return nil,"private-input" end
    raw=workspace.clean(raw,8192,true)
    if not raw or raw=="" then return nil,"invalid-input" end
    local text=raw:gsub("[%c]"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("[%s%.!%?]+$","")
    local function trim()
        text=text:gsub("^%s+",""):gsub("%s+$","")
    end
    local function lead(phrase,thai)
        local lower=text:lower()
        if lower==phrase or (lower:sub(1,#phrase)==phrase
            and (thai or lower:sub(#phrase+1,#phrase+1)==" ")) then
            text=text:sub(#phrase+1); trim(); return true
        end
        return false
    end
    local function tail(phrase,thai)
        local lower=text:lower()
        if lower==phrase or (#lower>#phrase and lower:sub(-#phrase)==phrase
            and (thai or lower:sub(-#phrase-1,-#phrase-1)==" ")) then
            text=text:sub(1,#text-#phrase); trim(); return true
        end
        return false
    end
    if loc.API.IsImageCorrection(text:lower()) then return nil,"subject-required" end
    for _=1,4 do
        local removed=false
        for _,phrase in ipairs({"please","could you","can you","would you","send me","show me","give me","get me",
            "find me","search for","look for","find","show","send","provide","fetch","display"}) do
            if lead(phrase,false) then removed=true; break end
        end
        if not removed then
            for _,phrase in ipairs({"ช่วย","ขอดูรูปภาพ","ขอดูภาพ","ขอดูรูป","ขอรูปภาพ","ขอรูป","ขอภาพ",
                "ส่งรูปภาพ","ส่งรูป","ส่งภาพ","ค้นหารูปภาพ","ค้นหารูป","ค้นหาภาพ","หารูปภาพ","หารูป","หาภาพ"}) do
                if lead(phrase,true) then removed=true; break end
            end
        end
        if not removed then break end
    end
    local excludeDrawings=false
    for _=1,4 do
        local removed=false
        for _,phrase in ipairs({"not an illustration","not a drawing","no illustrations","not a cartoon"}) do
            if tail(phrase,false) then excludeDrawings=true; removed=true; break end
        end
        if not removed then
            for _,phrase in ipairs({"ไม่เอาภาพวาด","ไม่ใช่ภาพวาด","ไม่เอาภาพ illustration"}) do
                if tail(phrase,true) then excludeDrawings=true; removed=true; break end
            end
        end
        if not removed then
            for _,phrase in ipairs({"from the internet","from online","please"}) do
                if tail(phrase,false) then removed=true; break end
            end
        end
        if not removed then
            for _,phrase in ipairs({"จากอินเทอร์เน็ต","จากเน็ต","มาให้หน่อย","หน่อย"}) do
                if tail(phrase,true) then removed=true; break end
            end
        end
        if not removed then break end
        text=text:gsub("[%s,;]+$","")
    end
    local kind
    for _,entry in ipairs({
        {"a real photograph of","photo",true},{"a real photo of","photo",true},{"real photograph of","photo",true},{"real photo of","photo",true},
        {"a photograph of","photo"},{"a photo of","photo"},{"photograph of","photo"},{"photo of","photo"},
        {"a picture of"},{"an image of"},{"picture of"},{"image of"},{"the logo of","logo"},{"a logo of","logo"},
    }) do
        if lead(entry[1],false) then kind=entry[2]; excludeDrawings=excludeDrawings or entry[3]==true; break end
    end
    trim()
    local generic={["photo"]=true,["image"]=true,["picture"]=true,["photograph"]=true,["a photo"]=true,
        ["an image"]=true,["a picture"]=true,["a photograph"]=true,["รูปภาพ"]=true,["ภาพ"]=true,["รูป"]=true}
    if #text<2 or generic[text:lower()] then return nil,"subject-required" end
    local subject=workspace.prefix(text,180):gsub("%s+$","")
    local query=workspace.prefix(subject..(kind and " "..kind or "")..(excludeDrawings and " not an illustration" or ""),180)
    if #subject<2 or not utf8.len(query) then return nil,"subject-required" end
    return {subject=subject,query=query,kind=kind,excludeDrawings=excludeDrawings}
end

-- A title match is only metadata evidence, never a guarantee of the pixels.
-- Unknown cross-language titles are not treated as positively relevant.
loc.API.ImageTitleRelevance=function(intent,title)
    local subject=type(intent)=="table" and intent.subject
    if type(subject)~="string" or #subject<2 or #subject>180 or not utf8.len(subject)
        or type(title)~="string" or #title>1024 or not utf8.len(title) then return "unknown" end
    local lower=title:lower()
    if intent.excludeDrawings then
        for _,word in ipairs({"illustration","drawing","diagram","vector","cartoon","render"}) do
            if lower:match("%f[%w]"..word.."s?%f[%W]") then return "mismatch" end
        end
        if lower:find("ภาพวาด",1,true) then return "mismatch" end
    end
    local requested=subject:lower()
    if requested:find("[\128-\255]") then
        return lower:find(requested,1,true) and "match" or "unknown"
    end
    local stop={the=true,a=true,an=true,of=true,["and"]=true,["or"]=true,with=true,from=true,
        ["for"]=true,["in"]=true,on=true,at=true,to=true}
    local function word(token)
        if #token>3 and token:sub(-1)=="s" and token:sub(-2)~="ss" then return token:sub(1,-2) end
        return token
    end
    local tokens,count={},0
    for token in requested:gmatch("[%w]+") do
        if not stop[token] then
            token=word(token)
            if not tokens[token] then tokens[token]=true; count+=1 end
        end
    end
    if count==0 or count>12 then return "unknown" end
    local matched={}
    for token in lower:gmatch("[%w]+") do matched[word(token)]=true end
    for token in pairs(tokens) do if not matched[token] then return "mismatch" end end
    return "match"
end

-- A retrieved candidate is never automatically selected. This data-only filter
-- accepts exact URLs from the current result set and preserves surrounding prose.
-- It does not search, fetch, or authorize any image.
loc.API.FilterRetrievedImageSources=function(messages,results,intent)
    local permitted,seen,selected,urls={},{},{},{}
    for i=1,math.min(5,#results) do
        local item=results[i]
        local url=type(item)=="table" and item.url
        if type(url)=="string" and #url<=2048 and url:match("^https://") and not url:find("[%c%s]")
            and not permitted[url] and (intent==nil or loc.API.ImageTitleRelevance(intent,item.title)=="match") then permitted[url]=item end
    end
    for _,message in ipairs(messages) do
        local retained={}
        for _,url in ipairs(type(message.imageSources)=="table" and message.imageSources or {}) do
            local candidate=type(url)=="string" and permitted[url]
            if candidate and not seen[url] then
                seen[url]=true
                retained[#retained+1]=url
                urls[#urls+1]=url
                selected[#selected+1]={message=message,result=candidate}
            end
        end
        message.imageSources=retained
    end
    return selected,urls
end

-- Data-only image-intent routing, independent of permission to retrieve.
-- The native fixture can recognize requests without activating a transport.
loc.API.ClassifyImageIntent=function(raw)
    if type(raw)~="string" or #raw>8192 or not utf8.len(raw) then return "none" end
    local t=raw:lower():gsub("^%s+",""):gsub("[%s%.!%?]+$","")
    local function any(phrases)
        for _,phrase in ipairs(phrases) do if t:find(phrase,1,true) then return true end end
        return false
    end
    local function word(w)
        return t:match("%f[%w]"..w.."%f[%W]")~=nil
    end
    if any({"attached image","attached photo","this attachment","ภาพที่แนบ","รูปที่แนบ","รูปที่ส่งมา"})
        and (word("analyze") or word("analyse") or word("describe") or word("explain") or any({"วิเคราะห์","อธิบาย"})) then
        return "analysis"
    end
    if t:match("^how%s") or t:match("^explain%f[%W]") or t:match("^what%s") or t:match("^why%s")
        or t:find("อธิบาย",1,true) or t:find("วิธีค้นหา",1,true) then return "explanation" end
    if any({"plain text only","text only","prose only","ข้อความอย่างเดียว","ตอบเป็นข้อความ"}) then return "none" end
    if loc.API.IsImageCorrection(t) then return "correction" end
    local noRetrieval=any({"do not search","don't search","no internet images","not from the internet","without internet images",
        "ไม่ใช้ภาพจากอินเทอร์เน็ต","ไม่ใช้รูปจากอินเทอร์เน็ต","ไม่เอารูปจากอินเทอร์เน็ต","ไม่ต้องค้นหารูป"})
    local noDrawing=any({"not an illustration","not a drawing","no image by layout","not image by layout","ไม่เอาภาพวาด","ไม่ใช่ภาพวาด"})
    local procedural=any({"using shapes","with shapes","image by layout","native ui shapes","using native ui","with native ui","ด้วย native ui","วาดภาพ","วาดรูป","ด้วยรูปทรง","สร้างภาพด้วย"})
        or t:match("^%s*draw%f[%W]") or t:match("^please%s+draw%f[%W]")
    local image=word("photo") or word("photos") or word("photograph") or word("image") or word("images")
        or word("picture") or word("pictures") or word("illustration") or word("logo") or word("wallpaper")
    local retrieve=image and (word("show") or word("send") or word("find") or word("search") or word("get")
        or word("provide") or word("give") or word("fetch") or word("download"))
    retrieve=retrieve or any({"ขอรูป","ขอดูรูป","ขอภาพ","ขอดูภาพ","ส่งรูป","ส่งภาพ","หารูป","หาภาพ","ค้นหารูป","ค้นหาภาพ","เอารูปจาก"})
    if noRetrieval then return procedural and "illustration" or "none" end
    if procedural and not noDrawing then return "illustration" end
    if retrieve then return "retrieval" end
    if image and (word("draw") or word("create") or word("make") or word("generate") or word("design")) then return "illustration" end
    return "none"
end

-- A short correction can use only the immediately related current-chat subject.
-- Do not retrieve anything here; the caller still owns all permission decisions.
loc.API.ResolveImageRequest=function(chat,userIndex,text)
    local intent=loc.API.ClassifyImageIntent(text)
    if intent=="retrieval" then return intent,loc.API.BuildImageQueryIntent(text) end
    if intent~="correction" then return intent,nil end
    local messages=type(chat)=="table" and chat.Messages
    if type(messages)~="table" or type(userIndex)~="number" or userIndex%1~=0 then return intent,nil end
    for i=math.min(userIndex-1,#messages),math.max(1,userIndex-12),-1 do
        local message=messages[i]
        if type(message)=="table" and message.role=="user" then
            local prior=loc.API.ClassifyImageIntent(message.text)
            if prior=="retrieval" then return intent,loc.API.BuildImageQueryIntent(message.text) end
            if prior~="correction" then break end
        end
    end
    return intent,nil
end

-- Public image search using Wikimedia Commons' MediaWiki API.
-- Search results contain direct thumbnail URLs returned by the API, never guessed URLs.
loc.API.ShouldSearchImages = function(userText)
    local intent=tostring(userText or ""):lower()
    local mode=loc.API.ClassifyImageIntent(userText)
    if mode=="illustration" or mode=="analysis" or mode=="explanation" or mode=="correction" then return false end
    -- Illustration instructions and explicit no-retrieval requests must never
    -- accidentally trigger the existing external-search path. This is a
    -- restrictive guard only, not a new search trigger or transport.
    for _,phrase in ipairs({"image by layout","using shapes","with shapes","do not search","don't search",
        "no internet images","not from the internet","without internet images","plain text only","text only","prose only","ข้อความอย่างเดียว","ตอบเป็นข้อความ","ไม่ใช้ภาพจากอินเทอร์เน็ต",
        "ไม่ใช้รูปจากอินเทอร์เน็ต","ไม่เอารูปจากอินเทอร์เน็ต","ไม่ต้องค้นหารูป","วาดภาพ","วาดรูป"}) do
        if intent:find(phrase,1,true) then return false end
    end
    if intent:match("^%s*how%s+to%f[%W]") or intent:match("^%s*how%s+do%s+i%f[%W]")
        or intent:match("^%s*explain%f[%W]") or intent:match("^%s*draw%f[%W]") then return false end
    local hasImageTarget = intent:match("%f[%a]images?%f[%A]")
        or intent:match("%f[%a]pictures?%f[%A]")
        or intent:match("%f[%a]photos?%f[%A]")
        or intent:match("%f[%a]logos?%f[%A]")
        or intent:match("%f[%a]wallpapers?%f[%A]")
        or intent:match("%f[%a]illustrations?%f[%A]")
        or intent:match("%f[%a]icons?%f[%A]")
        or intent:match("%f[%a]diagrams?%f[%A]")
        or intent:find("รูปภาพ", 1, true)
        or intent:find("หารูป", 1, true)
        or intent:find("ส่งรูป", 1, true)
        or intent:find("ส่งภาพ", 1, true)
        or intent:find("ขอรูป", 1, true)
        or intent:find("ขอภาพ", 1, true)
        or intent:find("โลโก้", 1, true)
    if not hasImageTarget then return false end
    local hasImageAction = intent:match("%f[%a]send%f[%A]")
        or intent:match("%f[%a]show%f[%A]")
        or intent:match("%f[%a]find%f[%A]")
        or intent:match("%f[%a]search%f[%A]")
        or intent:match("%f[%a]get%f[%A]")
        or intent:match("%f[%a]provide%f[%A]")
        or intent:match("%f[%a]give%f[%A]")
        or intent:match("%f[%a]display%f[%A]")
        or intent:match("%f[%a]share%f[%A]")
        or intent:match("%f[%a]fetch%f[%A]")
        or intent:match("%f[%a]download%f[%A]")
        or intent:find("where is", 1, true)
        or intent:find("can you send", 1, true)
        or intent:find("can you show", 1, true)
        or intent:find("ช่วยหา", 1, true)
        or intent:find("ช่วยส่ง", 1, true)
        or intent:find("แสดงรูป", 1, true)
        or intent:find("ค้นหารูป", 1, true)
    return hasImageAction ~= nil and hasImageAction ~= false
end

do local w=loc.API.Workspace
    w.redact=function(text)
        local active=loc.API.Active or {}
        for _,secret in ipairs({active.APIKey or "",active.WebSearchKey or ""}) do
            if type(secret)=="string" and #secret>=4 then
                text=text:gsub(secret:gsub("([^%w])","%%%1"),"[redacted]")
            end
        end
        text=text:gsub("([Bb]earer%s+)[%w_.%-%+/=]+","%1[redacted]")
        text=text:gsub("sk%-%w[%w_%-]+","[redacted]"):gsub("AIza[%w_%-]+","[redacted]")
        text=text:gsub("gh[pousr]_[%w_]+","[redacted]"):gsub("github_pat_[%w_]+","[redacted]")
        text=text:gsub("tvly%-[%w_%-]+","[redacted]"):gsub("eyJ[%w_%-]+%.[%w_%-]+%.[%w_%-]+","[redacted]")
        return text
    end
end
do local w=loc.API.Workspace
    w.contextLimits={["16 KB"]=16384,["48 KB"]=49152,["96 KB"]=98304}
    w.contextSetting=function(value)
        return type(value)=="string" and w.contextLimits[value] and value or "48 KB"
    end
    -- BF-02: inspect only the target conversation, before context trimming.
    -- Never infer a first turn from an empty budget, a retry, or Global Memory.
    w.sessionContinuity=function(chat,userIndex)
        local list=type(chat)=="table" and chat.Messages
        if type(list)~="table" or type(userIndex)~="number" or userIndex%1~=0
            or userIndex<1 or type(list[userIndex])~="table" or list[userIndex].role~="user" then return "unknown" end
        if userIndex==1 then return "new" end
        local assistant=false
        for i=userIndex-1,math.max(1,userIndex-200),-1 do
            local message=list[i]
            if type(message)=="table" then
                if message.role=="assistant" then assistant=true
                elseif message.role=="user" and assistant then return "existing" end
            end
        end
        -- An incomplete/damaged history is not evidence of a new conversation.
        return "unknown"
    end
    w.continuityHint=function(status)
        if status=="new" then
            return "\n\nSESSION CONTINUITY: This is the first turn of this chat. Greet naturally if appropriate; answer direct requests directly."
        elseif status=="existing" then
            return "\n\nSESSION CONTINUITY: This chat has prior turns. Respond directly without repeated greetings, introductions or unnecessary name repetition. Respond naturally to an explicit greeting. Do not invent omitted history."
        end
        return "\n\nSESSION CONTINUITY: Prior context is uncertain. Respond directly without assuming this is a new chat or inventing history."
    end
    w.context=function(chat,userIndex,compose)
        local continuity=w.sessionContinuity(chat,userIndex)
        local list=chat.Messages
        local current=list[userIndex]
        if not current or current.role~="user" then return {},0,0,continuity end
        local function pack(message)
            local text=tostring(compose(message) or "")
            return {role=message.role,content=text,attachments=message.attachments},#text
        end
        local entry,size=pack(current)
        local limit=w.contextLimits[w.contextSetting(chat.ContextBudget)]
        local groups,used,count={},size,1
        local endIndex=userIndex-1
        while endIndex>0 and count<200 do
            local start=endIndex
            while start>0 and list[start].role~="user" and endIndex-start<199 do start-=1 end
            if start==0 or list[start].role~="user" or start==endIndex then break end
            local turn,bytes={},0
            for i=start,endIndex do
                local message=list[i]
                if message.role=="user" or message.role=="assistant" then
                    local item,length=pack(message)
                    turn[#turn+1]=item; bytes+=length
                    if used+bytes>limit then break end
                end
            end
            if used+bytes>limit or #turn<2 or count+#turn>200 then break end
            groups[#groups+1]=turn; used+=bytes; count+=#turn; endIndex=start-1
        end
        local result={}
        for i=#groups,1,-1 do
            for _,message in ipairs(groups[i]) do result[#result+1]=message end
        end
        result[#result+1]=entry
        return result,used,endIndex,continuity
    end
end
loc.API.AttachmentFiles={}
do local api=loc.API; local files=api.AttachmentFiles
    local function binaryFormat(data)
        if data:sub(1,8)=="\137PNG\r\n\26\n" then return "image","image/png" end
        if data:byte(1)==255 and data:byte(2)==216 then return "image","image/jpeg" end
        if data:sub(1,4)=="RIFF" and data:sub(9,12)=="WEBP" then return "image","image/webp" end
        if data:sub(1,5)=="%PDF-" then return "document","application/pdf" end
    end

    function files.checkData(kind,mime,data)
        if type(data)~="string" then return false,"File removed or could not be read." end
        if kind=="text" then
            local redact=api.Workspace and api.Workspace.redact
            local lower=data:lower()
            if (redact and redact(data)~=data) or data:find("-----BEGIN [A-Z ]*PRIVATE KEY-----")
                or lower:find('["\']?api[_%-]?key["\']?%s*[:=]%s*["\']?[%w_%-]+')
                or lower:find('["\']?password["\']?%s*[:=]%s*["\']?[%w_%-]+') then
                return false,"File appears to contain credentials and was not attached."
            end
        else
            if #data>4*1024*1024 then return false,"Images and PDFs must be 4 MB or smaller." end
            local actualKind,actualMime=binaryFormat(data)
            if actualKind~=kind or actualMime~=mime then return false,"File content does not match its image or PDF type." end
        end
        return true
    end

end
-- Locate only a complete top-level object, respecting quoted strings and escapes.
-- A missing close is recoverable only at EOF, a fresh native opener, or a
-- new prose line. Never invent JSON data, guess an incomplete object, or
-- interpret recovered tail text as an action.
do
    local types={
        ["interactive-panel"]="Interactive Panel",["interactive-table"]="Interactive Table",["numeric-demo"]="Numeric Demo",
        chart="Chart",table="Table",stat="Statistic",heading="Heading",divider="Divider",progress="Progress",image="Image",["code-block"]="Content Preview"
    }
    local wireReasons={
        ["object-required"]="Expected a JSON object after the opening marker.",
        ["incomplete-json"]="JSON ended before the object was complete.",
        ["incomplete-or-size-limit"]="JSON is incomplete or exceeds 16 KB.",
        ["invalid-json"]="JSON could not be decoded.",
        ["nesting-limit"]="JSON exceeds 64 nesting levels.",
        ["size-limit"]="JSON exceeds 16 KB.",
        ["mismatched-brackets"]="JSON brackets or braces do not match.",
        ["nested-marker"]="JSON contains a nested Native or action marker.",
        ["missing-close"]="Expected a Native closing marker.",
        ["missing-close-invalid-json"]="JSON could not be decoded before the missing closing marker.",
        ["missing-close-invalid-schema"]="Object did not qualify for missing-marker recovery.",
        ["component-limit"]="The answer exceeds 12 Native components.",
        ["illustration-budget"]="The answer exceeds 440 illustration geometry units. Simplify the drawings."
    }
    loc.API.NativeKnownType=function(kind) return type(kind)=="string" and types[kind]~=nil end
    loc.API.NativeDiagnosticText=function(stage,index,kind,issue)
        if not (ver.sion:find("-pre.",1,true) or ver.sion:find("-rc.",1,true)) then
            return "[Native component unavailable]"
        end
        local name=type(kind)=="string" and types[kind] or "Unknown"
        if (loc.API.ChatPreferences or {}).ErrorDetail=="Simple" then
            return "Native UI unavailable · "..name.."\nCheck the component fields or retry the response."
        end
        local lines={
            "Native UI unavailable",
            "Stage: "..stage.." · Component #"..tostring(index or 1).." · "..name,
            "Path: "..issue.path:sub(1,150).." · "..issue.code,
            "Reason: "..issue.reason
        }
        if issue.expected then lines[#lines+1]="Expected: "..issue.expected end
        return table.concat(lines,"\n")
    end
    loc.API.NativeWireIssue=function(code)
        return {path="$",code=code,reason=wireReasons[code] or "The Native block could not be read."}
    end
end

loc.API.NativeScalar = function(v)
    if type(v)=="table" and loc.API.NativeSchema and loc.API.NativeSchema.colorCell then
        return loc.API.NativeSchema.colorHex(loc.API.NativeSchema.colorCell(v)) or ""
    end
    if type(v)=="string" then
        if #v > 4000 then return "[Text exceeds component limit]" end
        return v
    end
    if type(v)=="number" and v==v and math.abs(v)<math.huge then return tostring(v) end
    if type(v)=="boolean" then return tostring(v) end
    return ""
end
-- Shared validator for rendering and Beta-OFF/copy fallback. No model-defined
-- behavior, instance access, callbacks, expressions or persistence.
loc.API.ValidateNativeNumericDemo = function(d)
    local schema=loc.API.NativeSchema
    return schema.fields(d,{type=true,label=true,min=true,max=true,value=true,step=true,dynamicColor=true,title=true})
        and d.type=="numeric-demo" and schema.short(d.label) and (d.title==nil or schema.short(d.title))
        and (d.dynamicColor==nil or type(d.dynamicColor)=="boolean") and schema.numericRangeIssue(d,"$")==nil
end

-- Closed schema: no behavior supplied by the model, no cross-panel binding.
-- Shared schema helpers for data-only Native components.
loc.API.NativeSchema = {
    limits={states=6,derived=6,formulaDepth=5,formulaNodes=90,conditionDepth=5,conditionNodes=120,
        rows=12,rowWidth=3,leaves=24,layoutDepth=4,containers=16,children=8,charts=4,pies=1,tables=2,chartItems=6}
}
do
    local function fields(t,allowed)
        if type(t)~="table" then return false end
        for k in pairs(t) do if not allowed[k] then return false end end
        return true
    end
    local function array(t,lo,hi)
        if type(t)~="table" or #t<lo or #t>hi then return false end
        local n=#t
        for k in pairs(t) do
            if type(k)~="number" or k%1~=0 or k<1 or k>n then return false end
        end
        for i=1,n do if t[i]==nil then return false end end
        return true
    end
    local function short(v)
        return type(v)=="string" and #v<=120 and v:find("%S")~=nil and not v:find("%c")
    end
    local function number(v)
        return type(v)=="number" and v==v and math.abs(v)<=1e12
    end
    local function id(v)
        return type(v)=="string" and #v<=24 and v:match("^[A-Za-z][A-Za-z0-9_]*$")~=nil
    end
    local schema=loc.API.NativeSchema
    schema.fields=fields
    schema.array=array
    schema.short=short
    schema.number=number
    schema.id=id
    schema.index=function(path,i) return path.."["..i.."]" end
    schema.report=function()
        local report={}
        function report.fail(path,code,reason,expected)
            -- Only call with paths and descriptions built from the schema, never payload keys or values.
            report.issue=report.issue or {path=path,code=code,reason=reason,expected=expected}
            return false
        end
        return report
    end
    schema.numericRangeIssue=function(d,path)
        local report=schema.report()
        local fail=report.fail
        for _,key in ipairs({"min","max","value","step"}) do
            local value=d[key]
            if not number(value) or math.abs(value)>10000 or value%1~=0 then
                fail(path.."."..key,"NUMBER_STATE_INTEGER","Expected an integer from -10000 to 10000.")
                return report.issue
            end
        end
        local span=d.max-d.min
        if span<=0 then fail(path..".max","NUMBER_STATE_RANGE","Maximum must be greater than minimum.")
        elseif d.step<=0 or span%d.step~=0 or span/d.step>1000 then
            fail(path..".step","NUMBER_STATE_STEP","Expected a positive step that divides the range into at most 1000 intervals.")
        elseif d.value<d.min or d.value>d.max or (d.value-d.min)%d.step~=0 then
            fail(path..".value","NUMBER_STATE_GRID","Initial value must be within the range and on the step grid.")
        end
        return report.issue
    end
    schema.checkFields=function(value,allowed,path,fail)
        if type(value)~="table" then return fail(path,"OBJECT_REQUIRED","Expected a JSON object.") end
        local unsupported
    for key in pairs(value) do
        if not allowed[key] then
            local name=type(key)=="string" and #key<=40 and key:match("^[A-Za-z_][A-Za-z0-9_]*$") and key or "<field>"
            -- Values and arbitrary/non-identifier keys stay out of diagnostics.
            local redact=loc.API.Workspace and loc.API.Workspace.redact
            if redact and redact(name)~=name then name="<field>" end
            if not unsupported or name<unsupported then unsupported=name end
        end
    end
    if unsupported then return fail(path.."."..unsupported,"UNSUPPORTED_FIELD","Object contains a field outside its allowlist.","Use only fields for this component or expression.") end
        return true
    end
end

do
    local schema=loc.API.NativeSchema
    local operations={
        add={2,function(a,b) return a+b end},
        subtract={2,function(a,b) return a-b end},
        multiply={2,function(a,b) return a*b end},
        divide={2,function(a,b) if b~=0 then return a/b end end},
        modulo={2,function(a,b) if b~=0 then return a%b end end},
        percentage={2,function(a,b) if b~=0 then return a/b*100 end end},
        min={2,math.min}, max={2,math.max},
        clamp={3,function(a,b,c) if b<=c then return math.clamp(a,b,c) end end},
        round={1,math.round}, abs={1,math.abs}
    }
    local function validate(expr,visit,budget,depth,path,fail)
        budget.left-=1
        if budget.left<0 or depth>schema.limits.formulaDepth then
            return fail(path,"FORMULA_BUDGET","Derived expression exceeds its complexity limit.","Depth ≤5 and 90 expression nodes per panel.")
        end
        if schema.number(expr) then return true end
        if type(expr)~="table" then
            return fail(path,"FORMULA_EXPRESSION","Expected a finite numeric literal, ref object, or operation.","Magnitude ≤1e12.")
        end
        if expr.ref~=nil then
            if not schema.checkFields(expr,{ref=true},path,fail) then return false end
            if not schema.id(expr.ref) then return fail(path..".ref","REFERENCE_ID","Expected a local state ID.") end
            return visit(expr.ref,path..".ref")
        end
        if not schema.checkFields(expr,{op=true,args=true},path,fail) then return false end
        local op=type(expr.op)=="string" and operations[expr.op]
        if not op then
            return fail(path..".op","FORMULA_OPERATOR","Unsupported arithmetic operator.",
                "add, subtract, multiply, divide, modulo, percentage, min, max, clamp, round, abs.")
        end
        if not schema.array(expr.args,op[1],op[1]) then
            return fail(path..".args","FORMULA_ARITY","Wrong number of arithmetic arguments.",tostring(op[1]).." arguments.")
        end
        for i,arg in ipairs(expr.args) do
            if not validate(arg,visit,budget,depth+1,schema.index(path..".args",i),fail) then return false end
        end
        return true
    end
    local function evaluate(expr,values)
        if type(expr)=="number" then return expr end
        if expr.ref then return values[expr.ref] end
        local args={}
        for i,arg in ipairs(expr.args) do
            local value=evaluate(arg,values)
            if value==nil then return nil end
            args[i]=value
        end
        local result=operations[expr.op][2](table.unpack(args))
        if schema.number(result) then return result end
        return nil
    end
    schema.derivedOrder=function(defs,declared,fail)
        local order,marks,budget={},{},{left=schema.limits.formulaNodes}
        local function visit(id,path)
            local def=defs[id]
            if not def or def.kind~="number" then return fail(path,"NUMERIC_REFERENCE","Expected a declared local number or derived state.") end
            if marks[id]==1 then return fail(path,"DERIVED_CYCLE","This reference creates a circular derived dependency.") end
            if not def.path or marks[id]==2 then return true end
            marks[id]=1
            if not validate(def.expr,visit,budget,1,def.path..".expr",fail) then return false end
            marks[id]=2
            order[#order+1]=id
            return true
        end
        for i,entry in ipairs(declared) do
            if not visit(entry.id,schema.index("derived",i)..".id") then return nil end
        end
        return order
    end
    schema.recompute=function(values,defs,order)
        for _,id in ipairs(order) do values[id]=evaluate(defs[id].expr,values) end
    end
    schema.initial=function(defs,order)
        local values={}
        for id,def in pairs(defs) do values[id]=def.value end
        schema.recompute(values,defs,order)
        return values
    end
    schema.display=function(value)
        if type(value)=="number" then return string.format("%.10g",value) end
        return value==nil and "Unavailable" or tostring(value)
    end
end

do
    local schema=loc.API.NativeSchema
    local logic={["and"]=2,["or"]=2,["not"]=1}
    local comparisons={
        eq=function(a,b) return a==b end,
        ne=function(a,b) return a~=b end,
        gt=function(a,b) return a>b end,
        lt=function(a,b) return a<b end,
        ge=function(a,b) return a>=b end,
        le=function(a,b) return a<=b end,
    }
    local function operandKind(value,defs)
        if schema.number(value) then return "number" end
        if schema.short(value) then return "choice" end
        if type(value)=="boolean" then return "boolean" end
        if schema.fields(value,{ref=true}) and schema.id(value.ref) and defs[value.ref] then return defs[value.ref].kind end
        return nil
    end
    local function validate(expr,defs,budget,depth,path,fail)
        budget.left-=1
        if budget.left<0 or depth>schema.limits.conditionDepth then
            return fail(path,"CONDITION_BUDGET","Condition exceeds its complexity limit.","Depth ≤5 and 120 condition nodes per panel.")
        end
        if operandKind(expr,defs)=="boolean" then return true end
        if type(expr)=="table" and expr.ref~=nil then
            if not schema.checkFields(expr,{ref=true},path,fail) then return false end
            return fail(path..".ref","BOOLEAN_REFERENCE","A standalone condition must reference a declared boolean state.")
        end
        if not schema.checkFields(expr,{op=true,args=true},path,fail) then return false end
        local op=type(expr.op)=="string" and expr.op
        local count=op and logic[op]
        if not count and not (op and comparisons[op]) then
            return fail(path..".op","CONDITION_OPERATOR","Unsupported comparison or logical operator.","eq, ne, gt, lt, ge, le, and, or, not.")
        end
        if not schema.array(expr.args,count or 2,count or 2) then
            return fail(path..".args","CONDITION_ARITY","Wrong number of condition arguments.",tostring(count or 2).." arguments.")
        end
        for i,arg in ipairs(expr.args) do
            local argPath=schema.index(path..".args",i)
            if count then
                if not validate(arg,defs,budget,depth+1,argPath,fail) then return false end
            else
                local kind=operandKind(arg,defs)
                if not kind or ((op~="eq" and op~="ne") and kind~="number") then
                    return fail(argPath,"CONDITION_OPERAND","Invalid comparison operand.","eq/ne use scalars or local refs. Ordered comparisons require numbers.")
                end
            end
        end
        return true
    end
    local function resolve(value,values)
        if type(value)=="table" then return values[value.ref] end
        return value
    end
    local function evaluate(expr,values)
        if type(expr)~="table" or expr.ref then return resolve(expr,values) end
        local op,args=expr.op,expr.args
        if logic[op] then
            local a=evaluate(args[1],values)
            if a==nil then return nil end
            if op=="not" then return not a end
            if op=="and" and not a then return false end
            if op=="or" and a then return true end
            return evaluate(args[2],values)
        end
        local a,b=resolve(args[1],values),resolve(args[2],values)
        if a==nil or b==nil then return nil end
        return comparisons[op](a,b)
    end
    local colors={Blue=true,Green=true,Purple=true,Red=true,Amber=true,Muted=true}
    local controls={slider=true,checkbox=true,select=true,button=true,["color-picker"]=true}
    schema.validatePresentation=function(c,allowed,defs,budget,path,fail)
        allowed.when=true
        if c.when~=nil and not validate(c.when,defs,budget,1,path..".when",fail) then return false end
        if controls[c.type] then
            allowed.enableWhen=true
            if c.enableWhen~=nil and not validate(c.enableWhen,defs,budget,1,path..".enableWhen",fail) then return false end
        elseif c.enableWhen~=nil then
            return fail(path..".enableWhen","UNSUPPORTED_FIELD","Only slider, checkbox, select, button and color-picker support enableWhen.")
        end
        local function branch(rule,key,check,expected)
            local field=path.."."..key
            if not schema.checkFields(rule,{["if"]=true,["then"]=true,["else"]=true},field,fail) then return false end
            if not check(rule["then"]) then return fail(field..".then","CONDITION_BRANCH","Invalid true branch.",expected) end
            if not check(rule["else"]) then return fail(field..".else","CONDITION_BRANCH","Invalid false branch.",expected) end
            return validate(rule["if"],defs,budget,1,field..".if",fail)
        end
        if c.type~="chart" and c.type~="interactive-table" and c.type~="color-swatch"
            and c.type~="gradient-swatch" and c.type~="color-picker" then
            allowed.textWhen=true; allowed.colorWhen=true
            if c.textWhen~=nil and not branch(c.textWhen,"textWhen",schema.short,"Nonempty text of 1–120 bytes. To hide a leaf, use when with a fixed label.") then return false end
            if c.colorWhen~=nil and not branch(c.colorWhen,"colorWhen",function(name)
                return type(name)=="string" and colors[name]==true
            end,"Blue, Green, Purple, Red, Amber, Muted.") then return false end
        end
        return true
    end
    schema.validateCondition=validate
    schema.condition=function(expr,values)
        return expr==nil or evaluate(expr,values)==true
    end
    schema.branch=function(rule,values,default)
        if not rule then return default end
        return schema.condition(rule["if"],values) and rule["then"] or rule["else"]
    end
end

do
    local schema=loc.API.NativeSchema
    local containers={stack=true,column=true,row=true,columns=true,grid=true,card=true,tabs=true,collapse=true,
        group=true,overlay=true,responsive=true}
    local function range(min,max)
        return function(value) return schema.number(value) and value>=min and value<=max end
    end
    local function choice(...)
        local options={}
        for _,name in ipairs({...}) do options[name]=true end
        return function(value) return type(value)=="string" and options[value]==true end
    end
    local pixels=range(0,480)
    local function width(value)
        return pixels(value) or (schema.fields(value,{scale=true}) and range(0.05,1)(value.scale))
    end
    local rgb=function(value)
        if not schema.array(value,3,3) then return false end
        for _,channel in ipairs(value) do
            if not schema.number(channel) or channel%1~=0 or channel<0 or channel>255 then return false end
        end
        return true
    end
    schema.rgb=rgb
    function schema.readColor(value)
        if rgb(value) then return value end
        if type(value)~="string" or #value>32 then return nil end
        local hex=value:match("^#?(%x%x%x%x%x%x)$")
        if hex then return {tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16)} end
        local r,g,b=value:match("^%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*$")
        local channels={tonumber(r),tonumber(g),tonumber(b)}
        if rgb(channels) then return channels end
    end
    function schema.colorHex(value)
        if rgb(value) then return string.format("#%02X%02X%02X",value[1],value[2],value[3]) end
    end
    function schema.colorCell(value)
        return schema.fields(value,{color=true}) and rgb(value.color) and value.color or nil
    end
    function schema.validateColorLeaf(c,defs,path,fail)
        local allowed={type=true,label=true,when=true,style=true}
        local function dimension(value,low,high)
            return value==nil or (schema.number(value) and value%1==0 and value>=low and value<=high)
        end
        if c.type=="gradient-swatch" then
            allowed.stops=true; allowed.rotation=true; allowed.size=true; allowed.radius=true
            if not schema.array(c.stops,2,6) or not dimension(c.rotation,0,359) then
                return fail(path,"COLOR_GRADIENT","Expected 2–6 gradient stops and integer rotation 0–359.")
            end
            local previous=-1
            for i,stop in ipairs(c.stops) do
                if not schema.fields(stop,{at=true,color=true}) or not rgb(stop.color) or not schema.number(stop.at)
                    or stop.at<=previous or stop.at>1 or (i==1 and stop.at~=0) or (i==#c.stops and stop.at~=1) then
                    return fail(schema.index(path..".stops",i),"COLOR_STOP","Expected ascending offsets from 0 to 1 with RGB colors and both endpoints.")
                end
                previous=stop.at
            end
        elseif c.type=="color-picker" then
            allowed.bind=true; allowed.enableWhen=true
            if type(c.bind)~="string" or not defs[c.bind] or defs[c.bind].kind~="color" then
                return fail(path..".bind","COLOR_BIND","Expected a declared local color state.")
            end
        else
            allowed.color=true; allowed.bind=true; allowed.size=true; allowed.radius=true
            if c.bind~=nil then
                if type(c.bind)~="string" or not defs[c.bind] or defs[c.bind].kind~="color" or c.color~=nil then
                    return fail(path..".bind","COLOR_BIND","Use a declared color state or a fixed color.")
                end
            elseif not rgb(c.color) then return fail(path..".color","COLOR_RGB","Expected three integer channels from 0 to 255.") end
        end
        if not dimension(c.size,12,64) or not dimension(c.radius,0,24) then
            return fail(path,"COLOR_DIMENSIONS","Expected size 12–64 and radius 0–24.")
        end
        return schema.checkFields(c,allowed,path,fail)
    end
    local styleRules={
        width={width,"0–480 pixels or {scale:0.05–1}"},
        height={pixels,"0–480 pixels"},heightBind={schema.id,"local numeric state ID"},minWidth={pixels,"0–480 pixels"},maxWidth={pixels,"0–480 pixels"},
        minHeight={pixels,"0–480 pixels"},maxHeight={pixels,"0–480 pixels"},
        padding={range(0,24),"0–24 pixels"},flex={range(0,8),"0–8 row weight"},
        wrap={function(v) return type(v)=="boolean" end,"boolean"},
        horizontal={choice("left","center","right"),"left/center/right"},
        vertical={choice("top","center","bottom"),"top/center/bottom"},
        justify={choice("start","center","end","space-between"),"start/center/end/space-between"},
        aspectRatio={range(0.25,4),"0.25–4 (width / height)"},
        background={rgb,"[red,green,blue] (0–255)"},
        transparency={range(0,1),"0–1"},stroke={rgb,"[red,green,blue] (0–255)"},
        border={range(0,4),"0–4 pixels"},radius={range(0,24),"0–24 pixels"},
        clip={function(v) return type(v)=="boolean" end,"boolean"},
        layer={function(v) return range(0,12)(v) and v%1==0 end,"integer 0–12 within an overlay"},
        breakpoint={range(140,480),"140–480 pixels (responsive containers only)"},
    }
    schema.layoutRegistry={types=containers,styles=styleRules}
    function schema.validateLayoutStyle(style,kind,path,fail,defs)
        if style==nil then return true end
        if type(style)~="table" then return fail(path,"LAYOUT_STYLE","Expected a style object.") end
        for key,value in pairs(style) do
            local rule=styleRules[key]
            if not rule then return fail(path,"LAYOUT_STYLE_FIELD","Unsupported layout style property.") end
            if not rule[1](value) then return fail(path.."."..key,"LAYOUT_STYLE_VALUE","Expected "..rule[2]..".") end
        end
        if style.heightBind and (not defs[style.heightBind] or defs[style.heightBind].kind~="number" or style.height~=nil) then
            return fail(path..".heightBind","LAYOUT_BIND","Use a declared numeric state without a fixed style.height.")
        end
        if (style.minWidth or 0)>(style.maxWidth or 480) or (style.minHeight or 0)>(style.maxHeight or 480) then
            return fail(path,"LAYOUT_STYLE_RANGE","Minimum dimensions must not exceed maximum dimensions.")
        end
        if style.breakpoint~=nil and kind~="responsive" then
            return fail(path..".breakpoint","LAYOUT_STYLE_SCOPE","Breakpoint requires a responsive container.")
        end
        if kind=="overlay" and style.height==nil and style.heightBind==nil and style.aspectRatio==nil then
            return fail(path,"OVERLAY_HEIGHT","Supply a fixed height or aspectRatio for an overlay.")
        end
        return true
    end
    function schema.layoutGuide()
        local keys={}
        for key in pairs(styleRules) do keys[#keys+1]=key end
        table.sort(keys)
        for i,key in ipairs(keys) do keys[i]=key.." ("..styleRules[key][2]..")" end
        return "\nCOMPOSABLE LAYOUT: Layout groups and standard leaves may use style. Use group for vertical composition, overlay with style.height or style.aspectRatio, and responsive for row-to-column at style.breakpoint (default 320px). Group visibility uses when. spacer aliases space. Keep text and controls readable on narrow screens. Optional styles: "..table.concat(keys,", ")..".\n"
    end
    function schema.fitWidth(style,available,defaultWidth)
        local value=style.width
        if type(value)=="table" then value=value.scale*available end
        return math.floor(math.min(available,math.clamp(value or defaultWidth,style.minWidth or 0,style.maxWidth or math.max(480,available))))
    end
    function schema.layoutLines(width,items,kind,columns,gap,style)
        local lines={{}}
        local used=0
        local horizontal=kind=="row" or kind=="columns" or (kind=="responsive" and width>=(style.breakpoint or 320))
        local grid=kind=="grid"
        for _,item in ipairs(items) do
            local line=lines[#lines]
            local defaultWidth=grid and math.floor((width-(columns-1)*gap)/columns)
                or horizontal and (style.wrap==false and math.max(1,(width-(#items-1)*gap)/#items) or math.max(96,(width-(#items-1)*gap)/#items))
                or width
            item.width=schema.fitWidth(item.style,width,defaultWidth)
            if #line>0 and ((grid and #line>=columns) or (not horizontal and not grid) or used+gap+item.width>width) then
                line={}
                lines[#lines+1]=line
                used=0
            end
            used+=item.width+(#line>0 and gap or 0)
            line[#line+1]=item
        end
        for _,line in ipairs(lines) do
            local sum,weight=0,0
            for _,item in ipairs(line) do
                sum+=item.width
                weight+=item.style.flex or 0
            end
            local spare=math.max(0,width-sum-math.max(0,#line-1)*gap)
            for _,item in ipairs(line) do
                if weight>0 and item.style.flex then
                    item.width=math.floor(math.min(item.style.maxWidth or width,item.width+spare*item.style.flex/weight))
                end
            end
        end
        return lines
    end
    schema.isLayout=function(node)
        return type(node)=="table" and type(node.type)=="string" and containers[node.type]==true
    end
    schema.gridColumns=function(width,count,desired,gap)
        if count<=1 or desired<=1 then return 1 end
        local capacity=math.floor((width+gap)/(110+gap))
        return math.max(1,math.min(count,desired,capacity))
    end
    schema.walkLeaves=function(d,visit)
        local function walk(node)
            if not schema.isLayout(node) then visit(node)
            elseif node.type=="tabs" then
                for _,tab in ipairs(node.tabs) do walk(tab.content) end
            else
                for _,child in ipairs(node.children) do walk(child) end
            end
        end
        if d.layout then walk(d.layout)
        else
            for _,row in ipairs(d.rows) do for _,c in ipairs(row) do visit(c) end end
        end
    end
end

do
    local schema=loc.API.NativeSchema
    local coordinates={scatter={"x","y"},candlestick={"open","high","low","close"}}
    schema.chartItems=function(chart)
        return chart.series or chart.points or chart.ohlc
    end
    schema.chartSample=function(kind,item,values)
        local keys=coordinates[kind]
        if not keys then
            local v=values[item.bind]
            return schema.number(v) and v>=0 and v or nil
        end
        local sample={}
        for i,key in ipairs(keys) do
            local source=item[key]
            local value=type(source)=="number" and source or values[source.ref]
            if not schema.number(value) then return nil end
            sample[i]=value
        end
        if kind=="candlestick" and (sample[2]<math.max(sample[1],sample[4]) or sample[3]>math.min(sample[1],sample[4])) then
            return nil
        end
        return sample
    end
    schema.chartDisplay=function(kind,sample)
        if type(sample)~="table" then return schema.display(sample) end
        local text={}
        for i,value in ipairs(sample) do text[i]=schema.display(value) end
        return table.concat(text,kind=="scatter" and ", " or " | ")
    end
    schema.validateChart=function(c,fields,defs,initial,path,fail)
        local kind=c.chartType
        fields.chartType=true
        local keys=type(kind)=="string" and coordinates[kind]
        if keys then
            fields.xLabel=true; fields.yLabel=true
            for _,axis in ipairs({"xLabel","yLabel"}) do
                if c[axis]~=nil and not schema.short(c[axis]) then return fail(path.."."..axis,"CHART_AXIS","Expected a short axis label.") end
            end
            local field=kind=="scatter" and "points" or "ohlc"
            fields[field]=true
            local list=path.."."..field
            if not schema.array(c[field],1,schema.limits.chartItems) then
                return fail(list,"CHART_ITEMS","Missing or invalid reactive chart entries.","1–6 objects. Scatter uses points; candlestick uses ohlc.")
            end
            local allowed={label=true}
            for _,key in ipairs(keys) do allowed[key]=true end
            for i,item in ipairs(c[field]) do
                local entry=schema.index(list,i)
                if not schema.checkFields(item,allowed,entry,fail) then return false end
                if not schema.short(item.label) or #item.label>32 then return fail(entry..".label","CHART_LABEL","Expected a label of 1–32 bytes.") end
                for _,key in ipairs(keys) do
                    local v=item[key]
                    local def=schema.fields(v,{ref=true}) and schema.id(v.ref) and defs[v.ref]
                    if not schema.number(v) and (not def or def.kind~="number") then
                        return fail(entry.."."..key,"CHART_COORDINATE","Invalid or missing chart coordinate.","Use a finite number of magnitude ≤1e12 or a ref to a local numeric state.")
                    end
                end
                -- OHLC ordering belongs to chartSample. A bad sample can recover after input changes.
            end
            return true
        end
        if kind~="bar" and kind~="horizontal-bar" and kind~="line" and kind~="pie" then
            return fail(path..".chartType","CHART_TYPE","Unsupported reactive chart type.","bar, horizontal-bar, line, pie, scatter, candlestick.")
        end
        fields.series=true
        if not schema.array(c.series,kind=="line" and 2 or 1,schema.limits.chartItems) then
            return fail(path..".series","CHART_ITEMS","Invalid reactive series count.","1–6 entries, at least 2 for line.")
        end
        local seen={}
        for i,item in ipairs(c.series) do
            local entry=schema.index(path..".series",i)
            if not schema.checkFields(item,{label=true,bind=true},entry,fail) then return false end
            if not schema.short(item.label) or #item.label>32 then return fail(entry..".label","CHART_LABEL","Expected a label of 1–32 bytes.") end
            local def=type(item.bind)=="string" and defs[item.bind]
            if not def or def.kind~="number" or seen[item.bind] then
                return fail(entry..".bind","CHART_BIND","Expected a distinct local number or derived state.")
            end
            if (kind~="pie" and (not def.min or def.min<0)) or
                (kind=="pie" and ((def.min and def.min<0) or (initial[item.bind] and initial[item.bind]<0))) then
                return fail(entry..".bind","CHART_RANGE","This chart needs a nonnegative series.","For bar, horizontal-bar and line, declare 0 <= min < max on the bound state or derived entry, not on series.")
            end
            seen[item.bind]=true
        end
        return true
    end
    schema.axisRange=function(lo,hi)
        if lo==nil then return 0,1 end
        if lo==hi then
            local padding=math.max(1,math.abs(lo)*0.05)
            return lo-padding,hi+padding
        end
        return lo,hi
    end
    schema.pieBounds=function(samples,count)
        local total=0
        for i=1,count do total+=samples[i] or 0 end
        local bounds={}
        if total>0 then
            local cumulative=0
            for i=1,count do
                cumulative+=samples[i] or 0
                bounds[i]=cumulative/total
            end
        end
        return bounds,total
    end
end

do
    local schema=loc.API.NativeSchema
    schema.validateTable=function(d,insidePanel,path,fail)
        path=path or "$"
        local report
        if not fail then report=schema.report(); fail=report.fail end
        local function validate()
            local allowed={type=true,headers=true,rows=true,pageSize=true,filterColumn=true}
            local title=insidePanel and "label" or "title"
            allowed[title]=true
            if insidePanel then allowed.when=true end
            if not schema.checkFields(d,allowed,path,fail) then return false end
            if d.type~="interactive-table" then return fail(path..".type","COMPONENT_TYPE","Expected interactive-table.") end
            if d[title]~=nil and not schema.short(d[title]) then return fail(path.."."..title,"TABLE_TITLE","Expected short display text.") end
            if not schema.array(d.headers,1,6) then return fail(path..".headers","TABLE_HEADERS","Expected 1–6 headers.") end
            if not schema.array(d.rows,0,60) then return fail(path..".rows","TABLE_ROWS","Expected 0–60 local rows.") end
            if d.pageSize~=nil and (not schema.number(d.pageSize) or d.pageSize%1~=0 or d.pageSize<1 or d.pageSize>8) then
                return fail(path..".pageSize","TABLE_PAGE_SIZE","Expected an integer from 1 to 8.")
            end
            if d.filterColumn~=nil and (not schema.number(d.filterColumn) or d.filterColumn%1~=0
                or d.filterColumn<1 or d.filterColumn>#d.headers) then
                return fail(path..".filterColumn","TABLE_FILTER_COLUMN","Expected a 1-based header index.")
            end
            local seen={}
            for i,header in ipairs(d.headers) do
                if not schema.short(header) or #header>40 or seen[header:lower()] then
                    return fail(schema.index(path..".headers",i),"TABLE_HEADER","Expected a distinct header of 1–40 bytes.")
                end
                seen[header:lower()]=true
            end
            for i,row in ipairs(d.rows) do
                local rowPath=schema.index(path..".rows",i)
                if not schema.array(row,#d.headers,#d.headers) then return fail(rowPath,"TABLE_ROW_WIDTH","Cell count must match header count.") end
                for j,value in ipairs(row) do
                    local kind=type(value)
                    if not schema.number(value) and kind~="boolean" and not schema.colorCell(value)
                        and not (kind=="string" and #value<=120 and not value:find("%c")) then
                        return fail(schema.index(rowPath,j),"TABLE_CELL","Invalid table cell.","String ≤120 bytes, boolean, finite number, or {color:[r,g,b]}.")
                    end
                end
            end
            return true
        end
        local valid=validate()
        return valid,report and report.issue
    end
    local rank={number=1,boolean=2,string=3}
    local function cellText(value)
        local color=schema.colorCell(value)
        return color and schema.colorHex(color) or tostring(value)
    end
    local function compare(a,b)
        if type(a)=="table" then a=cellText(a) end
        if type(b)=="table" then b=cellText(b) end
        local ak,bk=type(a),type(b)
        if ak~=bk then return rank[ak]-rank[bk] end
        if a==b then return 0 end
        if ak=="boolean" then return a and 1 or -1 end
        if ak=="string" then
            local aa,bb=a:lower(),b:lower()
            if aa~=bb then return aa<bb and -1 or 1 end
        end
        return a<b and -1 or 1
    end
    schema.tableView=function(rows,query,column,filter,sortColumn,descending)
        local view={}
        query=query:lower(); filter=filter:lower()
        for i,row in ipairs(rows) do
            if filter=="" or cellText(row[column]):lower()==filter then
                local match=query==""
                if not match then
                    for _,value in ipairs(row) do
                        if cellText(value):lower():find(query,1,true) then match=true; break end
                    end
                end
                if match then view[#view+1]=i end
            end
        end
        if sortColumn then
            table.sort(view,function(a,b)
                local order=compare(rows[a][sortColumn],rows[b][sortColumn])
                if order==0 then return a<b end
                if descending then return order>0 end
                return order<0
            end)
        end
        return view
    end
    schema.tablePage=function(count,pageSize,page)
        local pages=math.max(1,math.ceil(count/pageSize))
        local current=math.clamp(page,1,pages)
        return current,pages,(current-1)*pageSize+1
    end
end

do
    local schema=loc.API.NativeSchema
    local art={maxShapes=48,maxParts=220,maxDepth=3,maxPoints=12}
    loc.API.NativeIllustration=art
    local function range(low,high)
        return function(value) return schema.number(value) and value>=low and value<=high end
    end
    local bounds=range(0,1000)
    local dimension=range(1,1000)
    local function asset(value) return type(value)=="string" and #value<=20 and value:match("^%d+$")~=nil end
    local function boolean(value) return type(value)=="boolean" end
    local function layer(value) return bounds(value) and value<=12 and value%1==0 end
    local shapeTypes={
        rectangle="box",["rounded-rectangle"]="box",circle="box",ellipse="box",
        triangle="points",polygon="points",line="points",polyline="points",path="points",
        text="box",icon="box",image="box",gradient="box",group="group",layer="group",
    }
    local attributes={
        x=bounds,y=bounds,width=dimension,height=dimension,rotation=range(-180,180),scale=range(0.25,2),
        opacity=range(0,1),fill=schema.rgb,stroke=schema.rgb,strokeWidth=range(1,24),layer=layer,
        radius=range(1,80),text=schema.short,textSize=range(8,80),assetId=asset,icon=schema.short,
        endColor=schema.rgb,closed=boolean,clip=boolean
    }
    local common={opacity=true,layer=true}
    local frameKeys={x=true,y=true,width=true,height=true,rotation=true,scale=true}
    local colored={rectangle=true,["rounded-rectangle"]=true,circle=true,ellipse=true,gradient=true}
    local fillable={triangle=true,polygon=true,path=true}
    local function point(value)
        return schema.array(value,2,2) and bounds(value[1]) and bounds(value[2])
    end
    function art.validate(descriptor,path,fail,defs)
        if not schema.checkFields(descriptor,{type=true,label=true,viewBox=true,shapes=true,when=true,style=true},path,fail) then return false end
        if not schema.short(descriptor.label) then return fail(path..".label","ART_LABEL","Add a short description of the illustration.") end
        if not schema.array(descriptor.viewBox,2,2) or not dimension(descriptor.viewBox[1]) or not dimension(descriptor.viewBox[2])
            or descriptor.viewBox[1]/descriptor.viewBox[2]<0.5 or descriptor.viewBox[1]/descriptor.viewBox[2]>4 then
            return fail(path..".viewBox","ART_VIEWBOX","Use [width,height] in 1–1000 with aspect ratio 0.5–4.")
        end
        local count,parts=0,0
        local function checkList(shapes,depth,at,rotated)
            if depth>art.maxDepth or not schema.array(shapes,1,art.maxShapes) then
                return fail(at,"ART_SHAPES","Expected a nonempty array of shapes with nesting depth ≤3.")
            end
            for i,shape in ipairs(shapes) do
                local at=schema.index(at,i)
                local kind=type(shape)=="table" and type(shape.type)=="string" and shape.type
                local family=kind and shapeTypes[kind]
                if not family then return fail(at..".type","ART_TYPE","Unsupported illustration primitive.") end
                count+=1
                parts+=1
                local keys=table.clone(common)
                keys.type=true
                if family~="points" then
                    for key in pairs(frameKeys) do keys[key]=true end
                    for _,key in ipairs({"x","y","width","height"}) do
                        if shape[key]==nil then return fail(at.."."..key,"ART_GEOMETRY","Rectangular shapes and groups require x, y, width and height.") end
                    end
                end
                if colored[kind] then keys.fill=true; keys.stroke=true; keys.strokeWidth=true end
                if kind=="ellipse" then parts+=32 end
                if kind=="rounded-rectangle" then keys.radius=true end
                if kind=="gradient" then keys.endColor=true end
                if kind=="text" then keys.text=true; keys.textSize=true; keys.fill=true end
                if kind=="icon" then keys.icon=true; keys.fill=true end
                if kind=="image" then keys.assetId=true; keys.fill=true end
                if family=="group" then keys.children=true; keys.clip=true end
                if family=="points" then
                    keys.points=true; keys.stroke=true; keys.strokeWidth=true
                    if fillable[kind] then keys.fill=true end
                    if kind=="path" then keys.closed=true end
                end
                art.bindingFields(keys,kind)
                if not schema.checkFields(shape,keys,at,fail) then return false end
                for key,value in pairs(shape) do
                    local check=attributes[key]
                    if check and not check(value) then return fail(at.."."..key,"ART_PROPERTY","Invalid illustration property.") end
                end
                if not art.validateBindings(shape,defs,at,fail) then return false end
                if (kind=="text" and not shape.text) or (kind=="icon" and not shape.icon)
                    or (kind=="image" and not shape.assetId) or (kind=="gradient" and (not shape.fill or not shape.endColor)) then
                    return fail(at,"ART_REQUIRED","Supply text, icon, assetId or both gradient colors for this primitive.")
                end
                if kind=="circle" and shape.width~=shape.height then return fail(at,"ART_CIRCLE","Use equal width and height for a circle.") end
                if family=="group" then
                    if shape.clip and (rotated or (shape.rotation or 0)~=0) then
                        return fail(at,"ART_CLIP_ROTATION","A clipping group and its parent groups must have zero rotation.")
                    end
                    if not checkList(shape.children,depth+1,at..".children",rotated or (shape.rotation or 0)~=0) then return false end
                elseif family=="points" then
                    local min=(kind=="triangle" or kind=="polygon") and 3 or 2
                    local max=kind=="line" and 2 or kind=="triangle" and 3 or art.maxPoints
                    if not schema.array(shape.points,min,max) then return fail(at..".points","ART_POINTS","Supply the required array of [x,y] points.") end
                    for _,value in ipairs(shape.points) do
                        if not point(value) then return fail(at..".points","ART_POINT","Each point is [x,y] in 0–1000.") end
                    end
                    if shape.fill and kind=="path" and (not shape.closed or #shape.points<3) then
                        return fail(at..".fill","ART_PATH_FILL","Fill needs a closed path with at least three points.")
                    end
                    parts+=#shape.points+(shape.fill and 12*math.floor(#shape.points/2) or 0)
                end
                if count>art.maxShapes or parts>art.maxParts then
                    return fail(at,"ART_BUDGET","Illustration exceeds its shape or geometry budget.")
                end
            end
            return true
        end
        return checkList(descriptor.shapes,1,path..".shapes",false),parts
    end
    local paletteNames={Blue=true,Green=true,Purple=true,Red=true,Amber=true,Muted=true}
    local boundKeys={x="number",y="number",width="number",height="number",rotation="number",opacity="number",fill="choice"}
    function art.bindingFields(keys,kind)
        if kind=="rectangle" or kind=="rounded-rectangle" then keys.bindings=true; keys.onActivate=true end
    end
    function art.validateBindings(shape,defs,path,fail)
        if shape.bindings~=nil then
            if not schema.checkFields(shape.bindings,boundKeys,path..".bindings",fail) then return false end
            for key,id in pairs(shape.bindings) do
                local def=schema.id(id) and defs[id]
                if not def or (def.kind~=boundKeys[key] and not (key=="fill" and def.kind=="color")) then
                    return fail(path..".bindings."..key,"ART_BIND","Bind to a declared numeric state, or use a palette choice or color state for fill.")
                end
                if key=="fill" and def.kind=="choice" then
                    for _,option in ipairs(def.options) do
                        if not paletteNames[option] then return fail(path..".bindings.fill","ART_PALETTE","Use only Blue, Green, Purple, Red, Amber or Muted.") end
                    end
                end
            end
        end
        local action=shape.onActivate
        if action~=nil then
            if not schema.checkFields(action,{op=true,bind=true},path..".onActivate",fail) then return false end
            local kind=action.op=="toggle" and "boolean" or (action.op=="increment" or action.op=="decrement") and "number"
            local def=schema.id(action.bind) and defs[action.bind]
            if not kind or not def or def.expr or def.kind~=kind then
                return fail(path..".onActivate","ART_ACTION","Use toggle on a writable boolean or increment/decrement on a writable number.")
            end
        end
        return true
    end

    -- Fixed-cost scan strips fill closed polygonal paths using an even/odd rule.
    function art.fillStrips(points,detail)
        local low,high=math.huge,-math.huge
        for _,point in ipairs(points) do low=math.min(low,point[2]); high=math.max(high,point[2]) end
        local bands=math.min(detail or 12,12)
        local step=(high-low)/bands
        local strips={}
        if step==0 then return strips end
        for band=0,bands-1 do
            local y=low+(band+0.5)*step
            local crossings={}
            for i,p in ipairs(points) do
                local q=points[i%#points+1]
                if (p[2]<=y and q[2]>y) or (q[2]<=y and p[2]>y) then
                    crossings[#crossings+1]=p[1]+(q[1]-p[1])*(y-p[2])/(q[2]-p[2])
                end
            end
            table.sort(crossings)
            for i=1,#crossings-1,2 do
                strips[#strips+1]={crossings[i],y-step/2,crossings[i+1]-crossings[i],step}
            end
        end
        return strips
    end
    function art.guide()
        local names={}
        for name in pairs(shapeTypes) do names[#names+1]=name end
        table.sort(names)
        return "\nIMAGE BY LAYOUT: Embed an illustration leaf in interactive-panel.layout (states:[] for static art). Fields: type, label (description), viewBox:[width,height], shapes:[...], optional when/style. Coordinates share viewBox units, x right/y down; use 0–1000 and stay in bounds. Shape types: "..table.concat(names,", ")..". Boxes/groups require x,y,width,height; optional rotation, scale, opacity, layer. Shape-specific fields: fill/stroke RGB and strokeWidth on solid boxes; rounded-rectangle radius; gradient fill and endColor; text text/textSize/fill; icon icon/fill; image digit-only assetId/fill. group/layer use children and optional clip at zero rotation. line needs two points, triangle exactly three, polygon 3–12, polyline/path 2–12; points are [x,y]. These support stroke/strokeWidth; fills on triangles, polygons and closed paths only, using coarse scan strips. Paths use straight segments, no SVG. Max depth 3, 48 shapes, 220 geometry units per illustration and 440 per response. Make one clear subject with margins, a limited palette and layered depth; simplify costly shapes. The client opens artwork lazily. No scripts or external image generation.\n"
    end
    function art.render(host,descriptor,font,color,connect,watch,read,colors,activate)
        local canvas=Instance.new("Frame")
        canvas.Name="NativeIllustration"
        canvas.BackgroundTransparency=1
        canvas.BorderSizePixel=0
        canvas.ClipsDescendants=true
        canvas.Size=UDim2.fromScale(1,0)
        canvas.Parent=host
        local policy=loc.API.RenderPolicy
        local detail=policy and policy.effective().detail or 16
        local strokes=not policy or policy.enabled("Strokes")
        local gradients=not policy or policy.enabled("Gradients")
        local drawing=Instance.new("Frame")
        drawing.BackgroundTransparency=1
        drawing.BorderSizePixel=0
        drawing.AnchorPoint=Vector2.new(0.5,0.5)
        drawing.Position=UDim2.fromScale(0.5,0.5)
        drawing.Parent=canvas
        local box=descriptor.viewBox
        local function tint(rgb) return rgb and Color3.fromRGB(table.unpack(rgb)) or color end
        local updates={}
        local drawOrder=canvas.ZIndex
        local function drawList(parent,shapes,alpha,inheritedScale)
            local ordered=table.clone(shapes)
            local order={}
            for i,shape in ipairs(ordered) do order[shape]=i end
            table.sort(ordered,function(a,b)
                local al,bl=a.layer or 0,b.layer or 0
                return al==bl and order[a]<order[b] or al<bl
            end)
            for _,shape in ipairs(ordered) do
                local kind=shape.type
                local family=shapeTypes[kind]
                local opacity=alpha*(shape.opacity or 1)
                local class=kind=="text" and "TextLabel" or (kind=="icon" or kind=="image") and "ImageLabel" or "Frame"
                local object=Instance.new(shape.onActivate and "TextButton" or class)
                if shape.onActivate then
                    object.Text=""; object.AutoButtonColor=false
                    connect(object.Activated,function() activate(shape.onActivate) end)
                end
                object.Name="Illustration_"..kind
                drawOrder+=1
                object.ZIndex=drawOrder
                object.BackgroundTransparency=1
                object.BorderSizePixel=0
                object.Parent=parent
                if family=="points" then
                    object.Size=UDim2.fromScale(1,1)
                    local geometry={}
                    local function piece(x,y,w,h,rotation,rgb,center)
                        local segment=Instance.new("Frame")
                        segment.Name="IllustrationSegment"
                        segment.ZIndex=object.ZIndex
                        segment.BorderSizePixel=0
                        segment.BackgroundColor3=tint(rgb)
                        segment.BackgroundTransparency=1-opacity
                        segment.AnchorPoint=center and Vector2.new(0.5,0.5) or Vector2.new(0,0)
                        segment.Rotation=rotation
                        segment.Parent=object
                        geometry[#geometry+1]={segment,x,y,w,h}
                    end
                    if shape.fill then
                        for _,strip in ipairs(art.fillStrips(shape.points,detail)) do
                            piece(strip[1],strip[2],strip[3],strip[4],0,shape.fill)
                        end
                    end
                    if not shape.fill or shape.stroke then
                        local closed=kind=="triangle" or kind=="polygon" or shape.closed==true
                        for i=1,#shape.points-(closed and 0 or 1) do
                            local p,q=shape.points[i],shape.points[i%#shape.points+1]
                            local dx,dy=q[1]-p[1],q[2]-p[2]
                            if dx~=0 or dy~=0 then
                                piece((p[1]+q[1])/2,(p[2]+q[2])/2,math.sqrt(dx*dx+dy*dy),shape.strokeWidth or 2,
                                    math.deg(math.atan2(dy,dx)),shape.stroke,true)
                            end
                        end
                    end
                    updates[#updates+1]=function(scale)
                        for _,part in ipairs(geometry) do
                            part[1].Position=UDim2.fromOffset(part[2]*scale*inheritedScale,part[3]*scale*inheritedScale)
                            part[1].Size=UDim2.fromOffset(part[4]*scale*inheritedScale,math.max(0.6,part[5]*scale*inheritedScale))
                        end
                    end
                else
                    object.Rotation=shape.rotation or 0
                    local corner,edge
                    local oval
                    if kind=="ellipse" then
                        oval={}
                        for i=1,detail do
                            local strip=Instance.new("Frame")
                            strip.BorderSizePixel=0; strip.ZIndex=object.ZIndex
                            strip.BackgroundColor3=tint(shape.fill); strip.BackgroundTransparency=1-opacity
                            strip.Parent=object
                            oval[i]={fill=strip}
                            if shape.stroke and strokes then
                                local outline=Instance.new("Frame")
                                outline.BorderSizePixel=0; outline.ZIndex=object.ZIndex+1
                                outline.AnchorPoint=Vector2.new(0.5,0.5)
                                outline.BackgroundColor3=tint(shape.stroke); outline.BackgroundTransparency=1-opacity
                                outline.Parent=object
                                oval[i].outline=outline
                            end
                        end
                        if shape.stroke and strokes then drawOrder+=1 end
                    elseif colored[kind] then
                        object.BackgroundTransparency=1-opacity
                        object.BackgroundColor3=kind=="gradient" and gradients and Color3.new(1,1,1) or tint(shape.fill)
                        if kind=="circle" or kind=="rounded-rectangle" then
                            corner=Instance.new("UICorner"); corner.Parent=object
                            corner.CornerRadius=UDim.new(1,0)
                        end
                        if shape.stroke and strokes then
                            edge=Instance.new("UIStroke")
                            edge.Color=tint(shape.stroke); edge.Transparency=1-opacity
                            edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                            edge.Parent=object
                        end
                        if kind=="gradient" and gradients then
                            local gradient=Instance.new("UIGradient")
                            gradient.Color=ColorSequence.new(tint(shape.fill),tint(shape.endColor))
                            gradient.Parent=object
                        end
                    elseif kind=="text" then
                        object.Text=shape.text; object.Font=font
                        object.TextWrapped=true; object.RichText=false
                        object.TextColor3=tint(shape.fill); object.TextTransparency=1-opacity
                    elseif kind=="icon" or kind=="image" then
                        object.Image=kind=="image" and "rbxassetid://"..shape.assetId or loc.ResolveArcsenIcon(shape.icon) or loc.ResolveArcsenIcon("info") or ""
                        object.ImageColor3=shape.fill and tint(shape.fill) or Color3.new(1,1,1)
                        object.ImageTransparency=1-opacity; object.ScaleType=Enum.ScaleType.Fit
                    else
                        object.ClipsDescendants=shape.clip==true
                        drawList(object,shape.children,opacity,inheritedScale*(shape.scale or 1))
                    end
                    updates[#updates+1]=function(scale)
                        scale*=inheritedScale
                        local size=shape.scale or 1
                        local x,y=shape.x,shape.y
                        local width,height=shape.width,shape.height
                        x,y,width,height=art.applyBindings(shape,read,colors,object,alpha,edge,x,y,width,height)
                        object.Position=UDim2.fromOffset(x*scale,y*scale)
                        object.Size=UDim2.fromOffset(width*scale*size,height*scale*size)
                        if oval then
                            local w,h=width*scale*size,height*scale*size
                            for i,band in ipairs(oval) do
                                local ratio=math.sqrt(1-(2*(i-0.5)/detail-1)^2)
                                band.fill.Position=UDim2.fromScale((1-ratio)/2,(i-1)/detail)
                                band.fill.Size=UDim2.new(ratio,0,1/detail,0.3)
                                if band.outline then
                                    local a,b=(i-1)*2*math.pi/detail,i*2*math.pi/detail
                                    local x1,y1=math.cos(a)*w/2,math.sin(a)*h/2
                                    local x2,y2=math.cos(b)*w/2,math.sin(b)*h/2
                                    band.outline.Position=UDim2.fromOffset(w/2+(x1+x2)/2,h/2+(y1+y2)/2)
                                    band.outline.Size=UDim2.fromOffset(math.sqrt((x2-x1)^2+(y2-y1)^2)+0.5,math.max(1,(shape.strokeWidth or 2)*scale))
                                    band.outline.Rotation=math.deg(math.atan2(y2-y1,x2-x1))
                                end
                            end
                        end
                        if corner and kind=="rounded-rectangle" then corner.CornerRadius=UDim.new(0,(shape.radius or 8)*scale) end
                        if edge then edge.Thickness=math.max(1,(shape.strokeWidth or 2)*scale) end
                        if kind=="text" then object.TextSize=math.clamp((shape.textSize or 20)*scale,8,42) end
                    end
                end
            end
        end
        drawList(drawing,descriptor.shapes,1,1)
        local function refresh()
            local units=loc.API.LayoutUnits
            local available=math.floor(units and units.width(canvas) or canvas.AbsoluteSize.X)
            if available<1 then return end
            local scale=math.min(available/box[1],360/box[2])
            local height=math.ceil(box[2]*scale)
            local size=UDim2.new(1,0,0,height)
            if canvas.Size~=size then canvas.Size=size end
            drawing.Size=UDim2.fromOffset(box[1]*scale,box[2]*scale)
            for _,update in ipairs(updates) do update(scale) end
        end
        connect(canvas:GetPropertyChangedSignal("AbsoluteSize"),refresh)
        watch(refresh)
        refresh()
        return canvas
    end
    function art.applyBindings(shape,read,colors,object,alpha,edge,x,y,width,height)
        local binding=shape.bindings
        if not binding then return x,y,width,height end
        local function bound(key,default,min)
            return math.clamp(read(binding[key]) or default,min,1000)
        end
        if binding.fill then
            local color=read(binding.fill)
            object.BackgroundColor3=type(color)=="table" and Color3.fromRGB(table.unpack(color)) or colors[color]
        end
        if binding.rotation then object.Rotation=math.clamp(read(binding.rotation) or shape.rotation or 0,-180,180) end
        if binding.opacity then
            local transparency=1-alpha*math.clamp(read(binding.opacity) or shape.opacity or 1,0,1)
            object.BackgroundTransparency=transparency
            if edge then edge.Transparency=transparency end
        end
        return bound("x",x,0),bound("y",y,0),bound("width",width,1),bound("height",height,1)
    end
    function schema.validateAnimations(tracks,defs,fail)
        if tracks==nil then return true end
        if not schema.array(tracks,1,3) then return fail("animations","ANIMATION_COUNT","Use 1–3 tracks.") end
        local writers={}
        for i,track in ipairs(tracks) do
            local path=schema.index("animations",i)
            if not schema.checkFields(track,{bind=true,playBind=true,from=true,to=true,duration=true,loop=true,easing=true},path,fail) then return false end
            local target=schema.id(track.bind) and defs[track.bind]
            local control=schema.id(track.playBind) and defs[track.playBind]
            if not target or target.kind~="number" or target.expr or writers[track.bind] or not control or control.kind~="boolean" then
                return fail(path,"ANIMATION_BIND","Each track needs its own writable number bind and a boolean playBind.")
            end
            local function inRange(value) return schema.number(value) and value>=target.min and value<=target.max end
            if not inRange(track.from) or not inRange(track.to) or not schema.number(track.duration) or track.duration<0.2 or track.duration>20
                or (track.loop~=nil and type(track.loop)~="boolean")
                or (track.easing~=nil and track.easing~="linear" and track.easing~="smooth") then
                return fail(path,"ANIMATION_RANGE","Use endpoints within the state range, duration 0.2–20 seconds, boolean loop and linear/smooth easing.")
            end
            writers[track.bind]=true
        end
        return true
    end
    function schema.animationValue(track,elapsed)
        local progress=math.clamp(elapsed/track.duration,0,1)
        if track.easing=="smooth" then progress=progress*progress*(3-2*progress) end
        return track.from+(track.to-track.from)*progress
    end
    function schema.animationGuide()
        return "\nLOCAL BEHAVIOR: Up to three panel animations: animations:[{bind,playBind,from,to,duration,loop?,easing?}]. bind is a unique writable number; playBind is a boolean toggled by a checkbox. Endpoints fit the numeric range, duration 0.2–20 seconds, easing linear/smooth. loop defaults false. reset-all rewinds. Rectangle and rounded-rectangle shapes may use bindings:{x?,y?,width?,height?,rotation?,opacity?,fill?} (each value an exact local state ID; fill uses the named palette) and onActivate:{op,bind} for toggle, increment or decrement. Group and standard leaf styles can use heightBind (local numeric ID, clamped to 0–480 pixels). Use declarative controls and animation for custom behavior.\n"
    end
end

-- Structured math expressions only. Domain intervals are conservative: where a
-- segment might cross a singularity, omit the segment instead of joining samples.
loc.API.NativeFunctions={}
do
    local calc=loc.API.NativeFunctions
    local schema=loc.API.NativeSchema
    local function divide(a,b) if b~=0 then return a/b end end
    local function power(a,b)
        if (a>0 or (b%1==0 and (a~=0 or b>0))) or (a==0 and b>0) then return a^b end
    end
    local ops={
        add={2,function(a,b) return a+b end},subtract={2,function(a,b) return a-b end},
        multiply={2,function(a,b) return a*b end},divide={2,divide},pow={2,power},
        sin={1,math.sin},cos={1,math.cos},tan={1,math.tan},exp={1,math.exp},
        ln={1,function(a) if a>0 then return math.log(a) end end},
        log10={1,function(a) if a>0 then return math.log10(a) end end},
        abs={1,math.abs},sqrt={1,function(a) if a>=0 then return math.sqrt(a) end end},
    }
    function calc.check(expr,defs,axes,budget,path,fail,depth)
        budget.left-=1
        if budget.left<0 or (depth or 1)>6 then
            return fail(path,"PLOT_EXPRESSION_BUDGET","Math expressions allow depth 6 and at most 48 nodes per plot.")
        end
        if schema.number(expr) then return true end
        if schema.fields(expr,{var=true}) and type(expr.var)=="string" and axes[expr.var] then return true end
        if schema.fields(expr,{ref=true}) and schema.id(expr.ref) and defs[expr.ref] and defs[expr.ref].kind=="number" then return true end
        local op=schema.fields(expr,{op=true,args=true}) and type(expr.op)=="string" and ops[expr.op]
        if not op or not schema.array(expr.args,op[1],op[1]) then return fail(path,"PLOT_EXPRESSION","Use a bounded numeric expression, variable, or numeric state reference.") end
        for i,arg in ipairs(expr.args) do
            if not calc.check(arg,defs,axes,budget,path..".args["..i.."]",fail,(depth or 1)+1) then return false end
        end
        return true
    end
    function calc.evaluate(expr,variables,values)
        if type(expr)=="number" then return expr end
        if expr.var then return variables[expr.var] end
        if expr.ref then return values[expr.ref] end
        local a=calc.evaluate(expr.args[1],variables,values)
        if a==nil then return nil end
        local b=expr.args[2] and calc.evaluate(expr.args[2],variables,values)
        if expr.args[2] and b==nil then return nil end
        if expr.op=="tan" and math.abs(math.cos(a))<1e-12 then return nil end
        local result=ops[expr.op][2](a,b)
        if schema.number(result) then return result end
    end
    local function extrema(a,b,c,d)
        return math.min(a,b,c,d),math.max(a,b,c,d)
    end
    local function periodInside(lo,hi,offset,period)
        return math.ceil((lo-offset)/period)<=math.floor((hi-offset)/period)
    end
    function calc.interval(expr,axes,values)
        if type(expr)=="number" then return expr,expr end
        if expr.var then return table.unpack(axes[expr.var]) end
        if expr.ref then return values[expr.ref],values[expr.ref] end
        local op=expr.op
        local a,b=calc.interval(expr.args[1],axes,values)
        if a==nil then return nil end
        local c,d
        if expr.args[2] then
            c,d=calc.interval(expr.args[2],axes,values)
            if c==nil then return nil end
        end
        local low,high
        if op=="add" then low,high=a+c,b+d
        elseif op=="subtract" then low,high=a-d,b-c
        elseif op=="multiply" then low,high=extrema(a*c,a*d,b*c,b*d)
        elseif op=="divide" then
            if c<=0 and d>=0 then return nil end
            low,high=extrema(a/c,a/d,b/c,b/d)
        elseif op=="pow" then
            if a<0 and (c~=d or c%1~=0) or (a<=0 and b>=0 and c<=0) then return nil end
            local p,q,r,t=power(a,c),power(a,d),power(b,c),power(b,d)
            if not (p and q and r and t) then return nil end
            low,high=extrema(p,q,r,t)
            if a<=0 and b>=0 then low=math.min(0,low); high=math.max(0,high) end
        elseif op=="sin" or op=="cos" then
            local shift=op=="sin" and math.pi/2 or 0
            local p,q=ops[op][2](a),ops[op][2](b)
            low=periodInside(a,b,shift+math.pi,2*math.pi) and -1 or math.min(p,q)
            high=periodInside(a,b,shift,2*math.pi) and 1 or math.max(p,q)
        elseif op=="tan" then
            if periodInside(a,b,math.pi/2,math.pi) then return nil end
            low,high=math.tan(a),math.tan(b)
        elseif op=="ln" or op=="log10" then
            if a<=0 then return nil end
            low,high=ops[op][2](a),ops[op][2](b)
        elseif op=="sqrt" then
            if a<0 then return nil end
            low,high=math.sqrt(a),math.sqrt(b)
        elseif op=="exp" then low,high=math.exp(a),math.exp(b)
        elseif op=="abs" then
            low=a<=0 and b>=0 and 0 or math.min(math.abs(a),math.abs(b))
            high=math.max(math.abs(a),math.abs(b))
        end
        if schema.number(low) and schema.number(high) then return low,high end
    end
    function calc.sample(expr,from,to,count,values)
        local points={}
        local previous
        for i=0,count do
            local x=from+(to-from)*i/count
            local y=calc.evaluate(expr,{x=x},values)
            if previous and not calc.interval(expr,{x={previous,x}},values) then points[#points+1]=false end
            points[#points+1]=y and {x,y} or false
            previous=x
        end
        return points
    end
end

-- A shared coordinate and primitive layer for data graphs and function plots.
loc.API.NativeGraph={}
do
    local graph=loc.API.NativeGraph
    local schema=loc.API.NativeSchema
    graph.limit=200
    local function between(value,min,max)
        return schema.number(value) and value>=min and value<=max
    end
    graph.scalar=function(value,values)
        if type(value)=="number" then return value end
        return values[value.ref]
    end
    graph.numeric=function(value,defs)
        if schema.number(value) then return true end
        return schema.fields(value,{ref=true}) and schema.id(value.ref) and defs[value.ref] and defs[value.ref].kind=="number"
    end
    function graph.energy(node,values)
        local energy=node.energy
        local er=graph.scalar(energy.reactant,values)
        local ep=graph.scalar(energy.product,values)
        local margin=graph.scalar(energy.barrierAboveHigher,values)
        local reduction=energy.catalystReduction and graph.scalar(energy.catalystReduction,values)
        if not (schema.number(er) and schema.number(ep) and schema.number(margin) and margin>=0) then return {} end
        local peak=math.max(er,ep)+margin
        if not schema.number(peak) then return {} end
        local delta=ep-er
        local x=function(f) return node.x.min+(node.x.max-node.x.min)*f end
        local function profile(height)
            return {{x(0),er},{x(0.2),er},{x(0.5),height},{x(0.8),ep},{x(1),ep}}
        end
        local series={
            {kind="line",smooth=true,label="Illustrative uncatalyzed pathway",points=profile(peak),color={250,175,102}},
            {kind="segments",dashed=true,label="Reactant, product and peak levels",
                points={{x(0),er},{x(1),er},{x(0),ep},{x(1),ep},{x(0.13),peak},{x(0.87),peak}},opacity=0.55},
            {kind="vectors",label="Ea1, Ea2 and ΔE",points={{x(0.13),er},{x(0.13),peak},{x(0.87),ep},{x(0.87),peak},
                {x(0.69),er},{x(0.69),ep}},color={111,208,250}},
        }
        if energy.catalystReduction~=nil then
            local points={}
            if schema.number(reduction) then points=profile(peak-math.clamp(reduction,0,margin)) end
            series[#series+1]={kind="line",smooth=true,label="Illustrative catalyzed pathway",points=points,color={110,226,170}}
        end
        return series,{reactant=er,product=ep,peak=peak,forward=peak-er,reverse=peak-ep,delta=delta,
            catalyst=schema.number(reduction) and peak-math.clamp(reduction,0,margin) or nil}
    end
    function graph.validate(node,defs,path,fail)
        if not schema.checkFields(node,{type=true,label=true,style=true,when=true,space=true,x=true,y=true,series=true,notes=true,
            height=true,equalUnits=true,energy=true},path,fail) then return false end
        local polar=node.space=="polar"
        if node.space~=nil and node.space~="cartesian" and not polar then
            return fail(path..".space","GRAPH_SPACE","Use cartesian or polar.")
        end
        for _,name in ipairs({"x","y"}) do
            local axis=node[name]
            if not schema.fields(axis,{min=true,max=true,label=true,unit=true,ticks=true,scale=true})
                or not between(axis.min,-1e6,1e6) or not between(axis.max,-1e6,1e6) or axis.max-axis.min<1e-6
                or (axis.label~=nil and not schema.short(axis.label))
                or (axis.unit~=nil and (not schema.short(axis.unit) or #axis.unit>20))
                or (axis.ticks~=nil and (not between(axis.ticks,2,8) or axis.ticks%1~=0))
                or (axis.scale~=nil and axis.scale~="linear" and (axis.scale~="log" or axis.min<=0 or polar)) then
                return fail(path.."."..name,"GRAPH_AXIS","Expected an increasing finite range and optional label, unit, ticks (2–8) and linear or positive log scale.")
            end
        end
        if polar and (node.x.min<0 or node.x.max>2*math.pi+1e-9 or node.y.min~=0) then
            return fail(path,"GRAPH_POLAR_RANGE","Polar charts use angles from 0 to 2π radians and a radial range from 0 to a positive maximum.")
        end
        if node.height~=nil and not between(node.height,100,360) then return fail(path..".height","GRAPH_HEIGHT","Expected 100–360 pixels.") end
        if node.equalUnits~=nil and type(node.equalUnits)~="boolean" then
            return fail(path..".equalUnits","GRAPH_ASPECT","Expected a boolean.")
        end
        if node.equalUnits and (node.x.scale=="log" or node.y.scale=="log") then
            return fail(path..".equalUnits","GRAPH_ASPECT","Equal units requires linear scale.")
        end
        if node.energy~=nil then
            local cfg=node.energy
            if node.series~=nil or polar or node.x.scale=="log" or node.y.scale=="log" or not schema.fields(cfg,
                {reactant=true,product=true,barrierAboveHigher=true,catalystReduction=true})
                or not graph.numeric(cfg.reactant,defs) or not graph.numeric(cfg.product,defs)
                or not graph.numeric(cfg.barrierAboveHigher,defs)
                or (cfg.catalystReduction~=nil and not graph.numeric(cfg.catalystReduction,defs))
                or (type(cfg.barrierAboveHigher)=="number" and cfg.barrierAboveHigher<0) then
                return fail(path..".energy","GRAPH_ENERGY","Use Cartesian linear axes and declare reactant, product, barrierAboveHigher and optional catalystReduction. Omit series.")
            end
        elseif not schema.array(node.series,1,8) then
            return fail(path..".series","GRAPH_SERIES","Expected 1–8 graphical series.")
        end
        local expressionBudget={left=48}
        local cost=polar and 48 or (node.x.ticks or 4)+(node.y.ticks or 4)+2
        if node.energy then cost+=55 end
        for i,series in ipairs(node.series or {}) do
            local field=schema.index(path..".series",i)
            if not schema.fields(series,{kind=true,label=true,color=true,colorBind=true,points=true,dashed=true,smooth=true,
                width=true,baseline=true,opacity=true,expr=true,domain=true,samples=true})
                or (series.kind~="line" and series.kind~="dots" and series.kind~="bars" and series.kind~="region" and series.kind~="vectors" and series.kind~="segments" and series.kind~="rects" and series.kind~="function")
                or not schema.short(series.label)
                or (series.color~=nil and not schema.rgb(series.color))
                or (series.opacity~=nil and not between(series.opacity,0.1,1))
                or (series.dashed~=nil and (type(series.dashed)~="boolean" or (series.kind~="line" and series.kind~="segments")))
                or (series.smooth~=nil and (type(series.smooth)~="boolean" or series.kind~="line"))
                or (series.width~=nil and (not between(series.width,1e-6,2e6) or series.kind~="bars"))
                or (series.baseline~=nil and (not graph.numeric(series.baseline,defs) or (series.kind~="bars" and series.kind~="region")))
                or ((series.kind=="bars" or series.kind=="region" or series.kind=="rects") and polar) then
                return fail(field,"GRAPH_PRIMITIVE","Invalid series. Use line, dots, bars, region, vectors, segments or rects with supported options.")
            end
            if series.colorBind~=nil and (type(series.colorBind)~="string" or not defs[series.colorBind]
                or defs[series.colorBind].kind~="color" or series.color~=nil) then
                return fail(field..".colorBind","GRAPH_COLOR","Expected a declared color state without a fixed color.")
            end
            if series.kind=="function" then
                if polar or series.points~=nil or not schema.array(series.domain,2,2)
                    or not between(series.domain[1],node.x.min,node.x.max) or not between(series.domain[2],node.x.min,node.x.max)
                    or series.domain[1]>=series.domain[2]
                    or (series.samples~=nil and (not between(series.samples,8,64) or series.samples%1~=0)) then
                    return fail(field,"PLOT_DOMAIN","Use Cartesian axes, an increasing domain inside the X axis, and 8–64 samples.")
                end
                if not loc.API.NativeFunctions.check(series.expr,defs,{x=true},expressionBudget,field..".expr",fail) then return false end
                cost+=series.samples or 40
            else
                if series.expr~=nil or series.domain~=nil or series.samples~=nil then
                    return fail(field,"GRAPH_PRIMITIVE","Function sampling fields belong on kind function.")
                end
                local pairs=series.kind=="vectors" or series.kind=="segments" or series.kind=="rects"
                if not schema.array(series.points,(series.kind=="dots" or series.kind=="bars") and 1 or 2,48)
                    or (pairs and #series.points%2~=0) then
                    return fail(field..".points","GRAPH_POINTS","Expected a bounded point array, with consecutive endpoint pairs for vectors, segments and rects.")
                end
                for j,point in ipairs(series.points) do
                    if not schema.array(point,2,2) or not graph.numeric(point[1],defs) or not graph.numeric(point[2],defs) then
                        return fail(schema.index(field..".points",j),"GRAPH_POINT","Expected [x,y] using finite numbers or numeric state references.")
                    end
                end
                local count=#series.points
                local segments=series.kind=="line" and count-1 or pairs and count/2 or count
                cost+=segments*(series.smooth and 3 or 1)*(series.dashed and 3 or 1)*(series.kind=="vectors" and 3 or 1)
            end
        end
        if node.notes~=nil and not schema.array(node.notes,1,8) then
            return fail(path..".notes","GRAPH_NOTES","Expected up to 8 annotations.")
        end
        for i,note in ipairs(node.notes or {}) do
            if not schema.fields(note,{at=true,text=true}) or not schema.short(note.text) or not schema.array(note.at,2,2)
                or not graph.numeric(note.at[1],defs) or not graph.numeric(note.at[2],defs) then
                return fail(schema.index(path..".notes",i),"GRAPH_NOTE","Expected {at:[x,y],text}.")
            end
        end
        cost+=#(node.notes or {})
        if cost>graph.limit then return fail(path,"GRAPH_BUDGET","Graph exceeds its graphical budget. Reduce series or samples.") end
        return true,cost
    end
    local function axisValue(axis,t)
        if axis.scale=="log" then return math.exp(math.log(axis.min)+(math.log(axis.max)-math.log(axis.min))*t) end
        return axis.min+(axis.max-axis.min)*t
    end
    local function normalize(axis,value)
        if not schema.number(value) then return nil end
        if axis.scale=="log" then
            if value<=0 then return nil end
            return (math.log(value)-math.log(axis.min))/(math.log(axis.max)-math.log(axis.min))
        end
        return (value-axis.min)/(axis.max-axis.min)
    end
    function graph.project(node,x,y)
        local u,v=normalize(node.x,x),normalize(node.y,y)
        if not u or not v then return nil end
        if node.space=="polar" then
            if u<0 or u>1 or v<0 or v>1 then return nil end
            return 0.5+0.5*v*math.cos(x),0.5-0.5*v*math.sin(x)
        end
        return u,1-v
    end
    function graph.clip(x,y,u,v)
        local dx,dy=u-x,v-y
        local first,last=0,1
        local function constrain(direction,offset)
            if direction==0 then return offset>=0 end
            local t=offset/direction
            if direction<0 then first=math.max(first,t) else last=math.min(last,t) end
            return first<=last
        end
        if constrain(-dx,x) and constrain(dx,1-x) and constrain(-dy,y) and constrain(dy,1-y) then
            return x+first*dx,y+first*dy,x+last*dx,y+last*dy
        end
    end
    local function inside(x,y)
        return x and x>=0 and x<=1 and y>=0 and y<=1
    end
    function graph.render(host,node,values,watch,connect,frame,label,colors,textSize,font,tint,options)
        local function caption(parent,text)
            local engine=loc.API.NativeMath
            if engine and engine.enabled(loc.API.ChatPreferences) and text:find("$",1,true) then
                local items,found=engine.prepare({{kind="text",text=text}},false)
                if found then
                    local row=frame(parent,1,0,nil)
                    if engine.renderFlow(row,items,tint,textSize,font,{scope=options.scope},false) then return end
                    row:Destroy()
                end
            end
            label(parent,text,textSize)
        end
        if node.label then caption(host,node.label) end
        local area=frame(host,1,0,nil)
        area.Name="NativeGraphArea"
        local plot=frame(area,0,0,Color3.fromRGB(36,41,52))
        plot.Name="NativeGraphPlot"
        plot.ClipsDescendants=true
        local marks={}
        local used=0
        local function take(tint,opacity)
            used+=1
            local mark=marks[used]
            if not mark then
                mark=frame(plot,0,0,tint)
                mark.Name="NativeGraphMark"
                mark.AnchorPoint=Vector2.new(0.5,0.5)
                marks[used]=mark
            end
            mark.Visible=true; mark.BackgroundColor3=tint
            mark.BackgroundTransparency=1-opacity
            return mark
        end
        local width,height
        local function segment(x,y,u,v,tint,opacity,dashed)
            x,y,u,v=graph.clip(x,y,u,v)
            if not x then return end
            local dx,dy=u-x,v-y
            local count=dashed and 3 or 1
            for step=0,count-1 do
                local a,b=step/count,dashed and (step+0.55)/count or 1
                local middle=(a+b)/2
                local px,py=dx*width,dy*height
                local mark=take(tint,opacity)
                mark.Size=UDim2.fromOffset(math.sqrt(px*px+py*py)*(b-a),2)
                mark.Position=UDim2.fromScale(x+dx*middle,y+dy*middle)
                mark.Rotation=math.deg(math.atan2(py,px))
            end
        end
        local grid=Color3.fromRGB(104,119,145)
        local axes={}
        local legends={}
        for _,name in ipairs({"x","y"}) do
            local axis=node[name]
            local ticks={}
            for i=0,(axis.ticks or 4) do ticks[#ticks+1]=string.format("%.4g",axisValue(axis,i/(axis.ticks or 4))) end
            axes[#axes+1]=(axis.label or name)..(axis.unit and " ("..axis.unit..")" or "").."  "..table.concat(ticks," · ")
        end
        local energyStatus
        if node.energy then
            energyStatus=label(host,"",textSize)
            for i=1,(node.energy.catalystReduction~=nil and 4 or 3) do legends[i]=label(host,"",textSize) end
        else
            for i,series in ipairs(node.series) do legends[i]=label(host,series.label,textSize) end
        end
        for _,text in ipairs(axes) do caption(host,text) end
        local annotation={}
        local energyLabels={}
        if node.energy then
            for i,text in ipairs({"Ea1","Ea2","ΔE"}) do
                local note=label(plot,text,textSize)
                note.AutomaticSize=Enum.AutomaticSize.None
                note.Size=UDim2.fromOffset(27,17)
                note.TextColor3=Color3.fromRGB(165,230,250)
                energyLabels[i]=note
            end
        end
        for i,note in ipairs(node.notes or {}) do
            local caption=label(plot,note.text,textSize)
            caption.AutomaticSize=Enum.AutomaticSize.None
            caption.Size=UDim2.fromOffset(102,26)
            caption.TextTruncate=Enum.TextTruncate.AtEnd
            annotation[i]=caption
        end
        local function redraw()
            local available=math.floor(area.AbsoluteSize.X)
            if available<1 then return end
            local requested=node.height or 166
            local polar=node.space=="polar"
            width,height=available,requested
            if polar then width=math.min(available,requested); height=width
            elseif node.equalUnits then
                local ratio=(node.x.max-node.x.min)/(node.y.max-node.y.min)
                width=math.max(1,math.min(available,requested*ratio)); height=math.max(1,math.min(requested,width/ratio))
            end
            local size=UDim2.new(1,0,0,height)
            if area.Size~=size then area.Size=size end
            plot.Size=UDim2.fromOffset(width,height)
            plot.Position=UDim2.fromScale(0.5,0)
            plot.AnchorPoint=Vector2.new(0.5,0)
            used=0
            if polar then
                for j=1,2 do
                    local r=j/4
                    for i=0,19 do
                        local a,b=i*math.pi/10,(i+1)*math.pi/10
                        segment(0.5+r*math.cos(a),0.5+r*math.sin(a),0.5+r*math.cos(b),0.5+r*math.sin(b),grid,0.45)
                    end
                end
                for i=0,7 do
                    local theta=i*math.pi/4
                    segment(0.5,0.5,0.5+0.5*math.cos(theta),0.5+0.5*math.sin(theta),grid,0.45)
                end
            else
                for i=0,(node.x.ticks or 4) do
                    local x=i/(node.x.ticks or 4)
                    segment(x,0,x,1,grid,0.45)
                end
                for i=0,(node.y.ticks or 4) do
                    local y=i/(node.y.ticks or 4)
                    segment(0,y,1,y,grid,0.45)
                end
            end
            local seriesList=node.series
            if node.energy then
                local summary
                seriesList,summary=graph.energy(node,values)
                energyStatus.Text=summary and string.format("Er %.5g   Ep %.5g   Peak %.5g\nEa1 %.5g   Ea2 %.5g   ΔE %+.5g",
                    summary.reactant,summary.product,summary.peak,summary.forward,summary.reverse,summary.delta) or "Energy values unavailable"
                if summary and summary.catalyst then
                    energyStatus.Text..=string.format("\nCatalyzed peak %.5g · same reactant and product energies",summary.catalyst)
                end
                for i,legend in ipairs(legends) do legend.Visible=seriesList[i]~=nil end
                for i,note in ipairs(energyLabels) do
                    local start=summary and (i==2 and summary.product or summary.reactant)
                    local ending=summary and (i==3 and summary.product or summary.peak)
                    local y=start and normalize(node.y,(start+ending)/2)
                    note.Visible=y~=nil and y>=0 and y<=1
                    if note.Visible then note.Position=UDim2.new(({0.13,0.87,0.69})[i],3,1-y,-9) end
                end
            end
            local policy=loc.API.RenderPolicy
            local quality=policy and policy.effective()
            for i,series in ipairs(seriesList) do
                legends[i].Text=series.label
                local rgb=series.color or (series.colorBind and values[series.colorBind])
                local tint=rgb and Color3.fromRGB(table.unpack(rgb)) or colors[(i-1)%#colors+1]
                local opacity=series.opacity or 1
                legends[i].TextColor3=tint
                local px,py
                local kind=series.kind
                local base=node.y.scale=="log" and node.y.min or 0
                if series.baseline~=nil then base=graph.scalar(series.baseline,values) end
                local baseline=normalize(node.y,base)
                local points=series.points
                if kind=="function" then
                    local resolution=math.min(series.samples or 40,quality and quality.curve or 64)
                    points=loc.API.NativeFunctions.sample(series.expr,series.domain[1],series.domain[2],resolution,values)
                    kind="line"
                end
                for j,point in ipairs(points) do
                    if not point then px,py=nil,nil; continue end
                    local sx,sy=graph.scalar(point[1],values),graph.scalar(point[2],values)
                    local x,y=graph.project(node,sx,sy)
                    if x then
                        if kind=="dots" and inside(x,y) then
                            local mark=take(tint,opacity)
                            mark.Size=UDim2.fromOffset(6,6); mark.Position=UDim2.fromScale(x,y); mark.Rotation=0
                        elseif kind=="rects" and px and j%2==0 then
                            local left,right=math.clamp(math.min(x,px),0,1),math.clamp(math.max(x,px),0,1)
                            local top,bottom=math.clamp(math.min(y,py),0,1),math.clamp(math.max(y,py),0,1)
                            if left<right and top<bottom then
                                local mark=take(tint,opacity)
                                mark.Size=UDim2.fromScale(right-left,bottom-top)
                                mark.Position=UDim2.fromScale((left+right)/2,(top+bottom)/2); mark.Rotation=0
                            end
                        elseif (kind=="bars" or (kind=="region" and px)) and baseline then
                            local half=(series.width or (node.x.max-node.x.min)/#series.points*0.82)/2
                            local left,right
                            if kind=="region" then left,right=math.min(px,x),math.max(px,x)
                            else
                                left,right=normalize(node.x,sx-half),normalize(node.x,sx+half)
                                left=left or 0
                            end
                            local bottom,top=math.max(y,1-baseline),math.min(y,1-baseline)
                            if right and left<1 and right>0 and top<1 and bottom>0 then
                                left,right=math.clamp(left,0,1),math.clamp(right,0,1)
                                top,bottom=math.clamp(top,0,1),math.clamp(bottom,0,1)
                                local mark=take(tint,kind=="region" and math.min(opacity,0.5) or opacity)
                                mark.Size=UDim2.fromScale(right-left,bottom-top)
                                mark.Position=UDim2.fromScale((left+right)/2,(top+bottom)/2); mark.Rotation=0
                            end
                        elseif px and (kind=="line" or ((kind=="vectors" or kind=="segments") and j%2==0)) then
                            if series.smooth and (not quality or quality.smooth) then
                                local fromX,fromY=px,py
                                for step=1,3 do
                                    local t=step/3
                                    local nextX=px+(x-px)*t
                                    local nextY=py+(y-py)*t*t*(3-2*t)
                                    segment(fromX,fromY,nextX,nextY,tint,opacity,series.dashed)
                                    fromX,fromY=nextX,nextY
                                end
                            else segment(px,py,x,y,tint,opacity,series.dashed) end
                            if kind=="vectors" and inside(x,y) then
                                local dx,dy=(x-px)*width,(y-py)*height
                                local length=math.sqrt(dx*dx+dy*dy)
                                if length>=2 then
                                    dx,dy=dx/length,dy/length
                                    for _,sign in ipairs({-1,1}) do
                                        segment(x,y,x+(-dx*8-dy*4*sign)/width,y+(-dy*8+dx*4*sign)/height,tint,opacity)
                                    end
                                end
                            end
                        end
                    end
                    px,py=x,y
                end
            end
            for i,note in ipairs(node.notes or {}) do
                local x,y=graph.project(node,graph.scalar(note.at[1],values),graph.scalar(note.at[2],values))
                annotation[i].Visible=inside(x,y)==true
                if annotation[i].Visible then annotation[i].Position=UDim2.fromScale(math.max(0,math.min(x,1-102/width)),math.min(y,0.84)) end
            end
            for i=used+1,#marks do marks[i].Visible=false end
        end
        connect(area:GetPropertyChangedSignal("AbsoluteSize"),redraw)
        watch(redraw)
        return plot
    end
end

loc.API.ValidateNativeInteractivePanel = function(d)
    local schema=loc.API.NativeSchema
    local limits,array,short,idx=schema.limits,schema.array,schema.short,schema.index
    local report=schema.report()
    local fail=report.fail
    local function fields(value,allowed,path)
        return schema.checkFields(value,allowed,path,fail)
    end
    local function validate()
        if type(d)=="table" and (d.LocalScriptLua~=nil or d.scripts~=nil or d.callbacks~=nil) then
            return fail("$","NATIVE_EXEC_DISABLED","Native Layout With Script is disabled. Use local state, bindings and declarative actions.")
        end
        if not fields(d,{type=true,title=true,states=true,rows=true,derived=true,layout=true,animations=true},"$") then return nil end
        if d.type~="interactive-panel" then return fail("$.type","COMPONENT_TYPE","Expected interactive-panel.") end
        if d.title~=nil and not short(d.title) then return fail("title","PANEL_TITLE","Expected short display text.") end
        if (d.rows==nil)==(d.layout==nil) then return fail("$","PANEL_STRUCTURE","Supply exactly one of rows or layout.") end
        if not array(d.states,d.layout and 0 or 1,limits.states) then
            return fail("states","STATE_COUNT","Invalid local state array.","Rows require 1–6 states. Layout allows 0–6.")
        end
        local defs={}
        local function stateId(def,path)
            if not schema.id(def.id) then return fail(path..".id","STATE_ID","Expected an ID starting with an ASCII letter, up to 24 bytes.") end
            if defs[def.id] then return fail(path..".id","DUPLICATE_STATE","State and derived IDs must be unique within this panel.") end
            return true
        end
        for i,def in ipairs(d.states) do
            local path=idx("states",i)
            if type(def)~="table" then return fail(path,"OBJECT_REQUIRED","Expected a state object.") end
            if not stateId(def,path) then return nil end
            local allowed={id=true,kind=true,value=true}
            if def.kind=="number" then
                allowed.min=true; allowed.max=true; allowed.step=true
                if not fields(def,allowed,path) then return nil end
                local issue=loc.API.NativeSchema.numericRangeIssue(def,path)
                if issue then return fail(issue.path,issue.code,issue.reason,issue.expected) end
            elseif def.kind=="color" then
                if not fields(def,allowed,path) then return nil end
                if not schema.rgb(def.value) then return fail(path..".value","COLOR_RGB","Expected [r,g,b] integers from 0 to 255.") end
            elseif def.kind=="boolean" then
                if not fields(def,allowed,path) then return nil end
                if type(def.value)~="boolean" then return fail(path..".value","BOOLEAN_VALUE","Expected a JSON boolean.") end
            elseif def.kind=="choice" then
                allowed.options=true
                if not fields(def,allowed,path) then return nil end
                if not array(def.options,2,6) then return fail(path..".options","CHOICE_OPTIONS","Expected 2–6 unique text choices.") end
                local seen={}
                for j,v in ipairs(def.options) do
                    if not short(v) or seen[v] then return fail(idx(path..".options",j),"CHOICE_OPTION","Expected a unique short text choice.") end
                    seen[v]=true
                end
                if not short(def.value) or not seen[def.value] then return fail(path..".value","CHOICE_VALUE","Expected one of the declared choices.") end
            else
                return fail(path..".kind","STATE_KIND","Unsupported state kind.","number, boolean, choice. Put read-only calculations in derived.")
            end
            defs[def.id]=def
        end
        if d.derived~=nil and not array(d.derived,1,limits.derived) then
            return fail("derived","DERIVED_COUNT","At most 6 derived entries per panel. Omit derived if unused.","Split larger dashboards into independent panels.")
        end
        for i,def in ipairs(d.derived or {}) do
            local path=idx("derived",i)
            if not fields(def,{id=true,expr=true,min=true,max=true},path) or not stateId(def,path) then return nil end
            if def.expr==nil then return fail(path..".expr","FORMULA_REQUIRED","Expected a derived expression.") end
            if def.min~=nil or def.max~=nil then
                if not schema.number(def.min) then return fail(path..".min","DERIVED_RANGE","Expected finite min together with max.") end
                if not schema.number(def.max) or def.min>=def.max then return fail(path..".max","DERIVED_RANGE","Expected finite max greater than min.") end
            end
            defs[def.id]={kind="number",expr=def.expr,min=def.min,max=def.max,path=path}
        end
        local order=schema.derivedOrder(defs,d.derived or {},fail)
        if not order or not schema.validateAnimations(d.animations,defs,fail) then return nil end
        local total,charts,pies,tables,containers,illustrations,geometry=0,0,0,0,0,0,0
        local conditionBudget={left=limits.conditionNodes}
        local initial=schema.initial(defs,order)
        local function validateLeaf(c,rowSize,path)
            total+=1
            if total>limits.leaves then return fail(path,"PANEL_LEAF_LIMIT","A panel may have at most 24 controls and display leaves.") end
            if type(c)~="table" then return fail(path,"OBJECT_REQUIRED","Expected a component object.") end
            if c.label~=nil and not short(c.label) then return fail(path..".label","COMPONENT_LABEL","Expected a label of 1–120 bytes.") end
            local allowed={type=true,bind=true,label=true,align=true,style=true}
            if not schema.validateLayoutStyle(c.style,c.type,path..".style",fail,defs) then return false end
            if c.align~=nil and c.align~="left" and c.align~="center" and c.align~="right" then
                return fail(path..".align","TEXT_ALIGNMENT","Unsupported text alignment.","left, center, right.")
            end
            local def=type(c.bind)=="string" and defs[c.bind] or nil
            local kind=c.type
            local function bind(needed,writable)
                if not def or (needed and def.kind~=needed) then
                    return fail(path..".bind","CONTROL_BIND","Expected a declared local state.","Use the exact case-sensitive ID from states or derived, not a formula or label."..(needed and (" State kind: "..needed..".") or ""))
                end
                if writable and def.expr then return fail(path..".bind","READ_ONLY_BIND","Derived state cannot be changed by a control.") end
                return true
            end
            if kind=="graph" then
                local valid,cost=loc.API.NativeGraph.validate(c,defs,path,fail)
                if not valid then return false end
                geometry+=cost
                if geometry>440 then return fail(path,"GRAPH_BUDGET","Graph and illustration geometry must fit 440 units per panel.") end
                if c.when~=nil then return schema.validateCondition(c.when,defs,conditionBudget,1,path..".when",fail) end
                return true
            elseif kind=="color-swatch" or kind=="gradient-swatch" or kind=="color-picker" then
                return schema.validateColorLeaf(c,defs,path,fail) and schema.validatePresentation(c,{},defs,conditionBudget,path,fail)
            elseif kind=="illustration" then
                illustrations+=1
                if illustrations>2 then return fail(path,"ART_PANEL_BUDGET","At most two illustrations per panel.") end
                local valid,cost=loc.API.NativeIllustration.validate(c,path,fail,defs)
                if not valid then return false end
                geometry+=cost
                return schema.validatePresentation(c,{},defs,conditionBudget,path,fail)
            elseif kind=="interactive-table" then
                tables+=1
                if tables>limits.tables then return fail(path,"PANEL_TABLE_LIMIT","A panel may have at most 2 interactive tables.") end
                return schema.validateTable(c,true,path,fail) and schema.validatePresentation(c,{},defs,conditionBudget,path,fail)
            elseif kind=="button" then
                allowed.op=true
                if c.op=="reset-all" then
                    if c.bind~=nil then return fail(path..".bind","RESET_ALL_BIND","Omit bind on reset-all.") end
                elseif c.op=="reset" then
                    if not bind(nil,true) then return false end
                elseif c.op=="increment" or c.op=="decrement" then
                    if not bind("number",true) then return false end
                else return fail(path..".op","BUTTON_OPERATION","Unsupported button action.","increment, decrement, reset, reset-all.") end
            elseif kind=="value" or kind=="stat" then
                if not bind() then return false end
            elseif kind=="text" then
                allowed.bind=nil
                if not c.label and c.textWhen==nil then return fail(path..".label","TEXT_CONTENT","Supply either label or textWhen.") end
            elseif kind=="divider" or kind=="space" or kind=="spacer" then
                allowed={type=true,style=true}
                if c.bind~=nil or c.label~=nil or c.align~=nil or c.textWhen~=nil or c.colorWhen~=nil then
                    return fail(path,"UNSUPPORTED_FIELD","Spacing and dividers only support visibility and space height.")
                end
                if kind=="space" or kind=="spacer" then
                    allowed.height=true
                    if not schema.number(c.height) or c.height%1~=0 or c.height<1 or c.height>24 then
                        return fail(path..".height","SPACE_HEIGHT","Expected an integer from 1 to 24.")
                    end
                end
            elseif kind=="icon" then
                allowed.name=true; allowed.bind=nil
                if type(c.name)~="string" or #c.name>40 or not c.name:match("^[a-z][a-z0-9%-]*$") then
                    return fail(path..".name","ICON_NAME","Expected a lowercase icon name of up to 40 bytes.")
                end
            elseif kind=="meter" or kind=="slider" then
                if not bind("number",kind=="slider") then return false end
                if not def.min then return fail(path..".bind","METER_RANGE","Meter bindings require a declared min and max.") end
                if kind=="meter" then
                    allowed.colorBind=true; allowed.enabledBind=true
                    if c.colorBind~=nil then
                        local choice=type(c.colorBind)=="string" and defs[c.colorBind] or nil
                        if not choice or choice.kind~="choice" then return fail(path..".colorBind","METER_COLOR","Expected a local choice state.") end
                        for _,v in ipairs(choice.options) do
                            if v~="Blue" and v~="Green" and v~="Purple" then
                                return fail(path..".colorBind","METER_COLOR","Unsupported meter color choice.","Blue, Green, Purple.")
                            end
                        end
                    end
                    if c.enabledBind~=nil then
                        local enabled=type(c.enabledBind)=="string" and defs[c.enabledBind] or nil
                        if not enabled or enabled.kind~="boolean" then return fail(path..".enabledBind","METER_ENABLED","Expected a local boolean state.") end
                    end
                end
            elseif kind=="chart" then
                allowed.bind=nil; allowed.align=nil
                charts+=1
                if c.chartType=="pie" then pies+=1 end
                if rowSize and rowSize~=1 then return fail(path,"CHART_ROW","A reactive chart must be the only component in its rows entry.") end
                if charts>limits.charts or pies>limits.pies then
                    return fail(path,"PANEL_CHART_LIMIT","A panel may contain at most 4 reactive charts and 1 reactive pie.")
                end
                if not schema.validateChart(c,allowed,defs,initial,path,fail) then return false end
            elseif kind=="checkbox" or kind=="select" then
                if not bind(kind=="checkbox" and "boolean" or "choice",true) then return false end
            else
                return fail(path..".type","PANEL_COMPONENT","Unsupported panel leaf.","value, stat, text, icon, divider, space, meter, slider, checkbox, select, button, chart, interactive-table.")
            end
            return schema.validatePresentation(c,allowed,defs,conditionBudget,path,fail) and fields(c,allowed,path)
        end
        local function validateNode(node,depth,path)
            if not schema.isLayout(node) then return validateLeaf(node,nil,path) end
            containers+=1
            if containers>limits.containers or depth>limits.layoutDepth then
                return fail(path,"LAYOUT_BUDGET","Layout exceeds its nesting or container limit.","Depth ≤4 and up to 16 layout groups per panel.")
            end
            local kind=node.type
            local allowed={type=true,gap=true,style=true,when=true}
            if not schema.validateLayoutStyle(node.style,kind,path..".style",fail,defs) then return false end
            if kind=="overlay" and not node.style then return fail(path,"OVERLAY_HEIGHT","Supply overlay style.height or style.aspectRatio.") end
            if node.when~=nil and not schema.validateCondition(node.when,defs,conditionBudget,1,path..".when",fail) then return false end
            if node.gap~=nil and (not schema.number(node.gap) or node.gap%1~=0 or node.gap<0 or node.gap>16) then
                return fail(path..".gap","LAYOUT_GAP","Expected an integer from 0 to 16.")
            end
            if kind=="tabs" then
                allowed.tabs=true
                if not fields(node,allowed,path) then return false end
                if not array(node.tabs,2,4) then return fail(path..".tabs","LAYOUT_TABS","Expected 2–4 {label, content} tab entries.") end
                local names={}
                for i,tab in ipairs(node.tabs) do
                    local entry=idx(path..".tabs",i)
                    if not fields(tab,{label=true,content=true},entry) then return false end
                    if not short(tab.label) or #tab.label>40 or names[tab.label] then return fail(entry..".label","TAB_LABEL","Expected a distinct tab caption of 1–40 bytes.") end
                    if not validateNode(tab.content,depth+1,entry..".content") then return false end
                    names[tab.label]=true
                end
                return true
            end
            allowed.children=true
            if kind=="grid" then
                allowed.columns=true
                if node.columns~=2 and node.columns~=3 then return fail(path..".columns","GRID_COLUMNS","Expected 2 or 3 columns.") end
            elseif kind=="collapse" or kind=="card" then
                allowed.label=true
                if (kind=="collapse" or node.label~=nil) and not short(node.label) then return fail(path..".label","LAYOUT_LABEL","Expected a short section label.") end
                if kind=="collapse" then
                    allowed.open=true
                    if node.open~=nil and type(node.open)~="boolean" then return fail(path..".open","COLLAPSE_OPEN","Expected a JSON boolean.") end
                end
            end
            if not fields(node,allowed,path) then return false end
            if not array(node.children,1,limits.children) then return fail(path..".children","LAYOUT_CHILDREN","Expected 1–8 child nodes.") end
            for i,child in ipairs(node.children) do
                if not validateNode(child,depth+1,idx(path..".children",i)) then return false end
            end
            return true
        end
        if d.layout~=nil then
            if not schema.isLayout(d.layout) then
                return fail("layout.type","LAYOUT_TYPE","The root must be a layout group.","stack, column, row, columns, grid, card, tabs, collapse, group, overlay, responsive.")
            end
            if not validateNode(d.layout,1,"layout") then return nil end
        else
            if not array(d.rows,1,limits.rows) then return fail("rows","PANEL_ROWS","Expected 1–12 row arrays.") end
            for i,row in ipairs(d.rows) do
                local path=idx("rows",i)
                if not array(row,1,limits.rowWidth) then return fail(path,"ROW_WIDTH","Expected an array of 1–3 controls.") end
                for j,c in ipairs(row) do if not validateLeaf(c,#row,idx(path,j)) then return nil end end
            end
        end
        if geometry>440 then return fail("$","GRAPH_BUDGET","Graph and illustration geometry must fit 440 units per panel.") end
        return defs,order,geometry
    end
    local defs,order,geometry=validate()
    return defs or nil,order,report.issue,geometry
end

loc.API.NativeComponentIssue = function(d)
    local issue
    if not loc.API.NativeKnownType(d.type) then
        return {path="type",code="COMPONENT_TYPE",reason="Unsupported Native component type."}
    end
    if d.type=="code-block" then
        return loc.API.ContentPreview.validate(d)
    elseif d.type=="interactive-panel" then
        local defs,order,failure,geometry=loc.API.ValidateNativeInteractivePanel(d)
        if defs then return nil,{defs=defs,order=order,geometry=geometry} end
        issue=failure
    elseif d.type=="interactive-table" then
        local _,failure=loc.API.NativeSchema.validateTable(d,false)
        issue=failure
    elseif d.type=="numeric-demo" and not loc.API.ValidateNativeNumericDemo(d) then
        issue=loc.API.NativeSchema.numericRangeIssue(d,"$") or {
            path="$",code="NUMERIC_DEMO_FIELDS",reason="Invalid numeric-demo label, title, dynamicColor or unsupported field."
        }
    end
    return issue
end

loc.API.NativeResponsePlain = function(parts)
    local out={}
    local scalar=loc.API.NativeScalar
    local function row(items)
        local cells={}
        if type(items)=="table" then
            for i=1,math.min(#items,32) do cells[#cells+1]=scalar(items[i]) end
        end
        return table.concat(cells," | ")
    end
    for _,part in ipairs(parts) do
        if part.kind=="text" then out[#out+1]=part.text
        elseif part.kind=="icon" then out[#out+1]="["..part.name.."]"
        else
            local d=part.data
            local lines={}
            if scalar(d.title)~="" then lines[#lines+1]=scalar(d.title) end
            if d.type=="code-block" then lines[#lines+1]=d.content
            elseif d.type=="table" then
                lines[#lines+1]=row(d.headers)
                if type(d.rows)=="table" then for i=1,math.min(#d.rows,20) do lines[#lines+1]=row(d.rows[i]) end end
            elseif d.type=="interactive-table" then
                if part.validated or loc.API.NativeSchema.validateTable(d,false) then
                    lines[#lines+1]=row(d.headers)
                    for i=1,math.min(#d.rows,20) do lines[#lines+1]=row(d.rows[i]) end
                    lines[#lines+1]="[Interactive table · "..#d.rows.." rows]"
                else lines[#lines+1]=loc.API.NativeDiagnosticText("Schema Validation",part.index,d.type,loc.API.NativeComponentIssue(d)) end
            elseif d.type=="chart" then
                local data=d.points or d.ohlc or d.values
                if type(data)=="table" then
                    for i=1,math.min(#data,32) do
                        local label=type(d.labels)=="table" and scalar(d.labels[i]) or tostring(i)
                        lines[#lines+1]=label..": "..(type(data[i])=="table" and row(data[i]) or scalar(data[i]))
                    end
                end
            elseif d.type=="interactive-panel" then
                local defs,order,issue
                if part.panel then defs,order=part.panel.defs,part.panel.order
                else defs,order,issue=loc.API.ValidateNativeInteractivePanel(d) end
                if defs then
                    local schema=loc.API.NativeSchema
                    local values=schema.initial(defs,order)
                    lines[#lines+1]="Simulated data (initial values)"
                    for _,def in ipairs(d.states) do
                        lines[#lines+1]=def.id..": "..(def.kind=="color" and schema.colorHex(def.value) or scalar(def.value))
                    end
                    for _,def in ipairs(d.derived or {}) do
                        lines[#lines+1]=def.id..": "..schema.display(values[def.id])
                    end
                    schema.walkLeaves(d,function(c)
                        if not schema.condition(c.when,values) then return end
                        if c.type=="chart" then
                            lines[#lines+1]=(c.label or "Chart").." ("..c.chartType..", initial values)"
                            for _,item in ipairs(schema.chartItems(c)) do
                                local sample=schema.chartSample(c.chartType,item,values)
                                lines[#lines+1]=item.label..": "..schema.chartDisplay(c.chartType,sample)
                            end
                        elseif c.type=="graph" then
                            lines[#lines+1]=c.label or "Graph"
                            if c.energy then
                                local _,summary=loc.API.NativeGraph.energy(c,values)
                                if summary then lines[#lines+1]=string.format("Er %.5g; Ep %.5g; peak %.5g; Ea1 %.5g; Ea2 %.5g; ΔE %+.5g",
                                    summary.reactant,summary.product,summary.peak,summary.forward,summary.reverse,summary.delta) end
                            end
                            for _,series in ipairs(c.series or {}) do
                                lines[#lines+1]=series.label
                                if series.kind=="function" then
                                    lines[#lines+1]="Domain: "..schema.display(series.domain[1]).." to "..schema.display(series.domain[2])
                                end
                                for _,point in ipairs(series.points or {}) do
                                    lines[#lines+1]=schema.display(loc.API.NativeGraph.scalar(point[1],values))
                                        ..", "..schema.display(loc.API.NativeGraph.scalar(point[2],values))
                                end
                            end
                        elseif c.type=="interactive-table" then
                            if c.label then lines[#lines+1]=c.label end
                            lines[#lines+1]=row(c.headers)
                            for i=1,math.min(#c.rows,20) do lines[#lines+1]=row(c.rows[i]) end
                            lines[#lines+1]="[Interactive table · "..#c.rows.." rows]"
                        elseif c.type=="text" or c.type=="icon" then
                            local caption=schema.branch(c.textWhen,values,c.label or "")
                            lines[#lines+1]=(c.type=="icon" and ("["..c.name.."] ") or "")..caption
                        end
                    end)
                    lines[#lines+1]="[Interactive controls require New AI Response]"
                else lines[#lines+1]=loc.API.NativeDiagnosticText("Schema Validation",part.index,d.type,issue) end
            elseif d.type=="numeric-demo" then
                if part.validated or loc.API.ValidateNativeNumericDemo(d) then
                    lines[#lines+1]=scalar(d.label)..": "..scalar(d.value).." (initial simulated value; range "..scalar(d.min).." to "..scalar(d.max)..", step "..scalar(d.step)..")"
                    lines[#lines+1]="[Interactive controls require New AI Response]"
                else lines[#lines+1]=loc.API.NativeDiagnosticText("Schema Validation",part.index,d.type,loc.API.NativeComponentIssue(d)) end
            elseif d.type=="divider" then lines[#lines+1]="────────"
            elseif d.type=="image" then lines[#lines+1]="[Image: "..scalar(d.assetId).."] "..scalar(d.caption)
            elseif d.type=="heading" then lines[#lines+1]=scalar(d.text)
            elseif d.type=="progress" or d.type=="stat" then lines[#lines+1]=scalar(d.label)..": "..scalar(d.value)..(d.type=="progress" and "%" or "")
            else lines[#lines+1]="[Unsupported native component]" end
            if #lines==0 then lines[1]="[Native component unavailable]" end
            out[#out+1]="\n"..table.concat(lines,"\n").."\n"
        end
    end
    return table.concat(out)
end

loc.API.RenderNativeResponse = function(parent,parts,color,textSize,font,mathOptions)
    mathOptions=mathOptions or {}
    font=font or Enum.Font.SourceSans
    local started=os.clock()
    local policy=loc.API.RenderPolicy
    local detailSize=math.max(11,textSize-1)
    local axisSize=math.max(11,textSize-1)
    local root=Instance.new("Frame")
    root.Name="NativeResponse"; root.Size=UDim2.new(1,0,0,0)
    root.AutomaticSize=Enum.AutomaticSize.Y; root.BackgroundTransparency=1
    root.LayoutOrder=1; root.Parent=parent
    ListLayout(root,0,12,"HLeft","VTop","SLayout","FillV")
    local order=0
    local scalar=loc.API.NativeScalar
    local palette={Color3.fromRGB(110,170,255),Color3.fromRGB(100,215,165),Color3.fromRGB(250,190,100),Color3.fromRGB(190,145,250),Color3.fromRGB(245,120,145),Color3.fromRGB(95,205,225)}
    local serial=0
    local function frame(p,w,h,col)
        serial+=1
        local o=Instance.new("Frame"); o.LayoutOrder=serial; o.Size=UDim2.new(w,0,0,h)
        o.BackgroundTransparency=col and 0 or 1; o.BorderSizePixel=0
        if col then o.BackgroundColor3=col end
        o.Parent=p; return o
    end
    local function label(p,t,size,w)
        serial+=1
        local o=Instance.new("TextLabel"); o.LayoutOrder=serial; o.BackgroundTransparency=1
        o.Size=UDim2.new(w or 1,0,0,0); o.AutomaticSize=Enum.AutomaticSize.Y
        o.Font=font
        o.TextWrapped=true; o.TextSize=size or textSize; o.TextColor3=color
        o.TextXAlignment=Enum.TextXAlignment.Left; o.TextYAlignment=Enum.TextYAlignment.Top
        o.RichText=false; o.Text=t; o.Parent=p; return o
    end
    local function displayCell(cell,value,caption)
        local rgb=loc.API.NativeSchema.colorCell(value)
        cell.Text=caption..scalar(value)
        cell.BackgroundTransparency=rgb and 0 or 1
        if rgb then
            cell.BackgroundColor3=Color3.fromRGB(table.unpack(rgb))
            local brightness=(rgb[1]*299+rgb[2]*587+rgb[3]*114)/1000
            cell.TextColor3=brightness>154 and Color3.new(0,0,0) or Color3.new(1,1,1)
        else cell.TextColor3=color end
    end
    local function block()
        order+=1
        local b=frame(root,1,0,nil); b.AutomaticSize=Enum.AutomaticSize.Y; b.LayoutOrder=order
        ListLayout(b,0,4,"HLeft","VTop","SLayout","FillV")
        return b
    end
    local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1e100 end
    local function nums(t,min,max)
        if type(t)~="table" or #t<min or #t>max then return false end
        for _,v in ipairs(t) do if not finite(v) then return false end end
        return true
    end
    local function rect(p,x,y,w,h,col)
        local o=frame(p,0,0,col)
        o.Position=UDim2.fromScale(x,y); o.Size=UDim2.fromScale(math.max(0,w),math.max(0,h))
        return o
    end
    local function line(p,x1,y1,x2,y2,col)
        -- Recalculate using absolute dimensions after layout to keep angles correct.
        local l=frame(p,0,2,col); l.AnchorPoint=Vector2.new(0.5,0.5)
        local function update()
            local w,h=p.AbsoluteSize.X,p.AbsoluteSize.Y
            local dx,dy=(x2-x1)*w,(y2-y1)*h
            l.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),2)
            l.Position=UDim2.fromScale((x1+x2)/2,(y1+y2)/2)
            l.Rotation=math.deg(math.atan2(dy,dx))
        end
        local conn=p:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
        l.Destroying:Connect(function() conn:Disconnect() end); update()
    end
    -- All interaction is scoped to the lifetime of this message component.
    local function numericDemo(p,d,validated)
        if not validated and not loc.API.ValidateNativeNumericDemo(d) then return false end
        local lo,hi,step=d.min,d.max,d.step
        local initial=d.value
        local initialColor=d.dynamicColor==true
        local current,dynamic=initial,initialColor
        local function control(host,name,caption)
            serial+=1
            local b=Instance.new("TextButton")
            b.Name=name
            b.LayoutOrder=serial
            b.Size=UDim2.new(1,0,0,34)
            b.BackgroundColor3=Color3.fromRGB(45,45,55)
            b.BackgroundTransparency=0.35
            b.BorderSizePixel=0
            b.Font=font; b.TextSize=textSize; b.TextColor3=color
            b.RichText=false; b.Text=caption; b.Parent=host
            Corner(0,5,b)
            return b
        end
        label(p,d.label,textSize+2)
        label(p,"Simulated data • local controls",detailSize)
        local valueLabel=label(p,"",textSize+8)
        local meter=frame(p,1,12,Color3.fromRGB(45,45,55))
        Corner(0,5,meter)
        meter.ClipsDescendants=true
        local fill=rect(meter,0,0,0,1,palette[1])
        Corner(0,5,fill)
        local slider=control(p,"NativeDemoSlider","")
        slider.BackgroundTransparency=1
        slider.AutoButtonColor=false
        local rail=frame(slider,1,6,Color3.fromRGB(75,75,85))
        rail.Position=UDim2.new(0,10,0.5,-3)
        rail.Size=UDim2.new(1,-20,0,6)
        Corner(0,3,rail)
        local railFill=rect(rail,0,0,0,1,palette[1])
        Corner(0,3,railFill)
        local thumb=frame(rail,0,18,palette[1])
        thumb.Size=UDim2.fromOffset(18,18)
        thumb.AnchorPoint=Vector2.new(0.5,0.5)
        Corner(1,0,thumb)
        local endpoints=frame(p,1,textSize+5,nil)
        local left=label(endpoints,tostring(lo),detailSize,0.5)
        local right=label(endpoints,tostring(hi),detailSize,0.5)
        right.Position=UDim2.fromScale(0.5,0)
        right.TextXAlignment=Enum.TextXAlignment.Right
        local buttons=frame(p,1,34,nil)
        local minus=control(buttons,"NativeDemoDecrease","- "..tostring(step))
        local plus=control(buttons,"NativeDemoIncrease","+ "..tostring(step))
        local reset=control(buttons,"NativeDemoReset","Reset")
        for i,b in ipairs({minus,plus,reset}) do
            b.Size=UDim2.new(1/3,-4,1,0)
            b.Position=UDim2.new((i-1)/3,2,0,0)
        end
        local colorToggle=control(p,"NativeDemoColor","")
        local function refresh()
            local ratio=(current-lo)/(hi-lo)
            local accent=dynamic and Color3.fromHSV(ratio/3,0.72,0.9) or palette[1]
            valueLabel.Text=tostring(current).." / "..tostring(hi)
            fill.Size=UDim2.fromScale(ratio,1); fill.BackgroundColor3=accent
            railFill.Size=UDim2.fromScale(ratio,1); railFill.BackgroundColor3=accent
            thumb.Position=UDim2.fromScale(ratio,0.5); thumb.BackgroundColor3=accent
            colorToggle.Text="Dynamic Color: "..(dynamic and "ON" or "OFF")
            minus.Active=current>lo; plus.Active=current<hi
            minus.TextTransparency=current>lo and 0 or 0.5
            plus.TextTransparency=current<hi and 0 or 0.5
        end
        local function setValue(v)
            current=math.clamp(lo+math.floor((v-lo)/step+0.5)*step,lo,hi)
            refresh()
        end
        minus.Activated:Connect(function() setValue(current-step) end)
        plus.Activated:Connect(function() setValue(current+step) end)
        reset.Activated:Connect(function() dynamic=initialColor; setValue(initial) end)
        colorToggle.Activated:Connect(function() dynamic=not dynamic; refresh() end)
        local function fromX(x)
            local width=rail.AbsoluteSize.X
            if width<=0 then return end
            setValue(lo+math.clamp((x-rail.AbsolutePosition.X)/width,0,1)*(hi-lo))
        end
        local activeInput=nil
        local mouseDrag=false
        slider.InputBegan:Connect(function(input)
            if activeInput or mouseDrag then return end
            if input.UserInputType==Enum.UserInputType.Touch then
                activeInput=input; fromX(input.Position.X)
            elseif input.UserInputType==Enum.UserInputType.MouseButton1 then
                mouseDrag=true; fromX(input.Position.X)
            end
        end)
        local changed=s.UserInputService.InputChanged:Connect(function(input)
            if not slider:IsDescendantOf(game) then activeInput=nil; mouseDrag=false; return end
            if input==activeInput or (mouseDrag and input.UserInputType==Enum.UserInputType.MouseMovement) then
                fromX(input.Position.X)
            end
        end)
        local ended=s.UserInputService.InputEnded:Connect(function(input)
            if input==activeInput then activeInput=nil end
            if input.UserInputType==Enum.UserInputType.MouseButton1 then mouseDrag=false end
        end)
        p.Destroying:Connect(function()
            activeInput=nil; mouseDrag=false
            changed:Disconnect(); ended:Disconnect()
        end)
        refresh()
        return true
    end
    local function interactiveTable(host,d)
        local schema=loc.API.NativeSchema
        local headers,rows=d.headers,d.rows
        local pageSize=d.pageSize or 5
        local query,filter="", ""
        local page,column,sortColumn,descending,selected=1,d.filterColumn or 1,nil,false,nil
        local connections,destroyed,resetting={},false,false
        local function connect(signal,fn)
            connections[#connections+1]=signal:Connect(fn)
        end
        host.Destroying:Connect(function()
            destroyed=true
            for _,conn in ipairs(connections) do conn:Disconnect() end
            table.clear(connections)
        end)
        local function button(parent,name,caption)
            serial+=1
            local b=Instance.new("TextButton")
            b.Name=name; b.LayoutOrder=serial; b.Size=UDim2.new(1,0,0,34)
            b.Text=caption; b.TextColor3=color; b.Font=font; b.TextSize=detailSize
            b.RichText=false; b.TextTruncate=Enum.TextTruncate.AtEnd
            b.BackgroundColor3=Color3.fromRGB(45,45,55); b.BackgroundTransparency=0.35; b.BorderSizePixel=0
            b.Parent=parent; Corner(0,5,b)
            return b
        end
        local function input(name,placeholder)
            serial+=1
            local box=Instance.new("TextBox")
            box.Name=name; box.LayoutOrder=serial; box.Size=UDim2.new(1,0,0,34)
            box.Text=""; box.PlaceholderText=placeholder; box.ClearTextOnFocus=false
            box.TextColor3=color; box.Font=font; box.TextSize=textSize; box.TextTruncate=Enum.TextTruncate.AtEnd
            box.BackgroundColor3=Color3.fromRGB(45,45,55); box.BackgroundTransparency=0.35; box.BorderSizePixel=0
            box.Parent=host; Corner(0,5,box)
            return box
        end
        if d.label then label(host,d.label,textSize) end
        local search=input("NativeTableSearch","Search all columns")
        local filterButton=button(host,"NativeTableFilterColumn","")
        local filterBox=input("NativeTableFilter","Exact match")
        local sortBar=frame(host,1,34,nil)
        local sortButton=button(sortBar,"NativeTableSortColumn","")
        sortButton.Size=UDim2.new(0.73,-2,0,34)
        local direction=button(sortBar,"NativeTableSortDirection","")
        direction.Size=UDim2.new(0.27,-2,0,34); direction.Position=UDim2.new(0.73,2,0,0)
        local status=label(host,"",detailSize)
        local header=frame(host,1,0,nil)
        local function cells(parent)
            local out={}
            for i=1,#headers do
                local cell=label(parent,"",detailSize)
                cell.AutomaticSize=Enum.AutomaticSize.None
                cell.ClipsDescendants=true
                out[i]=cell
            end
            return out
        end
        local headerCells=cells(header)
        for i,cell in ipairs(headerCells) do cell.Text=headers[i] end
        local empty=label(host,"No matching rows",textSize)
        local pool={}
        for i=1,math.min(pageSize,#rows) do
            local rowButton=button(host,"NativeTableRow","")
            rowButton.AutoButtonColor=false
            pool[i]={button=rowButton,cells=cells(rowButton)}
        end
        local pageBar=frame(host,1,34,nil)
        local back=button(pageBar,"NativeTablePrevious","Previous")
        back.Size=UDim2.new(0.5,-2,0,34)
        local nextPage=button(pageBar,"NativeTableNext","Next")
        nextPage.Size=UDim2.new(0.5,-2,0,34); nextPage.Position=UDim2.new(0.5,2,0,0)
        local resetButton=button(host,"NativeTableReset","Reset table")
        local function available(b,on)
            b.Active=on; b.Interactable=on; b.TextTransparency=on and 0 or 0.5
        end
        local width,lastWidth=0,-1
        local function measure(parent,items,compact)
            if width<=12 then return end
            local n=#items
            local w=compact and width or width/n
            local y,h=4,0
            for i,cell in ipairs(items) do
                local textWidth=math.max(1,math.floor(w)-12)
                local bounds=s.TextService:GetTextSize(cell.Text,detailSize,font,Vector2.new(textWidth,10000))
                local height=math.max(detailSize+4,math.ceil(bounds.Y)+4)
                cell.Position=UDim2.fromOffset(compact and 6 or (i-1)*w+6,compact and y or 4)
                cell.Size=UDim2.fromOffset(textWidth,height)
                y+=height; h=math.max(h,height)
            end
            local size=UDim2.new(1,0,0,compact and y+4 or h+8)
            if parent.Size~=size then parent.Size=size end
        end
        local pageCount=1
        local function refresh()
            if destroyed then return end
            width=math.max(1,math.floor(loc.API.LayoutUnits.width(host)))
            lastWidth=width
            local compact=#headers>1 and width<math.max(330,#headers*94)
            local view=schema.tableView(rows,query,column,filter,sortColumn,descending)
            local first
            page,pageCount,first=schema.tablePage(#view,pageSize,page)
            filterButton.Text="Filter column: "..headers[column]
            filterBox.PlaceholderText="Exact "..headers[column].." match"
            sortButton.Text="Sort: "..(sortColumn and headers[sortColumn] or "Original order")
            direction.Text=descending and "DESC" or "ASC"
            available(direction,sortColumn~=nil)
            status.Text=string.format("%d of %d rows  ·  Page %d/%d",#view,#rows,page,pageCount)
            if selected then status.Text..="  ·  Selected row "..selected end
            empty.Visible=#view==0
            header.Visible=not compact and #view>0
            if header.Visible then measure(header,headerCells,false) end
            for i,slot in ipairs(pool) do
                local id=view[first+i-1]
                slot.id=id; slot.button.Visible=id~=nil
                if id then
                    slot.button.BackgroundColor3=id==selected and palette[1] or Color3.fromRGB(45,45,55)
                    slot.button.BackgroundTransparency=id==selected and 0.68 or 0.35
                    for j,cell in ipairs(slot.cells) do
                        displayCell(cell,rows[id][j],compact and (headers[j]..": ") or "")
                    end
                    measure(slot.button,slot.cells,compact)
                end
            end
            available(back,page>1); available(nextPage,page<pageCount)
        end
        local function readInput(box)
            -- Preserve complete UTF-8 codepoints when shortening user input.
            local text=box.Text
            if #text<=120 then return text end
            local boundary=utf8.offset(text,0,121) or 121
            return text:sub(1,boundary-1)
        end
        local function onText(box,isSearch)
            connect(box:GetPropertyChangedSignal("Text"),function()
                if destroyed or resetting then return end
                local text=readInput(box)
                if box.Text~=text then box.Text=text; return end
                if isSearch then query=text else filter=text end
                page=1; refresh()
            end)
        end
        local function reset()
            if destroyed then return end
            resetting=true
            search.Text=""; filterBox.Text=""
            query,filter="", ""
            page,column,sortColumn,descending,selected=1,d.filterColumn or 1,nil,false,nil
            resetting=false
            refresh()
        end
        for _,slot in ipairs(pool) do
            connect(slot.button.Activated,function()
                if destroyed or not slot.id then return end
                if selected==slot.id then selected=nil else selected=slot.id end
                refresh()
            end)
        end
        onText(search,true); onText(filterBox,false)
        connect(filterButton.Activated,function() column=column%#headers+1; page=1; refresh() end)
        connect(sortButton.Activated,function()
            sortColumn=(sortColumn or 0)+1
            if sortColumn>#headers then sortColumn=nil end
            descending=false; page=1; refresh()
        end)
        connect(direction.Activated,function() if sortColumn then descending=not descending; page=1; refresh() end end)
        connect(back.Activated,function() if page>1 then page-=1; refresh() end end)
        connect(nextPage.Activated,function() if page<pageCount then page+=1; refresh() end end)
        connect(resetButton.Activated,reset)
        connect(host:GetPropertyChangedSignal("AbsoluteSize"),function()
            if math.max(1,math.floor(loc.API.LayoutUnits.width(host)))~=lastWidth then refresh() end
        end)
        refresh()
        return reset
    end
    -- Independent composable panel. Only fixed operations on validated local values.
    local function interactivePanel(p,d,panel)
        local defs,derivedOrder
        if panel then defs,derivedOrder=panel.defs,panel.order
        else defs,derivedOrder=loc.API.ValidateNativeInteractivePanel(d) end
        if not defs then return false end
        local schema=loc.API.NativeSchema
        local values=schema.initial(defs,derivedOrder)
        local bridge=mathOptions.sceneBridge
        if bridge then
            for id,value in pairs(bridge.values) do
                local def=defs[id]
                if def and not def.expr then
                    if def.kind=="number" and finite(value) then
                        values[id]=math.clamp(def.min+math.floor((value-def.min)/def.step+0.5)*def.step,def.min,def.max)
                    elseif def.kind=="boolean" and type(value)=="boolean" then
                        values[id]=value
                    elseif def.kind=="choice" and table.find(def.options,value) then
                        values[id]=value
                    end
                end
            end
        end
        local watchers,connections,cleanups,tableResets={},{},{},{}
        local illustrationViews={}
        local hasIllustration=false
        local resetAnimation
        local destroyed=false
        local dragInput,dragMouse,dragRail,dragId,dragAllowed=nil,false,nil,nil,nil
        p.Destroying:Connect(function()
            destroyed=true
            if bridge then bridge.receive=nil end
            dragInput=nil; dragMouse=false; dragRail=nil; dragId=nil; dragAllowed=nil
            for _,conn in ipairs(connections) do conn:Disconnect() end
            for _,cleanup in ipairs(cleanups) do cleanup() end
            table.clear(connections); table.clear(watchers); table.clear(cleanups); table.clear(tableResets); table.clear(illustrationViews)
        end)
        local function update()
            if destroyed then return end
            schema.recompute(values,defs,derivedOrder)
            for _,fn in ipairs(watchers) do fn() end
            if bridge then bridge.publish(values) end
        end
        local function set(id,v)
            if destroyed or (mathOptions.authorized and not mathOptions.authorized()) then return end
            local def=defs[id]
            if not def or def.expr then return end
            if def.kind=="number" then
                if not finite(v) then return end
                v=math.clamp(def.min+math.floor((v-def.min)/def.step+0.5)*def.step,def.min,def.max)
            elseif def.kind=="boolean" then
                if type(v)~="boolean" then return end
            elseif def.kind=="choice" then
                if not table.find(def.options,v) then return end
            elseif def.kind=="color" then
                if not schema.rgb(v) or schema.colorHex(values[id])==schema.colorHex(v) then return end
                v=table.clone(v)
            end
            if values[id]==v then return end
            values[id]=v
            update()
        end
        if bridge then bridge.receive=set end
        local function watch(fn)
            watchers[#watchers+1]=fn
            fn()
        end
        local function connect(signal,fn)
            connections[#connections+1]=signal:Connect(fn)
        end
        local function control(host,name,caption)
            serial+=1
            local b=Instance.new("TextButton")
            b.Name=name; b.LayoutOrder=serial
            b.Size=UDim2.new(1,0,0,34)
            b.BackgroundColor3=Color3.fromRGB(45,45,55)
            b.BackgroundTransparency=0.35; b.BorderSizePixel=0
            b.Font=font; b.TextSize=textSize; b.TextColor3=color
            b.TextWrapped=true; b.RichText=false; b.Text=caption; b.Parent=host
            Corner(0,5,b)
            return b
        end
        local colors={Blue=palette[1],Green=palette[2],Purple=palette[4],Red=palette[5],Amber=palette[3],Muted=Color3.fromRGB(135,135,145)}
        local function fromX(x)
            if destroyed or not dragRail or not dragId or not dragRail:IsDescendantOf(p) then return end
            if not dragAllowed or not dragAllowed() then
                dragInput=nil; dragMouse=false; dragRail=nil; dragId=nil; dragAllowed=nil
                return
            end
            local w=dragRail.AbsoluteSize.X
            if w<=0 then return end
            local def=defs[dragId]
            set(dragId,def.min+math.clamp((x-dragRail.AbsolutePosition.X)/w,0,1)*(def.max-def.min))
        end
        -- Exactly one pair of global input subscriptions per panel, only if needed.
        local hasSlider=false
        -- Geometry is allocated once. Updates share one bounded redraw per chart.
        local function reactiveChart(host,c)
            local kind=c.chartType
            local items=schema.chartItems(c)
            local count=#items
            if c.label then label(host,c.label,textSize) end
            local scale=label(host,"",detailSize)
            local isXY=kind=="scatter" or kind=="candlestick"
            local maximum=0
            if kind=="bar" or kind=="horizontal-bar" or kind=="line" then
                for _,item in ipairs(items) do maximum=math.max(maximum,defs[item.bind].max) end
                scale.Text="Scale: 0 – "..schema.display(maximum)
            end
            local captions,marks,extras={},{},{}
            local plot,runs,pixels
            local resolution=32
            if kind=="pie" then
                local area=frame(host,1,0,nil)
                plot=frame(area,0,0,nil)
                plot.AnchorPoint=Vector2.new(0.5,0); plot.Position=UDim2.fromScale(0.5,0)
                local function resizePie()
                    local size=math.floor(math.min(144,area.AbsoluteSize.X))
                    if size<=0 then return end
                    local square=UDim2.fromOffset(size,size)
                    if plot.Size~=square then plot.Size=square end
                    local height=UDim2.new(1,0,0,size)
                    if area.Size~=height then area.Size=height end
                end
                connect(area:GetPropertyChangedSignal("AbsoluteSize"),resizePie)
                resizePie()
                runs={}; pixels={}
                for y=0,resolution-1 do
                    local rowAngles={}
                    for x=0,resolution-1 do
                        local dx,dy=(x+0.5)/resolution-0.5,(y+0.5)/resolution-0.5
                        if dx*dx+dy*dy<=0.25 then rowAngles[x]=(math.atan2(dy,dx)+math.pi)/(2*math.pi) end
                    end
                    pixels[y]=rowAngles
                end
                -- Each scanline crosses at most one boundary per slice.
                for i=1,resolution*(count+1) do
                    runs[i]=rect(plot,0,0,0,0,palette[1])
                    runs[i].Visible=false
                end
            elseif kind~="horizontal-bar" then
                plot=frame(host,1,124,Color3.fromRGB(45,45,55))
                plot.BackgroundTransparency=0.65; plot.ClipsDescendants=true
                for i=0,4 do rect(plot,0,0.09+i*0.205,1,0.006,Color3.fromRGB(70,75,85)) end
            end
            for i=1,count do
                local accent=palette[i]
                captions[i]=label(host,"",detailSize); captions[i].TextColor3=accent
                if kind=="horizontal-bar" then
                    local rail=frame(host,1,16,Color3.fromRGB(65,65,75)); Corner(0,3,rail)
                    marks[i]=rect(rail,0,0,0,1,accent); Corner(0,3,marks[i])
                elseif kind=="bar" or kind=="candlestick" then
                    marks[i]=rect(plot,0,0,0,0,accent); Corner(0,2,marks[i])
                    if kind=="candlestick" then extras[i]=rect(plot,0,0,0,0,accent) end
                elseif kind=="scatter" or kind=="line" then
                    local dot=frame(plot,0,8,accent); dot.Size=UDim2.fromOffset(8,8)
                    dot.AnchorPoint=Vector2.new(0.5,0.5); dot.ZIndex=plot.ZIndex+2
                    Corner(1,0,dot); marks[i]=dot
                    if kind=="line" and i>1 then
                        local segment=frame(plot,0,2,palette[1])
                        segment.AnchorPoint=Vector2.new(0.5,0.5); segment.ZIndex=plot.ZIndex+1
                        extras[i]=segment
                    end
                end
            end
            local usedRuns=0
            local function drawPie(samples)
                local bounds,total=schema.pieBounds(samples,count)
                scale.Text=total>0 and ("Total: "..schema.display(total)) or "No positive values"
                local used=0
                if total>0 then
                    for y=0,resolution-1 do
                        local active,start=0,0
                        local angles=pixels[y]
                        for x=0,resolution do
                            local slice,angle=0,angles[x]
                            if angle then
                                for i,bound in ipairs(bounds) do
                                    if (samples[i] or 0)>0 and angle<=bound then slice=i; break end
                                end
                            end
                            if slice~=active then
                                if active>0 then
                                    used+=1
                                    local run=runs[used]
                                    run.Position=UDim2.fromScale(start/resolution,y/resolution)
                                    run.Size=UDim2.fromScale((x-start)/resolution,1/resolution)
                                    run.BackgroundColor3=palette[active]; run.Visible=true
                                end
                                active,start=slice,x
                            end
                        end
                    end
                end
                for i=used+1,usedRuns do runs[i].Visible=false end
                usedRuns=used
                return total
            end
            local function redraw()
                if destroyed then return end
                local samples={}
                local xlo,xhi,ylo,yhi
                for i,item in ipairs(items) do
                    local sample=schema.chartSample(kind,item,values)
                    samples[i]=sample
                    if sample and isXY then
                        local x=kind=="scatter" and sample[1] or i
                        local low=kind=="scatter" and sample[2] or sample[3]
                        local high=sample[2]
                        xlo=xlo and math.min(xlo,x) or x; xhi=xhi and math.max(xhi,x) or x
                        ylo=ylo and math.min(ylo,low) or low; yhi=yhi and math.max(yhi,high) or high
                    end
                end
                if isXY then
                    local haveSamples=ylo~=nil
                    xlo,xhi=schema.axisRange(xlo,xhi)
                    ylo,yhi=schema.axisRange(ylo,yhi)
                    local range=(c.yLabel or "Y")..": "..schema.display(ylo).." – "..schema.display(yhi)
                    if kind=="scatter" then
                        range=(c.xLabel or "X")..": "..schema.display(xlo).." – "..schema.display(xhi).."  |  "..range
                    elseif c.xLabel then range=c.xLabel.."  |  "..range end
                    scale.Text=haveSamples and range or (kind=="candlestick" and "No valid candles" or "No valid points")
                elseif kind=="pie" then
                    maximum=drawPie(samples)
                end
                local function plotY(value)
                    return 0.91-0.82*(value-ylo)/(yhi-ylo)
                end
                local previousX,previousY
                for i,item in ipairs(items) do
                    local sample=samples[i]
                    local text=item.label..": "..schema.chartDisplay(kind,sample)
                    if kind=="pie" then
                        if sample and maximum>0 then text..=string.format(" (%.1f%%)",sample/maximum*100) end
                    else
                        local x=(i-0.5)/count
                        local mark,extra=marks[i],extras[i]
                        mark.Visible=sample~=nil
                        if extra then extra.Visible=sample~=nil and (kind=="candlestick" or previousX~=nil) end
                        if sample then
                            if kind=="scatter" then
                                local xx=0.07+0.86*(sample[1]-xlo)/(xhi-xlo)
                                mark.Position=UDim2.fromScale(xx,plotY(sample[2]))
                            elseif kind=="candlestick" then
                                local open,high,low,close=table.unpack(sample)
                                local yOpen,yClose=plotY(open),plotY(close)
                                local accent=close>=open and palette[2] or palette[5]
                                mark.Position=UDim2.fromScale(x-0.26/count,math.min(yOpen,yClose))
                                mark.Size=UDim2.fromScale(0.52/count,math.max(0.005,math.abs(yOpen-yClose)))
                                extra.Position=UDim2.fromScale(x-0.003,plotY(high))
                                extra.Size=UDim2.fromScale(0.006,math.max(0.005,plotY(low)-plotY(high)))
                                mark.BackgroundColor3=accent; extra.BackgroundColor3=accent
                            else
                                local ratio=math.clamp(sample/maximum,0,1)
                                local y=0.91-ratio*0.82
                                if kind=="bar" then
                                    mark.Position=UDim2.fromScale(x-0.32/count,y)
                                    mark.Size=UDim2.fromScale(0.64/count,ratio*0.82)
                                elseif kind=="horizontal-bar" then mark.Size=UDim2.fromScale(ratio,1)
                                else
                                    mark.Position=UDim2.fromScale(x,y)
                                    if previousX then
                                        local dx=(x-previousX)*plot.AbsoluteSize.X
                                        local dy=(y-previousY)*plot.AbsoluteSize.Y
                                        extra.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),2)
                                        extra.Position=UDim2.fromScale((x+previousX)/2,(y+previousY)/2)
                                        extra.Rotation=math.deg(math.atan2(dy,dx))
                                    end
                                    previousX,previousY=x,y
                                end
                            end
                        elseif kind=="line" then
                            previousX,previousY=nil,nil
                        end
                    end
                    captions[i].Text=text
                end
            end
            local pending
            local function schedule()
                if destroyed or pending then return end
                pending=task.delay(1/24,function()
                    pending=nil
                    redraw()
                end)
            end
            cleanups[#cleanups+1]=function() if pending then task.cancel(pending); pending=nil end end
            if kind=="line" then connect(plot:GetPropertyChangedSignal("AbsoluteSize"),schedule) end
            redraw()
            watchers[#watchers+1]=schedule
        end
        local function build(host,c)
            local id=c.bind
            local def=id and defs[id] or nil
            local function caption(default)
                return schema.branch(c.textWhen,values,c.label or default or id or "")
            end
            local function tint(default)
                return colors[schema.branch(c.colorWhen,values,"")] or default or color
            end
            local function enabled()
                return not destroyed and schema.condition(c.enableWhen,values)
            end
            local function canAct()
                if not enabled() or (mathOptions.authorized and not mathOptions.authorized()) then return false end
                local ancestor=host
                while ancestor and ancestor~=p do
                    if not ancestor.Visible then return false end
                    ancestor=ancestor.Parent
                end
                return ancestor==p
            end
            local alignment=c.align=="right" and Enum.TextXAlignment.Right
                or c.align=="center" and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
            local function alignText(object)
                object.TextXAlignment=alignment
                return object
            end
            local function styleButton(b,available)
                b.Active=available; b.Interactable=available
                b.TextTransparency=available and 0 or 0.5
                b.TextColor3=tint()
                if c.align then alignText(b) end
            end
            watch(function() host.Visible=schema.condition(c.when,values) end)
            if c.type=="graph" then
                if not policy or policy.enabled("Charts") then
                    loc.API.NativeGraph.render(host,c,values,watch,connect,frame,label,palette,detailSize,font,color,mathOptions)
                else label(host,loc.API.NativeResponsePlain({{data={type="interactive-panel",states=d.states,derived=d.derived,
                    layout={type="group",children={c}}}}}),detailSize) end
            elseif c.type=="color-swatch" or c.type=="gradient-swatch" or c.type=="color-picker" then
                if c.label then label(host,c.label,detailSize) end
                local size=c.size or 24
                local swatch=frame(host,1,size,Color3.new(1,1,1))
                swatch.Name="NativeColorSwatch"
                if c.type~="gradient-swatch" then swatch.Size=UDim2.fromOffset(size,size) end
                Corner(0,c.radius or 5,swatch)
                if c.type=="gradient-swatch" then
                    local stops={}
                    for i,stop in ipairs(c.stops) do
                        stops[i]=ColorSequenceKeypoint.new(stop.at,Color3.fromRGB(table.unpack(stop.color)))
                    end
                    local gradient=Instance.new("UIGradient")
                    gradient.Color=ColorSequence.new(stops)
                    gradient.Rotation=c.rotation or 0
                    if not policy or policy.enabled("Gradients") then gradient.Parent=swatch
                    else swatch.BackgroundColor3=Color3.fromRGB(table.unpack(c.stops[1].color)); gradient:Destroy() end
                else
                    local function selectedColor() return c.color or values[c.bind] end
                    watch(function() swatch.BackgroundColor3=Color3.fromRGB(table.unpack(selectedColor())) end)
                    if c.type=="color-picker" then
                        local input=Instance.new("TextBox")
                        input.Name="NativeColorInput"
                        input.Size=UDim2.new(1,0,0,34)
                        input.TextSize=detailSize
                        input.TextColor3=color; input.Font=font; input.ClearTextOnFocus=false
                        input.BackgroundColor3=Color3.fromRGB(50,50,65)
                        input.PlaceholderText="HEX or R, G, B"; input.Parent=host
                        Corner(0,5,input)
                        local apply=control(host,"NativeColorApply","Apply HEX or RGB")
                        local feedback=label(host,"",detailSize)
                        local function commit()
                            if not canAct() then return end
                            local rgb=schema.readColor(input.Text)
                            if rgb then
                                set(c.bind,rgb)
                                input.Text=schema.colorHex(rgb)
                                feedback.Text=""
                            else feedback.Text="Enter #RRGGBB or R, G, B (0–255)." end
                        end
                        connect(apply.Activated,commit)
                        watch(function()
                            if not input:IsFocused() then input.Text=schema.colorHex(selectedColor()) end
                            input.TextEditable=canAct()
                            styleButton(apply,canAct())
                        end)
                        for _,format in ipairs({"HEX","RGB"}) do
                            local copy=control(host,"NativeColorCopy"..format,"Copy "..format)
                            connect(copy.Activated,function()
                                if not canAct() then return end
                                local rgb=selectedColor()
                                local value=format=="HEX" and schema.colorHex(rgb) or table.concat(rgb,", ")
                                local write=nil -- authorized native QA has no clipboard adapter
                                local copied=type(write)=="function" and pcall(write,value)
                                feedback.Text=copied and "Copied "..format or value
                            end)
                            watch(function() styleButton(copy,canAct()) end)
                        end
                    end
                end
            elseif c.type=="illustration" and policy and not policy.enabled("Illustrations") then
                hasIllustration=true
                label(host,c.label or "Illustration",detailSize)
            elseif c.type=="illustration" then
                -- RC.1.2.4: retain the validated descriptor, not hidden geometry.
                -- The panel owns the values; each illustration owns its temporary view.
                hasIllustration=true
                local title=c.label or "Illustration"
                local toggle=control(host,"NativeIllustrationToggle","Open "..title.." Image by Layout")
                toggle.AutomaticSize=Enum.AutomaticSize.Y
                local body,notice
                local artConnections,artUpdates={},{}
                local changing=false
                local function visible()
                    local ancestor=host
                    while ancestor and ancestor~=p do
                        if not ancestor.Visible then return false end
                        ancestor=ancestor.Parent
                    end
                    return body~=nil and ancestor==p and not destroyed
                end
                local function release()
                    for _,connection in ipairs(artConnections) do connection:Disconnect() end
                    table.clear(artConnections); table.clear(artUpdates)
                    local previous=body; body=nil
                    if previous then previous:Destroy() end
                    if notice then notice:Destroy(); notice=nil end
                end
                illustrationViews[#illustrationViews+1]={visible=visible,descriptor=c}
                cleanups[#cleanups+1]=release
                watch(function()
                    styleButton(toggle,enabled())
                    if visible() then for _,refresh in ipairs(artUpdates) do refresh() end end
                end)
                connect(toggle.Activated,function()
                    if changing or not canAct() then return end
                    changing=true
                    local wasOpen=body~=nil
                    release()
                    toggle.Text="Open "..title.." Image by Layout"
                    if not wasOpen then
                        -- Recheck the panel's existing aggregate geometry/state limits.
                        local valid=loc.API.ValidateNativeInteractivePanel(d)
                        if valid and (not policy or policy.enabled("Illustrations")) then
                            body=frame(host,1,0,nil)
                            body.AutomaticSize=Enum.AutomaticSize.Y
                            ListLayout(body,0,0,"HLeft","VTop","SLayout","FillV")
                            local mounted=body
                            local function ownsMount()
                                return not destroyed and body==mounted and mounted.Parent==host
                            end
                            local ok=pcall(loc.API.NativeIllustration.render,mounted,c,font,color,
                                function(signal,fn)
                                    artConnections[#artConnections+1]=signal:Connect(function(...)
                                        if ownsMount() then fn(...) end
                                    end)
                                end,
                                function(fn) artUpdates[#artUpdates+1]=fn end,
                                function(id) return values[id] end,colors,function(action)
                                    if not ownsMount() or not canAct() then return end
                                    local id=action.bind
                                    if action.op=="toggle" then set(id,not values[id])
                                    else set(id,values[id]+defs[id].step*(action.op=="increment" and 1 or -1)) end
                                end)
                            if ok then toggle.Text="Close "..title.." Image by Layout"
                            else release(); notice=label(host,"Image by Layout unavailable. Retry Open.",detailSize) end
                        else notice=label(host,"Image by Layout unavailable within rendering limits.",detailSize) end
                    end
                    changing=false
                    update()
                end)
            elseif c.type=="interactive-table" then
                tableResets[#tableResets+1]=interactiveTable(host,c)
            elseif c.type=="divider" then
                frame(host,1,1,colors.Muted).BackgroundTransparency=0.4
            elseif c.type=="space" or c.type=="spacer" then
                frame(host,1,c.height,nil)
            elseif c.type=="icon" then
                local line=frame(host,1,0,nil)
                line.AutomaticSize=Enum.AutomaticSize.Y
                local icon=Instance.new("ImageLabel")
                icon.Name="InlineIcon"; icon.BackgroundTransparency=1
                icon.Image=loc.ResolveArcsenIcon(c.name) or loc.ResolveArcsenIcon("info") or ""
                icon.ScaleType=Enum.ScaleType.Fit; icon.Parent=line
                local size=textSize+2
                icon.Size=UDim2.fromOffset(size,size)
                if c.label or c.textWhen then
                    local v=alignText(label(line,"",textSize))
                    v.Position=UDim2.fromOffset(size+5,0); v.Size=UDim2.new(1,-size-5,0,0)
                    watch(function() v.Text=caption(); v.TextColor3=tint(); icon.ImageColor3=tint() end)
                else
                    if c.align=="center" then icon.AnchorPoint=Vector2.new(0.5,0); icon.Position=UDim2.fromScale(0.5,0)
                    elseif c.align=="right" then icon.AnchorPoint=Vector2.new(1,0); icon.Position=UDim2.fromScale(1,0) end
                    watch(function() icon.ImageColor3=tint() end)
                end
            elseif c.type=="text" then
                local v=alignText(label(host,"",textSize))
                watch(function() v.Text=caption(); v.TextColor3=tint() end)
            elseif c.type=="value" or c.type=="stat" then
                local v=alignText(label(host,"",textSize+(c.type=="stat" and 4 or 2)))
                watch(function() v.Text=caption()..": "..schema.display(values[id]); v.TextColor3=tint() end)
            elseif c.type=="meter" then
                local meterLabel=(c.label or c.textWhen or def.expr) and alignText(label(host,"",detailSize))
                local track=frame(host,1,12,Color3.fromRGB(45,45,55)); Corner(0,5,track)
                track.ClipsDescendants=true
                local fill=rect(track,0,0,0,1,palette[1]); Corner(0,5,fill)
                watch(function()
                    local value=values[id]
                    if meterLabel then meterLabel.Text=caption()..(def.expr and (": "..schema.display(value)) or ""); meterLabel.TextColor3=tint() end
                    fill.Visible=value~=nil
                    local ratio=math.clamp(((value or def.min)-def.min)/(def.max-def.min),0,1)
                    fill.Size=UDim2.fromScale(ratio,1)
                    fill.BackgroundColor3=(c.enabledBind and not values[c.enabledBind]) and Color3.fromRGB(135,135,145)
                        or tint(c.colorBind and colors[values[c.colorBind]] or palette[1])
                end)
            elseif c.type=="chart" then
                if not policy or policy.enabled("Charts") then reactiveChart(host,c)
                else
                    for _,item in ipairs(schema.chartItems(c)) do
                        local itemLabel=label(host,"",detailSize)
                        watch(function() itemLabel.Text=item.label..": "..schema.chartDisplay(c.chartType,schema.chartSample(c.chartType,item,values)) end)
                    end
                end
            elseif c.type=="slider" then
                hasSlider=true
                local sliderLabel=alignText(label(host,"",detailSize))
                local b=control(host,"NativePanelSlider",""); b.BackgroundTransparency=1; b.AutoButtonColor=false
                local rail=frame(b,1,6,Color3.fromRGB(75,75,85))
                rail.Position=UDim2.new(0,10,0.5,-3); rail.Size=UDim2.new(1,-20,0,6); Corner(0,3,rail)
                local fill=rect(rail,0,0,0,1,palette[1]); Corner(0,3,fill)
                local thumb=frame(rail,0,18,palette[1]); thumb.Size=UDim2.fromOffset(18,18)
                thumb.AnchorPoint=Vector2.new(0.5,0.5); Corner(1,0,thumb)
                watch(function()
                    local ratio=(values[id]-def.min)/(def.max-def.min)
                    local available=enabled()
                    styleButton(b,available)
                    sliderLabel.Text=caption()..": "..tostring(values[id]).." ("..def.min.."–"..def.max..")"
                    sliderLabel.TextColor3=tint()
                    fill.BackgroundColor3=available and tint(palette[1]) or colors.Muted
                    thumb.BackgroundColor3=fill.BackgroundColor3
                    fill.Size=UDim2.fromScale(ratio,1); thumb.Position=UDim2.fromScale(ratio,0.5)
                end)
                connect(b.InputBegan,function(input)
                    if not canAct() or dragInput or dragMouse then return end
                    if input.UserInputType==Enum.UserInputType.Touch then dragInput=input
                    elseif input.UserInputType==Enum.UserInputType.MouseButton1 then dragMouse=true
                    else return end
                    dragRail=rail; dragId=id; dragAllowed=canAct; fromX(input.Position.X)
                end)
            elseif c.type=="checkbox" then
                local b=control(host,"NativePanelCheckbox","")
                watch(function() b.Text=(values[id] and "[x] " or "[ ] ")..caption(); styleButton(b,enabled()) end)
                connect(b.Activated,function() if canAct() then set(id,not values[id]) end end)
            elseif c.type=="select" then
                local b=control(host,"NativePanelSelect","")
                local options=frame(host,1,0,nil); options.AutomaticSize=Enum.AutomaticSize.Y
                ListLayout(options,0,2,"HLeft","VTop","SLayout","FillV")
                options.Visible=false
                watch(function() b.Text=caption()..": "..tostring(values[id])..(options.Visible and "  ▲" or "  ▼"); styleButton(b,enabled()) end)
                for _,option in ipairs(def.options) do
                    local choice=control(options,"NativePanelOption",option)
                    watch(function() styleButton(choice,enabled()) end)
                    connect(choice.Activated,function()
                        if not canAct() or not options.Visible then return end
                        options.Visible=false; set(id,option); update()
                    end)
                end
                connect(b.Activated,function() if canAct() then options.Visible=not options.Visible; update() end end)
            elseif c.type=="button" then
                local op=c.op
                local default=op=="increment" and ("+ "..tostring(def.step)) or op=="decrement" and ("- "..tostring(def.step)) or "Reset"
                local b=control(host,"NativePanelButton","")
                local function available()
                    return enabled() and (op~="increment" or values[id]<def.max)
                        and (op~="decrement" or values[id]>def.min)
                end
                watch(function() b.Text=caption(default); styleButton(b,available()) end)
                connect(b.Activated,function()
                    if not canAct() or not available() then return end
                    if op=="reset-all" then
                        values=schema.initial(defs,derivedOrder)
                        if resetAnimation then resetAnimation() end
                        for _,resetTable in ipairs(tableResets) do resetTable() end
                        update()
                    elseif op=="reset" then set(id,def.value)
                    elseif op=="increment" then set(id,values[id]+def.step)
                    elseif op=="decrement" then set(id,values[id]-def.step) end
                end)
            end
        end
        local function observe(object,property,fn)
            connect(object:GetPropertyChangedSignal(property),fn)
        end
        -- A layout owns positions only. Reflow never remounts its children.
        local function flow(host,cells,kind,desired,gap)
            local arranging=false
            local function arrange()
                if destroyed or arranging then return end
                arranging=true
                local shown={}
                for _,cell in ipairs(cells) do if cell.Visible then shown[#shown+1]=cell end end
                host.Visible=#shown>0
                local w=math.floor(loc.API.LayoutUnits.width(host))
                if w>0 then
                    local columns=schema.gridColumns(w,#shown,kind=="row" and #shown or desired,gap)
                    if kind=="row" and columns<#shown then columns=1 end
                    local cw=math.floor((w-(columns-1)*gap)/columns)
                    local y,h=0,0
                    for i,cell in ipairs(shown) do
                        local column=(i-1)%columns
                        local size=UDim2.new(0,cw,0,cell.AutomaticSize==Enum.AutomaticSize.Y and 0 or cell.Size.Y.Offset)
                        local position=UDim2.fromOffset(column*(cw+gap),y)
                        if cell.Size~=size then cell.Size=size end
                        if cell.Position~=position then cell.Position=position end
                        h=math.max(h,cell.AbsoluteSize.Y)
                        if column==columns-1 or i==#shown then y+=h+gap; h=0 end
                    end
                    local size=UDim2.new(host.Size.X.Scale,host.Size.X.Offset,0,math.max(0,y-gap))
                    if host.Size~=size then host.Size=size end
                end
                arranging=false
            end
            observe(host,"AbsoluteSize",arrange)
            for _,cell in ipairs(cells) do
                observe(cell,"AbsoluteSize",arrange)
                observe(cell,"Visible",arrange)
            end
            arrange()
        end
        local function stack(host,gap)
            host.AutomaticSize=Enum.AutomaticSize.Y
            ListLayout(host,0,gap,"HLeft","VTop","SLayout","FillV")
        end
        local function leaf(parent,c)
            local cell=frame(parent,1,0,nil)
            stack(cell,4)
            build(cell,c)
            return cell
        end
        local mount,group
        group=function(parent,children,kind,columns,gap)
            local host=frame(parent,1,0,nil)
            local cells={}
            for _,child in ipairs(children) do cells[#cells+1]=mount(host,child) end
            flow(host,cells,kind,columns,gap)
            return host
        end
        local function styled(parent,node)
            local style=node.style or {}
            local shell=frame(parent,1,0,nil)
            shell.Name="NativeLayoutItem"
            shell.ClipsDescendants=style.clip==true or style.height~=nil or style.heightBind~=nil or style.maxHeight~=nil or style.aspectRatio~=nil
            if style.background then
                shell.BackgroundColor3=Color3.fromRGB(table.unpack(style.background))
                shell.BackgroundTransparency=style.transparency or 0
            end
            if style.radius then Corner(0,style.radius,shell) end
            if style.border and style.border>0 then
                local edge=Instance.new("UIStroke")
                edge.Thickness=style.border
                edge.Color=style.stroke and Color3.fromRGB(table.unpack(style.stroke)) or color
                edge.Parent=shell
            end
            local content=frame(shell,1,0,nil)
            local pad=style.padding or 0
            content.Position=UDim2.fromOffset(pad,pad)
            content.Size=UDim2.new(1,-2*pad,0,0)
            stack(content,0)
            local function measure()
                if destroyed then return end
                local width=shell.AbsoluteSize.X
                local bound=style.heightBind and values[style.heightBind]
                local height=style.height or (bound~=nil and math.clamp(bound,0,480)) or (style.aspectRatio and width/style.aspectRatio) or (content.AbsoluteSize.Y+2*pad)
                height=math.clamp(height,style.minHeight or 0,style.maxHeight or math.max(480,height))
                local size=UDim2.new(shell.Size.X.Scale,shell.Size.X.Offset,0,height)
                if shell.Size~=size then shell.Size=size end
            end
            observe(content,"AbsoluteSize",measure)
            observe(shell,"AbsoluteSize",measure)
            watch(function()
                shell.Visible=schema.condition(node.when,values)
                if style.heightBind then measure() end
            end)
            return shell,content,measure
        end
        local function compose(parent,node)
            local style=node.style or {}
            local gap=node.gap or 4
            local shell,content,measure=styled(parent,node)
            local overlay=node.type=="overlay"
            if overlay then
                content:FindFirstChildOfClass("UIListLayout"):Destroy()
                content.AutomaticSize=Enum.AutomaticSize.None
                content.Size=UDim2.new(1,-2*(style.padding or 0),1,-2*(style.padding or 0))
            end
            local cells={}
            for i,child in ipairs(node.children) do
                local cell=mount(content,child)
                cells[i]={cell=cell,style=child.style or {}}
            end
            local layout=content:FindFirstChildOfClass("UIListLayout")
            if layout then layout:Destroy(); content.AutomaticSize=Enum.AutomaticSize.None end
            local arranging=false
            local function arrange()
                local width=math.floor(content.AbsoluteSize.X)
                if destroyed or arranging or width<1 then return end
                arranging=true
                local visible={}
                for _,entry in ipairs(cells) do
                    if entry.cell.Visible then visible[#visible+1]=entry end
                end
                local function place(item,w,x,y)
                    local cell=item.cell
                    local size=UDim2.fromOffset(w,cell.Size.Y.Offset)
                    local position=UDim2.fromOffset(x,y)
                    if cell.Size~=size then cell.Size=size end
                    if cell.Position~=position then cell.Position=position end
                end
                if overlay then
                    for _,item in ipairs(visible) do
                        local w=schema.fitWidth(item.style,width,width)
                        local height=content.AbsoluteSize.Y
                        local x=(width-w)*((style.horizontal=="right" and 1) or (style.horizontal=="center" and 0.5) or 0)
                        local y=math.max(0,height-item.cell.AbsoluteSize.Y)*((style.vertical=="bottom" and 1) or (style.vertical=="center" and 0.5) or 0)
                        place(item,w,x,y)
                        item.cell.ZIndex=shell.ZIndex+(item.style.layer or 0)+1
                    end
                else
                    local columns=schema.gridColumns(width,#visible,node.columns or 1,gap)
                    local lines=schema.layoutLines(width,visible,node.type,columns,gap,style)
                    local y=0
                    for _,line in ipairs(lines) do
                        local used,height=0,0
                        for _,item in ipairs(line) do
                            used+=item.width
                            height=math.max(height,item.cell.AbsoluteSize.Y)
                        end
                        local spare=math.max(0,width-used-math.max(0,#line-1)*gap)
                        local horizontal=style.justify or style.horizontal
                        local x=(horizontal=="end" or horizontal=="right") and spare or horizontal=="center" and spare/2 or 0
                        local lineGap=horizontal=="space-between" and #line>1 and gap+spare/(#line-1) or gap
                        for _,item in ipairs(line) do
                            local extra=height-item.cell.AbsoluteSize.Y
                            local offset=style.vertical=="bottom" and extra or style.vertical=="center" and extra/2 or 0
                            place(item,item.width,x,y+offset)
                            x+=item.width+lineGap
                        end
                        if #line>0 then y+=height+gap end
                    end
                    local size=UDim2.new(1,-2*(style.padding or 0),0,math.max(0,y-gap))
                    if content.Size~=size then content.Size=size end
                end
                measure()
                arranging=false
            end
            observe(content,"AbsoluteSize",arrange)
            for _,item in ipairs(cells) do
                observe(item.cell,"AbsoluteSize",arrange)
                observe(item.cell,"Visible",arrange)
            end
            arrange()
            measure()
            return shell
        end
        local mountExisting
        mountExisting=function(parent,node)
            if not schema.isLayout(node) then return leaf(parent,node) end
            local kind,gap=node.type,node.gap or 4
            if kind=="tabs" then
                local tabs=frame(parent,1,0,nil); stack(tabs,gap)
                local tabBar=frame(tabs,1,0,nil)
                local buttons,panes={},{}
                local selected=1
                local function selectTab(index)
                    selected=index
                    for i,pane in ipairs(panes) do
                        pane.Visible=i==selected
                        buttons[i].BackgroundTransparency=i==selected and 0.1 or 0.55
                    end
                end
                for i,tab in ipairs(node.tabs) do
                    local button=control(tabBar,"NativePanelTab",tab.label)
                    buttons[i]=button
                    local pane=frame(tabs,1,0,nil); stack(pane,0)
                    mount(pane,tab.content)
                    panes[i]=pane
                    connect(button.Activated,function() if not destroyed then selectTab(i) end end)
                end
                flow(tabBar,buttons,"row",#buttons,gap)
                selectTab(selected)
                return tabs
            elseif kind=="card" or kind=="collapse" then
                local box=frame(parent,1,0,Color3.fromRGB(45,45,55))
                box.BackgroundTransparency=0.55; stack(box,gap); Corner(0,6,box)
                local padding=Instance.new("UIPadding")
                padding.PaddingLeft=UDim.new(0,8); padding.PaddingRight=UDim.new(0,8)
                padding.PaddingTop=UDim.new(0,6); padding.PaddingBottom=UDim.new(0,6); padding.Parent=box
                local toggle=kind=="collapse" and control(box,"NativePanelCollapse","")
                if kind=="card" and node.label then label(box,node.label,textSize+1) end
                -- An independent wrapper keeps collapse state separate from visibility of its children.
                local body=frame(box,1,0,nil); stack(body,0)
                group(body,node.children,"stack",1,gap)
                if toggle then
                    body.Visible=node.open==true
                    local function refresh() toggle.Text=(body.Visible and "▼ " or "▶ ")..node.label end
                    connect(toggle.Activated,function()
                        if destroyed then return end
                        body.Visible=not body.Visible; refresh()
                    end)
                    refresh()
                end
                return box
            end
            local rowKind=(kind=="row" or kind=="columns") and "row" or kind
            return group(parent,node.children,rowKind,node.columns or 1,gap)
        end
        mount=function(parent,node)
            local kind=node.type
            local groupNode=schema.isLayout(node)
            local customWidths
            if groupNode and node.children then
                for _,child in ipairs(node.children) do
                    if child.style and (child.style.width or child.style.maxWidth or child.style.flex) then customWidths=true; break end
                end
            end
            if groupNode and (kind=="group" or kind=="overlay" or kind=="responsive"
                or ((node.style or customWidths) and kind~="tabs" and kind~="card" and kind~="collapse")) then
                return compose(parent,node)
            end
            if not node.style and not (groupNode and node.when~=nil) then return mountExisting(parent,node) end
            local shell,content,measure=styled(parent,node)
            mountExisting(content,node)
            measure()
            return shell
        end
        if #d.states>0 or d.rows then label(p,"Simulated data • local controls",detailSize) end
        if d.layout then
            local shell=mount(p,d.layout)
            if d.layout.style and (d.layout.style.width or d.layout.style.maxWidth) then
                local function fit()
                    local w=p.AbsoluteSize.X
                    if w>0 then
                        local size=UDim2.new(0,schema.fitWidth(d.layout.style,w,w),shell.Size.Y.Scale,shell.Size.Y.Offset)
                        if shell.Size~=size then shell.Size=size end
                    end
                end
                observe(p,"AbsoluteSize",fit)
                fit()
            end
        else
            for _,row in ipairs(d.rows) do group(p,row,"row",#row,4) end
        end
        if d.animations then
            local elapsed,ended={},{}
            local pending,lastTime
            -- Panel tracks that drive other controls/derived values must continue.
            -- A track used only by closed illustration views needs no hidden clock.
            local shared={}
            local function references(value,id,includeArt)
                if type(value)=="string" then return value==id end
                if type(value)~="table" or (not includeArt and value.type=="illustration") then return false end
                for _,child in pairs(value) do if references(child,id,includeArt) then return true end end
                return false
            end
            for i,track in ipairs(d.animations) do
                shared[i]=bridge~=nil or not hasIllustration or d.derived~=nil
                    or references(d.layout or d.rows,track.bind,false)
            end
            local function trackVisible(i)
                if shared[i] then return true end
                for _,view in ipairs(illustrationViews) do
                    if view.visible() and references(view.descriptor,d.animations[i].bind,true) then return true end
                end
                return false
            end
            local function inView()
                if destroyed or not p.Parent or (mathOptions.authorized and not mathOptions.authorized()) then return false end
                local owner=p
                while owner and owner:IsA("GuiObject") do
                    if not owner.Visible then return false end
                    if owner:IsA("ScrollingFrame") then
                        local top,bottom=p.AbsolutePosition.Y,p.AbsolutePosition.Y+p.AbsoluteSize.Y
                        local startY=owner.AbsolutePosition.Y
                        if bottom<=startY or top>=startY+owner.AbsoluteSize.Y then return false end
                    end
                    owner=owner.Parent
                end
                return true
            end
            local function stop()
                if pending then task.cancel(pending); pending=nil end
                lastTime=nil
            end
            local schedule
            local function tick()
                pending=nil
                if not inView() or (policy and not policy.enabled("Animations")) then lastTime=nil; return end
                local now=os.clock()
                local dt=math.min(0.15,math.max(0,now-(lastTime or now)))
                lastTime=now
                local changed=false
                for i,track in ipairs(d.animations) do
                    if values[track.playBind] and not ended[i] and trackVisible(i) then
                        local current=(elapsed[i] or 0)+dt
                        if current>=track.duration then
                            if track.loop then current%=track.duration else current=track.duration; ended[i]=true end
                        end
                        elapsed[i]=current
                        local def=defs[track.bind]
                        local value=schema.animationValue(track,current)
                        value=math.clamp(def.min+math.floor((value-def.min)/def.step+0.5)*def.step,def.min,def.max)
                        if values[track.bind]~=value then values[track.bind]=value; changed=true end
                    end
                end
                if changed then update() end
                schedule()
            end
            schedule=function()
                local playing=false
                for i,track in ipairs(d.animations) do
                    if not values[track.playBind] then
                        if ended[i] then elapsed[i]=nil; ended[i]=nil end
                    elseif not ended[i] and trackVisible(i) then playing=true end
                end
                if not playing or not inView() or (policy and not policy.enabled("Animations")) then stop(); return end
                if not pending then
                    lastTime=lastTime or os.clock()
                    pending=task.delay(1/(policy and policy.effective().fps or 24),tick)
                end
            end
            resetAnimation=function() stop(); table.clear(elapsed); table.clear(ended) end
            cleanups[#cleanups+1]=stop
            local owner=p
            while owner and owner:IsA("GuiObject") do
                observe(owner,"Visible",schedule)
                if owner:IsA("ScrollingFrame") then observe(owner,"CanvasPosition",schedule) end
                owner=owner.Parent
            end
            observe(p,"AbsoluteSize",schedule)
            watch(schedule)
        end
        if hasSlider then
            connections[#connections+1]=s.UserInputService.InputChanged:Connect(function(input)
                if destroyed then return end
                if input==dragInput or (dragMouse and input.UserInputType==Enum.UserInputType.MouseMovement) then
                    fromX(input.Position.X)
                end
            end)
            connections[#connections+1]=s.UserInputService.InputEnded:Connect(function(input)
                if input==dragInput or (dragMouse and input.UserInputType==Enum.UserInputType.MouseButton1) then
                    dragInput=nil; dragMouse=false; dragRail=nil; dragId=nil; dragAllowed=nil
                end
            end)
        end
        update()
        return true
    end
    -- Fixed client-side disclosure only; model data cannot define a callback.
    local function chartDetails(p,d)
        local display=table.clone(d)
        display.title=nil
        local details=loc.API.NativeResponsePlain({{kind="block",data=display}}):gsub("^%s+",""):gsub("%s+$","")
        if details=="" then return end
        if d.chartType=="candlestick" then
            details="Open | High | Low | Close\n"..details
        elseif d.chartType=="scatter" then
            details="X | Y\n"..details
        end
        serial+=1
        local button=Instance.new("TextButton")
        button.Name="NativeChartDataToggle"
        button.LayoutOrder=serial
        button.Size=UDim2.new(1,0,0,26)
        button.BackgroundColor3=Color3.fromRGB(45,45,55)
        button.BackgroundTransparency=0.5
        button.BorderSizePixel=0
        button.Font=font
        button.TextSize=detailSize
        button.TextColor3=color
        button.Text="View Data"
        button.RichText=false
        button.Parent=p
        Corner(0,4,button)
        local body=label(p,details,detailSize)
        body.Name="NativeChartData"
        body.Visible=false
        button.Activated:Connect(function()
            body.Visible=not body.Visible
            button.Text=body.Visible and "Hide Data" or "View Data"
        end)
    end
    local function chart(p,d)
        local typ=d.chartType
        local values,labels=d.values,d.labels
        if typ=="horizontal-bar" then
            if not nums(values,1,32) then return false end
            local max=0; for _,v in ipairs(values) do if v<0 then return false end; max=math.max(max,v) end
            for i,v in ipairs(values) do
                local entry=frame(p,1,0,nil)
                entry.AutomaticSize=Enum.AutomaticSize.Y
                ListLayout(entry,0,4,"HLeft","VTop","SLayout","FillV")
                label(entry,(type(labels)=="table" and scalar(labels[i]) or tostring(i))..": "..scalar(v))
                local track=frame(entry,1,18,nil)
                local bar=rect(track,0,0,max>0 and v/max or 0,1,palette[1])
                Corner(0,2,bar)
            end
            return true
        elseif typ=="pie" then
            if not nums(values,1,12) then return false end
            local sum=0; for _,v in ipairs(values) do if v<0 then return false end; sum+=v end
            if sum<=0 or not finite(sum) then return false end
            local bounds,acc={},0
            for i,v in ipairs(values) do acc+=v/sum; bounds[i]=acc end
            bounds[#bounds]=1
            local pieRow=frame(p,1,148,nil)
            local holder=frame(pieRow,0,144,nil)
            holder.Size=UDim2.fromOffset(144,144)
            local resolution=64
            for y=0,resolution-1 do
                local run,start=nil,0
                local function finish(x)
                    if run and run>0 then rect(holder,start/resolution,y/resolution,(x-start)/resolution,1/resolution,palette[(run-1)%#palette+1]) end
                end
                for x=0,resolution do
                    local k=0
                    if x<resolution then
                        local dx,dy=(x+0.5)/resolution-0.5,(y+0.5)/resolution-0.5
                        if dx*dx+dy*dy<=0.25 then
                            local angle=(math.atan2(dy,dx)+math.pi)/(2*math.pi)
                            for i,b in ipairs(bounds) do if values[i]>0 and angle<=b then k=i; break end end
                        end
                    end
                    if k~=run then finish(x); run,start=k,x end
                end
            end
            local legendBox=frame(pieRow,1,0,nil)
            local legends={}
            for i,v in ipairs(values) do
                local legend=label(legendBox,(type(labels)=="table" and scalar(labels[i]) or tostring(i))..": "..scalar(v).." ("..string.format("%.1f%%",v/sum*100)..")",textSize)
                legend.TextColor3=palette[(i-1)%#palette+1]
                legend.AutomaticSize=Enum.AutomaticSize.None
                legends[#legends+1]=legend
            end
            local previous=-1
            local function arrangePie()
                local w=math.floor(pieRow.AbsoluteSize.X)
                if w<=0 or w==previous then return end
                previous=w
                local diameter=math.min(148,w)
                local horizontal=w>=340
                local lw=horizontal and (w-diameter-12) or w
                local y=0
                for _,legend in ipairs(legends) do
                    local h=math.max(detailSize+4,math.ceil(s.TextService:GetTextSize(legend.Text,legend.TextSize,font,Vector2.new(math.max(1,lw),10000)).Y)+2)
                    legend.Position=UDim2.fromOffset(0,y)
                    legend.Size=UDim2.fromOffset(lw,h)
                    y+=h+2
                end
                holder.Size=UDim2.fromOffset(diameter,diameter)
                holder.Position=UDim2.fromOffset(horizontal and 0 or math.floor((w-diameter)/2),horizontal and math.max(0,math.floor((y-diameter)/2)) or 0)
                legendBox.Position=UDim2.fromOffset(horizontal and diameter+12 or 0,horizontal and math.max(0,math.floor((diameter-y)/2)) or diameter+6)
                legendBox.Size=UDim2.fromOffset(lw,y)
                pieRow.Size=UDim2.new(1,0,0,horizontal and math.max(diameter,y) or diameter+6+y)
            end
            local conn=pieRow:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrangePie)
            pieRow.Destroying:Connect(function() conn:Disconnect() end)
            arrangePie()
            return true
        end
        local pts,low,high,xmin,xmax={},math.huge,-math.huge,math.huge,-math.huge
        if typ=="scatter" or typ=="candlestick" then
            local src=typ=="scatter" and d.points or d.ohlc
            if type(src)~="table" or #src<1 or #src>32 then return false end
            for i,v in ipairs(src) do
                if not nums(v,typ=="scatter" and 2 or 4,typ=="scatter" and 2 or 4) then return false end
                if typ=="scatter" then
                    pts[i]={x=v[1],y=v[2]}; xmin=math.min(xmin,v[1]); xmax=math.max(xmax,v[1]); low=math.min(low,v[2]); high=math.max(high,v[2])
                else
                    if v[2]<math.max(v[1],v[4]) or v[3]>math.min(v[1],v[4]) then return false end
                    pts[i]={x=i,o=v[1],h=v[2],l=v[3],y=v[4]}
                    low=math.min(low,v[3]); high=math.max(high,v[2])
                end
            end
        elseif typ=="bar" or typ=="line" then
            if not nums(values,1,32) then return false end
            for i,v in ipairs(values) do pts[i]={x=i,y=v}; low=math.min(low,v); high=math.max(high,v) end
            if typ=="bar" then low=math.min(low,0); high=math.max(high,0) end
        else return false end
        if typ~="scatter" then xmin,xmax=0.5,#pts+0.5 end
        if xmin==xmax then xmin-=1; xmax+=1 end
        if low==high then low-=1; high+=1 end
        local function niceRange(a,b)
            local rough=(b-a)/4
            if rough<=0 or not finite(rough) then return a,b,4 end
            local power=10^math.floor(math.log10(rough))
            if power<=0 or not finite(power) then return a,b,4 end
            local fraction=rough/power
            local step=(fraction<=1 and 1 or fraction<=2 and 2 or fraction<=2.5 and 2.5 or fraction<=5 and 5 or 10)*power
            if step<=0 or not finite(step) then return a,b,4 end
            local lo=math.floor(a/step)*step
            local hi=math.ceil(b/step)*step
            local n=math.floor((hi-lo)/step+0.5)
            if not finite(lo) or not finite(hi) or lo>a or hi<b or n<1 or n>8 then return a,b,4 end
            return lo,hi,n
        end
        local tickCount
        low,high,tickCount=niceRange(low,high)
        local chartHeight=154
        local axisLeft,axisRight=54,typ=="scatter" and 24 or 12
        local axes=frame(p,1,chartHeight+36,nil)
        local graph=frame(axes,1,chartHeight,nil)
        graph.Position=UDim2.fromOffset(axisLeft,8)
        graph.Size=UDim2.new(1,-axisLeft-axisRight,0,chartHeight)
        -- Line/scatter points are centered on true coordinates, including min/max.
        -- Allow their small radius outside the plot instead of clipping boundary points.
        graph.ClipsDescendants=typ~="scatter" and typ~="line"
        local function tick(v)
            if math.abs(v)>=1000000 or (v~=0 and math.abs(v)<0.01) then return string.format("%.2g",v) end
            return string.format("%.2f",v):gsub("0+$",""):gsub("%.$","")
        end
        for i=0,tickCount do
            rect(graph,0,math.min(i/tickCount,0.996),1,0.004,Color3.fromRGB(60,65,75))
            local yLabel=label(axes,tick(high-(high-low)*i/tickCount),axisSize)
            yLabel.AutomaticSize=Enum.AutomaticSize.None
            yLabel.TextWrapped=false
            yLabel.TextXAlignment=Enum.TextXAlignment.Right
            yLabel.TextYAlignment=Enum.TextYAlignment.Center
            yLabel.Size=UDim2.fromOffset(axisLeft-5,axisSize+4)
            yLabel.Position=UDim2.fromOffset(0,chartHeight*i/tickCount+8-math.floor((axisSize+4)/2))
        end
        local xTicks=frame(axes,1,26,nil)
        xTicks.Position=UDim2.fromOffset(axisLeft,chartHeight+9)
        xTicks.Size=UDim2.new(1,-axisLeft-axisRight,0,26)
        local count=typ=="scatter" and 5 or #pts
        local ticks={}
        for i=1,count do
            local caption=typ=="scatter" and tick(xmin+(xmax-xmin)*(i-1)/4)
                or (type(labels)=="table" and scalar(labels[i]) or tostring(i))
            local xLabel=label(xTicks,caption,axisSize)
            xLabel.AutomaticSize=Enum.AutomaticSize.None
            xLabel.TextWrapped=true
            xLabel.TextTruncate=Enum.TextTruncate.AtEnd
            xLabel.TextXAlignment=Enum.TextXAlignment.Center
            xLabel.Size=UDim2.new(1/count,0,0,26)
            xLabel.AnchorPoint=Vector2.new(0.5,0)
            xLabel.Position=UDim2.fromScale(typ=="scatter" and (i-1)/4 or (i-0.5)/count,0)
            ticks[i]=xLabel
        end
        local function layoutTicks()
            local width=xTicks.AbsoluteSize.X
            if width<=0 then return end
            local stride=math.max(1,math.ceil(count*55/width))
            for i,xLabel in ipairs(ticks) do
                xLabel.Visible=(i-1)%stride==0 or (i==count and count>1 and (count-1)%stride>=stride/2)
                xLabel.Size=UDim2.fromOffset(math.min(width,math.max(32,width/count*stride-3)),26)
            end
        end
        local tickConnection=xTicks:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTicks)
        xTicks.Destroying:Connect(function() tickConnection:Disconnect() end)
        layoutTicks()
        local function X(v) return (v-xmin)/(xmax-xmin) end
        local function Y(v) return 1-(v-low)/(high-low) end
        local prev
        for _,v in ipairs(pts) do
            local x,y=X(v.x),Y(v.y)
            if typ=="bar" then local z=Y(0); rect(graph,x-0.32/#pts,math.min(y,z),0.64/#pts,math.max(0.004,math.abs(y-z)),palette[1])
            elseif typ=="candlestick" then
                local col=v.y>=v.o and palette[2] or palette[5]
                rect(graph,x-0.003,Y(v.h),0.006,math.max(0.004,Y(v.l)-Y(v.h)),col)
                local open=Y(v.o); rect(graph,x-0.27/#pts,math.min(y,open),0.54/#pts,math.max(0.005,math.abs(y-open)),col)
            else
                if typ=="line" and prev then line(graph,prev[1],prev[2],x,y,palette[1]) end
                local diameter=typ=="scatter" and 7 or 5
                local dot=frame(graph,0,diameter,palette[1]); dot.Size=UDim2.fromOffset(diameter,diameter); dot.AnchorPoint=Vector2.new(0.5,0.5); dot.Position=UDim2.fromScale(x,y); Corner(1,0,dot)
                prev={x,y}
            end
        end
        -- Exact values remain in copy/plain fallback and can be expanded locally.
        chartDetails(p,d)
        return true
    end
    -- Group complete paragraphs first. Only icon-bearing paragraphs use manual
    -- wrapping; ordinary prose stays in one native TextLabel. Never size a word
    -- against a parent that has not completed its first layout pass.
    local paragraph={}
    local proseGroup=nil
    local function paragraphBlock()
        if not proseGroup then
            proseGroup=block()
            proseGroup.Name="NativeProseGroup"
            local layout=proseGroup:FindFirstChildOfClass("UIListLayout")
            layout.Padding=UDim.new(0,2)
        end
        local p=frame(proseGroup,1,0,nil)
        p.Name="NativeParagraph"
        p.AutomaticSize=Enum.AutomaticSize.Y
        ListLayout(p,0,2,"HLeft","VTop","SLayout","FillV")
        return p
    end
    local function mathFlow(host,items,display,baseSize,heading)
        local prepared=mathOptions.markdown and not display and loc.API.Markdown.mathRuns(items,heading) or items
        local engine=loc.API.NativeMath
        local disconnect
        local function paint(tint,size,useFont,budget)
            if not host.Parent then return end
            if disconnect then disconnect(); disconnect=nil end
            for _,child in ipairs(host:GetChildren()) do child:Destroy() end
            size+= (baseSize or textSize)-textSize
            local options={scope=budget,rich=mathOptions.rich,right=mathOptions.right}
            disconnect=engine.renderFlow(host,prepared,tint,size,useFont,options,display)
            if not disconnect then
                host.AutomaticSize=Enum.AutomaticSize.Y
                host.Size=UDim2.new(1,0,0,0)
                local plain=engine.fallbackText(items)
                local fallback=label(host,mathOptions.markdown and loc.API.Markdown.inline(plain,true) or plain,size)
                fallback.RichText=mathOptions.markdown==true
                fallback.Font=useFont; fallback.TextColor3=tint
                fallback.TextXAlignment=display and Enum.TextXAlignment.Center
                    or (options.right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left)
            end
        end
        paint(color,textSize,font,mathOptions.scope)
        if mathOptions.flows then mathOptions.flows[#mathOptions.flows+1]=paint end
    end
    local function renderParagraph(items)
        local hasMath=false
        for _,item in ipairs(items) do
            if item.kind=="math" then hasMath=true; break end
        end
        if hasMath then
            mathFlow(paragraphBlock(),items,false)
            return
        end
        local hasIcon=false
        local plain={}
        for _,item in ipairs(items) do
            if item.kind=="icon" then hasIcon=true; plain[#plain+1]="["..item.name.."]"
            else plain[#plain+1]=item.text end
        end
        local joined=table.concat(plain)
        if not joined:find("%S") then return end
        if not hasIcon then
            local display=joined
            if mathOptions.markdown then
                local pieces={}
                for _,item in ipairs(items) do
                    pieces[#pieces+1]=item.plain and loc.API.Markdown.escape(item.text)
                        or loc.API.Markdown.inline(item.text,true)
                end
                display=table.concat(pieces)
            end
            local prose=label(paragraphBlock(),display)
            prose.RichText=mathOptions.rich==true or mathOptions.markdown==true
            if mathOptions.right then prose.TextXAlignment=Enum.TextXAlignment.Right end
            return
        end
        local tokens={}
        local gap=false
        for _,item in ipairs(items) do
            if item.kind=="icon" then
                tokens[#tokens+1]={icon=item,gap=gap or #tokens>0}
                gap=true
            else
                local cursor=1
                for a,word,b in item.text:gmatch("()(%S+)()") do
                    if a>cursor then gap=true end
                    tokens[#tokens+1]={word=word,gap=gap}
                    gap=false; cursor=b
                    if #tokens>160 then break end
                end
                if cursor<=#item.text and item.text:sub(cursor):find("%s") then gap=true end
            end
            if #tokens>160 then
                label(paragraphBlock(),joined)
                return
            end
        end
        local host=paragraphBlock()
        local oldLayout=host:FindFirstChildOfClass("UIListLayout")
        if oldLayout then oldLayout:Destroy() end
        host.AutomaticSize=Enum.AutomaticSize.None
        local rowHeight=math.ceil(s.TextService:GetTextSize("Ag",textSize,font,Vector2.new(10000,1000)).Y)+3
        local space=math.max(2,s.TextService:GetTextSize("A A",textSize,font,Vector2.new(10000,1000)).X-s.TextService:GetTextSize("AA",textSize,font,Vector2.new(10000,1000)).X)
        for _,token in ipairs(tokens) do
            if token.icon then
                local item=token.icon
                local icon=Instance.new("ImageLabel")
                serial+=1; icon.LayoutOrder=serial
                icon.Name="InlineIcon"; icon.BackgroundTransparency=1
                icon.Image=loc.ResolveArcsenIcon(item.name) or loc.ResolveArcsenIcon("info") or ""
                icon.ImageColor3=item.hex and (loc.API.HexToColor("#"..item.hex) or color) or color
                icon.ScaleType=Enum.ScaleType.Fit; icon.Parent=host
                token.object=icon; token.width=textSize+2
            else
                local o=label(host,token.word)
                o.AutomaticSize=Enum.AutomaticSize.None
                o.TextWrapped=false; o.TextYAlignment=Enum.TextYAlignment.Center
                token.object=o
                token.width=math.ceil(s.TextService:GetTextSize(token.word,textSize,o.Font,Vector2.new(100000,1000)).X)+1
            end
        end
        local lastWidth=-1
        local function reflow()
            local width=math.floor(loc.API.LayoutUnits.width(host))
            if width<=0 or width==lastWidth then return end
            lastWidth=width
            local x,y,h=0,0,rowHeight
            for _,token in ipairs(tokens) do
                local w=math.min(width,token.width)
                local pad=(x>0 and token.gap) and space or 0
                if x>0 and x+pad+w>width then x=0; y+=h; h=rowHeight; pad=0 end
                local th=rowHeight
                local o=token.object
                if token.icon then
                    o.Position=UDim2.fromOffset(x+pad,y+math.floor((rowHeight-token.width)/2))
                    o.Size=UDim2.fromOffset(w,token.width)
                else
                    local wrap=token.width>width
                    o.TextWrapped=wrap
                    if wrap then
                        th=math.max(rowHeight,math.ceil(s.TextService:GetTextSize(token.word,textSize,o.Font,Vector2.new(math.max(1,width-3),100000)).Y)+4)
                    end
                    o.Position=UDim2.fromOffset(x+pad,y)
                    o.Size=UDim2.fromOffset(w,th)
                end
                h=math.max(h,th); x+=pad+w
            end
            host.Size=UDim2.new(1,0,0,y+h)
        end
        local conn=host:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
        host.Destroying:Connect(function() conn:Disconnect() end)
        reflow()
    end
    local function flushParagraph()
        if #paragraph>0 then renderParagraph(paragraph); paragraph={} end
    end
    local pendingStats={}
    local function flushStats()
        if #pendingStats==0 then return end
        local host=block()
        local layout=host:FindFirstChildOfClass("UIListLayout")
        if layout then layout:Destroy() end
        host.AutomaticSize=Enum.AutomaticSize.None
        local cards={}
        for _,d in ipairs(pendingStats) do
            local c=frame(host,1,0,nil)
            local title=label(c,scalar(d.label),textSize)
            local value=label(c,scalar(d.value),textSize+8)
            title.AutomaticSize=Enum.AutomaticSize.None
            value.AutomaticSize=Enum.AutomaticSize.None
            cards[#cards+1]={card=c,title=title,value=value}
        end
        pendingStats={}
        local previous=-1
        local function arrangeStats()
            local w=math.floor(loc.API.LayoutUnits.width(host))
            if w<=0 or w==previous then return end
            previous=w
            local cols=math.min(#cards,3,math.max(1,math.floor((w+8)/138)))
            local cw=math.max(1,math.floor((w-(cols-1)*8)/cols))
            local y=0
            for start=1,#cards,cols do
                local height=0
                for i=start,math.min(#cards,start+cols-1) do
                    local item=cards[i]
                    local th=math.max(detailSize+3,math.ceil(s.TextService:GetTextSize(item.title.Text,item.title.TextSize,font,Vector2.new(cw,10000)).Y)+2)
                    local vh=math.max(textSize+10,math.ceil(s.TextService:GetTextSize(item.value.Text,textSize+8,font,Vector2.new(cw,10000)).Y)+2)
                    item.title.Size=UDim2.fromOffset(cw,th)
                    item.value.Position=UDim2.fromOffset(0,th)
                    item.value.Size=UDim2.fromOffset(cw,vh)
                    item.card.Position=UDim2.fromOffset((i-start)*(cw+8),y)
                    item.card.Size=UDim2.fromOffset(cw,th+vh)
                    height=math.max(height,th+vh)
                end
                y+=height+4
            end
            host.Size=UDim2.new(1,0,0,math.max(0,y-4))
        end
        local conn=host:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrangeStats)
        host.Destroying:Connect(function() conn:Disconnect() end)
        arrangeStats()
    end
    local function safeMount(parent,index,kind,build,...)
        local ok,result=pcall(build,parent,...)
        if ok then return result end
        for _,child in ipairs(parent:GetChildren()) do
            if not child:IsA("UIListLayout") then child:Destroy() end
        end
        local failure={path="$",code="RENDER_ERROR",reason="This component could not be displayed. The rest of the response was kept."}
        local trace=loc.API.GenerationTrace
        if trace then trace.record(nil,"Rendering",trace.issue("Rendering",failure.code,failure.path,"A Native component that can mount in this client",nil)) end
        label(parent,loc.API.NativeDiagnosticText("Rendering",index,kind,failure),detailSize)
        return false
    end
    local warnedMath=false
    local function mathWarning(host,code)
        if warnedMath then return end
        warnedMath=true
        local level=(loc.API.ChatPreferences or {}).ErrorDetail
        local summary="Some math is shown as LaTeX. Check the syntax and supported commands."
        if level~="Simple" then summary..=" · "..code end
        label(host,summary,detailSize)
    end
    for _,part in ipairs(parts) do
        if part.kind=="math-warning" then
            flushStats()
            flushParagraph()
            proseGroup=nil
            mathWarning(block(),part.code)
        elseif part.kind=="block" and part.data.type=="stat" and scalar(part.data.title)=="" then
            flushParagraph()
            proseGroup=nil
            pendingStats[#pendingStats+1]=part.data
        elseif part.kind=="markdown" then
            flushStats()
            flushParagraph()
            proseGroup=nil
            local data=part.data
            local host=block()
            if data.kind=="rule" then
                frame(host,1,1,color)
            elseif data.kind=="fence" then
                safeMount(host,nil,"code-block",loc.API.ContentPreview.mount,loc.API.ContentPreview.fromFence(data),color,textSize,label)
            else
                local value=(data.kind=="quote" and "│  " or data.kind=="list" and string.rep(" ",data.level)..data.prefix or "")..data.text
                local size=textSize+(data.kind=="heading" and math.max(1,8-data.level) or 0)
                local items,hasMath,issue
                local engine=loc.API.NativeMath
                if engine.enabled(loc.API.ChatPreferences) then
                    items,hasMath,issue=engine.prepare({{kind="text",text=value}})
                end
                if hasMath then
                    mathOptions.scope=mathOptions.scope or engine.newRenderScope()
                    mathFlow(host,items,false,size,data.kind=="heading")
                else
                    local formatted=loc.API.Markdown.inline(value,true)
                    local caption=label(host,data.kind=="heading" and "<b>"..formatted.."</b>" or formatted,size)
                    caption.RichText=true
                end
                if issue then mathWarning(block(),issue.code) end
            end
        elseif part.kind=="math" then
            flushStats()
            if part.display then
                flushParagraph()
                proseGroup=nil
                mathFlow(block(),{part},true)
            else
                paragraph[#paragraph+1]=part
            end
        elseif part.kind=="text" and part.atomic then
            if part.text:find("%S") then flushStats() end
            paragraph[#paragraph+1]=part
        elseif part.kind=="text" then
            if part.text:find("%S") then flushStats() end
            local first=1
            while true do
                local e=part.text:find("\n",first,true)
                local segment=part.text:sub(first,e and e-1 or #part.text)
                if segment~="" then paragraph[#paragraph+1]={kind="text",text=segment} end
                if not e then break end
                flushParagraph(); first=e+1
            end
        elseif part.kind=="icon" then
            flushStats()
            paragraph[#paragraph+1]=part
        else
            flushStats()
            flushParagraph()
            proseGroup=nil
            local d=part.data; local p=block(); local success=true
            if d.type~="code-block" and scalar(d.title)~="" then label(p,scalar(d.title),textSize+2) end
            if d.type=="code-block" then
                safeMount(p,part.index,d.type,loc.API.ContentPreview.mount,d,color,textSize,label)
            elseif d.type=="divider" then frame(p,1,1,color)
            elseif d.type=="heading" then label(p,scalar(d.text),textSize+4)
            elseif d.type=="stat" then label(p,scalar(d.label)); label(p,scalar(d.value),textSize+8)
            elseif d.type=="progress" and finite(d.value) and d.value>=0 and d.value<=100 then
                label(p,scalar(d.label).." "..scalar(d.value).."%")
                local track=frame(p,1,8,Color3.fromRGB(45,45,55)); rect(track,0,0,d.value/100,1,palette[1])
            elseif d.type=="image" then
                local id=scalar(d.assetId)
                if id:match("^%d+$") and #id<=20 then
                    local img=Instance.new("ImageLabel"); img.Size=UDim2.new(1,0,0,150)
                    img.BackgroundTransparency=1; img.ScaleType=Enum.ScaleType.Fit
                    serial+=1; img.LayoutOrder=serial
                    img.Image="rbxassetid://"..id; img.Parent=p
                    if scalar(d.caption)~="" then label(p,scalar(d.caption)) end
                else success=false end
            elseif d.type=="table" then
                local headers,rows=d.headers,d.rows
                local function array(t,limit)
                    if type(t)~="table" or #t>limit then return false end
                    for k in pairs(t) do
                        if type(k)~="number" or k%1~=0 or k<1 or k>#t then return false end
                    end
                    for i=1,#t do if t[i]==nil then return false end end
                    return true
                end
                local valid=array(headers,6) and #headers>0 and array(rows,20)
                if valid then
                    for _,header in ipairs(headers) do
                        if type(header)~="string" or not header:find("%S") or #header>4000 then valid=false; break end
                    end
                end
                if valid then
                    for _,row in ipairs(rows) do
                        if not array(row,#headers) or #row~=#headers then valid=false; break end
                        for _,value in ipairs(row) do
                            local kind=type(value)
                            if not (kind=="boolean" or finite(value) or loc.API.NativeSchema.colorCell(value) or (kind=="string" and #value<=4000)) then valid=false; break end
                        end
                        if not valid then break end
                    end
                end
                if not valid then
                    label(p,"[Table unavailable: expected scalar rows matching headers]",detailSize)
                    success=false
                else
                    local rowsBox=frame(p,1,0,nil)
                    rowsBox.AutomaticSize=Enum.AutomaticSize.Y
                    ListLayout(rowsBox,0,2,"HLeft","VTop","SLayout","FillV")
                    local function tableRow(values,header)
                        local r=frame(rowsBox,1,0,Color3.fromRGB(header and 65 or 35,header and 70 or 40,header and 85 or 50))
                        r.BackgroundTransparency=header and 0.35 or 0.7
                        local cells={}
                        for i=1,#headers do
                            local cell=label(r,"",textSize)
                            displayCell(cell,values[i],"")
                            cell.AutomaticSize=Enum.AutomaticSize.None
                            cell.Size=UDim2.new(1/#headers,-12,0,20)
                            cell.Position=UDim2.new((i-1)/#headers,6,0,6)
                            cells[i]=cell
                        end
                        local previous=-1
                        local function sizeRow()
                            local w=math.floor(r.AbsoluteSize.X)
                            if w<=0 or w==previous then return end
                            previous=w
                            local cellWidth=math.max(1,math.floor(w/#headers)-12)
                            local h=textSize+6
                            for _,cell in ipairs(cells) do
                                local bounds=s.TextService:GetTextSize(cell.Text,textSize,cell.Font,Vector2.new(cellWidth,100000))
                                h=math.max(h,math.ceil(bounds.Y)+4)
                            end
                            for _,cell in ipairs(cells) do cell.Size=UDim2.new(1/#headers,-12,0,h) end
                            r.Size=UDim2.new(1,0,0,h+12)
                        end
                        local conn=r:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeRow)
                        r.Destroying:Connect(function() conn:Disconnect() end)
                        sizeRow()
                    end
                    tableRow(headers,true)
                    for _,row in ipairs(rows) do tableRow(row,false) end
                end
            elseif d.type=="chart" then success=(not policy or policy.enabled("Charts")) and safeMount(p,part.index,d.type,chart,d)
            elseif d.type=="interactive-table" then
                if not part.validated and not loc.API.NativeSchema.validateTable(d,false) then success=false
                else
                    local host=frame(p,1,0,nil)
                    host.AutomaticSize=Enum.AutomaticSize.Y
                    ListLayout(host,0,4,"HLeft","VTop","SLayout","FillV")
                    if not pcall(interactiveTable,host,d) then
                        host:Destroy()
                        label(p,loc.API.NativeDiagnosticText("Rendering",part.index,d.type,{
                            path="$",code="RENDER_ERROR",reason="Table rendering failed. Showing text data."
                        }),detailSize)
                        success=false
                    end
                end
            elseif d.type=="interactive-panel" then
                local host=frame(p,1,0,nil)
                host.AutomaticSize=Enum.AutomaticSize.Y
                ListLayout(host,0,4,"HLeft","VTop","SLayout","FillV")
                local ok,rendered=pcall(interactivePanel,host,d,part.panel)
                if not ok or rendered~=true then
                    host:Destroy()
                    if not ok then
                        local trace=loc.API.GenerationTrace
                        if trace then trace.record(nil,"Rendering",trace.issue("Rendering","NATIVE_PANEL_MOUNT","native.layout","A panel that can mount in this client",nil)) end
                        label(p,loc.API.NativeDiagnosticText("Rendering",part.index,d.type,{
                            path="$",code="RENDER_ERROR",reason="Panel rendering failed. Showing initial values."
                        }),detailSize)
                    end
                    success=false
                end
            elseif d.type=="numeric-demo" then
                local demoHost=frame(p,1,0,nil)
                demoHost.AutomaticSize=Enum.AutomaticSize.Y
                ListLayout(demoHost,0,4,"HLeft","VTop","SLayout","FillV")
                local ok,rendered=pcall(numericDemo,demoHost,d,part.validated)
                if not ok or rendered~=true then
                    demoHost:Destroy()
                    if not ok then
                        label(p,loc.API.NativeDiagnosticText("Rendering",part.index,d.type,{
                            path="$",code="RENDER_ERROR",reason="Numeric demo rendering failed. Showing the initial value."
                        }),detailSize)
                    end
                    success=false
                end
            else success=false end
            if not success then label(p,loc.API.NativeResponsePlain({part})) end
        end
    end
    flushStats()
    flushParagraph()
    if policy then policy.record(root,started) end
    return root
end

-- Explicit, isolated RC124 native acceptance fixtures; no provider or arbitrary
-- descriptor-input route is enabled. These use the existing panel validator/renderer.
loc.API.RC124IllustrationFixture=function(key)
    if key=="QA:illustration" or key=="QA:illustration-multi" then
        local mountain={type="illustration",label="Mountain sunset",viewBox={480,260},shapes={
            {type="gradient",x=0,y=0,width=480,height=260,fill={38,55,104},endColor={238,126,110}},
            {type="circle",x=310,y=46,width=70,height=70,fill={255,211,144},layer=2},
            {type="triangle",points={{0,260},{160,90},{350,260}},fill={72,76,105},layer=3},
            {type="triangle",points={{170,260},{330,120},{480,260}},fill={43,47,77},layer=4}}}
        local children={mountain}
        if key=="QA:illustration-multi" then
            children[2]={type="illustration",label="Moon over waves",viewBox={240,120},shapes={
                {type="circle",x=92,y=18,width=56,height=56,fill={252,191,80}},
                {type="polyline",points={{10,104},{65,88},{120,104},{175,88},{230,104}},stroke={93,189,239},strokeWidth=4}}}
        end
        return {type="interactive-panel",title="RC.1.2.4 illustration fixture",states={},layout={type="group",children=children}}
    elseif key=="QA:illustration-reactive" or key=="QA:illustration-animation" then
        local descriptor={type="interactive-panel",title="RC.1.2.4 reactive illustration",states={
            {id="size",kind="number",value=20,min=10,max=120,step=10},
            {id="play",kind="boolean",value=false}},
            animations={{bind="size",playBind="play",from=20,to=100,duration=2,loop=true,easing="smooth"}},
            layout={type="group",children={{type="checkbox",bind="play",label="Animate"},
                {type="stat",bind="size",label="Width"},
                {type="illustration",label="Resizable block",viewBox={200,100},shapes={
                    {type="rectangle",x=10,y=20,width=20,height=30,fill={100,180,255},
                        bindings={width="size"},onActivate={op="increment",bind="size"}}}},
                {type="button",op="reset-all",label="Reset"}}}}
        if key=="QA:illustration-animation" then
            -- Do not expose the width statistic in this case: only the open
            -- illustration consumes the animated value, so closing pauses it.
            table.remove(descriptor.layout.children,2)
            descriptor.title="RC.1.2.4 private illustration animation"
        end
        return descriptor
    elseif key=="QA:illustration-invalid" then
        -- Deliberately invalid bounded descriptor; the production schema must reject it.
        return {type="interactive-panel",title="RC.1.2.4 invalid fixture",states={},layout={type="group",children={
            {type="illustration",label="Invalid bounds",viewBox={0,120},shapes={{type="circle",x=0,y=0,width=30,height=30}}}}}}
    end
end

loc.API.RC124AcceptanceReply=function(chat,userIndex,key)
    if loc.API.RC124IllustrationFixture(key) then
        return "[Local Fixture] RC.1.2.4 illustration acceptance test. No generated or external content.",key
    end
    if key=="QA:attachment-safety" then
        -- Fixed synthetic inputs only. Never scan the user's files, log sample
        -- values, expose detection rules, or grant attachment/upload access.
        local check=loc.API.AttachmentFiles and loc.API.AttachmentFiles.checkData
        if not check then return "[Local Fixture] Attachment data validation unavailable." end
        local benign=check("text","text/plain","Synthetic educational note: keep credentials private and use authorized settings.")
        local blocked=not check("text","text/plain","password=".."synthetic-QA-value")
        return "[Local Fixture] Attachment safety: benign "..(benign and "PASS" or "FAIL")
            .."; synthetic credential denial "..(blocked and "PASS" or "FAIL")..". No file access or transfer."
    elseif key=="QA:continuity" then
        local state=loc.API.Workspace.sessionContinuity(chat,userIndex)
        return "[Local Fixture] Session continuity: "..state..". No live inference or cross-chat retrieval."
    elseif key=="QA:image-grounding" then
        local intent=loc.API.BuildImageQueryIntent("Find a photo of mountain sunset")
        local good={title="Mountain sunset",url="https://example.invalid/known.png"}
        local wrong={title="City sunset",url="https://example.invalid/wrong.png"}
        local selected=loc.API.FilterRetrievedImageSources({{imageSources={wrong.url,good.url}}},{wrong,good},intent or {})
        local pass=#selected==1 and selected[1].result==good
        return "[Local Fixture] Image metadata grounding: "..(pass and "PASS" or "FAIL")..". Synthetic data only; no retrieved or displayed image."
    end
end

loc.API.GenerateResponse = function(chatID, userIndex, workspaceRetry, manualRetry)
    chatID = tostring(chatID)
    local chat = loc.API.ChatData[chatID]
    if not chat or chat.Busy or loc.API.PolicyReadOnly then return false end
    if loc.API.NativeFixture then
        -- Fixed local data only: no provider, tools, execution or historical context.
        if workspaceRetry or not loc.API.NativeFixture.authorized() then return false end
        local user=chat.Messages[userIndex]
        if not user or user.role~="user" or userIndex~=#chat.Messages then return false end
        chat.RequestGenerationId=(tonumber(chat.RequestGenerationId) or 0)+1
        chat.Busy=true
        local fixtureKey
        local ok,text=pcall(function()
            local acceptance,illustrationKey=loc.API.RC124AcceptanceReply(chat,userIndex,user.text)
            if acceptance then fixtureKey=illustrationKey; return acceptance end
            -- Authorized offline host: identify image requests without reaching
            -- the legacy retrieval worker or substituting generated artwork.
            local intent,subject=loc.API.ResolveImageRequest(chat,userIndex,user.text)
            if intent=="correction" and not subject then
                return "[Local Fixture] Please specify the image subject. Image retrieval is unavailable in this offline QA session. No image search was performed."
            end
            if intent=="retrieval" or intent=="correction" or (intent=="none" and loc.API.ShouldSearchImages(user.text)) then
                return "[Local Fixture] Image retrieval is unavailable in this offline QA session. No image search was performed."
            end
            return loc.API.NativeFixture.reply(user.text)
        end)
        if not ok or type(text)~="string" then
            chat.Busy=false
            user.canRetry=true
            user.requestError="Local Fixture response unavailable"
            return false
        end
        table.insert(chat.Messages,{role="assistant",text=text,timestamp=os.time(),rc124IllustrationFixture=fixtureKey})
        chat.Busy=false
        user.canRetry=nil
        user.requestError=nil
        loc.API.Workspace.promoteDraft(chatID,chat)
        loc.API.RenderChat(chatID,true)
        return true
    end
    return false
end
loc.API.SendMessage = function(rawText)
    if loc.API.PolicyReadOnly == true then return false, "Policy restricted" end
    local fixture=loc.API.NativeFixture
    if fixture and not fixture.authorized() then return false end
    loc.API.UserText = tostring(rawText or "")
    if fixture then
        local valid=loc.API.Workspace.clean(loc.API.UserText,8192,true)
        if not valid or valid=="" or #loc.API.PendingInputFiles>0 then
            ding("Local Fixture: enter 1–8192 UTF-8 bytes without attachments.")
            return false
        end
        local active=loc.API.ActiveChatID and loc.API.ChatData[tostring(loc.API.ActiveChatID)]
        if active and #active.Messages>=150 then ding("Session history limit reached (150)"); return false end
    end
    loc.API.PendingCount = #loc.API.PendingInputFiles
    if loc.API.PendingCount > loc.API.MaxAttachmentsPerRequest then
        meg("You can attach up to 3 files per request.", nil, "Center", true, 255, 180, 80)
        return
    end
    if not loc.API.UserText:match("%S") and loc.API.PendingCount == 0 then return end
    if not fixture and (type(loc.API.Active.APIKey) ~= "string" or not loc.API.Active.APIKey:match("%S")) then
        meg("API is not configured. Open API Settings and add your API key first.", nil, "Center", true, 255, 100, 100)
        return
    end
    if not fixture and not loc.API.ProviderByModel[loc.API.Active.Model] then
        meg("Please select a valid API model first.", nil, "Center", true, 255, 100, 100)
        return
    end
    loc.API.QuotaUsed = fixture and 0 or loc.API.PruneAttachmentQuota()
    local active=loc.API.ChatData[tostring(loc.API.ActiveChatID or "")]
    local alreadyCharged=active and active.IsDraft
        and loc.API.Workspace.sameDraftAttachments(active.Messages[1],loc.API.PendingInputFiles)
    if not alreadyCharged and loc.API.QuotaUsed + loc.API.PendingCount > loc.API.AttachmentQuotaLimit then
        loc.API.QuotaAvailable = math.max(0, loc.API.AttachmentQuotaLimit - loc.API.QuotaUsed)
        meg("Attachment quota reached: " .. tostring(loc.API.QuotaUsed) .. "/15 attachments in the last 30 minutes. Available now: " .. tostring(loc.API.QuotaAvailable) .. ". Remove some attachments or wait for the quota window to roll forward.", nil, "Center", true, 255, 180, 80)
        return
    end
    if not loc.API.ActiveChatID or not loc.API.ChatData[tostring(loc.API.ActiveChatID)] then
        loc.API.NewChatID = loc.API.CreateChat(loc.API.UserText)
    else
        loc.API.NewChatID = tostring(loc.API.ActiveChatID)
    end
    if not loc.API.NewChatID then ding("Unable to create another chat in this session."); return false end
    if loc.API.ChatData[loc.API.NewChatID].Busy then
        meg("Wait until Arcsen finishes the current response in this chat.", nil, "Center", true, 255, 200, 80)
        return
    end

    loc.API.MessageAttachments = {}
    loc.API.AttachmentPrompt = fixture and "" or loc.API.ComposeAttachmentPrompt(loc.API.PendingInputFiles)
    for _, pendingFile in ipairs(loc.API.PendingInputFiles) do
        table.insert(loc.API.MessageAttachments, {
            name = tostring(pendingFile.name or "Unknown"),
            path = tostring(pendingFile.path or ""),
            kind = tostring(pendingFile.kind or select(1, loc.API.GetAttachmentInfo(pendingFile.path or pendingFile.name)) or "text"),
            mimeType = tostring(pendingFile.mimeType or select(2, loc.API.GetAttachmentInfo(pendingFile.path or pendingFile.name)) or "text/plain"),
            readOnly = pendingFile.readOnly == true
        })
    end
    loc.API.NewUserMessage = {
        role = "user",
        timestamp = os.time(),
        text = loc.API.UserText,
        attachmentPrompt = loc.API.AttachmentPrompt,
        attachments = loc.API.MessageAttachments,
        richText = loc.API.ChatPreferences.UserRichText == true,
        inputFormats = loc.API.ComposerEditor.submitted(loc.API.UserText),
        isSyn = false,
        likedByUser = false,
        likedByAI = false,
        attachmentCount = loc.API.PendingCount,
        attachmentQuotaCharged = alreadyCharged==true
    }
    if type(loc.API.MaybeDisplayTime) == "function" then
        loc.API.MaybeDisplayTime(loc.API.NewChatID)
    end
    local draft = loc.API.ChatData[loc.API.NewChatID]
    local first=loc.API.Workspace.recordSubmission(draft,loc.API.NewUserMessage,loc.API.PendingInputFiles)
    if first and type(loc.RecordMessageForCounter) == "function" then
        loc.RecordMessageForCounter("user")
    end
    local sentChatID = loc.API.NewChatID
    local sentIndex = #draft.Messages
    if fixture then draft.Draft=""; draft.DraftStyle=nil end
    if loc.API.AttachmentPicker then loc.API.AttachmentPicker.close() end
    loc.API.ActiveChatID = sentChatID
    loc.API.Workspace.refreshWelcome()
    loc.API.RestoringDraft=true
    loc.API.ComposerEditor.reset()
    loc.API.PendingInputFiles = {}
    loc.API.RefreshPendingAttachmentUI()
    loc.API.RestoringDraft=false
    -- GenerateResponse reserves Busy before persistence/rendering can yield.
    -- Its preparation already saves and renders the current chat.
    if not loc.API.GenerateResponse(sentChatID, sentIndex) then
        loc.API.Workspace.restoreDraft(sentChatID,draft)
        if loc.API.ActiveChatID==sentChatID and loc.API.LastRenderedChatID~=sentChatID then loc.API.RenderChat(sentChatID,true) end
    end
end

-- Initial QA bindings. No persisted history, historical memory transfer or live provider.
-- Keep original local state and original constructor functions above.
w.personal={WelcomeAnimation=false,DynamicGreeting=true,DynamicSubtitle=true}
loc.IsArcsenChatOpen=function() return gpt.Visible and gpt.Position.Y.Scale<.95 end
-- Original data-only redaction is retained for fixed synthetic attachment QA.
w.stopWatchdog=function() end
api.RefreshPendingAttachmentUI=function()
    c_attach.Visible=false
end
local statusLabel=Instance.new("TextLabel")
statusLabel.Name="FixtureStatus"
statusLabel.Text="Local Fixture · offline"
statusLabel.TextColor3=Color3.fromRGB(200,230,255)
statusLabel.BackgroundTransparency=1
statusLabel.TextSize=12
statusLabel.Size=UDim2.new(1,0,0,19)
statusLabel.Parent=c_options
statusLabel.LayoutOrder=1
local clear=Instance.new("TextButton")
clear.Name="ClearInput"
clear.Text="Clear Input"
clear.Size=UDim2.new(1,-8,0,30)
clear.TextColor3=Color3.new(1,1,1)
clear.BackgroundColor3=Color3.fromRGB(65,65,65)
clear.Parent=c_options
clear.LayoutOrder=2
Corner(0,5,clear)
clear.Activated:Connect(function() if check() then api.ComposerEditor.reset("") end end)
local note=Instance.new("TextLabel")
note.Name="FixtureLimitations"
note.Text="Clipboard, attachments and live provider unavailable during initial QA."
note.TextWrapped=true
note.TextColor3=Color3.new(1,1,1)
note.BackgroundTransparency=1
note.TextSize=12
note.Size=UDim2.new(1,-8,0,48)
note.Parent=c_options
note.LayoutOrder=3

-- Original settings navigation and category constructors. Only controls actually
-- connected in this cycle are enabled. Deferred features cannot make external calls.
local function settingsRow(parent,name,caption,order)
    local text=Instance.new("TextLabel")
    text.Name=name
    text.Size=UDim2.new(1,-8,0,40)
    text.TextWrapped=true
    text.TextSize=13
    text.TextColor3=Color3.new(1,1,1)
    text.BackgroundTransparency=1
    text.Text=caption
    text.LayoutOrder=order or 1
    text.Parent=parent
    return text
end
local sections={
    {"API","API Settings",80,200,255,"Provider: Local Fixture · Live requests disabled"},
    {"ChatSettings","Chat Settings",100,190,255,"Adaptive multiline composer enabled"},
    {"NativeRendering","Intelligent and Native UI",130,197,247,"RC.1.2.4 fixed illustration fixture only; general Intelligent UI and Math remain deferred"},
    {"Personalization","Personalization",145,185,255,"Original Welcome enabled · Mascot and Pet not integrated in this cycle"},
    {"Memory","Memory Summary",160,140,255,"Historical context transfer disabled · no authorization requested"},
    {"WorkspaceHistory","Chat History",130,190,255,"Session-only history · no persistent storage"},
    {"SavedResponses","Saved Responses",235,190,120,"Deferred in initial QA"},
    {"WorkspaceUsage","Context and Token Usage",155,210,165,"Local Fixture · no billable usage"},
    {"AllowAI","Allow AI",255,175,85,"External capabilities unavailable"},
    {"ArcsenSandbox","Arcsen's sandbox permission",130,175,240,"Code execution disabled"},
    {"AllowAIFileDownloads","Allow AI File Downloads",100,190,255,"File access and transfer disabled"},
    {"Commands","Command (0)",100,185,255,"Commands disabled in this cycle"},
    {"Updates","Change Logs / Update",255,170,90,"RC.1.2.3 · Initial Native QA"},
    {"ArcScriptCenter","ArcScript Center",130,190,255,"No ESLogin integration or account changes"},
}
for _,item in ipairs(sections) do
    addset(item[1],item[2],item[3],item[4],item[5],function(frame)
        ListLayout(frame,0,4,"HCenter","VTop","SLayout","FillV")
        local row=settingsRow(frame,"InitialQA",item[6],1)
        loc.SettingsIndex.register(loc.SettingsIndex.categoryFor(frame),row,row,item[1],nil)
        if item[1]=="ChatSettings" then
            local toggle=Instance.new("TextButton")
            toggle.Name="UserRichText"
            toggle.Text="Allow User message use RichText: Off"
            toggle.Size=UDim2.new(1,-8,0,34)
            toggle.TextWrapped=true
            toggle.TextSize=12
            toggle.TextColor3=Color3.new(1,1,1)
            toggle.BackgroundColor3=Color3.fromRGB(65,65,65)
            toggle.LayoutOrder=2
            toggle.Parent=frame
            toggle.Activated:Connect(function()
                if not check() then return end
                api.ChatPreferences.UserRichText=not api.ChatPreferences.UserRichText
                toggle.Text="Allow User message use RichText: "..(api.ChatPreferences.UserRichText and "On" or "Off")
                api.ComposerEditor.refresh()
            end)
            loc.SettingsIndex.register(loc.SettingsIndex.categoryFor(frame),toggle,toggle,"UserRichText",nil)
        end
    end)
end
local nextId=0
local welcomeDraft,welcomeStyle="",nil
local switching=false
local function saveDraft()
    if switching or api.RestoringDraft then return end
    local record=api.ActiveChatID and api.ChatData[api.ActiveChatID]
    local snapshot=api.ComposerEditor.snapshot()
    if record then record.Draft=c_box.Text;record.DraftStyle=snapshot
    else welcomeDraft=c_box.Text;welcomeStyle=snapshot end
end
api.NativeFixture={
    authorized=check,
    nextID=function()
        if nextId>=30 then return nil end
        nextId+=1
        welcomeDraft,welcomeStyle="",nil
        return tostring(nextId)
    end,
    beforeRender=function(id)
        switching=true
    end,
    afterRender=function(id)
        local record=id and api.ChatData[id]
        local style=record and record.DraftStyle or (not record and welcomeStyle)
        local text=record and (record.Draft or "") or welcomeDraft
        api.ComposerEditor.reset(text,style and style.runs,style and style.pending,style and style.cursor,style and style.anchor)
        switching=false
    end,
    reply=function(text)
        if text=="QA:ping" then return "[Local Fixture] PONG" end
        return "[Local Fixture] Message received. This response is deterministic; no external AI request was made."
    end
}
c_box:GetPropertyChangedSignal("Text"):Connect(saveDraft)
c_b_send.Activated:Connect(function()
    if not check() or oset then return end
    api.SendMessage(c_box.Text)
    saveDraft()
end)
new.Activated:Connect(function()
    if not check() then return end
    api.RenderChat(nil)
end)
connect(vAI.Activated,function()
    if not check() then return end
    if loc.IsArcsenChatOpen() then
        saveDraft()
        c_box:ReleaseFocus(false)
        loc.CloseComposerMore()
        api.ComposerEditor.close()
        loc.SettingsIndex.window(false)
        if api.ChatScroll then api.ChatScroll.cancel() end
        gpt.Position=UDim2.new(.1,0,1,0)
        gpt.Visible=false
    else
        gpt.Visible=true
        gpt.Position=UDim2.new(.1,0,.22,0)
        loc.SettingsIndex.window(true)
        loc.ComposerLayout.queue()
    end
    w.refreshWelcome()
end)
-- Preserve the authored parent. UIScale and background style inherit from host.
-- This initial scope does not install a new theme system.
gpt.Visible=false
loc.ComposerLayout.queue()
w.refreshWelcome()
end -- mount
local ok,err=pcall(mount)
if not ok then
    -- Never include user content, private configuration or provider diagnostics.
    warn("[Arcsen] Native mount failed. Inspect the authorized host hierarchy and QA diagnostics.")
    stop("QA_START_FAILED","Failed")
    return
end
ownedRoots=gpt:GetChildren()
local wired=pcall(function()
    connect(player:GetAttributeChangedSignal("ArcsenPrivateQAAuthorized"),check)
    for _,key in ipairs({"PrivateQAApproved","NativeArcsenHost","ProviderMode"}) do
        connect(root:GetAttributeChangedSignal(key),check)
    end
    for _,obj in ipairs({entry,root,Menu,gpt,top,holder,vAI,player}) do
        connect(obj.AncestryChanged,check)
        connect(obj.Destroying,function() stop("QA_SESSION_ENDED") end)
    end
end)
if not wired then stop("QA_STARTUP_WIRING_FAILED","Failed");return end
if check() then report("Ready","QA_READY",testerStatus(),hostStatus(false)) end
