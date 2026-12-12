-- Live character ownership: Welcome + latest assistant row, no message redraw on frames.
local Art=if script then require(script.Parent.CharacterArt) else require("./CharacterArt")
local Pack=if script then require(script.Parent.AnimationPack) else require("./AnimationPack")
local Audio=if script then require(script.Parent.BoopAudio) else require("./BoopAudio")
local C={}; C.__index=C
local HOLD=.35
local ALT_AFTER=12
local ALT_CHECK=3
local ALT_COOLDOWN=6
local ALT_PROBABILITY=.10
local EXPRESSION=2
function C.new(v)
    local self=setmetatable({v=v,events={},epoch=0,lastActivity=0,serial=0,idle={}},C)
    self.audio=Audio.new(v.options.boopAudio,function() return self:now() end)
    return self
end
function C:now() return self.v.env.now and self.v.env.now() or os.clock() end
function C:cancelStaticClick()
    if self.staticClickJob then self.staticClickJob(); self.staticClickJob=nil end
end
function C:cancelPress()
    self:cancelStaticClick()
    if self.holdJob then self.holdJob(); self.holdJob=nil end
    if self.pressConnection then self.pressConnection:Disconnect(); self.pressConnection=nil end
    self.press=nil; self.interaction=nil; self.serial+=1
end
function C:cancelState()
    self.epoch+=1; if self.stateJob then self.stateJob(); self.stateJob=nil end
end
function C:note(id,event,status)
    if not id or not self.v.state.chats[id] then return end
    local action
    if event=="assistant" or (event=="terminal" and status and status.state=="completed") then action="Happy"
    elseif event=="terminal" and status and (status.state=="error" or status.state=="failed" or status.state=="timeout" or status.state=="timed_out") then action="Sad" end
    self.events[id]={at=self:now(),action=action}
end
function C:remove(id) self.events[id]=nil end
function C:base(id)
    local v=self.v; local now=self:now()
    local status=v.app.engine:status(id)
    if status.state=="generating" then return "Working" end
    local e=self.events[id]
    if e and e.action and now-e.at<EXPRESSION then return e.action,e.at+EXPRESSION end
    -- Actual draft preview (no claimed reasoning telemetry).
    local chat=v.state:active()
    if v.inputOpen and v.inputPanel.Visible and chat and chat.draft~="" then return "Preview" end
    local last=math.max(self.lastActivity,e and e.at or 0)
    return "Idle",last+ALT_AFTER
end
-- One state scheduler for both visible characters. Absolute deadlines prevent
-- refresh/resize/frame callbacks from re-rolling the random source.
function C:interruptIdle(char)
    local r=self.idle[char]
    if not r then return end
    if r.active then r.cooldown=math.max(r.cooldown or 0,self:now()+ALT_COOLDOWN) end
    r.active=false;r.staticUntil=nil;r.nextCheck=nil
end
function C:idleFinished(char)
    local r=self.idle[char]
    if not r or not r.active then return end
    self:interruptIdle(char);self:sync()
end
function C:idleAction(char,eligibleAt)
    local now=self:now()
    local r=self.idle[char]
    if not r then r={};self.idle[char]=r end
    if now<eligibleAt then
        self:interruptIdle(char)
        return "Idle",math.max(eligibleAt,r.cooldown or 0)
    end
    if r.active then
        if not r.staticUntil or now<r.staticUntil then return "Alt Idle",r.staticUntil end
        self:interruptIdle(char)
    end
    local due=math.max(eligibleAt,r.cooldown or 0,r.nextCheck or 0)
    if now<due then return "Idle",due end
    if not self.v.env.after then return "Idle" end
    local rng=self.v.env.random or math.random
    local ok,roll=pcall(rng)
    r.nextCheck=now+ALT_CHECK
    if ok and type(roll)=="number" and roll>=0 and roll<ALT_PROBABILITY then
        r.active=true;r.cooldown=now+ALT_COOLDOWN;r.nextCheck=nil
        return "Alt Idle"
    end
    return "Idle",r.nextCheck
end
function C:_mountMascot()
    local v=self.v
    local s=Art.mount(v,v.welcome,"Mascot",110,true,function()
        if self.interaction=="When Click" then self:cancelStaticClick(); self.interaction=nil; self.serial+=1; self:sync()
        else self:idleFinished("Mascot") end
    end)
    self.mascot=s
    local E=v.env.Enum
    local function pointer(input)
        return input and (input.UserInputType==E.UserInputType.Touch or input.UserInputType==E.UserInputType.MouseButton1)
    end
    s.scope:connect(s.image.InputBegan,function(input)
        if pointer(input) then self:begin(input) end
    end)
    local function ended(input)
        if not self.press or self.press.input~=input then return end
        local pos=input.UserInputType==E.UserInputType.MouseButton1 and v.env.pointerPosition and v.env.pointerPosition(s.frame) or input.Position
        local a,b=s.frame.AbsolutePosition,s.frame.AbsoluteSize
        local inside=pos and pos.X>=a.X and pos.X<=a.X+b.X and pos.Y>=a.Y and pos.Y<=a.Y+b.Y
        self:release(input,inside and input.UserInputState~=E.UserInputState.Cancel)
    end
    s.scope:connect(s.image.InputEnded,ended)
    if v.env.inputEnded then s.scope:connect(v.env.inputEnded,ended) end
    if v.env.inputFocusLost then s.scope:connect(v.env.inputFocusLost,function() self:cancelPress(); self:sync() end) end
    s.scope:connect(s.image.Activated,function(input)
        if input and not pointer(input) then self:click() end
    end)
end
function C:begin(input)
    if self.dead or not self.mascot or not self.mascot.visible or self.press then return false end
    self:cancelStaticClick(); self.interaction=nil; self.serial+=1
    self.lastActivity=self:now()
    self.press={input=input,held=false}
    local press=self.press
    if input.GetPropertyChangedSignal then
        self.pressConnection=input:GetPropertyChangedSignal("UserInputState"):Connect(function()
            if input.UserInputState==self.v.env.Enum.UserInputState.Cancel then self:release(input,false) end
        end)
    end
    if self.v.state.settings.MascotAnimation and self.v.env.after then
        self.holdJob=self.v.env.after(HOLD,function()
            self.holdJob=nil
            if self.press==press and self.mascot.visible then
                press.held=true; self.interaction="When Hold"; self.serial+=1; self:sync()
            end
        end)
    end
    self:sync(); return true
end
function C:release(input,inside)
    local press=self.press
    if not press or press.input~=input then return false end
    self:cancelPress()
    if inside and not press.held then return self:click() end
    self:sync(); return true
end
function C:click()
    if self.dead or not self.mascot or not self.mascot.visible then return false end
    local s=self.v.state.settings
    self:cancelPress()
    self.audio:play(s.MascotSoundEnabled==true)
    self.lastActivity=self:now()
    if s.MascotAnimation then self:cancelStaticClick(); self.interaction="When Click"; self.serial+=1 end
    self:sync(); return true
end
function C:detachPet()
    if self.petMeta then
        self.petMeta.label.Parent=self.petMeta.row
        self.petMeta.label.Size=self.v.env.UDim2.new(.9,0,0,19)
        self.petMeta.label.Position=self.v.env.UDim2.fromOffset(0,0)
        self.petMeta=nil
    end
    self:interruptIdle("Pet")
    if self.pet and self.pet.visible then self.pet:hide() end
    if self.petHeader then self.petHeader.Parent=self.v.root; self.petHeader.Visible=false end
    self.petOnScreen=false
end
function C:petInView(attached)
    if not self.pet or not (attached or self.pet.visible) then return false end
    local f=self.pet.frame; local a,b=f.AbsolutePosition,f.AbsoluteSize
    local x,y=self.v.current.AbsolutePosition,self.v.current.AbsoluteSize
    return a.Y+b.Y>x.Y and a.Y<x.Y+y.Y and a.X+b.X>x.X and a.X<x.X+y.X
end
function C:checkPet()
    if not self.pet or not self.pet.visible then return end
    self.petOnScreen=self:petInView()
    if self.petOnScreen and self.v.state.settings.PetAnimation then self.pet.player:resume()
    else self.pet.player:pause() end
end
function C:petViewportChanged()
    if self.syncing or not self.pet or not self.pet.visible then return end
    local onScreen=self:petInView()
    if self.petOnScreen~=onScreen then self:sync() end
end
function C:hide()
    self:cancelPress(); self:cancelState(); self.audio:stop();self:interruptIdle("Mascot")
    if self.mascot then self.mascot:hide() end
    self:detachPet()
end
function C:sync()
    local v=self.v; if self.dead or v.destroyed or not v.colors or self.syncing then return end
    self.syncing=true
    local s=v.state.settings; local id=v.state.activeId
    if not s.MascotSoundEnabled then self.audio:stop() end
    local visible=v.opened and not v.settingsOpen and not (v.narrow and v.historyOpen) and not v.hereOpen
    if self.id~=id or not visible then
        self:cancelPress(); self.audio:stop(); self.id=id; self.lastActivity=self:now()
        self:interruptIdle("Mascot");self:interruptIdle("Pet")
    end
    self:cancelState()
    local U=v.env.UDim2
    local scale=v.env.scale(v.welcome)
    local w,h=v.welcome.AbsoluteSize.X/scale,v.welcome.AbsoluteSize.Y/scale
    local greet=math.max(55,v.env.measure(v.greeting.Text,25,v.env.Enum.Font.SourceSansSemibold,math.max(1,w-24))+6)
    local sub=math.max(48,v.env.measure(v.subtitle.Text,18,v.env.Enum.Font.SourceSans,math.max(1,w-24))+6)
    local showM=visible and s.MascotEnabled and v.welcome.Visible and w>=134 and h>=110+greet+sub+16
    local total=(showM and 118 or 0)+greet+sub
    local top=math.max(0,(h-total)/2)
    v.greeting.Size=U.new(1,-24,0,greet); v.greeting.Position=U.new(0,12,0,top+(showM and 118 or 0))
    v.subtitle.Size=U.new(1,-24,0,sub); v.subtitle.Position=U.new(0,12,0,top+(showM and 118 or 0)+greet)
    if self.packText~=s.CustomAnimationPack then self.packText=s.CustomAnimationPack; self.pack=assert(Pack.decode(self.packText)) end
    local base,baseDeadline=self:base(id)
    local deadline
    local function scheduleAt(time)
        if time and (not deadline or time<deadline) then deadline=time end
    end
    local function actionFor(char,wanted,enabled,playing)
        if not enabled or not playing then self:interruptIdle(char);return wanted end
        if wanted~="Idle" then
            self:interruptIdle(char)
            if wanted==base then scheduleAt(baseDeadline) end
            return wanted
        end
        local action,due=self:idleAction(char,baseDeadline or self:now()+ALT_AFTER)
        scheduleAt(due);return action
    end
    local function show(surface,char,action,enabled,playing)
        local variant=s[char.."Variant"]
        local actual=enabled and action or "Idle"
        local spec=Art.resolve(char,actual,variant,self.pack,v.options.characterAssetAvailable,v.state.rendererAssets)
        -- Live interactions always enforce one-shot click or hold loop; no double-click.
        if action=="When Click" and enabled then spec.loop=false end
        if action=="When Hold" and enabled then spec.loop=true end
        if action=="Alt Idle" and enabled then
            -- Registry and custom artwork are unchanged. Only live idle is
            -- one-shot; the existing animation-pack preview remains intact.
            spec.loop=false
            if (spec.steps or #spec.frames)<=1 or spec.fps<=0 then
                local r=self.idle[char]
                if r and r.active then
                    r.staticUntil=r.staticUntil or self:now()+1
                    scheduleAt(r.staticUntil)
                end
            end
        end
        local key=table.concat({char,actual,variant,tostring(enabled),variant=="Custom" and self.packText or "",
            char=="Mascot" and self.interaction and tostring(self.serial) or ""},"|")
        -- A one-frame or fallback click still displays the selected static action
        -- for a bounded one-second interaction before resolving fresh live state.
        if char=="Mascot" then
            if action=="When Click" and enabled and (spec.steps or #spec.frames)<=1 and v.env.after then
                if not self.staticClickJob then
                    local serial=self.serial
                    self.staticClickJob=v.env.after(1,function()
                        if self.dead or serial~=self.serial then return end
                        self.staticClickJob=nil; self.interaction=nil; self.serial+=1; self:sync()
                    end)
                end
            else self:cancelStaticClick() end
        end
        surface:show(key,spec,enabled,playing)
    end
    if showM then
        if not self.mascot then self:_mountMascot() end
        if not s.MascotAnimation and (self.interaction or self.press or self.holdJob) then self:cancelPress() end
        self.mascot.frame.Position=U.new(.5,-55,0,top)
        local action=actionFor("Mascot",self.interaction or base,s.MascotAnimation,true)
        show(self.mascot,"Mascot",action,s.MascotAnimation,true)
    elseif self.mascot then
        self:interruptIdle("Mascot");self:cancelPress(); self.audio:stop(); self.mascot:hide()
    end
    local latest
    if visible and s.PetEnabled then
        local chat=v.state:active()
        -- Exact latest assistant in the whole chat; never put Pet on an older assistant.
        for i=#(chat and chat.messages or {}),1,-1 do
            local m=chat.messages[i]
            if m.role=="assistant" then latest=v.messageRows[m.id]; break end
        end
    end
    if latest and latest.chatId==id then
        if not self.pet then
            self.petHeader=v:frame("PetHeader",v.root,U.new(1,0,0,28),nil,nil,1)
            self.petHeader.LayoutOrder=0
            self.pet=Art.mount(v,self.petHeader,"Pet",28,false,function() self:idleFinished("Pet") end)
            self.pet.scope:connect(v.current:GetPropertyChangedSignal("CanvasPosition"),function() self:petViewportChanged() end)
            self.pet.scope:connect(self.pet.frame:GetPropertyChangedSignal("AbsolutePosition"),function() self:petViewportChanged() end)
        end
        if self.petMeta~=latest then
            self:detachPet(); self.petMeta=latest
            self.petHeader.Parent=latest.row; self.petHeader.Visible=true
            latest.label.Parent=self.petHeader
            latest.label.Size=U.new(1,-34,1,0)
            latest.label.Position=U.fromOffset(34,0)
            self.pet.frame.Position=U.fromOffset(0,0)
        end
        local onScreen=self:petInView(true)
        local action=actionFor("Pet",base,s.PetAnimation,onScreen)
        show(self.pet,"Pet",action,s.PetAnimation,onScreen); self:checkPet()
    else self:detachPet() end
    if deadline and visible and v.env.after then
        local epoch=self.epoch
        self.stateJob=v.env.after(math.max(.001,deadline-self:now()),function()
            if self.dead or self.epoch~=epoch then return end
            self.stateJob=nil; self:sync()
        end)
    end
    self.syncing=false
end
function C:destroy()
    if self.dead then return end
    self.dead=true; self:cancelPress(); self:cancelState(); self.audio:stop();self:interruptIdle("Mascot");self:interruptIdle("Pet")
    if self.mascot then self.mascot:destroy() end
    if self.pet then self.pet:destroy(); pcall(function() self.petHeader:Destroy() end) end
    table.clear(self.events)
end
return C
