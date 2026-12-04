do
    local api=loc.API
    local trace=api.GenerationTrace
    local ghost=api.GhostTrace
    filter("beta features")
    check("retired Beta Features has no Settings search result",empty.Visible and not real.Parent.Visible and count.Text=="0 matches")
    local controls={
        ["Generation Debug Mode"]="bug",
        ["Capture Next Failed Descriptor Structure"]="alert-circle",
        ["Copy Generation Diagnostics"]="copy",
        ["Ghosting Debug Mode"]="bug",
        ["Ghosting Diagnostics"]="copy",
    }
    local function click(caption,parent)
        option(parent or reliability,caption):FindFirstChild("Button").MouseButton1Click:Fire()
    end
    for caption,iconName in pairs(controls) do
        local hits=findAll(real,function(node) return node.Name=="Name" and node.Text==caption end)
        local row=hits[1] and hits[1].Parent
        assert(#hits==1 and row.Parent==reliability,caption)
        assert(row:FindFirstChild("OptionIcon").Image==loc.ResolveArcsenIcon(iconName),caption)
    end
    check("all five diagnostic actions appear once under Reliability with their original semantic icons",true)
    filter("generation debug mode")
    check("Search Settings finds Generation Debug Mode in Reliability",reliability.Visible and real.Visible
        and option(reliability,"Generation Debug Mode").Visible and not preview.Visible)
    local ghostRow=option(reliability,"Ghosting Debug Mode")
    local generationRow=option(reliability,"Generation Debug Mode")
    check("both session-only debugging modes start OFF",
        not trace.enabled and not ghost.enabled and generationRow:FindFirstChild("Button").Text=="Off"
        and ghostRow:FindFirstChild("Button").Text=="Off")
    filter("capture next failed")
    click("Capture Next Failed Descriptor Structure")
    check("descriptor capture requires debug mode",not trace.inspectNext and toast:find("Turn on Generation",1,true))
    filter("generation debug mode")
    click("Generation Debug Mode")
    filter("capture next failed")
    click("Capture Next Failed Descriptor Structure")
    assert(trace.enabled and trace.inspectNext)
    s.HttpService.JSONDecode=function()
        local descriptor={title="SYNTHETIC_PRIVATE_VALUE",unknownSecret="SYNTHETIC_UNKNOWN_VALUE",nodes={}}
        for i=1,120 do descriptor.nodes[i]={id="PrivateValue"} end
        return descriptor
    end
    trace.capture("synthetic descriptor")
    for _=1,40 do trace.record(nil,"Descriptor validation") end
    filter("copy generation diagnostics")
    click("Copy Generation Diagnostics")
    check("relocated generation capture and copy preserve redaction, limits and RC version",
        #trace.records==24 and not trace.inspectNext and copied:find("Captured descriptor structure (values omitted)",1,true)
        and copied:find("UIs 7.3.52-rc.1",1,true) and not copied:find("SYNTHETIC",1,true)
        and not copied:find("unknownSecret",1,true) and not copied:find("PrivateValue",1,true)
        and select(2,trace.lastStructure:gsub("\n",""))<48)
    filter("ghosting debug mode")
    click("Ghosting Debug Mode")
    for i=1,120 do ghost.record("fixture"..i) end
    filter("ghosting diagnostics")
    check("Search Settings finds Ghosting Diagnostics in Reliability",reliability.Visible and real.Visible
        and option(reliability,"Ghosting Diagnostics").Visible)
    click("Ghosting Diagnostics")
    check("relocated Ghosting export preserves its bounded scroll trace, audit and RC version",
        ghost.enabled and copied:find("UIs 7.3.52-rc.1",1,true) and copied:find("view-audit",1,true)
        and not copied:find("fixture1 ",1,true) and select(2,copied:gsub("\n",""))==100)
    filter("scroll trace")
    check("existing diagnostics vocabulary remains searchable",option(reliability,"Ghosting Diagnostics").Visible)
    runTasks()
    local previous=index.normalizeUsage({version=1,counts={BetaFeatures=10000,API=6,NativeRendering=4}})
    check("old category counters are discarded without changing surviving usage counters",
        not previous.BetaFeatures and previous.API==6 and previous.NativeRendering==4)
    stored={version=1,counts={BetaFeatures=10000,API=6,NativeRendering=4}}
    index.loadUsage()
    assert(api.ChatPreferences.NewAIResponse==false)
    filter("generation debug mode")
    click("Generation Debug Mode")
    filter("ghosting debug mode")
    click("Ghosting Debug Mode")
    runTasks()
    check("the relocated switches count usage only in their canonical category",
        stored.counts.NativeRendering==6 and stored.counts.API==6 and not stored.counts.BetaFeatures
        and not trace.enabled and not ghost.enabled)
    index.clear()

    api.SaveChats=SaveHistoryFixture
    local w=api.Workspace
    w.shareText=function(text) return text end
    w.cloneData=function(value) return value end
    w.contextSetting=function(value) return value end
    w.dates=function() return 1,2 end
    w.readVariants=function(value) return value end
    w.messageID=function(message) return message.WorkspaceID end
    w.clean=function(value) return value end
    w.storageData=function(value) return value end
    w.loadedMessages=function(messages) return messages end
    w.archiveDrafts=function(doc) return doc.LegacyDrafts,doc.Chats end
    w.safeReplayFields=function() end
    api.Active={Model="legacy-model"}
    api.ProviderByModel={["legacy-model"]="Fixture"}
    api.GetModelMaxTokens=function() return 4096 end
    api.Active.Token=4096
    api.Draft={}
    api.Rows={}
    api.EnsureArcsenStorage=function() end
    api.SafeRetryOptions=function() return nil end
    api.InputFormatting={messageRuns=function() return nil end}
    local document
    s.HttpService.JSONEncode=function(_,data) document=data; return "fixture" end
    s.HttpService.JSONDecode=function() return assert(document) end
    api.ChatData={historic={Title="Keep my chat",Pinned=true,Messages={
        {role="user",text="Stationary mountain",WorkspaceID="old-user",
            uiSceneIntent={graph=true,orbitCamera=true,syntheticTerrain=true,stationary=true,resetView=true,motion=false,unsafe=true}},
        {role="assistant",text="Original history ไทย",WorkspaceID="old-assistant"},
    }}}
    api.ChatPreferences=api.NormalizeChatPreferences({
        NewAIResponse=true,MarkdownRendering=false,MathRendering=false,InputTextSize=27,ErrorDetail="Developer",
        Preview={Theme="Dracula",Wrap=true},JSONRecovery=2,GenerationDebugMode=true,GhostingDebugMode=true,
    })
    filter("generation debug mode")
    click("Generation Debug Mode")
    filter("ghosting debug mode")
    click("Ghosting Debug Mode")
    assert(api.SaveChats())
    local pers=document.ChatPreferences
    check("saving older rendering preferences persists user choices with no debug flags or capture data",
        pers.NewAIResponse and not pers.MarkdownRendering and not pers.MathRendering and pers.InputTextSize==27
        and pers.Preview.Theme=="Dracula" and pers.Preview.Wrap and pers.JSONRecovery==2 and pers.ErrorDetail=="Developer"
        and pers.GenerationDebugMode==nil and pers.GhostingDebugMode==nil and document.GenerationTrace==nil and document.GhostTrace==nil)
    local savedIntent=document.Chats.historic.Messages[1].uiSceneIntent
    check("history storage keeps the stationary mountain retry requirements in a bounded allowlist",
        savedIntent.graph and savedIntent.orbitCamera and savedIntent.syntheticTerrain and savedIntent.stationary
        and savedIntent.resetView and savedIntent.motion==false and savedIntent.unsafe==nil)
    trace.set(false)
    ghost.set(false)
    api.ChatData={}
    api.LoadChats()
    check("reopening saved settings restores History and rendering choices without turning on session debug modes",
        api.ChatData.historic.Pinned and api.ChatData.historic.Messages[2].text=="Original history ไทย"
        and api.ChatPreferences.NewAIResponse and api.ChatPreferences.Preview.Theme=="Dracula"
        and not trace.enabled and not ghost.enabled)
    filter("restore rendering defaults")
    api.ChatPreferences.Rendering.CurveResolution=25
    click("Restore Rendering Defaults",real:FindFirstChild("Preset Management"))
    check("Restore Rendering Defaults preserves saved conversations and other preferences",
        document.Chats.historic.Title=="Keep my chat" and document.Chats.historic.Messages[2].text=="Original history ไทย"
        and api.ChatPreferences.Rendering.CurveResolution==48 and api.ChatPreferences.InputTextSize==27
        and api.ChatPreferences.Preview.Theme=="Dracula" and api.ChatPreferences.NewAIResponse)
    filter("restore preview defaults")
    click("Restore Preview Defaults",preview)
    check("Restore Preview Defaults resets preview preferences without deleting History",
        api.ChatPreferences.Preview.Theme=="Arcsen Default" and api.ChatPreferences.Preview.Height=="300 px"
        and document.Chats.historic.Messages[1].WorkspaceID=="old-user" and document.Chats.historic.Pinned)
    index.clear()
end
