-- Deterministic native API double only; never included in the deliverable.
-- The public wrapper and original Arcsen.mount run unchanged.
local H=require("./BundleHostTest")
local Mock=require("./MockNativeHost")
local Public=require("../deliverables/Arcsen_Private_QA")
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
local function reject(host,opts,code)
    local c,e,records=H.Bundle.mount(host,opts);assert(not c and e==code, tostring(e));assert(type(records)=="table")
end
local function cleanup(c,m,pg)
    c:destroy();c:destroy();m:drain()
    assert(#m.parent:GetChildren()==0)
    assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0)
    assert(m:instanceCount()==3)
    pg:Destroy();assert(m:instanceCount()==0)
end
check("actual delivered module loads without mounting in CLI; native mount fails closed",function()
    assert(Public.sourceCount==65 and Public.bundledCount==76)
    local c,e=Public.mount(nil,{authorized=true});assert(not c and e=="QA_NATIVE_HOST_UNAVAILABLE")
end)
check("all 76 factories resolve once and return stable cached module identity",function()
    local names=require("./module_names")
    for _,name in ipairs(names) do local a=H.resolve(name);assert(a==H.resolve(name),name) end
end)
check("missing approval and invalid/unsupported options refused before mount",function()
    local m,pg=bootHost()
    reject(m.parent,nil,"QA_OWNER_APPROVAL_REQUIRED")
    reject(m.parent,{authorized=false},"QA_OWNER_APPROVAL_REQUIRED")
    reject(m.parent,{authorized=true,provider={}},"QA_UNSUPPORTED_OPTION")
    reject(m.parent,{authorized=true,runSmokeFirst="yes"},"QA_INVALID_SMOKE_OPTION")
    assert(#m.parent:GetChildren()==0);pg:Destroy()
end)
check("local PlayerGui ancestry and owner ScreenGui approval enforced",function()
    local m,pg,screen,services=bootHost()
    reject(nil,{authorized=true},"QA_AUTHORIZED_GUIOBJECT_REQUIRED")
    reject(pg,{authorized=true},"QA_AUTHORIZED_GUIOBJECT_REQUIRED")
    screen:SetAttribute("PrivateQAApproved",false)
    reject(m.parent,{authorized=true},"QA_SCREEN_APPROVAL_REQUIRED")
    screen:SetAttribute("PrivateQAApproved",true)
    m.parent.Parent=nil;reject(m.parent,{authorized=true},"QA_AUTHORIZED_GUIOBJECT_REQUIRED");m.parent.Parent=screen
    services.Players.LocalPlayer=nil
    reject(m.parent,{authorized=true},"QA_LOCAL_PLAYERGUI_REQUIRED")
    pg:Destroy()
end)
check("nonempty host refused without modifying existing children",function()
    local m,pg=bootHost();local item=m.env.Instance.new("Frame");item.Parent=m.parent
    reject(m.parent,{authorized=true},"QA_HOST_NOT_EMPTY_OR_INVALID")
    assert(m.parent:GetChildren()[1]==item);pg:Destroy()
end)
check("authorized host mounts via real Arcsen.mount using native service double; external adapters absent",function()
    local m,pg=bootHost()
    local c,e,smoke=H.Bundle.mount(m.parent,{authorized=true});assert(c,e);assert(#smoke==0)
    assert(c.app.opened and H.resolve("test:PrivateQAController").fixtureOnly(c.app))
    assert(#c.app.state.order==2 and #c.app.state.projects.order==1)
    reject(m.parent,{authorized=true},"QA_HOST_NOT_EMPTY_OR_INVALID")
    cleanup(c,m,pg)
end)
check("bundled fixture request cancellation, retry, tagged response and reopen preserve state",function()
    local m,pg=bootHost();local c,e=H.Bundle.mount(m.parent,{authorized=true});assert(c,e)
    local a=c.app;local id=a.state.activeId
    assert(a:updateDraft("fixture plain"));assert(a:submit());assert(a:cancelRequest(id));m:advance(2)
    assert(#a.state.chats[id].messages==1);assert(a:retry(id));m:advance(2)
    assert(a:getRequestStatus(id).state=="completed")
    local msg=a.state.chats[id].messages[2];assert(msg.fixture and msg.text:find("LOCAL TEST FIXTURE",1,true))
    assert(a:updateDraft("ภาษาไทย — draft"));assert(c:hide());assert(c:open())
    assert(a.state.activeId==id and a.state.chats[id].draft=="ภาษาไทย — draft")
    cleanup(c,m,pg)
end)
check("external eligibility remains unavailable even after UI preferences change",function()
    local m,pg=bootHost();local c,e=H.Bundle.mount(m.parent,{authorized=true});assert(c,e)
    local a=c.app
    for _,n in ipairs({"URLConnection","AllowDownloadFile","AllowAssetSearch","AllowMedia","AllowDrawing"}) do assert(a:setSetting(n,true)) end
    for _,op in ipairs({"public-read","download","asset-search","decal-resolve","provider-search","play-media","drawing","host-explore"}) do assert(not a.sandbox:eligible(op),op) end
    -- Local preview eligibility is a preference, but the pre-approved asset registry is empty.
    -- An arbitrary ID must not resolve; no external media adapter is installed.
    assert(a.mediaAssets:resolve(a.state.activeId,"Image","123456789")==nil)
    assert(a.options.approvedMedia==nil and a.options.mediaAdapter==nil)
    cleanup(c,m,pg)
end)
check("dispose pending request and permit clean remount",function()
    local m,pg=bootHost();local c,e=H.Bundle.mount(m.parent,{authorized=true});assert(c,e)
    assert(c.app:updateDraft("fixture charts"));assert(c.app:submit())
    c:destroy();m:advance(20);m:drain()
    assert(#m.parent:GetChildren()==0 and m:count()==0 and m:timerCount()==0)
    local again,why=H.Bundle.mount(m.parent,{authorized=true});assert(again,why)
    cleanup(again,m,pg)
end)
check("single LocalScript launcher, reopen control, status and script destruction",function()
    local m,pg,screen=bootHost()
    screen.Name="ArcsenPrivateQA";m.parent.Name="Host"
    local entry=m.env.Instance.new("LocalScript");entry.Parent=screen
    local reopen=m.env.Instance.new("TextButton");reopen.Name="OpenQA";reopen.Parent=screen
    local status=m.env.Instance.new("TextLabel");status.Name="QAStatus";status.Parent=screen
    local c,why=H.launch(entry);assert(c,why)
    assert(c.app.opened and not reopen.Visible and not status.Visible)
    assert(c:hide());assert(reopen.Visible and status.Visible)
    reopen.Activated:Fire();assert(c.app.opened and not reopen.Visible)
    entry:Destroy();m:drain()
    assert(c.closed and c.app.destroyed and #m.parent:GetChildren()==0)
    assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0)
    pg:Destroy();assert(m:instanceCount()==0)
end)
check("live mode requires both explicit screen approval and explicit requested mode",function()
    local m,pg,screen=bootHost()
    reject(m.parent,{authorized=true,mode="Live"},"QA_LIVE_APPROVAL_REQUIRED")
    screen:SetAttribute("ProviderMode","Live");screen:SetAttribute("PrivateQALiveApproved",true)
    reject(m.parent,{authorized=true},"QA_LIVE_MODE_REQUIRED")
    reject(m.parent,{authorized=true,mode="Live",runSmokeFirst=true},"QA_LIVE_SMOKE_DISABLED")
    assert(#m.parent:GetChildren()==0);pg:Destroy()
end)
check("live missing relay fails closed with actionable diagnostic, no fixture mount",function()
    local m,pg,screen,services=bootHost()
    screen:SetAttribute("ProviderMode","Live");screen:SetAttribute("PrivateQALiveApproved",true)
    services.ReplicatedStorage={FindFirstChild=function()return nil end}
    reject(m.parent,{authorized=true,mode="Live"},"QA_LIVE_UNAVAILABLE")
    assert(#m.parent:GetChildren()==0)
    pg:Destroy();assert(m:count()==0)
end)
check("authorized single-file live host mounts genuine host adapter via synthetic remote then revokes",function()
    local m,pg,screen,services=bootHost();screen:SetAttribute("ProviderMode","Live");screen:SetAttribute("PrivateQALiveApproved",true)
    local session="00000000-0000-4000-8000-000000000001"
    local events,calls=m.parent.InputChanged,{}
    local wire={OnClientEvent=events,IsA=function(_,kind)return kind=="RemoteEvent"end}
    local folder={FindFirstChild=function(_,name)if name=="Wire" then return wire end end}
    local storage={FindFirstChild=function(_,name)if name=="ArcsenPrivateQARelay" then return folder end end}
    folder.Parent=storage;wire.Parent=folder;services.ReplicatedStorage=storage
    services.HttpService={GenerateGUID=function()return "00000000-0000-4000-8000-000000000002"end}
    function wire:FireServer(op,a,b,payload)
        table.insert(calls,{op=op,a=a,b=b,payload=payload})
        if op=="discover" then
            events:Fire("catalog",a,session,{ok=true,ttlSeconds=300,maxConcurrent=1,models={
                {id="openai:gpt-5.4-mini",model="gpt-5.4-mini",format="openai-chat",off="none",reasoning={"Medium","High"},maxTokens=2048,structuredOutput="arcsen-v1"}}})
        end
    end
    local c,e=H.Bundle.mount(m.parent,{authorized=true,mode="Live"});assert(c,e);assert(c.live)
    local a=c.app;assert(a:getCapabilities().gateway and a:getCapabilities().kind=="host")
    assert(#a.state.order==0);assert(a:updateDraft("hello"));assert(a:submit());assert(calls[2].op=="request")
    events:Fire("result",session,calls[2].b,{ok=true,response={choices={{finish_reason="stop",message={role="assistant",content="synthetic native reply"}}}},usage={totalTokens=9,latencyMs=5}})
    assert(a.state:active().messages[2].text=="synthetic native reply");assert(not a.state:active().messages[2].fixture)
    assert(a:updateDraft("pending"));assert(a:submit());local id=calls[3].b
    screen:SetAttribute("PrivateQALiveApproved",false)
    assert(calls[#calls].op=="cancel");assert(a:getRequestStatus().state~="generating")
    events:Fire("result",session,id,{ok=true,response={choices={{finish_reason="stop",message={role="assistant",content="late"}}}}})
    assert(#a.state:active().messages==3)
    cleanup(c,m,pg)
end)
print("SINGLE-FILE HOST CONTRACT RESULT: "..count.." PASS / 0 FAIL (native API double only)")
