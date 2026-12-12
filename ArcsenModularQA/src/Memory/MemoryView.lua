-- Native, bounded memory management and request review. No implicit approval.
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local D=if script then require(script.Parent.MemoryData) else require("./MemoryData")
local H=if script then require(script.Parent.Parent.History.History) else require("../History/History")
local M={}
function M.close(v)
    if v.memoryPanelScope then v.memoryPanelScope:destroy();v.memoryPanelScope=nil end
    if v.memoryPanel then v.memoryPanel:Destroy();v.memoryPanel=nil end
end
-- The review owns a dedicated viewport. Do not depend on a zero-height
-- AutomaticSize frame nested at the bottom of the clipped My Input list.
function M.clearReview(v)
    if v.memoryReviewScope then v.memoryReviewScope:destroy();v.memoryReviewScope=nil end
    if v.memoryReviewHost then
        for _,node in ipairs(v.memoryReviewHost:GetChildren()) do node:Destroy() end
        v.memoryReviewHost.Visible=false
        v.memoryReviewHost.CanvasSize=v.env.UDim2.fromOffset(0,0)
        v.memoryReviewHost.CanvasPosition=v.env.Vector2.new(0,0)
    end
    v.memoryReviewRows={};v.memoryReviewActive=false;v.memoryReviewKey=nil
end
function M.layoutReview(v)
    local host=v.memoryReviewHost
    if not host or not v.memoryReviewActive or not host.Visible then return end
    local U,E=v.env.UDim2,v.env.Enum
    local scale=math.max(.01,v.env.scale(host))
    local width=math.max(30,host.AbsoluteSize.X/scale-20)
    local y=6
    for _,row in ipairs(v.memoryReviewRows or {}) do
        local o=row.node
        -- Some mobile-compatible hosts report only one line for text metrics.
        -- Preserve explicit line breaks and a conservative UTF-8 wrap fallback.
        local perLine=math.max(1,math.floor((width-8)/(o.TextSize*.8)))
        local lines=0
        for line in (o.Text.."\n"):gmatch("(.-)\n") do
            lines+=math.max(1,math.ceil((utf8.len(line) or #line)/perLine))
        end
        local ok,measured=pcall(v.env.measure,o.Text,o.TextSize,o.Font,width-8)
        if not ok or type(measured)~="number" or measured~=measured then measured=0 end
        local height=math.max(row.minimum,math.ceil(measured)+12,math.ceil(lines*o.TextSize*1.2)+12)
        o.Size=U.new(1,-16,0,height);o.Position=U.fromOffset(6,y)
        o.TextColor3=v.colors.panelText
        if o:IsA("TextButton") then o.BackgroundColor3=v.colors.panel end
        y+=height+4
    end
    host.CanvasSize=U.fromOffset(0,y+2)
    local maximum=math.max(0,y+2-host.AbsoluteWindowSize.Y/scale)
    host.CanvasPosition=v.env.Vector2.new(0,math.clamp(host.CanvasPosition.Y,0,maximum))
end
function M.review(v)
    local host=v.memoryReviewHost
    if not host or v.destroyed then return end
    local U,E=v.env.UDim2,v.env.Enum;local id=v.state.activeId;local mem=v.app.engine.memory
    local r=mem:review(id);local status=mem:status(id)
    -- Excerpts may exist only for a currently valid, request-scoped review.
    local active=v.opened and id~=nil and (status=="Retrieving Relevant Chats" or
        r~=nil and (r.status=="Awaiting Authorization" or r.status=="Memory Unavailable"))
    local key=active and (id..":"..tostring(r and r.id or "pending")..":"..status) or nil
    local oldY=key and key==v.memoryReviewKey and host.CanvasPosition.Y or 0
    if not active and not v.memoryReviewActive then return end
    M.clearReview(v)
    if not active then
        v:applyComposer()
        return
    end
    local scope=Cleanup.new();v.memoryReviewScope=scope
    v.memoryReviewActive=true;v.memoryReviewKey=key
    local function row(o,minimum)
        o.ZIndex=5;o.AutomaticSize=E.AutomaticSize.None;o.TextWrapped=true
        o.TextXAlignment=E.TextXAlignment.Left;o.TextYAlignment=E.TextYAlignment.Top
        table.insert(v.memoryReviewRows,{node=o,minimum=minimum})
        return o
    end
    local function label(name,value)
        return row(v:label(name,host,value,U.new(1,-16,0,32),nil,14),32)
    end
    local function button(name,value,cb)
        return row(v:button(name,host,value,U.new(1,-16,0,44),nil,cb,scope),44)
    end
    label("MemoryStatus","Memory Review · "..status)
    if r then
        label("MemoryDestination","Destination "..id.." · "..(r.provider or "Local review only / provider unavailable").." / "..(r.model or "None").." · Purpose: answer this draft. Selected evidence may leave this device only after approval.")
        if r.metrics.partial then label("MemoryLimit","Bounded scan: some stored messages were not searched.") end
        if r.status=="Awaiting Authorization" then
            for i,excerpt in ipairs(r.rows) do
                button("MemoryExcerpt"..i,(r.selected[i] and "[Selected] " or "[Omitted] ")..excerpt.title.." · "..excerpt.chatId.." #"..excerpt.messageId.." · "..excerpt.role.." · "..H.date(excerpt.timestamp).."\n"..excerpt.text,function()
                    return mem:toggle(id,r.id,i)
                end)
            end
            for i,excerpt in ipairs(r.summary) do
                local index=#r.rows+i
                button("MemorySummaryReview"..i,(r.selected[index] and "[Selected] " or "[Omitted] ").."Fallible summary"..(excerpt.source and (" · "..excerpt.source.chatId.." #"..excerpt.source.messageId) or " · user supplied, no source").."\n"..excerpt.text,function()
                    return mem:toggle(id,r.id,index)
                end)
            end
            button("MemoryApprove","Approve selected evidence for this request only (then press Send)",function()
                local ok,why=mem:decide(id,r.id,true);return ok,why and "Transfer unavailable; omit memory to continue."
            end)
        end
        button("MemoryOmit","Send without historical memory (then press Send)",function() return mem:decide(id,r.id,false) end)
    end
    button("MemoryCancel","Cancel review · keep draft",function() mem:cancel(id);return true end)
    v:applyComposer()
    if host.Visible then
        host.CanvasPosition=v.env.Vector2.new(0,oldY)
        M.layoutReview(v)
    end
end
function M.manage(v,mode,page)
    M.close(v)
    if not v.app.engine.memory:owned() then return false,"Memory unavailable for this account." end
    local U,E=v.env.UDim2,v.env.Enum;local s=v.state
    local scope=Cleanup.new();v.memoryPanelScope=scope
    local root=v:frame("MemoryManager",v.inside,U.new(1,-12,1,-84),U.fromOffset(6,78),v.colors.panel,0)
    root.ZIndex=8;root.Active=true;v.memoryPanel=root
    local area=v:list("MemoryManagerList",root,U.new(1,-8,1,-8),U.fromOffset(4,4),nil,1,5);area.ZIndex=9
    local n=0
    local function button(name,text,cb)
        n+=1;local b=v:button(name,area,text,U.new(1,-8,0,42),nil,cb,scope);b.LayoutOrder=n;b.ZIndex=10;return b
    end
    local function label(name,text)
        n+=1;local l=v:label(name,area,text,U.new(1,-8,0,22),nil,14);l.LayoutOrder=n;l.ZIndex=10;l.TextColor3=v.colors.panelText;l.AutomaticSize=E.AutomaticSize.Y;l.RichText=false
    end
    button("MemoryClose","Close Memory",function() M.close(v);return true end)
    if mode=="privacy" then
        label("MemoryPrivacyInfo","Source = other chats may retrieve this chat. Destination = this chat may receive reviewed memory. Both default Off. Changes preserve chat content.")
        local count=#s.order;page=math.clamp(page or 1,1,math.max(1,math.ceil(count/10)))
        for i=(page-1)*10+1,math.min(page*10,count) do
            local id=s.order[i];local c=s.chats[id]
            label("MemoryChatTitle",c.title.." · "..id)
            button("MemorySource"..id,"Source: "..(c.memorySource and "Included" or "Excluded"),function()
                local ok,why=v.app:setMemoryPrivacy(id,not c.memorySource,c.memoryDestination==true);if ok then M.manage(v,mode,page) end;return ok,why
            end)
            button("MemoryDestination"..id,"Destination: "..(c.memoryDestination and "Allowed (review required)" or "Restricted"),function()
                local ok,why=v.app:setMemoryPrivacy(id,c.memorySource==true,not c.memoryDestination);if ok then M.manage(v,mode,page) end;return ok,why
            end)
        end
        if page>1 then button("MemoryPrev","Previous page",function() M.manage(v,mode,page-1) end) end
        if page*10<count then button("MemoryNext","Next page",function() M.manage(v,mode,page+1) end) end
    else
        label("MemorySummaryInfo","Saved summary (fallible, not a transcript). Changes are local; transfer requires review every time. Clearing cannot remove previously transmitted copies.")
        for i,e in ipairs(s.memorySummary) do
            label("SavedSummary"..i,e.text..(e.source and (" · "..e.source.chatId.." #"..e.source.messageId) or " · manually saved"))
            button("RemoveSummary"..i,"Remove item "..i,function()
                local entries=table.clone(s.memorySummary);table.remove(entries,i)
                local ok,why=v.app:saveMemorySummary(entries);if ok then M.manage(v,mode) end;return ok,why
            end)
            button("EditSummary"..i,"Edit item "..i,function() M.manage(v,"edit",i) end)
        end
        if mode=="edit" or #s.memorySummary<D.MAX_SUMMARY then
            n+=1;local old=mode=="edit" and s.memorySummary[page] or nil
            local box=v:make("TextBox","SummaryText",area,{Size=U.new(1,-8,0,90),LayoutOrder=n,ZIndex=10,Text=old and old.text or "",
                PlaceholderText="Enter information to save explicitly",MultiLine=true,TextWrapped=true,RichText=false,ClearTextOnFocus=false,
                TextColor3=v.colors.text,BackgroundColor3=v.colors.panel,TextSize=15})
            n+=1
            local provenance=v:make("TextBox","SummarySource",area,{Size=U.new(1,-8,0,44),LayoutOrder=n,ZIndex=10,
                Text=old and old.source and (old.source.chatId.." #"..old.source.messageId) or "",
                PlaceholderText="Optional source: chat-1 #2",TextWrapped=false,RichText=false,ClearTextOnFocus=false,
                TextColor3=v.colors.text,BackgroundColor3=v.colors.panel,TextSize=14})
            button("SaveSummaryItem",old and "Save edited item" or "Add saved information",function()
                local entries=table.clone(s.memorySummary)
                local entry={text=box.Text}
                if provenance.Text~="" then
                    local chatId,messageId=provenance.Text:match("^(chat%-[1-9]%d*)%s+#([1-9]%d*)$")
                    if not chatId then return false,"Use stable source format chat-1 #2." end
                    entry.source={chatId=chatId,messageId=tonumber(messageId)}
                end
                if old and old.source and (not entry.source or entry.source.chatId~=old.source.chatId or entry.source.messageId~=old.source.messageId) then return false,"Remove this sourced item before saving a different source." end
                if old then entries[page]=entry else table.insert(entries,entry) end
                local ok,why=v.app:saveMemorySummary(entries);if ok then M.manage(v,"summary") end;return ok,why
            end)
        end
        local pending
        button("ClearMemorySummary","Review clearing the saved summary",function() if pending==nil then pending=s:previewMemoryClear();label("MemoryClearWarning","Confirm deletion of all saved summary items. Original chats remain unchanged.") end;return true end)
        button("ConfirmMemoryClear","Confirm clear summary",function()
            if not v.app.engine.memory:owned() then return false,"Memory unavailable for this account." end
            local ok,why=s:clearMemorySummary(pending);if ok then M.refreshReferences(v);M.manage(v,"summary") end;return ok,why
        end)
    end
end
function M.references(v,meta)
    if meta.memoryScope then meta.memoryScope:destroy();meta.memoryScope=nil end
    if not meta.message.memoryRefs or #meta.message.memoryRefs==0 then return end
    local scope=Cleanup.new();meta.memoryScope=scope
    local U,E=v.env.UDim2,v.env.Enum
    local refs=D.references(v.state,meta.message.memoryRefs,meta.chatId)
    local lines={"Referenced chats (historical evidence):"};local available
    if #refs==0 or not v.app.engine.memory:owned() then table.insert(lines,"References unavailable under current memory permissions.")
    else
        for _,r in ipairs(refs) do
            table.insert(lines,r.available and (r.title.." · "..r.chatId.." #"..r.messageId.." · "..H.date(r.timestamp).." · "..(r.role or "unknown role").." · "..(r.scope=="global" and "summary source" or "excerpt")) or "Source unavailable")
            if r.available and not available then available=r end
        end
    end
    local l=v:label("MemoryReferences",meta.row,table.concat(lines,"\n"),U.new(1,0,0,22),nil,13)
    l.LayoutOrder=5;l.AutomaticSize=E.AutomaticSize.Y;l.RichText=false
    scope:add(function() l:Destroy() end)
    if available and v.app.engine.memory:owned() then
        local b=v:button("OpenMemorySource",meta.row,"Open "..available.title,U.new(1,0,0,32),nil,function()
            for _,r in ipairs(D.references(v.state,meta.message.memoryRefs,meta.chatId)) do
                if r.available and r.chatId==available.chatId and r.messageId==available.messageId and v.app.engine.memory:owned() then return v.app:selectChat(r.chatId) end
            end
            return false,"Source unavailable."
        end,scope);b.LayoutOrder=6;scope:add(function() b:Destroy() end)
    end
end
function M.refreshReferences(v)
    if v.destroyed then return end
    for _,meta in pairs(v.messageRows or {}) do M.references(v,meta) end
end
return M
