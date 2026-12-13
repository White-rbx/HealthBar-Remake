-- Per-message mounting, display-only limits, and targeted appearance updates.
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local Formatting=if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Inline=if script then require(script.Parent.Parent.IntelligentUI.Inline) else require("../IntelligentUI/Inline")
local Visual=if script then require(script.Parent.Parent.IntelligentUI.VisualData) else require("../IntelligentUI/VisualData")
local M={}
local function colorFor(v,m)
    local p=v.colors
    if m.role=="user" then return p.user,p.userText
    elseif m.role=="assistant" then return p.assistant,p.assistantText end
    return p.text,p.text
end
local function expanded(v,meta)
    local map=v.displayExpanded[meta.chatId]
    return map and map[meta.message.id]==true
end
local function settings(v,meta)
    local s=v.state.settings; local m=meta.message
    local full=expanded(v,meta)
    local cutoff
    if not full and type(s.ChatTextLimit)=="number" then cutoff=utf8.offset(m.text,s.ChatTextLimit+1); if cutoff and cutoff>#m.text then cutoff=nil end end
    local height=not full and type(s.ChatHeightLimit)=="number" and s.ChatHeightLimit or nil
    local alignment=m.role=="user" and s.UserAlignment or "Left"
    return {cutoff=cutoff,height=height,alignment=alignment,size=s.MessageTextSize,font=s.MessageFont,full=full}
end
local function own(scope,obj) scope:add(function() pcall(function() obj:Destroy() end) end); return obj end
function M.heightViewport(v,meta,height)
    local U=v.env.UDim2
    local viewport,layout=v:list("DisplayViewport",meta.row,U.new(.9,0,0,height),nil,v.colors.background,1,3)
    own(meta.heightScope,viewport); viewport.LayoutOrder=1
    local function fit()
        local content=layout.AbsoluteContentSize
        if content and type(content.Y)=="number" and content.Y>0 then
            viewport.Size=U.new(.9,0,0,math.min(height,math.max(24,content.Y/v.env.scale(viewport))))
        end
    end
    meta.heightScope:connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"),fit)
    meta.viewport=viewport; return viewport
end
function M.actions(v,meta,cfg)
    if meta.actionScope then meta.actionScope:destroy() end
    local scope=Cleanup.new(); meta.actionScope=scope
    local U=v.env.UDim2; local m,row=meta.message,meta.row
    if cfg.cutoff or cfg.height or cfg.full then
        local toggle=own(scope,v:button("DisplayFull",row,cfg.full and "Apply display limits" or "Show full message",U.new(1,0,0,32),nil,function()
            local map=v.displayExpanded[meta.chatId] or {}; v.displayExpanded[meta.chatId]=map
            map[m.id]=not expanded(v,meta)
            local new=settings(v,meta)
            if new.cutoff~=meta.config.cutoff then M.mount(v,meta)
            else M.setHeight(v,meta,new); M.appearance(v,meta) end
        end,scope)); toggle.LayoutOrder=3
    end
    if meta.body.ClassName~="TextLabel" or cfg.cutoff or cfg.height or cfg.full then
        local copy=own(scope,v:button("CopyOriginal",row,"Copy original",U.new(1,0,0,32),nil,function()
            return v.app:copyMessage(meta.chatId,m.id)
        end,scope)); copy.LayoutOrder=4
        v:configureClipboard(copy,"write")
    end
    if m.role=="assistant" and meta.chatId~="here-chat" and not v.state.readOnly then
        local save
        save=own(scope,v:button("SaveResponse",row,m.saved and "Remove saved response" or "Save response",U.new(1,0,0,30),nil,function()
            local good,why=v.state:setSavedResponse(meta.chatId,m.id,not m.saved)
            if good then save.Text=m.saved and "Remove saved response" or "Save response";v:refreshSettings() end
            return good,why
        end,scope));save.LayoutOrder=5
    end
end
function M.setHeight(v,meta,cfg)
    if meta.config.height~=cfg.height then
        -- Move the existing generated subtree out before disposing the old cap container.
        meta.body.Parent=meta.row;meta.body.Size=v.env.UDim2.new(.9,0,meta.body.Size.Y.Scale,meta.body.Size.Y.Offset)
        meta.heightScope:destroy()
        meta.heightScope=Cleanup.new(); meta.viewport=nil
        if cfg.height then
            local viewport=M.heightViewport(v,meta,cfg.height); meta.body.Parent=viewport;meta.body.Size=v.env.UDim2.new(1,0,meta.body.Size.Y.Scale,meta.body.Size.Y.Offset)
            if meta.body:IsA("TextLabel") then
                local h=v.env.measure(meta.body.Text,cfg.size,v.env.Enum.Font[cfg.font],math.max(60,v.renderWidth-8))
                viewport.Size=v.env.UDim2.new(1,0,0,math.min(cfg.height,math.max(24,h+6)))
            end
        end
    end
    meta.config=cfg; M.actions(v,meta,cfg)
end
function M.mount(v,meta)
    if meta.bodyScope then meta.bodyScope:destroy() end
    local scope=Cleanup.new(); meta.bodyScope=scope
    local U,E=v.env.UDim2,v.env.Enum
    local m,row=meta.message,meta.row
    local cfg=settings(v,meta); meta.config=cfg
    local accent,textColor=colorFor(v,m)
    local parent=row
    meta.viewport=nil
    meta.heightScope=Cleanup.new(); scope:add(function() if meta.heightScope then meta.heightScope:destroy() end end)
    if cfg.height then parent=M.heightViewport(v,meta,cfg.height) end
    local body
    if v.opened and not v.hereOpen and not cfg.cutoff then
        local richScope=Cleanup.new(); scope:add(function() richScope:destroy() end)
        local ok,result=pcall(v.renderer.message,v.renderer,richScope,parent,m,v.renderWidth-(cfg.height and 8 or 0),cfg.alignment,textColor,{noLazy=v.state.settings.NoLazyRender})
        if ok and result then
            body=result; body.Name="Message"; body.LayoutOrder=1
            v.hasVisualMessages=true
        else richScope:destroy() end
    end
    if not body then
        local display=cfg.cutoff and m.text:sub(1,cfg.cutoff-1).."…" or m.text
        local marks=cfg.cutoff and Inline.sliceMarks(m.marks,1,cfg.cutoff) or m.marks
        if m.visuals then
            display=Visual.fallbackText(m.text,m.visuals);marks=nil
            if cfg.cutoff then
                local stop=utf8.offset(display,v.state.settings.ChatTextLimit+1)
                if stop then display=display:sub(1,stop-1).."…" end
            end
        end
        local rendered,rich=Formatting.render(display,marks)
        body=own(scope,v:label("Message",parent,rendered,U.new(1,0,0,20),nil,cfg.size))
        body.RichText=rich; body.Font=E.Font[cfg.font]; body.AutomaticSize=E.AutomaticSize.Y
        body.TextXAlignment=E.TextXAlignment[cfg.alignment]; body.TextYAlignment=E.TextYAlignment.Top
        body.TextColor3=textColor; body.BackgroundColor3=accent; body.BackgroundTransparency=m.role=="user" and .85 or 1
        body.LayoutOrder=1; v:corner(body,5)
        if meta.viewport then
            local measured=v.env.measure(display,cfg.size,E.Font[cfg.font],math.max(60,v.renderWidth-8))
            meta.viewport.Size=U.new(.9,0,0,math.min(cfg.height,math.max(24,measured+6)))
        end
    end
    -- Role-accented original bubble edge, retaining native inline math/text.
    -- Structured descriptors keep their own native presentation and budget.
    if not m.visuals and m.role~="system" then
        body.BorderMode=E.BorderMode.Inset;body.BorderSizePixel=3
        body.BackgroundColor3=accent;body.BackgroundTransparency=m.role=="user" and .85 or .94
        if not body:FindFirstChild("UICorner") then v:corner(body,5) end
        v:make("UIStroke","MessageStroke",body,{Color=accent,Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
    end
    if not meta.viewport then body.Size=U.new(.9,0,body.Size.Y.Scale,body.Size.Y.Offset) end
    meta.body=body
    scope:add(function() if meta.actionScope then meta.actionScope:destroy() end end)
    M.actions(v,meta,cfg)
end
local function recolorFlow(root,clr)
    for _,o in ipairs(root:GetDescendants()) do
        if o:IsA("TextLabel") and (o.Name=="InlineText" or o.Name=="MathGlyph" or o.Name=="Text") then o.TextColor3=clr
        elseif o:IsA("Frame") and (o.Name=="FractionOrRootLine" or o.Name=="MathUnderline") then o.BackgroundColor3=clr end
    end
end
function M.appearance(v,meta)
    local m,s=meta.message,v.state.settings
    local E=v.env.Enum; local accent,textColor=colorFor(v,m)
    local label=meta.label
    local name=m.role=="user" and s.UserNickname or (m.role=="assistant" and s.AINickname or "System")
    if meta.chatId=="here-chat" then name="HereChat host" elseif m.fixture then name="Test fixture · "..name end
    label.Text=name; label.TextColor3=accent
    if meta.rowLayout then meta.rowLayout.HorizontalAlignment=E.HorizontalAlignment[m.role=="user" and s.UserAlignment or "Left"] end
    label.TextXAlignment=m.role=="user" and E.TextXAlignment[s.UserAlignment] or E.TextXAlignment.Left
    local body=meta.body
    if not body or meta.bodyScope.closed then return end
    if body:IsA("TextLabel") then
        body.TextColor3=textColor; body.BackgroundColor3=accent; body.TextSize=s.MessageTextSize; body.Font=E.Font[s.MessageFont]
        body.TextXAlignment=m.role=="user" and E.TextXAlignment[s.UserAlignment] or E.TextXAlignment.Left
    elseif m.visuals then
        for i,seg in ipairs(m.visuals.segments) do
            if seg.kind=="text" then local piece=body:FindFirstChild("Segment_"..i); if piece then recolorFlow(piece,textColor) end end
        end
    else recolorFlow(body,textColor) end
    local stroke=body:FindFirstChild("MessageStroke")
    if stroke then stroke.Color=accent;body.BackgroundColor3=accent end
    if meta.attachmentLabel then meta.attachmentLabel.TextColor3=v.colors.text end
end
function M.apply(v,key)
    for _,meta in pairs(v.messageRows or {}) do
        if meta.bodyScope and not meta.bodyScope.closed then
            local before=meta.config; local current=settings(v,meta)
            local limitChanged=before.cutoff~=current.cutoff
            local layoutChanged=before.alignment~=current.alignment or before.size~=current.size or before.font~=current.font
            if limitChanged or (layoutChanged and not meta.message.visuals and not meta.body:IsA("TextLabel")) then M.mount(v,meta)
            elseif before.height~=current.height then M.setHeight(v,meta,current) end
            meta.config=current
            M.appearance(v,meta)
        end
    end
end
return M
