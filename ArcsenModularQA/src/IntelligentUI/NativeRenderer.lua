-- Native Instances only, bounded ownership, declarative local state.
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local Visual=if script then require(script.Parent.VisualData) else require("./VisualData")
local Inline=if script then require(script.Parent.Inline) else require("./Inline")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Math=if script then require(script.Parent.Parent.NativeMath.MathLayout) else require("../NativeMath/MathLayout")
local Charts=if script then require(script.Parent.Charts) else require("./Charts")
local Geometry=if script then require(script.Parent.CanvasGeometry) else require("./CanvasGeometry")
local Scene=if script then require(script.Parent.Parent.Native3D.NativeScene) else require("../Native3D/NativeScene")
local Formatting=if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Education=if script then require(script.Parent.EducationView) else require("./EducationView")
local EduSchema=if script then require(script.Parent.EducationSchema) else require("./EducationSchema")
local Medical=if script then require(script.Parent.EducationMedical) else require("./EducationMedical")
local EngineRegistry=if script then require(script.Parent.Parent.Sandbox.EngineRegistry) else require("../Sandbox/EngineRegistry")
local R={}
R.__index=R
R.MAX_INSTANCES=1800
function R.new(env,assets)
    return setmetatable({env=env,assets=assets,live=0,peak=0,animations=0,failures=0,themeNodes={},themeBackgroundNodes={},lazyOptions={},textSize=16,fontName="SourceSans",educationControllers={},educationActive=0,educationPeakJobs=0,educationPeakOwned=0,educationLive=0,educationPeakComponent=0,educationPeakWaveSamples=0,educationOptions={},educationVisible=true,owned={},ownedSerial=0},R)
end
function R:defaultText(parent)
    -- Explicit dark native cards retain readable light text, while prose follows the host theme.
    local node=parent
    while node do
        local name=node.Name or ""
        if name:sub(1,5)=="Node_" and node.BackgroundTransparency==0
            or name=="TableRecord" or name=="TableHead" then return self:color("#E8F0F8") end
        if name=="Message" or name=="VisualMessage" or name=="InlinePreviewHost" or name=="Arcsen" then break end
        node=node.Parent
    end
    return self.themeText or self:color("#E8F0F8")
end
function R:trackTheme(scope,label,parent)
    self.themeNodes[label]=parent
    scope:add(function() self.themeNodes[label]=nil end)
end
function R:setTheme(text,size,font)
    self.themeText=text; self.textSize=size or 16; self.fontName=font or "SourceSans"
    for label,parent in pairs(self.themeNodes) do if label.Parent then label.TextColor3=self:defaultText(parent) end end
    for node,parent in pairs(self.themeBackgroundNodes) do if node.Parent then node.BackgroundColor3=self:defaultText(parent) end end
end
function R:setEducationOptions(settings)
    self.educationOptions={PhysicsSimulationSpeed=settings.PhysicsSimulationSpeed,MedicalWaveformWindow=settings.MedicalWaveformWindow}
end
function R:setEducationalVisible(visible)
    self.educationVisible=visible==true
    if not self.educationVisible then
        for c in pairs(self.educationControllers) do if c.running then c:pause() end end
    end
end
function R:setNoLazy(value)
    for _,callback in pairs(table.clone(self.lazyOptions)) do callback(value==true) end
end
function R:scope(parent)
    local scope=Cleanup.new()
    if parent then parent:add(function() scope:destroy() end) end
    return scope
end
function R:make(scope,kind,name,parent,props)
    if not EngineRegistry.native[kind] then error("UNSUPPORTED_NATIVE_CLASS",0) end
    if scope.closed or self.live>=self.MAX_INSTANCES then error("INSTANCE_BUDGET",0) end
    local obj=self.env.Instance.new(kind)
    local ok=pcall(function()
        obj.Name=name
        for k,v in pairs(props or {}) do obj[k]=v end
        obj.Parent=parent
    end)
    if not ok then pcall(function() obj:Destroy() end); error("NATIVE_PROPERTY",0) end
    self.live+=1; self.ownedSerial+=1; self.owned[obj]=self.ownedSerial; self.peak=math.max(self.peak,self.live)
    scope:add(function() self.owned[obj]=nil;self.live-=1; pcall(function() obj:Destroy() end) end)
    return obj
end
function R:color(hex)
    local c=hex or "#E8F0F8"
    return self.env.Color3.fromRGB(tonumber(c:sub(2,3),16),tonumber(c:sub(4,5),16),tonumber(c:sub(6,7),16))
end
function R:measure(text,size)
    if self.env.measureWidth then return math.max(0,self.env.measureWidth(text,size,self.env.Enum.Font[self.fontName])) end
    return (utf8.len(text) or #text)*size*.6
end
function R:frame(scope,parent,name,size,pos,color,alpha)
    return self:make(scope,"Frame",name,parent,{Size=size,Position=pos or self.env.UDim2.fromOffset(0,0),
        BackgroundColor3=color or self:color("#182536"),BackgroundTransparency=alpha==nil and 1 or alpha,BorderSizePixel=0})
end
function R:corner(scope,parent,radius,full)
    return self:make(scope,"UICorner","Corner",parent,{CornerRadius=self.env.UDim.new(full and .5 or 0,full and 0 or radius)})
end
function R:stack(scope,parent,name,horizontal,gap)
    local U,E=self.env.UDim2,self.env.Enum
    local frame=self:frame(scope,parent,name,U.new(1,0,0,0))
    frame.AutomaticSize=E.AutomaticSize.Y
    self:make(scope,"UIListLayout","Layout",frame,{SortOrder=E.SortOrder.LayoutOrder,Padding=self.env.UDim.new(0,gap or 5),
        FillDirection=horizontal and E.FillDirection.Horizontal or E.FillDirection.Vertical})
    return frame
end
function R:label(scope,parent,name,text,size,color)
    local U,E=self.env.UDim2,self.env.Enum
    local label=self:make(scope,"TextLabel",name,parent,{Text=text,Size=U.new(1,0,0,math.ceil((size or 16)*1.25)),
        AutomaticSize=E.AutomaticSize.Y,TextSize=size or 16,Font=E.Font.SourceSans,TextColor3=color or self:defaultText(parent),
        BackgroundTransparency=1,BorderSizePixel=0,TextWrapped=true,RichText=false,TextXAlignment=E.TextXAlignment.Left,
        TextYAlignment=E.TextYAlignment.Top})
    pcall(function() label.TextDirection=E.TextDirection.Auto end)
    if color==nil then self:trackTheme(scope,label,parent) end; return label
end
function R:placedLabel(scope,parent,name,text,x,y,w,h,size,color,align)
    local U,E=self.env.UDim2,self.env.Enum
    local label=self:make(scope,"TextLabel",name,parent,{Text=text,Position=U.fromOffset(x,y),Size=U.fromOffset(math.max(1,w),math.max(1,h)),
        TextSize=math.max(8,math.floor(size)),Font=E.Font.SourceSans,TextColor3=color or self:defaultText(parent),
        BackgroundTransparency=1,BorderSizePixel=0,RichText=false,TextWrapped=false,
        TextXAlignment=align=="Right" and E.TextXAlignment.Right or (align=="Center" and E.TextXAlignment.Center or E.TextXAlignment.Left),
        TextYAlignment=E.TextYAlignment.Center})
    pcall(function() label.TextDirection=E.TextDirection.Auto end)
    if color==nil then self:trackTheme(scope,label,parent) end; return label
end
function R:button(scope,parent,name,text,callback,fraction)
    local U,E=self.env.UDim2,self.env.Enum
    local b=self:make(scope,"TextButton",name,parent,{Text=text,Size=U.new(fraction or 1,fraction and -3 or 0,0,36),
        TextSize=15,Font=E.Font.SourceSans,TextColor3=self:color("#FFFFFF"),BackgroundColor3=self:color("#244967"),
        BorderSizePixel=0,TextWrapped=true,RichText=false,AutoButtonColor=true})
    self:corner(scope,b,5)
    scope:connect(b.Activated,function() if not scope.closed then callback() end end)
    return b
end
function R:rect(scope,parent,name,x,y,w,h,color,alpha,rotation,layer)
    local U=self.env.UDim2
    local f=self:frame(scope,parent,name,U.fromOffset(math.max(0,w),math.max(0,h)),U.fromOffset(x,y),color,alpha or 0)
    f.Rotation=rotation or 0; if layer then f.ZIndex=layer end
    return f
end
function R:line(scope,parent,name,x,y,x2,y2,w,h,color,thickness,alpha,layer)
    local cx,cy,length,rotation=Geometry.line(x,y,x2,y2,w,h)
    local o=self:rect(scope,parent,name,cx-length/2,cy-(thickness or 2)/2,length,thickness or 2,color,alpha,rotation,layer)
    return o
end
function R:image(scope,parent,name,asset,alt,w,h)
    local U,E=self.env.UDim2,self.env.Enum
    local frame=self:frame(scope,parent,name,U.fromOffset(w,h))
    local fallback=self:placedLabel(scope,frame,"ImageFallback",alt,0,0,w,h,math.min(16,h*.7),nil,"Center")
    fallback.TextWrapped=true
    if asset then
        local image=self:make(scope,"ImageLabel","ApprovedImage",frame,{Size=U.fromScale(1,1),BackgroundTransparency=1,
            Image=asset,ScaleType=E.ScaleType.Fit,Visible=false})
        local function update() local loaded=image.IsLoaded==true; image.Visible=loaded; fallback.Visible=not loaded end
        scope:connect(image:GetPropertyChangedSignal("IsLoaded"),update); update()
    end
    return frame
end
function R:math(scope,parent,box,scale,color,styles)
    local frame=self:frame(scope,parent,"Math",self.env.UDim2.fromOffset(box.w*scale,box.h*scale))
    for _,p in ipairs(box.items) do
        if p.kind=="line" then
            local line=self:rect(scope,frame,"FractionOrRootLine",p.x*scale,p.y*scale,p.w*scale,math.max(1,p.h*scale),color or self:defaultText(parent))
            if not color then self.themeBackgroundNodes[line]=parent; scope:add(function() self.themeBackgroundNodes[line]=nil end) end
        else
            local label=self:placedLabel(scope,frame,"MathGlyph",p.text,p.x*scale,p.y*scale,p.w*scale,p.h*scale,p.size*scale,color)
            if p.scaled then label.TextScaled=true end
            if styles and styles.Bold then label.Font=self.env.Enum.Font.SourceSansBold
            elseif styles and styles.Italic then label.Font=self.env.Enum.Font.SourceSansItalic end
        end
    end
    if styles and styles.Underline then self:rect(scope,frame,"MathUnderline",0,box.h*scale-1,box.w*scale,1,color) end
    return frame
end
function R:inline(scope,parent,text,marks,width,alignment,color)
    local lines,reason=Inline.flow(text,marks,self.assets,width,function(value,size) return self:measure(value,size) end,self.textSize)
    if not lines then return nil,reason end
    local U=self.env.UDim2; local container=self:stack(scope,parent,"InlineFlow",false,0)
    for idx,ln in ipairs(lines) do
        local row=self:frame(scope,container,"InlineLine",U.new(1,0,0,math.ceil(ln.h)))
        row.LayoutOrder=idx
        local x=alignment=="Right" and math.max(0,width-ln.w) or 0
        for _,item in ipairs(ln.items) do
            local y=ln.b-item.b; local child
            if item.kind=="text" then
                local label=self:placedLabel(scope,row,"InlineText",item.rendered,x,y,item.w+2,item.h,self.textSize,color)
                label.Font=self.env.Enum.Font[self.fontName]; label.RichText=item.rich
            elseif item.kind=="math" then child=self:math(scope,row,item.box,item.scale,color,item.styles)
            elseif item.kind=="icon" then
                local icon=Icons.resolve(item.name,self.assets)
                child=self:image(scope,row,"InlineIcon_"..item.name,icon.image,icon.fallback,item.w,item.h)
            elseif item.kind=="image" then
                child=self:image(scope,row,"InlineImage",Icons.image(item.asset,self.assets),item.alt,item.w,item.h)
            end
            if child then child.Position=U.fromOffset(x,y) end
            x+=item.w
        end
    end
    return container
end
function R:plain(scope,parent,text,marks,width,alignment,color)
    local richScope=self:scope(scope)
    local ok,rendered=pcall(self.inline,self,richScope,parent,text,marks,width,alignment,color)
    if ok and rendered then return rendered end
    richScope:destroy()
    local value,rich=Formatting.render(text,marks)
    local label=self:label(scope,parent,"Text",value,self.textSize,color); label.RichText=rich; label.Font=self.env.Enum.Font[self.fontName]
    label.TextXAlignment=self.env.Enum.TextXAlignment[alignment]
    return label
end
local function safeRich(text)
    local out,stack,p={}, {},1
    local function escape(s) return (s:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")) end
    while p<=#text do
        local a,b,slash,tag=text:find("<(/?)([biu])>",p)
        if not a then table.insert(out,escape(text:sub(p))); break end
        table.insert(out,escape(text:sub(p,a-1)))
        if slash=="/" then
            if stack[#stack]~=tag then return text,false end
            table.remove(stack)
        else
            if #stack>=8 then return text,false end
            table.insert(stack,tag)
        end
        table.insert(out,text:sub(a,b)); p=b+1
    end
    if #stack~=0 then return text,false end
    return table.concat(out),true
end
R.safeRich=safeRich
function R:chart(scope,parent,node,width)
    local U=self.env.UDim2
    self:label(scope,parent,"ChartTitle",node.title,18)
    local plan=Charts.plan(node)
    if plan.empty then self:label(scope,parent,"ChartEmpty","No plottable values",14); return end
    if node.chart=="pie" then
        local side=math.clamp(width-16,90,208)
        local canvas=self:frame(scope,parent,"PiePlot",U.fromOffset(side,side))
        for _,m in ipairs(plan.marks) do self:rect(scope,canvas,"PieSlice",m.x*side,m.y*side,m.w*side+.15,m.h*side+.15,self:color(m.color)) end
        for _,l in ipairs(plan.legend) do
            self:label(scope,parent,"Legend",l.label.." · "..Charts.format(l.value,node.unit).." · "..Charts.format(l.share*100,"%"),14,self:color(l.color))
        end
        return
    end
    local horizontal=node.chart=="horizontal-bar"; local left=horizontal and 70 or 53
    local w=math.max(68,width-left-17); local h=horizontal and math.clamp(#node.points*23,120,368) or 165
    local canvas=self:frame(scope,parent,"ChartCanvas",U.new(1,0,0,h+57))
    local plot=self:frame(scope,canvas,"Plot",U.fromOffset(w,h),U.fromOffset(left,8),self:color("#162333"),0); plot.ClipsDescendants=true
    local grid=self:color("#43566F")
    for _,t in ipairs(plan.ticks) do
        if horizontal then
            self:line(scope,plot,"Grid",t.position,0,t.position,1,w,h,grid,1)
            self:placedLabel(scope,canvas,"Tick",Charts.format(t.value,node.unit),left+t.position*w-23,h+10,46,18,11,nil,"Center")
        else
            self:line(scope,plot,"Grid",0,t.position,1,t.position,w,h,grid,1)
            self:placedLabel(scope,canvas,"Tick",Charts.format(t.value,node.unit),0,8+t.position*h-8,left-4,16,11,nil,"Right")
        end
    end
    if plan.zero then
        if horizontal then self:line(scope,plot,"ZeroAxis",plan.zero,0,plan.zero,1,w,h,self:color("#E8F0F8"),1)
        else self:line(scope,plot,"ZeroAxis",0,plan.zero,1,plan.zero,w,h,self:color("#E8F0F8"),1) end
    end
    for _,m in ipairs(plan.marks) do
        local c=self:color(m.color)
        if m.kind=="rect" then self:rect(scope,plot,"DataRect",m.x*w,m.y*h,m.w*w,math.max(m.minPixels or 0,m.h*h),c)
        elseif m.kind=="point" then local p=self:rect(scope,plot,"DataPoint",m.x*w-3,m.y*h-3,6,6,c); self:corner(scope,p,0,true)
        else self:line(scope,plot,"DataLine",m.x,m.y,m.x2,m.y2,w,h,c,2) end
    end
    for _,t in ipairs(plan.xTicks) do
        if horizontal then self:placedLabel(scope,canvas,"Category",t.label,0,8+t.position*h-9,left-4,18,11,nil,"Right")
        else
            local label=self:placedLabel(scope,canvas,"Category",t.label,left+t.position*w-22,h+11,44,25,11,nil,"Center"); label.TextWrapped=true
        end
    end
    self:placedLabel(scope,canvas,"AxisCaption",horizontal and (node.xLabel~="" and node.xLabel or "Value") or node.xLabel,
        left,h+36,w,18,12,nil,"Center")
    if node.yLabel~="" then self:label(scope,parent,"YAxisLabel",node.yLabel,13) end
    for _,l in ipairs(plan.legend) do self:label(scope,parent,"Legend",l.label,13,self:color(l.color)) end
end
function R:illustration(scope,parent,node,width)
    local U=self.env.UDim2
    local w=math.max(70,math.min(width,node.width)); local h=math.max(50,w*node.height/node.width)
    local canvas=self:frame(scope,parent,"LayoutCanvas",U.fromOffset(w,h),nil,self:color("#142232"),0); canvas.ClipsDescendants=true
    for i,s in ipairs(node.shapes) do
        local c=self:color(s.color)
        if s.kind=="line" then self:line(scope,canvas,"ShapeLine",s.x,s.y,s.x2,s.y2,w,h,c,s.thickness,s.transparency,s.layer)
        elseif s.kind=="polygon" then
            for _,p in ipairs(Geometry.polygon(s.points,s.rotation,w,h)) do
                self:rect(scope,canvas,"PolygonRun",p.x*w,p.y*h,p.w*w,p.h*h+.15,c,s.transparency,0,s.layer)
            end
        elseif s.kind=="text" then
            local label=self:placedLabel(scope,canvas,"ShapeText",s.text,s.x*w,s.y*h,s.w*w,s.h*h,math.clamp(s.h*h*.55,10,22),c,"Center")
            label.TextWrapped=true; label.TextTransparency=s.transparency; label.Rotation=s.rotation; label.ZIndex=s.layer
        else
            local sw,sh=s.w*w,s.h*h
            local x,y=s.x*w,s.y*h
            if s.kind=="circle" then local d=math.min(sw,sh); x+=(sw-d)/2; y+=(sh-d)/2; sw=d; sh=d end
            local f=self:rect(scope,canvas,"Shape_"..i,x,y,sw,sh,c,s.transparency,s.rotation,s.layer)
            if s.kind=="rounded" or s.kind=="circle" then self:corner(scope,f,s.radius or 0,s.kind=="circle") end
            if s.gradient then self:make(scope,"UIGradient","Gradient",f,{Color=self.env.ColorSequence.new(self:color(s.gradient.from),self:color(s.gradient.to)),Rotation=s.gradient.rotation}) end
        end
    end
    return canvas
end
local Context={}
Context.__index=Context
function Context:watch(scope,key,callback)
    local list=self.watchers[key] or {}; self.watchers[key]=list
    local record={callback=callback}; table.insert(list,record)
    scope:add(function() local i=table.find(list,record); if i then table.remove(list,i) end end)
    callback(self.localState.values[key])
end
function Context:changed(key)
    for _,r in ipairs(table.clone(self.watchers[key] or {})) do
        if table.find(self.watchers[key],r) then
            local ok=pcall(r.callback,self.localState.values[key]); if not ok then self.renderer.failures+=1 end
        end
    end
end
function Context:set(key,value)
    if Visual.update(self.descriptor,self.localState,key,value) then self:changed(key); self.feedback.Visible=false; return true end
    self.feedback.Text="Value rejected by local constraints."; self.feedback.Visible=true; return false
end
function Context:act(action)
    if Visual.action(self.descriptor,self.localState,action) then self:changed(action.key); self.feedback.Visible=false
    else self.feedback.Text="Action rejected by local constraints."; self.feedback.Visible=true end
end
function R:descriptor(scope,parent,descriptor,localState,width,options)
    local root=self:stack(scope,parent,"DeclarativeUI",false,6)
    if descriptor.title~="" then self:label(scope,root,"DescriptorTitle",descriptor.title,18) end
    local ctx=setmetatable({descriptor=descriptor,localState=localState,watchers={},options=options or {},renderer=self},Context)
    ctx.feedback=self:label(scope,root,"LocalFeedback","",13,self:color("#FFB454")); ctx.feedback.Visible=false
    for i,n in ipairs(descriptor.nodes) do self:tryNode(scope,root,n,ctx,width,i) end
    return root,ctx
end
function R:tryNode(scope,parent,node,ctx,width,order,fraction)
    local attempt=self:scope(scope)
    local ok,result=pcall(self.node,self,attempt,parent,node,ctx,width,order,fraction)
    if not ok then
        attempt:destroy(); self.failures+=1
        ctx.feedback.Text="A component exceeded the native render budget."; ctx.feedback.Visible=true
        return nil
    end
    return result
end
function R:node(scope,parent,node,ctx,width,order,fraction)
    local U,E=self.env.UDim2,self.env.Enum
    local shellScope=self:scope(scope)
    local shell=self:stack(shellScope,parent,"Node_"..node.id,false,4)
    shell.LayoutOrder=order or 0
    if fraction then shell.Size=U.new(fraction,-4,0,0) end
    local contentScope
    local function update(visible)
        if not visible then
            if contentScope then contentScope:destroy(); contentScope=nil end
            shell.Visible=false; return
        end
        shell.Visible=true; if contentScope then return end
        contentScope=self:scope(nil)
        local ok,reason=pcall(self.content,self,contentScope,shell,node,ctx,width)
        if not ok then
            contentScope:destroy(); contentScope=self:scope(nil); self.failures+=1
            local code=type(reason)=="string" and reason:match("^[A-Z_]+$") and reason or "NATIVE_RENDER"
            pcall(self.label,self,contentScope,shell,"Fallback","Component unavailable · "..code,13,self:color("#FFB454"))
        end
    end
    shellScope:add(function() if contentScope then contentScope:destroy(); contentScope=nil end end)
    if node.visibleWhen then
        ctx:watch(shellScope,node.visibleWhen.key,function(v) update(v==node.visibleWhen.equals) end)
    else update(true) end
    return shell
end
function R:lazy(scope,parent,node,ctx,width)
    local suffix=node.kind=="scene" and "3D model" or (node.kind=="illustration" and "Image by Layout" or "")
    local educational=EduSchema.lazy[node.kind]==true
    if educational then suffix=({["medical-simulation"]="Medical Simulation",["physics-simulation"]="2D Physics Simulation",anatomy="Anatomy Explorer"})[node.kind] end
    local title=node.title..(suffix~="" and " "..suffix or "")
    local opened=ctx.localState.open[node.id]
    if educational then opened=false end
    if opened==nil then opened=node.kind=="illustration" and ctx.options.noLazy==true and node.geometryCost<=12
        end
    local content
    local toggle
    local function update()
        if not opened then
            if content then content:destroy(); content=nil end
            toggle.Text="Open "..title; return
        end
        toggle.Text="Close "..title
        if content then return end
        content=self:scope(nil)
        local ok=pcall(function()
            local box=self:stack(content,parent,"LazyContent",false,4)
            if node.kind=="scene" then Scene.mount(self,content,box,node,ctx,width)
            elseif node.kind=="illustration" then self:illustration(content,box,node,width)
            elseif educational then Education.mount(self,content,box,node,width)
            else for i,c in ipairs(node.children) do self:tryNode(content,box,c,ctx,width,i) end end
        end)
        if not ok then
            content:destroy(); content=nil; opened=false; if not educational then ctx.localState.open[node.id]=false end
            toggle.Text="Open "..title; ctx.feedback.Text="Component unavailable within renderer budget."; ctx.feedback.Visible=true
            self.failures+=1
        end
    end
    toggle=self:button(scope,parent,"LazyToggle","Open "..title,function()
        opened=not opened; if not educational then ctx.localState.open[node.id]=opened end; update()
    end)
    scope:add(function() if content then content:destroy(); content=nil end end)
    if node.kind=="illustration" and node.geometryCost<=12 then
        local key={}
        self.lazyOptions[key]=function(value)
            ctx.options.noLazy=value
            if ctx.localState.open[node.id]==nil then opened=value; update() end
        end
        scope:add(function() self.lazyOptions[key]=nil end)
    end
    update()
end
function R:content(scope,parent,n,ctx,width)
    local U,E=self.env.UDim2,self.env.Enum
    local kind=n.kind
    if kind=="fallback" then self:label(scope,parent,"Fallback","Component unavailable · "..n.code,13,self:color("#FFB454"))
    elseif kind=="text" or kind=="status" then
        local label=self:label(scope,parent,"Text",n.text,n.size or 16,n.color and self:color(n.color) or nil)
        local function apply(text) if n.rich then local value,rich=safeRich(text); label.RichText=rich; label.Text=value else label.Text=text end end
        apply(n.text)
        if n.binding then ctx:watch(scope,n.binding.key,function(v) apply(n.binding.prefix..tostring(v)..n.binding.suffix) end) end
    elseif kind=="icon" then
        local icon=Icons.resolve(n.name,self.assets); self:image(scope,parent,"Icon_"..n.name,icon.image,icon.fallback,24,24)
    elseif kind=="image" then self:image(scope,parent,"Image",Icons.image(n.asset,self.assets),n.alt,math.min(width,220),n.height)
    elseif kind=="divider" then self:frame(scope,parent,"Divider",U.new(1,0,0,1),nil,self:color("#59758B"),0)
    elseif kind=="row" or kind=="column" or kind=="card" then
        if kind=="card" then parent.BackgroundTransparency=0; parent.BackgroundColor3=self:color("#1D3044"); self:corner(scope,parent,8); self:label(scope,parent,"CardTitle",n.title,18) end
        local horiz=kind=="row" and width>=340
        local group=self:stack(scope,parent,"Children",horiz,4)
        for i,c in ipairs(n.children) do self:tryNode(scope,group,c,ctx,horiz and width/#n.children-4 or width,i,horiz and 1/#n.children or nil) end
    elseif kind=="table" then
        local columns=#n.headings
        local horizontal=width>=columns*55
        if not horizontal then
            -- Stacked field pairs preserve all values at narrow widths.
            for i,row in ipairs(n.rows) do
                local card=self:stack(scope,parent,"TableRecord",false,2); card.BackgroundTransparency=0; card.BackgroundColor3=self:color("#203249")
                for j,v in ipairs(row) do self:label(scope,card,"Cell",n.headings[j]..": "..(type(v)=="table" and "—" or tostring(v)),14) end
            end
            if #n.rows==0 then self:label(scope,parent,"EmptyTable",table.concat(n.headings," · "),14) end
        else
            local function row(values,heading,order)
                local group=self:stack(scope,parent,heading and "TableHead" or "TableRow",true,2); group.LayoutOrder=order
                if heading then group.BackgroundTransparency=0; group.BackgroundColor3=self:color("#244967") end
                for i,v in ipairs(values) do
                    local label=self:label(scope,group,"Cell",type(v)=="table" and "—" or tostring(v),13)
                    label.Size=U.new(1/columns,-2,0,20); label.LayoutOrder=i
                end
            end
            row(n.headings,true,0); for i,v in ipairs(n.rows) do row(v,false,i) end
        end
    elseif EduSchema.lazy[kind] then
        local notice=self:label(scope,parent,"EducationalDisclaimer",kind=="physics-simulation" and Education.PHYSICS_NOTICE or Medical.NOTICE,15)
        notice.LayoutOrder=-2
        self:lazy(scope,parent,n,ctx,width)
    elseif kind=="knowledge-check" then Education.mount(self,scope,parent,n,width)
    elseif kind=="expand" or kind=="illustration" or kind=="scene" then self:lazy(scope,parent,n,ctx,width)
    elseif kind=="button" then self:button(scope,parent,"Control",n.label,function() ctx:act(n.action) end)
    elseif kind=="toggle" then
        local b=self:button(scope,parent,"Control","",function() ctx:set(n.bind,not ctx.localState.values[n.bind]) end)
        ctx:watch(scope,n.bind,function(v) b.Text=n.label..": "..(v and "On" or "Off") end)
    elseif kind=="progress" or kind=="slider" then
        local label=self:label(scope,parent,"ValueLabel","",14)
        local track=self:frame(scope,parent,"Track",U.new(1,0,0,kind=="slider" and 22 or 10),nil,self:color("#394E62"),0); self:corner(scope,track,4)
        local fill=self:frame(scope,track,"Fill",U.fromScale(0,1),nil,self:color("#4FBAFF"),0); self:corner(scope,fill,4)
        local function show(v)
            label.Text=n.label..": "..Charts.format(v)
            fill.Size=U.fromScale(math.clamp((v-n.min)/(n.max-n.min),0,1),1)
        end
        if n.bind then ctx:watch(scope,n.bind,show) else show(n.value) end
        if kind=="slider" then
            local function change(v)
                local snapped=n.min+math.floor((v-n.min)/n.step+.5)*n.step
                ctx:set(n.bind,math.clamp(snapped,n.min,n.max))
            end
            local buttons=self:stack(scope,parent,"SliderSteps",true,4)
            self:button(scope,buttons,"Decrement","−",function() change(ctx.localState.values[n.bind]-n.step) end,.5)
            self:button(scope,buttons,"Increment","+",function() change(ctx.localState.values[n.bind]+n.step) end,.5)
            track.Active=true
            local pointer
            local function fromInput(input)
                if input and input.Position and track.AbsoluteSize.X>0 then
                    local fraction=math.clamp((input.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
                    change(n.min+fraction*(n.max-n.min))
                end
            end
            scope:connect(track.InputBegan,function(input)
                if input and (input.UserInputType==E.UserInputType.Touch or input.UserInputType==E.UserInputType.MouseButton1) then pointer=input; fromInput(input) end
            end)
            scope:connect(self.env.inputChanged or track.InputChanged,function(input)
                if pointer and input and (input==pointer or (pointer.UserInputType==E.UserInputType.MouseButton1 and input.UserInputType==E.UserInputType.MouseMovement)) then fromInput(input) end
            end)
            scope:connect(self.env.inputEnded or track.InputEnded,function(input) if input==pointer then pointer=nil end end)
        end
    elseif kind=="dropdown" then
        local choices; local b
        b=self:button(scope,parent,"Control","",function() choices.Visible=not choices.Visible end)
        choices=self:stack(scope,parent,"Choices",false,2); choices.Visible=false
        for _,v in ipairs(n.options) do self:button(scope,choices,"Option",v,function() if ctx:set(n.bind,v) then choices.Visible=false end end) end
        ctx:watch(scope,n.bind,function(v) b.Text=n.label..": "..v.." ▾" end)
    elseif kind=="input" then
        self:label(scope,parent,"InputLabel",n.label,14)
        local box=self:make(scope,"TextBox","Control",parent,{Text=ctx.localState.values[n.bind],Size=U.new(1,0,0,40),
            TextSize=16,Font=E.Font.SourceSans,RichText=false,TextWrapped=true,ClearTextOnFocus=false,
            TextColor3=self:color("#FFFFFF"),BackgroundColor3=self:color("#244967"),BorderSizePixel=0})
        ctx:watch(scope,n.bind,function(v) if not box:IsFocused() then box.Text=v end end)
        scope:connect(box.FocusLost,function() if not ctx:set(n.bind,box.Text) then box.Text=ctx.localState.values[n.bind] end end)
    elseif kind=="chart" then self:chart(scope,parent,n,width)
    elseif kind=="math" then
        local ast=Math.parse(n.latex)
        if ast then
            local box=Math.layout(ast,18,function(t,s) return self:measure(t,s) end); local scale=math.min(1,width/math.max(1,box.w))
            if scale>=.35 and #box.items<=120 then self:math(scope,parent,box,scale,nil)
            else self:label(scope,parent,"MathFallback",n.latex,15) end
        else self:label(scope,parent,"MathFallback",n.latex,15) end
    end
end
function R:message(scope,parent,message,width,alignment,color,options)
    if message.visuals then
        local container=self:stack(scope,parent,"VisualMessage",false,6)
        for i,seg in ipairs(message.visuals.segments) do
            local segmentScope=self:scope(scope)
            local ok=pcall(function()
                local box=self:stack(segmentScope,container,"Segment_"..i,false,4);box.LayoutOrder=i
                if seg.kind=="text" then
                    self:plain(segmentScope,box,message.text:sub(seg.start,seg.finish-1),Inline.sliceMarks(message.marks,seg.start,seg.finish),width,alignment,color)
                elseif seg.kind=="descriptor" then self:descriptor(segmentScope,box,seg.descriptor,seg.localState,width,options)
                else self:label(segmentScope,box,"Fallback","Visualization unavailable · "..seg.code,14,self:color("#FFB454")) end
            end)
            if not ok then
                segmentScope:destroy();self.failures+=1
                local fallbackScope=self:scope(scope)
                local shown=pcall(function()
                    local label=self:label(fallbackScope,container,"Fallback","Visualization unavailable within native budget.",14,self:color("#FFB454"));label.LayoutOrder=i
                end)
                if not shown then fallbackScope:destroy() end
            end
        end
        return container
    end
    return self:inline(scope,parent,message.text,message.marks,width,alignment,color)
end
return R
