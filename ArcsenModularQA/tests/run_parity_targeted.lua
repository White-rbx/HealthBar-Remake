local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local D=require("../src/QA/Descriptors")
local count=0
local function check(name,fn) fn(); count+=1; print("PASS | "..name) end
local function boot()
    local m=Mock.new();local a=assert(Arcsen._new(m.env,m.parent,{}));assert(a:open());m:drain();return a,m
end
local function finish(a,m)
    a:destroy();m:drain();assert(m:count()==0 and m:timerCount()==0 and m:tweenCount()==0 and m:instanceCount()==1)
end
local function rgb(v,r,g,b) assert(v.R==r and v.G==g and v.B==b) end
check("legacy header, version strip, sidebar and borders persist after theme normalization",function()
    local a,m=boot();local v=a.view
    rgb(v.sidebar.BackgroundColor3,89,89,89);rgb(v.version.BackgroundColor3,85,85,255)
    assert(v.version.BackgroundTransparency==0 and v.version.TextScaled)
    assert(v.newButton:FindFirstChild("HeaderStroke") and v.setButton:FindFirstChild("HeaderStroke"))
    assert(v.current.BorderSizePixel==5 and v.history.BorderSizePixel==5)
    assert(v.bar:FindFirstChild("UIGradient").Rotation==45)
    finish(a,m)
end)
check("original composer palette, 40px controls, inset boundaries and responsive options",function()
    local a,m=boot();local v=a.view
    rgb(v.composer.BackgroundColor3,64,64,64);rgb(v.more.BackgroundColor3,102,102,102)
    rgb(v.send.BackgroundColor3,0,128,0);rgb(v.send.TextColor3,0,255,0)
    assert(v.composer.BorderSizePixel==5 and v.send.BorderSizePixel==5 and v.more.BorderSizePixel==5)
    assert(v.send.Size.X.Offset==40 and v.more.Size.X.Offset==40)
    v.inputOpen=true;v:applyLayout();assert(v.inputPanel.Size.X.Offset<=300 and v.inputPanel.Size.X.Scale==0)
    m:resize(360,680);assert(v.narrow and v.inputPanel.Size.X.Scale==1 and v.inputPanel.Size.X.Offset==-10)
    finish(a,m)
end)
check("settings category icons, accent borders and expansion retain instance identity",function()
    local a,m=boot();local v=a.view
    local expected={Personalization="114567720540659",ChatSettings="112345482432498",NativeUISettings="89644754139307",SandboxGroup="119765975153029"}
    for key,id in pairs(expected) do
        local h=v.settingsMounted[key].header;assert(h:FindFirstChild("CategoryIcon").Image=="rbxassetid://"..id)
        assert(h:FindFirstChild("CategoryStroke") and h.BorderSizePixel==3)
    end
    local header=v.settingsMounted.ChatSettings.header
    v:toggleSettings();header.Activated:Fire();header.Activated:Fire()
    assert(v.settingsMounted.ChatSettings.header==header)
    finish(a,m)
end)
check("wide history row emphasis and mobile touch sizing without new rows",function()
    local a,m=boot();local v=a.view
    local _,one=a:newChat();local _,two=a:newChat()
    local r1,r2=v.historyRows[one],v.historyRows[two]
    assert(r1.scale.Scale==.8 and r2.scale.Scale==1)
    a:selectChat(one);assert(r1.scale.Scale==1 and r2.scale.Scale==.8)
    m:resize(380,700);assert(r1.scale.Scale==1 and r2.scale.Scale==1)
    assert(v.historyRows[one]==r1 and v.historyRows[two]==r2)
    finish(a,m)
end)
check("keyboard overlap, portrait My Input and scale bounds preserve Thai draft",function()
    local a,m=boot();local v=a.view
    m:resize(375,760);assert(a:newChat());assert(a:updateDraft(string.rep("ภาษาไทย\n",120)))
    local text=v.box.Text;v.inputOpen=true;v:applyLayout()
    m.keyboard=350;m.env.keyboardChanged:Fire()
    assert(v.chatFrame.Size.Y.Offset>=0);assert(v.box.Text==text)
    v.hostScale.Scale=1.25;m.keyboard=nil;m.env.keyboardChanged:Fire()
    assert(v.root.Size.X.Scale*1.25<=.960001 and v.root.Size.Y.Scale*1.25<=.900001)
    assert(v.box.Text==text and v.inputPanel.Size.Y.Offset>0)
    finish(a,m)
end)
check("150-message history is paged; scroll, draft and rows survive repeated switching",function()
    local a,m=boot();local v=a.view
    local _,id=a:newChat()
    for i=1,150 do assert(a.state:append(id,i%2==0 and "assistant" or "user","Synthetic message "..i,false)) end
    v:renderMessages();m:drain()
    local function rows() local n=0;for _ in pairs(v.messageRows) do n+=1 end;return n end
    assert(rows()==30);assert(a:updateDraft("keep me"))
    v.current.CanvasPosition=m.env.Vector2.new(0,24)
    local _,other=a:newChat();assert(a:updateDraft("other"))
    for _=1,6 do assert(a:selectChat(id));m:drain();assert(rows()==30 and v.box.Text=="keep me");assert(v.current.CanvasPosition.Y==24);assert(a:selectChat(other));m:drain() end
    assert(#a.state.chats[id].messages==150)
    finish(a,m)
end)
check("same scale assignments, open/close cycles and animations leave no duplicate resources",function()
    local a,m=boot();local v=a.view
    assert(a:setSetting("MascotEnabled",true));assert(a:setSetting("PetEnabled",true))
    local scale=v.hostScale
    for i=1,12 do
        assert(a:close());m:drain();assert(m:timerCount()==0)
        assert(a:open());m:drain();assert(v.hostScale==scale)
        local before=m:createdCount();scale.Scale=scale.Scale;v:applyLayout();m:drain()
        assert(m:createdCount()==before)
    end
    finish(a,m)
end)
check("plain native message bubble accent updates without recreating its body",function()
    local a,m=boot();local v=a.view;local _,id=a:newChat()
    local ok,msg=a.state:append(id,"user","Synthetic plain message",false);assert(ok)
    v:renderMessages();m:drain()
    local meta=v.messageRows[msg.id];local body=meta.body
    local stroke=body:FindFirstChild("MessageStroke");assert(stroke and body.BorderSizePixel==3)
    assert(a:setSetting("UserColor","#55FFFF"));assert(v.messageRows[msg.id].body==body and body:FindFirstChild("MessageStroke")==stroke)
    finish(a,m)
end)
print("PARITY TARGETED RESULT: "..count.." PASS / 0 FAIL")
