local w=loc.API.Workspace
local function check(title,result)
    assert(result,title)
    print("PASS",title)
end
w.personal={AINickname="Jimmy",UserNickname="White",WelcomePrompt="Ready to build?", DynamicGreeting=false}
local hello,subtitle=w.welcomeCopy(8,w.personal,"Player Name")
check("welcome uses user nickname and configured copy",hello=="Morning, White" and subtitle=="Ready to build?")
check("device-time periods and DisplayName fallback",w.welcomeCopy(14,{},"Player Name")=="Afternoon, Player Name"
    and w.welcomeCopy(18,{},"Player Name")=="Evening, Player Name" and w.welcomeCopy(23,{},"Player Name")=="Night, Player Name")
local legacy={IsDraft=true,DraftText="Archived only",Messages={}}
local accepted={IsDraft=true,Messages={{role="user",text="Sent"},{role="assistant",text="Accepted"}}}
local archive,conversations=w.archiveDrafts({LegacyDrafts={earlier=legacy},Chats={saved=legacy,history=accepted}})
check("migration keeps old drafts and accepted conversations",archive.saved==legacy and archive.earlier==legacy and conversations.history==accepted and not conversations.saved)
accepted.IsDraft=nil
loc.API.ChatData={working={IsDraft=true,Busy=true},unsent={IsDraft=true},history=accepted}
c_box.Text="Unsaved input"
loc.API.PendingInputFiles={{name="temp"}}
w.startWelcome()
check("new chat clears composer without creating a tab",not loc.API.ActiveChatID and c_box.Text=="" and #loc.API.PendingInputFiles==0
    and not loc.API.ChatData.unsent and loc.API.ChatData.working and loc.API.ChatData.history==accepted)
local frame=c_fr:FindFirstChild("ArcsenWelcome")
check("welcome renders outside chat history and appears locally",frame and frame.Visible and frame:FindFirstChild("Greeting").Text=="Afternoon, White")
check("Welcome frame and both labels use ZIndex 1 and follow the chat scroller as siblings",
    frame.ZIndex==1 and frame:FindFirstChild("Greeting").ZIndex==1
    and frame:FindFirstChild("WelcomePrompt").ZIndex==1 and frame.Parent==c_scr.Parent
    and table.find(c_fr:GetChildren(),frame)>table.find(c_fr:GetChildren(),c_scr))
loc.API.ActiveChatID="history"
w.refreshWelcome()
check("opening existing History switches to conversation view",not frame.Visible and loc.API.ChatData.history==accepted)
w.startWelcome()
check("welcome resets default view on reopening",frame.Visible and not loc.API.ActiveChatID)

do
    check("local greeting pools include 38 distinct pairs", (function()
        local pairsSeen={}
        for _,hour in ipairs({2,8,14,19}) do
            for index=1,17 do
                local pair=w.chooseWelcome(hour,nil,function() return index end)
                pairsSeen[pair[1].."|"..pair[2]]=true
            end
        end
        local total=0 for _ in pairs(pairsSeen) do total+=1 end
        return total==38
    end)())
    local first=w.chooseWelcome(8,nil,function() return 1 end)
    local nextChoice=w.chooseWelcome(8,first,function() return 1 end)
    check("the next Welcome cannot repeat the greeting or subtitle",first[1]~=nextChoice[1] and first[2]~=nextChoice[2])
    local default=w.personalDefaults()
    local migrated=w.personalize({WelcomePrompt=default.WelcomePrompt})
    local custom=w.personalize({WelcomePrompt=default.WelcomePrompt,WelcomePromptCustom=true,
        DynamicGreeting=false,DynamicSubtitle=false,WelcomeAnimation=false,WelcomeAnimationStyle="Fade In"})
    check("legacy default subtitle is dynamic while explicit identical wording remains custom",not migrated.WelcomePromptCustom and custom.WelcomePromptCustom)
    assert(w.write(w.personalPath,custom,16000))
    local roundtrip=w.personalize(w.read(w.personalPath,16000))
    check("Welcome serialization preserves saved settings and defaults",roundtrip.WelcomePromptCustom and not roundtrip.DynamicGreeting
        and not roundtrip.DynamicSubtitle and not roundtrip.WelcomeAnimation and roundtrip.WelcomeAnimationStyle=="Fade In"
        and default.DynamicGreeting and default.DynamicSubtitle and default.WelcomeAnimation and default.WelcomeAnimationStyle=="Smooth Reveal")
    w.personal=w.personalize({UserNickname="<b>ไวท์ 🧑‍💻</b>",WelcomePrompt="<i>สวัสดี</i>",WelcomePromptCustom=true})
    local greeting=frame:FindFirstChild("Greeting")
    local caption=frame:FindFirstChild("WelcomePrompt")
    w.startWelcome()
    check("nickname and custom subtitle are escaped before RichText",greeting.Text:find("&lt;b&gt;",1,true)
        and not greeting.Text:find("<b>",1,true) and caption.Text:find("&lt;i&gt;",1,true)
        and utf8.len(greeting.Text))
    local title= greeting.Text
    local pending=taskCount()
    c_scr.Position=UDim2.fromOffset(0,105)
    c_scr.Size=UDim2.new(1,0,1,-105)
    c_box.Text="กำลังพิมพ์"
    check("viewport offset, sizing and typing leave the same greeting and animation",greeting.Text==title and frame.Position==c_scr.Position and taskCount()==pending)
    check("all eight Welcome animation styles release owned callbacks", (function()
        for _,style in ipairs(w.welcomeStyles) do
            w.personal.WelcomeAnimationStyle=style
            w.startWelcome()
            if style~="Instant" and style~="Random" and taskCount()==0 then return false end
            loc.API.ActiveChatID="history"
            w.refreshWelcome()
            if frame.Visible or taskCount()~=0 or greeting.MaxVisibleGraphemes~=-1 then return false end
        end
        return true
    end)())
    w.startWelcome()
    w.personal.WelcomeAnimation=false
    w.refreshWelcome(true)
    check("changing animation settings settles without choosing a new greeting",frame.Visible and taskCount()==0)
    loc.IsArcsenChatOpen=function() return false end
    w.startWelcome()
    check("closing Arcsen cancels animation and hides the welcome",not frame.Visible and taskCount()==0)
    loc.IsArcsenChatOpen=function() return true end
    w.personal.WelcomeAnimation=true
    w.personal.WelcomeAnimationStyle="Smooth Reveal"
    w.startWelcome()
    frame:Destroy()
    check("destroying Welcome releases scheduled work",taskCount()==0)
end
