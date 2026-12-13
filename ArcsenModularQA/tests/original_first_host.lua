-- Deterministic native API double only; never included in the deliverable.
-- The public wrapper and original Arcsen.mount run unchanged.
local H=require("./BundleHostTest")
local Mock=require("./MockNativeHost")
local Public=require("../dist/Arcsen_QA")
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
    return m,pg,screen,services,player
end
check("public original initializer is passive and rejects unapproved foreign host",function()
    assert(type(Public.initializeOriginal)=="function")
    local c,e=Public.initializeOriginal(nil,{authorized=true});assert(not c and e=="QA_NATIVE_HOST_UNAVAILABLE")
end)
check("connected original initializer starts Welcome with no synthetic saved data; direct send and cleanup",function()
    local m,pg,screen,services,p=bootHost()
    local c=assert(H.Bundle.initializeOriginal(m.parent,{authorized=true}))
    local root=assert(m.parent:FindFirstChild("Arcsen"))
    local chat=root:FindFirstChild("Window"):FindFirstChild("InsideWindow"):FindFirstChild("Chat")
    assert(chat:FindFirstChild("ChatFrame"):FindFirstChild("ArcsenWelcome").Visible)
    assert(root:GetAttribute("ArcsenStructure")=="OriginalNativePort" and c:capabilities().originalFirst)
    local box=chat:FindFirstChild("ChatInput"):FindFirstChild("EditorScroll"):FindFirstChild("ChatTextBox")
    box.Text="fixture visual";chat:FindFirstChild("ChatInput"):FindFirstChild("ChatSend").Activated:Fire()
    m:advance(1.6);m:drain()
    local found=false;for _,o in ipairs(chat:GetDescendants())do if o.Name=="DeclarativeUI" then found=true end end;assert(found)
    c:endSession();m:drain();assert(#m.parent:GetChildren()==0 and m:count()==0 and m:timerCount()==0);p:Destroy();assert(m:instanceCount()==0)
end)
check("one call mounts original directly and optionally attaches tester-gated QA category",function()
    local m,pg,screen,services,p=bootHost()
    local q=m.env.Instance.new("Frame");q.Parent=screen;q.Size=m.env.UDim2.fromScale(1,1)
    local c=assert(H.Bundle.initializeOriginal(m.parent,{authorized=true,qaParent=q,sourceCommit=string.rep("a",40)}))
    local root=m.parent:FindFirstChild("Arcsen")
    local settings=root:FindFirstChild("Window"):FindFirstChild("InsideWindow"):FindFirstChild("SettingsPage"):FindFirstChild("Settings")
    local category=settings:FindFirstChild("ArcsenQACategory");assert(category and not category.Visible)
    p:SetAttribute("ArcsenPrivateQAAuthorized",true);assert(category.Visible and c:qaDiagnostics().authorized)
    local body=category:FindFirstChild("QABody");category:FindFirstChild("QAHeader").Activated:Fire()
    body:FindFirstChild("EnableQA").Activated:Fire();body:FindFirstChild("OpenQA").Activated:Fire()
    assert(q:FindFirstChild("Arcsen") and not root.Visible)
    p:SetAttribute("ArcsenPrivateQAAuthorized",false);assert(root.Visible and #q:GetChildren()==0 and not category.Visible)
    c:destroy();m:drain();assert(#m.parent:GetChildren()==0 and #q:GetChildren()==0 and m:count()==0 and m:timerCount()==0);p:Destroy();assert(m:instanceCount()==0)
end)
print("ORIGINAL-FIRST HOST RESULT: "..count.." PASS / 0 FAIL")
