
do
local controller=loc.ComposerLayout
local function check(label,result) assert(result,label); print("PASS",label) end
local strip=controller.measure(600,true,1200,true)
local empty=controller.measure(600,false,1200,true)
check("stable baseline subtracts 50, 5 and top attachment offset exactly once",strip.available==440 and strip.offset==105 and empty.available==545)
check("30% cap leaves at least 70% of the attachment-adjusted chat",strip.expansion==132 and strip.remaining==308
    and empty.expansion==163 and empty.remaining>=empty.available*0.70)
local tiny=controller.measure(54,true,150,true)
check("very small window produces nonnegative attachment and chat dimensions",tiny.input==50 and tiny.remaining==0 and tiny.attachment==0)
check("keyboard overlap uses the chat rectangle and avoids double deduction",controller.keyboardInset(100,360,600,0,Vector2.new(0,500),Vector2.new(360,300),Vector2.new(360,800),50)==200
    and controller.keyboardInset(100,360,400,0,Vector2.new(0,500),Vector2.new(360,300),Vector2.new(360,800),50)==0)
local screen=Vector2.new(360,600)
check("floating keyboard away from the composer does not shrink the chat",
    controller.keyboardInset(0,360,600,0,Vector2.new(20,130),Vector2.new(230,230),screen,74)==0)
check("a partial floating keyboard at the bottom gets bounded lift",
    controller.keyboardInset(0,360,600,0,Vector2.new(80,350),Vector2.new(200,250),screen,74)==180)
check("a full-width keyboard away from the screen bottom is not treated as docked",
    controller.keyboardInset(0,340,600,0,Vector2.new(0,50),Vector2.new(360,260),screen,74)==0)
check("keyboards outside the chat horizontally leave its height unchanged",
    controller.keyboardInset(0,140,600,0,Vector2.new(150,500),Vector2.new(200,100),screen,74)==0)
check("viewport already ending at docked keyboard stays at platform size",
    controller.keyboardInset(40,360,380,0,Vector2.new(0,420),Vector2.new(360,180),screen,74)==0)

end
do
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

end
