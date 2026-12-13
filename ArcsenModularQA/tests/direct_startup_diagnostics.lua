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
check("server-verified numeric identity is reported even when the ScreenGui is not approved",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    screen:SetAttribute("PrivateQAApproved",nil)
    local printed={};api.print=function(message) table.insert(printed,message) end
    Auto(api,entry)
    for _,line in ipairs(printed) do assert(not line:find("Ready",1,true) and not line:find("Successful loaded",1,true)) end
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_SCREEN_APPROVAL_REQUIRED","QA_SCREEN_APPROVAL_REQUIRED")
    assert(status.Visible and status.Text:find("Tester: QA_IDENTITY_VERIFIED",1,true))
    assert(not status.Text:find("Ready",1,true));untouched(m,p,slot,button)
end)
check("host preflight can pass while server tester permission is denied",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    p.Name="SyntheticOwner";p:SetAttribute("ArcsenPrivateQAAuthorized",false)
    Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_NOT_AUTHORIZED")
    assert(status.Text:find("Host: QA_HOST_AUTHORIZED",1,true));untouched(m,p,slot,button)
end)
check("both independent failures are reported, not a false success",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenPrivateQAAuthorized",false);screen:SetAttribute("PrivateQAApproved",false)
    Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_SCREEN_APPROVAL_REQUIRED","QA_SCREEN_APPROVAL_REQUIRED")
    untouched(m,p,slot,button)
end)
check("invalid UserId is rejected even with replicated approval; host remains separately authorized",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p.UserId=0
    Auto(api,entry)
    state(entry,"Failed","QA_IDENTITY_USERID_INVALID","QA_HOST_AUTHORIZED","QA_IDENTITY_USERID_INVALID")
    untouched(m,p,slot,button)
end)
check("missing server identity decision times out within two seconds, fail closed",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenPrivateQAAuthorized",nil)
    local waited=0;api.task.wait=function(t) waited+=t;m:advance(t) end
    Auto(api,entry)
    assert(waited<=2.01 and waited>=1.9)
    state(entry,"Failed","QA_IDENTITY_SERVER_UNAVAILABLE","QA_HOST_AUTHORIZED","QA_IDENTITY_SERVER_UNAVAILABLE")
    untouched(m,p,slot,button)
end)
check("delayed server decision permits bounded startup only after verified identity and host",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    p:SetAttribute("ArcsenPrivateQAAuthorized",nil)
    api.task.delay(.4,function() p:SetAttribute("ArcsenPrivateQAAuthorized",true) end)
    Auto(api,entry)
    state(entry,"Ready","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","QA_READY")
    assert(slot.Name=="Arcsen")
    p:SetAttribute("ArcsenPrivateQAAuthorized",false)
    m:drain()
    state(entry,"Stopped","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_AUTHORIZATION_REVOKED")
    untouched(m,p,slot,button)
end)
check("missing native UI reports the missing path immediately; no endless wait",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    button:Destroy()
    local waited=0;api.task.wait=function(t) waited+=t end
    Auto(api,entry)
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_NATIVE_HIERARCHY_REQUIRED","QA_NATIVE_HIERARCHY_REQUIRED")
    assert(waited==0 and status.Text:find("Menu.TopBar.Holder.z8_ChatGPT",1,true))
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:count()==0)
    p:Destroy();assert(m:instanceCount()==0)
end)
check("missing standalone Host produces a separate failure, even without a QAStatus label",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    screen.Name="ArcsenPrivateQA";status:Destroy()
    Auto(api,entry)
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_HOST_CONTROLS_REQUIRED","QA_HOST_CONTROLS_REQUIRED")
    untouched(m,p,slot,button)
end)
check("unexpected allocation failure never reaches Ready and restores original slot",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    entry:SetAttribute("ArcsenQAStartupState","Ready")
    local new=api.Instance.new;local calls=0
    api.Instance={new=function(kind) calls+=1;if calls==10 then error("synthetic failure") end;return new(kind) end}
    Auto(api,entry);m:drain()
    state(entry,"Failed","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","ORIGINAL_MOUNT_FAILED")
    untouched(m,p,slot,button)
end)
check("host revocation clears Ready, while tester identity remains independently verified",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    Auto(api,entry)
    state(entry,"Ready","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","QA_READY")
    screen:SetAttribute("PrivateQAApproved",false);m:drain()
    state(entry,"Stopped","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZATION_REVOKED","QA_HOST_AUTHORIZATION_REVOKED")
    untouched(m,p,slot,button)
end)
check("standalone actual LocalScript waits for identity, initializes, and tears down its launcher on revocation",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    screen.Name="ArcsenPrivateQA"
    local host=m.env.Instance.new("Frame");host.Name="Host";host.Parent=screen
    local reopen=m.env.Instance.new("TextButton");reopen.Name="OpenQA";reopen.Parent=screen
    p:SetAttribute("ArcsenPrivateQAAuthorized",false)
    Auto(api,entry)
    state(entry,"Failed","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_NOT_AUTHORIZED")
    assert(#host:GetChildren()==0)
    p:SetAttribute("ArcsenPrivateQAAuthorized",true)
    Auto(api,entry)
    state(entry,"Ready","QA_IDENTITY_VERIFIED","QA_HOST_AUTHORIZED","QA_READY")
    assert(host:FindFirstChild("Arcsen"))
    p:SetAttribute("ArcsenPrivateQAAuthorized",false);m:drain()
    state(entry,"Stopped","QA_TESTER_NOT_AUTHORIZED","QA_HOST_AUTHORIZED","QA_TESTER_AUTHORIZATION_REVOKED")
    assert(#host:GetChildren()==0 and m:count()==0 and m:timerCount()==0)
    p:Destroy();assert(m:instanceCount()==0)
end)
print("DIRECT STARTUP DIAGNOSTICS RESULT: "..count.." PASS / 0 FAIL")
