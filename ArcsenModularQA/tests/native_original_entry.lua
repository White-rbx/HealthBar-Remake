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
check("actual LocalScript body adopts the exact original ChatGPT slot under Menu; no nested root",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    local originalParent=slot.Parent
    Auto(api,entry)
    assert(menu:FindFirstChild("Arcsen")==slot and slot.Parent==originalParent and not slot:FindFirstChild("Arcsen"))
    assert(not menu:FindFirstChild("ChatGPT") and slot:GetAttribute("ArcsenStructure")=="OriginalNativePort")
    assert(other:FindFirstChild("Keep") and button:FindFirstChild("Counter") and not slot.Visible)
    button.Activated:Fire();assert(slot.Visible and findDescendant(slot,"ArcsenWelcome").Visible)
    button.Activated:Fire();assert(not slot.Visible)
    entry:Destroy();m:drain()
    assert(menu:FindFirstChild("ChatGPT")==slot and #slot:GetChildren()==0 and slot.BackgroundTransparency==.7)
    assert(slot.Size.X.Offset==100 and not slot.Visible and button.Image=="host original image")
    assert(not button:FindFirstChild("Counter") and other:FindFirstChild("Keep"))
    assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0)
    p:Destroy();assert(m:instanceCount()==0)
end)
check("native automatic startup opens directly when explicitly requested and Send reaches renderer",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    screen:SetAttribute("ArcsenOpenOnMount",true)
    Auto(api,entry);assert(slot.Visible)
    local box=findDescendant(slot,"ChatTextBox");box.Text="fixture visual"
    findDescendant(slot,"ChatSend").Activated:Fire();m:advance(1.6);m:drain()
    assert(findDescendant(slot,"DeclarativeUI"))
    entry:Destroy();m:drain();assert(m:count()==0 and #slot:GetChildren()==0);p:Destroy()
end)
check("occupied original slot is rejected without altering existing content",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    local saved=m.env.Instance.new("Frame");saved.Name="ExistingOriginal";saved.Parent=slot
    Auto(api,entry)
    assert(slot.Name=="ChatGPT" and slot:FindFirstChild("ExistingOriginal")==saved and #slot:GetChildren()==1)
    assert(status.Text:find("QA_HOST_NOT_EMPTY",1,true) and not button:FindFirstChild("Counter"))
    p:Destroy();assert(m:count()==0)
end)
check("native approval is mandatory; revocation returns the original host slot",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    screen:SetAttribute("NativeArcsenHost",false);Auto(api,entry);assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0)
    screen:SetAttribute("NativeArcsenHost",true);Auto(api,entry)
    assert(slot.Name=="Arcsen")
    screen:SetAttribute("NativeArcsenHost",false);m:drain()
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:count()==0 and not button:FindFirstChild("Counter"))
    p:Destroy();assert(m:instanceCount()==0)
end)
check("Live mode rejected by native entry; no fallback or host mutation",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    screen:SetAttribute("ProviderMode","Live");screen:SetAttribute("PrivateQALiveApproved",true)
    Auto(api,entry)
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and status.Text:find("QA_ORIGINAL_FIXTURE_ONLY",1,true))
    p:Destroy();assert(m:count()==0)
end)
check("duplicate script and foreign children never overwrite active adopted slot; cleanup preserves foreign child",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    Auto(api,entry);local list=slot:FindFirstChild("List")
    local duplicate=m.env.Instance.new("LocalScript");duplicate.Parent=screen;Auto(api,duplicate)
    assert(slot:FindFirstChild("List")==list)
    local foreign=m.env.Instance.new("Frame");foreign.Name="HostChild";foreign.Parent=slot
    entry:Destroy();m:drain()
    assert(slot.Name=="ChatGPT" and #slot:GetChildren()==1 and slot:FindFirstChild("HostChild")==foreign)
    assert(m:count()==0 and m:timerCount()==0);p:Destroy()
end)
check("automatic native entry connects authorized optional QA category and original topbar returns from QA",function()
    local m,p,screen,menu,slot,button,entry,other,api,status,holder=setup()
    local q=m.env.Instance.new("Frame");q.Name="QAHost";q.Parent=menu
    screen:SetAttribute("ArcsenOpenOnMount",true);Auto(api,entry);assert(slot.Visible)
    local category=findDescendant(slot,"ArcsenQACategory")
    assert(category and category.Visible) -- automatic entry now requires server tester authorization
    category:FindFirstChild("QAHeader").Activated:Fire();local b=category:FindFirstChild("QABody")
    b:FindFirstChild("EnableQA").Activated:Fire();b:FindFirstChild("OpenQA").Activated:Fire()
    assert(q:FindFirstChild("Arcsen").Visible and not slot.Visible)
    button.Activated:Fire();assert(slot.Visible and not q:FindFirstChild("Arcsen").Visible)
    entry:Destroy();m:drain();assert(#q:GetChildren()==0 and slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:count()==0)
    p:Destroy()
end)
check("direct original source constructor failure restores borrowed root and leaves zero resources",function()
    local m,p,screen,menu,slot,button,entry,other,api,status=setup()
    local new=api.Instance.new
    local calls=0
    api.Instance={new=function(kind)
        calls+=1
        if calls==10 then error("synthetic native allocation failure") end
        return new(kind)
    end}
    local instances=m:instanceCount()
    Auto(api,entry);m:drain()
    assert(calls>=10 and slot.Name=="ChatGPT" and #slot:GetChildren()==0 and slot.BackgroundTransparency==.7)
    assert(not button:FindFirstChild("Counter") and other:FindFirstChild("Keep"))
    assert(m:count()==0 and m:timerCount()==0 and m:instanceCount()==instances)
    p:Destroy();assert(m:instanceCount()==0)
end)
check("direct original addchat, addset and MessageOut operate within automatic host",function()
    local m,p,screen,menu,slot,button,entry,other,api=setup()
    screen:SetAttribute("ArcsenOpenOnMount",true)
    Auto(api,entry)
    local nativeWindow=slot:FindFirstChild("Window")
    local settingsPage=nativeWindow:FindFirstChild("InsideWindow"):FindFirstChild("SettingsPage")
    local settings=settingsPage:FindFirstChild("Settings")
    assert(settings:FindFirstChild("API"):FindFirstChild("Inside"))
    slot:FindFirstChild("List"):FindFirstChild("BarUI"):FindFirstChild("Settings").Activated:Fire()
    local category=settings:FindFirstChild("ChatSettings")
    local was=category:FindFirstChild("Inside").Visible
    category:FindFirstChild("ChatSettingsHeader").Activated:Fire()
    assert(category:FindFirstChild("Inside").Visible~=was)
    findDescendant(slot,"BackToChat").Activated:Fire()
    local box=findDescendant(slot,"ChatTextBox")
    box.Text="fixture visual";findDescendant(slot,"ChatSend").Activated:Fire();m:advance(1.6);m:drain()
    local row=findDescendant(slot,"MessageOut");assert(row and row:FindFirstChild("Name"))
    assert(findDescendant(slot,"DeclarativeUI"))
    local hist=slot:FindFirstChild("List"):FindFirstChild("History")
    local tab
    for _,candidate in ipairs(hist:GetChildren()) do if candidate:FindFirstChild("Name") and candidate:FindFirstChild("More") then tab=candidate;break end end
    assert(tab and tab:FindFirstChild("Options"))
    tab:FindFirstChild("More").Activated:Fire();assert(tab:FindFirstChild("Options").Visible)
    entry:Destroy();m:drain();assert(slot.Name=="ChatGPT" and #slot:GetChildren()==0 and m:count()==0)
    p:Destroy();assert(m:instanceCount()==0)
end)
print("NATIVE ORIGINAL ENTRY RESULT: "..count.." PASS / 0 FAIL")
