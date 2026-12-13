-- Targeted native history rows, bounded pinned paging, actual generation tweens.
local History=if script then require(script.Parent.History) else require("./History")
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local H={}
function H.mount(v)
    local U,E=v.env.UDim2,v.env.Enum
    v.historyRows={}; v.historySpecial={}; v.historyQuery=""; v.historySort="Recent Activity"; v.historyFilter="All Chats"; v.pinnedPage=1
    local controls=v:frame("HistoryControls",v.sidebar,U.new(1,-8,0,68),U.fromOffset(4,74),nil,1)
    v.historyControls=controls
    v.historySearch=v:make("TextBox","HistorySearch",controls,{Size=U.new(1,-66,0,32),Text="",PlaceholderText="Search history",
        TextSize=15,Font=E.Font.SourceSans,TextColor3=v.env.Color3.fromRGB(255,255,255),BackgroundColor3=v.env.Color3.fromRGB(53,61,94),
        ClearTextOnFocus=false,TextWrapped=false,RichText=false,BorderSizePixel=0})
    v:corner(v.historySearch,5)
    v.historySearch.BorderMode=E.BorderMode.Inset;v.historySearch.BorderSizePixel=2
    v.filterButton=v:button("HistoryFilter",controls,"All",U.fromOffset(62,32),U.new(1,-62,0,0),function()
        local n=table.find(History.FILTERS,v.historyFilter) or 1
        H.criteria(v,v.historyQuery,v.historySort,History.FILTERS[n%#History.FILTERS+1])
    end)
    v.sortButton=v:button("HistorySort",controls,"Recent Activity",U.new(1,-66,0,32),U.fromOffset(0,34),function()
        local n=table.find(History.SORTS,v.historySort) or 1
        H.criteria(v,v.historyQuery,History.SORTS[n%#History.SORTS+1],v.historyFilter)
    end)
    v.resetButton=v:button("ResetHistoryFilter",controls,"Reset",U.fromOffset(62,32),U.new(1,-62,0,34),function()
        H.criteria(v,"","Recent Activity","All Chats")
    end)
    v.cleanup:connect(v.historySearch:GetPropertyChangedSignal("Text"),function()
        if v.historySearchSync then return end
        local value=v.historySearch.Text
        if #value>128 or utf8.len(value)==nil then
            v.historySearchSync=true; v.historySearch.Text=v.historyQuery; v.historySearchSync=false; return
        end
        v.historyQuery=value; v.historyLimit=10; v.pinnedPage=1
        if v.historyQueryQueued then return end
        v.historyQueryQueued=true
        local function apply() v.historyQueryQueued=false; if not v.destroyed then H.refresh(v) end end
        if v.env.defer then v.env.defer(apply) else apply() end
    end)
end
function H.criteria(v,q,sort,filter)
    if type(q)~="string" or #q>128 or utf8.len(q)==nil or not table.find(History.SORTS,sort) or not table.find(History.FILTERS,filter) then return false end
    if q~=v.historyQuery or sort~=v.historySort or filter~=v.historyFilter then v.historyLimit=10; v.pinnedPage=1 end
    v.historyQuery=q; v.historySort=sort; v.historyFilter=filter
    v.historySearchSync=true; if v.historySearch.Text~=q then v.historySearch.Text=q end; v.historySearchSync=false
    H.refresh(v); return true
end
local function stop(r)
    if r.tweenRelease then pcall(r.tweenRelease); r.tweenRelease=nil end
    if r.gradient then r.gradient:Destroy(); r.gradient=nil end
end
function H.stopTweens(v)
    for _,r in pairs(v.historyRows or {}) do stop(r) end
end
local function generation(v,r)
    local wanted=v.opened and v.sidebar.Visible and v.app.engine:status(r.id).state=="generating"
    if not wanted then stop(r); return end
    if r.gradient then return end
    local gradient=v:gradient(r.title,v.env.Color3.fromRGB(85,167,255),v.env.Color3.fromRGB(0,255,255))
    gradient.Name="GeneratingGradient"; gradient.Rotation=0; gradient.Offset=v.env.Vector2.new(-1,0)
    r.gradient=gradient
    if v.env.startGradientTween then local ok,release=pcall(v.env.startGradientTween,gradient); if ok and type(release)=="function" then r.tweenRelease=release end end
end
local function scaleRow(v,r)
    local value=(v.narrow or v.state.activeId==r.id and not v.hereOpen) and 1 or .8
    if r.scale.Scale~=value then r.scale.Scale=value end
end
function H.updateTweens(v) for _,r in pairs(v.historyRows or {}) do scaleRow(v,r); generation(v,r) end end
local function createRow(v,id)
    local U,E=v.env.UDim2,v.env.Enum
    local scope=Cleanup.new()
    local r={id=id,scope=scope,editing=false}
    r.root=v:button(id,v.history,"",U.new(1,-8,0,57),nil,function() if not r.editing then return v.app:selectChat(id) end end,scope)
    r.root.ClipsDescendants=true;r.root.BorderMode=E.BorderMode.Inset;r.root.BorderSizePixel=5
    r.root.BackgroundColor3=v.env.Color3.fromRGB(255,255,255)
    r.scale=v:make("UIScale","TabScale",r.root,{Scale=1})
    v:make("UIStroke","TabStroke",r.root,{Color=v.env.Color3.fromRGB(255,255,255),Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
    r.title=v:make("TextBox","Name",r.root,{Size=U.new(1,-46,0,22),Position=U.fromOffset(4,3),Text="",TextEditable=false,
        ClearTextOnFocus=false,TextWrapped=false,TextXAlignment=E.TextXAlignment.Left,TextSize=15,Font=E.Font.SourceSansSemibold,
        TextColor3=v.env.Color3.fromRGB(255,255,255),BackgroundTransparency=1,BorderSizePixel=0,RichText=false})
    r.badge=v:label("UnreadBadge",r.root,"",U.fromOffset(38,20),U.new(1,-42,0,32),12)
    r.badge.BackgroundTransparency=0; r.badge.BackgroundColor3=v.env.Color3.fromRGB(182,45,65); v:corner(r.badge,6)
    r.date=v:label("CreatedDate",r.root,"",U.new(1,-46,0,29),U.fromOffset(4,25),12); r.date.TextXAlignment=E.TextXAlignment.Left
    r.more=v:button("More",r.root,"•••",U.fromOffset(30,30),U.new(1,-34,0,1),function()
        r.actionsOpen=not r.actionsOpen
        r.root.Size=U.new(1,-8,0,r.actionsOpen and 91 or 57)
        r.options.Visible=r.actionsOpen;r.rename.Visible=r.actionsOpen;r.pin.Visible=r.actionsOpen;r.delete.Visible=r.actionsOpen
        return true
    end,scope)
    r.more.BackgroundColor3=v.env.Color3.fromRGB(255,255,255);r.more.BackgroundTransparency=.75;r.more.BorderMode=E.BorderMode.Inset;r.more.BorderSizePixel=2;r.more.TextScaled=true
    -- Original addchat Options scrolling-frame ownership (L14141–14155).
    r.options=v:make("ScrollingFrame","Options",r.root,{Size=U.new(1,-6,0,34),Position=U.fromOffset(3,56),
        BackgroundColor3=v.env.Color3.fromRGB(0,0,0),BackgroundTransparency=1,BorderMode=E.BorderMode.Inset,
        BorderSizePixel=5,CanvasSize=U.fromOffset(0,0),ScrollBarThickness=0,
        ScrollingDirection=E.ScrollingDirection.Y,Visible=false})
    v:corner(r.options,5)
    r.rename=v:button("Rename",r.options,"Rename",U.new(.34,-3,0,30),U.fromOffset(0,0),function()
        if v.state.readOnly then return false,"Chat is read-only." end
        if v.renameRow and v.renameRow~=r then v.renameRow.title:ReleaseFocus() end
        r.editing=true; v.renameRow=r; r.title.TextEditable=true; r.title:CaptureFocus()
    end,scope); r.rename.TextSize=12
    r.pin=v:button("Pin",r.options,"Pin",U.new(.30,-3,0,30),U.new(.34,0,0,0),function()
        local c=v.state.chats[id]; if c then return v.app:pinChat(id,not c.pinned) end
    end,scope); r.pin.TextSize=12
    r.delete=v:button("Delete",r.options,"Delete",U.new(.36,-5,0,30),U.new(.64,0,0,0),function() return v:requestRemoval(id,"delete") end,scope); r.delete.TextSize=12
    r.rename.Visible=false;r.pin.Visible=false;r.delete.Visible=false
    scope:connect(r.title.FocusLost,function()
        if not r.editing then return end
        r.editing=false; if v.renameRow==r then v.renameRow=nil end
        r.title.TextEditable=false
        local ok,reason=v.app:renameChat(id,r.title.Text)
        if not ok then local c=v.state.chats[id]; if c then r.title.Text=c.title end; v:status(reason) end
        H.refresh(v)
    end)
    scope:connect(r.title:GetPropertyChangedSignal("TextEditable"),function() if not r.editing and r.title.TextEditable then r.title.TextEditable=false end end)
    -- Title remains a real TextBox for the generating indicator and rename editor.
    -- A nonediting focus simply selects the row (native text input may intercept the parent tap).
    if r.title.Focused then scope:connect(r.title.Focused,function()
        if not r.editing then r.title:ReleaseFocus(); v.app:selectChat(id) end
    end) end
    v.historyRows[id]=r
    return r
end
local function removeRow(v,id)
    local r=v.historyRows[id]; if not r then return end
    if v.renameRow==r then v.renameRow=nil end
    stop(r); r.scope:destroy(); pcall(function() r.root:Destroy() end); v.historyRows[id]=nil
end
local function special(v,name,label,order,callback,visible)
    local r=v.historySpecial[name]
    if not r then
        r=v:button(name,v.history,label,v.env.UDim2.new(1,-8,0,36),nil,callback,v.historyCleanup)
        v.historySpecial[name]=r
    end
    r.Text=label; r.LayoutOrder=order; r.Visible=visible~=false
    return r
end
function H.notifications(v)
    local total=History.total(v.state)
    if v.app.topBadge then v.app.topBadge.Text=History.countText(total,9999); v.app.topBadge.Visible=total>0 and (not v.options.adoptRoot or not v.root.Visible) end
    return total
end
function H.refresh(v)
    if v.destroyed then return end
    local state=v.state
    local pinned,normal=History.query(state,v.historyQuery,v.historySort,v.historyFilter,function(id) return v.app.engine:status(id).state=="generating" end)
    local desired,ordered={},{}
    v.pinnedPage=math.clamp(v.pinnedPage,1,math.max(1,math.ceil(#pinned/10)))
    local function add(c) if not desired[c.id] then desired[c.id]=true; table.insert(ordered,c) end end
    for i=(v.pinnedPage-1)*10+1,math.min(#pinned,v.pinnedPage*10) do add(pinned[i]) end
    for i=1,math.min(#normal,v.historyLimit) do add(normal[i]) end
    local editingException
    if v.renameRow and v.renameRow.editing and state.chats[v.renameRow.id] then
        if not desired[v.renameRow.id] then editingException=v.renameRow.id end
        add(state.chats[v.renameRow.id])
    end
    local pos=v.history.CanvasPosition
    local anchor,offset
    -- Preserve an actual mounted top-visible stable row when layout order changes.
    for _,r in pairs(v.historyRows) do
        local y=r.root.AbsolutePosition.Y-v.history.AbsolutePosition.Y
        if y+r.root.AbsoluteSize.Y>0 and (offset==nil or y<offset) then anchor=r.id; offset=y end
    end
    local orderKey={}
    for _,c in ipairs(ordered) do table.insert(orderKey,c.id) end
    local key=table.concat(orderKey,",")
    local structural=v.historyOrderKey~=key; v.historyOrderKey=key
    for id in pairs(table.clone(v.historyRows)) do if not desired[id] then removeRow(v,id) end end
    special(v,"Welcome","Welcome",0,function() return v.app:selectChat(nil) end)
    local here=state.here
    local hereLabel="HereChat"..(here.available and "" or " · unavailable")
    if here.unread>0 then hereLabel..=" · "..History.countText(here.unread,99) end
    local hereRow=special(v,"HereChat",hereLabel,1,function() return v.app:selectHereChat() end)
    hereRow.BackgroundTransparency=v.hereOpen and .4 or .75
    for i,c in ipairs(ordered) do
        local r=v.historyRows[c.id] or createRow(v,c.id)
        r.root.LayoutOrder=i+10
        if not r.editing and r.title.Text~=c.title then r.title.Text=c.title end
        r.root.BackgroundTransparency=(state.activeId==c.id and not v.hereOpen) and .5 or .78
        local status=v.app.engine:status(c.id)
        local last=c.eligibleTurnCount==0 and "None" or History.date(c.lastMessageAt,v.options.formatDate)
        r.date.Text=(c.pinned and "★ " or "").."Created "..History.date(c.createdAt,v.options.formatDate).."\nLast "..last..(status.state=="generating" and " · Generating" or "")
        if c.id==editingException then r.date.Text="Editing outside filter" end
        r.pin.Text=c.pinned and "Unpin" or "Pin"
        r.badge.Text=History.countText(c.unread,99); r.badge.Visible=c.unread>0
        scaleRow(v,r);generation(v,r)
    end
    local more=special(v,"LoadMore","Load More Tab (+10)",10002,function() v.historyLimit+=10; H.refresh(v) end,#normal>v.historyLimit)
    -- Old regression callers detect absence, not merely invisibility.
    if #normal<=v.historyLimit and more.Parent then more.Parent=nil elseif #normal>v.historyLimit and more.Parent==nil then more.Parent=v.history end
    local pmore=special(v,"MorePinned","Pinned page "..v.pinnedPage.."/"..math.max(1,math.ceil(#pinned/10)).." · Next",10001,function()
        v.pinnedPage=v.pinnedPage%(v.pinnedPages or 1)+1; H.refresh(v)
    end,#pinned>10)
    -- Callback uses current list count, not stale captured query.
    v.pinnedPages=math.max(1,math.ceil(#pinned/10))
    special(v,"HistoryEmpty","No matching chats",10003,function() H.criteria(v,"","Recent Activity","All Chats") end,#pinned+#normal==0)
    v.filterButton.Text=({["All Chats"]="All",["Pinned Chats"]="Pinned",["Unread Chats"]="Unread",["Generating Chats"]="Generating"})[v.historyFilter]
    v.sortButton.Text=v.historySort
    H.notifications(v)
    if structural and anchor and desired[anchor] and v.env.defer and pos.Y>0 then
        v.historyEpoch=(v.historyEpoch or 0)+1; local epoch=v.historyEpoch
        v.env.defer(function()
            if v.destroyed or not v.opened or v.historyEpoch~=epoch or not v.historyRows[anchor] then return end
            if math.abs(v.history.CanvasPosition.Y-pos.Y)>1 then return end
            local current=v.historyRows[anchor].root.AbsolutePosition.Y-v.history.AbsolutePosition.Y
            local nextY=math.max(0,v.history.CanvasPosition.Y+current-offset)
            if math.abs(nextY-v.history.CanvasPosition.Y)>1 then v.history.CanvasPosition=v.env.Vector2.new(pos.X,nextY) end
        end)
    elseif structural then v.historyEpoch=(v.historyEpoch or 0)+1 end
end
function H.destroy(v)
    for id in pairs(table.clone(v.historyRows or {})) do removeRow(v,id) end
    for _,row in pairs(v.historySpecial or {}) do pcall(function() row:Destroy() end) end
    table.clear(v.historySpecial or {})
end
return H
