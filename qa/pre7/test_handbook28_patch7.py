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
        assert 'P7 PASS' in out
        print(*[l for l in out.splitlines() if l.startswith("P7 PASS")])
inject("test_prompt19.py",'    print(n-n0,"Pre.7.26 guide and clarification checks passed")',r'''
    local chapters,groups=0,0
    local index=registry.index()
    for _,ids in pairs(registry.groups) do
        groups+=1
        for _,id in ipairs(ids) do
            chapters+=1
            assert(registry.parse("[[ARCSEN_GUIDE:"..id.."]]")==id)
            assert(index:find(id,1,true) and not index:find(registry.chapters[id],1,true))
        end
    end
    assert(chapters==36 and groups==6)
    local snap=registry.runtime("gemini-4-hydrogen","Google Search","Wikimedia Commons",true)
    assert(snap:find("paid access") and snap:find("Wikimedia Commons"))
    assert(not registry.runtime("gemini-4-hydrogen",false,nil,false):find("Google Search"))
    api.WebTurn.plain=function(t)return not t:find("ARCSEN_") end
    api.Request=function(_,p) assert(p:find(snap,1,true) and p:find(registry.chapters.vision,1,true));return "response" end
    local m=requestMeta();m.ToolSnapshot=snap
    assert(registry.follow({},m,"[[ARCSEN_GUIDE:vision]]",current))
    assert(not registry.follow({},m,"[[ARCSEN_GUIDE:vision]]",current))
    api.Request=function()return "IMAGE_LOOKUP: ignored" end
    assert(not registry.follow({},requestMeta(),"[[ARCSEN_GUIDE:vision]]",current))
    local oldPolicy=api.PolicyReadOnly
    api.PolicyReadOnly=true
    assert(registry.index()=="" and not registry.parse("[[ARCSEN_GUIDE:vision]]"))
    api.PolicyReadOnly=oldPolicy
    print("P7 PASS handbook groups, one-call limit, snapshot, read-only guard")
''')
inject('test_recovery.py','data.candidates={}',r'''
do
    local old,oldContent,oldUsage=api.SendHTTP,api.BuildProviderMessageContent,usage
    local name="gemini-4-hydrogen"
    api.ProviderByModel[name]="Gemini"
    api.SendHTTP=function(url,method,headers)
        assert(not url:find("fixture") and url:find(name,1,true) and headers["x-goog-api-key"]=="fixture")
        assert(wire.generationConfig.temperature==nil)
        return "{}"
    end
    local function run()
        assert(api.PerformRequest({{role="user",content="art"}},"system",{Model=name,APIKey="fixture",Token=123},{NativeIntent="illustration"})=="answer")
    end
    run()
    assert(wire.systemInstruction.parts[1].text=="system")
    api.BuildProviderMessageContent=function()return {{inline_data={mime_type="image/png",data="mock"}}}end
    run()
    assert(wire.systemInstruction.parts[1].text:find("Image pixels supplied",1,true))
    api.SendHTTP,api.BuildProviderMessageContent,usage=old,oldContent,oldUsage
    print("P7 PASS Hydrogen request, API key header, Gemini inline image distinction")
end
''')
inject("test_finale28.py","local function namedRepair(answer)",r'''
assert(names("Draw two distinct pictures of a fox and a wolf")[2]=="wolf")
assert(names("Draw three individual images of a fox, wolf and cat")[3]=="cat")
assert(not names("Draw two pictures of a fox and cat in a forest"))
print("P7 PASS multi-image order and ambiguous scene")
''')
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
code='local loc={API={}}\n'+part('loc.API.ProviderHTTPFailure=function','loc.API.ClassifyProviderLimit =')+r'''
local f=loc.API.ProviderHTTPFailure
assert(f(403,"Gemini","gemini-4-hydrogen","billing","Google Search")=="GEMINI_TOOL_REJECTED")
assert(f(403,"Gemini","gemini-4-hydrogen","billing")=="GEMINI_BILLING")
assert(f(403,"Gemini","gemini-4-hydrogen","denied")=="HTTP_ACCESS_DENIED")
assert(f(429,"Gemini","gemini-4-hydrogen","billing")=="HTTP_USAGE_LIMIT")
assert(f(503,"Gemini","gemini-4-hydrogen","billing")=="HTTP_SERVICE_UNAVAILABLE")
local api=loc.API
api.ParsedText="<url>https://upload.wikimedia.org/file.png</url> <url>https://en.wikipedia.org/wiki/Fox</url>"
'''+part('    loc.API.ParsedImageSources = {}\n    loc.API.ParsedImageSeen = {}','    loc.API.ParsedDownloadRequests = {}')+part('    -- Normalize a legacy wrapper','    loc.API.ParsedRichText = false')+r'''
assert(#api.ParsedImageSources==1 and api.ParsedImageSources[1]=="https://upload.wikimedia.org/file.png")
assert(api.ParsedText:find("https://en.wikipedia.org/wiki/Fox",1,true))
print("P7 PASS API failure classification, URL image vs article")
'''
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)/"p7.luau"
    p.write_text(code)
    subprocess.run(["luau",str(p)],check=True)
inject("test_finale28.py","local function namedRepair(answer)",r'''
do
    local fence=string.rep(string.char(96),3)
    local function wrap(lang,tail)
        return (fox:gsub("%[%[ARCSEN_NATIVE%]%]","[[ARCSEN_NATIVE]]\n"..fence..lang.."\r\n"):gsub("%[%[/ARCSEN_NATIVE%]%]","\n"..tail.."[[/ARCSEN_NATIVE]]"))
    end
    for _,lang in ipairs({"json","JSON",""}) do
        local text,slots=api.ProtectNativeResponse(wrap(lang,fence).."\n"..cat,{finishReason="STOP"})
        assert(#slots==2 and api.RestoreNativeResponse(text,slots)==fox.."\n"..cat)
    end
    for _,bad in ipairs({wrap("lua",fence),wrap("json",""),wrap("json",fence.."extra")}) do
        local _,slots=api.ProtectNativeResponse(bad.."\n"..cat,{finishReason="STOP"})
        assert(slots[1].issue and slots[#slots].text==cat)
    end
    print("P7 PASS paired JSON fences, non-JSON rejection, adjacent slot preservation")
end
''')
import json
def luau(x):
    if isinstance(x,dict):
        return "{"+",".join("["+json.dumps(k)+"]="+luau(v) for k,v in x.items())+"}"
    if isinstance(x,list):return "{"+",".join(map(luau,x))+"}"
    return json.dumps(x,ensure_ascii=False)
example=part("    illustration = [=[\n","]=],")
assert example.count("[[ARCSEN_NATIVE]]")==1
leaf=json.loads(example.split("[[ARCSEN_NATIVE]]")[1].split("[[/ARCSEN_NATIVE]]")[0])["layout"]["children"][0]
inject("test_geometry20.py","local ok,cost=validate(shapeSet)",'assert(validate('+luau(leaf)+'))\nprint("P7 PASS single illustration example JSON and geometry validation")')
