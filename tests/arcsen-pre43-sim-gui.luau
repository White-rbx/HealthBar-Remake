local function signal()
    local v={listeners={}}
    function v:Connect(fn)
        local entry={Connected=true,fn=fn}
        function entry:Disconnect() self.Connected=false end
        table.insert(self.listeners,entry)
        return entry
    end
    function v:Fire(...)
        for _,entry in ipairs(table.clone(self.listeners)) do
            if entry.Connected then entry.fn(...) end
        end
    end
    function v:Count()
        local count=0
        for _,entry in ipairs(self.listeners) do if entry.Connected then count+=1 end end
        return count
    end
    return v
end
local Enum=setmetatable({},{__index=function(_,key)
    return setmetatable({},{__index=function(_,value) return key.."."..value end})
end})
Enum.ContextActionPriority={High={Value=3000}}
local function pair(scale,offset) return {Scale=scale,Offset=offset} end
local dimension={__simType="UDim2",__eq=function(a,b)
    return a.X.Scale==b.X.Scale and a.X.Offset==b.X.Offset and a.Y.Scale==b.Y.Scale and a.Y.Offset==b.Y.Offset
end}
local UDim2={}
function UDim2.new(x,dx,y,dy) return setmetatable({X=pair(x,dx),Y=pair(y,dy)},dimension) end
function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local UDim={new=pair}
local Vector2={}
local vectorType={
    __sub=function(a,b) return Vector2.new(a.X-b.X,a.Y-b.Y) end,
    __index=function(value,key) if key=="Magnitude" then return math.sqrt(value.X^2+value.Y^2) end end
}
function Vector2.new(x,y) return setmetatable({X=x,Y=y},vectorType) end
local function rgb(...) return setmetatable({...},{__simType="Color3"}) end
local Color3={fromRGB=rgb,fromHSV=rgb,new=rgb}
local ColorSequence={new=function(...) return {...} end}
local ColorSequenceKeypoint={new=function(...) return {...} end}
local realTypeof=typeof
local function typeof(value)
    local mt=type(value)=="table" and getmetatable(value)
    return mt and mt.__simType or realTypeof(value)
end
local queued={}
local task={}
function task.delay(_,fn)
    local token={fn=fn}
    table.insert(queued,token)
    return token
end
function task.defer(fn) return task.delay(0,fn) end
function task.cancel(token) token.cancelled=true end
function task.wait() end
function task.spawn(fn) fn() end
local TweenInfo={new=function(...) return {...} end}
local function runTasks()
    local jobs=queued; queued={}
    for _,job in ipairs(jobs) do if not job.cancelled then job.fn() end end
end
local function taskCount()
    local total=0
    for _,job in ipairs(queued) do if not job.cancelled then total+=1 end end
    return total
end
local created=0
local Instance={}
local methods={}
function methods:SetAttribute(key,value) self._attributes[key]=value end
function methods:GetAttribute(key) return self._attributes[key] end
function methods:IsFocused() return self._focused==true end
function methods:GetChildren() return table.clone(self._children) end
function methods:GetDescendants()
    local descendants={}
    local function collect(parent)
        for _,child in ipairs(parent._children) do
            table.insert(descendants,child)
            collect(child)
        end
    end
    collect(self)
    return descendants
end
function methods:IsA(class)
    if class=="GuiObject" then
        return self.ClassName=="Frame" or self.ClassName=="TextLabel" or self.ClassName=="TextBox"
            or self.ClassName=="ImageLabel" or self.ClassName=="TextButton"
            or self.ClassName=="ImageButton" or self.ClassName=="ScrollingFrame"
    end
    return self.ClassName==class
end
function methods:GetPropertyChangedSignal(property)
    local map=rawget(self,"_properties")
    if not map[property] then map[property]=signal() end
    return map[property]
end
function methods:FindFirstChildOfClass(class)
    for _,child in ipairs(self._children) do if child.ClassName==class then return child end end
end
function methods:FindFirstChild(name)
    for _,child in ipairs(self._children) do if child.Name==name then return child end end
end
function methods:IsDescendantOf(ancestor)
    local parent=self.Parent
    while parent do if parent==ancestor then return true end; parent=parent.Parent end
    return false
end
function methods:Destroy()
    if self._dead then return end
    self._dead=true
    self.Destroying:Fire()
    for _,child in ipairs(table.clone(self._children)) do child:Destroy() end
    self.Parent=nil
    for _,sig in pairs(self._properties) do
        for _,entry in ipairs(sig.listeners) do entry:Disconnect() end
    end
    for _,sig in ipairs({self.Activated,self.InputBegan,self.Destroying}) do
        for _,entry in ipairs(sig.listeners) do entry:Disconnect() end
    end
end
function Instance.new(class)
    created+=1
    local values={BackgroundColor3=rgb(0,0,0),TextColor3=rgb(0,0,0),BackgroundTransparency=0,BorderSizePixel=0,ClipsDescendants=false,TextScaled=false,ClassName=class,Name=class,Visible=true,Text="",TextSize=12,Active=true,Interactable=true,
        Size=UDim2.fromOffset(0,0),Position=UDim2.fromOffset(0,0),
        AbsoluteSize=Vector2.new(0,0),AbsolutePosition=Vector2.new(0,0),
        AutomaticSize=Enum.AutomaticSize.None,ZIndex=1,LayoutOrder=0}
    return setmetatable({_children={},_properties={},_attributes={},Activated=signal(),Destroying=signal(),InputBegan=signal(),AncestryChanged=signal()}, {
        __index=function(_,key) return methods[key] or values[key] end,
        __newindex=function(self,key,value)
            if key=="_dead" then rawset(self,key,value); return end
            if key=="Parent" and values.Parent~=value then
                if values.Parent then table.remove(values.Parent._children,table.find(values.Parent._children,self)) end
                if value then table.insert(value._children,self) end
            end
            if values[key]~=value then
                values[key]=value
                if self._properties[key] then self._properties[key]:Fire() end
            end
        end,
    })
end
local function Corner() end
local function ListLayout(parent,_,gap)
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,gap); layout.Parent=parent
    return layout
end
local function textBounds(_,text,textSize,_,bounds)
    local cols=math.max(1,math.floor(bounds.X/(textSize*0.55)))
    local lines=0
    for line in (text.."\n"):gmatch("(.-)\n") do lines+=math.max(1,math.ceil(#line/cols)) end
    return Vector2.new(math.min(bounds.X,#text*textSize*0.55),lines*textSize)
end
local inputProps={}
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),LastInputTypeChanged=signal(),WindowFocusReleased=signal(),
    TextBoxFocused=signal(),TouchEnabled=true,KeyboardEnabled=false}
function input:GetPropertyChangedSignal(key)
    inputProps[key]=inputProps[key] or signal()
    return inputProps[key]
end
function input:GetFocusedTextBox() return self.focused end
local s={HttpService={},UserInputService=input,TextService={GetTextSize=textBounds}}
s.ContextActionService={}
function s.ContextActionService:BindActionAtPriority(name,fn) self.name=name; self.active=fn end
function s.ContextActionService:UnbindAction(name) if self.name==name then self.active=nil end end
s.TweenService={Create=function(_,target,_,props)
    return {Completed={Wait=function() return Enum.PlaybackState.Completed end},Cancel=function() end,Play=function() for k,v in pairs(props) do target[k]=v end end}
end}
local loc={API={},ResolveArcsenIcon=function() return "local-mock-icon" end}
local warnings={}
local function warn(value) warnings[#warnings+1]=value end
local function findAll(root,predicate)
    local result={}
    local function visit(node)
        if predicate(node) then result[#result+1]=node end
        for _,child in ipairs(node._children) do visit(child) end
    end
    visit(root)
    return result
end
