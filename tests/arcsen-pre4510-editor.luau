local api=loc.API
local editor=api.ComposerEditor
local model=api.InputFormatting
local function check(name,result)
    assert(result,name)
    print("PASS",name)
end
local function child(root,name)
    return findAll(root,function(item) return item.Name==name end)[1]
end
local function button(caption)
    return findAll(chat,function(item) return item:IsA("TextButton") and item.Name==caption end)[1]
end
local function state(name)
    return child(button(name),"State"):GetAttribute("FormattingState")
end
local function selectInput(cursor,anchor)
    c_box._focused=true
    c_box.CursorPosition=cursor
    c_box.SelectionStart=anchor
    runTasks()
end
local function blur()
    c_box._focused=false
    c_box.CursorPosition=-1
    c_box.SelectionStart=-1
    c_box.FocusLost:Fire()
    runTasks()
end
local toggle=child(c_input,"ChatEdit")
check("original-sized Edit control is present alongside the composer",toggle and toggle.Size.X.Offset==40)
local mixed="ไทย 😀\nEnglish <b>tag</b>"
c_box.Text=mixed
selectInput(#"ไทย"+1,1)
toggle.InputBegan:Fire()
blur()
toggle.Activated:Fire()
check("Edit opens compact menu without provider or clipboard actions",child(chat,"ComposerEditMenu") and not clipboardWritten and clipboardReads==0)
button("Copy").Activated:Fire()
check("copy uses the captured Unicode selection after focus loss",clipboardWritten=="ไทย" and clipboardReads==0)
button("Bold").Activated:Fire()
button("Italic").Activated:Fire()
button("Underline").Activated:Fire()
local styled=editor.submitted(c_box.Text)
local output=model.render(mixed,styled,false)
check("Bold Italic and Underline combine with escaped literal markup",output:find("<b><i><u>ไทย</u></i></b>",1,true) and output:find("&lt;b&gt;tag",1,true))
button("Bold").Activated:Fire()
check("toggling Bold off leaves Italic and Underline intact",model.render(mixed,editor.submitted(mixed),false):find("<i><u>ไทย</u></i>",1,true))
button("Heading1").Activated:Fire()
check("Heading1 applies to the paragraph",model.render(mixed,editor.submitted(mixed),true):find("^# "))
button("Heading2").Activated:Fire()
check("Heading2 replaces Heading1",state("Heading1")=="off" and state("Heading2")=="on")
button("Heading3").Activated:Fire()
check("Heading3 is exclusive and semantic in provider text",model.render(mixed,editor.submitted(mixed),true):find("^### "))
local message={role="user",richText=true,text=mixed,inputFormats=editor.submitted(mixed)}
check("provider output uses semantic text and preserves editable source",api.ComposeUserContent(message):find("^### ") and message.text==mixed)
local remembered=editor.snapshot()
editor.reset("saved message",{{1,6,1}})
editor.reset(mixed,remembered.runs,remembered.pending,remembered.cursor,remembered.anchor)
check("editor snapshot restores original draft styles and selection",editor.submitted(mixed) and editor.snapshot().runs[1][3]==remembered.runs[1][3])
selectInput(#c_box.Text+1,-1)
button("Copy").Activated:Fire()
check("copy without selection copies entire source",clipboardWritten==mixed)
editor.close()
local a,b=model.range("A😀B",6,2)
check("reverse selection handles UTF-8 byte positions",a==2 and b==6)
editor.reset("A😀B")
selectInput(6,2)
toggle.Activated:Fire()
clipboardValue="ไทย\n👋"
button("Paste").Activated:Fire()
check("explicit paste replaces selected emoji and restores cursor",clipboardReads==1 and c_box.Text=="Aไทย\n👋B"
    and c_box.CursorPosition==#"Aไทย\n👋"+1 and child(chat,"ComposerEditMenu"))
editor.reset("")
button("Bold").Activated:Fire()
editor.close()
c_box.Text="ใหม่"
check("formatting at an empty caret applies to subsequently typed text",model.render(c_box.Text,editor.submitted(c_box.Text),false)=="<b>ใหม่</b>")
api.ChatPreferences.UserRichText=false
toggle.Activated:Fire()
check("RichText off keeps the provider source plain and indicates unavailable controls",not editor.submitted(c_box.Text)
    and state("Bold")=="unavailable" and not model.messageRuns({role="user",text="x",richText=false,inputFormats={{1,2,1}}}))
clipboardReaderAvailable=false
button("Paste").Activated:Fire()
check("clipboard fallback keeps input and points to native Paste",lastToast:find("Paste",1,true) and c_box.Text=="ใหม่" and child(chat,"ComposerEditMenu"))
check("invalid and overlapping persisted ranges are rejected",not model.valid("😀ab",{{2,6,1}})
    and not model.valid("abc",{{1,3,1},{2,4,2}}))
editor.reset()
check("new empty session clears temporary styles",c_box.Text=="" and not editor.snapshot().pending)
local openPanel=child(chat,"ComposerEditMenu")
local glyph=child(toggle,"EditIcon")
check("Edit has the inset border and an explicitly centered noninteractive 18 px icon",
    toggle.Size.Y.Offset==40 and toggle.BorderMode==Enum.BorderMode.Inset and toggle.BorderSizePixel==4
    and glyph.Size.X.Offset==18 and glyph.Size.Y.Offset==18 and glyph.Position.X.Scale==0.5
    and glyph.AnchorPoint.Y==0.5 and glyph.Interactable==false)
check("Send, Edit and More occupy consecutive slots in that order",
    c_b_send.Position.X.Offset+45==toggle.Position.X.Offset and toggle.Position.X.Offset+45==c_b_more.Position.X.Offset)
check("panel is direct, follows the chat and composer siblings, and has no fullscreen overlay",
    openPanel.Parent==chat and table.find(chat:GetChildren(),openPanel)>table.find(chat:GetChildren(),c_input)
    and table.find(chat:GetChildren(),openPanel)>table.find(chat:GetChildren(),c_fr)
    and not child(chat,"ComposerEditOverlay"))
check("panel, categories, controls and preview use ZIndex 1",
    openPanel.ZIndex==1 and #findAll(openPanel,function(object) return object:IsA("GuiObject") and object.ZIndex~=1 end)==0)
local bold=button("Bold")
check("category and formatting titles align left with the state in a separate right-hand control",
    child(openPanel,"Category").TextXAlignment==Enum.TextXAlignment.Left
    and child(bold,"Title").Text=="Bold" and child(bold,"Title").TextXAlignment==Enum.TextXAlignment.Left
    and child(bold,"RowIcon").Position.X.Offset<child(bold,"Title").Position.X.Offset
    and child(bold,"State").Position.X.Scale==1)
local bubble=child(openPanel,"ChatBoxPreview")
local messageView=child(bubble,"Message")
check("empty input shows a small passive sent-message preview outside CurrentChat",
    bubble.Size.Y.Offset==78 and messageView.Text=="Aa" and messageView.Interactable==false
    and messageView.BorderMode==Enum.BorderMode.Inset and not bubble:IsDescendantOf(c_scr))
api.ChatPreferences.UserRichText=true
api.ChatPreferences.UserColor={44,142,206}
editor.reset("ไทย é 😀\n<b>end</b>",{{1,#"ไทย"+1,1}})
selectInput(#"ไทย"+1,1)
check("forward selection while panel is already open updates the separate state icon",state("Bold")=="on")
selectInput(1,#"ไทย é"+1)
check("reverse mixed selection reports an indeterminate state without changing input",
    state("Bold")=="mixed" and child(bold,"State").Text=="◐" and c_box.Text=="ไทย é 😀\n<b>end</b>")
bold.InputBegan:Fire()
-- Focus changes may clear the anchor before clearing the cursor.
c_box.SelectionStart=-1
blur()
bold.Activated:Fire()
check("toolbar focus loss preserves reverse selection and formats its Thai and combining text",
    model.render(c_box.Text,editor.submitted(c_box.Text),false):find("<b>ไทย é</b>",1,true)
    and c_box.CursorPosition==1 and c_box.SelectionStart==#"ไทย é"+1)
check("passive preview reuses the user color and escapes input markup",
    messageView.TextColor3[2]==142 and messageView.Text:find("&lt;b&gt;end",1,true))
selectInput(#c_box.Text+1,-1)
check("intentional collapsed native selection replaces the cache while the panel is open",
    state("Bold")=="off" and editor.snapshot().anchor==-1)
local long=string.rep("ไทย é 😀\n",130)
c_box.Text=long
selectInput(#long+1,-1)
check("typing keeps the panel mounted and bounds the Unicode preview",
    child(chat,"ComposerEditMenu")==openPanel and utf8.len(messageView.Text) and #messageView.Text<#long
    and #findAll(openPanel,function(item) return item:IsA("TextLabel") and item.Text=="ChatBox Preview (excerpt)" end)==1)
local oldWidth=openPanel.Size.X.Offset
chat.AbsoluteSize=Vector2.new(260,420)
loc.ComposerLayout.more(true)
check("More coexists with the panel without covering it on a narrow chat",
    openPanel.Parent==chat and openPanel.Size.X.Offset<=oldWidth and c_options.Visible
    and openPanel.Position.Y.Offset-openPanel.Size.Y.Offset>=c_options.Position.Y.Offset+c_options.Size.Y.Offset+5)
loc.ComposerLayout.more(false)
local previousY=openPanel.Position.Y.Offset
api.PendingInputFiles={{name="fixture"}}
loc.ComposerLayout.apply()
check("attachments and resizing preserve the panel and composer source",
    openPanel.Parent==chat and c_attach.Visible and openPanel.Position.Y.Offset~=previousY and c_box.Text==long)
local service=s.UserInputService
service.focused=c_box
service.OnScreenKeyboardPosition=Vector2.new(60,260)
service.OnScreenKeyboardSize=Vector2.new(195,150)
service.OnScreenKeyboardVisible=true
previousY=openPanel.Position.Y.Offset
loc.ComposerLayout.apply()
check("keyboard updates reposition the same panel",openPanel.Parent==chat and openPanel.Position.Y.Offset<previousY)
chat.AbsoluteSize=Vector2.new(260,40)
loc.ComposerLayout.apply()
check("short viewport hides but does not destroy the panel",not openPanel.Visible and openPanel.Parent==chat)
service.OnScreenKeyboardVisible=false
chat.AbsoluteSize=Vector2.new(360,600)
loc.ComposerLayout.apply()
check("panel is visible again and the textbox persists after keyboard and viewport recovery",
    openPanel.Visible and openPanel.Parent==chat and c_box.Name=="TextBox" and c_box.Text==long)
editor.reset("History message",{{1,8,2}})
check("context reset refreshes the same panel with the new source and styles",
    openPanel.Parent==chat and editor.snapshot().anchor==-1
    and messageView.Text:find("<i>History</i>",1,true) and not messageView.Text:find("ไทย",1,true))
local nativeGraphemes=utf8.graphemes
utf8.graphemes=function(text)
    assert(text=="XéZ")
    return coroutine.wrap(function()
        coroutine.yield(1,1)
        coroutine.yield(2,4)
        coroutine.yield(5,5)
    end)
end
local clusterStart,clusterEnd=model.range("XéZ",3,5)
utf8.graphemes=nativeGraphemes
check("the production range model expands a byte selection to the full reported grapheme",
    clusterStart==2 and clusterEnd==5)
editor.reset("hello")
selectInput(6,1)
blur()
local oldFocus=methods.CaptureFocus
methods.CaptureFocus=function() error("IME rejected selection") end
bold.Activated:Fire()
methods.CaptureFocus=oldFocus
check("formatting remains applied if the native IME cannot restore focus or selection",
    editor.submitted("hello")[1][3]==1 and openPanel.Parent==chat)
api.PolicyReadOnly=true
c_input.Visible=false
runTasks()
clipboardWritten=nil
button("Copy").Activated:Fire()
check("read-only policy suppresses the panel and clipboard actions",
    not openPanel.Visible and clipboardWritten==nil)
api.PolicyReadOnly=false
c_input.Visible=true
runTasks()
button("Close").Activated:Fire()
check("Close explicitly disposes of the panel and its controls",not editor.isOpen() and openPanel._dead and bold._dead)
toggle.Activated:Fire()
toggle.Activated:Fire()
check("pressing Edit again is an explicit close",not editor.isOpen())
toggle.Activated:Fire()
gpt.Position=UDim2.fromOffset(-10,0)
check("closing the Arcsen window disposes of the editor through the real position handler",not editor.isOpen())
gpt.Position=UDim2.fromOffset(0,0)
check("opening Arcsen does not automatically reopen the editor",not editor.isOpen())
do
    local layout=loc.ComposerLayout
    local pendingAttachments=api.PendingInputFiles
    api.PendingInputFiles={}
    local parent=Instance.new("Frame")
    local outer=Instance.new("UIScale")
    local inner=Instance.new("UIScale")
    chat.Parent=parent
    outer.Parent=parent
    inner.Parent=chat
    inner.Scale=1
    local function viewport(w,h,scale)
        outer.Scale=scale
        chat.AbsoluteSize=Vector2.new(w*scale*inner.Scale,h*scale*inner.Scale)
        runTasks()
    end
    editor.reset("formatted draft",{{1,10,1}},nil,5,2)
    local draft=editor.snapshot()
    viewport(360,600,1)
    toggle.Activated:Fire()
    local menu=assert(chat:FindFirstChild("ComposerEditMenu"))
    local function anchored()
        local scale=api.LayoutUnits.scale(chat)
        local top=chat.AbsoluteSize.Y/scale+c_input.Position.Y.Offset
        return menu.AnchorPoint.X==0 and menu.AnchorPoint.Y==1
            and math.abs(top-menu.Position.Y.Offset-4)<0.001
            and menu.Position.Y.Offset-menu.Size.Y.Offset>=math.max(5,c_scr.Position.Y.Offset)
            and menu.Position.X.Offset>=5 and menu.Position.X.Offset+menu.Size.X.Offset<=chat.AbsoluteSize.X/scale-5.0
    end
    check("My Input stays four layout units above composer at scale 1",anchored() and menu.Visible)
    for _,scale in ipairs({0.5,0.75,1.25,1}) do
        viewport(360,600,scale)
        check("open My Input anchors after live scale change to "..scale,
            anchored() and menu==chat:FindFirstChild("ComposerEditMenu"))
    end
    inner.Scale=0.8
    viewport(400,620,0.75)
    check("nested scale uses both ancestor and local factors",
        math.abs(api.LayoutUnits.scale(chat)-0.6)<0.001 and anchored() and math.abs(menu.Position.X.Offset-163)<0.001)
    chat.AbsolutePosition=Vector2.new(20,30)
    viewport(620,340,0.75)
    check("window movement and landscape resize remain contained",anchored())
    layout.more(true)
    local optionsLeft=chat.AbsoluteSize.X/api.LayoutUnits.scale(chat)+c_options.Position.X.Offset
    check("wide Options and My Input have a five-unit horizontal gap",
        c_options.Visible and math.abs(optionsLeft-menu.Position.X.Offset-menu.Size.X.Offset-5)<0.001 and anchored())
    viewport(220,450,0.75)
    local optionsBottom=c_options.Position.Y.Offset+c_options.Size.Y.Offset
    check("narrow windows stack both visible menus without overlap",
        c_options.Visible and menu.Visible and menu.Position.Y.Offset-menu.Size.Y.Offset>=optionsBottom+5 and anchored())
    viewport(220,145,0.75)
    check("short compact view keeps My Input usable when there is no room for two menus",
        menu.Visible and not c_options.Visible and anchored())
    editor.close()
    check("closing My Input restores Options in the short compact view",c_options.Visible)
    layout.more(false)
    viewport(360,600,1)
    toggle.Activated:Fire()
    menu=assert(chat:FindFirstChild("ComposerEditMenu"))
    api.PendingInputFiles={{path="fixture.png"}}
    layout.apply()
    check("pending attachment strip changes the available menu height but keeps its anchor",
        anchored() and c_scr.Position.Y.Offset==105)
    local input=s.UserInputService
    input.GetFocusedTextBox=function() return c_box end
    input.OnScreenKeyboardVisible=true
    input.OnScreenKeyboardPosition=Vector2.new(0,330)
    input.OnScreenKeyboardSize=Vector2.new(360,270)
    input:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Fire()
    runTasks()
    check("keyboard invalidation moves My Input with the composer",
        anchored() and c_input.Position.Y.Offset < -c_input.Size.Y.Offset)
    input.OnScreenKeyboardVisible=false
    input:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Fire()
    runTasks()
    local after=editor.snapshot()
    check("repositioning preserves the draft, formatting, cursor and selection",
        c_box.Text=="formatted draft" and after.runs[1][3]==draft.runs[1][3]
        and after.cursor==draft.cursor and after.anchor==draft.anchor and anchored())
    editor.reset("one\ntwo\nthree\nfour")
    runTasks()
    check("composer auto-resize also moves My Input without rebuilding it",
        c_input.Size.Y.Offset>50 and anchored() and menu==chat:FindFirstChild("ComposerEditMenu"))
    api.PendingInputFiles=pendingAttachments
    editor.close()
    chat.Parent=nil
    inner:Destroy()
    parent:Destroy()
end
toggle.Activated:Fire()
local focusSubscriptions=c_box.Focused
c_box:Destroy()
check("destroying the TextBox disposes of the editor and cancels its focus subscription",
    not editor.isOpen() and focusSubscriptions:Count()==0)

do
    local api=loc.API
    local previousPending,previousChats,previousID=api.PendingInputFiles,api.ChatData,api.ActiveChatID
    local pending={{path="note.txt"}}
    local messages={{role="user",text="saved conversation"}}
    local draft={DraftSaved=true,DraftText="saved draft",Messages=messages,ResponseVariants={fixture=true}}
    api.PendingInputFiles=pending
    api.ActiveChatID="clear-fixture"
    api.ChatData={["clear-fixture"]=draft}
    api.ChatPreferences.UserRichText=true
    c_box.TextEditable=true
    editor.reset("styled unsent input",{{1,7,1}},nil,4,2)
    if not editor.isOpen() then toggle.Activated:Fire() end
    local clear=assert(button("Clear Input"))
    clear.Activated:Fire()
    local snapshot=editor.snapshot()
    check("Clear Input in My Input clears unsent text and marks while retaining attachments, draft and history",
        c_box.Text=="" and (not snapshot.runs or #snapshot.runs==0)
        and api.PendingInputFiles==pending and #pending==1 and api.ActiveChatID=="clear-fixture"
        and draft.DraftSaved and draft.DraftText=="saved draft" and draft.Messages==messages and draft.ResponseVariants.fixture)
    api.PendingInputFiles,api.ChatData,api.ActiveChatID=previousPending,previousChats,previousID
end
