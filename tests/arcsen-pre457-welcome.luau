local w=loc.API.Workspace
local function check(title,result)
    assert(result,title)
    print("PASS",title)
end
w.personal={AINickname="Jimmy",UserNickname="White",WelcomePrompt="Ready to build?"}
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
loc.API.ActiveChatID="history"
w.refreshWelcome()
check("opening existing History switches to conversation view",not frame.Visible and loc.API.ChatData.history==accepted)
w.startWelcome()
check("welcome resets default view on reopening",frame.Visible and not loc.API.ActiveChatID)
