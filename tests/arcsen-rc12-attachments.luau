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
        #root==8)
    local docs=assert(files.list("docs"))
    assert(docs[1].path=="docs/note.txt" and docs[2].path=="docs/Z.txt")
    verify("relative leaf directory results normalize under their parent and empty folders load",
        #docs==2 and #files.list("empty")==0)
    local entries,reason,limited=files.list("large",nil,1500)
    verify("legacy directory metadata honors its 1,500-entry budget",#entries==1500 and limited and not reason)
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
    assert(not api.AddSingleInputFile("docs/report.txt",true,true))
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
        local hits=findAll(panel,function(item)
            if not item:IsA("TextButton") then return false end
            local title=item.Name=="FileRow" and item:FindFirstChild("Title")
            return item.Name==name or (title and title.Text==name)
        end)
        assert(hits[1],name).Activated:Fire()
        runTasks()
    end
    local function rowCount()
        return #findAll(panel:FindFirstChild("FileRows"),function(item) return item:IsA("TextButton") end)
    end
    verify("picker mounts at Workspace without reading files or charging quota",
        listing[listBefore+1]=="" and panel:FindFirstChild("Workspace") and reads==before and #api.AttachmentUsageTimes==0)
    viewport.AbsoluteSize=Vector2.new(290,240)
    assert(viewport.ScrollingEnabled and panel.Size.Y.Offset==303 and viewport.CanvasSize.Y.Offset==303)
    viewport.AbsoluteSize=Vector2.new(640,480)
    verify("short viewports can scroll to the confirmation actions and tall viewports fill the chat",
        not viewport.ScrollingEnabled and panel.Size.Y.Scale==1 and viewport.CanvasSize.Y.Offset==0)
    local search=panel:FindFirstChild("SearchField"):FindFirstChild("AttachmentSearch")
    search.Text="ROOT"
    runTasks()
    verify("folder search is case-insensitive, local and does not re-list Workspace",rowCount()==1 and #listing==listBefore+1)
    search.Text=""
    runTasks()
    click("FileFilter")
    verify("Text filter leaves folder navigation available and hides image and PDF entries",
        findAll(panel:FindFirstChild("FileRows"),function(node) return node.Name=="Title" and node.Text=="docs" end)[1]
        and #findAll(panel:FindFirstChild("FileRows"),function(node) return node.Name=="Title" and node.Text=="bad.png" end)==0)
    click("docs")
    click("note.txt")
    click("Back")
    click("root.txt")
    click("another.txt")
    assert(reads==before)
    local selected=panel:FindFirstChild("SelectedFiles")
    assert(#findAll(selected,function(node) return node:IsA("TextButton") and node.Visible and node.Name:find("RemoveSelection",1,true) end)==2)
    verify("selection spans folders while keeping the shared capacity and delaying reads",#api.PendingInputFiles==1)
    local remove=assert(findAll(selected,function(node)
        return node:IsA("TextButton") and node:FindFirstChild("Title")
            and node:FindFirstChild("Title").Text=="docs/note.txt"
    end)[1])
    remove.Activated:Fire()
    runTasks()
    verify("deselecting a file releases one selection slot without removing pending files",
        #findAll(selected,function(node) return node:IsA("TextButton") and node.Visible and node.Name:find("RemoveSelection",1,true) end)==1
        and #api.PendingInputFiles==1)
    local refreshBefore=#listing
    click("Refresh")
    verify("Refresh lists only the current folder and retains its selection",#listing==refreshBefore+1 and listing[#listing]==""
        and selected:FindFirstChild("SelectedCount").Text=="Selected 1/2")
    click("Close")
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
        listing[#listing]=="" and rowCount()==8)
    api.AttachmentPicker.close()
    listfiles=saved
end

do
    local api=loc.API
    local files=api.AttachmentFiles
    local function verify(label,ok) assert(ok,label); print("PASS",label) end
    local function indexed(manifest)
        local byName={}
        for _,entry in ipairs(manifest) do byName[entry.name]=entry end
        return byName
    end
    local before=reads
    local manifest,_,incomplete=files.list("formats")
    local named=indexed(manifest)
    verify("mixed relative formats, separators, spaces, Unicode and sparse host results are enumerable",
        named["Source.LUA"].path=="formats/Source.LUA" and named[" space.txt"].path=="formats/ space.txt"
        and named["ชื่อ ภาษาไทย"].path=="formats/ชื่อ ภาษาไทย" and named["late entry"] and incomplete)
    verify("both case spellings are preserved in stable order",
        named.Case and named.case and table.find(manifest,named.Case)<table.find(manifest,named.case))
    verify("extensionless, unknown and uppercase filenames use presentation types without reading",
        named.README.kind=="other" and named["data.custom"].kind=="other" and named["Source.LUA"].kind=="code"
        and named["data.json"].kind=="data" and reads==before)
    verify("archives, audio and video remain discoverable and recognizable",
        named["archive.zip"].kind=="archive" and named["song.mp3"].kind=="audio" and named["clip.mp4"].kind=="video")
    verify("ordinary word prefixes are visible while sensitive names, keys and app storage stay protected",
        named["Tokenization.md"] and named["sessional-notes.txt"] and not named["auth.txt"] and not named["api.key"]
        and not named["example.pem"] and not api.AttachmentFiles.path("ExperienceSettings/Arcsen/config.json",false))
    local oldFolder=isfolder
    isfolder=function() error("metadata unavailable") end
    local limited,_,missingType=files.list("formats")
    verify("failed folder metadata keeps authorized entries visible and reports incompleteness",
        indexed(limited)["data.custom"] and indexed(limited)["song.mp3"] and missingType and reads==before)
    isfolder=oldFolder
    local complete,_,cutoff=files.list("large",nil,nil,true)
    verify("browser enumerates entries beyond 1,500 and keeps them sorted",
        not cutoff and #complete==1515 and complete[1501].name=="entry1501.txt")
    local capped,_,partial=files.list("huge")
    verify("extreme host results have an explicit incomplete status and a bounded manifest",#capped==12000 and partial)

    api.PendingInputFiles={}
    assert(api.AddInputFile("formats/data.custom;formats/README"))
    verify("Manual Path content validation attaches UTF-8 with unknown or missing extensions",
        #api.PendingInputFiles==2 and api.PendingInputFiles[1].content=="ข้อมูล"
        and api.PendingInputFiles[2].kind=="text" and #api.AttachmentUsageTimes==0)
    local no,reason=api.AddSingleInputFile("formats/archive.zip",true,true)
    verify("unsupported archive binary gets an explanation and does not enter the composer",
        not no and reason:find("Unsupported binary",1,true) and #api.PendingInputFiles==2)
    local _,invalid=api.AddSingleInputFile("formats/unreadable.bin",true,true)
    local _,signature=api.AddSingleInputFile("formats/plain.pdf",true,true)
    verify("invalid UTF-8 and a misleading PDF suffix are rejected with separate diagnostics",
        invalid:find("Unsupported binary",1,true) and signature:find("signature",1,true))
    local kind,mime=files.classify("image.unknown",data["formats/image.asset"])
    local d,p=files.classify("paper",data["formats/paper"])
    verify("supported image and PDF kinds are detected from content",
        kind=="image" and mime=="image/png" and d=="document" and p=="application/pdf")
    local t,_,shortened=files.classify("README",string.rep("a",30001))
    verify("truncated text retains its context notice while binary after the prefix is rejected",
        t=="text" and shortened:find("[FILE CONTENT TRUNCATED",1,true) and not files.classify("README",string.rep("a",30001).."\0"))
    api.PendingInputFiles={}
    assert(api.AddInputFile("formats/Case;formats/case"))
    verify("explicitly enumerated case-distinct files may both be attached",
        #api.PendingInputFiles==2 and api.PendingInputFiles[1].content=="upper" and api.PendingInputFiles[2].content=="lower")
    data["formats/CASE"]="alias"
    verify("a case alias absent from the listing cannot duplicate an attachment",
        not api.AddSingleInputFile("formats/CASE",true,true) and #api.PendingInputFiles==2)
    data["formats/CASE"]=nil

    api.PendingInputFiles={}
    local function opened()
        api.AttachmentPicker.open(); runTasks()
        local viewport=assert(chat:FindFirstChild("AttachmentPickerViewport"))
        return viewport:FindFirstChild("AttachmentFileList"),viewport
    end
    local panel,viewport=opened()
    local function row(title)
        return findAll(panel:FindFirstChild("FileRows"),function(node)
            local caption=node.Name=="FileRow" and node:FindFirstChild("Title")
            return caption and caption.Text==title
        end)[1]
    end
    local function control(name) return findAll(panel,function(node) return node.Name==name end)[1] end
    local function click(button)
        assert(button).Activated:Fire()
        runTasks()
    end
    local function searchFor(query)
        panel:FindFirstChild("SearchField"):FindFirstChild("AttachmentSearch").Text=query
        runTasks()
    end
    local view=row("formats")
    local icon,title,state=view:FindFirstChild("RowIcon"),view:FindFirstChild("Title"),view:FindFirstChild("State")
    verify("FileRow keeps an empty hit target, centered icon and text outside the leading and trailing regions",
        view.Text=="" and view:IsA("TextButton") and icon.Position.Y.Scale==0.5
        and icon.Position.Y.Offset==-icon.Size.Y.Offset/2 and icon.Position.X.Offset+icon.Size.X.Offset<title.Position.X.Offset
        and title.Position.X.Offset+title.Size.X.Offset<state.Position.X.Offset and title.TextTruncate==Enum.TextTruncate.AtEnd
        and state.Text=="›")
    verify("root, empty selection and one-page pagination have disabled controls",
        not control("Back").Interactable and not control("Attach").Interactable
        and not control("Previous").Interactable and not control("Next").Interactable
        and control("Workspace").Text=="Workspace" and control("FileFilter").Text=="All Files")
    local footer=control("SelectedFiles")
    local collapsed=footer.Size.Y.Offset
    verify("empty Selected Files footer reserves only the navigation and actions",
        collapsed==69 and not control("RemoveSelection1").Visible and not control("RemoveSelection3").Visible)
    click(view)
    assert(control("CurrentFolder").Text==" / formats" and control("CurrentFolder").TextTruncate==Enum.TextTruncate.AtEnd)
    searchFor("README")
    local readme=row("README")
    local list=control("FileRows")
    list.CanvasPosition=Vector2.new(0,16)
    click(readme)
    verify("extensionless row selection keeps the same Instances and scroll anchor",
        row("README")==readme and list.CanvasPosition.Y==16 and readme:FindFirstChild("State").Text=="✓"
        and readme:FindFirstChild("Type").Text=="Selected" and footer.Size.Y.Offset==collapsed+27)
    searchFor("data.custom"); click(row("data.custom"))
    searchFor("archive.zip"); click(row("archive.zip"))
    verify("selection spans searches and expands to three rows",
        footer.Size.Y.Offset==collapsed+81 and control("RemoveSelection3").Visible and control("Attach").Text=="Attach (3)")
    viewport.AbsoluteSize=Vector2.new(230,195)
    verify("short viewport includes header, scrolling file region, and dynamic confirmation footer",
        viewport.ScrollingEnabled and viewport.CanvasSize.Y.Offset==384 and control("Manual Path").Interactable)
    viewport.AbsoluteSize=Vector2.new(600,480)
    verify("wide viewport fills available space and presents separate controls",
        not viewport.ScrollingEnabled and control("AttachmentSearch") and control("FileFilter") and control("Refresh"))
    local scale=Instance.new("UIScale")
    scale.Scale=0.5
    scale.Parent=chat
    viewport.AbsoluteSize=Vector2.new(300,235)
    verify("compact threshold uses logical layout units under UIScale",
        not viewport.ScrollingEnabled and panel.Size.Y.Scale==1)
    scale:Destroy()
    local quota=#api.AttachmentUsageTimes
    click(control("Attach"))
    verify("partial confirmation adds valid text and keeps the unsupported file selected with a diagnostic",
        #api.PendingInputFiles==2 and control("Attach").Text=="Attach (1)"
        and control("ListingStatus").Text:find("1 failed",1,true) and #api.AttachmentUsageTimes==quota
        and notices[#notices]:find("Unsupported binary",1,true))
    searchFor("README")
    verify("an attached file row has an explicit attached state",row("README"):FindFirstChild("Type").Text=="Attached")
    click(control("Back"))
    click(row("large"))
    for _=1,94 do click(control("Next")) end
    verify("last page reaches all 1,515 entries with a disabled Next action",
        row("entry1515.txt") and control("PageNumber").Text=="95 / 95" and not control("Next").Interactable)
    searchFor("entry1501")
    verify("local search includes entries beyond the old directory cutoff",row("entry1501.txt"))
    click(control("Back")); click(row("formats")); searchFor("Tokenization")
    verify("local search includes ordinary names with credential-related word prefixes",row("Tokenization.md"))
    click(control("FileFilter"))
    searchFor("archive")
    verify("a presentation filter temporarily hides unrelated file types",not row("archive.zip"))
    for _=1,7 do click(control("FileFilter")) end
    verify("returning to All Files restores the original unmodified manifest",row("archive.zip"))
    local orphan=row("archive.zip")
    local old=api.PendingInputFiles
    api.EditSession={}
    click(control("Attach"))
    verify("an edit-session change invalidates picker activation",#old==2)
    api.AttachmentPicker.close()
    verify("closing releases the viewport, rows and row activation connection",
        not viewport.Parent and not orphan.Parent and not orphan.Activated.listeners[1].Connected)
    api.EditSession=nil
    panel,viewport=opened()
    verify("reopening starts at Workspace with the confirmed attachments retained",
        control("CurrentFolder").Text=="" and control("SelectedCount").Text=="Selected 0/1")
    click(control("Manual Path"))
    verify("Manual Path closes File List and focuses its existing input",manualFocus and not viewport.Parent and #old==2)
end
