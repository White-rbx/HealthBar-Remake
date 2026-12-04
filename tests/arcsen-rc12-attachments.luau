do
    local api=loc.API
    local files=api.AttachmentFiles
    assert(files.path("",true)=="")
    assert(files.path("docs\\.\\note.txt",false)=="docs/note.txt")
    local startReads=0
    local function verify(label,ok) assert(ok,label); print("PASS",label) end
    local root=files.list("")
    verify("root uses only listfiles on an empty Workspace path and sorts folders first",
        listing[1]=="" and #listing==1 and root[1].name=="docs" and root[2].name=="empty")
    verify("protected directories, traversal and nonchildren are filtered from listing",
        #root==7)
    local docs=assert(files.list("docs"))
    assert(docs[1].path=="docs/note.txt" and docs[2].path=="docs/Z.txt")
    verify("relative leaf directory results normalize under their parent and empty folders load",
        #docs==2 and #files.list("empty")==0)
    local entries,reason,limited=files.list("large")
    verify("large directory metadata is bounded at 1,500 entries",#entries==1500 and limited and not reason)
    local before=#listing
    local result=files.list("docs",function() return false end)
    verify("stale directory owners never invoke the host listing",result==nil and #listing==before)
    local saved=listfiles
    listfiles=nil
    local unavailable,why=files.list("")
    verify("listing unavailable has a Manual Path fallback",not unavailable and why:find("Manual Path",1,true))
    listfiles=saved
    local missing,denied=files.list("not-a-folder")
    verify("an inaccessible folder retains a readable error without scanning a broader path",not missing and denied:find("access denied",1,true))
    for _,path in ipairs({"../outside.txt","/outside.txt","C:\\outside.txt","docs/../note.txt","ExperienceSettings/Arcsen/Memory.json",
        "ExperienceSettings/Settings.json","docs/.env.txt","docs/SAVELOGIN.JSON"}) do
        assert(not api.AddSingleInputFile(path,true),path)
    end
    verify("protected and escaping paths never reach host reads",reads==startReads)
    local oldOwner=api.PendingInputFiles
    listfiles=nil
    assert(api.AddInputFile("docs/note.txt;\n root.txt"))
    listfiles=saved
    verify("Manual Path can attach multiple paths without listing and uses the same ingestion validation",
        #oldOwner==2 and oldOwner[1].path=="docs/note.txt" and oldOwner[2].content=="ไทย")
    assert(not api.AddSingleInputFile("docs\\./note.txt",true))
    local count=reads
    assert(not api.AddSingleInputFile("bad.png",true,true) and reads==count+1)
    assert(not api.AddSingleInputFile("huge.pdf",true,true))
    assert(not api.AddSingleInputFile("docs/credential-content.txt",true,true))
    assert(not api.AddSingleInputFile("missing.txt",true,true))
    verify("exact attach rejects duplicate, invalid signature, oversized, deleted and credential-bearing files",#oldOwner==2)
    assert(api.AddSingleInputFile("docs/Z.txt",true,true))
    before=reads
    verify("remaining capacity is shared with manual attachments",not api.AddSingleInputFile("another.txt",true,true) and #oldOwner==3 and reads==before)

    api.PendingInputFiles={{name="existing.txt",path="existing.txt"}}
    before=reads
    local listBefore=#listing
    api.AttachmentPicker.open()
    runTasks()
    local function opened()
        local viewport=assert(chat:FindFirstChild("AttachmentPickerViewport"))
        return assert(viewport:FindFirstChild("AttachmentFileList")),viewport
    end
    local panel,viewport=opened()
    local function click(name)
        local hits=findAll(panel,function(item) return item:IsA("TextButton") and item.Name==name end)
        assert(hits[1],name).Activated:Fire()
        runTasks()
    end
    local function rowCount()
        return #findAll(panel:FindFirstChild("FileRows"),function(item) return item:IsA("TextButton") end)
    end
    verify("picker mounts at Workspace without reading files or charging quota",
        listing[listBefore+1]=="" and panel:FindFirstChild("Workspace") and reads==before and #api.AttachmentUsageTimes==0)
    viewport.AbsoluteSize=Vector2.new(290,240)
    assert(viewport.ScrollingEnabled and panel.Size.Y.Offset==350 and viewport.CanvasSize.Y.Offset==350)
    viewport.AbsoluteSize=Vector2.new(640,480)
    verify("short viewports can scroll to the confirmation actions and tall viewports fill the chat",
        not viewport.ScrollingEnabled and panel.Size.Y.Scale==1 and viewport.CanvasSize.Y.Offset==0)
    local search=panel:FindFirstChild("AttachmentSearch")
    search.Text="ROOT"
    runTasks()
    verify("folder search is case-insensitive, local and does not re-list Workspace",rowCount()==1 and #listing==listBefore+1)
    search.Text=""
    runTasks()
    click("All")
    verify("Text filter leaves folder navigation available and hides image and PDF entries",
        findAll(panel:FindFirstChild("FileRows"),function(node) return node.Name=="docs" end)[1]
        and #findAll(panel:FindFirstChild("FileRows"),function(node) return node.Name=="bad.png" end)==0)
    click("docs")
    click("note.txt")
    click("Back")
    click("root.txt")
    click("another.txt")
    assert(reads==before)
    local selected=panel:FindFirstChild("SelectedFiles")
    assert(#findAll(selected,function(node) return node:IsA("TextButton") and node.Visible and node.Text:find("×",1,true) end)==2)
    verify("selection spans folders while keeping the shared capacity and delaying reads",#api.PendingInputFiles==1)
    local remove=assert(findAll(selected,function(node)
        return node:IsA("TextButton") and node.Text:find("docs/note.txt",1,true)
    end)[1])
    remove.Activated:Fire()
    runTasks()
    verify("deselecting a file releases one selection slot without removing pending files",
        #findAll(selected,function(node) return node:IsA("TextButton") and node.Visible and node.Text:find("×",1,true) end)==1
        and #api.PendingInputFiles==1)
    local refreshBefore=#listing
    click("Refresh")
    verify("Refresh lists only the current folder and retains its selection",#listing==refreshBefore+1 and listing[#listing]=="")
    click("Cancel")
    verify("Cancel releases the picker without deleting pending attachments",not panel.Parent and #api.PendingInputFiles==1)
    api.AttachmentPicker.open(); runTasks()
    panel=opened()
    click("large")
    verify("large browser folders render one bounded page",rowCount()==16)
    click("Next")
    verify("changing page keeps the live row count bounded",rowCount()==16)
    click("Workspace")
    click("root.txt")
    click("Attach")
    verify("explicit Attach updates the same pending array without making a provider request",
        reads==before+1 and #api.PendingInputFiles==2 and not panel.Parent and #api.AttachmentUsageTimes==0)
    local prior=api.PendingInputFiles
    api.AttachmentPicker.open(); runTasks()
    panel=opened()
    click("docs")
    click("note.txt")
    api.ActiveChatID="other"
    click("Attach")
    verify("stale picker cannot attach to a different chat even if a callback arrives late",
        #prior==2 and reads==before+1)
    api.AttachmentPicker.close()
    api.ActiveChatID="main"
    local hook
    listfiles=function(path)
        local rows=saved(path)
        if hook then hook(path) end
        return rows
    end
    api.AttachmentPicker.open(); runTasks()
    panel=opened()
    hook=function(path)
        if path=="large" then
            click("Workspace")
        end
    end
    click("large")
    verify("a newer navigation replaces a stale in-flight listing",
        listing[#listing]=="" and rowCount()==7)
    api.AttachmentPicker.close()
    listfiles=saved
end
