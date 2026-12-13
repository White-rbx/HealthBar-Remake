-- Mount one stable hierarchy in the existing Settings scroller.
local Tree=if script then require(script.Parent.Parent.Personalization.SettingsTree) else require("../Personalization/SettingsTree")
local CharacterSettings=if script then require(script.Parent.Parent.Personalization.CharacterSettings) else require("../Personalization/CharacterSettings")
local Sandbox=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Instructor=if script then require(script.Parent.Parent.IntelligentUI.Instructor) else require("../IntelligentUI/Instructor")
local ToolPanel=if script then require(script.Parent.ToolPanel) else require("./ToolPanel")
local MemoryView=if script then require(script.Parent.Parent.Memory.MemoryView) else require("../Memory/MemoryView")
local Settings={}
function Settings.plan(v)
    local plan=v.settingsTree:plan(v.state.settings.SettingsUsageSort)
    for id,m in pairs(v.settingsMounted) do
        local p=plan[id]
        m.shell.Visible=p.visible
        m.shell.LayoutOrder=p.order+(m.root and 10 or 0)
        if m.header then
            m.body.Visible=p.expanded
            m.header.Text=(p.expanded and "▼ " or "▶ ")..v.settingsTree.entries[id].label
        end
    end
    CharacterSettings.visibility(v); ToolPanel.visibility(v)
end
function Settings.build(v)
    local U,E=v.env.UDim2,v.env.Enum
    v.characterExpansionDefaults=table.clone(v.state.settingsExpanded)
    v.settingsTree=Tree.new(v.state.settingsExpanded,v.state.settingsUsage)
    v.settingsMounted={}; v.settingFields={}; v.settingKinds={}
    local back=v:button("BackToChat",v.settings,"Back to Chat",U.new(1,-12,0,40),nil,function() v:toggleSettings() end); back.LayoutOrder=0
    local search=v:make("TextBox","SettingsSearch",v.settings,{Size=U.new(1,-12,0,38),LayoutOrder=1,Text="",PlaceholderText="Search settings",
        Font=E.Font.SourceSans,TextSize=16,TextWrapped=false,ClearTextOnFocus=false,BackgroundColor3=v.env.Color3.fromRGB(64,64,64),
        TextColor3=v.env.Color3.fromRGB(255,255,255),BorderSizePixel=0,RichText=false})
    v:corner(search,6); v.settingsSearch=search
    v.cleanup:connect(search:GetPropertyChangedSignal("Text"),function()
        if v.settingsTree:search(search.Text) then Settings.plan(v) else search.Text=v.settingsTree.query end
    end)
    local function stack(name,parent)
        local f=v:frame(name,parent,U.new(1,-8,0,0),nil,nil,1)
        f.AutomaticSize=E.AutomaticSize.Y
        v:make("UIListLayout","UIListLayout",f,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,5),
            HorizontalAlignment=E.HorizontalAlignment.Center})
        return f
    end
    -- Original category accents/icons; keep expanded tree, labels and tap targets.
    local categoryStyle={
        Personalization={{145,185,255},"114567720540659"},
        ChatSettings={{100,190,255},"112345482432498"},
        NativeUISettings={{130,197,247},"89644754139307"},
        SandboxGroup={{130,175,240},"119765975153029"},
        Memory={{160,140,255},"116902501990569"},
        ProjectGroup={{130,197,247},"77937190465422"},
        API={{80,200,255},"133181135528313"},
        SavedResponses={{235,190,120},"122894934359450"},
        HistorySettings={{130,190,255},"70375455140492"},
        WorkspaceUsage={{155,210,165},"115214641333880"},
        Updates={{255,170,90},"70375455140492"},
        Commands={{100,185,255},"90385430770591"},
    }
    -- Actual supported original addset Frame and Inside construction. The
    -- current validated tree owns visibility, search, setting mutation and the
    -- existing 40-pixel native header preserves touch targets.
    local originalNames={SandboxGroup="ArcsenSandbox",NativeUISettings="NativeRendering",HistorySettings="WorkspaceHistory"}
    local function addset(id,label,parent,keywords)
        assert(v.settingsTree:addset(id,label,parent,"category",nil,keywords))
        local style=categoryStyle[id]
        local settings=parent and v.settingsMounted[parent].body or v.settings
        local name=parent and id.."Group" or originalNames[id] or id
        local r,g,b=255,255,255
        if style then r,g,b=table.unpack(style[1]) end
        local UDim2,Enum,Color3=U,E,v.env.Color3
        local Instance={new=function(kind)return v:make(kind,kind,settings,{})end}
        local function Corner(_,radius,obj) v:corner(obj,radius) end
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

        local shell=Body_s
        shell.Size=U.new(1,-8,0,0)
        if parent or not style then shell.BackgroundTransparency=1;shell.BorderSizePixel=0 end
        v:make("UIListLayout","UIListLayout",shell,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,5),
            HorizontalAlignment=E.HorizontalAlignment.Center})
        local header=v:button(id.."Header",shell,label,U.new(1,0,0,40),nil,function()
            v.settingsTree:toggle(id); Settings.plan(v)
        end); header.LayoutOrder=0
        header.BorderMode=E.BorderMode.Inset;header.BorderSizePixel=3
        if style then
            local accent=v.env.Color3.fromRGB(table.unpack(style[1]))
            v:make("UIStroke","CategoryStroke",header,{Color=accent,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
            v:make("ImageLabel","CategoryIcon",header,{Image="rbxassetid://"..style[2],ImageColor3=accent,
                Size=U.fromOffset(16,16),Position=U.new(0,5,.5,-8),BackgroundTransparency=1,ScaleType=E.ScaleType.Fit})
            v:make("UIPadding","CategoryPadding",header,{PaddingLeft=v.env.UDim.new(0,24),PaddingRight=v.env.UDim.new(0,4)})
        end
        -- Original addset L3051–3060: same independently expanded body.
        Instance={new=function(kind)return v:make(kind,kind,Body_s,{})end}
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
        local body=fm
        body.Size=U.new(1,-8,0,0);body.Position=U.fromOffset(0,0);body.BorderSizePixel=0;body.LayoutOrder=1
        v:make("UIListLayout","UIListLayout",body,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,5),
            HorizontalAlignment=E.HorizontalAlignment.Center})
        local mounted={shell=shell,header=header,body=body,root=parent==nil}
        v.settingsMounted[id]=mounted; v.settingsGroups[label]=mounted; v.settingsGroups[id]=mounted
    end
    local group=addset
    local function control(key,label,parent,kind,values,keywords,action)
        local id=key
        assert(v.settingsTree:addset(id,label,parent,"control",key,keywords))
        local shell=stack(id.."Row",v.settingsMounted[parent].body)
        v.settingsMounted[id]={shell=shell,root=false}
        local c
        if kind=="field" then
            local caption=v:label(key.."Label",shell,label,U.new(1,0,0,23),nil,15); caption.LayoutOrder=0
            c=v:make("TextBox",key,shell,{Text=tostring(v.state.settings[key]),Size=U.new(1,0,0,42),TextSize=16,
                Font=E.Font.SourceSans,TextColor3=v.env.Color3.fromRGB(255,255,255),BackgroundColor3=v.env.Color3.fromRGB(64,64,64),
                ClearTextOnFocus=false,TextWrapped=true,RichText=false,BorderSizePixel=0,LayoutOrder=1})
            v:corner(c,5)
            v.cleanup:connect(c.FocusLost,function()
                if v.opened then v.app:_action(function() return v.app:setSetting(key,c.Text) end); Settings.refresh(v) end
            end)
        else
            c=v:button(key,shell,label,U.new(1,0,0,40),nil,action or function()
                local index=table.find(values,v.state.settings[key]) or 1
                return v.app:setSetting(key,values[index%#values+1])
            end)
        end
        v.settingFields[key]=c; v.settingKinds[key]={kind=kind,label=label}
    end
    group("API","API Settings",nil,"provider model capability")
    control("NativeProviderStatus","Provider / model availability","API","action",nil,"provider model fixture",function()
        local c=v.app:getCapabilities()
        if c then v:status("Provider: "..tostring(c.model or c.name or "configured").." • see request status") else v:status("Provider unavailable in this host.") end
        return true
    end)
    ToolPanel.register(v,group,control)
    group("Personalization","Personalization",nil,"nickname appearance theme")
    group("Memory","Memory","Personalization","recall historical chat privacy")
    control("GlobalMemory","Global Memory","Memory","cycle",{false,true})
    control("MemorySummary","Memory Summary","Memory","action",nil,"saved information",function() MemoryView.manage(v,"summary");return true end)
    control("ReferenceChatHistory","Reference Chat History","Memory","cycle",{"On Request","Auto","Off"})
    control("MaximumReferencedChats","Maximum Referenced Chats (1–10)","Memory","field")
    control("MemoryAutoConsent","Enable automatic LOCAL recall for this mount","Memory","action",nil,"opt in",function()
        local mem=v.app.engine.memory;local ok=mem:setAuto(not mem.auto);if ok then Settings.refresh(v) end;return ok,"Memory unavailable."
    end)
    control("ManageChatExclusions","Manage Chat Exclusions","Memory","action",nil,"source destination inclusion privacy",function() MemoryView.manage(v,"privacy");return true end)
    group("Identity","Identity","Personalization","name welcome greeting")
    control("AINickname","AI Nickname","Identity","field",nil,"assistant name")
    control("UserNickname","User Nickname","Identity","field",nil,"user name")
    control("WelcomePrompt","Welcome Message","Identity","field",nil,"welcome text")
    group("PersonalityGroup","Personality","Personalization","teaching style instructor")
    control("Personality","Personality","PersonalityGroup","cycle",Instructor.PERSONALITIES,"default friendly professional technical creative instructor")
    group("InstructorGroup","Instructor","PersonalityGroup","learning teaching")
    group("LearningPreferences","Learning Preferences","InstructorGroup","level difficulty explanation")
    control("LearningLevel","Learning level","LearningPreferences","cycle",Instructor.LEVELS,"automatic beginner intermediate advanced")
    control("TeachingMode","Teaching preference","LearningPreferences","cycle",Instructor.MODES,"direct step-by-step guided")
    group("Appearance","Appearance","Personalization","theme color typography")
    control("Theme","Theme","Appearance","cycle",{"Host","Dark","Light","Custom"})
    control("AssistantColor","AI message color (HEX/RGB or Auto)","Appearance","field",nil,"assistant message colour")
    control("UserColor","User message color (HEX/RGB or Auto)","Appearance","field",nil,"user colour")
    group("CustomTheme","Custom Theme","Appearance","custom colors")
    control("CustomBackground","Custom chat background (HEX/RGB)","CustomTheme","field")
    control("CustomPanel","Custom panel color (HEX/RGB)","CustomTheme","field")
    control("CustomText","Custom text color (HEX/RGB)","CustomTheme","field")
    group("Typography","Typography","Appearance","font text size")
    control("MessageTextSize","Message text size (12–24)","Typography","field")
    control("MessageFont","Message font","Typography","cycle",{"SourceSans","Gotham","Code"})
    control("UserAlignment","User Message Alignment","Typography","cycle",{"Right","Left"})
    CharacterSettings.register(v,group,control)
    v.characterExpansionDefaults=nil
    group("ChatSettings","Chat Settings",nil,"chat message display history")
    group("ComposerSettings","Composer","ChatSettings","input")
    control("AutoResizeInput","Auto Resize Input","ComposerSettings","cycle",{true,false})
    group("DisplaySettings","Display","ChatSettings","visual")
    control("NoLazyRender","No Lazy Render","DisplaySettings","cycle",{false,true})
    control("ChatBackgroundTransparency","Chat Background Transparency (0–1)","DisplaySettings","field",nil,"opacity")
    control("ChatTextLimit","Chat Text Limit (No Limit or 50–32768)","DisplaySettings","field")
    control("ChatHeightLimit","Chat Height Limit (None or 100–1000)","DisplaySettings","field")
    group("HistorySettings","Chat History",nil,"history storage retention save")
    control("RetentionMessages","Retention messages (150–10000)","HistorySettings","field")
    control("ApplyRetention","Review retention cleanup for current chat","HistorySettings","action",nil,"retention deletion",function()
        if v.hereOpen then return false,"Select a normal chat first." end
        return v:requestRemoval(v.state.activeId,"retention")
    end)
    control("SaveState","Save local state using authorized storage","HistorySettings","action",nil,"persistence",function() return v.app:saveState() end)
    group("SavedResponses","Saved Responses",nil,"bookmark response search title export")
    control("OpenSavedResponses","Browse saved responses","SavedResponses","action",nil,"search bookmark",function()
        v.savedResponsesOpen=true;Settings.refreshSaved(v,true);return true
    end)
    local holder=stack("SavedResponsesCollection",v.settingsMounted.SavedResponses.body);holder.Visible=false;holder.LayoutOrder=1000
    v.savedResponsesHost=holder
    v.savedQuery=v:make("TextBox","SearchSavedResponses",holder,{Size=U.new(1,-8,0,38),Text="",PlaceholderText="Search titles or responses",
        RichText=false,ClearTextOnFocus=false,TextSize=16,TextColor3=v.env.Color3.fromRGB(255,255,255),BackgroundColor3=v.env.Color3.fromRGB(64,64,64),LayoutOrder=0})
    v:corner(v.savedQuery,5)
    v.savedRows=stack("SavedResponseRows",holder);v.savedRows.LayoutOrder=1
    v.savedPage=1
    v.savedBack=v:button("SavedPrevious",holder,"Previous page",U.new(1,-8,0,32),nil,function() v.savedPage=math.max(1,v.savedPage-1);Settings.refreshSaved(v,true) end);v.savedBack.LayoutOrder=2
    v.savedNext=v:button("SavedNext",holder,"Next page",U.new(1,-8,0,32),nil,function() v.savedPage+=1;Settings.refreshSaved(v,true) end);v.savedNext.LayoutOrder=3
    v.cleanup:connect(v.savedQuery:GetPropertyChangedSignal("Text"),function()
        if #v.savedQuery.Text<=160 and utf8.len(v.savedQuery.Text) then v.savedPage=1;Settings.refreshSaved(v,true) end
    end)
    v.cleanup:add(function() if v.savedScope then v.savedScope:destroy() end end)
    group("WorkspaceUsage","Context and Token Usage",nil,"context usage latency")
    control("NativeContextStatus","Show local context and session usage","WorkspaceUsage","action",nil,"",function()
        v:status("Session: "..tostring(v.state.messageCount).." messages • "..tostring(v.state.bytes).." bytes. Actual provider usage is shown only when returned by an approved provider.");return true
    end)
    group("Updates","Change Logs / Update",nil,"version source")
    control("NativeBuildStatus","Installed build information","Updates","action",nil,"version",function()
        v:status("Original-first QA • M9. Static reviewed source; no automatic downloads.");return true
    end)
    group("Commands","Command",nil,"help")
    control("NativeHelp","Supported /Help and native controls","Commands","action",nil,"help",function()
        v.settingsOpen=false;v.inputOpen=true;v:applyLayout();v:updatePreview();v:status("Use My Input, Send, Retry, Cancel, History and Settings. No arbitrary command execution.");return true
    end)
    group("NativeUISettings","Intelligent and Native UI",nil,"educational simulation")
    group("EducationalSimulation","Educational Simulation","NativeUISettings","learning simulations")
    group("MedicalSimulationSettings","Medical Simulation","EducationalSimulation","synthetic waveform learning only")
    control("MedicalWaveformWindow","Default synthetic waveform window (s)","MedicalSimulationSettings","cycle",{2,4,6})
    group("PhysicsSimulationSettings","2D Physics Simulation","EducationalSimulation","classroom simulation")
    control("PhysicsSimulationSpeed","Default playback speed (×)","PhysicsSimulationSettings","cycle",{.5,1,2})
    group("SettingsPreferences","Settings Preferences","ChatSettings","sorting")
    control("SettingsUsageSort","Sort settings by usage","SettingsPreferences","cycle",{true,false})
    Settings.refresh(v)
end
function Settings.refreshSaved(v,force)
    if not v.savedResponsesHost then return end
    v.savedResponsesHost.Visible=v.savedResponsesOpen==true
    if not v.savedResponsesOpen or not v.settingsOpen then return end
    local list=v.state:savedResponses(v.savedQuery.Text)
    local pages=math.max(1,math.ceil(#list/8));v.savedPage=math.clamp(v.savedPage,1,pages)
    local first=(v.savedPage-1)*8+1
    local signature={tostring(v.savedPage),v.savedQuery.Text,tostring(#list)}
    for i=first,math.min(#list,first+7) do local r=list[i];table.insert(signature,r.chatId..":"..r.messageId..":"..r.title) end
    local key=table.concat(signature,"\0")
    if not force and key==v.savedSignature then return end
    v.savedSignature=key
    if v.savedScope then v.savedScope:destroy() end
    local scope={connections={},closed=false}
    function scope:connect(signal,fn)
        local c=signal:Connect(fn);table.insert(self.connections,c);return c
    end
    function scope:destroy()
        if self.closed then return end;self.closed=true
        for _,c in ipairs(self.connections) do c:Disconnect() end;table.clear(self.connections)
        for _,o in ipairs(v.savedRows:GetChildren()) do if o.Name~="UIListLayout" then o:Destroy() end end
    end
    v.savedScope=scope
    local U=v.env.UDim2
    if #list==0 then v:label("SavedEmpty",v.savedRows,"No saved responses.",U.new(1,-8,0,30),nil,14) end
    for i=first,math.min(#list,first+7) do
        local r=list[i]
        local stop=utf8.offset(r.text,101);local excerpt=stop and r.text:sub(1,stop-1).."…" or r.text
        local label=(r.fixture and "Fixture • " or "")..r.title.."\n"..excerpt
        local open=v:button("OpenSavedResponse_"..i,v.savedRows,label,U.new(1,-8,0,56),nil,function()
            local m=v.state:findMessage(r.chatId,r.messageId)
            if not m or not m.saved then return false,"Saved response unavailable." end
            local good,why=v.app:selectChat(r.chatId)
            if good then
                local chat=v.state.chats[r.chatId]
                for j,msg in ipairs(chat.messages) do if msg.id==r.messageId then v.messagePage=math.floor((#chat.messages-j)/30);break end end
                v:renderMessages()
            end
            return good,why
        end,scope);open.LayoutOrder=i*2
        local remove=v:button("RemoveSavedResponse_"..i,v.savedRows,"Remove bookmark",U.new(1,-8,0,30),nil,function()
            local good,why=v.state:setSavedResponse(r.chatId,r.messageId,false)
            if good then Settings.refreshSaved(v,true) end
            return good,why
        end,scope);remove.LayoutOrder=i*2+1
    end
    v.savedBack.Visible=v.savedPage>1;v.savedNext.Visible=v.savedPage<pages
end

function Settings.refresh(v)
    for key,field in pairs(v.settingFields) do
        local info=v.settingKinds[key]; local value=v.state.settings[key]
        if key=="MemoryAutoConsent" then
            field.Text=v.app.engine.memory.auto and "Revoke automatic LOCAL recall (enabled)" or "Opt in to automatic LOCAL recall for this mount"
        elseif info.kind=="field" then
            if not field:IsFocused() then field.Text=tostring(value) end
        elseif info.kind=="cycle" then
            field.Text=info.label..": "..(type(value)=="boolean" and (value and "On" or "Off") or tostring(value))
            for cap,setting in pairs(Sandbox.keys)do
                if key==setting and v.app.sandbox then field.Text..=v.app.sandbox:effective(cap) and " · available for consent" or " · ineffective" end
            end
        end
    end
    Settings.plan(v);Settings.refreshSaved(v,false)
end
return Settings
