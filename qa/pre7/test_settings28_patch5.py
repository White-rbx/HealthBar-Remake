"""Run from the repository root with Luau on PATH."""
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
src=Path('Arcsen.lua').read_text()
def extract(start,end):
    i=src.index(start)
    return src[i:src.index(end,i)]
with TemporaryDirectory() as root:
    def inject(test,anchor,body):
        source=Path('qa/pre7/'+test).read_text()
        assert source.count(anchor)==1
        file=Path(root)/test
        file.write_text(source.replace(anchor,body+'\n'+anchor))
        result=subprocess.check_output(['python3',str(file)],text=True)
        assert 'P5 PASS' in result
        print(*[line for line in result.splitlines() if line.startswith('P5 PASS')])
    inject('test_recovery.py','visible.Messages[1].text=string.rep("ก",8100)',r'''
local prior=api.ChatData
local first=chatWith("remember air")
local second=chatWith("remember water")
for i=1,11 do table.insert(second.Messages,{role="user",text="extra"}) end
local excluded=chatWith("hidden")
excluded.NoGlobalMemory=true
api.ChatData={a=first,b=second,c=excluded}
api.MemoryStatusLabel={Parent=true}
Color3={fromRGB=function()end}
local selected={}
local transcript=api.CollectMemoryTranscript(nil,nil,nil,selected)
assert(#selected==2 and not transcript:find("hidden"))
local parts,count=api.MemoryChunks(transcript)
assert(#parts==1 and count==13 and parts[1]:find("conversation 2",1,true))
answers={good}
api.ReviewCurrentMemory()
assert(saved==good and api.MemoryStatusLabel.Text:find("2 tabs · 13 user messages",1,true))
local ticket={seen={[first.Messages[1]]=123}}
first.Messages[1].timestamp=123
local fresh={}
api.CollectMemoryTranscript(ticket,nil,nil,fresh)
assert(#fresh==1 and fresh[1]=="b")
saved=nil
answers={good}
alter=function()api.ChatData.d=api.ChatData.b;api.ChatData.b=nil end
api.ReviewCurrentMemory()
assert(not saved and api.MemoryStatusLabel.Text:find("failed"))
local chunks,n=api.MemoryChunks("[Separate conversation]\n"..string.rep("ก",26000).."\n[Separate conversation]\nlast")
assert(n==2 and #chunks>=4)
for _,part in ipairs(chunks)do assert(#part<=24000 and utf8.len(part)) end
assert(chunks[#chunks]:find("conversation 2",1,true))
api.ChatData=prior
api.MemoryStatusLabel=nil
alter=nil
print("P5 PASS cross-tab review, source changes, incremental filtering and UTF-8")
''')
    inject('test_release28_patch4.py','files[file]={SchemaVersion=3}',r'''
files[file]={SchemaVersion=1,Appearance={UserColor={1,2,3}},ChatSettings={Style="Instant"},
IntelligentAndNativeUI={Rendering={Quality="Custom"}},Personalization={},APISettings={SaveEnabled=false},Audio={Volume=.4,PlaybackSpeed=1}}
s=boot()
s.apply(s.data)
assert(api.ChatPreferences.UserColor[2]==2 and s.data.Tools.Audio.Volume==.4)
api.ToolSuggestionsOff=true
api.ReviewHours=6
api.LastSummaryCheck=123
api.AutoSummary={grant=true}
assert(s.flush())
local out=files[file]
assert(out.SchemaVersion==2 and out.ArcsensSandbox.ToolSuggestionsOff and out.MemorySummary.CooldownHours==6)
assert(not out.MemorySummary.AutoSummary and not out.ArcsensSandbox.grant and not out.APISettings.Model)
api.AutoSummary=nil;api.ReviewHours=1;api.ToolSuggestionsOff=nil
s=boot();s.apply(s.data)
assert(api.ReviewHours==6 and api.LastSummaryCheck==123 and not api.AutoSummary and api.ToolSuggestionsOff)
api.ChatPreferences.RenderPresets={1}
s.resetPreferences(true)
assert(api.ChatPreferences.UserColor and api.ChatPreferences.RenderPresets[1] and not api.ChatPreferences.Rendering)
api.ChatPreferences.Rendering={Quality="Custom"}
s.resetPreferences(false)
assert(not api.ChatPreferences.UserColor and api.ChatPreferences.Rendering.Quality=="Custom")
print("P5 PASS migration, preferences, isolated resets and session grants")
''')
    helpcode=extract("    function ui.Help(detail,extra)","    local interaction")
    test=Path(root)/'help.luau'
    test.write_text(r'''
local vector={create=function(x,y,z)return setmetatable({y=y},{__sub=function(a,b)return {Magnitude=math.abs(a.y-b.y)} end})end}
local ui,scroll={}, {CanvasPosition=vector.create(0,0,0)}
local function signal()return {Connect=function(self,f)self.fire=f end}end
local frame={ZIndex=100,FindFirstAncestorWhichIsA=function()return scroll end}
local txt={Size={X={Scale=1,Offset=-100}},ZIndex=101,FindFirstChildOfClass=function()end,GetPropertyChangedSignal=signal}
local inside={Visible=true,Position={Y={Offset=25}},GetPropertyChangedSignal=signal}
local help
local Instance={new=function(kind)
    local obj={InputBegan=signal(),Activated=signal(),InputChanged=signal()}
    if kind=="TextLabel" then help=obj end
    return obj
end}
local Enum={Font={},TextXAlignment={},AutomaticSize={},UserInputType={Touch="Touch"}}
local Color3={fromRGB=function()end}
local UDim={new=function()end}
local UDim2={new=function()end,fromOffset=function(x,y)return {X=x,Y=y}end}
local function Corner()end
'''+helpcode+r'''
local e={Position=vector.create(0,0,0),UserInputType="Touch"}
ui.Help("test",58)
local b=ui.Information
assert(b.Text=="i" and b.ZIndex>101 and not help.Visible and help.Position.Y==83)
b.InputBegan.fire(e)
scroll.CanvasPosition=vector.create(0,18,0)
b.Activated.fire(e)
assert(not help.Visible)
b.InputBegan.fire(e)
e.Position=vector.create(0,12,0)
b.InputChanged.fire(e)
b.Activated.fire(e)
assert(not help.Visible)
b.InputBegan.fire(e)
b.Activated.fire(e)
assert(help.Visible and inside.Visible)
b.InputBegan.fire(e)
b.Activated.fire(e)
assert(not help.Visible and inside.Visible)
print("P5 PASS help tap, drag, scroll, ZIndex and independent input")
''')
    subprocess.run(['luau',str(test)],check=True)
