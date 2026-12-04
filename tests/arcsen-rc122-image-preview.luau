do
    local api=loc.API
    local picker=api.AttachmentPicker
    local function verify(label,ok) assert(ok,label); print("PASS",label) end
    local clock,jobs=0,{}
    local function schedule(delay,fn)
        local job={when=clock+delay,thread=coroutine.create(fn)}
        jobs[#jobs+1]=job
        return job
    end
    task.defer=function(fn) return schedule(0,fn) end
    task.spawn=task.defer
    task.delay=schedule
    task.cancel=function(job) job.cancelled=true end
    task.wait=function(delay) return coroutine.yield(delay or 0.01) end
    local function pump(seconds)
        local stop=clock+(seconds or 0)
        while true do
            local index
            for i,job in ipairs(jobs) do
                if job.when<=stop and (not index or job.when<jobs[index].when) then index=i end
            end
            if not index then break end
            local job=table.remove(jobs,index)
            clock=job.when
            if not job.cancelled then
                local ok,delay=coroutine.resume(job.thread)
                assert(ok,delay)
                if coroutine.status(job.thread)~="dead" then
                    job.when=clock+delay
                    jobs[#jobs+1]=job
                end
            end
        end
        clock=stop
    end

    local png="\137PNG\r\n\26\nfixture"
    folders[""][#folders[""]+1]="photos"
    folders.photos={}
    for i=1,20 do
        local name=string.format("photo%02d.png",i)
        folders.photos[i]=name
        data["photos/"..name]=png
    end
    table.insert(folders.photos,"broken.png")
    table.insert(folders.photos,"big.png")
    table.insert(folders.photos,"missing.png")
    table.insert(folders.photos,"g.gif")
    table.insert(folders.photos,"timed.png")
    table.insert(folders.photos,"hidden-token.png")
    data["photos/broken.png"]="GIF89a"
    data["photos/big.png"]=png..string.rep("x",4*1024*1024)
    data["photos/g.gif"]="GIF89a"
    data["photos/timed.png"]=png
    data["photos/hidden-token.png"]=png

    local baseNew=Instance.new
    local timed={}
    game={GetService=function(_,name)
        assert(name=="EncodingService")
        return {ComputeStringHash=function(_,bytes) return "digest:"..bytes end}
    end}
    Instance.new=function(class)
        local item=baseNew(class)
        if class=="ImageLabel" then
            item.IsLoaded=false
            item:GetPropertyChangedSignal("Image"):Connect(function()
                local assigned=item.Image
                item.IsLoaded=false
                if assigned and assigned:match("^rbxasset://") and not timed[assigned] then
                    task.delay(0.02,function()
                        if item.Parent and item.Image==assigned then item.IsLoaded=true end
                    end)
                end
            end)
        end
        return item
    end
    local calls,activeCalls,maxCalls,hostDelay,mode={},0,0,{},nil
    local function loader(path)
        calls[#calls+1]=path
        activeCalls+=1
        maxCalls=math.max(activeCalls,maxCalls)
        if hostDelay[path] then task.wait(hostDelay[path]) end
        activeCalls-=1
        if mode=="error" then error("synthetic conversion failed") end
        if mode=="remote" then return "https://invalid.example/image.png" end
        if mode=="assetid" then return "rbxassetid://1234" end
        if mode=="invalid" then return {} end
        return "rbxasset://"..path
    end
    getcustomasset=loader
    local panel,viewport,list
    local function named(parent,name)
        return findAll(parent,function(item) return item.Name==name end)[1]
    end
    local function row(name)
        return findAll(list,function(item)
            local title=item.Name=="FileRow" and item:FindFirstChild("Title")
            return title and title.Text==name
        end)[1]
    end
    local function click(button)
        assert(button).Activated:Fire()
        pump()
    end
    local function geometry(first,last)
        viewport.AbsoluteSize=Vector2.new(360,430)
        viewport.AbsoluteWindowSize=Vector2.new(360,430)
        viewport.AbsolutePosition=Vector2.new(0,0)
        list.AbsoluteWindowSize=Vector2.new(350,78)
        list.AbsolutePosition=Vector2.new(0,160)
        local images=findAll(list,function(item) return item.Name=="FileRow" and item.Parent.Name=="ImageFileRow" end)
        for _,item in ipairs(images) do
            item.AbsoluteSize=Vector2.new(314,38)
            local title=item:FindFirstChild("Title").Text
            local index=tonumber(title:match("^photo(%d+)")) or 99
            item.AbsolutePosition=Vector2.new(0,index>=first and index<=last and 160+(index-first)*38 or 300)
        end
        pump()
    end
    local function open()
        picker.open(); pump()
        viewport=chat:FindFirstChild("AttachmentPickerViewport")
        panel=viewport:FindFirstChild("AttachmentFileList")
        list=panel:FindFirstChild("FileRows")
    end
    local function choice(name)
        local file=assert(row(name),name)
        click(file.Parent:FindFirstChild("PreviewImage"))
        return assert(chat:FindFirstChild("AttachmentImagePreview"))
    end
    local function closePreview(preview)
        click(preview:FindFirstChild("ClosePreview"))
    end
    local search
    local function query(text)
        search.Text=text
        pump()
    end
    local function status(preview)
        return preview:FindFirstChild("PreviewStatus").Text
    end
    local startingReads,startingNotices=reads,#notices
    local pending=api.PendingInputFiles
    local quota=#api.AttachmentUsageTimes
    open()
    click(row("photos"))
    search=named(panel,"AttachmentSearch")
    verify("picker has no thumbnail toggle and does not read any images before visible layout",
        not named(panel,"ImageThumbnails") and list.Position.Y.Offset==130 and reads==startingReads and #calls==0
        and row("photo01.png"):FindFirstChild("RowIcon") and not row("photo01.png"):FindFirstChild("Thumbnail"))
    verify("preview action is a sibling with a disjoint hit area",
        row("photo01.png").Parent:FindFirstChild("PreviewImage").Position.X.Offset
            >row("photo01.png").Size.X.Offset)
    geometry(1,2)
    local loading=row("photo01.png"):FindFirstChild("Thumbnail")
    verify("initial image icon remains visible until the automatic thumbnail finishes loading",
        loading and loading.ImageTransparency==1 and row("photo01.png"):FindFirstChild("RowIcon").Visible)
    pump(0.5)
    local thumb=row("photo01.png"):FindFirstChild("Thumbnail")
    verify("thumbnail worker loads only rows in the visible clipped region",
        #calls==2 and calls[1]=="photos/photo01.png" and calls[2]=="photos/photo02.png" and reads==startingReads+2)
    verify("loaded thumbnail fits its bounds and keeps the filename region unobstructed",
        thumb.IsLoaded and thumb.ImageTransparency==0 and not row("photo01.png"):FindFirstChild("RowIcon").Visible
        and thumb.ScaleType==Enum.ScaleType.Fit and thumb.Position.X.Offset+thumb.Size.X.Offset<39)
    list.CanvasPosition=Vector2.new(0,24)
    click(row("photo01.png"))
    verify("selection leaves the existing thumbnail, scroll and local asset call count intact",
        #calls==2 and row("photo01.png"):FindFirstChild("Thumbnail")==thumb and list.CanvasPosition.Y==24)
    geometry(3,3)
    pump(0.2)
    geometry(1,2)
    pump(0.2)
    verify("scrolling back to a settled row avoids duplicate conversion",#calls==3 and calls[3]=="photos/photo03.png")
    verify("non-image rows retain their type icon and ordinary selection",
        row("g.gif"):FindFirstChild("RowIcon") and not row("g.gif"):FindFirstChild("Thumbnail") and #calls==3)

    click(named(panel,"FileFilter")); click(named(panel,"FileFilter"))
    query("photo")
    list.CanvasPosition=Vector2.new(0,26)
    viewport.CanvasPosition=Vector2.new(0,9)
    local countText=named(panel,"SelectedCount").Text
    local pageText=named(panel,"PageNumber").Text
    search._focused=true
    local previousCalls,previousReads=#calls,reads
    local preview=choice("photo01.png")
    verify("explicit preview dismisses the keyboard and shows loading",
        not viewport.Visible and not search:IsFocused() and status(preview)=="Loading image…"
        and preview:FindFirstChild("Filename").Text=="photo01.png")
    pump(0.2)
    verify("preview displays a fit image with the existing panel theme",
        preview:FindFirstChild("LocalImage").IsLoaded and preview:FindFirstChild("LocalImage").ScaleType==Enum.ScaleType.Fit
        and preview.BackgroundColor3==panel.BackgroundColor3 and status(preview)=="")
    verify("enlargement revalidates current bytes and reuses an unchanged thumbnail asset",
        #calls==previousCalls and reads==previousReads+1 and not viewport.Visible)
    list.CanvasPosition=Vector2.new(0,0)
    viewport.CanvasPosition=Vector2.new(0,0)
    closePreview(preview)
    verify("preview closes to the same folder, page, search, filter, selection and both canvas positions",
        viewport.Visible and named(panel,"CurrentFolder").Text==" / photos" and named(panel,"PageNumber").Text==pageText
        and search.Text=="photo" and named(panel,"FileFilter").Text=="Images" and named(panel,"SelectedCount").Text==countText
        and list.CanvasPosition.Y==26 and viewport.CanvasPosition.Y==9)
    verify("preview never adds a pending attachment or charges the attachment quota",
        api.PendingInputFiles==pending and #pending==2 and #api.AttachmentUsageTimes==quota)

    data["photos/photo01.png"]=png.."modified"
    local changedBefore=#calls
    preview=choice("photo01.png")
    pump(0.2)
    verify("a valid image with changed contents is reconverted before enlargement",#calls==changedBefore+1)
    closePreview(preview)
    getcustomasset=nil
    preview=choice("photo01.png")
    verify("missing local asset loader gives an explicit fallback",status(preview):find("cannot load local images",1,true))
    closePreview(preview)
    getcustomasset=loader
    for _,failure in ipairs({"error","remote","assetid","invalid"}) do
        data["photos/photo01.png"]=png..failure
        mode=failure
        preview=choice("photo01.png")
        verify("local preview rejects asset loader result: "..failure,
            status(preview):find("Preview unavailable",1,true) and preview:FindFirstChild("LocalImage").Image=="")
        closePreview(preview)
    end
    mode=nil
    local resolve=loc.ResolveArcsenIcon
    loc.ResolveArcsenIcon=function(kind) return kind=="file-text" and "rbxassetid://1" or nil end
    query("broken")
    preview=choice("broken.png")
    verify("invalid image signature keeps filename and uses a generic icon fallback",
        status(preview):find("valid PNG",1,true) and preview:FindFirstChild("Filename").Text=="broken.png"
        and preview:FindFirstChild("ImageFallback").Image=="rbxassetid://1")
    verify("an unloaded or unavailable fallback icon leaves readable text",
        preview:FindFirstChild("ImageFallbackText").Visible and preview:FindFirstChild("ImageFallbackText").Text=="IMG")
    closePreview(preview)
    loc.ResolveArcsenIcon=resolve
    query("big")
    preview=choice("big.png")
    verify("oversized preview is declined before local conversion",status(preview):find("4 MB",1,true))
    closePreview(preview)
    query("missing")
    preview=choice("missing.png")
    verify("deleted image leaves an actionable preview fallback",status(preview):find("was removed",1,true))
    closePreview(preview)
    query("hidden-token")
    local oldCalls=#calls
    local oldReads=reads
    verify("protected image cannot be discovered or read even by the local image guard",
        not row("hidden-token.png") and not api.AttachmentFiles.localImage("photos/hidden-token.png",function() return true end)
        and reads==oldReads and #calls==oldCalls)
    query("timed")
    timed["rbxasset://photos/timed.png"]=true
    preview=choice("timed.png")
    pump(3.2)
    verify("image load timeout leaves a local icon and concise status",
        status(preview):find("did not finish",1,true) and preview:FindFirstChild("ImageFallback").Visible)
    closePreview(preview)
    hostDelay["photos/timed.png"]=6
    preview=choice("timed.png")
    pump(5)
    verify("explicit preview has a deadline even while the host loader remains busy",
        status(preview):find("did not finish",1,true) and activeCalls==1)
    pump(1.1)
    verify("a conversion arriving after the preview deadline cannot paint the image",
        preview:FindFirstChild("LocalImage").Image=="" and activeCalls==0)
    closePreview(preview)

    query("photo")
    hostDelay["photos/photo01.png"]=1
    preview=choice("photo01.png")
    assert(activeCalls==1)
    closePreview(preview)
    local nextPreview=choice("photo02.png")
    verify("closing an in-flight preview removes its overlay and queues the newest preview in one slot",
        not preview.Parent and status(nextPreview)=="Loading image…" and activeCalls==1)
    pump(1.3)
    verify("stale result cannot replace the latest preview",
        nextPreview:FindFirstChild("LocalImage").Image=="rbxasset://photos/photo02.png" and maxCalls==1
        and not preview:FindFirstChild("LocalImage"))
    closePreview(nextPreview)

    click(named(panel,"Refresh"))
    query("photo")
    geometry(1,2)
    assert(activeCalls==1)
    local oldPage=row("photo01.png")
    click(named(panel,"Next"))
    geometry(17,17)
    query("photo18")
    geometry(18,18)
    local live=row("photo18.png")
    pump(1.3)
    verify("pagination and search invalidate stale automatic work without a second concurrent host call",
        not oldPage.Parent and live:FindFirstChild("Thumbnail").IsLoaded and maxCalls==1
        and not oldPage:FindFirstChild("Thumbnail"))
    query("photo01")
    geometry(1,1)
    assert(activeCalls==1)
    local abandoned=row("photo01.png")
    click(named(panel,"Workspace"))
    pump(1.2)
    verify("rapid directory navigation discards stale thumbnail results",not abandoned.Parent
        and named(panel,"CurrentFolder").Text=="" and not chat:FindFirstChild("AttachmentImagePreview"))
    click(row("photos"))
    query("photo01")
    geometry(1,1)
    assert(activeCalls==1)
    local oldViewport=viewport
    picker.close()
    pump(1.2)
    verify("picker cleanup disconnects geometry signals and leaves pending data and notifications intact",
        not oldViewport.Parent and oldViewport:GetPropertyChangedSignal("AbsoluteWindowSize"):Count()==0
        and activeCalls==0 and #notices==startingNotices and api.PendingInputFiles==pending and #api.AttachmentUsageTimes==quota)
    open()
    click(row("photos"))
    query("photo02")
    geometry(2,2)
    pump(0.2)
    local beforeRefresh=#calls
    click(named(panel,"Refresh"))
    geometry(2,2)
    pump(0.2)
    verify("refresh invalidates the cached image and revalidates the current file",#calls==beforeRefresh+1)
    local beforeFallback=#calls
    data["photos/photo02.png"]="GIF89a"
    click(named(panel,"Refresh"))
    geometry(2,2)
    pump(0.2)
    verify("a changed image falls back to its icon without a notification or conversion",
        row("photo02.png"):FindFirstChild("RowIcon").Visible and #calls==beforeFallback and #notices==startingNotices)
    picker.close()
    for i=21,26 do
        local name=string.format("photo%02d.png",i)
        table.insert(folders.photos,name)
        data["photos/"..name]=png
    end
    data["photos/photo02.png"]=png
    hostDelay["photos/photo01.png"]=nil
    open()
    click(row("photos"))
    search=named(panel,"AttachmentSearch")
    local function showOnly(index)
        query(string.format("photo%02d",index))
        geometry(index,index)
        pump(0.15)
    end
    local beforeCache=#calls
    for index=1,26 do showOnly(index) end
    assert(#calls==beforeCache+26)
    showOnly(26)
    showOnly(25)
    verify("remounting recent images reuses cached thumbnails without a duplicate conversion",
        #calls==beforeCache+26 and row("photo25.png"):FindFirstChild("Thumbnail").IsLoaded)
    showOnly(1)
    pump(1.2)
    verify("thumbnail cache evicts old handles at its 24-entry limit",#calls==beforeCache+27)
    game=nil
    local beforeNoHash=#calls
    preview=choice("photo01.png")
    pump(1.2)
    verify("Preview safely reconverts if content fingerprinting is unavailable",
        #calls==beforeNoHash+1 and status(preview)=="")
    picker.close()
    data["sample.JPEG"]="\255\216fixture"
    data["sample.webp"]="RIFF\0\0\0\0WEBPfixture"
    local function validOwner() return true end
    verify("local image validation also supports JPEG and WebP signatures",
        api.AttachmentFiles.localImage("sample.JPEG",validOwner)=="rbxasset://sample.JPEG"
        and api.AttachmentFiles.localImage("sample.webp",validOwner)=="rbxasset://sample.webp")
    local _,unsupported=api.AttachmentFiles.localImage("photos/g.gif",validOwner)
    verify("GIF remains in the picker manifest without gaining preview format support",
        unsupported:find("valid PNG",1,true))
    Instance.new=baseNew
end
