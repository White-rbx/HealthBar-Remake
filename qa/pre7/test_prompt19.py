"""Run live source routing and prompt assembly in Luau; no provider calls.
Peripheral runtime identity, render policy and scene guide are local fixtures.
"""
from pathlib import Path
import subprocess
import tempfile

source = Path("Arcsen.lua").read_text()
def part(a,b):
    i=source.index(a)
    return source[i:source.index(b,i)]
def literal(a):
    i=source.index(a)
    return source[i:source.index("]=]",i)+3]

suite=r'''
local n=0
local function check(ok,msg)n+=1;assert(ok,msg or tostring(n))end
local api={ChatPreferences={NewAIResponse=true},ChatData={a={Messages={}}},ChatUIMode="Don't",Workspace={}}
local loc={API=api}
local w=api.Workspace
local s={}
local images=true
api.NativeTools={allowed=function(scope)return scope=="Image" and images end}
api.CorePrompt='''+literal("CorePrompt = [=[").split(" = ",1)[1]+r'''
w.personal={Personality="Default"}
api.GetRuntimeIdentity=function()return "Arcsen AI" end
w.personalPrompt=function()return "" end
api.NativeMath={enabled=function()return true end}
local chart,art,scene=true,true,true
api.RenderPolicy={enabled=function(k)
    if k=="Charts" then return chart end
    if k=="Illustrations" then return art end
    if k=="Scene3D" then return scene end
    return true
end}
api.GetAllowAIPolicy=function()return {enabled=false}end
api.GenerativeUIPrompt="FIXTURE GENERATIVE GUIDE"
api.Scene3D={prompt=function()return "FIXTURE SCENE GUIDE"end}
'''+part("    function w.chatCore(compact)","    w.reactions=")+part("    local function contains(text,phrases)","    w.estimate=")+part("loc.API.NativeSchema = {","-- Shared offline lexer.")+part("loc.API.Portrait={}", "-- Per-chat search preference")+r'''
api.ReplyQuality={}
do
local q=api.ReplyQuality
'''+part("    function q.profile(text)","    -- A bounded grammar")+r'''
end
'''+literal("loc.API.NativeResponsePrompt = [=[")+'\n'+literal("loc.API.NativeResponseFullPrompt = [=[")+'\n'+part("loc.API.NativeCapabilityExamples = {","-- Editor integration reads saved tab files")+part("loc.API.IsChatUICreationRequest = function","-- Scan only a single JSON object.")+r'''
local function route(text,expected,intent)
    local r,_,_,scene,k=api.GetResponseRoute("a",text)
    check(r==expected,text.." route "..r)
    if intent then check(k==intent,text.." intent "..tostring(k)) end
    return scene
end
local function has(s,word)return s:find(word,1,true)~=nil end
for _,personality in ipairs({"Default","Literally Friend","Instructor"}) do
    w.personal.Personality=personality
    for _,text in ipairs({"Draw a fox","Can you sketch a cat?","วาดรูปสุนัขจิ้งจอก","Draw a house","Draw yourself"})do
        route(text,"Native","illustration")
        local prompt,sections,profile=api.BuildSystemPrompt("a",text)
        check(sections.Native and profile=="Illustration" and has(prompt,"IMAGE BY LAYOUT:") and has(prompt,"Complete examples for this capability:"),text)
        check(has(prompt,"Image by Layout available") and has(prompt,"IMPORTANT SECURITY RULES"))
    end
    for _,text in ipairs({"Hello","How to draw a fox?","Don't draw yourself","Explain Native UI","Draw a conclusion","Draw yourself text only"})do
        route(text,"Standard")
        local prompt,sections=api.BuildSystemPrompt("a",text)
        check(not sections.Native and has(prompt,"CAPABILITY STATUS:"),text)
    end
    route("Draw a bezier curve using Path2D","Native","illustration")
    route("Create an animated illustration using EditableImage","Native","animation")
    route("Explain EditableImage","Standard")
    local graphicsPrompt=api.BuildSystemPrompt("a","Draw a bezier curve using Path2D")
    check(has(graphicsPrompt,"Path2D") and has(graphicsPrompt,"tangents"))
    route("Create a color picker","Native","colors")
    route("Make a calculator","Native","composition")
    route("Draw a graph of sales","Native")
    route("Create a dashboard without generative UI","Native","composition")
    route("Show a pie chart","Native")
    route("Create a 3D house","Generative")
    route("Create a reactive chart using custom UI","Generative")
    local p,sections=api.BuildSystemPrompt("a","Create a color picker")
    check(sections.Native and has(p,"Color leaves:"))
    p,sections=api.BuildSystemPrompt("a","Create a calculator")
    check(sections.Native and has(p,"Derived:") and has(p,"Layout:"))
    p,sections=api.BuildSystemPrompt("a","Create a static table")
    check(sections.Native and has(p,"<arcsenNative"))
    p,sections=api.BuildSystemPrompt("a","Make a dashboard with a bar chart")
    check(sections.Native and not has(p,"Use this exact compact format once"))
    art=false
    p,sections=api.BuildSystemPrompt("a","Draw a fox")
    check(not sections.Native and has(p,"Image by Layout off") and not has(p,"IMAGE BY LAYOUT:"))
    art=true
    images=false
    p,sections=api.BuildSystemPrompt("a","Draw yourself")
    check(not sections.Native and has(p,"self-reference image permission is off"))
    images=true
    api.ChatPreferences.NewAIResponse=false
    p,sections=api.BuildSystemPrompt("a","Draw a fox")
    check(not sections.Native and has(p,"Enable New Look Response"))
    api.ChatPreferences.NewAIResponse=true
    check(api.CorePrompt:find("You are an AI assistant",1,true))
    if personality=="Literally Friend" then check(has(w.chatCore(false),"Chat casually"))
    else check(w.chatCore(false)==api.CorePrompt) end
end
api.ChatData.a.Messages={{role="user",text="Draw a fox",uiResponseRoute="Native",uiNativeIntent="illustration"}}
route("Try again","Native","illustration")
api.ChatData.a.NoSessionMemory=true
route("Try again","Standard")
api.ChatData.a.NoSessionMemory=false
api.ChatData.a.Messages={{role="user",text="Create a 3D house with joystick",uiResponseRoute="Generative",uiSceneIntent={move=true}}}
check(not route("Now mountain 3d","Generative").move)
check(not route("Next forest 3D","Generative").move)
check(route("Now mountain 3D with joystick","Generative").move)
check(not api.GetSceneIntent("What is a mountain in 3D?","a"))
check(not api.GetSceneIntent("Don't create 3D mountains","a"))
check(not api.GetSceneIntent("Draw a mountain without 3D","a"))
check(not api.GetSceneIntent("Now mountain 3d text only","a"))
'''+part("function loc.API.imageCapabilities(chat,active,displayOnly)","function loc.API.imageFailure")+r'''
api.WebTurn={get=function()return "Auto"end}
api.SearchImages=function()end
local caps=api.imageCapabilities({},false,true)
check(caps.nativeLayout and caps.illustrations and not caps.generativeUI and not caps.commonsSearch and caps.displayOnly)
art=false
caps=api.imageCapabilities({},false,true)
check(caps.nativeLayout and not caps.illustrations)
check(not api.ShouldSearchImages("Sketch a picture of a fox"))
check(api.ShouldSearchImages("Find a photo of a fox"))
print(n,"prompt routing and assembly checks passed")
art=true;chart=true;images=true
api.ChatPreferences.NewAIResponse=true
api.ChatData.a={Messages={}}
local vis=api.VisualIntent
do
    local before=n
    for _,persona in ipairs({"Default","Literally Friend"}) do
        w.personal.Personality=persona
        for _,query in ipairs({"Draw two separate images of an apple and a banana","Draw three separate pictures of a fox, wolf and cat"}) do
            route(query,"Native","illustration")
            check(not api.ShouldSearchImages(query))
            local prompt,sections=api.BuildSystemPrompt("a",query)
            check(sections.Native and has(prompt,"IMAGE BY LAYOUT"))
        end
    end
    w.personal.Personality="Default"
    print(n-before,"Pre.7.28 Android prompt routing fixture checks passed")
end
local priorCount=n
local function result(text,routeName,kind,mode,index,chatID)
    local r,_,_,scene,k,analysis=api.GetResponseRoute(chatID or "a",text,index)
    check(r==routeName,text.." route "..r)
    check(k==kind,text.." intent "..tostring(k))
    if mode then check(analysis and analysis.mode==mode,text.." mode") end
    return analysis
end
do
    local before=n
    result("Inspect my other chats","Standard",nil)
    result("Draw three separate pictures with explanations and a bar chart","Native","illustration","explicit-visual")
    result("วาด 3 ภาพ","Native","illustration","explicit-visual")
    result("Generate 2 animated images","Native","animation","explicit-visual")
    result("Generate two separate images","Native","illustration","explicit-visual")
    result("Do not draw two images","Standard",nil)
    check(vis.pictureCount("Three separate images")==3)
    check(vis.pictureCount("วาด 3 ภาพ")==3)
    check(not vis.pictureCount("Draw 3 apples on one canvas"))
    check(not vis.pictureCount("Draw 13 images"))
    local prompt=api.BuildSystemPrompt("a","Draw three separate pictures and a chart")
    check(has(prompt,"Separate pictures") and has(prompt,"440 geometry units combined"))
    print(n-before,"Pre.7.27 multi-panel routing checks passed")
    priorCount+=n-before
end
for _,text in ipairs({"Generate an apple","generate cat","Make a picture of a fox","Create an apple illustration",
    "generate a dog 😭🙏","วาดรูปหมาป่า","Draw 🍎","Draw the crying emoji 😭",[=[Draw "😭"]=]}) do
    result(text,"Native","illustration")
end
for _,text in ipairs({"😭","😭🙏💀","🥀","bruh 😭","Generate Lua code","Generate an API key","Generate a poem",
    "Generate a dog story","What is an apple?","Don't draw an apple","Draw a fox in SVG","Find a photo of an apple",
    "How to draw a dog?","Generate a random number","Write HTML for an apple"}) do
    result(text,"Standard",nil)
end
for _,text in ipairs({"draw 😭","draw a 😭","draw 🙏🏻","draw it","generate 😭"}) do
    result(text,"Standard",nil,"clarify-subject")
    local p,sections=api.BuildSystemPrompt("a",text)
    check(has(p,"ask what to draw") and not sections.Native)
end
check(vis.normalize("Draw a fox 😭🙏")=="draw a fox")
check(vis.normalize("Draw 🍎")=="draw 🍎")
check(vis.normalize("Draw the emoji 😭")=="draw the emoji 😭")
check(vis.normalize("Draw a fox 😵‍💫")=="draw a fox")
check(vis.normalize("Draw a fox 🙏🏻")=="draw a fox")
check(vis.normalize([=[Draw "😭"]=])==[=[draw "😭"]=])
for _,personality in ipairs({"Default","Literally Friend","Instructor"}) do
    w.personal.Personality=personality
    local p,sections=api.BuildSystemPrompt("a","Generate an apple 😭")
    check(sections.Intent and sections.Native and has(p,"Before answering") and has(p,"trailing reaction emojis"))
    check(has(p,"IMPORTANT SECURITY RULES") and has(p,"NATIVE OUTPUT REQUIRED: a drawing"))
    local optional=api.BuildSystemPrompt("a","Generate a zephyrlith")
    check(has(optional,"format is ambiguous") and has(optional,"IMAGE BY LAYOUT:") and not has(optional,"NATIVE OUTPUT REQUIRED"))
end
result("Generate a zephyrlith","Native",nil,"optional-illustration")
art=false
local p,sections=api.BuildSystemPrompt("a","Generate a zephyrlith")
check(not sections.Native and has(p,"Image by Layout is off"))
p,sections=api.BuildSystemPrompt("a","Generate an apple")
check(not sections.Native and has(p,"Image by Layout off"))
art=true
images=false
p,sections=api.BuildSystemPrompt("a","Generate a portrait of yourself 😭")
check(not sections.Native and has(p,"self-reference image permission is off"))
images=true
local a=api.ChatData.a
a.Messages={{role="user",text="Draw a car",uiResponseRoute="Native",uiNativeIntent="illustration"},
    {role="assistant",text="Selected reply"}}
local follow=result("now do dog","Native","illustration","new-subject")
check(follow.previous.index==1 and follow.previous.rendered==false)
result("draw 😭","Native","illustration","repeat")
result("make it spin","Native","animation","animate")
result("Makr it spin 😭","Native","animation","animate")
result("Make it bounce","Native","animation","animate")
result("Add text on it","Native","illustration","revision")
result("Draw a box with text on it","Native","illustration","explicit-visual")
result("สร้างภาพพร้อมข้อความบนวัตถุ","Native","illustration","explicit-visual")
do
    local bounce=api.BuildSystemPrompt("a","Make it bounce")
    check(has(bounce,"low/high/low") and has(bounce,"Play / Pause"))
    local text=api.BuildSystemPrompt("a","Draw a box with text on it")
    check(has(text,"type=text shape") and has(text,"IMAGE BY LAYOUT"))
    local reaction=api.BuildSystemPrompt("a","😭")
    check(#reaction<#api.CorePrompt and not has(reaction,"RESPONSE FORMAT AND ROUTING") and has(reaction,"ACTION APPROVAL"))
    local manual=api.BuildSystemPrompt("a","What is ProfileStatus?")
    check(has(manual,"account age"))
    print("Prompt fixture bytes, emoji / full core",#reaction,#api.CorePrompt)
end
result("make it blue","Native","illustration","revision")
result("Now generate a dog","Native","illustration","new-subject")
result("now do dog 😭🙏","Native","illustration","new-subject")
result("generate a poem","Standard",nil)
result("now do dog","Standard",nil,nil,nil,"b")
a.NoSessionMemory=true
result("now do dog","Standard",nil)
result("draw 😭","Standard",nil,"clarify-subject")
check(vis.memory(a,follow,1)==nil)
a.NoSessionMemory=false
a.IsHereChat=true
result("now do dog","Standard",nil)
check(vis.memory(a,follow,1)==nil)
a.IsHereChat=false
a.IsOpenChat=true
result("now do dog","Standard",nil)
a.IsOpenChat=false
api.PolicyReadOnly=true
result("now do dog","Standard",nil)
api.PolicyReadOnly=false
w.redact=function(x)return x end
local mem=vis.memory(a,follow,1)
check(mem and mem.previousUserRequest=="Draw a car" and mem.priorOutput=="request intent only")
check(vis.memory(a,follow,0).previousUserRequest==nil)
a.Messages[1].text="Draw a car with password hunter2"
check(vis.memory(a,follow,1).previousUserRequest==nil)
a.Messages[1].text="Draw a car"
-- The current selected message is the only response source; alternate archives are never traversed.
api.ParseNativeResponse=function(raw)
    if raw=="[[ARCSEN_NATIVE]]valid" then
        return {{kind="block",validated=true,panel={},data={type="interactive-panel",layout={type="group",children={{type="illustration"}}}}}}
    elseif raw=="[[ARCSEN_NATIVE]]invalid" then
        return {{kind="block",validated=false,panel={},data={type="interactive-panel",layout={type="group",children={{type="illustration"}}}}}}
    end
    return {}
end
a.Messages={{role="user",text="Generate a zephyrlith",uiResponseRoute="Native"},
    {role="assistant",text="[[ARCSEN_NATIVE]]valid"}}
follow=result("now do dog","Native","illustration","new-subject")
check(follow.previous.rendered and vis.memory(a,follow,1).priorOutput=="validated descriptor")
a.Messages[2].text="ordinary text"
a.ResponseVariants={old={Entries={{Messages={{role="assistant",text="[[ARCSEN_NATIVE]]valid"}}}}}}
result("now do dog","Standard",nil)
a.Messages[2].text="[[ARCSEN_NATIVE]]invalid"
result("now do dog","Standard",nil)
a.Messages[2].text="[[ARCSEN_NATIVE]]valid"
a.Messages[3]={role="user",text="What is an apple?",uiResponseRoute="Standard"}
a.Messages[4]={role="assistant",text="A fruit"}
result("now do dog","Standard",nil)
-- Retry/edit routing cannot read future messages.
result("now do dog","Native","illustration","new-subject",3)
a.Messages[3]={role="user",text="😭"}
result("now do dog","Native","illustration","new-subject")
result("now do dog","Native","illustration","new-subject",3)
local p,sections=api.BuildSystemPrompt("a","now do dog")
check(has(p,"Continue the previous visual task") and has(p,"IMAGE BY LAYOUT:") and sections.Intent)
api.ChatPreferences.NewAIResponse=false
p,sections=api.BuildSystemPrompt("a","now do dog")
check(not sections.Native and has(p,"Enable New Look Response"))
check(vis.retryOverride("Native","illustration",nil,false))
check(vis.retryOverride("Native","animation",nil,false))
check(vis.retryOverride("Native",nil,{mode="optional-illustration"},false))
check(vis.retryOverride("Standard",nil,{mode="clarify-subject"},false))
check(not vis.retryOverride("Native","illustration",nil,true))
check(not vis.retryOverride("Generative",nil,nil,false))
check(not vis.retryOverride("Native","composition",nil,false))
api.ChatPreferences.NewAIResponse=true
api.ChatData.a={Messages={}}
for _,text in ipairs({"Generate an orange juice recipe","Generate a fox description","I draw a fox","I can draw a fox","Do you like to draw cats?"}) do
    result(text,"Standard",nil)
end
result("now do dog","Standard",nil,"clarify-continuation")
local p=api.BuildSystemPrompt("a","now do dog")
check(has(p,"No relevant preceding visual task"))
check(vis.retryOverride("Standard",nil,{mode="clarify-continuation"},false))
api.ChatData.a.Messages={{role="user",text="Generate an apple",uiResponseRoute="Standard"},{role="assistant",text="old raw HTML"}}
local recovered=result("now do dog","Native","illustration","new-subject")
check(recovered.previous.rendered==false)
api.ChatData.a.Messages[1].text="How to draw an apple?"
result("now do dog","Standard",nil,"clarify-continuation")
api.ChatData.a.Messages[1].text="Draw a conclusion"
result("now do dog","Standard",nil,"clarify-continuation")
api.ChatData.a.Messages[1].text="Draw it"
result("now do dog","Standard",nil,"clarify-continuation")
''' + part("    w.branchData=function(chat,index,alternative)","    w.readVariants=function(raw)") + r'''
w.clean=function(x)return x end
w.id=function()return "branch" end
w.messageID=function(m)return m.WorkspaceID or "message" end
w.snapshot=function(m)return table.clone(m) end
w.cloneData=function(m)return table.clone(m) end
local branchSource={Title="Parent",ID="a",NoSessionMemory=true,NoGlobalMemory=true,ContextBudget="16 KB",Messages={{role="user",text="Draw a cat"}},TimeMarkers={}}
local child=w.branchData(branchSource,1)
check(child and child.NoSessionMemory and child.NoGlobalMemory and child.ContextBudget=="16 KB")
api.ChatData.branch=child
result("now do dog","Standard",nil,"clarify-continuation",nil,"branch")
local reaction=result("😭🙏","Standard",nil,"reaction-only")
check(vis.proseOnly(reaction))
check(vis.retryOverride("Standard",nil,reaction,false))
local prompt,sections=api.BuildSystemPrompt("a","😭🙏")
check(has(prompt,"reaction, not a creation command") and not sections.Native)
result("add 2+2","Standard",nil)
print(n-priorCount,"Pre.7.23 intent and working memory checks passed")
do
    local n0=n
    api.ChatData.guide={Messages={{role="user",text="Draw 😭"},{role="assistant",text="What should I draw for you?"}}}
    result("Rooster","Native","illustration","answered-drawing",3,"guide")
    result("hello","Standard",nil,nil,3,"guide")
    result("no","Standard",nil,nil,3,"guide")
    api.ChatData.guide.NoSessionMemory=true
    result("Rooster","Standard",nil,nil,3,"guide")
    local registry=api.Manual26
    check(registry.parse("[[ARCSEN_GUIDE:illustration]]")=="illustration")
    check(not registry.parse("[[ARCSEN_GUIDE:script]]"))
    check(not registry.parse("hey [[ARCSEN_GUIDE:graph]]"))
    check(not registry.parse("[[ARCSEN_GUIDE:graph]][[ARCSEN_GUIDE:plot]]"))
    art=false
    check(not registry.parse("[[ARCSEN_GUIDE:animation]]"))
    art=true
    local calls,manual=0,""
    api.SetThinkingStatus=function()end
    api.Request=function(messages,prompt)
        calls+=1;manual=prompt
        return "fixture",{}
    end
    local function current()return true end
    local function requestMeta()
        return {GuideOffered=true,ChatID="guide",ResponseRoute="Standard",AttachmentCount=0,NativeResponseEnabled=true,
            Message={text="Rooster"},WorkspaceSections={}}
    end
    for _,personality in ipairs({"Default","Literally Friend","Instructor"}) do
        w.personal.Personality=personality
        local meta=requestMeta()
        local ok,answer=registry.follow({},meta,"[[ARCSEN_GUIDE:animated_text]]",current)
        check(ok and answer=="fixture")
        check(meta.NativeIntent=="animation" and meta.VisualText and meta.ResponseRoute=="Native")
        check(has(manual,"IMAGE BY LAYOUT") and has(manual,"LOCAL BEHAVIOR"))
        check(has(manual,"Chat casually")==(personality=="Literally Friend"))
        check(not registry.follow({},meta,"[[ARCSEN_GUIDE:graph]]",current))
    end
    check(calls==3)
    local meta=requestMeta();meta.PublicURL="fixture"
    check(not registry.follow({},meta,"[[ARCSEN_GUIDE:graph]]",current))
    check(not registry.follow({},requestMeta(),"[[ARCSEN_GUIDE:graph]]",function()return false end))
    check(calls==3)
    api.Request=function()return "[[ARCSEN_GUIDE:graph]]" end
    check(not registry.follow({},requestMeta(),"[[ARCSEN_GUIDE:graph]]",current))
    print(n-n0,"Pre.7.26 guide and clarification checks passed")
end

'''+part("loc.API.NativeTools={}","-- Session playlist, numeric Roblox asset IDs only.")+r'''
local tools=api.NativeTools
assert(not tools.allowed("ExplorerWorld"))
assert(tools.setAllowed("ExplorerWorld",true) and tools.allowed("ExplorerWorld"))
tools.setAllowed("Inspector",false)
assert(not tools.allowed("ExplorerWorld") and not tools.setAllowed("ExplorerWorld",true))
tools.setAllowed("Inspector",true)
assert(not tools.allowed("ExplorerWorld"))
print("Explorer scope fixture passed")
'''
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/"prompt19.luau"
    path.write_text(suite)
    subprocess.run(["luau",str(path)],check=True)
