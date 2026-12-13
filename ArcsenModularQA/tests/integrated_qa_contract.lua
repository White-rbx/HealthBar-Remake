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
local ATTRIBUTE="ArcsenPrivateQAAuthorized"
local PIN=string.rep("a",40)
local function boot(authorization)
    local m,pg,screen,services,player=bootHost()
    local env=m.env
    local original=env.Instance.new("Frame");original.Name="OriginalArcsen";original.Parent=screen
    local settings=env.Instance.new("ScrollingFrame");settings.Name="OriginalSettings";settings.Parent=original
    local draft=env.Instance.new("TextBox");draft.Name="OriginalDraft";draft.Text="never alter production";draft.Parent=original
    local top=env.Instance.new("ImageButton");top.Name="QATopBar";top.Image="owner image";top.Parent=screen
    if authorization~=nil then player:SetAttribute(ATTRIBUTE,authorization) end
    local opts={authorized=true,settingsParent=settings,qaParent=m.parent,qaTopBar=top,sourceCommit=PIN}
    return m,pg,player,original,settings,draft,top,opts,screen,services
end
local function child(root,name)
    for _,x in ipairs(root:GetDescendants()) do if x.Name==name then return x end end
end
local function mount(original,opts) local c,e=H.Bundle.mountIntegratedQA(original,opts);return assert(c,e) end
local function cleanup(c,m,player,original,draft,top)
    c:destroy();c:destroy();m:drain()
    assert(original.Visible and draft.Text=="never alter production")
    assert(#m.parent:GetChildren()==0 and top.Image=="owner image")
    assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0)
    player:Destroy();assert(m:instanceCount()==0)
end
check("new single-file API is passive; native host approval required",function()
    assert(Public.sourceCount==65 and Public.bundledCount==76 and type(Public.mountIntegratedQA)=="function")
    local c,e=Public.mountIntegratedQA(nil,{authorized=true});assert(not c and e=="QA_NATIVE_HOST_UNAVAILABLE")
end)
check("unknown, false and nonboolean authorization fail closed and category hidden",function()
    for _,value in ipairs({false,"true",1}) do
        local m,pg,p,o,s,d,t,opts=boot(value);local c=mount(o,opts)
        assert(not child(s,"ArcsenQACategory").Visible)
        assert(not c:enable(true) and not c:open() and not c:confirmReset())
        assert(#m.parent:GetChildren()==0 and o.Visible);cleanup(c,m,p,o,d,t)
    end
    local m,pg,p,o,s,d,t,opts=boot(nil);local c=mount(o,opts)
    assert(not c:diagnostics().authorized and not c:open());cleanup(c,m,p,o,d,t)
end)
check("claim injection, foreign parent and duplicate registration rejected",function()
    local m,pg,p,o,s,d,t,opts=boot(true)
    local options=table.clone(opts);options.UserId=100
    local c,e=H.Bundle.mountIntegratedQA(o,options);assert(not c and e=="QA_UNSUPPORTED_INTEGRATION_OPTION")
    options=table.clone(opts);options.qaParent=o
    c,e=H.Bundle.mountIntegratedQA(o,options);assert(not c and e=="QA_INTEGRATION_OWNERSHIP_REQUIRED")
    c=mount(o,opts);local other,why=H.Bundle.mountIntegratedQA(o,opts);assert(not other and why=="QA_INTEGRATION_ALREADY_MOUNTED")
    cleanup(c,m,p,o,d,t)
end)
check("authorized category style and default-disabled QA; commit and diagnostics shown",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    local category=child(s,"ArcsenQACategory");assert(category.Visible and category.BorderSizePixel==5 and category.BackgroundTransparency==.75)
    assert(child(category,"CategoryIcon").Image=="rbxassetid://75649814233484")
    assert(not child(category,"QABody").Visible)
    child(category,"QAHeader").Activated:Fire();assert(child(category,"QABody").Visible)
    assert(child(category,"QADiagnostics").Text:find(PIN,1,true))
    assert(not c:diagnostics().enabled and not c:open());cleanup(c,m,p,o,d,t)
end)
check("enable, initial Open, repeated Open reuse one isolated root; original draft untouched",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    child(s,"EnableQA").Activated:Fire();assert(c:diagnostics().enabled)
    child(s,"OpenQA").Activated:Fire();local root=assert(m.parent:FindFirstChild("Arcsen"))
    assert(not o.Visible and root.Visible and c:diagnostics().initialized)
    assert(c:open() and m.parent:FindFirstChild("Arcsen")==root)
    assert(#m.parent:GetChildren()==1 and d.Text=="never alter production")
    -- Integrated fixture uses original default-disabled artwork, unlike standalone smoke mount.
    assert(child(root,"MascotEnabled").Text:find("Off",1,true) and child(root,"PetEnabled").Text:find("Off",1,true))
    cleanup(c,m,p,o,d,t)
end)
check("close and reopen retain isolated QA draft and original navigation visibility",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());local root=m.parent:FindFirstChild("Arcsen")
    local qaDraft=assert(child(root,"ChatTextBox"));qaDraft.Text="QA isolated draft"
    assert(c:close() and o.Visible and not root.Visible and d.Text=="never alter production")
    assert(c:open() and m.parent:FindFirstChild("Arcsen")==root and qaDraft.Text=="QA isolated draft")
    child(root,"ReturnToOriginalArcsen").Activated:Fire();assert(o.Visible and not root.Visible)
    cleanup(c,m,p,o,d,t)
end)
check("normal QA Close button restores original, no duplicate background handlers",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());local root=m.parent:FindFirstChild("Arcsen")
    local close=root:FindFirstChild("Window"):FindFirstChild("InsideWindow"):FindFirstChild("Header"):FindFirstChild("Close")
    local conn=m:count();for _=1,8 do close.Activated:Fire();assert(o.Visible and not root.Visible);assert(c:open() and not o.Visible) end
    -- Reused app root; only transient render connections may vary.
    assert(m.parent:FindFirstChild("Arcsen")==root and m:count()<=conn+30)
    cleanup(c,m,p,o,d,t)
end)
check("disable blocks TopBar re-open and retains session until reset or revocation",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());local root=m.parent:FindFirstChild("Arcsen")
    assert(c:enable(false));assert(o.Visible and not root.Visible);t.Activated:Fire();assert(not root.Visible)
    assert(c:enable(true));t.Activated:Fire();assert(root.Visible and not o.Visible)
    cleanup(c,m,p,o,d,t)
end)
check("reset requires explicit second action; cancelled reset restores same draft",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());local root=m.parent:FindFirstChild("Arcsen")
    child(root,"ChatTextBox").Text="keep until confirm"
    assert(c:close());assert(not c:confirmReset());assert(c:requestReset());assert(c:cancelReset());assert(not c:confirmReset())
    assert(c:open() and child(root,"ChatTextBox").Text=="keep until confirm");assert(c:close())
    assert(c:requestReset() and c:confirmReset());assert(#m.parent:GetChildren()==0 and d.Text=="never alter production")
    assert(c:open());assert(m.parent:FindFirstChild("Arcsen")~=root and child(m.parent,"ChatTextBox").Text~="keep until confirm")
    cleanup(c,m,p,o,d,t)
end)
check("revocation destroys isolated session and hides category; reauthorization starts disabled",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());p:SetAttribute(ATTRIBUTE,false)
    assert(o.Visible and not child(s,"ArcsenQACategory").Visible and #m.parent:GetChildren()==0 and not c:open())
    p:SetAttribute(ATTRIBUTE,true);assert(child(s,"ArcsenQACategory").Visible and not c:diagnostics().enabled)
    cleanup(c,m,p,o,d,t)
end)
check("theme and scale updates are bounded; fixture-only mode remains isolated",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:setTheme({background={R=.2,G=.2,B=.2,_kind="Color3"}}));assert(c:setScale(.8))
    assert(c:enable(true) and c:open());local root=m.parent:FindFirstChild("Arcsen")
    assert(root.BackgroundColor3.R==.2 and root:FindFirstChild("ArcsenHostScale").Scale==.8)
    local before=m:createdCount();assert(c:setScale(.8));assert(m:createdCount()==before)
    assert(not c:setScale(2) and not c:setTheme({background="bad"}));assert(c:diagnostics().provider=="Fixture" and not c:diagnostics().live)
    cleanup(c,m,p,o,d,t)
end)
check("screen mode change to Live revokes integrated fixture without fallback",function()
    local m,pg,p,o,s,d,t,opts,screen=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());screen:SetAttribute("ProviderMode","Live")
    assert(o.Visible and #m.parent:GetChildren()==0 and not c:diagnostics().authorized)
    cleanup(c,m,p,o,d,t)
end)
check("external category destruction tears down QA and releases ownership",function()
    local m,pg,p,o,s,d,t,opts=boot(true);local c=mount(o,opts)
    assert(c:enable(true) and c:open());child(s,"ArcsenQACategory"):Destroy()
    assert(o.Visible and #m.parent:GetChildren()==0 and not c:diagnostics().authorized)
    local nextSession=mount(o,opts);cleanup(nextSession,m,p,o,d,t)
end)
check("actual supported original Arcsen Settings root integrates category and preserves original session",function()
    local m,pg,screen,services,player=bootHost();player:SetAttribute(ATTRIBUTE,true)
    local originalHost=m.env.Instance.new("Frame");originalHost.Parent=screen;originalHost.Size=m.env.UDim2.fromScale(1,1)
    local old=assert(H.Bundle.mountExperienceSettings(originalHost,{authorized=true,fixtureCharacters=false}))
    local original=originalHost:FindFirstChild("Arcsen");local window=original:FindFirstChild("Window")
    local settings=window:FindFirstChild("InsideWindow"):FindFirstChild("SettingsPage"):FindFirstChild("Settings")
    local draft=assert(child(original,"ChatTextBox"));draft.Text="original supported draft"
    original:FindFirstChild("List"):FindFirstChild("BarUI"):FindFirstChild("Settings").Activated:Fire()
    assert(settings.Parent.Visible)
    local c=mount(original,{authorized=true,settingsParent=settings,qaParent=m.parent,sourceCommit=PIN})
    assert(child(settings,"ArcsenQACategory").Visible)
    assert(c:enable(true) and c:open());assert(not original.Visible)
    local qa=assert(child(m.parent,"ChatTextBox"));qa.Text="QA draft only"
    assert(c:close() and original.Visible and settings.Parent.Visible and draft.Text=="original supported draft")
    assert(c:open() and qa.Text=="QA draft only")
    player:SetAttribute(ATTRIBUTE,false)
    assert(original.Visible and old:capabilities().active and draft.Text=="original supported draft" and settings.Parent.Visible)
    c:destroy();old:destroy();m:drain();assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0)
    player:Destroy();assert(m:instanceCount()==0)
end)
print("INTEGRATED QA CONTRACT RESULT: "..count.." PASS / 0 FAIL (native API double only)")
