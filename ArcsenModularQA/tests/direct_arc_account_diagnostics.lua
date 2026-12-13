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

local function state(entry,s,identity,host,code)
    assert(entry:GetAttribute("ArcsenQAStartupState")==s, tostring(entry:GetAttribute("ArcsenQAStartupState")))
    assert(entry:GetAttribute("ArcsenQATesterStatus")==identity,tostring(entry:GetAttribute("ArcsenQATesterStatus")))
    assert(entry:GetAttribute("ArcsenQAHostStatus")==host,tostring(entry:GetAttribute("ArcsenQAHostStatus")))
    assert(entry:GetAttribute("ArcsenQAStartupCode")==code,tostring(entry:GetAttribute("ArcsenQAStartupCode")))
end
local function untouched(m,p,slot,button)
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and not button:FindFirstChild("Counter"))
    assert(m:count()==0 and m:timerCount()==0)
    p:Destroy();assert(m:instanceCount()==0)
end

check("account diagnostic denial is independent from native host and stale tester boolean",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_LINK_UNVERIFIED")
    Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_NOT_AUTHORIZED")
    assert(entry:GetAttribute("ArcsenQAAccountStatus")=="QA_ACCOUNT_LINK_UNVERIFIED")
    untouched(m,p,slot,button)
end)
check("verified account and tester do not authorize an unapproved native host",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_AUTHORIZED")
    screen:SetAttribute("PrivateQAApproved",false);Auto(api,entry)
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_SCREEN_APPROVAL_REQUIRED","QA_SCREEN_APPROVAL_REQUIRED")
    assert(entry:GetAttribute("ArcsenQAAccountStatus")=="QA_ACCOUNT_AUTHORIZED")
    untouched(m,p,slot,button)
end)
check("server-approved temporary fixture account can initialize, and account revocation ends session",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_AUTHORIZED");Auto(api,entry)
    state(entry,"Ready","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","QA_READY")
    assert(entry:GetAttribute("ArcsenQAAccountStatus")=="QA_ACCOUNT_AUTHORIZED")
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_REVOKED");m:drain()
    state(entry,"Stopped","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_AUTHORIZATION_REVOKED")
    assert(entry:GetAttribute("ArcsenQAAccountStatus")=="QA_ACCOUNT_REVOKED")
    untouched(m,p,slot,button)
end)
check("temporary account diagnostic cannot grant tester access on its own",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_AUTHORIZED")
    p:SetAttribute("ArcsenPrivateQAAuthorized",false);Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_NOT_AUTHORIZED")
    untouched(m,p,slot,button)
end)
check("temporary authorization is not a live provider grant, even in standalone approved host",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    screen.Name="ArcsenPrivateQA";screen:SetAttribute("ProviderMode","Live");screen:SetAttribute("PrivateQALiveApproved",true)
    local host=m.env.Instance.new("Frame");host.Name="Host";host.Parent=screen
    local reopen=m.env.Instance.new("TextButton");reopen.Name="OpenQA";reopen.Parent=screen
    p:SetAttribute("ArcsenQAAccountStatus","QA_ACCOUNT_AUTHORIZED");Auto(api,entry)
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","QA_ACCOUNT_FIXTURE_ONLY")
    assert(#host:GetChildren()==0 and m:count()==0);untouched(m,p,slot,button)
end)
check("unrecognized account diagnostics never expose arbitrary identifiers",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    p:SetAttribute("ArcsenQAAccountStatus","synthetic-private-identifier")
    Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_NOT_AUTHORIZED")
    assert(entry:GetAttribute("ArcsenQAAccountStatus")=="QA_ACCOUNT_STATUS_INVALID")
    assert(not status.Text:find("synthetic-private-identifier",1,true))
    untouched(m,p,slot,button)
end)
print("DIRECT TEMPORARY ACCOUNT QA RESULT: "..count.." PASS / 0 FAIL")
