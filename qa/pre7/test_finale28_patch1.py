"""Offline tests for memory evidence, newest-first view ordering, wave timing and Sound property controls."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
suite=r'''
local loc={API={}}
local api=loc.API
local n=0
local function check(x)n+=1;assert(x,"patch1 case "..n)end
local tab={}
'''+part('    function tab.intent(raw)','    local function quote(')+part('    function tab.recallQuestion(query)','    function tab.compactPrompt(')+r'''
local empty={globalSummary="off"}
local outbound={{role="user",content="Inspect my other chats"}}
local denied={NoGlobalMemory=true}
check(tab.emptyRecall(denied,empty,outbound,outbound[1].content):find("Global Memory is off",1,true)~=nil)
check(tab.emptyRecall({},empty,outbound,"Do you remember my project?")~=nil)
check(tab.intent("Do you remember my project?")=="auto")
check(not tab.emptyRecall({},empty,outbound,"Can you remember this for later?"))
check(not tab.emptyRecall({},empty,outbound,"Draw a cat"))
check(not tab.emptyRecall({}, {globalSummary="provided"},outbound,outbound[1].content))
check(not tab.emptyRecall({}, {globalSummary="excerpt"},outbound,outbound[1].content))
check(not tab.emptyRecall({}, {otherChatQuotes={{Content="project"}}},outbound,outbound[1].content))
local prior={{role="user",content="The project is called KaloPear"}, {role="assistant",content="Maybe"}, {role="user",content="What do you remember?"}}
check(not tab.emptyRecall({},empty,prior,prior[3].content))
check(tab.emptyRecall({},empty,prior,"Inspect my other chats")~=nil)
check(tab.emptyRecall({},empty,{{role="assistant",content="I remember everything"},outbound[1]},"What do you remember?")~=nil)
check(tab.emptyRecall({},empty,outbound,"จำได้ไหม")~=nil)
'''+part('loc.API.HereWindow=function','loc.API.RenderChat = function')+r'''
local rows={}
local page=api.HereWindow("here",881,1000,true,rows,function()end)
page.orderBase=7;page.orderFirst=881
for i=1000,881,-1 do rows[i]={body={LayoutOrder=page.order(i)}} end
check(rows[881].body.LayoutOrder==9 and rows[1000].body.LayoutOrder==247)
check(page.advance(1001,true) and not rows[881] and page.order(1001)==249)
check(page.order(1001)-1>page.order(1000))
check(not page.advance(1002,false) and page.paused)
'''+part('loc.API.AudioWave={','-- Native audio views subscribe')+r'''
local wave=api.AudioWave
check(wave.Count==66 and wave.Interval==.03 and wave.Spacing==.65)
check(wave.XScale==.015 and wave.UIScale==1 and wave.Amplitude==.85)
check(math.abs(wave.XScale*(1-wave.Spacing)-.00525)<1e-10)
check(wave.amplitude(0)==0 and wave.amplitude(500)==.85 and wave.amplitude(50000)==.85)
for _,hz in ipairs({30,60,120}) do
    local t,count=0,0
    for i=1,hz*6 do
        local due;t,due=wave.advance(t,1/hz)
        if due then count+=1 end
        assert(t>=0 and t<wave.Interval)
    end
    check(count<=201 and count>=math.min(hz*6-1,199))
end
local _,due=wave.advance(0,1)
check(due)
local elapsed;elapsed,due=wave.advance(0,.010)
check(not due and elapsed==.010)
local destroyed,created,played=0,0,0
local Instance={new=function(kind)
    assert(kind=="Sound")
    created+=1
    local props={}
    return setmetatable({Destroy=function()destroyed+=1 end,Play=function()played+=1 end},{
        __index=props,
        __newindex=function(_,k,v)
            if k=="PlaybackSpeed" then props[k]=math.min(v,8)
            else props[k]=v end
        end})
end}
api.NativePlaylist={}
local playlist=api.NativePlaylist
'''+part('    function playlist.validAudio(volume,speed)','    local function trackOf(')+r'''
check(playlist.validateValues(100,3.25))
check(playlist.validateValues(0,.25))
check(playlist.validateValues(75,0))
check(not playlist.validateValues(101,1))
check(not playlist.validateValues(-1,1))
check(not playlist.validateValues(25,0/0))
check(not playlist.validateValues(25,math.huge))
check(not playlist.validateValues(25,-1))
check(not playlist.validateValues(25,9))
check(created==destroyed and played==0)
local tools={releaseAudio=function()end,watch=function()return function()end end}
api.NativeTools=tools
local c_scr={Destroying={Connect=function()end}}
local saves=0
playlist.persist=function()saves+=1 end
'''+part('loc.API.NativeAudioSession={}','-- Scale-only loudness bars.')+r'''
local audio=api.NativeAudioSession
check(audio.setValues(80,3.25))
check(audio.snapshot().volume==.8 and audio.snapshot().speed==3.25 and saves==1)
check(not audio.setValues(80,9) and audio.snapshot().speed==3.25 and saves==1)
check(audio.setValues(10,.125) and audio.snapshot().speed==.125 and saves==2)
check(created==destroyed and played==0)
print(n,"Pre.7.28 patch 1 runtime helper checks passed")
'''
with TemporaryDirectory() as tmp:
    f=Path(tmp)/"patch1.luau"
    f.write_text(suite)
    subprocess.run(["luau",str(f)],check=True)
