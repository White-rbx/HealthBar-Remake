-- Curated versioned Creator Hub metadata subset. Descriptions only, never reflect/invoke methods.
local Registry={VERSION="2026-12-12-subset-v1",MAX_CACHE=64}
local function spec(super,props,methods,events,deprecated)
    return {super=super,properties=props or {},methods=methods or {},events=events or {},deprecated=deprecated or {}}
end
Registry.classes={
 Object=spec(nil,{},{"IsA"}),Instance=spec("Object",{Name="string",Parent="Instance"},{"GetChildren","FindFirstChild","GetAttribute","GetPropertyChangedSignal"},{"Destroying","AncestryChanged"},{archivable=true}),
 GuiBase=spec("Instance"),GuiBase2d=spec("GuiBase",{AbsoluteSize="Vector2",AbsolutePosition="Vector2"}),
 GuiObject=spec("GuiBase2d",{Visible="boolean",Size="UDim2",Position="UDim2",AnchorPoint="Vector2",LayoutOrder="number",BackgroundTransparency="number",BackgroundColor3="Color3",ClipsDescendants="boolean",Rotation="number",Draggable="boolean"},{},{"InputBegan","InputEnded","InputChanged"},{Draggable=true}),
 Frame=spec("GuiObject"),ScrollingFrame=spec("GuiObject",{CanvasPosition="Vector2",CanvasSize="UDim2",ScrollBarThickness="number"}),
 TextLabel=spec("GuiObject",{Text="string",TextSize="number",TextColor3="Color3",RichText="boolean",TextWrapped="boolean"}),
 TextBox=spec("GuiObject",{Text="string",TextSize="number",ClearTextOnFocus="boolean",MultiLine="boolean"},{"CaptureFocus","ReleaseFocus"},{"FocusLost","Focused"}),
 GuiButton=spec("GuiObject",{AutoButtonColor="boolean"},{},{"Activated"}),TextButton=spec("GuiButton",{Text="string",TextSize="number",RichText="boolean"}),
 ImageLabel=spec("GuiObject",{Image="ContentId",ImageColor3="Color3",ScaleType="Enum.ScaleType",IsLoaded="boolean"}),
 ImageButton=spec("GuiButton",{Image="ContentId",ImageColor3="Color3",ScaleType="Enum.ScaleType",IsLoaded="boolean"}),
 UIComponent=spec("Instance"),UIListLayout=spec("UIComponent",{Padding="UDim",SortOrder="Enum.SortOrder"}),UICorner=spec("UIComponent",{CornerRadius="UDim"}),
 UIGradient=spec("UIComponent",{Color="ColorSequence",Rotation="number",Offset="Vector2"}),UIScale=spec("UIComponent",{Scale="number"}),
 ViewportFrame=spec("GuiObject",{CurrentCamera="Camera",Ambient="Color3",LightColor="Color3",LightDirection="Vector3"}),
 PVInstance=spec("Instance"),Model=spec("PVInstance"),WorldRoot=spec("Model"),WorldModel=spec("WorldRoot"),Workspace=spec("WorldRoot"),
 Camera=spec("PVInstance",{CFrame="CFrame",FieldOfView="number"}),BasePart=spec("PVInstance",{Size="Vector3",CFrame="CFrame",Color="Color3",Anchored="boolean",CanCollide="boolean",Transparency="number"}),
 Part=spec("BasePart",{Shape="Enum.PartType"}),WedgePart=spec("BasePart"),Folder=spec("Instance"),
 Lighting=spec("Instance"),SoundService=spec("Instance"),Sound=spec("Instance",{SoundId="ContentId",Volume="number",TimePosition="number",TimeLength="number",PlaybackSpeed="number",IsLoaded="boolean"},{"Play","Pause","Stop"},{"Ended","Loaded"}),
 VideoFrame=spec("GuiObject",{Video="ContentId",Playing="boolean",TimePosition="number",TimeLength="number",Volume="number"},{"Play","Pause"},{"Ended","Loaded"}),
}
Registry.native={Frame=true,TextLabel=true,TextButton=true,TextBox=true,ImageLabel=true,ImageButton=true,ScrollingFrame=true,UIListLayout=true,UICorner=true,UIGradient=true,UIScale=true,ViewportFrame=true,WorldModel=true,Camera=true,Part=true,WedgePart=true,VideoFrame=true,Sound=true}
Registry.datatypes={"boolean","string","number","UDim","UDim2","Vector2","Vector3","Color3","ColorSequence","CFrame","ContentId"}
local cache,cacheOrder={},{}
local function copy(v) local o={};for k,x in pairs(v)do o[k]=type(x)=="table" and table.clone(x) or x end;return o end
function Registry.lookup(class)
    if cache[class] then return copy(cache[class]) end
    local out={class=class,properties={},methods={},events={},deprecated={}}
    local entry=Registry.classes[class];if not entry then return nil end;out.super=entry.super
    local depth=0
    while entry and depth<16 do
        for k,v in pairs(entry.properties)do if out.properties[k]==nil then out.properties[k]=v end end
        for _,v in ipairs(entry.methods)do if not table.find(out.methods,v)then table.insert(out.methods,v)end end
        for _,v in ipairs(entry.events)do if not table.find(out.events,v)then table.insert(out.events,v)end end
        for k,v in pairs(entry.deprecated)do out.deprecated[k]=v end
        entry=Registry.classes[entry.super];depth+=1
    end
    table.sort(out.methods);table.sort(out.events); if #cacheOrder>=Registry.MAX_CACHE then cache[table.remove(cacheOrder,1)]=nil end;table.insert(cacheOrder,class);cache[class]=out;return copy(out)
end
-- Optional host metadata is checked against the documented static allowlist.
-- It cannot introduce runtime capability, classes, properties or executable reflection.
function Registry.validateSnapshot(raw)
    if type(raw)~="table"or raw.version~=Registry.VERSION or type(raw.classes)~="table"then return nil,"INVALID_METADATA"end
    local out={};local count=0
    for class,properties in pairs(raw.classes)do
        count+=1;local m=Registry.lookup(class)
        if count>64 or not m or type(properties)~="table"then return nil,"INVALID_METADATA"end
        local values={};local n=0
        for key,datatype in pairs(properties)do
            n+=1;if n>128 or m.properties[key]~=datatype then return nil,"INVALID_METADATA"end;values[key]=datatype
        end
        out[class]=values
    end
    return out
end
function Registry.cacheSize()return #cacheOrder end
function Registry.complete(prefix,class)
    if type(prefix)~="string" or #prefix>40 then return {} end
    local out={};local lower=prefix:lower()
    local m=class and Registry.lookup(class)
    local items=m and m.properties or Registry.classes
    for k in pairs(items)do if k:lower():sub(1,#lower)==lower then table.insert(out,k)end end
    table.sort(out);while #out>30 do table.remove(out)end;return out
end
function Registry.describe(class)
    local m=Registry.lookup(class);if not m then return "Class not in curated metadata subset." end
    local p={};for k,v in pairs(m.properties)do table.insert(p,k..": "..v..(m.deprecated[k] and " (deprecated)" or ""))end;table.sort(p)
    return class.." · superclass "..(m.super or "none").."\n"..table.concat(p,", ").."\nMethods (metadata only): "..table.concat(m.methods,", ").."\nEvents: "..table.concat(m.events,", ")
end
return Registry
