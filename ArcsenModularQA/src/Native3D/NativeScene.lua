-- Scoped ViewportFrame/WorldModel only. No access to Workspace or game entities.
local Scene={}
local function clone(v) return {v[1],v[2],v[3]} end
function Scene.orbit(camera)
    local yaw,pitch=math.rad(camera.yaw),math.rad(camera.pitch)
    local r=camera.radius; local t=camera.target
    return {t[1]+r*math.cos(pitch)*math.sin(yaw),t[2]+r*math.sin(pitch),t[3]+r*math.cos(pitch)*math.cos(yaw)}
end
function Scene.transform(o,values,animation,elapsed)
    local p,s,r=clone(o.position),clone(o.size),clone(o.rotation)
    local tr=o.transparency
    if o.binding then
        local b=o.binding; local value=values[b.key]*b.scale+b.offset
        if b.property=="positionX" then p[1]=math.clamp(value,-32,32)
        elseif b.property=="positionY" then p[2]=math.clamp(value,-32,32)
        elseif b.property=="positionZ" then p[3]=math.clamp(value,-32,32)
        elseif b.property=="sizeX" then s[1]=math.clamp(value,.1,20)
        elseif b.property=="rotationY" then r[2]=value%360
        elseif b.property=="transparency" then tr=math.clamp(value,0,1) end
    end
    if animation and animation.object==o.id then
        local index=animation.axis=="x" and 1 or (animation.axis=="y" and 2 or 3)
        r[index]=(r[index]+elapsed*animation.degreesPerSecond)%360
    end
    return {position=p,size=s,rotation=r,transparency=tr}
end
function Scene.mount(R,scope,parent,node,ctx,width)
    local env=R.env; local U,E,V,C=env.UDim2,env.Enum,env.Vector3,env.CFrame
    if not V or not C then error("NATIVE_3D_UNAVAILABLE",0) end
    local view=R:make(scope,"ViewportFrame","Viewport",parent,{Size=U.new(1,0,0,math.clamp(width*.66,150,260)),
        BackgroundColor3=R:color("#182536"),BorderSizePixel=0,Active=true,ClipsDescendants=true,
        Ambient=R:color("#B0B0B0"),LightColor=R:color("#FFFFFF"),LightDirection=V.new(-1,-2,-1)})
    local world=R:make(scope,"WorldModel","OwnedWorld",view,{})
    local camera=R:make(scope,"Camera","OwnedCamera",view,{FieldOfView=node.camera.fov})
    view.CurrentCamera=camera
    local saved=ctx.localState.cameras[node.id]
    if not saved then saved={target=clone(node.camera.target),radius=node.camera.radius,yaw=node.camera.yaw,pitch=node.camera.pitch,fov=node.camera.fov}; ctx.localState.cameras[node.id]=saved end
    local function look()
        local p=Scene.orbit(saved); camera.CFrame=C.lookAt(V.new(table.unpack(p)),V.new(table.unpack(saved.target)))
        camera.FieldOfView=saved.fov
    end
    look()
    local elapsed=ctx.localState.animations[node.id] or 0
    local parts={}
    local shapes={block=E.PartType.Block,ball=E.PartType.Ball,cylinder=E.PartType.Cylinder}
    local function update(o)
        local part=parts[o.id]
        local t=Scene.transform(o,ctx.localState.values,node.animation,elapsed)
        part.Size=V.new(table.unpack(t.size))
        part.CFrame=C.new(table.unpack(t.position))*C.Angles(math.rad(t.rotation[1]),math.rad(t.rotation[2]),math.rad(t.rotation[3]))
        part.Transparency=t.transparency
    end
    for _,o in ipairs(node.objects) do
        local props={Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
            Color=R:color(o.color),Material=E.Material[o.material]}
        if o.shape~="wedge" then props.Shape=shapes[o.shape] end
        local part=R:make(scope,o.shape=="wedge" and "WedgePart" or "Part","Part_"..o.id,world,props)
        parts[o.id]=part; update(o)
        if o.binding then ctx:watch(scope,o.binding.key,function() update(o) end) end
    end
    local function rotate(dx,dy)
        saved.yaw=(saved.yaw+dx)%360; saved.pitch=math.clamp(saved.pitch+dy,-75,75); look()
    end
    local function zoom(f) saved.radius=math.clamp(saved.radius*f,3,80); look() end
    local actions=R:stack(scope,parent,"CameraControls",true,4)
    R:button(scope,actions,"RotateLeft","↶",function() rotate(-20,0) end,.19)
    R:button(scope,actions,"RotateRight","↷",function() rotate(20,0) end,.19)
    R:button(scope,actions,"ZoomIn","+",function() zoom(.8) end,.19)
    R:button(scope,actions,"ZoomOut","−",function() zoom(1.25) end,.19)
    R:button(scope,actions,"Reset","Reset",function()
        saved.target=clone(node.camera.target); saved.radius=node.camera.radius; saved.yaw=node.camera.yaw; saved.pitch=node.camera.pitch; saved.fov=node.camera.fov; look()
    end,.19)
    local pointer,px,py
    scope:connect(view.InputBegan,function(input)
        if input and (input.UserInputType==E.UserInputType.Touch or input.UserInputType==E.UserInputType.MouseButton1) and input.Position then
            pointer=input; px=input.Position.X; py=input.Position.Y
        end
    end)
    local function changed(input)
        if not pointer or not input or not input.Position then return end
        if input~=pointer and not (pointer.UserInputType==E.UserInputType.MouseButton1 and input.UserInputType==E.UserInputType.MouseMovement) then return end
        local x,y=input.Position.X,input.Position.Y
        rotate((x-px)*.5,(py-y)*.4); px,py=x,y
    end
    local function ended(input) if input==pointer then pointer=nil end end
    scope:connect(env.inputChanged or view.InputChanged,changed)
    scope:connect(env.inputEnded or view.InputEnded,ended)
    if node.animation and elapsed<node.animation.seconds and env.after and R.animations<2 then
        R.animations+=1; local active=true; local cancel
        local interval=1/15
        local function release()
            if not active then return end
            active=false; R.animations-=1
            if cancel then pcall(cancel); cancel=nil end
        end
        scope:add(release)
        local function step()
            if not active or scope.closed then return end
            elapsed=math.min(node.animation.seconds,elapsed+interval)
            ctx.localState.animations[node.id]=elapsed
            for _,obj in ipairs(node.objects) do if obj.id==node.animation.object then update(obj); break end end
            if elapsed<node.animation.seconds then cancel=env.after(interval,step) else release() end
        end
        cancel=env.after(interval,step)
    elseif node.animation and elapsed<node.animation.seconds then
        R:label(scope,parent,"AnimationUnavailable","Animation paused: native animation budget unavailable.",13)
    end
    return view
end
return Scene
