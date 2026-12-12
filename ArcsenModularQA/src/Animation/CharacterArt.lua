-- Native image surface and shared resolver. No remapping, lookups, or dynamic asset loaders.
local Registry=if script then require(script.Parent.AnimationRegistry) else require("./AnimationRegistry")
local Pack=if script then require(script.Parent.AnimationPack) else require("./AnimationPack")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Player=if script then require(script.Parent.AnimationPlayer) else require("./AnimationPlayer")
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local Art={FURSUIT="Arcsen (Fursuit)",LUCIDE="Arcsen (Lucide icon + Rotation)"}
function Art.resolve(char,action,variant,pack,available,assets)
    if not Registry[char] or not Registry[char][action] then return nil end
    local icon=Icons.resolve("bot",assets).image
    local function iconSpec(rotate)
        return {frames={icon},fps=rotate and 12 or 0,steps=rotate and ((action=="When Click" or action=="When Hold") and 12 or 24) or 1,loop=true,tint=true,rotation=rotate,icon=icon}
    end
    if variant==Art.LUCIDE then return iconSpec(action~="Idle") end
    local a=variant=="Custom" and pack and pack[char][action] or (variant==Art.FURSUIT and Registry[char][action])
    local refs={}
    if a then
        for _,id in ipairs(a.frames) do
            local allowed=true
            if available and variant=="Custom" then local ok,result=pcall(available,id); allowed=ok and result~=false end
            if Pack.validId(id) and allowed then table.insert(refs,"rbxassetid://"..id) end
        end
    end
    if #refs==0 then return iconSpec(false) end
    return {frames=refs,fps=#refs==1 and 0 or a.fps,loop=a.loop,tint=false,icon=icon}
end
function Art.mount(v,parent,name,size,button,finished,drawn)
    local U,E=v.env.UDim2,v.env.Enum
    local scope=Cleanup.new()
    local frame=v:frame(name,parent,U.fromOffset(size,size),nil,nil,1)
    frame.ClipsDescendants=false
    local glyph=v:label("CharacterFallbackGlyph",frame,"◇",U.fromScale(1,1),nil,math.floor(size*.55))
    local fallback=v:make("ImageLabel","CharacterFallbackIcon",frame,{Size=U.fromScale(1,1),BackgroundTransparency=1,
        ScaleType=E.ScaleType.Fit,ZIndex=2})
    local image=v:make(button and "ImageButton" or "ImageLabel","CharacterImage",frame,{
        Size=U.fromScale(1,1),Position=U.fromScale(.5,.5),AnchorPoint=v.env.Vector2.new(.5,.5),BackgroundTransparency=1,
        ScaleType=E.ScaleType.Fit,ZIndex=3,Rotation=0})
    if button then image.AutoButtonColor=false end
    local surface={frame=frame,image=image,fallback=fallback,glyph=glyph,scope=scope,visible=false}
    local function update()
        fallback.Visible=not image.IsLoaded
        glyph.Visible=not image.IsLoaded and not fallback.IsLoaded
    end
    scope:connect(image:GetPropertyChangedSignal("IsLoaded"),update)
    scope:connect(fallback:GetPropertyChangedSignal("IsLoaded"),update)
    function surface:theme()
        local color=v.colors.assistant
        fallback.ImageColor3=color; glyph.TextColor3=color
        if self.player.spec then image.ImageColor3=self.player.spec.tint and color or v.env.Color3.fromRGB(255,255,255) end
    end
    surface.player=Player.new(v.env,function(spec,index,total)
        local ref=spec.frames[spec.rotation and 1 or index]
        if image.Image~=ref then image.Image=ref end
        if fallback.Image~=spec.icon then fallback.Image=spec.icon end
        image.Rotation=spec.rotation and (index-1)*360/total or 0
        surface:theme(); update()
        if drawn then drawn(index,total,spec.fps) end
    end,finished)
    frame.Visible=false
    function surface:hide()
        self.visible=false; self.frame.Visible=false; self.player:set(nil,false,false); self.key=nil
    end
    function surface:show(key,spec,animated,play)
        self.visible=true; self.frame.Visible=true
        if self.key~=key then
            self.key=key; self.player:set(spec,animated,play)
        else self:theme() end
    end
    function surface:destroy()
        self.player:destroy(); self.scope:destroy(); pcall(function() self.frame:Destroy() end)
    end
    return surface
end
return Art
