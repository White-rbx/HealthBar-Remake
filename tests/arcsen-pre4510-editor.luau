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
    return findAll(chat,function(item) return item:IsA("TextButton") and item.Text==caption end)[1]
end
local toggle=child(c_input,"ChatEdit")
check("original-sized Edit control is present alongside the composer",toggle and toggle.Size.X.Offset==40 and c_box.Size.X.Offset==-135)
local mixed="ไทย 😀\nEnglish <b>tag</b>"
c_box.Text=mixed
c_box.CursorPosition=8
c_box.SelectionStart=1
toggle.InputBegan:Fire()
c_box.CursorPosition=-1
c_box.SelectionStart=-1
toggle.Activated:Fire()
check("Edit opens compact menu without provider or clipboard actions",child(chat,"ComposerEditMenu") and not clipboardWritten and clipboardReads==0)
button("Copy").Activated:Fire()
check("copy uses the captured Unicode selection after focus loss",clipboardWritten=="ไทย" and clipboardReads==0)
button("Bold [×]").Activated:Fire()
button("Italic [×]").Activated:Fire()
button("Underline [×]").Activated:Fire()
local styled=editor.submitted(c_box.Text)
local output=model.render(mixed,styled,false)
check("Bold Italic and Underline combine with escaped literal markup",output:find("<b><i><u>ไทย</u></i></b>",1,true) and output:find("&lt;b&gt;tag",1,true))
button("Bold [✓]").Activated:Fire()
check("toggling Bold off leaves Italic and Underline intact",model.render(mixed,editor.submitted(mixed),false):find("<i><u>ไทย</u></i>",1,true))
button("Heading1 [×]").Activated:Fire()
check("Heading1 applies to the paragraph",model.render(mixed,editor.submitted(mixed),true):find("^# "))
button("Heading2 [×]").Activated:Fire()
check("Heading2 replaces Heading1",not button("Heading1 [✓]") and button("Heading2 [✓]"))
button("Heading3 [×]").Activated:Fire()
check("Heading3 is exclusive and semantic in provider text",model.render(mixed,editor.submitted(mixed),true):find("^### "))
local message={role="user",richText=true,text=mixed,inputFormats=editor.submitted(mixed)}
check("provider output uses semantic text and preserves editable source",api.ComposeUserContent(message):find("^### ") and message.text==mixed)
local remembered=editor.snapshot()
editor.reset("saved message",{{1,6,1}})
editor.reset(mixed,remembered.runs,remembered.pending,remembered.cursor,remembered.anchor)
check("editor snapshot restores original draft styles and selection",editor.submitted(mixed) and editor.snapshot().runs[1][3]==remembered.runs[1][3])
c_box.CursorPosition=#c_box.Text+1
c_box.SelectionStart=-1
toggle.Activated:Fire()
button("Copy").Activated:Fire()
check("copy without selection copies entire source",clipboardWritten==mixed)
editor.close()
local a,b=model.range("A😀B",6,2)
check("reverse selection handles UTF-8 byte positions",a==2 and b==6)
editor.reset("A😀B")
c_box.CursorPosition=6
c_box.SelectionStart=2
toggle.Activated:Fire()
clipboardValue="ไทย\n👋"
button("Paste").Activated:Fire()
check("explicit paste replaces selected emoji and restores cursor",clipboardReads==1 and c_box.Text=="Aไทย\n👋B"
    and c_box.CursorPosition==#"Aไทย\n👋"+1 and not child(chat,"ComposerEditMenu"))
editor.reset("")
toggle.Activated:Fire()
button("Bold [×]").Activated:Fire()
editor.close()
c_box.Text="ใหม่"
check("formatting at an empty caret applies to subsequently typed text",model.render(c_box.Text,editor.submitted(c_box.Text),false)=="<b>ใหม่</b>")
api.ChatPreferences.UserRichText=false
toggle.Activated:Fire()
check("RichText off keeps the provider source plain and indicates unavailable controls",not editor.submitted(c_box.Text)
    and not model.messageRuns({role="user",text="x",richText=false,inputFormats={{1,2,1}}}))
clipboardReaderAvailable=false
button("Paste").Activated:Fire()
check("clipboard fallback keeps input and points to native Paste",lastToast:find("Paste",1,true) and c_box.Text=="ใหม่" and not child(chat,"ComposerEditMenu"))
check("invalid and overlapping persisted ranges are rejected",not model.valid("😀ab",{{2,6,1}})
    and not model.valid("abc",{{1,3,1},{2,4,2}}))
editor.reset()
check("new empty session clears temporary styles",c_box.Text=="" and not editor.snapshot().pending)
