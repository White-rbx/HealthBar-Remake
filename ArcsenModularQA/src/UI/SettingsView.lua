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
    }
    local function group(id,label,parent,keywords)
        assert(v.settingsTree:addset(id,label,parent,"category",nil,keywords))
        local shell=stack(id.."Group",parent and v.settingsMounted[parent].body or v.settings)
        local header=v:button(id.."Header",shell,label,U.new(1,0,0,40),nil,function()
            v.settingsTree:toggle(id); Settings.plan(v)
        end); header.LayoutOrder=0
        header.BorderMode=E.BorderMode.Inset;header.BorderSizePixel=3
        local style=categoryStyle[id]
        if style then
            local accent=v.env.Color3.fromRGB(table.unpack(style[1]))
            v:make("UIStroke","CategoryStroke",header,{Color=accent,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
            v:make("ImageLabel","CategoryIcon",header,{Image="rbxassetid://"..style[2],ImageColor3=accent,
                Size=U.fromOffset(16,16),Position=U.new(0,5,.5,-8),BackgroundTransparency=1,ScaleType=E.ScaleType.Fit})
            v:make("UIPadding","CategoryPadding",header,{PaddingLeft=v.env.UDim.new(0,24),PaddingRight=v.env.UDim.new(0,4)})
        end
        local body=stack(id,shell); body.LayoutOrder=1
        local mounted={shell=shell,header=header,body=body,root=parent==nil}
        v.settingsMounted[id]=mounted; v.settingsGroups[label]=mounted; v.settingsGroups[id]=mounted
    end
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
    group("HistorySettings","History & Storage","ChatSettings","retention save")
    control("RetentionMessages","Retention messages (150–10000)","HistorySettings","field")
    control("ApplyRetention","Review retention cleanup for current chat","HistorySettings","action",nil,"retention deletion",function()
        if v.hereOpen then return false,"Select a normal chat first." end
        return v:requestRemoval(v.state.activeId,"retention")
    end)
    control("SaveState","Save local state using authorized storage","HistorySettings","action",nil,"persistence",function() return v.app:saveState() end)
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
    Settings.plan(v)
end
return Settings
