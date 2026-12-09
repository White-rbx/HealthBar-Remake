local function check(name,value)
    assert(value,name)
    print("PASS",name)
end
local w=loc.API.Workspace
check("English and Thai title matching",w.titleMatches({Title="My English chat"},"english") and w.titleMatches({Title="คุยเรื่องคณิตศาสตร์"},"คณิต") and not w.titleMatches({Title="Chat"},"other"))
local files={{path="fixture/a",name="a",kind="text",content="local fixture"}}
local draft={IsDraft=true,Title="Draft",Messages={}}
loc.API.ChatData.draft=draft
loc.API.ActiveChatID="draft"
check("draft remains provisional after Send",w.recordSubmission(draft,{role="user",text="first",WorkspaceID="message",attachments=files,attachmentQuotaCharged=true},files) and draft.IsDraft and not draft.Tab)
check("no assistant means no promotion",not w.promoteDraft("draft",draft) and not draft.Tab)
local msg=draft.Messages[1]
msg.WorkspaceID="message"
draft.Busy=true
draft.RequestGenerationId=2
loc.API.FailGeneration("draft",2,1,"simulated failure")
check("failed request preserves the sent turn and files for manual Retry",msg.canRetry and c_box.Text=="" and draft.Messages[1].attachments[1].content=="local fixture")
check("retry avoids recharging the same attachments",w.sameDraftAttachments(msg,files))
check("resubmit replaces first message",not w.recordSubmission(draft,{role="user",text="edited"},files) and #draft.Messages==1 and draft.Messages[1].WorkspaceID=="message")
draft.Busy=true
draft.RequestGenerationId=8
draft.RequestMeta={UserIndex=1}
check("cancel provisional request",loc.API.CancelGeneration("draft",8) and not draft.Busy and draft.IsDraft and draft.Messages[1].canRetry and c_box.Text=="")
draft.Messages[2]={role="assistant",text="successful"}
check("successful draft promotes once",w.promoteDraft("draft",draft) and not draft.IsDraft and draft.Tab and not w.promoteDraft("draft",draft))
check("selected tab follows promotion",w.selectedTab==draft.Tab and draft.Tab:FindFirstChildOfClass("UIScale").Scale==1)
local other={Title="Other",Messages={}}
loc.API.ChatData.other=other
other.Tab=addchat(nil,other.Title,"other")
w.syncTabs("other")
check("selection changes old and new tab together",draft.Tab:FindFirstChildOfClass("UIScale").Scale==0.8 and other.Tab:FindFirstChildOfClass("UIScale").Scale==1)
local restored={IsDraft=true,Messages={{role="user",text="restored",attachments=files}}}
w.restoreDraft("different",restored)
check("inactive restored draft can retry without replacing active composer",restored.DraftText=="restored" and restored.Messages[1].canRetry and c_box.Text=="")
