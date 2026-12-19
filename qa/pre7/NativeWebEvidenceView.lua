-- Standalone native UI for authorized Roblox Studio projects.
-- This diagnostic view only accepts locally supplied snapshots. No live
-- search, provider request, links, script loader or network access.
local View = {}
local STATES = {
    no_evidence = {"No search evidence", "No source metadata was returned."},
    sources_present = {"Source metadata received", "Provider evidence is not independently verified."},
    search_metadata_without_sources = {"Search metadata only", "Search activity was reported without usable source metadata."},
    url_context_only = {"URL Context metadata", "Retrieval statuses were reported; no source list is available."},
    invalid_sources = {"Invalid source metadata", "The source list did not contain usable entries."},
    unsupported_provider = {"Unsupported provider", "No diagnostic format is available for this provider."},
}
local ERRORS = {
    timeout = "The request timed out.",
    rate_limit = "The provider reported a rate limit.",
    authentication = "The provider rejected authorization.",
    incompatible = "The selected model or provider reported incompatibility.",
    transport = "Transport failed before evidence was received.",
    malformed = "The response format was invalid.",
    unknown = "The request failed. No source evidence is confirmed.",
}
local function count(v)
    if type(v) ~= "number" or v ~= v or v < 0 or v == math.huge then return 0 end
    return math.min(9999, math.floor(v))
end
local function asTable(v)
    return type(v) == "table" and v or {}
end
local function validHost(v)
    if type(v) ~= "string" or #v > 253 or not v:match("^[A-Za-z0-9][A-Za-z0-9%.%-]*[A-Za-z0-9]$")
        or not v:find("%.") or v:find("%.%.") then return false end
    for label in v:gmatch("[^.]+") do
        if #label > 63 or label:sub(1,1) == "-" or label:sub(-1) == "-" then return false end
    end
    return true
end

function View.buildModel(snapshot)
    snapshot = asTable(snapshot)
    local model = {
        title = "No evidence checked yet",
        description = "This preview has not received a diagnostic snapshot.",
        modeHint = "Live Web Search and URL Context are unavailable in this preview.",
        mode = "Off",
        state = "idle",
        details = {},
        detailAvailable = false,
        fixture = true,
    }
    if snapshot.error ~= nil then
        model.title = "Request failed"
        model.description = ERRORS[snapshot.error] or ERRORS.unknown
        model.state = "error"
        return model
    end
    local evidence = asTable(snapshot.evidence)
    if evidence.diagnosticOnly ~= true then return model end
    local spec = STATES[evidence.state]
    if not spec then return model end
    model.title, model.description = spec[1], spec[2]
    model.state = evidence.state
    local provider = ({gemini="Gemini",openai="OpenAI"})[evidence.provider] or "Unknown"
    local ctx = asTable(evidence.urlContext)
    local lines = model.details
    lines[#lines+1] = "Provider: " .. provider
    lines[#lines+1] = "Source metadata: " .. count(evidence.citationCount)
        .. " (unique entries: " .. count(evidence.uniqueSourceCount) .. ")"
    lines[#lines+1] = "Search queries reported: " .. count(evidence.queryCount)
    lines[#lines+1] = "Completed search calls: " .. count(evidence.completedSearchCalls)
    lines[#lines+1] = "URL Context: " .. count(ctx.retrieved) .. " retrieved / "
        .. count(ctx.failed) .. " failed / " .. count(ctx.unknown) .. " unknown"
    if count(evidence.invalidCitationCount) > 0 then
        lines[#lines+1] = "Invalid entries: " .. count(evidence.invalidCitationCount)
    end
    if evidence.suggestionMarkupPresent == true then
        lines[#lines+1] = "Search suggestion markup received (not rendered)."
    end
    local hosts, seen = {}, {}
    for i=1,64 do
        local h = rawget(asTable(evidence.hosts),i)
        if h == nil then break end
        if validHost(h) then
            h = h:lower()
            if not seen[h] then
                seen[h] = true
                hosts[#hosts+1] = h
            end
        end
    end
    if #hosts > 0 then
        lines[#lines+1] = "Reported hosts (not source links):"
        for i=1,math.min(8,#hosts) do lines[#lines+1] = hosts[i] end
        if #hosts > 8 then lines[#lines+1] = tostring(#hosts - 8) .. " additional hosts" end
    end
    if evidence.truncated == true then lines[#lines+1] = "Diagnostic scan limit reached." end
    model.detailAvailable = true
    return model
end

local function make(class, parent, props)
    local instance = Instance.new(class)
    for k,v in pairs(props or {}) do instance[k] = v end
    instance.Parent = parent
    return instance
end

local function color(r,g,b) return Color3.fromRGB(r,g,b) end
local function radius(parent,n)
    return make("UICorner",parent,{CornerRadius=UDim.new(0,n)})
end
local function stack(parent,gap)
    return make("UIListLayout",parent,{
        FillDirection=Enum.FillDirection.Vertical,
        SortOrder=Enum.SortOrder.LayoutOrder,
        Padding=UDim.new(0,gap),
    })
end
local function label(parent,name,text,order,bold,size,foreground)
    return make("TextLabel",parent,{
        Name=name, LayoutOrder=order,
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,
        BorderSizePixel=0, Text=text, RichText=false, TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
        Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize=size or 14, TextColor3=foreground,
    })
end

-- parent must be an existing local GUI container in an authorized project.
-- The owning project controls placement. This component makes no ScreenGui,
-- does not access CoreGui, and does not start any services.
function View.mount(parent, snapshot)
    assert(parent and parent:IsA("GuiObject"), "Expected a GuiObject parent")
    local fg, muted = color(240,244,252),color(168,181,205)
    local root = make("Frame",parent,{
        Name="NativeWebEvidencePreview", Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=color(28,34,47), BorderSizePixel=0,
        ClipsDescendants=false,
    })
    radius(root,10)
    make("UIPadding",root,{
        PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),
        PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,10),
    })
    stack(root,8)
    label(root,"Title","Web Search · Diagnostic preview",1,true,15,fg)
    local mode = make("Frame",root,{
        Name="Modes", LayoutOrder=2,Size=UDim2.new(1,0,0,34),
        BackgroundTransparency=1,BorderSizePixel=0,
    })
    make("UIListLayout",mode,{FillDirection=Enum.FillDirection.Horizontal,
        SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)})
    for i,name in ipairs({"Off","Auto","Search"}) do
        local selected = i == 1
        local cell=make("TextLabel",mode,{
            Name=name,LayoutOrder=i,Size=UDim2.new(1/3,-4,1,0),
            BackgroundColor3=selected and color(44,85,136) or color(42,49,63),
            TextColor3=selected and fg or muted, TextSize=13,
            Font=selected and Enum.Font.GothamBold or Enum.Font.Gotham,
            Text=name,TextWrapped=true,RichText=false,BorderSizePixel=0,
            Active=false,
        })
        radius(cell,7)
    end
    local hint=label(root,"ModeHint","",3,false,13,muted)
    local status=label(root,"Status","",4,true,15,fg)
    local summary=label(root,"Summary","",5,false,14,muted)
    local toggle=make("TextButton",root,{
        Name="DetailsToggle",LayoutOrder=6,Size=UDim2.new(1,0,0,42),
        BackgroundColor3=color(41,52,70),TextColor3=fg,
        Text="Show diagnostic details",TextSize=14,RichText=false,
        Font=Enum.Font.GothamBold,BorderSizePixel=0,
        Visible=false,Active=false,
    })
    radius(toggle,7)
    local details=make("Frame",root,{
        Name="Details",LayoutOrder=7,Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,
        BorderSizePixel=0,Visible=false,
    })
    stack(details,5)

    local destroyed,expanded=false,false
    local session, rows, model={}, {}, nil
    local function refresh()
        details.Visible = model.detailAvailable and expanded
        toggle.Text = expanded and "Hide diagnostic details" or "Show diagnostic details"
        toggle.Visible = model.detailAvailable
        toggle.Active = model.detailAvailable
    end
    local function clearRows()
        for _,row in ipairs(rows) do row:Destroy() end
        rows={}
    end
    local conn=toggle.Activated:Connect(function()
        if destroyed or not model.detailAvailable then return end
        expanded=not expanded
        refresh()
    end)
    function session.set(nextSnapshot)
        if destroyed then return false end
        model=View.buildModel(nextSnapshot)
        -- New response does not retain the previous request's expanded panel.
        expanded=false
        clearRows()
        hint.Text=model.modeHint
        status.Text=model.title
        status.TextColor3=model.state=="error" and color(255,156,151) or fg
        summary.Text=model.description
        for i,line in ipairs(model.details) do
            rows[#rows+1]=label(details,"Detail"..i,line,i,false,13,muted)
        end
        refresh()
        return true
    end
    function session.destroy()
        if destroyed then return false end
        destroyed=true
        conn:Disconnect()
        clearRows()
        root:Destroy()
        return true
    end
    session.root=root
    session.set(snapshot)
    return session
end

return View
