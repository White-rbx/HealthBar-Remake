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
