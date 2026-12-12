local MemoryView=if script then require(script.Parent.Parent.Memory.MemoryView) else require("../Memory/MemoryView")
local MemoryProvider=if script then require(script.Parent.Parent.Providers.Provider) else require("../Providers/Provider")
-- Native Roblox UI. All content is data; RichText is disabled on untrusted strings.
local Cleanup = if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local Layout = if script then require(script.Parent.Layout) else require("./Layout")
local Branding = if script then require(script.Parent.Branding) else require("./Branding")
local Formatting=if script then require(script.Parent.Formatting) else require("./Formatting")
local Renderer=if script then require(script.Parent.Parent.IntelligentUI.NativeRenderer) else require("../IntelligentUI/NativeRenderer")
local Inline=if script then require(script.Parent.Parent.IntelligentUI.Inline) else require("../IntelligentUI/Inline")
local Icons=if script then require(script.Parent.Icons) else require("./Icons")
local Preferences=if script then require(script.Parent.Parent.Personalization.Preferences) else require("../Personalization/Preferences")
local History=if script then require(script.Parent.Parent.History.History) else require("../History/History")
local SettingsView=if script then require(script.Parent.SettingsView) else require("./SettingsView")
local HistoryView=if script then require(script.Parent.Parent.History.HistoryView) else require("../History/HistoryView")
local MessageView=if script then require(script.Parent.Parent.Chat.MessageView) else require("../Chat/MessageView")
local CharacterView=if script then require(script.Parent.Parent.Animation.CharacterView) else require("../Animation/CharacterView")
local CharacterSettings=if script then require(script.Parent.Parent.Personalization.CharacterSettings) else require("../Personalization/CharacterSettings")
local ToolPanel=if script then require(script.Parent.ToolPanel) else require("./ToolPanel")
local View = {}
View.__index = View

function View.new(env, parent, app, options)
    local self = setmetatable({env=env, app=app, state=app.state, parent=parent,
        cleanup=Cleanup.new(), historyCleanup=Cleanup.new(), messageCleanup=Cleanup.new(), attachmentCleanup=Cleanup.new(),
        historyLimit=10, messagePage=0, historyOpen=false, settingsOpen=false, inputOpen=false,
        syncing=false, opened=false, destroyed=false, settingsGroups={}, options=options}, View)
    self.viewports={}; self.displayExpanded={}; self.messageRows={}; self.hereOpen=false; self.herePage=0
    self.renderer=Renderer.new(env,app.state.rendererAssets)
    self.visualCleanup=Cleanup.new(); self.previewCleanup=Cleanup.new(); self.iconCleanup=Cleanup.new()
    local I, U, D, C, E = env.Instance, env.UDim2, env.UDim, env.Color3, env.Enum
    local bg = C.fromRGB(0,0,0)
    local white = C.fromRGB(255,255,255)
    local cyan = C.fromRGB(0,255,255)
    function self:make(kind, name, owner, props)
        local obj = I.new(kind)
        obj.Name = name
        -- Parent only after successful initialization; clean partial objects on failure.
        local ok = pcall(function()
            for k,v in pairs(props or {}) do obj[k]=v end
            obj.Parent = owner
            if kind=="TextLabel" or kind=="TextBox" or kind=="TextButton" then pcall(function() obj.TextDirection=E.TextDirection.Auto end) end
        end)
        if not ok then obj:Destroy(); error("Native UI initialization failed: "..name) end
        return obj
    end
    function self:corner(obj, n)
        self:make("UICorner","UICorner",obj,{CornerRadius=D.new(0,n or 8)})
    end
    function self:frame(name,owner,size,pos,color,alpha)
        return self:make("Frame",name,owner,{Size=size,Position=pos or U.fromOffset(0,0),
            BackgroundColor3=color or bg,BackgroundTransparency=alpha or 0,BorderSizePixel=0})
    end
    function self:label(name,owner,txt,size,pos,fontSize)
        return self:make("TextLabel",name,owner,{Text=txt,Size=size,Position=pos or U.fromOffset(0,0),
            Font=E.Font.SourceSans,TextSize=fontSize or 16,TextColor3=white,BackgroundTransparency=1,
            TextWrapped=true,RichText=false,BorderSizePixel=0})
    end
    function self:button(name,owner,txt,size,pos,callback,scope)
        local b=self:make("TextButton",name,owner,{Text=txt,Size=size,Position=pos or U.fromOffset(0,0),
            Font=E.Font.SourceSansSemibold,TextSize=16,TextWrapped=true,RichText=false,
            TextColor3=white,BackgroundColor3=C.fromRGB(64,64,64),BorderSizePixel=0,AutoButtonColor=true})
        self:corner(b,5)
        local ownerScope=scope or self.cleanup
        ownerScope:connect(b.Activated,function()
            if self.destroyed or not self.opened then return end
            self.app:_action(callback)
        end)
        return b
    end
    function self:list(name,owner,size,pos,color,alpha,pad)
        local sc=self:make("ScrollingFrame",name,owner,{Size=size,Position=pos or U.fromOffset(0,0),
            BackgroundColor3=color or bg,BackgroundTransparency=alpha or 0,BorderSizePixel=0,
            CanvasSize=U.fromOffset(0,0),AutomaticCanvasSize=E.AutomaticSize.Y,
            ScrollingDirection=E.ScrollingDirection.Y,ScrollBarThickness=3,ClipsDescendants=true})
        local list=self:make("UIListLayout","UIListLayout",sc,{Padding=D.new(0,pad or 5),
            SortOrder=E.SortOrder.LayoutOrder,HorizontalAlignment=E.HorizontalAlignment.Center})
        return sc,list
    end
    function self:gradient(owner, first, last)
        return self:make("UIGradient","UIGradient",owner,{Rotation=90,Color=env.ColorSequence.new(first,last)})
    end
    local ok = pcall(function()
        self.root=self:frame("Arcsen",parent,U.fromScale(.8,.8),U.fromScale(.5,.5),bg,.2)
        self.root.AnchorPoint=env.Vector2.new(.5,.5)
        self.root.Visible=false
        self.root.BorderMode=E.BorderMode.Inset;self.root.BorderSizePixel=5
        self.root.ClipsDescendants=true
        self.hostScale=self:make("UIScale","ArcsenHostScale",self.root,{Scale=1})
        self:corner(self.root)
        self.sidebar=self:frame("List",self.root,U.fromScale(.3,1),nil,C.fromRGB(89,89,89))
        self.sidebar.BorderMode=E.BorderMode.Inset;self.sidebar.BorderSizePixel=5;self.sidebar.ClipsDescendants=true
        self:corner(self.sidebar)
        self:gradient(self.sidebar,C.fromRGB(85,85,255),C.fromRGB(0,0,127))
        self.bar=self:frame("BarUI",self.sidebar,U.new(1,0,0,50),nil,white)
        self.bar.BorderMode=E.BorderMode.Inset;self.bar.BorderSizePixel=5
        self:corner(self.bar)
        self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45
        self.logo=self:label("ArcsenLogo",self.bar,Branding.fallback,U.fromOffset(25,44),U.fromOffset(4,3),23)
        self.logo.TextColor3=cyan
        if Branding.validAsset(options.logoImage) then
            local image=self:make("ImageLabel","ArcsenLogoImage",self.bar,{Size=U.fromOffset(24,24),
                Position=U.fromOffset(4,13),BackgroundTransparency=1,Image=options.logoImage,ScaleType=E.ScaleType.Fit})
            -- Native loading can fail; retain the cyan glyph until the image reports loaded.
            local function update() self.logo.Visible=not image.IsLoaded end
            self.cleanup:connect(image:GetPropertyChangedSignal("IsLoaded"),update)
            update()
        end
        self.topic=self:label("Topic",self.bar,"Arcsen",U.new(1,-117,1,0),U.fromOffset(30,0),18)
        self.topic.Font=E.Font.SourceSansSemibold
        self.topic.RichText=true;self.topic.Text=' <u><b><stroke color="rgb(0,255,255)" thickness="1">Arcsen</stroke></b></u>'
        self.topic.TextScaled=true
        self.topic.TextColor3=white
        self.topic.TextXAlignment=E.TextXAlignment.Left
        local function iconButton(name,asset,pos,callback)
            local b=self:make("ImageButton",name,self.bar,{Image=asset,Size=U.fromOffset(40,40),Position=pos,
                BackgroundColor3=white,BackgroundTransparency=.75,BorderSizePixel=0,ScaleType=E.ScaleType.Fit})
            self:corner(b,5)
            self:make("UIStroke","HeaderStroke",b,{Color=white,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
            self.cleanup:connect(b.Activated,function() if self.opened then self.app:_action(callback) end end)
            return b
        end
        self.newButton=iconButton("new",Branding.newChat,U.new(1,-86,0,5),function() app:newChat() end)
        self.setButton=iconButton("Settings",Branding.settings,U.new(1,-43,0,5),function() self:toggleSettings() end)
        self.drawerBack=self:button("DrawerBack",self.sidebar,"Back to Chat",U.new(1,-12,0,36),U.new(0,6,1,-42),function()
            self.historyOpen=false; self:applyLayout()
        end)
        self.version=self:label("Version",self.sidebar,"Clean QA • M9",U.new(.9,0,0,15),U.new(.05,0,0,52),13)
        self.version.BackgroundColor3=C.fromRGB(85,85,255);self.version.BackgroundTransparency=0
        self.version.TextScaled=true;self.version.Font=E.Font.SourceSansSemibold;self:corner(self.version,3)
        self.history,self.historyLayout=self:list("History",self.sidebar,U.new(1,-8,1,-146),U.fromOffset(4,144),bg,1,8)
        self.history.BorderMode=E.BorderMode.Inset;self.history.BorderSizePixel=5
        HistoryView.mount(self)

        self.window=self:frame("Window",self.root,U.new(.7,-5,1,0),U.new(.3,5,0,0),bg,1)
        self.window.ClipsDescendants=true
        self.window.BorderMode=E.BorderMode.Inset;self.window.BorderSizePixel=5;self:corner(self.window)
        self.inside=self:frame("InsideWindow",self.window,U.fromScale(1,1),nil,bg,1)
        self.chat=self:frame("Chat",self.inside,U.new(1,0,1,-40),U.fromOffset(0,40),bg,1)
        self.header=self:frame("Header",self.inside,U.new(1,0,0,40),nil,C.fromRGB(40,40,40))
        self:corner(self.header,5)
        self.historyButton=self:button("HistoryToggle",self.header,"☰",U.fromOffset(40,36),U.fromOffset(2,2),function()
            self.historyOpen=true; self:applyLayout()
        end)
        self.title=self:label("ChatTitle",self.header,"Welcome",U.new(1,-90,1,0),U.fromOffset(44,0),16)
        self.closeButton=self:button("Close",self.header,"×",U.fromOffset(40,36),U.new(1,-42,0,2),function() app:close() end)

        self.chatFrame=self:frame("ChatFrame",self.chat,U.new(1,0,1,-50),nil,bg,1)
        self.chatFrame.ClipsDescendants=true
        self.current,self.messageLayout=self:list("CurrentChat",self.chatFrame,U.fromScale(1,1),nil,bg,0,5)
        self.current.BorderMode=E.BorderMode.Inset;self.current.BorderSizePixel=5
        self:corner(self.current)
        self.welcome=self:frame("ArcsenWelcome",self.chatFrame,U.fromScale(1,1),nil,bg,1)
        self.welcome.ZIndex=1
        self.greeting=self:label("Greeting",self.welcome,"Welcome",U.new(1,-24,0,55),U.new(0,12,.5,-52),25)
        self.greeting.Font=E.Font.SourceSansSemibold
        self.subtitle=self:label("WelcomePrompt",self.welcome,"What's on your list?",U.new(1,-24,0,48),U.new(0,12,.5,3),18)
        self.subtitle.TextTransparency=.2

        self.composer=self:frame("ChatInput",self.chat,U.new(1,0,0,50),U.new(0,0,1,-50),C.fromRGB(64,64,64))
        self.composer.BorderMode=E.BorderMode.Inset;self.composer.BorderSizePixel=5
        self:corner(self.composer)
        self.editorScroll=self:make("ScrollingFrame","EditorScroll",self.composer,{Size=U.new(1,-90,1,-6),
            Position=U.fromOffset(3,3),CanvasSize=U.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,
            ScrollingDirection=E.ScrollingDirection.Y,ScrollBarThickness=3,ClipsDescendants=true})
        self.box=self:make("TextBox","ChatTextBox",self.editorScroll,{Size=U.new(1,-5,1,0),BackgroundTransparency=1,
            Text="",TextSize=22,Font=E.Font.SourceSans,TextColor3=white,PlaceholderText="Type something...",
            PlaceholderColor3=C.fromRGB(150,150,150),ClearTextOnFocus=false,MultiLine=true,RichText=false,
            TextWrapped=true,TextXAlignment=E.TextXAlignment.Left,TextYAlignment=E.TextYAlignment.Center,BorderSizePixel=0})
        self.send=self:button("ChatSend",self.composer,"✓",U.fromOffset(40,40),U.new(1,-85,1,-45),function()
            if app:getRequestStatus().state=="generating" or app:getRequestStatus().memory=="Retrieving Relevant Chats" then return app:cancelRequest() end
            return app:submit()
        end)
        self.send.BackgroundColor3=C.fromRGB(0,128,0);self.send.TextColor3=C.fromRGB(0,255,0)
        self.send.BorderMode=E.BorderMode.Inset;self.send.BorderSizePixel=5;self.send.TextScaled=true
        self.send:FindFirstChild("UICorner").CornerRadius=D.new(0,8)
        self.more=self:button("ChatMore",self.composer,"•••",U.fromOffset(40,40),U.new(1,-42,1,-45),function()
            self.inputOpen=not self.inputOpen; if not self.inputOpen then self.iconOpen=false; self:refreshIconLibrary() end; self:applyLayout(); self:updatePreview()
        end)
        self.more.BorderMode=E.BorderMode.Inset;self.more.BorderSizePixel=5;self.more.TextScaled=true
        self.more:FindFirstChild("UICorner").CornerRadius=D.new(0,8)
        self.notice=self:label("Status",self.inside,"Local-only • AI provider unavailable",U.new(1,-16,0,24),U.fromOffset(8,40),13)
        self.notice.TextColor3=cyan
        self.notice.ZIndex=2
        self.retryButton=self:button("Retry",self.inside,"Retry",U.fromOffset(66,28),U.new(1,-70,0,40),
            function() return app:retry() end)
        self.retryButton.ZIndex=2; self.retryButton.Visible=false
        self.chat.Position=U.fromOffset(0,68)
        self.chat.Size=U.new(1,0,1,-68)
        self.inputPanel,self.inputList=self:list("MyInput",self.chatFrame,U.new(1,-10,0,180),U.fromOffset(5,5),C.fromRGB(50,50,50),0,5)
        self.inputPanel.ZIndex=3; self.inputPanel.Visible=false; self:corner(self.inputPanel,8)
        self.inputPanel.BorderMode=E.BorderMode.Inset;self.inputPanel.BorderSizePixel=5
        local inputTitle=self:label("Title",self.inputPanel,"My Input",U.new(1,-12,0,32),nil,19)
        inputTitle.LayoutOrder=1
        self.inputClose=self:button("Close",self.inputPanel,"Close My Input",U.new(1,-12,0,36),nil,function()
            self.inputOpen=false; self.iconOpen=false; self:refreshIconLibrary(); self:applyLayout(); self:updatePreview()
        end)
        self.inputClose.LayoutOrder=2
        self.clear=self:button("ClearInput",self.inputPanel,"Clear Input",U.new(1,-12,0,40),nil,function()
            app:clearDraft()
        end)
        self.clear.LayoutOrder=3
        local previewTitle=self:label("PreviewTitle",self.inputPanel,"ChatBox Preview",U.new(1,-12,0,24),nil,16)
        previewTitle.LayoutOrder=4
        self.preview=self:label("ChatBoxPreview",self.inputPanel,"",U.new(1,-16,0,30),nil,17)
        self.preview.AutomaticSize=E.AutomaticSize.Y; self.preview.LayoutOrder=5
        self.preview.TextXAlignment=E.TextXAlignment.Right
        self.preview.TextYAlignment=E.TextYAlignment.Top
        self.previewHost=self:frame("InlinePreviewHost",self.inputPanel,U.new(1,-16,0,0),nil,nil,1)
        self.previewHost.AutomaticSize=E.AutomaticSize.Y; self.previewHost.LayoutOrder=6
        self.previewHost.Visible=false
        local function editorButton(name,label,order,callback)
            local button=self:button(name,self.inputPanel,label,U.new(1,-12,0,38),nil,callback)
            button.LayoutOrder=order
            self.cleanup:connect(button.InputBegan,function() self:holdSelection() end)
            return button
        end
        self.cleanup:connect(self.more.InputBegan,function() self:captureSelection() end)
        for i,item in ipairs({{"Bold","Bold"},{"Italic","Italic"},{"Underline","Underline"},
            {"Heading1","Heading 1"},{"Heading2","Heading 2"},{"Heading3","Heading 3"},{"Clear","Clear formatting"}}) do
            local style=item[1]
            editorButton(style,item[2],10+i,function() return app:formatDraft(style) end)
        end
        self:configureClipboard(editorButton("Copy","Copy",18,function() return app:copyDraft() end),"write")
        self:configureClipboard(editorButton("Paste","Paste",19,function() return app:pasteDraft() end),"read")
        self.reasoningButton=editorButton("ThinkHarder","Think Harder: Off",20,function()
            local chat=self.state:active(); local level=chat and chat.reasoning or "Off"
            local cap=app.engine:capabilities()
            local levels=cap and cap.gateway and cap.reasoning or {"Off","Medium","High"}
            return app:setReasoning(levels[(table.find(levels,level) or 0)%#levels+1])
        end)
        self.searchButton=editorButton("WebSearchMode","Web search: Off",27,function()
            local c=self.state:active();local modes={"Off","Auto","Search"};return app:setSearchMode(modes[(table.find(modes,c and c.searchMode or "Off") or 1)%3+1])
        end)
        self.searchReview=self:label("SearchReview",self.inputPanel,"",U.new(1,-12,0,0),nil,13);self.searchReview.AutomaticSize=E.AutomaticSize.Y;self.searchReview.LayoutOrder=28
        editorButton("ReviewSearch","Review search authorization",29,function()
            local id=self.state.activeId;local c=self.state:active()
            local r,why=app.engine:searchReview(id,c and c.draft=="" and app.engine:status(id).retryable)
            if not r then return false,why end
            self.searchConsent=r
            self.searchReview.Text="Requested: "..r.url.."\nProvider-native search · POST to configured provider · current request and bounded chat context; no attachments. May incur provider cost. Approve once."
            return true
        end)
        editorButton("ApproveSearch","Allow Once",30,function()
            local r=self.searchConsent;self.searchConsent=nil;self.searchReview.Text=""
            if not r or r.chatId~=self.state.activeId then return false,"Review search again." end
            local g,why=app.sandbox:decide(r.id,"once");return g~=nil,why
        end)
        editorButton("DenySearch","Don't Allow",31,function()
            local r=self.searchConsent;self.searchConsent=nil;self.searchReview.Text="";if r then app.sandbox:decide(r.id,"deny") end;return true
        end)
        editorButton("ReviewMemory","Review local memory for this draft",32,function()
            local ok,why=app.engine:memoryReview(self.state.activeId)
            if not ok then return false,MemoryProvider.message(why) end
            return true
        end)
        editorButton("CancelMemory","Cancel memory review",33,function() app.engine.memory:cancel(self.state.activeId);return true end)
        self.memoryReviewHost=self:make("ScrollingFrame","MemoryReviewHost",self.chatFrame,{
            Size=U.new(1,-10,0,180),Position=U.fromOffset(5,5),BackgroundColor3=C.fromRGB(50,50,50),
            BackgroundTransparency=0,BorderSizePixel=0,CanvasSize=U.fromOffset(0,0),
            AutomaticCanvasSize=E.AutomaticSize.None,ScrollingDirection=E.ScrollingDirection.Y,
            ScrollBarThickness=5,ClipsDescendants=true,ZIndex=4,Visible=false})
        self.memoryReviewRows={}
        self.cleanup:connect(self.memoryReviewHost:GetPropertyChangedSignal("AbsoluteSize"),function() MemoryView.layoutReview(self) end)
        if options.provider and options.provider.gateway==true then
            self.modelLabel=editorButton("ProviderModel","Live provider",21,function()
                local p=app.engine.provider;if not p then return false,"Live provider unavailable." end
                local nextModel=p.modelOrder[(table.find(p.modelOrder,app.engine.model) or 0)%#p.modelOrder+1]
                return app:setModel(nextModel)
            end)
            self.modelLabel.Size=U.new(1,-12,0,68);self.modelLabel.TextSize=13
        else
            self.modelLabel=self:label("ProviderModel",self.inputPanel,"AI provider unavailable",U.new(1,-12,0,32),nil,13)
            self.modelLabel.LayoutOrder=21
        end
        self.addAttachment=editorButton("AddAttachment","Select attachment",22,function()
            if app.attachments.job then return app:cancelAttachmentSelection() end
            return app:selectAttachment()
        end)
        self.attachmentTitle=self:label("AttachmentTitle",self.inputPanel,"Attachments (0)",U.new(1,-12,0,28),nil,16)
        self.attachmentTitle.LayoutOrder=23
        self.attachmentRows=self:frame("AttachmentRows",self.inputPanel,U.new(1,-12,0,0),nil,nil,1)
        self.attachmentRows.LayoutOrder=24; self.attachmentRows.AutomaticSize=E.AutomaticSize.Y
        self.attachmentLayout=self:make("UIListLayout","UIListLayout",self.attachmentRows,
            {Padding=D.new(0,4),SortOrder=E.SortOrder.LayoutOrder})
        self.iconToggle=editorButton("IconLibrary","Icon Library",25,function()
            self.iconOpen=not self.iconOpen; self:refreshIconLibrary()
        end)
        self.iconRows=self:frame("IconRows",self.inputPanel,U.new(1,-12,0,0),nil,nil,1)
        self.iconRows.AutomaticSize=E.AutomaticSize.Y; self.iconRows.LayoutOrder=26; self.iconRows.Visible=false
        self.iconLayout=self:make("UIListLayout","UIListLayout",self.iconRows,{Padding=D.new(0,3),SortOrder=E.SortOrder.LayoutOrder})

        self.settingsPage=self:frame("SettingsPage",self.inside,U.new(1,0,1,-68),U.fromOffset(0,68),bg,1)
        self.settingsPage.Visible=false
        self.settings,self.settingsList=self:list("Settings",self.settingsPage,U.fromScale(1,1),nil,C.fromRGB(32,32,32),0,6)
        self.settings.BorderMode=E.BorderMode.Inset;self.settings.BorderSizePixel=5
        self:corner(self.settings)
        self.characters=CharacterView.new(self)
        self:buildSettings()
        self.cleanup:connect(self.box:GetPropertyChangedSignal("Text"),function()
            if not self.syncing and self.opened then
                local text=self.box.Text
                self.heldSelection=nil
                self.app:_action(function() app:updateDraft(text) end)
                self:updatePreview(); self:applyLayout()
            end
        end)
        self.cleanup:connect(parent:GetPropertyChangedSignal("AbsoluteSize"),function() self:applyLayout() end)
        self.cleanup:connect(self.hostScale:GetPropertyChangedSignal("Scale"),function() self:applyLayout() end)
        self.cleanup:connect(self.chat:GetPropertyChangedSignal("AbsoluteSize"),function() self:applyComposer(); self:queueVisualResize() end)
        self.cleanup:connect(self.editorScroll:GetPropertyChangedSignal("AbsoluteSize"),function() self:applyComposer() end)
        self.cleanup:connect(self.box:GetPropertyChangedSignal("CursorPosition"),function() self:captureSelection(); self:followCursor() end)
        self.cleanup:connect(self.box:GetPropertyChangedSignal("SelectionStart"),function() self:captureSelection() end)
        if env.keyboardChanged then self.cleanup:connect(env.keyboardChanged,function() self:applyComposer() end) end
        if env.keyboardPositionChanged then self.cleanup:connect(env.keyboardPositionChanged,function() self:applyComposer() end) end
        self.cleanup:connect(self.root.Destroying,function()
            if not self.destroyed then app:destroy(true) end
        end)
        self:applyTheme()
        self:refresh()
    end)
    if not ok then self:destroy(); error("Arcsen native view could not be mounted.") end
    return self
end

function View:buildSettings() SettingsView.build(self) end
function View:clipboardAvailable(direction)
    local cb=self.options.clipboard
    return type(cb)=="table" and type(cb[direction])=="function"
end
function View:configureClipboard(button,direction)
    if self:clipboardAvailable(direction) then return button end
    button.Text=button.Text.." (clipboard unavailable)"
    button.Active=false;button.AutoButtonColor=false;button.Selectable=false
    -- Interactable is optional on third-party hosts. Active and capability
    -- guards remain the supported baseline; never call privileged APIs.
    pcall(function() button.Interactable=false end)
    return button
end

function View:applyTheme()
    local C=self.env.Color3; local settings=self.state.settings
    local light=settings.Theme=="Light"; local custom=settings.Theme=="Custom"
    local palette=settings.Theme=="Host" and self.options.palette or nil
    local function color(key,fallback)
        if type(palette)=="table" and self.env.typeof(palette[key])=="Color3" then return palette[key] end
        return C.fromRGB(table.unpack(fallback))
    end
    local function hex(value) return C.fromRGB(Preferences.rgb(value)) end
    local function luminance(c)
        local r,g,b=c.R,c.G,c.B
        if math.max(r,g,b)>1 then r/=255; g/=255; b/=255 end
        local function linear(x) return x<=.04045 and x/12.92 or ((x+.055)/1.055)^2.4 end
        return .2126*linear(r)+.7152*linear(g)+.0722*linear(b)
    end
    local function readable(chosen,bg)
        local a,b=luminance(chosen),luminance(bg)
        if (math.max(a,b)+.05)/(math.min(a,b)+.05)>=4.5 then return chosen end
        return b>.179 and C.fromRGB(0,0,0) or C.fromRGB(255,255,255)
    end
    local p={background=custom and hex(settings.CustomBackground) or color("background",light and {243,245,249} or {0,0,0}),
        panel=custom and hex(settings.CustomPanel) or color("panel",light and {222,228,237} or {50,50,50}),
        text=custom and hex(settings.CustomText) or color("text",light and {25,35,52} or {255,255,255}),
        user=color("user",light and {0,79,160} or {100,180,255}),
        assistant=color("assistant",light and {0,99,110} or {0,255,255})}
    if settings.UserColor~="Auto" then p.user=hex(settings.UserColor) end
    if settings.AssistantColor~="Auto" then p.assistant=hex(settings.AssistantColor) end
    p.text=readable(p.text,p.background); p.panelText=readable(p.text,p.panel)
    p.user=readable(p.user,p.background); p.assistant=readable(p.assistant,p.background)
    p.userText=settings.UserColor=="Auto" and p.text or p.user
    p.assistantText=settings.AssistantColor=="Auto" and p.text or p.assistant
    self.colors=p
    self.root.BackgroundColor3=p.background
    self.current.BackgroundColor3=p.background
    self.current.BackgroundTransparency=settings.ChatBackgroundTransparency
    for _,o in ipairs({self.header,self.inputPanel,self.settings,self.closeButton,self.historyButton,
        self.more,self.inputClose,self.clear}) do o.BackgroundColor3=p.panel end
    local legacyDefault=not light and not custom and palette==nil
    self.composer.BackgroundColor3=legacyDefault and C.fromRGB(64,64,64) or p.panel
    self.more.BackgroundColor3=legacyDefault and C.fromRGB(102,102,102) or p.panel
    for _,o in ipairs({self.box,self.title,self.inputClose,self.clear,self.closeButton,self.historyButton,self.more}) do o.TextColor3=p.panelText end
    self.greeting.TextColor3=p.text; self.subtitle.TextColor3=p.text
    self.notice.TextColor3=p.assistant
    self.memoryReviewHost.BackgroundColor3=p.panel;MemoryView.layoutReview(self)
    self.preview.TextColor3=readable(p.userText,p.panel)
    for _,o in ipairs(self.inputPanel:GetChildren()) do
        if (o:IsA("TextLabel") or o:IsA("TextButton")) and o~=self.preview then o.TextColor3=p.panelText; if o:IsA("TextButton") then o.BackgroundColor3=p.panel end end
    end
    for _,o in ipairs(self.settings:GetDescendants()) do
        if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
            o.TextColor3=p.panelText
            if not o:IsA("TextLabel") then o.BackgroundColor3=p.panel end
            if o.Name=="DangerConfirm" then o.BackgroundColor3=C.fromRGB(140,30,35);o.TextColor3=C.fromRGB(255,255,255) elseif o.Name=="DangerState" then o.TextColor3=C.fromRGB(230,75,75)end
        end
    end
    self.renderer:setTheme(p.text,settings.MessageTextSize,settings.MessageFont)
    self.renderer:setEducationOptions(settings)
end
function View:applyMessageSettings(key)
    if key=="NoLazyRender" then self.renderer:setNoLazy(self.state.settings.NoLazyRender) end
    self.greeting.Text=self.hereOpen and "HereChat" or "Welcome, "..self.state.settings.UserNickname
    if not self.hereOpen then self.subtitle.Text=self.state.settings.WelcomePrompt end
    MessageView.apply(self,key)
end
function View:status(message)
    if not self.destroyed then self.notice.Text=message or "Local-only • AI provider unavailable" end
end
function View:updatePreview()
    local chat=self.state:active()
    local text=self.box.Text
    local rendered,rich=Formatting.render(text,chat and chat.draftMarks)
    self.preview.RichText=rich; self.preview.TextSize=self.state.settings.MessageTextSize; self.preview.Font=self.env.Enum.Font[self.state.settings.MessageFont]
    self.preview.Text=text=="" and "Your draft preview appears here." or rendered
    self.preview.TextXAlignment=self.env.Enum.TextXAlignment[self.state.settings.UserAlignment]
    local width=math.max(65,math.floor(self.inputPanel.AbsoluteSize.X/self.env.scale(self.inputPanel)-20))
    local markKey={}
    for _,mark in ipairs(chat and chat.draftMarks or {}) do table.insert(markKey,mark.style..":"..mark.start..":"..mark.finish) end
    local key=text.."\0"..table.concat(markKey,",").."\0"..tostring(width)..self.state.settings.UserAlignment..tostring(self.opened and self.inputOpen)..self.state.settings.Theme..tostring(self.state.settings.MessageTextSize)..self.state.settings.MessageFont
    if self.previewKey==key and not self.previewCleanup.closed then return end
    self.previewKey=key
    self.previewCleanup:destroy(); self.previewCleanup=Cleanup.new()
    self.preview.Visible=true; self.previewHost.Visible=false
    if self.opened and self.inputOpen and text~="" then
        local ok,content=pcall(self.renderer.inline,self.renderer,self.previewCleanup,self.previewHost,text,
            chat and chat.draftMarks,width,self.state.settings.UserAlignment,self.colors.text)
        if ok and content then self.preview.Visible=false; self.previewHost.Visible=true
        else self.previewCleanup:destroy(); self.previewCleanup=Cleanup.new() end
    end
end
function View:refreshIconLibrary()
    self.iconCleanup:destroy(); self.iconCleanup=Cleanup.new()
    for _,o in ipairs(self.iconRows:GetChildren()) do if o~=self.iconLayout then o:Destroy() end end
    self.iconRows.Visible=self.iconOpen==true
    self.iconToggle.Text=self.iconOpen and "Close Icon Library" or "Icon Library"
    if not self.iconOpen then return end
    local names=Icons.names(); local size=12; local page=math.clamp(self.iconPage or 1,1,math.ceil(#names/size)); self.iconPage=page
    local U=self.env.UDim2
    for i=(page-1)*size+1,math.min(#names,page*size) do
        local name=names[i]; local icon=Icons.resolve(name,self.state.rendererAssets)
        local row=self:frame("Icon_"..name,self.iconRows,U.new(1,0,0,36),nil,nil,1); row.LayoutOrder=i
        self.iconCleanup:add(function() row:Destroy() end)
        local scope=self.renderer:scope(self.iconCleanup)
        local ok,preview=pcall(self.renderer.image,self.renderer,scope,row,"IconPreview",icon.image,icon.fallback,28,28)
        if ok and preview then preview.Position=U.fromOffset(2,4) else scope:destroy() end
        local b=self:button("Insert",row,name,U.new(1,-36,1,0),U.fromOffset(36,0),function() return self.app:insertIcon(name) end,self.iconCleanup)
        self.iconCleanup:connect(b.InputBegan,function() self:holdSelection() end)
    end
    local btn=self:button("NextIcons",self.iconRows,"Icons "..page.."/"..math.ceil(#names/size).." · Next",U.new(1,0,0,36),nil,function()
        self.iconPage=page%math.ceil(#names/size)+1; self:refreshIconLibrary()
    end,self.iconCleanup); btn.LayoutOrder=999
end
function View:refreshSettings() SettingsView.refresh(self) end
function View:syncDraft()
    self.syncing=true
    local chat=self.state:active(); local text=chat and chat.draft or ""
    local id=chat and chat.id
    if self.selectionChat~=id or self.box.Text~=text then self.selection=nil; self.heldSelection=nil end
    self.selectionChat=id
    if self.box.Text~=text then self.box.Text=text end
    self.box.TextEditable=not self.state.readOnly
    self.syncing=false
    self:updatePreview(); self:applyComposer()
end
function View:refreshHistory() HistoryView.refresh(self) end
function View:setHistoryCriteria(query,sort,filter) return HistoryView.criteria(self,query,sort,filter) end
function View:updateReadVisibility()
    local id
    if self.opened and not self.closing and self.window.Visible and self.chat.Visible and not self.settingsOpen and not self.removalModal then
        if self.hereOpen then if self.herePage==0 then id="here-chat" end
        elseif self.messagePage==0 then id=self.state.activeId end
    end
    if self.state:setVisibleChat(id) then self:refreshHistory() end
end
function View:requestRemoval(id,kind)
    if not id then return false,"Select a chat first." end
    local plan,reason=self.app:previewRemoval(id,kind)
    if not plan then return false,reason end
    self:showRemoval(plan); return true
end
function View:closeRemoval(cancel)
    if self.removalCleanup then self.removalCleanup:destroy(); self.removalCleanup=nil end
    self.removalModal=nil
    if cancel then self.app:cancelRemoval() end
    if not self.destroyed then self:updateReadVisibility() end
end
function View:showRemoval(plan)
    self:closeRemoval(false)
    self.removalCleanup=Cleanup.new(); local scope=self.removalCleanup
    local U,E=self.env.UDim2,self.env.Enum
    local modal=self:frame("RemovalConfirmation",self.root,U.new(.94,0,.9,0),U.fromScale(.03,.05),self.colors.panel,0)
    modal.ZIndex=20; modal.Active=true; self:corner(modal,8); self.removalModal=modal
    scope:add(function() pcall(function() modal:Destroy() end) end)
    local title=self:label("ConfirmTitle",modal,plan.kind=="delete" and "Delete chat permanently?" or "Remove oldest messages permanently?",U.new(1,-12,0,44),U.fromOffset(6,4),18)
    title.ZIndex=21; title.TextColor3=self.colors.panelText
    local summary=self:label("RemovalSummary",modal,plan.title.." · "..plan.count.." messages"..(plan.kind=="delete" and (" · Draft "..plan.draftBytes.." B · "..plan.pendingAttachments.." pending attachments · Request "..plan.requestState..(plan.retryable and " · Retry snapshot will be discarded" or "")) or ""),
        U.new(1,-12,0,54),U.fromOffset(6,48),14); summary.ZIndex=21; summary.TextColor3=self.colors.panelText
    local preview,layout=self:list("RemovalPreview",modal,U.new(1,-12,1,-200),U.fromOffset(6,104),self.colors.background,0,5)
    preview.ZIndex=21
    local page=1
    local function show()
        for _,child in ipairs(preview:GetChildren()) do if child~=layout then child:Destroy() end end
        local first=(page-1)*10+1
        for i=first,math.min(#plan.entries,page*10) do
            local entry=plan.entries[i]
            local label=self:label("Preview_"..entry.id,preview,"#"..entry.id.." · "..entry.role.." · "..History.date(entry.createdAt,self.options.formatDate).."\n"..entry.excerpt,
                U.new(1,-6,0,0),nil,14)
            label.AutomaticSize=E.AutomaticSize.Y; label.ZIndex=22; label.TextColor3=self.colors.text; label.LayoutOrder=i
        end
        if #plan.entries==0 then local l=self:label("EmptyPreview",preview,"No stored messages. Draft and pending attachments will be removed.",U.new(1,-8,0,60),nil,14); l.ZIndex=22; l.TextColor3=self.colors.text end
    end
    local nextButton=self:button("PreviewPage",modal,"Next preview page",U.new(1,-12,0,30),U.new(0,6,1,-92),function()
        page=page%math.max(1,math.ceil(#plan.entries/10))+1; show()
    end,scope); nextButton.ZIndex=21; nextButton.Visible=#plan.entries>10
    local cancel=self:button("CancelRemoval",modal,"Cancel",U.new(.45,0,0,44),U.new(.04,0,1,-52),function() self:closeRemoval(true) end,scope); cancel.ZIndex=21
    local confirm=self:button("ConfirmRemoval",modal,"Permanently remove",U.new(.47,0,0,44),U.new(.49,0,1,-52),function()
        local ok,reason=self.app:confirmRemoval(plan.token)
        self:closeRemoval(not ok)
        if not ok then self:status(reason) end
    end,scope); confirm.ZIndex=21; confirm.BackgroundColor3=self.env.Color3.fromRGB(160,45,50)
    show(); self:updateReadVisibility()
end
local MESSAGE_PAGE=30
function View:visualWidth()
    return math.max(80,math.floor((self.current.AbsoluteSize.X/self.env.scale(self.current)-12)*.9-4))
end
function View:queueVisualResize()
    if self.destroyed or not self.opened or not self.hasVisualMessages or self.visualResizeQueued
        or math.abs(self:visualWidth()-(self.renderWidth or 0))<8 or not self.env.defer then return end
    self.visualResizeQueued=true
    local chat=self.state.activeId
    local here,page=self.hereOpen,self.messagePage
    self.env.defer(function()
        self.visualResizeQueued=false
        if self.destroyed or not self.opened or not self.hasVisualMessages then return end
        if self.state.activeId~=chat or self.hereOpen~=here or self.messagePage~=page then
            self:queueVisualResize();return
        end
        if math.abs(self:visualWidth()-(self.renderWidth or 0))>=8 then
            self.pendingScroll=self.current.CanvasPosition.Y
            self:renderMessages()
        end
    end)
end
function View:renderMessages()
    local currentId=self.hereOpen and "here-chat" or self.state.activeId
    local currentPage=self.hereOpen and self.herePage or self.messagePage
    local same=self.renderedChatId==currentId and self.renderedPage==currentPage
    local oldY=self.current.CanvasPosition.Y
    local oldMax=math.max(0,self.current.AbsoluteCanvasSize.Y-self.current.AbsoluteWindowSize.Y)
    local preserve=self.pendingScroll
    if preserve==nil and same and oldY<oldMax-12 then preserve=oldY end
    if self.characters then self.characters:detachPet() end
    self.visualCleanup:destroy(); self.visualCleanup=Cleanup.new(); self.hasVisualMessages=false; self.messageRows={}
    self.renderWidth=self:visualWidth()
    self.messageCleanup:destroy(); self.messageCleanup=Cleanup.new()
    for _,obj in ipairs(self.current:GetChildren()) do
        if obj~=self.messageLayout then obj:Destroy() end
    end
    local U,E=self.env.UDim2,self.env.Enum
    local chat=self.hereOpen and self.state.here or self.state:active()
    self.renderEpoch=(self.renderEpoch or 0)+1
    local messages=chat and chat.messages or {}
    local n=#messages
    self.welcome.Visible=n==0
    self.current.Visible=true
    self.greeting.Text=self.hereOpen and "HereChat" or "Welcome, "..self.state.settings.UserNickname
    self.subtitle.Text=self.hereOpen and (self.state.here.available and "Local host feed · read-only" or "No authorized HereChat connection is available.") or self.state.settings.WelcomePrompt
    self.title.Text=self.hereOpen and "HereChat" or (chat and chat.title or "Welcome")
    if n==0 then self.renderedChatId=currentId;self.renderedPage=0;self.pendingScroll=nil;self.scrollRequest=nil; self:updateReadVisibility(); if self.characters then self.characters:sync() end; return end
    local pageIndex=math.clamp(self.hereOpen and self.herePage or self.messagePage,0,math.floor((n-1)/MESSAGE_PAGE))
    if self.hereOpen then self.herePage=pageIndex else self.messagePage=pageIndex end
    local last=n-pageIndex*MESSAGE_PAGE
    local first=math.max(1,last-MESSAGE_PAGE+1)
    local function page(name,text,order,step)
        local b=self:button(name,self.current,text,U.new(1,-12,0,36),nil,function()
            if self.hereOpen then self.herePage+=step else self.messagePage+=step end; self:renderMessages()
        end,self.messageCleanup)
        b.LayoutOrder=order
    end
    if first>1 then page("OlderMessages","Older messages",0,1) end
    for i=first,last do
        local m=messages[i]
        local user=m.role=="user"
        local alignment=user and self.state.settings.UserAlignment or "Left"
        local color=user and self.colors.user or (m.role=="system" and self.colors.text or self.colors.assistant)
        local name=user and self.state.settings.UserNickname or (m.role=="assistant" and self.state.settings.AINickname or "System")
        if m.fixture then name="Test fixture · "..name end
        local row=self:frame("MessageOut",self.current,U.new(1,-12,0,0),nil,nil,1)
        row.AutomaticSize=E.AutomaticSize.Y; row.LayoutOrder=i
        local rowLayout=self:make("UIListLayout","UIListLayout",row,{SortOrder=E.SortOrder.LayoutOrder,Padding=self.env.UDim.new(0,5),HorizontalAlignment=E.HorizontalAlignment[alignment]})
        local label=self:label("Name",row,name,U.new(.9,0,0,19),nil,12)
        label.TextXAlignment=E.TextXAlignment[alignment]; label.TextColor3=color; label.LayoutOrder=0
        local meta={message=m,row=row,rowLayout=rowLayout,label=label,chatId=self.hereOpen and "here-chat" or chat.id}
        self.messageRows[m.id]=meta
        self.visualCleanup:add(function() if meta.bodyScope then meta.bodyScope:destroy() end end)
        MessageView.mount(self,meta); MessageView.appearance(self,meta);MemoryView.references(self,meta)
        self.messageCleanup:add(function() if meta.memoryScope then meta.memoryScope:destroy() end end)
        if m.attachments and #m.attachments>0 then
            local names={}; for _,f in ipairs(m.attachments) do table.insert(names,f.name) end
            local fileLabel=self:label("Attachments",row,"Attached: "..table.concat(names,", "),U.new(1,0,0,20),nil,13)
            fileLabel.AutomaticSize=E.AutomaticSize.Y; fileLabel.TextColor3=self.colors.text; fileLabel.LayoutOrder=2; meta.attachmentLabel=fileLabel
        end
    end
    if pageIndex>0 then page("NewerMessages","Newer messages",n+1,-1) end
    self.renderedChatId=currentId;self.renderedPage=pageIndex
    self:scheduleScroll(preserve,pageIndex==0)
    self.pendingScroll=nil; self:updateReadVisibility(); if self.characters then self.characters:sync() end
end
-- Only one deferred scrolling callback can be outstanding.
function View:scheduleScroll(position, bottom)
    self.scrollRequest={epoch=self.renderEpoch,position=position,bottom=bottom,initialY=self.current.CanvasPosition.Y}
    if self.scrollQueued or not self.env.defer then return end
    self.scrollQueued=true
    self.env.defer(function()
        self.scrollQueued=false
        local request=self.scrollRequest; self.scrollRequest=nil
        if not request or self.destroyed or not self.opened or self.renderEpoch~=request.epoch then return end
        -- A newer user scroll wins over a stale deferred restore.
        if math.abs(self.current.CanvasPosition.Y-request.initialY)>1 then return end
        local maximum=math.max(0,self.current.AbsoluteCanvasSize.Y-self.current.AbsoluteWindowSize.Y)
        local y=request.position~=nil and math.clamp(request.position,0,maximum) or (request.bottom and maximum or 0)
        self.current.CanvasPosition=self.env.Vector2.new(0,y)
    end)
end
function View:rememberViewport()
    if self.hereOpen then return end
    local id=self.state.activeId
    if id then
        self.viewports[id]={page=self.messagePage, y=self.current.CanvasPosition.Y}
    end
end
function View:restoreViewport(id)
    local saved=id and self.viewports[id]
    self.messagePage=saved and saved.page or 0
    self.pendingScroll=saved and saved.y or nil
end
function View:captureSelection()
    if self.syncing or self.destroyed or not self.box:IsFocused() then return end
    local chat=self.state:active()
    if not chat then return end
    local pos=self.box.CursorPosition
    local selection=self.box.SelectionStart
    if type(selection)~="number" or selection<1 then selection=pos end
    local a,b=Formatting.range(self.box.Text,pos,selection)
    if a then self.selection={id=chat.id,text=self.box.Text,a=pos,b=selection,focused=self.box:IsFocused()} end
end
function View:holdSelection()
    self:captureSelection()
    self.heldSelection=self.selection and table.clone(self.selection) or nil
end
function View:getSelection()
    local held=self.heldSelection; self.heldSelection=nil
    self:captureSelection()
    local chat=self.state:active()
    local s=held or self.selection
    if chat and s and s.id==chat.id and s.text==chat.draft then return s.a,s.b end
    local pos=chat and #chat.draft+1 or 1
    return pos,pos
end
function View:restoreSelection(a,b,restoreFocus)
    local chat=self.state:active()
    if not chat or not Formatting.range(chat.draft,a,b) then return end
    local focused=restoreFocus or self.box:IsFocused() or (self.selection and self.selection.id==chat.id and self.selection.focused)
    if focused then
        pcall(function()
            if not self.box:IsFocused() then self.box:CaptureFocus() end
            self.box.CursorPosition=a
            self.box.SelectionStart=a==b and -1 or b
        end)
    end
    self.selection={id=chat.id,text=chat.draft,a=a,b=b,focused=focused}
end
function View:updateRequestControls()
    if self.destroyed then return end
    local chat=self.state:active()
    local status=self.app.engine:status(chat and chat.id)
    self.send.Text=(status.state=="generating" or status.memory=="Retrieving Relevant Chats") and "■" or "✓"
    local busy=status.state=="generating" or status.memory=="Retrieving Relevant Chats"
    self.send.BackgroundColor3=busy and self.env.Color3.fromRGB(150,50,50) or self.env.Color3.fromRGB(0,128,0)
    self.send.TextColor3=busy and self.env.Color3.fromRGB(255,255,255) or self.env.Color3.fromRGB(0,255,0)
    self.retryButton.Visible=status.retryable and not self.state.readOnly
    self.notice.Size=self.env.UDim2.new(1,self.retryButton.Visible and -82 or -16,0,28)
    local level=chat and chat.reasoning or "Off"
    local cap=self.app.engine:capabilities()
    if self.searchButton then self.searchButton.Text="Web search: "..(chat and chat.searchMode or "Off")..(cap and cap.search and "" or " (unsupported)") end
    if self.searchConsent and self.searchConsent.chatId~=self.state.activeId then self.app.sandbox:decide(self.searchConsent.id,"deny");self.searchConsent=nil;self.searchReview.Text="" end
    self.reasoningButton.Text="Think Harder: "..level..(level~="Off" and (not cap or not table.find(cap.reasoning,level)) and " (unsupported)" or "")
    self.modelLabel.Text=cap and ((cap.kind=="fixture" and "Test fixture: " or "Model: ")..cap.model) or "AI provider unavailable"
    self.addAttachment.Text=self.app.attachments.job and "Cancel file selection" or "Select attachment"
    if cap and cap.gateway then
        local metric=status.usage
        local tail=metric and ("\nLast: "..tostring(status.model).." · "..(metric.totalTokens and (metric.totalTokens.." tokens") or "tokens unavailable")..(metric.latencyMs and (" · "..metric.latencyMs.." ms") or "")) or ""
        self.modelLabel.Text="LIVE · "..cap.model.." (tap to switch)"..tail
        self.searchButton.Active=cap.search;self.searchButton.AutoButtonColor=cap.search
        self.addAttachment.Active=cap.attachments;self.addAttachment.AutoButtonColor=cap.attachments
        if not cap.attachments then self.addAttachment.Text="Attachments unsupported in live QA" end
    end
    MemoryView.review(self)
end
function View:refreshAttachments()
    if self.destroyed then return end
    self.attachmentCleanup:destroy(); self.attachmentCleanup=Cleanup.new()
    for _,o in ipairs(self.attachmentRows:GetChildren()) do if o~=self.attachmentLayout then o:Destroy() end end
    local files=self.app.attachments:list(self.state.activeId)
    self.attachmentTitle.Text="Attachments ("..#files..")"
    self.more.Text=#files>0 and ("••• "..#files) or "•••"
    local U=self.env.UDim2
    for i,f in ipairs(files) do
        local id=f.id
        local row=self:button(id,self.attachmentRows,"Remove · "..f.name.." ("..f.size.." B)",U.new(1,0,0,44),nil,
            function() return self.app:removeAttachment(id) end,self.attachmentCleanup)
        row.LayoutOrder=i*3
        local ownerId=self.state.activeId
        local preview=self:label("AttachmentPreview_"..id,self.attachmentRows,"",U.new(1,0,0,0),nil,13)
        preview.LayoutOrder=i*3+2;preview.AutomaticSize=self.env.Enum.AutomaticSize.Y;preview.Visible=false
        local toggle=self:button("Preview_"..id,self.attachmentRows,"Preview text",U.new(1,0,0,32),nil,function()
            if self.state.activeId~=ownerId then return false,"Attachment preview unavailable." end
            if preview.Visible then preview.Visible=false;preview.Text="";return true end
            local text,why=self.app.attachments:preview(ownerId,id)
            preview.Text=text or "Preview unavailable for this file.";preview.Visible=true;return true
        end,self.attachmentCleanup);toggle.LayoutOrder=i*3+1
    end
    self:updateRequestControls()
end
function View:refresh()
    self.iconOpen=false; self:refreshIconLibrary()
    self:refreshSettings(); self:refreshHistory(); self:syncDraft(); self:renderMessages(); self:refreshAttachments(); self:applyLayout()
end
function View:toggleSettings()
    MemoryView.close(self)
    self.settingsOpen=not self.settingsOpen; self.historyOpen=false; self.inputOpen=false; self.iconOpen=false; self:refreshIconLibrary()
    self.box:ReleaseFocus()
    self:refreshSettings(); self:applyLayout(); self:updatePreview()
end
function View:applyLayout()
    if self.destroyed then return end
    local U=self.env.UDim2
    local scale=self.env.scale(self.parent)
    local p=self.parent.AbsoluteSize
    local g=Layout.window(p.X/scale,p.Y/scale)
    self.narrow=g.narrow
    local multiplier=self.hostScale.Scale
    self.root.Size=U.fromScale(math.min(g.width,.96/multiplier),math.min(g.height,.90/multiplier))
    local drawer=g.narrow and self.historyOpen
    self.sidebar.Visible=not g.narrow or drawer
    self.drawerBack.Visible=drawer
    self.history.Size=U.new(1,-8,1,drawer and -190 or -146)
    self.sidebar.Size=U.fromScale(g.sidebar,1)
    self.window.Visible=not drawer
    self.window.Position=g.narrow and U.fromOffset(0,0) or U.new(.3,5,0,0)
    self.window.Size=g.narrow and U.fromScale(1,1) or U.new(.7,-5,1,0)
    self.historyButton.Visible=g.narrow
    self.send.Active=not self.state.readOnly
    self.clear.Active=not self.state.readOnly
    self.newButton.Active=not self.state.readOnly
    self.chat.Visible=not self.settingsOpen
    self.settingsPage.Visible=self.settingsOpen
    self.renderer:setEducationalVisible(self.opened and not drawer and not self.hereOpen and (not self.settingsOpen or self.toolPanel and self.toolPanel.projectMounted==true))
    self.setButton.Image=self.settingsOpen and Branding.settingsOpen or Branding.settings
    self:applyComposer(); self:queueVisualResize(); if self.inputOpen then self:updatePreview() end
    HistoryView.updateTweens(self); self:updateReadVisibility()
    if self.characters then self.characters:sync() end
    CharacterSettings.visibility(self); ToolPanel.visibility(self)
end
function View:applyComposer()
    if self.destroyed or self.layoutBusy then return end
    self.layoutBusy=true
    local U=self.env.UDim2
    local scale=self.env.scale(self.chat)
    local available=self.chat.AbsoluteSize.Y/scale
    self.composer.Visible=not self.hereOpen
    if self.hereOpen then self.chatFrame.Size=U.new(1,0,1,0); self.inputPanel.Visible=false; self.memoryReviewHost.Visible=false; self.layoutBusy=false; return end
    local width=math.max(30,self.editorScroll.AbsoluteSize.X/scale-5)
    local measured=self.env.measure(self.box.Text,self.box.TextSize,self.box.Font,width)
    local keyboard=self.env.keyboardTop()
    local bottom=self.chat.AbsolutePosition.Y+self.chat.AbsoluteSize.Y
    local overlap=keyboard and math.max(0,(bottom-keyboard)/scale) or 0
    local g=Layout.composer(available,measured,overlap,self.state.settings.AutoResizeInput)
    local buttonSide=math.max(1,math.min(40,g.composer-6))
    self.send.Size=U.fromOffset(buttonSide,buttonSide);self.more.Size=U.fromOffset(buttonSide,buttonSide)
    self.send.Position=U.new(1,-2*buttonSide-5,1,-buttonSide-3);self.more.Position=U.new(1,-buttonSide-2,1,-buttonSide-3)
    self.composer.Size=U.new(1,0,0,g.composer)
    self.composer.Position=U.new(0,0,1,-g.composer-g.keyboard)
    self.chatFrame.Size=U.new(1,0,0,g.scroll)
    local boxHeight=math.max(measured+6,g.composer-6)
    self.box.TextYAlignment=boxHeight>g.composer and self.env.Enum.TextYAlignment.Top or self.env.Enum.TextYAlignment.Center
    self.box.Size=U.new(1,-5,0,boxHeight)
    self.editorScroll.CanvasSize=U.fromOffset(0,boxHeight)
    local panelWidth=math.min(300,math.max(1,self.chatFrame.AbsoluteSize.X/scale-10))
    self.inputPanel.Size=self.narrow and U.new(1,-10,0,g.panel) or U.fromOffset(panelWidth,g.panel)
    self.inputPanel.Position=self.narrow and U.fromOffset(5,5) or U.new(1,-panelWidth-5,0,5)
    local panelVisible=self.opened and self.inputOpen and not self.settingsOpen and not (self.narrow and self.historyOpen) and g.panel>=36
    self.inputPanel.Visible=panelVisible and not self.memoryReviewActive
    self.memoryReviewHost.Size=U.new(1,-10,0,g.panel)
    self.memoryReviewHost.Visible=panelVisible and self.memoryReviewActive==true
    MemoryView.layoutReview(self)
    self.layoutBusy=false
    self:followCursor()
    if self.characters then self.characters:sync() end
end
function View:followCursor()
    if self.destroyed or not self.box:IsFocused() then return end
    local pos=self.box.CursorPosition
    if pos<1 then return end
    local scale=self.env.scale(self.chat)
    local visible=self.editorScroll.AbsoluteWindowSize.Y/scale
    local width=math.max(30,self.editorScroll.AbsoluteSize.X/scale-5)
    local before=self.box.Text:sub(1,pos-1)
    local y=self.env.measure(before,self.box.TextSize,self.box.Font,width)
    local top=self.editorScroll.CanvasPosition.Y
    if y>top+visible-5 then top=y-visible+5 elseif y-self.box.TextSize<top then top=y-self.box.TextSize end
    self.editorScroll.CanvasPosition=self.env.Vector2.new(0,math.max(0,top))
end
function View:open()
    self.opened=true; self.root.Visible=true; self:restoreViewport(self.state.activeId); self:applyLayout(); self:refresh()
end
function View:close()
    MemoryView.close(self);MemoryView.clearReview(self)
    self.closing=true
    self:rememberViewport()
    self:closeRemoval(true)
    if self.renameRow then self.renameRow.title:ReleaseFocus() end
    self.inputOpen=false; self.historyOpen=false
    self.renderEpoch=(self.renderEpoch or 0)+1
    self.box:ReleaseFocus()
    self.selection=nil; self.heldSelection=nil
    for _,o in pairs(self.settingFields) do if o:IsA("TextBox") then o:ReleaseFocus() end end
    self.searchConsent=nil;if self.searchReview then self.searchReview.Text="" end
    self.opened=false; self.inputPanel.Visible=false; self.root.Visible=false
    self.renderer:setEducationalVisible(false)
    if self.characters then self.characters:hide() end
    CharacterSettings.close(self); ToolPanel.close(self)
    self.state:setVisibleChat(nil); HistoryView.stopTweens(self); self.closing=false
    self.visualCleanup:destroy(); self.previewCleanup:destroy(); self.iconOpen=false; self:refreshIconLibrary()
end
function View:destroy(rootAlreadyDestroying)
    if self.destroyed then return end
    MemoryView.close(self);MemoryView.clearReview(self)
    self.destroyed=true; self.opened=false; self.scrollRequest=nil
    self:closeRemoval(true); HistoryView.destroy(self)
    CharacterSettings.close(self); ToolPanel.close(self)
    if self.characters then self.characters:destroy() end
    table.clear(self.viewports); table.clear(self.displayExpanded)
    self.visualCleanup:destroy(); self.previewCleanup:destroy(); self.iconCleanup:destroy()
    self.historyCleanup:destroy(); self.messageCleanup:destroy(); self.attachmentCleanup:destroy(); self.cleanup:destroy()
    if self.root and not rootAlreadyDestroying then self.root:Destroy() end
end
return View
