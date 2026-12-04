do
    local api=loc.API
    local preview=api.ContentPreview
    local preferences=preview.normalize({Copy=false,Wrap=true,Height="Unlimited"})
    assert(not preferences.Copy and preferences.Wrap and preferences.Highlight and preferences.Height=="Unlimited")
    local descriptor={type="code-block",title="Plan",content="  ขั้นตอน\r\n\t<a>&\n",language="text",highlight=false}
    assert(api.NativeComponentIssue(descriptor)==nil)
    assert(api.NativeResponsePlain({{kind="block",data=descriptor}}):find(descriptor.content,1,true))
    descriptor.execute=true
    assert(api.NativeComponentIssue(descriptor).code=="PREVIEW_FIELDS")
    descriptor.execute=nil; descriptor.content=string.rep("x",12001)
    assert(api.NativeComponentIssue(descriptor).code=="PREVIEW_CONTENT")
    print("PASS preview schema, defaults, plaintext export and bounded UTF-8 content")
    local raw="~~~text {title=\"Directives\"}\r\n".."\t[[_example]] ไทย\r\n~~~"
    local fence=api.Markdown.blocks(raw)[1]
    local display=preview.fromFence(fence)
    assert(display.title=="Directives" and display.content=="\t[[_example]] ไทย\r\n")
    local source=string.rep("ไทย\t\n",100)..string.rep("😀",1400).."\n"
    local pages=preview.pages(source)
    local output={}
    assert(#pages>3)
    for _,page in ipairs(pages) do
        assert(#page.text<=preview.limits.pageBytes and utf8.len(page.text))
        output[#output+1]=page.text
    end
    assert(table.concat(output)==source)
    print("PASS preview pages reassemble exact mixed Unicode source and preserve fence line endings")
    local _,found=api.ParseNativeResponse("~~~\n[[ICON:copy]]\n~~~\n`[[ICON:copy]]`")
    assert(not found)
    print("PASS content fences and inline literals never create native icons")
end

do
    local api=loc.API
    local originalPrefs=api.ChatPreferences
    api.ChatPreferences={Preview={LineNumbers=true,Wrap=false,Collapse=true}}
    local complete=string.rep("  value\t = '<tag>'\n",100).."ไทย 😀\n"
    local host=Instance.new("Frame")
    local oldClipboard,oldDing=setclipboard,ding
    local copied
    setclipboard=function(source) copied=source end
    ding=function() end
    local root=api.RenderNativeResponse(host,{{kind="block",validated=true,data={
        type="code-block",title="Log",language="text",content=complete,
    }}},Color3.fromRGB(245,245,245),14,Enum.Font.SourceSans)
    local function node(name)
        return assert(findAll(root,function(item) return item.Name==name end)[1],name)
    end
    assert(not node("PreviewBody").Visible)
    local controls=node("PreviewControls")
    local nextPage=assert(findAll(controls,function(item) return item:IsA("TextButton") and item.Text=="›" end)[1])
    nextPage.Activated:Fire()
    assert(node("PreviewBody").Visible and node("Content").Text:match("^49  "))
    node("CopyContent").Activated:Fire()
    assert(copied==complete)
    root:Destroy()
    setclipboard,ding=oldClipboard,oldDing
    api.ChatPreferences=originalPrefs
    print("PASS Roblox mock preview opens paginated content and copies the exact full source")
end
