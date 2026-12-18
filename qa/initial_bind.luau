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
