-- Logical dimensions; native view supplies actual scaled measurements.
local Layout = {}
function Layout.window(width, height)
    local narrow = width < 640 or height > width
    return {narrow = narrow, width = narrow and 0.96 or 0.8,
        height = narrow and 0.90 or 0.8, sidebar = narrow and 1 or 0.30}
end
function Layout.composer(height, measured, keyboard, autoResize)
    height = math.max(1, height)
    keyboard = math.clamp(keyboard or 0, 0, math.max(0, height-46))
    local remaining = math.max(1, height-keyboard)
    local maxHeight = math.max(1, math.min(180, math.floor(remaining * 0.30)))
    local minHeight = math.min(50, math.max(1, remaining-20))
    local composer = autoResize and math.clamp(measured+12, minHeight, math.max(minHeight, maxHeight)) or minHeight
    return {composer = composer, scroll = math.max(0, remaining-composer), keyboard = keyboard,
        panel = math.max(0, math.min(336, remaining-composer-8))}
end
-- Original-first native constructor. Ported from loadstring/Arcsen.lua,
-- blob 6d524df9d85a601eb5e77170fa274f50ada1b56f, L750–995, L2313–2332,
-- L21644–21669. The reviewed source spans are recorded in the reference manifest.
-- Construction is local and explicit; no loc.API, legacy loader or privileged APIs.
-- The original variables and parent relationships are retained. The Mega Update
-- binds to these exact objects, not to a second rebuilt/recolored shell.
function Layout.mountOriginal(v,parent,branding)
    local U,D,C,E=v.env.UDim2,v.env.UDim,v.env.Color3,v.env.Enum
    local white,black=C.fromRGB(255,255,255),C.fromRGB(0,0,0)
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
        for k,value in pairs(props) do gpt[k]=value end
        gpt.Name="Arcsen"
    else
        gpt=v:make("Frame","Arcsen",parent,props);v.root=gpt
    end
    v:corner(gpt,8)
    v.hostScale=v:make("UIScale","ArcsenHostScale",gpt,{Scale=1})
    local f1=v:make("Frame","List",gpt,{Active=false,ClipsDescendants=true,Size=U.new(.3,0,1,0),
        BackgroundColor3=C.fromRGB(89,89,89),BorderMode=gpt.BorderMode,BorderSizePixel=5})
    v.sidebar=f1;v:corner(f1,8);v:gradient(f1,C.fromRGB(85,85,255),C.fromRGB(0,0,127))
    local f2=v:make("Frame","Window",gpt,{Active=false,ClipsDescendants=true,Size=U.new(.7,-5,1,0),
        Position=U.new(.3,5,0,0),BackgroundTransparency=1,BorderMode=gpt.BorderMode,BorderSizePixel=5})
    v.window=f2;v:corner(f2,8)
    local bar=v:make("Frame","BarUI",f1,{Size=U.new(1,0,0,50),BackgroundColor3=white,
        BorderMode=gpt.BorderMode,BorderSizePixel=5})
    v.bar=bar;v:corner(bar,8);v:gradient(bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45
    local topic=v:make("TextLabel","Topic",bar,{Size=U.new(.5,0,1,0),BackgroundTransparency=1,
        BackgroundColor3=C.fromRGB(0,85,255),TextSize=16,TextScaled=true,TextWrapped=true,RichText=true,
        TextXAlignment=E.TextXAlignment.Left,TextColor3=white,
        Text='<u><b><stroke color="rgb(0,255,255)" thickness="1">Arcsen</stroke></b></u>'})
    v.topic=topic
    local vers=v:make("TextLabel","Version",f1,{Size=U.new(.9,0,0,15),Position=U.new(.05,0,0,52),
        BackgroundColor3=C.fromRGB(85,85,255),BackgroundTransparency=0,TextSize=16,TextScaled=true,TextWrapped=true,
        TextXAlignment=E.TextXAlignment.Center,TextColor3=white,Text="Clean QA • M9",RichText=false,
        Font=E.Font.SourceSansSemibold})
    v.version=vers;v:corner(vers,3)
    local function originalIcon(name,image,x)
        local obj=v:make("ImageButton",name,bar,{Size=U.new(0,40,0,40),Position=U.new(1,x,0,0),
            BackgroundColor3=white,BackgroundTransparency=.75,Image=image,BorderSizePixel=0,ScaleType=E.ScaleType.Fit})
        v:corner(obj,5);v:make("UIStroke","HeaderStroke",obj,{Color=white,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
        return obj
    end
    local set=originalIcon("Settings",branding.settings,-40)
    local new=originalIcon("new",branding.newChat,-85)
    v.setButton=set;v.newButton=new
    local scr,historyLayout=v:list("History",f1,U.new(1,0,1,-72),U.new(0,0,0,72),black,1,8)
    scr.BorderMode=gpt.BorderMode;scr.BorderSizePixel=5
    v.history=scr;v.historyLayout=historyLayout
    local inf2=v:make("Frame","InsideWindow",f2,{Size=U.new(1,0,1,0),BackgroundTransparency=1,Active=false,ClipsDescendants=true})
    v.inside=inf2
    local chat=v:make("Frame","Chat",inf2,{Size=U.new(1,0,1,0),BackgroundTransparency=1,Active=false})
    v.chat=chat
    local c_fr=v:make("Frame","ChatFrame",chat,{Size=U.new(1,0,1,-55),BackgroundTransparency=1,ClipsDescendants=true})
    v.chatFrame=c_fr
    local c_scr,messageLayout=v:list("CurrentChat",c_fr,U.new(1,0,1,0),nil,black,0,5)
    c_scr.BorderMode=gpt.BorderMode;c_scr.BorderSizePixel=5;v:corner(c_scr,8)
    v.current=c_scr;v.messageLayout=messageLayout
    local c_input=v:make("Frame","ChatInput",chat,{Size=U.new(1,0,0,50),Position=U.new(0,0,1,-50),
        BackgroundColor3=C.fromRGB(64,64,64),BorderMode=E.BorderMode.Inset,BorderSizePixel=5,Active=false})
    v.composer=c_input;v:corner(c_input,8)
    -- The verified keyboard/long-input improvement inserts only a scroll viewport
    -- at the original TextBox position; the original composer and controls remain.
    local editor=v:make("ScrollingFrame","EditorScroll",c_input,{Size=U.new(1,-90,1,-6),Position=U.fromOffset(3,3),
        CanvasSize=U.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,
        ScrollingDirection=E.ScrollingDirection.Y,ScrollBarThickness=3,ClipsDescendants=true})
    v.editorScroll=editor
    local c_box=v:make("TextBox","ChatTextBox",editor,{Size=U.new(1,-5,1,0),BorderMode=E.BorderMode.Inset,
        BorderSizePixel=0,BackgroundTransparency=1,TextScaled=false,TextSize=22,TextColor3=white,
        TextXAlignment=E.TextXAlignment.Left,TextYAlignment=E.TextYAlignment.Center,Text="",PlaceholderText="Type /Help or say something...",
        PlaceholderColor3=C.fromRGB(150,150,150),ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,
        RichText=false,Font=E.Font.SourceSans})
    v.box=c_box
    local c_b_send=v:make("TextButton","ChatSend",c_input,{Size=U.new(0,40,0,40),Position=U.new(1,-130,0,0),
        BorderMode=E.BorderMode.Inset,BorderSizePixel=5,BackgroundColor3=C.fromRGB(0,128,0),
        TextColor3=C.fromRGB(0,255,0),TextScaled=true,Text="✓",RichText=false})
    v.send=c_b_send;v:corner(c_b_send,8)
    local c_b_more=v:make("TextButton","ChatMore",c_input,{Size=U.new(0,40,0,40),Position=U.new(1,-40,0,0),
        BorderMode=E.BorderMode.Inset,BorderSizePixel=5,BackgroundColor3=C.fromRGB(102,102,102),
        TextColor3=white,TextScaled=true,Text="•••",RichText=false})
    v.more=c_b_more;v:corner(c_b_more,8)
    local c_options,inputList=v:list("ChatOptions",c_fr,U.new(0,300,0,180),U.new(1,-305,0,5),C.fromRGB(50,50,50),0,5)
    c_options.BorderMode=gpt.BorderMode;c_options.BorderSizePixel=5;c_options.Visible=false;c_options.ZIndex=3
    v.inputPanel=c_options;v.inputList=inputList;v:corner(c_options,8)
    local welcome=v:make("Frame","ArcsenWelcome",c_fr,{Size=U.fromScale(1,1),ZIndex=1,BackgroundTransparency=1,
        BorderSizePixel=0,Active=false,Visible=false})
    v.welcome=welcome
    local function line(name,y,height,size,font)
        return v:make("TextLabel",name,welcome,{BackgroundTransparency=1,Position=U.new(0,12,.5,y),
            Size=U.new(1,-24,0,height),Font=font,TextSize=size,TextColor3=white,
            TextWrapped=true,RichText=false,Active=false,ZIndex=1})
    end
    v.greeting=line("Greeting",-52,55,25,E.Font.SourceSansSemibold)
    v.subtitle=line("WelcomePrompt",3,48,18,E.Font.SourceSans);v.subtitle.TextTransparency=.2
    local settingsPage=v:make("Frame","SettingsPage",inf2,{Size=U.fromScale(1,1),LayoutOrder=1,BackgroundTransparency=1,Visible=false})
    local settings,settingsList=v:list("Settings",settingsPage,U.new(1,0,1,-42),U.fromOffset(0,42),C.fromRGB(32,32,32),0,5)
    settings.BorderMode=E.BorderMode.Inset;settings.BorderSizePixel=5;v:corner(settings,8)
    v.settingsPage=settingsPage;v.settings=settings;v.settingsList=settingsList
    if gpt.SetAttribute then gpt:SetAttribute("ArcsenStructure","OriginalNativePort") end
end

return Layout
