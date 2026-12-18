-- Deterministic lightweight test double; not a Roblox emulator or rendered UI.
local Mock = {}
function Mock.new()
    local live=0
    local instances,created,peak=0,0,0
    local activeTimers,peakTimers=0,0
    local queue={}
    local function signal()
        local s={listeners={}}
        function s:Connect(fn)
            local conn={Connected=true}
            live+=1
            function conn:Disconnect()
                if self.Connected then self.Connected=false; live-=1 end
            end
            table.insert(self.listeners,{conn=conn,fn=fn})
            return conn
        end
        function s:DisconnectAll()
        for _,l in ipairs(self.listeners) do l.conn:Disconnect() end
    end
    function s:Fire(...)
            for _,l in ipairs(table.clone(self.listeners)) do
                if l.conn.Connected then l.fn(...) end
            end
        end
        return s
    end
    local function vector(x,y) return {X=x,Y=y} end
    local function dim(s,o) return {Scale=s,Offset=o} end
    local function size(xs,xo,ys,yo) return {X=dim(xs,xo),Y=dim(ys,yo)} end
    local enum=setmetatable({},{__index=function(t,k)
        local item=setmetatable({},{__index=function(it,v) rawset(it,v,k.."."..v); return rawget(it,v) end})
        rawset(t,k,item); return item
    end})
    local methods={}
    function methods:GetChildren() return table.clone(self._children) end
    function methods:GetDescendants()
        local result={}
        local function walk(n) for _,c in ipairs(n._children) do table.insert(result,c); walk(c) end end
        walk(self); return result
    end
    function methods:GetPropertyChangedSignal(key)
        if not self._signals[key] then self._signals[key]=signal() end
        return self._signals[key]
    end
    function methods:IsA(kind)
        return self.ClassName==kind or (kind=="GuiButton" and (self.ClassName=="TextButton" or self.ClassName=="ImageButton"))
            or (kind=="GuiObject" and table.find({"Frame","ScrollingFrame","TextLabel","TextButton","TextBox","ImageLabel","ImageButton","ViewportFrame"},self.ClassName)~=nil)
    end
    function methods:FindFirstChild(name)
        for _,c in ipairs(self._children) do if c.Name==name then return c end end
    end
    function methods:FindFirstChildOfClass(kind)
        for _,c in ipairs(self._children) do if c:IsA(kind) then return c end end
    end
    function methods:FindFirstAncestorOfClass(kind)
        local p=self.Parent
        while p do if p:IsA(kind) then return p end;p=p.Parent end
    end
    function methods:IsDescendantOf(ancestor)
        local p=self.Parent
        while p do if p==ancestor then return true end;p=p.Parent end
        return false
    end
    function methods:GetAttribute(name) return self._attributes[name] end
    function methods:GetAttributeChangedSignal(name) return self:GetPropertyChangedSignal("Attr:"..name) end
    function methods:SetAttribute(name,value)
        self._attributes[name]=value
        self:GetPropertyChangedSignal("Attr:"..name):Fire()
    end
    function methods:ReleaseFocus()
        if self._focused then self._focused=false; self.FocusLost:Fire(false) end
    end
    function methods:IsFocused() return self._focused end
    function methods:CaptureFocus() self._focused=true end
    function methods:Destroy()
        if self._dead then return end
        self._dead=true
        instances-=1
        self.Destroying:Fire()
        for _,c in ipairs(table.clone(self._children)) do c:Destroy() end
        self.Parent=nil
        for _,v in pairs(self._props) do if type(v)=="table" and v.DisconnectAll then v:DisconnectAll() end end
        for _,v in pairs(self._signals) do v:DisconnectAll() end
    end
    local function changed(a,b)
        if type(a)=="table" and type(b)=="table" then
            for k,v in pairs(a) do if changed(v,b[k]) then return true end end
            for k in pairs(b) do if a[k]==nil then return true end end
            return false
        end
        return a~=b
    end
    local function instance(kind)
        instances+=1; created+=1; peak=math.max(peak,instances)
        local p={Name=kind,ClassName=kind,ZIndex=1,BackgroundTransparency=0,BorderMode="Inset",BorderSizePixel=0,TextSize=14,TextBounds=vector(1,14),TextFits=true,TextColor3={R=1,G=1,B=1},TextEditable=true,Font="SourceSans",Focused=signal(),MouseButton1Click=signal(),ChildAdded=signal(),ChildRemoved=signal(),Size=size(0,100,0,100),Position=size(0,0,0,0),Text="",CursorPosition=-1,SelectionStart=-1,
            CanvasPosition=vector(0,0),AbsoluteCanvasSize=vector(400,650),IsLoaded=false,
            AncestryChanged=signal(),Activated=signal(),InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),FocusLost=signal(),Destroying=signal(),Visible=true}
        local o={_attributes={},_props=p,_children={},_signals={},_focused=false,_dead=false}
        return setmetatable(o,{
            __index=function(t,k)
                if methods[k] then return methods[k] end
                if k=="AbsoluteContentSize" and kind=="UIListLayout" then
                    local height=0
                    for _,child in ipairs(p.Parent and p.Parent:GetChildren() or {}) do
                        if child:IsA("GuiObject") and child.Visible then height+=child.AbsoluteSize.Y end
                    end
                    return vector(0,height)
                end
                if k=="AbsoluteSize" or k=="AbsoluteWindowSize" then
                    if p.FixedSize then return p.FixedSize end
                    local a=p.Parent and p.Parent.AbsoluteSize or vector(800,600)
                    return vector(math.max(0,a.X*p.Size.X.Scale+p.Size.X.Offset),math.max(0,a.Y*p.Size.Y.Scale+p.Size.Y.Offset))
                end
                if k=="AbsolutePosition" then
                    local a=p.Parent and p.Parent.AbsolutePosition or vector(0,0)
                    local b=p.Parent and p.Parent.AbsoluteSize or vector(800,600)
                    return vector(a.X+b.X*p.Position.X.Scale+p.Position.X.Offset,a.Y+b.Y*p.Position.Y.Scale+p.Position.Y.Offset)
                end
                if p[k]~=nil then return p[k] end
                for _,child in ipairs(t._children) do if child.Name==k then return child end end
            end,
            __newindex=function(t,k,v)
                if k:sub(1,1)=="_" then rawset(t,k,v); return end
                local old=p[k]
                if k=="Parent" then
                    if old then local idx=table.find(old._children,t); if idx then table.remove(old._children,idx) end end
                    if v then table.insert(v._children,t) end
                end
                p[k]=v
                if k=="Parent" and old~=v then if old then old.ChildRemoved:Fire(t) end; if v then v.ChildAdded:Fire(t) end end
                if k=="Parent" and old~=v then p.AncestryChanged:Fire(t,v) end
                local differs=if k=="Parent" then old~=v else changed(old,v)
                if differs and t._signals[k] then t._signals[k]:Fire() end
            end,
        })
    end
    local color=function(r,g,b) return {R=r,G=g,B=b,_kind="Color3"} end
    local function vector3(x,y,z) return {X=x,Y=y,Z=z} end
    local cfmeta={__mul=function(a,b) return {position=a.position,rotation=b.rotation} end}
    local CFrame={new=function(x,y,z) return setmetatable({position={x,y,z}},cfmeta) end,
        Angles=function(x,y,z) return {rotation={x,y,z}} end,
        lookAt=function(a,b) return {position=a,target=b} end}
    local mock={keyboard=nil,scaleValue=1,time=0,timers={},tweens={},tweenStarts=0}
    mock.env={Instance={new=instance}, Enum=enum, UDim={new=dim},
        UDim2={new=size,fromScale=function(x,y) return size(x,0,y,0) end,
            fromOffset=function(x,y) return size(0,x,0,y) end},
        Vector2={new=vector},Vector3={new=vector3},CFrame=CFrame,Color3={new=color,fromRGB=function(r,g,b)return color(r/255,g/255,b/255)end},ColorSequence={new=function(a,b) return {a,b} end},
        typeof=function(v) return type(v)=="table" and v._kind or type(v) end,
        defer=function(fn) local work={active=true,fn=fn}; table.insert(queue,work); return function() work.active=false end end,
        now=function() return mock.time end,random=function() return .99 end,
        startGradientTween=function(gradient)
            local t={gradient=gradient,active=true}; table.insert(mock.tweens,t); mock.tweenStarts+=1
            return function() t.active=false end
        end,
        after=function(seconds,fn)
            local timer={at=mock.time+seconds,fn=fn,active=true}
            table.insert(mock.timers,timer)
            activeTimers+=1; peakTimers=math.max(peakTimers,activeTimers)
            return function() if timer.active then timer.active=false; activeTimers-=1 end end
        end,
        scale=function() return mock.scaleValue end,
        keyboardTop=function() return mock.keyboard end,
        keyboardChanged=signal(),keyboardPositionChanged=signal(),inputFocusLost=signal(),
        measureWidth=function(value,sz) return (utf8.len(value) or #value)*sz*.5 end,
        measure=function(value,sz,_,width)
            local count=0; for line in (value.."\n"):gmatch("(.-)\n") do
                count+=math.max(1,math.ceil((utf8.len(line) or #line)*sz*.5/width))
            end
            return math.max(sz,count*sz)
        end}
    mock.signal=signal
    mock.globalInputEnded=signal()
    mock.parent=instance("Frame"); mock.parent.FixedSize=vector(1000,700)
    function mock:resize(w,h) self.parent.FixedSize=vector(w,h); self.parent:GetPropertyChangedSignal("AbsoluteSize"):Fire() end
    function mock:drain()
        local work=table.clone(queue); table.clear(queue)
        for _,job in ipairs(work) do if job.active then job.fn() end end
    end
    function mock:advance(seconds)
        self.time+=seconds
        for _,timer in ipairs(table.clone(self.timers)) do
            if timer.active and timer.at<=self.time then timer.active=false; activeTimers-=1; timer.fn() end
        end
    end
    function mock:timerCount() local n=0; for _,t in ipairs(self.timers) do if t.active then n+=1 end end; return n end
    function mock:tweenCount() local n=0; for _,t in ipairs(self.tweens) do if t.active then n+=1 end end; return n end
    function mock:count() return live end
    function mock:instanceCount() return instances end
    function mock:createdCount() return created end
    function mock:peakCount() return peak end
    function mock:peakTimerCount() return peakTimers end
    return mock
end
return Mock
