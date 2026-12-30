from pathlib import Path
import subprocess,tempfile
src=Path("Arcsen.lua").read_text()
def inject(file,anchor,body):
    test=Path("qa/pre7/"+file).read_text()
    assert test.count(anchor)==1
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/file
        p.write_text(test.replace(anchor,body+'\n'+anchor))
        out=subprocess.check_output(['python3',str(p)],text=True)
        assert 'P6 PASS' in out
        print(*[l for l in out.splitlines() if l.startswith("P6 PASS")])
inject('test_finale28.py','local function namedRepair(answer)',r'''
do
    local old=api.Request
    local all="before\n"..broken.."\nmiddle\n"..broken.."\n"..broken.."\nafter"
    local raw,entries=api.ProtectNativeResponse(all,{finishReason="STOP"})
    local m={NativeIntent="illustration",PictureCount=3,PictureSubjects=names(q14),NativeResponseEnabled=true,AttachmentCount=0,RecoveryLimit=5}
    local _,_,err,issue,keep=api.ResolveUIResponse(raw,{},m,entries)
    assert(err and keep and issue,"unpreservable")
    local calls=0
    api.Request=function(msg,guide)
        calls+=1
        assert(guide:find("JSON_SYNTAX",1,true))
        return fox.."\n"..wolf.."\n"..cat,{finishReason="STOP"}
    end
    local fixed=recovery.fillPictures(raw,entries,m,{Token=4096},function()return true end)
    assert(fixed and calls==1,"all invalid slots skipped, calls "..calls)
    local rendered=api.RestoreNativeResponse(fixed.prose,fixed.protected)
    assert(rendered=="before\n"..fox.."\nmiddle\n"..wolf.."\n"..cat.."\nafter")
    m.RecoveryAttempt=nil
    entries[1].issue={code="NATIVE_EXEC_DISABLED"}
    assert(not recovery.fillPictures(raw,entries,m,{},function()return true end) and calls==1)
    local list={"fox","wolf","cat","dog","bear","bird"}
    local six={NativeIntent="illustration",PictureCount=6,PictureSubjects=list,NativeResponseEnabled=true,AttachmentCount=0,RecoveryLimit=1}
    local data=fox.."\n"..wolf.."\n"..cat.."\n"..wirePic("dog").."\n"..wirePic("bear").."\n"..broken
    local text,slots=api.ProtectNativeResponse(data,{finishReason="STOP"})
    api.ResolveUIResponse(text,{},six,slots)
    api.Request=function()return wirePic("bird"),{finishReason="STOP"}end
    local repaired=recovery.fillPictures(text,slots,six,{Token=4096},function()return true end)
    assert(repaired and api.RestoreNativeResponse(repaired.prose,repaired.protected):find(wirePic("bird"),1,true))
    api.Request=old
    print("P6 PASS all invalid, slot placement and unsafe issue stop")
end
''')
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
def run(code):
    with tempfile.TemporaryDirectory() as d:
        p=Path(d)/'checks.luau'
        p.write_text(code)
        subprocess.run(['luau',str(p)],check=True)
run(r'''
local loc={API={EscapeRichText=function(t)return (t:gsub("&","&amp;"):gsub("<","&lt;")) end,ChatPreferences={}}}
local api=loc.API
'''+part('-- Composer formatting is stored','loc.API.ReplyQuality={}')+r'''
local model=api.InputFormatting
local view={Message={ZIndex=1}}
local menu={ZIndex=769}
local bubble={ZIndex=770,GetDescendants=function()return {view.Message}end}
view.Message.IsA=function()return true end
'''+part('        local function stack(node)','        edit.refresh()\n        if loc.ComposerLayout')+r'''
assert(view.Message.ZIndex>bubble.ZIndex and view.Message.Visible and view.Message.TextTransparency==0)
local function refresh(source,runs,allowed)
    local preview=view
    local first=1
    local Color3={fromRGB=function()end}
    local excerpt={}
'''+part('        local snippet=source\n        local shown=runs','        local newLook=loc.ResolveNewLookResponse(loc.API.ChatPreferences)')+r'''
    return preview.Message.Text
end
assert(refresh("gyuu",{{1,5,1}},true)=="<b>gyuu</b>")
assert(refresh("ไทย 😭",{},false)=="ไทย 😭")
assert(refresh("a&b",{{1,4,6}},true)=="<i><u>a&amp;b</u></i>")
assert(refresh("next",{},true)=="next")
assert(utf8.len(refresh(string.rep("ก",300),{},true)))
print("P6 PASS preview stacking, bold, italic, underline, escaping, Thai and excerpt")
''')
run(r'''
local api={WebTurn={},Workspace={redact=function(x)return x end},WebSearchMode="Allow",WebSearchUsageTimes={}}
local loc={API=api}
local options
local url="https://upload.wikimedia.org/x/cat.jpg"
local s={HttpService={JSONEncode=function(_,o)options=o return "body" end,JSONDecode=function()return {results={},images={{url=url,description="cat"},url,"http://localhost/a.jpg","https://upload.wikimedia.org.evil/a.jpg","https://upload.wikimedia.org/no.exe"}}end}}
local function request()return {StatusCode=200,Body="json"}end
api.BoundedTransport=function(fn)return fn()end
'''+part('loc.API.TrustedDownloadHosts = {','loc.API.GetFileDownloadPolicy =')+part('loc.API.IsTrustedDownloadURL =','\nend\n')+'\nend\n'+part('function loc.API.WebTurn.reserve()', '-- Only the owner of a generation')+part('function loc.API.imageCapabilities','loc.API.PerformImageSearch =')+r'''
local meta={WebSearchMode="Allow"}
local result=api.PerformLiveWebSearch("cat","sample",meta,true)
assert(#result==1 and result[1].url==url and options.include_images)
api.PerformLiveWebSearch("cat","sample",meta)
assert(not options.include_images)
api.WebSearchMode="Don't"
assert(not api.PerformLiveWebSearch("cat","sample",meta,true))
assert(api.ShouldSearchImages("Send a cat picture") and api.ShouldSearchImages("ส่งรูปแมว"))
assert(not api.ShouldSearchImages("Draw a cat picture") and not api.ShouldSearchImages("Can you send photos?"))
assert(not api.ShouldSearchImages("Don't send a cat picture") and not api.ShouldSearchImages("ส่งรูป https://example.com/"))
local function parse(text)
    api.ParsedText=text
'''+part('    loc.API.ParsedImageSources = {}\n    loc.API.ParsedImageSeen = {}','    loc.API.ParsedDownloadRequests = {}')+part('    loc.API.ParsedText = loc.API.ParsedText:gsub("<escape>', '    loc.API.ParsedRichText = false')+r'''
    return api.ParsedImageSources
end
assert(parse("<escape><"..url.."></escape>")[1]==url)
assert(parse(api.selectImage("IMAGE_PICK_1.",result))[1]==url)
api.filterImageResults({{imageSources={url,"https://example.com/a.png"}}},result)
assert(#api.ParsedImageSources==1 and api.ParsedImageSources[1]==url)
print("P6 PASS Tavily images, search off, trusted hosts, routing and image markers")
''')
inject("test_prompt19.py",'local bounce=api.BuildSystemPrompt("a","Make it bounce")',r'''
ver={sion="test-version",logs="Recent entry\nsecond\nthird\nolder entry"}
local actual,stats=api.BuildSystemPrompt("a","What's new?")
assert(actual:find("test-version",1,true) and actual:find("Recent entry",1,true) and not actual:find("older entry",1,true) and stats.Updates>0)
ver=nil
print("P6 PASS bounded update context")
''')
run(r'''
local api={WebTurn={},WebSearchMode="Allow",SetThinkingStatus=function()end}
local loc={API=api}
local session={capabilities={renderer=true}}
local startingChat={RequestConfig={}}
local requestMeta={WebChoice="Auto",WebSearchMode="Allow",AttachmentCount=0,Message={text="show cat"}}
local function current()return true end
local s={HttpService={JSONEncode=function()return "ok" end}}
api.Workspace={redact=function(x)return x end}
local web=api.WebTurn
'''+part('    function web.query(raw)','    function web.currentRequest(meta)')+r'''
local mode="Auto"
web.get=function()return mode end
web.reserve=function()return true end
local calls=0
api.SearchImages=function(q)calls+=1 return {{url="https://upload.wikimedia.org/cat.jpg"}} end
api.PerformLiveWebSearch=function(q,key,meta,photos)
    assert(photos and key=="sample")
    return {}
end
'''+part('        local function photoAllowed()', '        if imageTurn then\n            local guide,why=photoPrompt')+r'''
assert(photoPrompt("cat") and calls==1)
assert(not photoPrompt("unrelated") and calls==1)
startingChat.RequestConfig.WebSearchKey="sample"
assert(photoPrompt("cat") and calls==2 and requestMeta.ImageProvider=="Wikimedia Commons")
api.PerformLiveWebSearch=function()mode="Off" return {}end
assert(not photoPrompt("cat") and calls==2)
mode="Auto";requestMeta.AttachmentCount=1
assert(not photoPrompt("cat") and calls==2)
print("P6 PASS image search fallback, verbatim query and permission revocation")
''')
