-- Arcsen RC.1.2.3 / initial native QA. Direct LocalScript, no external transport.
-- Source: 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753, blob 6d524df9d85a601eb5e77170fa274f50ada1b56f.
-- Install under the approved ExperienceSettings ScreenGui in an owned test experience.
-- Server provisions the QA grant. This script only consumes it; it never grants access.
local ver={sion=" UIs 7.3.52-rc.1.2.3 · QA2.2 ",channel="Private QA"}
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
    if not Menu or not Menu:IsA("GuiObject") or Menu.Parent~=root
        or not gpt or not gpt:IsA("Frame") or gpt.Parent~=Menu
        or not top or top.Parent~=Menu or not holder or holder.Parent~=top
        or not vAI or not vAI:IsA("GuiButton") or vAI.Parent~=holder then
        return "QA_NATIVE_HIERARCHY_REQUIRED"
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
local identity,host=testerStatus(),hostStatus(true)
-- Arrival ordering is bounded. An explicit false grant is never reinterpreted.
for _=1,10 do
    if identity~="QA_IDENTITY_SERVER_PENDING" then break end
    task.wait(.2)
    identity=testerStatus()
end
host=hostStatus(true)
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
        local body=meg(message.text,isUser and "You" or "Arcsen · Local Fixture",isUser and "Right" or "Left",false,
            isUser and 100 or 150,isUser and 180 or 220,255,nil,{
                PresentationParent=c_scr,PresentationOrder=loc.ChatRenderLayoutIndex,
                RichText=formats~=nil,DisplayRichText=formats and loc.API.InputFormatting.render(message.text,formats,false) or nil
            })
        if mount then mount.body=body end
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
        local ok,text=pcall(function()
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
        table.insert(chat.Messages,{role="assistant",text=text,timestamp=os.time()})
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
-- No private credential exists in this fixture session.
w.redact=function(text) return text end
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
    {"NativeRendering","Intelligent and Native UI",130,197,247,"Deferred: only plain text is verified in this initial cycle"},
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
