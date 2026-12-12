-- One lazy native panel in the existing nested Settings hierarchy.
local Pack=if script then require(script.Parent.Parent.Animation.AnimationPack) else require("../Animation/AnimationPack")
local Registry=if script then require(script.Parent.Parent.Animation.AnimationRegistry) else require("../Animation/AnimationRegistry")
local Art=if script then require(script.Parent.Parent.Animation.CharacterArt) else require("../Animation/CharacterArt")
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local UI={}
function UI.close(v)
    local p=v.characterPanel; if not p then return end
    v.characterPanel=nil
    if p.preview then p.preview:destroy(); p.preview=nil end
    p.scope:destroy(); pcall(function() p.root:Destroy() end)
end
function UI.visibility(v)
    local p=v.characterPanel; if not p then return end
    local id=p.id
    if not v.opened or not v.settingsOpen or (v.narrow and v.historyOpen) then UI.close(v); return end
    while id do
        local m=v.settingsMounted[id]
        if not m or not m.shell.Visible or (id~=p.id and m.body and not m.body.Visible) then UI.close(v); return end
        id=v.settingsTree.entries[id].parent
    end
    if p.preview then p.preview:theme(); if p.checkPreview then p:checkPreview() end end
end
local function panel(v,id)
    if v.characterPanel and v.characterPanel.id==id then UI.close(v); return nil end
    UI.close(v)
    if not v.opened or not v.settingsOpen then return nil end
    local U,E=v.env.UDim2,v.env.Enum
    local root=v:frame("CharacterPanel",v.settingsMounted[id].shell,U.new(1,0,0,0),nil,nil,1)
    root.AutomaticSize=E.AutomaticSize.Y; root.LayoutOrder=2
    v:make("UIListLayout","PanelLayout",root,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,4),HorizontalAlignment=E.HorizontalAlignment.Center})
    local p={root=root,id=id,scope=Cleanup.new(),order=0}
    v.characterPanel=p
    local function setup(obj)
        p.order+=1; obj.LayoutOrder=p.order; return obj
    end
    function p:label(name,value,h)
        local o=setup(v:label(name,root,value,U.new(1,-4,0,h or 38),nil,15)); o.TextColor3=v.colors.panelText; return o
    end
    function p:button(name,text,fn)
        local o=setup(v:button(name,root,text,U.new(1,-4,0,40),nil,function()
            if v.characterPanel~=p then return false,"Panel closed." end
            return fn()
        end,p.scope))
        o.TextColor3=v.colors.panelText; o.BackgroundColor3=v.colors.panel; return o
    end
    function p:field(name,value,h,placeholder)
        local o=setup(v:make("TextBox",name,root,{Text=tostring(value),PlaceholderText=placeholder or "",
            Size=U.new(1,-4,0,h or 42),Font=E.Font.SourceSans,TextSize=16,TextColor3=v.colors.panelText,
            BackgroundColor3=v.colors.panel,BorderSizePixel=0,TextWrapped=true,RichText=false,ClearTextOnFocus=false,MultiLine=(h or 42)>80}))
        v:corner(o,4); return o
    end
    function p:previewControls(resolve)
        if self.preview then return end
        local stat=self:label("PreviewFrameStatus","Frame 1 / 1",32)
        self.preview=Art.mount(v,root,"AnimationPreviewImage",110,false,function() self.wantPlay=false end,function(index,total,fps)
            stat.Text="Frame "..index.." / "..total.." · "..(fps==0 and "Static" or tostring(fps).." FPS")
        end)
        setup(self.preview.frame)
        self.loopOverride=nil
        self.wantPlay=false
        function self:checkPreview()
            if not self.preview.visible then return end
            local frame=self.preview.frame
            local a,b=frame.AbsolutePosition,frame.AbsoluteSize
            local x,y=v.settings.AbsolutePosition,v.settings.AbsoluteSize
            local inView=a.Y+b.Y>x.Y and a.Y<x.Y+y.Y and a.X+b.X>x.X and a.X<x.X+y.X
            if self.wantPlay and inView then self.preview.player:resume()
            else self.preview.player:pause() end
        end
        self.scope:connect(v.settings:GetPropertyChangedSignal("CanvasPosition"),function() self:checkPreview() end)
        self.scope:connect(self.preview.frame:GetPropertyChangedSignal("AbsolutePosition"),function() self:checkPreview() end)
        self.scope:connect(v.settings:GetPropertyChangedSignal("AbsoluteSize"),function() self:checkPreview() end)
        function self:loadPreview(play)
            local spec=resolve()
            if not spec then self.preview:hide(); return false end
            if self.loopOverride~=nil then spec.loop=self.loopOverride end
            self.previewSerial=(self.previewSerial or 0)+1
            self.wantPlay=play
            self.preview:show(tostring(self.previewSerial),spec,true,false); self:checkPreview()
            return true
        end
        self:button("PreviewPlay","Play",function()
            local player=self.preview.player; local s=player.spec
            if s and s.fps>0 and not s.loop and player.elapsed>=(s.steps or #s.frames)/s.fps then player:restart(false) end
            self.wantPlay=true; self:checkPreview(); return true
        end)
        self:button("PreviewPause","Pause",function() self.wantPlay=false; self.preview.player:pause(); return true end)
        self:button("PreviewRestart","Restart",function() self.wantPlay=true; self.preview.player:restart(false); self:checkPreview(); return true end)
        self:button("PreviewPrevious","Previous frame",function() self.wantPlay=false; self.preview.player:step(-1); return true end)
        self:button("PreviewNext","Next frame",function() self.wantPlay=false; self.preview.player:step(1); return true end)
        local loop
        loop=self:button("PreviewLoop","Loop preview: action default",function()
            local s=self.preview.player.spec
            if not s then return false,"No action to preview." end
            self.loopOverride=not s.loop; s.loop=self.loopOverride
            loop.Text="Loop preview: "..(s.loop and "On" or "Off")
            return true
        end)
    end
    p:button("CloseCharacterPanel","Close",function() UI.close(v); return true end)
    v.settingsTree:use(id); v:refreshSettings()
    return p
end
local function current(v) return assert(Pack.decode(v.state.settings.CustomAnimationPack)) end
local function resolve(v,char,action,variant,pack)
    return Art.resolve(char,action,variant,pack,v.options.characterAssetAvailable,v.state.rendererAssets)
end
function UI.preview(v,id)
    local p=panel(v,id); if not p then return true end
    local char,action,variant="Mascot","Idle",Art.FURSUIT
    local charButton,sourceButton,actionButton
    local function update()
        charButton.Text=char; sourceButton.Text=variant; actionButton.Text="Action: "..action
        p:loadPreview(false)
    end
    charButton=p:button("PreviewCharacter",char,function() char=char=="Mascot" and "Pet" or "Mascot"; action="Idle"; update(); return true end)
    sourceButton=p:button("PreviewSource",variant,function()
        local variants={Art.FURSUIT,Art.LUCIDE,"Custom"}
        variant=variants[(table.find(variants,variant) or 1)%#variants+1]; update(); return true
    end)
    actionButton=p:button("PreviewAction","Action: "..action,function()
        local actions=Registry.order[char]; action=actions[(table.find(actions,action) or 1)%#actions+1]; update(); return true
    end)
    p:previewControls(function() return resolve(v,char,action,variant,current(v)) end)
    update(); return true
end
function UI.editor(v,id,char,action)
    local p=panel(v,id); if not p then return true end
    local index=1
    p:label("EditorTitle",char.." · "..action,32)
    local frameLabel=p:label("CustomFrameIndex","",32)
    local idField=p:field("CustomFrameId","",42,"Direct Roblox Image Asset ID")
    local fps=p:field("CustomFPS",3,42,"FPS 1–20")
    local loopButton
    local function get() return current(v)[char][action] end
    local function update()
        local a=get(); index=math.clamp(index,1,math.max(1,#a.frames))
        frameLabel.Text=#a.frames==0 and "No custom frames · Lucide fallback" or "Frame "..index.." / "..#a.frames
        idField.Text=a.frames[index] or ""; fps.Text=tostring(a.fps)
        loopButton.Text="Loop: "..(a.loop and "On" or "Off")
        if p.preview then p:loadPreview(false) end
    end
    local function edit(op,value)
        if v.state.readOnly then return false,"Settings are read-only." end
        local raw,reason=Pack.edit(v.state.settings.CustomAnimationPack,char,action,op,index,value)
        if not raw then return false,reason end
        local ok,err=v.app:setSetting("CustomAnimationPack",raw)
        if not ok then return false,err end
        if op=="add" then index=#get().frames elseif op=="reuse" then index+=1 elseif op=="move" then index+=value end
        update(); return true
    end
    p:button("EditorPrev","Select previous frame",function() index=math.max(1,index-1); update(); return true end)
    p:button("EditorNext","Select next frame",function() index=math.min(math.max(1,#get().frames),index+1); update(); return true end)
    p:button("EditorAdd","Add frame from entered ID",function() return edit("add",idField.Text) end)
    p:button("EditorReplace","Replace selected ID",function() return edit("replace",idField.Text) end)
    p:button("EditorRemove","Remove selected frame",function() return edit("remove") end)
    p:button("EditorReuse","Reuse selected frame",function() return edit("reuse") end)
    p:button("EditorEarlier","Move frame earlier",function() return edit("move",-1) end)
    p:button("EditorLater","Move frame later",function() return edit("move",1) end)
    p:button("EditorFPS","Apply FPS (1–20)",function() return edit("fps",fps.Text) end)
    loopButton=p:button("EditorLoop","Loop",function() return edit("loop",not get().loop) end)
    p:button("EditorRestore","Restore original action frames",function() return edit("restore") end)
    local adapter=v.options.animationImagePicker
    p:button("EditorLocalImage",type(adapter)=="table" and adapter.authorized==true and type(adapter.selectImageId)=="function"
        and "Select image using authorized host" or "Local image selection unavailable",function()
        if type(adapter)~="table" or adapter.authorized~=true or type(adapter.selectImageId)~="function" then return false,"Local image selection unavailable; enter a Roblox Image Asset ID." end
        if v.state.readOnly then return false,"Settings are read-only." end
        -- Host can return a persistent, explicitly selected direct Roblox Image Asset ID only.
        local before=v.state.settings.CustomAnimationPack
        local ok,selected=pcall(adapter.selectImageId)
        if v.characterPanel~=p or v.state.settings.CustomAnimationPack~=before then return false,"Editor changed during selection." end
        if not ok or not Pack.validId(selected) then return false,"Local image selection canceled or unavailable." end
        return edit("add",selected)
    end)
    p:previewControls(function() return resolve(v,char,action,"Custom",current(v)) end)
    update(); return true
end
function UI.packs(v,id)
    local p=panel(v,id); if not p then return true end
    local text=p:field("PackJSON","",180,"Paste version 1 animation pack JSON")
    local info=p:label("PackDiagnostics","Import is atomic: validate, inspect, then confirm.",52)
    local candidate,reviewText,base
    local char,action="Mascot","Idle"
    local function reset()
        candidate=nil; reviewText=nil; base=nil
        if p.preview then p.preview:hide() end
    end
    p.scope:connect(text:GetPropertyChangedSignal("Text"),function()
        if #text.Text>Pack.MAX_BYTES then text.Text=""; info.Text="PACK_SIZE: maximum 24 KiB"; reset(); return end
        reset()
    end)
    p:button("PackExport","Export current pack to text",function()
        text.Text=v.state.settings.CustomAnimationPack; info.Text="Validated JSON ready to copy."; return true
    end)
    v:configureClipboard(p:button("PackCopy","Copy JSON using host clipboard",function()
        local cb=v.options.clipboard
        local raw=v.state.settings.CustomAnimationPack
        if type(cb)~="table" or type(cb.write)~="function" then return false,"Clipboard unavailable; select the JSON text manually." end
        local ok,written=pcall(cb.write,raw)
        if not ok or written~=true then return false,"Clipboard write failed." end
        return true
    end),"write")
    p:button("PackReview","Validate and preview import",function()
        local clean,err=Pack.decode(text.Text)
        if not clean then reset(); info.Text=err; return false,err end
        candidate=clean; reviewText=text.Text; base=v.state.settings.CustomAnimationPack
        info.Text="Valid pack: 16 actions. Preview any action before confirming."; p:loadPreview(false); return true
    end)
    local charButton,actionButton
    charButton=p:button("PackCharacter",char,function()
        char=char=="Mascot" and "Pet" or "Mascot"; action="Idle"; charButton.Text=char; actionButton.Text="Action: "..action
        p:loadPreview(false); return true
    end)
    actionButton=p:button("PackAction","Action: "..action,function()
        local a=Registry.order[char]; action=a[(table.find(a,action) or 1)%#a+1]; actionButton.Text="Action: "..action
        p:loadPreview(false); return true
    end)
    p:button("PackConfirm","Confirm replacement of custom pack",function()
        if v.state.readOnly then return false,"Settings are read-only." end
        if not candidate or text.Text~=reviewText or base~=v.state.settings.CustomAnimationPack then return false,"Validate the current import again." end
        local raw=assert(Pack.encode(candidate)); local ok,err=v.app:setSetting("CustomAnimationPack",raw)
        if not ok then return false,err end
        reset(); info.Text="Custom animation pack imported."; return true
    end)
    p:previewControls(function() return candidate and resolve(v,char,action,"Custom",candidate) end)
    return true
end
function UI.register(v,group,control)
    group("MascotPet","Mascot & Pet","Personalization","character artwork animation")
    local variants={Art.FURSUIT,Art.LUCIDE,"Custom"}
    for _,char in ipairs({"Mascot","Pet"}) do
        local g=char.."Settings"; group(g,char.." Settings","MascotPet","animation character")
        control(char.."Enabled",char.." visibility",g,"cycle",{false,true},"enable disable")
        control(char.."Animation",char.." animation",g,"cycle",{true,false},"enable disable animation")
        control(char.."Variant",char.." artwork variant",g,"cycle",variants,"fursuit lucide custom")
    end
    local audio=v.options.boopAudio
    if type(audio)=="table" and audio.authorized==true and audio.verified==true and type(audio.play)=="function" then
        control("MascotSoundEnabled","Boop sound","MascotSettings","cycle",{false,true},"audio sound")
    else
        control("MascotSoundEnabled","Boop sound unavailable · silent animation","MascotSettings","action",nil,"audio sound",function()
            return false,"Boop audio rights/playback not verified in this host. Animation remains silent."
        end)
    end
    group("AnimationPreview","Animation Preview","MascotPet","play pause frame inspection")
    control("OpenAnimationPreview","Open animation preview","AnimationPreview","action",nil,"frame playback",function() return UI.preview(v,"OpenAnimationPreview") end)
    group("CustomAnimationEditor","Custom Animation Editor","MascotPet","custom frames FPS loop")
    for _,char in ipairs({"Mascot","Pet"}) do
        local parent=char.."Editor"; group(parent,char.." Editor","CustomAnimationEditor","custom animation")
        for i,action in ipairs(Registry.order[char]) do
            local g=parent..i; group(g,action,parent,"action frame")
            local id=g.."Edit"
            control(id,"Edit "..action,g,"action",nil,"add remove reorder reuse FPS loop preview",function() return UI.editor(v,id,char,action) end)
        end
    end
    group("AnimationPackManagement","Animation Pack Management","MascotPet","import export JSON")
    control("OpenAnimationPacks","Manage packs","AnimationPackManagement","action",nil,"import export validate JSON",function() return UI.packs(v,"OpenAnimationPacks") end)
    -- New subtrees start collapsed, preserving older saved expansion values.
    for _,id in ipairs({"MascotPet","MascotSettings","PetSettings","AnimationPreview","CustomAnimationEditor","MascotEditor","PetEditor","AnimationPackManagement"}) do
        if v.characterExpansionDefaults and v.characterExpansionDefaults[id]==nil then v.state.settingsExpanded[id]=false end
    end
    for _,char in ipairs({"Mascot","Pet"}) do
        for i in ipairs(Registry.order[char]) do
            local id=char.."Editor"..i
            if v.characterExpansionDefaults and v.characterExpansionDefaults[id]==nil then v.state.settingsExpanded[id]=false end
        end
    end
end
return UI
