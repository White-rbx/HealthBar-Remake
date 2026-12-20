-- Asset details presentation for authorized Roblox Studio projects.
-- Only reads an already authorized/selected metadata record. No networking,
-- automatic asset resolution, clipboard APIs, or external runtime access.
local Details = {}

local TYPES = {
    audio="Audio", decal="Decal", decals="Decal",
    image="Image", video="Video", videos="Video",
    font="Fonts", fonts="Fonts", fontfamily="Fonts",
}

local function normalizeId(value)
    if type(value) == "number" then
        -- Never convert an imprecise Lua number into a different asset ID.
        if value ~= value or value < 1 or value > 9007199254740991 or value ~= math.floor(value) then
            return nil
        end
        value = string.format("%.0f", value)
    end
    if type(value) ~= "string" or #value > 20 or not value:match("^%d+$") then return nil end
    value = value:gsub("^0+", "")
    if value == "" or (#value==20 and value > "18446744073709551615") then return nil end
    return value
end

function Details.model(record)
    if type(record) ~= "table" then return {selected=false,rows={}} end
    local rawKind = rawget(record,"kind")
    local kind = type(rawKind)=="string" and TYPES[rawKind:lower()] or nil
    local id = normalizeId(rawget(record,"assetId"))
    if not kind or not id then return {selected=false,rows={}} end
    local model={selected=true,kind=kind,rows={
        {key="asset",label="Asset ID",action="Copy Asset ID",id=id,available=true}
    }}
    if kind=="Decal" then
        -- An actual texture ID must be independently provided and verified
        -- by the owning project's permitted metadata path. Never guess it.
        local texture = rawget(record,"textureVerified")==true
            and normalizeId(rawget(record,"textureId")) or nil
        model.rows[2]={key="texture",label="Texture ID",action="Copy Texture ID",
            id=texture,available=texture~=nil}
    end
    return model
end

local function make(class,parent,props)
    local item=Instance.new(class)
    for k,v in pairs(props or {}) do item[k]=v end
    item.Parent=parent
    return item
end
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local function round(parent,n)
    make("UICorner",parent,{CornerRadius=UDim.new(0,n)})
end
local function stack(parent,gap)
    make("UIListLayout",parent,{FillDirection=Enum.FillDirection.Vertical,
        Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder})
end
local function line(parent,name,text,order,size,bold,fg)
    return make("TextLabel",parent,{
        Name=name,Text=text,LayoutOrder=order,TextSize=size,
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        RichText=false,TextWrapped=true,BackgroundTransparency=1,
        BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Left,
        TextColor3=fg,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
    })
end
local function button(parent,name,text,order,bg,fg)
    local b=make("TextButton",parent,{
        Name=name,LayoutOrder=order,Text=text,Size=UDim2.new(1,0,0,42),
        BackgroundColor3=bg,TextColor3=fg,TextSize=14,
        TextWrapped=true,RichText=false,Font=Enum.Font.GothamBold,
        BorderSizePixel=0,AutoButtonColor=true,
    })
    round(b,7)
    return b
end

-- Standalone UI component. Its parent is owned by the authorized project.
-- Clicking Copy displays a read-only TextBox for the OS/manual copy action.
-- It NEVER claims the clipboard was written.
function Details.mount(parent,record)
    assert(parent and parent:IsA("GuiObject"),"Expected existing GuiObject parent")
    local fg,muted=rgb(240,244,252),rgb(167,178,198)
    local blue,disabled=rgb(47,82,128),rgb(48,53,63)
    local root=make("Frame",parent,{
        Name="AssetIdDetails",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=rgb(29,35,47),BorderSizePixel=0,Visible=false,
    })
    round(root,9)
    make("UIPadding",root,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),
        PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,10)})
    stack(root,8)
    local heading=line(root,"Heading","Asset identifiers",1,15,true,fg)
    local rows=make("Frame",root,{Name="Rows",LayoutOrder=2,Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
    stack(rows,8)
    local panel=make("Frame",root,{Name="CopyPanel",LayoutOrder=3,Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false})
    stack(panel,5)
    local caption=line(panel,"CopyCaption","",1,14,true,fg)
    local box=make("TextBox",panel,{
        Name="Identifier",LayoutOrder=2,Text="",Size=UDim2.new(1,0,0,44),
        BackgroundColor3=rgb(17,21,30),BorderSizePixel=0,TextColor3=fg,
        Font=Enum.Font.Code,TextSize=16,ClearTextOnFocus=false,
        TextEditable=false,MultiLine=false,RichText=false,TextWrapped=false,
    })
    round(box,7)
    line(panel,"Instructions","Select the ID and use your device's Copy action.",3,13,false,muted)
    local close=button(panel,"Close","Close",4,disabled,fg)
    local active,revision,disposed=nil,0,false
    local rowObjects,rowConnections={},{}
    local function hidePanel()
        active=nil
        box:ReleaseFocus()
        panel.Visible=false
        box.Text=""
        caption.Text=""
    end
    local closeConnection=close.Activated:Connect(function()
        if not disposed then hidePanel() end
    end)
    local focusConnection=box.Focused:Connect(function()
        -- TextBox selection is engine/device controlled; don't assert
        -- that a clipboard operation succeeded after focusing.
        if not disposed and active and panel.Visible then
            box.CursorPosition=#active+1
            box.SelectionStart=1
        end
    end)
    local function clearRows()
        for _,c in ipairs(rowConnections) do c:Disconnect() end
        for _,v in ipairs(rowObjects) do v:Destroy() end
        rowConnections={}
        rowObjects={}
    end
    local session={root=root}
    function session.set(nextRecord)
        if disposed then return false end
        revision=revision+1
        local current=revision
        hidePanel()
        clearRows()
        local model=Details.model(nextRecord)
        root.Visible=model.selected
        if not model.selected then return true end
        heading.Text=model.kind .. " IDs"
        for i,row in ipairs(model.rows) do
            local cell=make("Frame",rows,{
                Name=row.key,LayoutOrder=i,Size=UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,
            })
            rowObjects[#rowObjects+1]=cell
            stack(cell,4)
            line(cell,"Label",row.label,1,12,false,muted)
            line(cell,"Value",row.id or "Unavailable",2,14,true,fg)
            local action=button(cell,"Copy",row.action,3,row.available and blue or disabled,row.available and fg or muted)
            action.Active=row.available
            action.AutoButtonColor=row.available
            local id,label=row.id,row.label
            if row.available then
                rowConnections[#rowConnections+1]=action.Activated:Connect(function()
                    if disposed or revision~=current then return end
                    active=id
                    caption.Text=label
                    box.Text=id
                    panel.Visible=true
                    -- Focusing is intentionally left to the user, to avoid
                    -- popping open the mobile keyboard on every selection.
                end)
            end
        end
        return true
    end
    function session.destroy()
        if disposed then return false end
        disposed=true
        revision=revision+1
        hidePanel()
        focusConnection:Disconnect()
        closeConnection:Disconnect()
        clearRows()
        root:Destroy()
        return true
    end
    session.set(record)
    return session
end

return Details
