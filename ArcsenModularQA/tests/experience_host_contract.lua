-- Deterministic native API double only; never included in the deliverable.
-- The public wrapper and original Arcsen.mount run unchanged.
local H=require("./BundleHostTest")
local Mock=require("./MockNativeHost")
local Public=require("../dist/Arcsen_Private_QA")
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
    local services={
        Players={LocalPlayer={UserId=100,FindFirstChildOfClass=function(_,n) if n=="PlayerGui" then return pg end end}},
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
    return m,pg,screen,services
end
local function clean(m,pg)
    m:drain();assert(#m.parent:GetChildren()==0 and m:count()==0 and m:timerCount()==0 and m:tweenCount()==0);pg:Destroy();assert(m:instanceCount()==0)
end
local function mount(m,options)
    local c,err=H.Bundle.mountExperienceSettings(m.parent,options or {authorized=true})
    return assert(c,err)
end
local function reject(m,options,code)
    local c,e=H.Bundle.mountExperienceSettings(m.parent,options);assert(not c and e==code,tostring(e))
end
check("passive bundle exports explicit ExperienceSettings API; no ambient host discovery",function()
    assert(type(Public.mountExperienceSettings)=="function")
    local c,e=Public.mountExperienceSettings(nil,{authorized=true});assert(not c and e=="QA_NATIVE_HOST_UNAVAILABLE",tostring(e))
end)
check("authorization, narrow option whitelist, valid scale and palette required",function()
    local m,pg,screen=bootHost()
    reject(m,{},"QA_OWNER_APPROVAL_REQUIRED")
    reject(m,{authorized=true,provider={}},"ES_UNSUPPORTED_OPTION")
    reject(m,{authorized=true,uiScale=false},"ES_INVALID_SCALE")
    reject(m,{authorized=true,uiScale=2},"ES_INVALID_SCALE")
    reject(m,{authorized=true,palette={background="bad"}},"ES_INVALID_PALETTE")
    screen:SetAttribute("PrivateQAApproved",false);reject(m,{authorized=true},"QA_SCREEN_APPROVAL_REQUIRED")
    screen:SetAttribute("PrivateQAApproved",true);screen:SetAttribute("ProviderMode","Live")
    reject(m,{authorized=true},"QA_LIVE_MODE_REQUIRED");clean(m,pg)
end)
check("fixture mount, capability reporting and endSession are idempotent",function()
    local m,pg=bootHost();local c=mount(m,{authorized=true,openOnMount=false})
    local caps=c:capabilities();assert(caps.active and caps.providerMode=="Fixture" and caps.theme and caps.uiScale)
    assert(not caps.network and not caps.storage and not caps.clipboard and not caps.media)
    assert(not c:isOpen());assert(c:open() and c:isOpen());assert(c:close() and not c:isOpen())
    c:endSession();c:endSession();assert(not c:capabilities().active and not c:open());clean(m,pg)
end)
check("host palette updates and reset; invalid input does not change root",function()
    local m,pg=bootHost();local c=mount(m);local root=m.parent:FindFirstChild("Arcsen")
    local p={background={R=.12,G=.15,B=.22,_kind="Color3"}}
    assert(c:setTheme(p));assert(root.BackgroundColor3.R==.12)
    local before=m:createdCount();assert(c:setTheme(p));assert(m:createdCount()==before)
    assert(not c:setTheme({background="not a Color3"}));assert(root.BackgroundColor3.R==.12)
    assert(c:setTheme(nil));assert(root.BackgroundColor3.R==0);c:destroy();clean(m,pg)
end)
check("relative UIScale is owned, repeat updates do not add instances",function()
    local m,pg=bootHost();local c=mount(m,{authorized=true,uiScale=.8})
    local root=m.parent:FindFirstChild("Arcsen");local scale=root:FindFirstChild("ArcsenHostScale")
    assert(scale.Scale==.8);assert(c:setScale(1.25));assert(scale.Scale==1.25)
    assert(root.Size.X.Scale*1.25<=.960001)
    local before=m:createdCount();assert(c:setScale(1.25));assert(m:createdCount()==before)
    assert(not c:setScale(0));c:destroy();clean(m,pg)
end)
check("explicit TopBar toggles, updates icon, rejects duplicate ownership and restores original",function()
    local m,pg,screen=bootHost();local b=m.env.Instance.new("ImageButton");b.Parent=screen;b.Image="original"
    local c=mount(m,{authorized=true,topBar=b});assert(c:isOpen() and b.Image=="rbxassetid://102724716852923")
    assert(b:FindFirstChild("ArcsenUnreadBadge"))
    b.Activated:Fire();assert(not c:isOpen() and b.Image=="rbxassetid://121188910611346")
    b.Activated:Fire();assert(c:isOpen())
    reject(m,{authorized=true,topBar=b},"QA_HOST_NOT_EMPTY_OR_INVALID")
    c:destroy();assert(b.Image=="original" and not b:FindFirstChild("ArcsenUnreadBadge"));b:Destroy();clean(m,pg)
end)
check("unapproved or foreign topbar refused without mutating host",function()
    local m,pg,screen=bootHost();local b=m.env.Instance.new("ImageButton")
    reject(m,{authorized=true,topBar=b},"ES_INVALID_TOPBAR")
    b.Parent=screen;m.parent.Parent=b
    reject(m,{authorized=true,topBar=b},"ES_INVALID_TOPBAR")
    m.parent.Parent=screen;b:Destroy();clean(m,pg)
end)
check("approval revocation and parent detach end the session; fresh approved mount is allowed",function()
    local m,pg,screen=bootHost();local c=mount(m)
    screen:SetAttribute("PrivateQAApproved",false);assert(not c:isOpen() and #m.parent:GetChildren()==0)
    screen:SetAttribute("PrivateQAApproved",true);c=mount(m)
    m.parent.Parent=nil;assert(not c:capabilities().active and #m.parent:GetChildren()==0)
    m.parent.Parent=screen;c=mount(m);c:destroy();clean(m,pg)
end)
check("direct root destruction releases host ownership and connections",function()
    local m,pg=bootHost();local c=mount(m);m.parent:FindFirstChild("Arcsen"):Destroy()
    assert(not c:capabilities().active);c=mount(m);c:destroy();clean(m,pg)
end)
check("explicit user theme choice is not overridden by incoming host palette",function()
    local m,pg=bootHost();local c=mount(m);local root=m.parent:FindFirstChild("Arcsen")
    local field
    for _,obj in ipairs(root:GetDescendants()) do if obj.Name=="Theme" and obj:IsA("TextButton") then field=obj;break end end
    assert(field);field.Activated:Fire() -- Host -> Dark
    local palette={background={R=.25,G=.3,B=.35,_kind="Color3"}}
    assert(c:setTheme(palette));assert(root.BackgroundColor3.R==0)
    field.Activated:Fire();field.Activated:Fire();field.Activated:Fire() -- Dark -> Light -> Custom -> Host
    assert(root.BackgroundColor3.R==.25)
    c:destroy();clean(m,pg)
end)
print("EXPERIENCE SETTINGS HOST RESULT: "..count.." PASS / 0 FAIL (native API double only)")
