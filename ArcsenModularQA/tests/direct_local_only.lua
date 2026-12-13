-- Deterministic native API double only; never included in the deliverable.
-- The public wrapper and original Arcsen.mount run unchanged.
local H=require("./BundleHostTest")
local Mock=require("./MockNativeHost")
local Auto=require("./BundleAutoHostTest")
local count=0
local function check(name,fn)
    fn();count+=1;print("PASS | "..name)
end
local function bootHost()
    local m=Mock.new()
    local env=m.env
    local pg=env.Instance.new("PlayerGui")
    local screen=env.Instance.new("ScreenGui");screen.Parent=pg
    screen:SetAttribute("PrivateQAApproved",true)
    m.parent.Parent=screen
    local input={InputEnded=m.globalInputEnded,InputChanged=m.parent.InputChanged,WindowFocusReleased=env.inputFocusLost}
    function input:GetPropertyChangedSignal(name)
        return if name=="OnScreenKeyboardVisible" then env.keyboardChanged else env.keyboardPositionChanged
    end
    local player=env.Instance.new("Player");player.UserId=100;pg.Parent=player
    player:SetAttribute("ArcsenPrivateQAAuthorized",true)
    local services={
        Players={LocalPlayer=player},
        TextService={GetTextSize=function(_,value,sz,font,bounds)
            return env.Vector2.new(env.measureWidth(value,sz),env.measure(value,sz,font,bounds.X))
        end},
        UserInputService=input,
        TweenService={Create=function(_,gradient)
            local cancel
            return {Play=function() cancel=env.startGradientTween(gradient) end,
                Cancel=function()if cancel then cancel() end end,Destroy=function()end}
        end}
    }
    local api=table.clone(env)
    api.game={GetService=function(_,name)return assert(services[name],name)end}
    api.typeof=function(v) if type(v)=="table" and v._props then return "Instance" end return env.typeof(v) end
    api.task={defer=env.defer,delay=env.after,cancel=function(cancel)cancel()end,wait=function(seconds)m:advance(seconds)end}
    api.TweenInfo={new=function(...)return {} end}
    H.bind(api)
    return m,pg,screen,services,player,api
end
local function setup()
    local m,pg,screen,services,p,api=bootHost()
    screen.Name="ExperienceSettings";screen:SetAttribute("NativeArcsenHost",true)
    local menu=m.parent;menu.Name="Menu";menu.Size=m.env.UDim2.fromScale(1,1)
    local function node(class,name,parent)
        local o=m.env.Instance.new(class);o.Name=name;o.Parent=parent;return o
    end
    local slot=node("Frame","ChatGPT",menu);slot.Visible=false;slot.BackgroundTransparency=.7;slot.Size=m.env.UDim2.fromOffset(100,100)
    local top=node("Frame","TopBar",menu);local holder=node("Frame","Holder",top)
    local button=node("ImageButton","z8_ChatGPT",holder);button.Image="host original image"
    local other=node("Frame","Notification",menu);node("TextLabel","Keep",other)
    local entry=node("LocalScript","Arcsen_QA",screen)
    local status=node("TextLabel","QAStatus",screen)
    return m,p,screen,menu,slot,button,entry,other,api,status,holder
end
local function findDescendant(root,name)
    for _,c in ipairs(root:GetDescendants()) do if c.Name==name then return c end end
end

check("actual delivery refuses ModuleScript startup before any native service lookup or mutation",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    local module=m.env.Instance.new("ModuleScript");module.Name="Arcsen_QA";module.Parent=screen
    local before=m:instanceCount()
    api.game={GetService=function()error("must not access a service in ModuleScript mode")end}
    Auto(api,module)
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:instanceCount()==before)
    assert(m:count()==0 and m:timerCount()==0)
    p:Destroy()
end)
check("approved original loc is the actual app state and owns original direct native variables",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    local c,e=H.Bundle.initializeOriginal(slot,{authorized=true,adoptRoot=true,topBar=button,openOnMount=true})
    assert(c,e)
    local state=H.originalState()
    assert(state.gpt==slot and state.view.root==slot and state.c_box==state.view.box)
    assert(state.c_b_send==state.view.send and state.settings==state.view.settings and state.IsArcsenChatOpen())
    assert(state.engine and state.state and state.CloseComposerMore)
    state.c_b_more.Activated:Fire();assert(state.view.inputOpen)
    state.CloseComposerMore();assert(not state.view.inputOpen)
    assert(state:updateDraft("ภาษาไทย"));assert(state:submit());m:advance(1.6);m:drain()
    assert(state:getRequestStatus().state=="completed")
    c:endSession();m:drain();assert(state.destroyed and state.gpt==nil and slot.Name=="ChatGPT")
    assert(m:count()==0 and m:timerCount()==0 and #slot:GetChildren()==0)
    p:Destroy()
end)
check("original native Gradient helper executes with sequence-capable native API doubles",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    api.ColorSequenceKeypoint={new=function(t,c)return {Time=t,Value=c}end}
    api.NumberSequenceKeypoint={new=function(t,v)return {Time=t,Value=v}end}
    api.NumberSequence={new=function(points)return points end}
    api.ColorSequence={new=function(a,b)return b and {a,b} or a end}
    Auto(api,entry)
    local bar=slot:FindFirstChild("List"):FindFirstChild("BarUI")
    local g=bar:FindFirstChild("UIGradient")
    assert(g.Rotation==45 and #g.Color==2 and #g.Transparency==2)
    local stroke=bar:FindFirstChild("Settings"):FindFirstChild("HeaderStroke")
    local borderGradient=stroke:FindFirstChild("UIGradient")
    assert(#borderGradient.Transparency==3 and borderGradient.Transparency[2].Value==1)
    entry:Destroy();m:drain()
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:count()==0)
    p:Destroy();assert(m:instanceCount()==0)
end)
print("DIRECT LOCALSCRIPT CONTRACT RESULT: "..count.." PASS / 0 FAIL")
