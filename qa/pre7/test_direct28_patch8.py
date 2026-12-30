from pathlib import Path
import subprocess,tempfile
src=Path('Arcsen.lua').read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
suite=r'''
local api={WebSearchMode="Don't",WebTurn={},Workspace={redact=function(x)return x end}}
local loc={API=api}
local active,preview=true,true
api.NativeTools={allowed=function(key) return key=="Image" and preview end}
local startingChat={RequestConfig={}}
local session={capabilities={renderer=true}}
local requestMeta={WebChoice="Off",WebSearchMode="Don't",AttachmentCount=0,Message={text="Send me a real cat picture"}}
local function current()return active end
local web=api.WebTurn
web.get=function()return "Off"end
local function forbidden()error("unexpected web call")end
web.reserve=forbidden
api.SearchImages=forbidden
api.PerformLiveWebSearch=forbidden
local s={HttpService={JSONEncode=function()return "choices"end}}
'''+part('loc.API.TrustedDownloadHosts = {','loc.API.GetFileDownloadPolicy =')+part('loc.API.IsTrustedDownloadURL =','\nend\n')+'\nend\n'+part('loc.API.ShouldSearchImages =','loc.API.PerformImageSearch =')+part('        local function photoAllowed()', '        if imageTurn then\n            local guide,why=photoPrompt')+r'''
local q=requestMeta.Message.text
assert(api.ShouldSearchImages(q))
assert(not api.ShouldSearchImages("Draw a cat picture"))
assert(not api.ShouldSearchImages("Send https://upload.wikimedia.org/x.jpg"))
local guide,why=photoPrompt(q)
assert(guide,why)
assert(photoAllowed() and requestMeta.DirectPhoto and guide:find("IMAGE_NONE",1,true))
local items=requestMeta.ImageSearchResults
assert(#items>=2)
local chosen
for i,v in ipairs(items) do
    assert(api.IsTrustedDownloadURL(v.url) and v.url:match("^https://upload%.wikimedia%.org/wikipedia/commons/"))
    if v.title:lower():find("cat ",1,true) then chosen=i end
end
assert(chosen and api.selectImage("IMAGE_PICK_"..chosen,items)=="[[ARCSEN_IMAGE:"..items[chosen].url.."]]")
local parsed={{imageSources={"https://example.com/cat.jpg",items[chosen].url}}}
api.filterImageResults(parsed,items)
assert(#parsed[1].imageSources==1 and parsed[1].imageSources[1]==items[chosen].url)
assert(api.selectImage("IMAGE_NONE",items)=="IMAGE_NONE")
preview=false;assert(not photoAllowed() and not photoPrompt(q))
preview=true;api.PolicyReadOnly=true;assert(not photoAllowed() and not photoPrompt(q))
api.PolicyReadOnly=false;active=false;assert(not photoAllowed() and not photoPrompt(q))
active=true;requestMeta.AttachmentCount=1;assert(not photoPrompt(q))
requestMeta.AttachmentCount=0;session.capabilities.renderer=false;assert(not photoPrompt(q))
session.capabilities.renderer=true;requestMeta.DirectPhoto=nil
requestMeta.WebChoice="Auto";assert(not photoPrompt(q))
print("P8 PASS direct photo, no search, exact candidates, permission revocation, attachments and fail closed")
'''
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)/'direct.luau'
    p.write_text(suite)
    subprocess.run(['luau',str(p)],check=True)
header=r'''
local bar={AbsoluteSize={X=220,Y=50}}
local topic={Text="Arcsen"}
local signal={Connect=function()end}
bar.GetPropertyChangedSignal=function()return signal end
topic.GetPropertyChangedSignal=bar.GetPropertyChangedSignal
'''+part('    local function fitHeader()', '    bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHeader)')+r'''
for _,w in ipairs({110,140,170,200,260,360,480}) do
    local size
    for _,scale in ipairs({0.5,1,1.5,2}) do
        bar.AbsoluteSize={X=w*scale,Y=50*scale}
        fitHeader()
        assert(not size or size==topic.TextSize)
        size=topic.TextSize
        if topic.Visible then assert(0.15*w+3.4*size<=w-90) end
    end
end
print("P8 PASS header sizing at 7 widths and 4 scales")
'''
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)/'header.luau'
    p.write_text(header)
    subprocess.run(['luau',str(p)],check=True)
# Exercise the original named-slot pipeline with Android's subject-first wording.
fixture=Path("qa/pre7/test_finale28.py").read_text()
anchor='local fox,wolf,cat=wirePic("fox"),wirePic("wolf"),wirePic("cat")'
assert fixture.count(anchor)==1
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)/'animals.py'
    p.write_text(fixture.replace(anchor,anchor+r'''
do
    local query="Draw a fox, a wolf and a cat in three separate pictures."
    assert(table.concat(names(query) or {},",")=="fox,wolf,cat","UAT subject list missing")
    assert(run(query,fox.."\n"..cat,wolf,"wolf")==fox.."\n"..wolf.."\n"..cat)
    assert(not names("Draw a fox and a cat in three separate pictures"))
    assert(not names("Draw a fox and a cat in a forest in two separate pictures"))
    print("P8 PASS UAT subject-first list and middle slot repair")
end
'''))
    out=subprocess.check_output(['python3',str(p)],text=True)
    assert "P8 PASS" in out
    print(next(line for line in out.splitlines() if line.startswith('P8 PASS')))
