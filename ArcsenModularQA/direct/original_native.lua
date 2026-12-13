-- Source base: pinned original Arcsen.lua (verified full blob); supported native statements only.
-- All local in one tabel; Use like this 'loc.Example'
local loc = {
  -- v Local V
  
}

-- DIRECT ORIGINAL SOURCE: original blob 6d524df9d85a601eb5e77170fa274f50ada1b56f.
-- L750-869, L894-995, L21644-21669 and L2313-2332 are the actual native
-- constructor statements from the original application. Native lifecycle,
-- mobile viewport and safe text rendering changes are deliberately localized.
local function mountOriginalNative(v,parent,branding)
    local U,D,C,E=v.env.UDim2,v.env.UDim,v.env.Color3,v.env.Enum
    local UDim2,UDim,Enum=U,D,E
    local black=C.fromRGB(0,0,0)
    local Color3={fromRGB=C.fromRGB,new=C.new or function(r,g,b) return C.fromRGB(r*255,g*255,b*255) end}
    local constructed={}
    local Instance={new=function(kind)
        local obj=v.env.Instance.new(kind)
        table.insert(constructed,obj)
        return obj
    end}
local function Corner(Scale, Offset, Parent)
  local Corner = Instance.new("UICorner")
  Corner.Name="UICorner"
  Corner.CornerRadius = UDim.new(Scale or 0, Offset or 0)
  Corner.Parent = Parent
  return Corner
end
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
    list.Name="UIListLayout"
    list.Padding = UDim.new(scale or 0, offset or 0)
    list.FillDirection = ListUI[FILL] or ListUI.FillH
    list.HorizontalAlignment = ListUI[HZ] or ListUI.HCenter
    list.VerticalAlignment = ListUI[VT] or ListUI.VCenter
    list.SortOrder = ListUI[SO] or ListUI.SName
    list.Parent = parent
    return list
end
local StrokeUI = {
 ASMBorder = Enum.ApplyStrokeMode.Border,
 ASMContextual = Enum.ApplyStrokeMode.Contextual,

 LJMBevel = Enum.LineJoinMode.Bevel,
 LJMMiter = Enum.LineJoinMode.Miter,
 LJMRound = Enum.LineJoinMode.Round
}

local function Stroke(parent, ASM, R, G, B, LJM, Tn, Transy)
    local stroke = parent:FindFirstChild("HeaderStroke") or Instance.new("UIStroke")
    stroke.ApplyStrokeMode = StrokeUI[ASM] or StrokeUI.ASMBorder
    stroke.Color = Color3.fromRGB(R or 255, G or 255, B or 255)
    stroke.LineJoinMode = StrokeUI[LJM] or StrokeUI.LJMRound
    stroke.Thickness = Tn or 1
    stroke.Transparency = Transy or 0
    stroke.Name = "HeaderStroke"
    stroke.Parent = parent
    return stroke
end
local ASMBorder,LJMRound="ASMBorder","LJMRound"
local Vector2,ColorSequence=v.env.Vector2,v.env.ColorSequence
local function Gradient(parent, rotation, offsetX, offsetY, colors, transparencies)
    if not ColorSequenceKeypoint or not NumberSequenceKeypoint or not NumberSequence then
        local gradient=v:gradient(parent,colors[1],colors[#colors])
        gradient.Rotation=rotation
        return gradient
    end
    local grad = parent:FindFirstChild("UIGradient") or Instance.new("UIGradient")
    grad.Name="UIGradient"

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
    local props={
        BackgroundColor3=black,BackgroundTransparency=.2,Size=U.new(.8,0,.8,0),
        Position=U.new(.5,0,.5,0),AnchorPoint=v.env.Vector2.new(.5,.5),
        BorderMode=E.BorderMode.Inset,BorderSizePixel=5,ClipsDescendants=true,Visible=false}
    local gpt
    if v.options.adoptRoot==true then
        -- Original L550–555 / L750: the designated ChatGPT object IS gpt,
        -- renamed in place. Only an empty, explicitly approved native slot.
        assert(parent:IsA("Frame") and parent.Name=="ChatGPT" and #parent:GetChildren()==0)
        assert(parent.Parent and parent.Parent.Name=="Menu" and not parent.Parent:FindFirstChild("Arcsen"))
        gpt=parent;v.root=gpt;v.adoptedRoot={properties={},children={},attribute=gpt:GetAttribute("ArcsenStructure")}
        for k in pairs(props) do table.insert(v.adoptedRoot.properties,{key=k,value=gpt[k]}) end
        table.insert(v.adoptedRoot.properties,{key="Name",value=gpt.Name})
        -- Original property assignments run below on the exact host slot.
    else
        gpt=v:make("Frame","Arcsen",parent,props);v.root=gpt
    end
    local ok,err=pcall(function()
gpt.Name = "Arcsen"
gpt.BackgroundTransparency = 0.2
gpt.Size = UDim2.new(0.8,0,0.8,0)
gpt.Position = UDim2.new(0.1,0,1,0) -- Open: Y(0.22,0)
gpt.BorderMode = Enum.BorderMode.Inset
gpt.BorderSizePixel = 5
Corner(0,8,gpt)
    gpt.BackgroundColor3=Color3.fromRGB(0,0,0)
    gpt.AnchorPoint=v.env.Vector2.new(.5,.5)
    gpt.Position=UDim2.new(.5,0,.5,0)
    gpt.ClipsDescendants=true;gpt.Visible=false
    v.hostScale=v:make("UIScale","ArcsenHostScale",gpt,{Scale=1})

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
vers.Text = "Clean QA • M9" -- existing QA label; do not claim legacy release version.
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
set_g.Parent = set:FindFirstChild("HeaderStroke")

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
set_n.Parent = new:FindFirstChild("HeaderStroke")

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
-- M9 owns the header and page layout within InsideWindow.

local chat = Instance.new("Frame")
chat.Name = "Chat"
chat.Size = UDim2.new(1,0,1,0)
chat.BackgroundTransparency = 1
chat.Active = false
chat.Parent = inf2

--————————————————————————————————————————————

-- Composer lifecycle is owned by the validated Mega Update request engine.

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

-- Preserve the original TextBox within the already verified mobile scroll viewport.
local editor=v:make("ScrollingFrame","EditorScroll",c_input,{Size=UDim2.new(1,-90,1,-6),Position=UDim2.fromOffset(3,3),
    CanvasSize=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,
    ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=3,ClipsDescendants=true})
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
c_box.Parent = editor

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
        label.RichText=false -- Do not interpret user-controlled greeting markup.
        label.Active=false
        label.ZIndex=1
        label.Parent=frame
        return label
    end
    local title=line("Greeting",-52,55,25,Enum.Font.SourceSansSemibold)
    local subtitle=line("WelcomePrompt",3,48,18,Enum.Font.SourceSans)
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

    -- Bind native originals directly to the verified services and responsive layout.
    -- The previous generated properties are preserved where necessary for the
    -- validated mobile keyboard and renderer lifecycle.
    if v.options.adoptRoot==true then
        loc.gpt,loc.f1,loc.f2,loc.bar,loc.scr,loc.inf2,loc.chat=gpt,f1,f2,bar,scr,inf2,chat
        loc.c_fr,loc.c_scr,loc.c_input,loc.c_box,loc.c_b_send,loc.c_b_more,loc.c_options=c_fr,c_scr,c_input,c_box,c_b_send,c_b_more,c_options
        loc.settingsPage,loc.settings=settingsPage,settings
        loc.IsArcsenChatOpen=function() return gpt.Visible end
    end
    v.sidebar=f1;v.window=f2;v.bar=bar;v.topic=topic;v.version=vers
    v.setButton=set;v.newButton=new
    v.history=scr;v.historyLayout=scr:FindFirstChild("UIListLayout")
    v.inside=inf2;v.chat=chat;v.chatFrame=c_fr
    v.current=c_scr;v.messageLayout=c_scr:FindFirstChild("UIListLayout")
    v.composer=c_input;v.editorScroll=editor;v.box=c_box
    v.send=c_b_send;v.more=c_b_more;v.inputPanel=c_options
    v.inputList=c_options:FindFirstChild("UIListLayout")
    v.welcome=frame;v.greeting=title;v.subtitle=subtitle
    v.settingsPage=settingsPage;v.settings=settings;v.settingsList=settings:FindFirstChild("UIListLayout")
    bar.BackgroundColor3=Color3.fromRGB(255,255,255)
    vers.BackgroundTransparency=0;vers.Font=Enum.Font.SourceSansSemibold;vers.RichText=false
    for _,icon in ipairs({set,new}) do icon.BorderSizePixel=0;icon.ScaleType=Enum.ScaleType.Fit end
    scr.BackgroundColor3=Color3.fromRGB(0,0,0);scr.ScrollBarThickness=3;scr.ClipsDescendants=true
    inf2.ClipsDescendants=true
    c_scr.AutomaticCanvasSize=Enum.AutomaticSize.Y;c_scr.ScrollBarThickness=3
    c_box.Size=UDim2.new(1,-5,1,0);c_box.BorderSizePixel=0;c_box.TextYAlignment=Enum.TextYAlignment.Center
    c_box.TextWrapped=true;c_box.RichText=false;c_box.Font=Enum.Font.SourceSans
    c_b_send.RichText=false;c_b_more.RichText=false
    c_options.Size=UDim2.new(0,300,0,180);c_options.ScrollBarThickness=3;c_options.ClipsDescendants=true;c_options.ZIndex=3
    c_options.BackgroundTransparency=0
    v.inputList.Padding=UDim.new(0,5)
    frame.Size=UDim2.fromScale(1,1);subtitle.TextTransparency=.2
    settingsPage.Visible=false;settings.BackgroundColor3=Color3.fromRGB(32,32,32)
    settings.BackgroundTransparency=0;settings.ScrollBarThickness=3;settings.ClipsDescendants=true;Corner(0,8,settings)
    if gpt.SetAttribute then gpt:SetAttribute("ArcsenStructure","OriginalNativePort") end

    end)
    if not ok then
        -- Never leak partial native construction or a foreign host child.
        for i=#constructed,1,-1 do pcall(function() constructed[i]:Destroy() end) end
        error("Original native constructor failed.")
    end
    if v.adoptedRoot then
        for _,obj in ipairs(constructed) do if obj.Parent==gpt then table.insert(v.adoptedRoot.children,obj) end end
    end
    for _,obj in ipairs(constructed) do
        if obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton") then pcall(function() obj.TextDirection=Enum.TextDirection.Auto end) end
    end
end
