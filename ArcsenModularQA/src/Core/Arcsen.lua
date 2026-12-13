-- Milestone 2: native application and transport-independent request lifecycle.
-- No executor, direct network, remote code, filesystem, or credentials.
local MemoryView=if script then require(script.Parent.Parent.Memory.MemoryView) else require("../Memory/MemoryView")
local State = if script then require(script.Parent.State) else require("./State")
local View = if script then require(script.Parent.Parent.UI.View) else require("../UI/View")
local Cleanup = if script then require(script.Parent.Cleanup) else require("./Cleanup")
local Branding = if script then require(script.Parent.Parent.UI.Branding) else require("../UI/Branding")
local Engine=if script then require(script.Parent.Parent.Chat.ChatEngine) else require("../Chat/ChatEngine")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Provider=if script then require(script.Parent.Parent.Providers.Provider) else require("../Providers/Provider")
local Formatting=if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Persistence=if script then require(script.Parent.Persistence) else require("./Persistence")
local History=if script then require(script.Parent.Parent.History.History) else require("../History/History")
local MediaAssets=if script then require(script.Parent.Parent.HostIntegration.MediaAssets) else require("../HostIntegration/MediaAssets")
local Connectivity=if script then require(script.Parent.Parent.Sandbox.Connectivity) else require("../Sandbox/Connectivity")
local Sandbox=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Arcsen = {}
Arcsen.__index = Arcsen
local LOCAL = "Local-only • AI provider unavailable"

-- Internal constructor also lets tests inject an isolated native API double.
function Arcsen._new(env, parent, options)
    options = table.clone(options or {})
    options.openImage = options.openImage or Branding.openImage
    options.closedImage = options.closedImage or Branding.closedImage
    options.logoImage = options.logoImage or Branding.openImage
    local app=setmetatable({state=State.new(options.clock,options.settings),cleanup=Cleanup.new(),
        destroyed=false,opened=false,options=options,env=env},Arcsen)
    local assets=Icons.new(options.approvedImages,options.approvedIcons)
    if options.seedSnapshot~=nil then
        if options.restoreOnMount==true then return nil,"Seed and storage restore are mutually exclusive." end
        local restored,reason=Persistence.restore(options.seedSnapshot,options.clock,assets)
        if not restored then return nil,"Seed snapshot rejected: "..reason end
        app.state=restored
    elseif options.restoreOnMount==true then
        if type(options.storage)~="table" or type(options.storage.load)~="function" then return nil,"Authorized storage load unavailable." end
        local ok,bundle=pcall(options.storage.load)
        if not ok then return nil,"Storage load failed; prior data was not overwritten." end
        if bundle~=nil then
            local restored,reason=Persistence.restore(bundle,options.clock,assets)
            if not restored then return nil,"Stored snapshot rejected: "..reason end
            app.state=restored
        end
    end
    app.state.readOnly=options.readOnly==true
    app.state.rendererAssets=assets
    app.state.projects.assets=assets
    app.sandbox=Sandbox.new(app.state,options)
    app.connectivity=Connectivity.new(app.sandbox,env,options)
    app.mediaAssets=MediaAssets.new(app.sandbox,env,options,assets)
    local scheduler=env.after and {after=env.after,now=env.now} or nil
    app.attachments=Attachments.new(app.state,options.filePicker,scheduler,function(id,code)
        if app.destroyed or not app.view then return end
        if id==app.state.activeId then
            app.view:refreshAttachments()
            app:_status(code and Attachments.message(code) or app:_chatStatus())
        end
    end)
    app.engine=Engine.new(app.state,app.attachments,options.provider,scheduler,function(id,event,status)
        app:_requestChanged(id,event,status)
    end,options)
    app.engine.sandbox=app.sandbox
    local ok,view=pcall(View.new,env,parent,app,options)
    if not ok then app.engine:destroy(); app.attachments:destroy(); app.connectivity:destroy();app.mediaAssets:destroy();app.sandbox:destroy(); app.cleanup:destroy(); return nil,"Unable to initialize the Arcsen native view." end
    app.view=view
    if options.topBar then
        local button=options.topBar
        local oldImage=button:IsA("ImageButton") and button.Image or nil
        app.cleanup:add(function() if oldImage~=nil and button.Parent then button.Image=oldImage end end)
        app.cleanup:connect(button.Activated,function()
            app:_action(function() if app.opened then app:close() else app:open() end end)
        end)
        if oldImage~=nil and Branding.validAsset(options.closedImage) then button.Image=options.closedImage end
    end
    if options.topBar and not options.topBar:FindFirstChild("ArcsenUnreadBadge") then
        local badge=view:label("ArcsenUnreadBadge",options.topBar,"",env.UDim2.fromOffset(42,18),env.UDim2.new(1,-42,0,0),12)
        badge.BackgroundTransparency=0; badge.BackgroundColor3=env.Color3.fromRGB(190,45,65); badge.ZIndex=10; badge.Visible=false
        view:corner(badge,6); app.topBadge=badge
        app.cleanup:add(function() pcall(function() badge:Destroy() end) end)
    end
    if type(options.hereChat)=="table" and type(options.hereChat.subscribe)=="function" then
        app.state.here.available=true
        local ok,release=pcall(options.hereChat.subscribe,function(text)
            if not app.destroyed then app:receiveHereChat(text) end
        end)
        if ok and type(release)=="function" then app.cleanup:add(release)
        else app.state.here.available=false end
    end
    view:refreshHistory()
    return app
end

local function nativeEnvironment()
    local textService=game:GetService("TextService")
    local input=game:GetService("UserInputService")
    local tweens=game:GetService("TweenService")
    local function signal(name)
        local ok,value=pcall(function() return input:GetPropertyChangedSignal(name) end)
        if ok then return value end
        return nil
    end
    return {
        Instance=Instance, Enum=Enum, UDim=UDim, UDim2=UDim2, Vector2=Vector2, Vector3=Vector3, CFrame=CFrame,
        inputChanged=input.InputChanged,inputEnded=input.InputEnded,inputFocusLost=input.WindowFocusReleased,
        pointerPosition=function(node)
            local pos=input:GetMouseLocation()
            local gui=node:FindFirstAncestorOfClass("ScreenGui")
            if gui and not gui.IgnoreGuiInset then
                local inset=game:GetService("GuiService"):GetGuiInset()
                return pos-inset
            end
            return pos
        end,
        Color3=Color3, ColorSequence=ColorSequence, typeof=typeof,
        defer=task.defer,
        now=os.clock,
        startGradientTween=function(gradient)
            local tween=tweens:Create(gradient,TweenInfo.new(1.5,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1,false,0),{Offset=Vector2.new(1,0)})
            tween:Play()
            return function() pcall(function() tween:Cancel(); tween:Destroy() end) end
        end,
        after=function(seconds,callback)
            local fired=false
            local thread=task.delay(seconds,function() fired=true; callback() end)
            return function() if not fired then fired=true; pcall(task.cancel,thread) end end
        end,
        keyboardChanged=signal("OnScreenKeyboardVisible"),
        keyboardPositionChanged=signal("OnScreenKeyboardPosition"),
        keyboardTop=function()
            local ok,top=pcall(function()
                if input.OnScreenKeyboardVisible then return input.OnScreenKeyboardPosition.Y end
                return nil
            end)
            return ok and top or nil
        end,
        scale=function(node)
            local result=1
            while node and node:IsA("GuiObject") do
                local modifier=node:FindFirstChildOfClass("UIScale")
                if modifier then result*=modifier.Scale end
                node=node.Parent
            end
            return math.max(.01,result)
        end,
        measureWidth=function(value,size,font)
            local ok,bounds=pcall(function() return textService:GetTextSize(value,size,font or Enum.Font.SourceSans,Vector2.new(100000,100000)) end)
            return ok and bounds.X or (utf8.len(value) or #value)*size*.6
        end,
        measure=function(value,size,font,width)
            local ok,bounds=pcall(function()
                return textService:GetTextSize(value=="" and " " or value,size,font,Vector2.new(width,1000000))
            end)
            return ok and math.max(size,bounds.Y) or size
        end,
    }
end

-- Only a caller-owned GuiObject in the local PlayerGui is accepted.
-- Does not find, replace, inject into or otherwise alter existing ExperienceSettings UI.
function Arcsen.mountOptions(seedOrOptions,options)
    if options~=nil then
        if type(options)~="table" or seedOrOptions~=nil and type(seedOrOptions)~="table" or options.seedSnapshot~=nil then return nil,"Invalid mount options." end
        local out=table.clone(options);out.seedSnapshot=seedOrOptions
        if out.seedSnapshot and out.restoreOnMount then return nil,"Seed and storage restore are mutually exclusive." end
        return out
    end
    if seedOrOptions~=nil and type(seedOrOptions)~="table" then return nil,"Invalid mount options." end
    return table.clone(seedOrOptions or {})
end
function Arcsen.mount(parent, seedOrOptions, options)
    local why;options,why=Arcsen.mountOptions(seedOrOptions,options)
    if not options then return nil,why end
    if type(options)~="table" then return nil,"Invalid mount options." end
    local player=game:GetService("Players").LocalPlayer
    local playerGui=player and player:FindFirstChildOfClass("PlayerGui")
    if not playerGui or typeof(parent)~="Instance" or not parent:IsA("GuiObject")
        or not parent:IsDescendantOf(playerGui) then return nil,"An authorized local PlayerGui GuiObject is required." end
    if options.adoptRoot==true then
        local screen=parent:FindFirstAncestorOfClass("ScreenGui")
        local menu=parent.Parent
        if not screen or screen.Name~="ExperienceSettings" or screen:GetAttribute("PrivateQAApproved")~=true
            or screen:GetAttribute("NativeArcsenHost")~=true or screen:GetAttribute("ProviderMode")=="Live"
            or not menu or menu.Name~="Menu" or menu.Parent~=screen
            or not parent:IsA("Frame") or parent.Name~="ChatGPT" or #parent:GetChildren()~=0
            or menu:FindFirstChild("Arcsen") then return nil,"Authorized empty native ChatGPT slot required." end
    end
    if parent:FindFirstChild("Arcsen") then return nil,"An Arcsen root already exists; it was not changed." end
    if options.topBar and (typeof(options.topBar)~="Instance" or not options.topBar:IsA("GuiButton")
        or not options.topBar:IsDescendantOf(playerGui)) then return nil,"Invalid host TopBar button." end
    return Arcsen._new(nativeEnvironment(),parent,options)
end

function Arcsen:_status(message)
    if self.view then self.view:status(message) end
end
function Arcsen:_chatStatus()
    if self.view and self.view.hereOpen then return self.state.here.available and "HereChat · local host feed (read-only)" or "HereChat unavailable · no authorized host feed" end
    if self.state.readOnly then return "Read-only" end
    local chat=self.state:active()
    local status=self.engine:status(chat and chat.id)
    local pending=chat and #self.attachments:list(chat.id) or 0
    local capability=self.engine:capabilities()
    local prefix=status.fixture and "Test fixture · " or (capability and capability.gateway and ("LIVE · "..(status.model or capability.model).." · ") or "")
    local memory=self.engine.memory:status(chat and chat.id)
    if memory then return prefix..memory end
    local memorySuffix=status.memory and (" · "..status.memory) or ""
    if status.state=="generating" then return prefix.."Generating…"..memorySuffix end
    if status.state=="completed" then
        local u=status.usage
        local metric=u and ((u.totalTokens and (" · "..u.totalTokens.." tokens") or "")..(u.latencyMs and (" · "..u.latencyMs.." ms") or "")) or ""
        return prefix.."Response received"..metric..memorySuffix
    end
    if status.code then return prefix..Provider.message(status.code)..memorySuffix end
    if not capability then
        return pending>0 and ("Attachments pending: "..pending.." · AI provider unavailable") or LOCAL
    end
    return (capability.kind=="fixture" and "Test fixture · " or capability.gateway and "LIVE · " or "Provider · ")..capability.model
        ..(pending>0 and (" · "..pending.." attachment(s)") or "")
end
function Arcsen:_requestChanged(id,event,_status)
    if self.destroyed or not self.view then return end
    local v=self.view
    if v.characters then v.characters:note(id,event,_status) end
    if event~="memory" then v:refreshHistory() end
    if self.opened and id==self.state.activeId and not v.hereOpen then
        if event=="submitted" then
            v.messagePage=0; v:syncDraft(); v:refreshAttachments()
            v:renderMessages()
        elseif event=="terminal" and v.messagePage==0 then
            v:renderMessages()
        end
        v:updateRequestControls(); self:_status(self:_chatStatus())
        if v.characters then v.characters:sync() end
    end
end
function Arcsen:_action(callback)
    if self.destroyed then return false,"Arcsen is closed permanently." end
    local ok,result,detail=pcall(callback)
    if not ok then self:_status("An action failed safely. Your stored chats were not cleared."); return false,"Action failed." end
    if result==false then self:_status(detail); return false,detail end
    return true,result
end
function Arcsen:_check()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    return true
end
function Arcsen:open()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    if self.opened then return true end
    self.opened=true
    local ok=pcall(function() self.view:open() end)
    if not ok then self.opened=false; pcall(function() self.view:close() end); return false,"Unable to open native UI." end
    local b=self.options.topBar
    if b and b:IsA("ImageButton") and Branding.validAsset(self.options.openImage) then b.Image=self.options.openImage end
    self:_status(self:_chatStatus())
    return true
end
function Arcsen:close()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    if not self.opened then return true end
    self.attachments:cancel()
    self.engine.memory:setAuto(false);self.engine.memory:invalidate()
    self.sandbox:reset(); self.sandbox.danger=false; self.sandbox.dangerStep=0
    self.view:close(); self.opened=false
    local b=self.options.topBar
    if b and b:IsA("ImageButton") and Branding.validAsset(self.options.closedImage) then b.Image=self.options.closedImage end
    return true
end
function Arcsen:newChat()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    MemoryView.close(self.view)
    self.attachments:cancel()
    self.view:rememberViewport()
    local ok,id=self.state:newChat()
    if not ok then self:_status(id); return false,id end
    self.view.hereOpen=false; self.view.historyOpen=false; self.view.settingsOpen=false; self.view.inputOpen=false; self.view.messagePage=0
    self.view:refresh(); self:_status(self:_chatStatus())
    return true,id
end
function Arcsen:selectChat(id)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    MemoryView.close(self.view)
    self.attachments:cancel()
    self.view:rememberViewport()
    local ok,err=self.state:select(id)
    if not ok then self:_status(err); return false,err end
    self.view.hereOpen=false; self.view.historyOpen=false; self.view.settingsOpen=false; self.view.inputOpen=false; self.view.messagePage=0
    self.view.box:ReleaseFocus()
    self.view:restoreViewport(id)
    self.view:refresh(); self:_status(self:_chatStatus())
    return true
end
function Arcsen:updateDraft(text,replaceStart,replaceEnd)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    if self.view.hereOpen then return false,"HereChat is read-only." end
    if type(text)~="string" or #text>State.MAX_TEXT_BYTES or utf8.len(text)==nil then
        self.view:syncDraft(); self:_status("Draft exceeds safe text budget or contains invalid UTF-8."); return false,"Invalid draft."
    end
    local new=false
    if not self.state.activeId then
        if text=="" then return true end
        local ok,err=self.state:newChat()
        if not ok then self.view:syncDraft(); self:_status(err); return false,err end
        new=true
    end
    local ok,err=self.state:setDraft(self.state.activeId,text,replaceStart,replaceEnd)
    if not ok then self.view:syncDraft(); self:_status(err); return false,err end
    if self.view.box.Text~=text then self.view:syncDraft() end
    if new then self.view:refreshHistory(); self.view:renderMessages(); self.view:refreshAttachments(); self.view:updateRequestControls() end
    self.view:updatePreview(); self.view:updateRequestControls()
    if self.view.characters then self.view.characters:sync() end
    self:_status(self:_chatStatus())
    return true
end
function Arcsen:clearDraft()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    if not self.state.activeId then return true end
    local ok,err=self.state:setDraft(self.state.activeId,"")
    if not ok then self:_status(err); return false,err end
    self.view:syncDraft(); self:_status(self:_chatStatus()); return true
end
-- Explicit local-only compatibility API retained for M1 hosts. UI Send uses submit().
function Arcsen:commitDraft()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    if self.view.hereOpen then return false,"HereChat is read-only." end
    if self.engine:status(self.state.activeId).state=="generating" then return false,"This chat is generating." end
    local ok,msg=self.state:commitDraft()
    if not ok then self:_status(msg); return false,msg end
    self.view.messagePage=0
    self.view:refresh(); self:_status("Saved locally • No AI request sent")
    return true,msg
end
function Arcsen:_engineError(code)
    local message=code=="CREDENTIAL_BLOCKED" and Attachments.message(code) or Provider.message(code)
    self:_status(message); return false,message
end
function Arcsen:submit()
    if self.destroyed or self.state.readOnly or self.view.hereOpen then return self:_engineError("POLICY") end
    local id=self.state.activeId
    if self.engine:status(id).state=="generating" then return self:_engineError("ACTIVE") end
    if self.attachments.job and self.attachments.job.chatId==id then return self:_engineError("ATTACHMENT_SELECTION_PENDING") end
    if not self.engine.provider then
        local chat=self.state:active()
        if #self.attachments:list(id)>0 then return self:_engineError("UNSUPPORTED_ATTACHMENTS") end
        if chat and chat.reasoning~="Off" then return self:_engineError("UNSUPPORTED_REASONING") end
        -- Preserve the original explicitly local M1 behavior when no provider was configured.
        -- A malformed or denied configured provider must never fall through to local commit.
        if self.options.provider~=nil then return self:_engineError("UNAVAILABLE") end
        return self:commitDraft()
    end
    local ok,result=self.engine:submit(id)
    if not ok then
        if result=="MEMORY_REVIEW" then
            self.view.inputOpen=true
            -- Free the keyboard-obscured viewport without modifying the draft.
            self.view.box:ReleaseFocus()
            self.view:applyLayout();self.view:updateRequestControls()
        end
        return self:_engineError(result)
    end
    return true,result
end
function Arcsen:cancelRequest(id)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,code=self.engine:cancel(id or self.state.activeId)
    if not ok then return self:_engineError(code) end
    return true
end
function Arcsen:retry(id)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,code=self.engine:retry(id or self.state.activeId)
    if not ok then return self:_engineError(code) end
    return true
end
function Arcsen:discardRetry(id)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,code=self.engine:discardRetry(id or self.state.activeId)
    if not ok then return self:_engineError(code) end
    return true
end
function Arcsen:getRequestStatus(id) return self.engine:status(id or self.state.activeId) end
function Arcsen:getCapabilities() return self.engine:capabilities() end
function Arcsen:setModel(model)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,code=self.engine:setModel(model)
    if not ok then return self:_engineError(code) end
    self.view:updateRequestControls(); self:_status(self:_chatStatus()); return true
end
function Arcsen:setReasoning(level)
    if self.destroyed or self.state.readOnly then return self:_engineError("POLICY") end
    if not self.state.activeId then
        local wasOpen=self.view.inputOpen
        local ok,reason=self:newChat(); if not ok then return false,reason end
        self.view.inputOpen=wasOpen; self.view:applyLayout()
    end
    local ok,reason=self.state:setReasoning(self.state.activeId,level)
    if not ok then self:_status(reason); return false,reason end
    self.view:updateRequestControls()
    local capability=self.engine:capabilities()
    self:_status(level~="Off" and (not capability or not table.find(capability.reasoning,level))
        and Provider.message("UNSUPPORTED_REASONING") or self:_chatStatus())
    return true
end
function Arcsen:setSearchMode(mode)
    if self.destroyed or self.state.readOnly or not table.find({"Off","Auto","Search"},mode) then return false,"Invalid search mode." end
    if not self.state.activeId then
        local wasOpen=self.view.inputOpen;local ok,why=self:newChat();if not ok then return false,why end
        self.view.inputOpen=wasOpen;self.view:applyLayout()
    end
    local c=self.state:active();c.searchMode=mode;c.revision+=1
    if mode=="Off" then self.sandbox:revokeOperation(c.id,"provider-search")end
    self.view:updateRequestControls();return true
end
function Arcsen:formatDraft(style,a,b)
    if self.destroyed or self.state.readOnly then return self:_engineError("POLICY") end
    if a==nil then a,b=self.view:getSelection() end
    local chat=self.state:active()
    if not chat then return false,"Select text to format." end
    local ok,reason=self.state:formatDraft(chat.id,style,a,b)
    if not ok then self:_status(reason); return false,reason end
    self.view:updatePreview(); self.view:restoreSelection(a,b)
    self:_status("Formatting updated"); return true
end
function Arcsen:copyDraft()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local cb=self.options.clipboard
    if type(cb)~="table" or type(cb.write)~="function" then return false,"Clipboard unavailable in this host." end
    local chat=self.state:active(); if not chat then return false,"No draft to copy." end
    local a,b=self.view:getSelection()
    local old=chat.draft
    local text=a and a~=b and old:sub(math.min(a,b),math.max(a,b)-1) or old
    local ok,written=pcall(cb.write,text)
    if not ok or written~=true then return false,"Clipboard write failed." end
    if not self.destroyed and self.state.activeId==chat.id and self.state:active().draft==old then self.view:restoreSelection(a,b) end
    self:_status("Copied"); return true
end
function Arcsen:insertIcon(name)
    if self.destroyed or self.state.readOnly then return false,"Chat is read-only." end
    if not Icons.resolve(name,self.state.rendererAssets) then return false,"Unknown icon." end
    local chat=self.state:active(); local old=chat and chat.draft or ""
    local a,b=self.view:getSelection(); a,b=Formatting.range(old,a,b)
    if not a then a,b=#old+1,#old+1 end
    local token="[[icon:"..name.."]]"
    local restore=self.view.box:IsFocused() or (self.view.selection and self.view.selection.focused)
    local ok,reason=self:updateDraft(old:sub(1,a-1)..token..old:sub(b),a,b)
    if ok then self.view:restoreSelection(a+#token,a+#token,restore) end
    return ok,reason
end
function Arcsen:copyMessage(chatId,messageId)
    if self.destroyed then return false,"Arcsen closed." end
    local m=self.state:findMessage(chatId,messageId)
    local cb=self.options.clipboard
    if not m then return false,"Message not found." end
    if type(cb)~="table" or type(cb.write)~="function" then return false,"Clipboard adapter unavailable." end
    local ok,written=pcall(cb.write,m.text)
    if not ok or written~=true then return false,"Clipboard write failed." end
    return true
end
function Arcsen:pasteDraft()
    if self.destroyed or self.state.readOnly then return self:_engineError("POLICY") end
    local cb=self.options.clipboard
    if type(cb)~="table" or type(cb.read)~="function" then return false,"Clipboard unavailable in this host." end
    local chat=self.state:active(); local id=chat and chat.id; local old=chat and chat.draft or ""
    local a,b=self.view:getSelection()
    local restoreFocus=self.view.box:IsFocused() or (self.view.selection and self.view.selection.focused)
    a,b=Formatting.range(old,a,b); if not a then a,b=#old+1,#old+1 end
    local ok,text=pcall(cb.read)
    if not ok or type(text)~="string" or #text>State.MAX_TEXT_BYTES or utf8.len(text)==nil then return false,"Clipboard text is unavailable or invalid." end
    if self.destroyed or self.state.activeId~=id or (chat and chat.draft~=old) then return false,"Draft changed during paste." end
    local result=old:sub(1,a-1)..text..old:sub(b)
    local success,reason=self:updateDraft(result,a,b)
    if success then self.view:restoreSelection(a+#text,a+#text,restoreFocus) end
    return success,reason
end
function Arcsen:selectAttachment()
    if self.destroyed or self.state.readOnly then return self:_engineError("POLICY") end
    if type(self.options.filePicker)~="table" or type(self.options.filePicker.start)~="function" then
        return false,Attachments.message("UNAVAILABLE")
    end
    if not self.state.activeId then
        local wasOpen=self.view.inputOpen
        local ok,reason=self:newChat(); if not ok then return false,reason end
        self.view.inputOpen=wasOpen; self.view:applyLayout()
    end
    local ok,code=self.attachments:start(self.state.activeId)
    if not ok then return false,Attachments.message(code) end
    return true
end
function Arcsen:cancelAttachmentSelection()
    if self.destroyed then return false,"Arcsen has been destroyed." end
    self.attachments:cancel(); return true
end
function Arcsen:addSelectedAttachment(file)
    if self.destroyed or self.state.readOnly then return self:_engineError("POLICY") end
    -- Caller must pass only data explicitly selected by the user in an authorized UI.
    local valid,screen=Attachments.validate(file); if not valid then return false,Attachments.message(screen) end
    if not self.state.activeId then
        local wasOpen=self.view.inputOpen
        local ok,reason=self:newChat(); if not ok then return false,reason end
        self.view.inputOpen=wasOpen; self.view:applyLayout()
    end
    local ok,result=self.attachments:add(self.state.activeId,file)
    if not ok then return false,Attachments.message(result) end
    self.view:refreshAttachments(); self:_status(self:_chatStatus()); return true,result
end
function Arcsen:removeAttachment(id)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,code=self.attachments:remove(self.state.activeId,id)
    if not ok then return false,Attachments.message(code) end
    self.view:refreshAttachments(); self:_status(self:_chatStatus()); return true
end
function Arcsen:getPendingAttachments(id)
    return self.attachments:list(id or self.state.activeId)
end
-- The trusted host can supply a real local message. Never creates synthetic replies automatically.
function Arcsen:appendLocalMessage(chatId, role, text)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,result=self.state:append(chatId,role,text,false)
    if not ok then self:_status(result); return false,result end
    if self.view.characters and role=="assistant" then self.view.characters:note(chatId,"assistant") end
    if self.state.activeId==chatId and self.view.messagePage==0 and not self.view.hereOpen then self.view:renderMessages() end
    self.view:refreshHistory()
    if self.view.characters and self.state.activeId==chatId then self.view.characters:sync() end
    return true,result
end
function Arcsen:setSetting(key,value)
    if self.destroyed then return false,"Arcsen has been destroyed." end
    local ok,err=self.state:setSetting(key,value)
    if not ok then self.view:refreshSettings(); self:_status(err); return false,err end
    self.sandbox:revalidate()
    if key=="AllowAI" and value==false then self.engine.memory:invalidate(); for id,r in pairs(table.clone(self.engine.records)) do if r.state=="generating" then self.engine:cancel(id) end end end
    self.view:applyTheme(); self.view:refreshSettings(); self.view:updatePreview()
    self.view:applyMessageSettings(key); self.view:applyLayout()
    if key=="ReferenceChatHistory" or key=="GlobalMemory" then MemoryView.refreshReferences(self.view) end
    self:_status(self:_chatStatus())
    return true
end
function Arcsen:getNotifications()
    local byChat={}
    for _,id in ipairs(self.state.order) do byChat[id]=self.state.chats[id].unread end
    local total=History.total(self.state)
    return {byChat=byChat,here=self.state.here.unread,total=total,topBarText=History.countText(total,9999)}
end
function Arcsen:acknowledgeChat(id)
    if self.destroyed then return false,"Arcsen closed." end
    local ok=self.state:acknowledge(id); self.view:refreshHistory(); return ok
end
function Arcsen:selectHereChat()
    if self.destroyed then return false,"Arcsen closed." end
    MemoryView.close(self.view)
    self.attachments:cancel(); self.view:rememberViewport()
    self.view.hereOpen=true; self.view.historyOpen=false; self.view.settingsOpen=false; self.view.inputOpen=false
    self.view.box:ReleaseFocus(); self.view.herePage=0; self.view:refresh()
    self:_status(self.state.here.available and "HereChat · supported local host feed (read-only)" or "HereChat unavailable · no authorized host feed")
    return true
end
function Arcsen:receiveHereChat(text)
    if self.destroyed then return false,"Arcsen closed." end
    local ok,reason=self.state:appendHere(text)
    if not ok then return false,reason end
    if self.view.hereOpen and (self.view.herePage or 0)==0 then self.view:renderMessages() end
    self.view:refreshHistory(); return true
end
function Arcsen:renameChat(id,title)
    if self.destroyed then return false,"Arcsen closed." end
    local ok,reason=self.state:rename(id,title)
    if ok then
        if self.state.activeId==id and not self.view.hereOpen then self.view.title.Text=self.state.chats[id].title end
        self.view:refreshHistory();MemoryView.refreshReferences(self.view)
    end
    return ok,reason
end
function Arcsen:pinChat(id,value)
    if self.destroyed then return false,"Arcsen closed." end
    local ok,reason=self.state:pin(id,value); if ok then self.view:refreshHistory() end; return ok,reason
end
local function attachmentSignature(attachments,id)
    local out={}
    for _,f in ipairs(attachments:list(id)) do table.insert(out,f.id) end
    return table.concat(out,",")..(attachments.job and attachments.job.chatId==id and ":selecting" or "")
end
function Arcsen:previewRemoval(id,kind)
    if self.destroyed then return nil,"Arcsen closed." end
    local status=self.engine:status(id)
    if kind=="retention" and (status.state=="generating" or status.retryable) then
        return nil,"Stop generation and discard any retry snapshot before retention cleanup."
    end
    local plan,reason=self.state:previewRemoval(id,kind,self.state.settings.RetentionMessages)
    if not plan then return nil,reason end
    plan.requestState=status.state; plan.retryable=status.retryable
    plan.pendingAttachments=#self.attachments:list(id)
    self.removalMeta={token=plan.token,requestId=status.requestId,state=status.state,retryable=status.retryable,
        attachmentSignature=attachmentSignature(self.attachments,id)}
    return plan
end
function Arcsen:cancelRemoval()
    self.state:cancelRemoval(); self.removalMeta=nil
    return true
end
function Arcsen:confirmRemoval(token)
    if self.destroyed then return false,"Arcsen closed." end
    local p,reason=self.state:validateRemoval(token); if not p then return false,reason end
    local current=self.engine:status(p.id); local meta=self.removalMeta
    if not meta or meta.token~=token or meta.requestId~=current.requestId or meta.state~=current.state or meta.retryable~=current.retryable
        or meta.attachmentSignature~=attachmentSignature(self.attachments,p.id)
        or (p.kind=="retention" and (current.retryable or current.state=="generating" or p.retain~=self.state.settings.RetentionMessages)) then
        self:cancelRemoval(); return false,"Chat changed. Review a fresh preview."
    end
    local wasActive=self.state.activeId==p.id
    -- Confirm authoritative state before adapter callbacks; requests are invalidated before cancellation.
    local ok,result=self.state:confirmRemoval(token); self.removalMeta=nil
    if not ok then return false,result end
    if p.kind=="delete" then
        self.engine:removeChat(p.id); self.attachments:removeChat(p.id); self.sandbox:dropChat(p.id);self.connectivity:clearChat(p.id);self.mediaAssets:clearChat(p.id)
        if self.view.characters then self.view.characters:remove(p.id) end
        self.view.viewports[p.id]=nil; self.view.displayExpanded[p.id]=nil
    else
        local expanded=self.view.displayExpanded[p.id]
        if expanded then for _,entry in ipairs(p.entries) do expanded[entry.id]=nil end end
    end
    if wasActive and not self.view.hereOpen then
        self.view.messagePage=0; self.view:syncDraft(); self.view:renderMessages(); self.view:refreshAttachments(); self.view:updateRequestControls()
    end
    self.view:refreshHistory(); self.view:applyLayout();if not wasActive then MemoryView.refreshReferences(self.view) end
    return true
end
-- Trusted host calls on account/authority changes; no implicit remount or storage migration.
function Arcsen:revokeMemoryAuthorization()
    if self.destroyed then return false,"Arcsen closed." end
    self.engine.memory.auto=false;self.engine.memory:invalidate();MemoryView.close(self.view)
    MemoryView.refreshReferences(self.view);self.view:updateRequestControls();return true
end
function Arcsen:setMemoryPrivacy(id,source,destination)
    if self.destroyed or not self.engine.memory:owned() then return false,"Memory unavailable." end
    local ok,why=self.state:setMemoryPrivacy(id,source,destination)
    if ok then MemoryView.refreshReferences(self.view) end;return ok,why
end
function Arcsen:saveMemorySummary(entries)
    if self.destroyed or not self.engine.memory:owned() then return false,"Memory unavailable." end
    local ok,why=self.state:saveMemorySummary(entries);if ok then MemoryView.refreshReferences(self.view) end;return ok,why
end
function Arcsen:previewMessageRemoval(id,mid)
    if self.destroyed or self.engine:status(id).state=="generating" or self.engine:status(id).retryable then return nil end
    return self.state:previewMessageRemoval(id,mid)
end
function Arcsen:confirmMessageRemoval(token)
    if self.destroyed then return false,"Arcsen closed." end
    local p=self.state.pendingMessageRemoval
    if not p or self.engine:status(p.id).state=="generating" or self.engine:status(p.id).retryable then return false,"Request active or retryable." end
    local ok,why=self.state:confirmMessageRemoval(token)
    if ok then self.view:refreshHistory(); self.view:renderMessages() end
    return ok,why
end
function Arcsen:exportState()
    if self.destroyed then return nil,"Arcsen closed." end
    return Persistence.serialize(self.state)
end
function Arcsen:saveState()
    if self.destroyed or self.state.readOnly then return false,"State is read-only." end
    if type(self.options.storage)~="table" or type(self.options.storage.save)~="function" then return false,"Authorized storage unavailable." end
    local data,err=self:exportState(); if not data then return false,err end
    local ok,saved=pcall(self.options.storage.save,data)
    if not ok or saved~=true then return false,"Storage adapter did not confirm save." end
    self:_status("Storage adapter confirmed save."); return true
end
function Arcsen:getSettings()
    return table.clone(self.state.settings)
end
function Arcsen:destroy(rootAlreadyDestroying)
    if self.destroyed then return end
    self.destroyed=true; self.opened=false
    self.mediaAssets:destroy();self.connectivity:destroy(); self.sandbox:destroy(); self.engine:destroy(); self.attachments:destroy()
    self.cleanup:destroy()
    if self.view then self.view:destroy(rootAlreadyDestroying) end
    -- Clear only this isolated, in-memory session; no legacy data is read/removed.
    table.clear(self.state.projects.items);table.clear(self.state.projects.order);self.state.projects.bytes=0
    table.clear(self.state.playlists.lists);table.clear(self.state.playlists.order)
    table.clear(self.state.memorySummary);self.state.memoryClearEpoch=nil;self.state.pendingMessageRemoval=nil
    table.clear(self.state.chats); table.clear(self.state.order); table.clear(self.state.here.messages); self.state.here.unread=0; self.state:cancelRemoval()
    self.state.activeId=nil; self.state.bytes=0; self.state.messageCount=0; self.state.markCount=0; self.state.visualBytes=0; self.state.visualNodes=0
end
return Arcsen
