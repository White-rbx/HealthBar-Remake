from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
def inject(f, anchor, code, path):
    src=Path('qa/pre7/'+f).read_text()
    assert src.count(anchor)==1,anchor
    out=src.replace(anchor,code+'\n'+anchor,1)
    p=path/f
    p.write_text(out)
    print("==",f,flush=True)
    for line in subprocess.check_output(["python3",str(p)],text=True).splitlines():
        if line.startswith("AUDIT"):print(line)
with TemporaryDirectory() as t:
    p=Path(t)
    inject("test_finale28.py","local task={wait=function()end,spawn=function(fn)fn()end}",r'''
-- Read-only release probes: real recovery helper, fixture provider only.
local function auditMeta()
    return {NativeIntent="illustration",PictureCount=3,PictureSubjects=names(q14),NativeResponseEnabled=true,AttachmentCount=0,RecoveryLimit=5}
end
local withProse=fox.."\nBEFORE_BROKEN\n"..broken.."\nAFTER_BROKEN\n"..cat
local raw2,entries2=api.ProtectNativeResponse(withProse,{finishReason="STOP"})
local m2=auditMeta()
local _,_,err2,issue2,keep2=api.ResolveUIResponse(raw2,{},m2,entries2)
assert(err2 and keep2 and issue2)
api.Request=function()return wolf,{finishReason="STOP"}end
local fixed2=recovery.fillPictures(raw2,entries2,m2,{Token=4096},function()return true end)
assert(fixed2,"named-picture recovery should succeed on fixture")
local rendered2=api.RestoreNativeResponse(fixed2.prose,fixed2.protected)
local beforeAt=assert(rendered2:find("BEFORE_BROKEN",1,true))
local repairedAt=assert(rendered2:find(wolf,1,true))
local afterAt=assert(rendered2:find("AFTER_BROKEN",1,true))
assert(beforeAt<repairedAt and repairedAt<afterAt)
print("AUDIT SLOT placement",beforeAt<repairedAt and repairedAt<afterAt and "PASS" or "FAIL",beforeAt,repairedAt,afterAt)
local raw3,entries3=api.ProtectNativeResponse(original,{finishReason="STOP"})
local m3=auditMeta()
api.ResolveUIResponse(raw3,{},m3,entries3)
local auditCalls=0
api.Request=function()
    auditCalls+=1
    return auditCalls==1 and cat or wolf,{finishReason="STOP"}
end
local first=recovery.fillPictures(raw3,entries3,m3,{Token=4096},function()return true end)
local second=recovery.fillPictures(raw3,entries3,m3,{Token=4096},function()return true end)
print("AUDIT RETRY budget",first and "PASS" or "FAIL",auditCalls,m3.RecoveryAttempt,m3.RecoveryLimit)
assert(first and not second and auditCalls==2 and m3.RecoveryAttempt==2)
for _,case in ipairs({"repeat","disabled","offline","revoked"}) do
    local m=auditMeta()
    if case=="disabled" then m.RecoveryLimit=0 end
    local calls=0
    api.Request=function()
        calls+=1
        if case=="offline" then return nil,{status=503} end
        return cat,{finishReason="STOP"}
    end
    local result=recovery.fillPictures(raw3,entries3,m,{Token=4096},function()return case~="revoked" or calls==0 end)
    assert(not result and calls==(case=="repeat" and 2 or case=="disabled" and 0 or 1),case..tostring(calls))
end
print("AUDIT retry stop conditions PASS")
''',p)
    inject("test_geometry20.py",'print(n,"geometry validation and rendering fixture checks passed")',r'''
local boundaries={{value=0,pass=false},{value=.5,pass=false},{value=1,pass=true},{value=24,pass=true},{value=25,pass=false},{value="2",pass=false},{pass=true}}
local tested=0
for _,case in ipairs(boundaries) do
    local shape={type="ellipse",x=10,y=10,width=50,height=25,fill={12,34,56},stroke={0,0,0},strokeWidth=case.value}
    local desc={type="illustration",label="fixture",viewBox={100,100},shapes={shape}}
    local errorPath,errorCode
    local accepted=art.validate(desc,"$",function(path,code)errorPath,errorCode=path,code;return false end,{})
    assert((accepted==true)==case.pass)
    if not case.pass then assert(errorCode=="ART_PROPERTY" and errorPath=="$.shapes[1].strokeWidth")end
    tested+=1
end
print("AUDIT STROKE boundaries PASS",tested)
local guide=art.guide()
assert(guide:find("strokeWidth is optional, a number from 1 to 24",1,true))
''',p)
    inject("test_native_layout28_patch3.py",'print(n,"Pre.7.28 patch 3 native failure and compact layout checks passed")',r'''
local cases=0
local scales={0.5,0.75,1,1.15,1.5,2}
for logical=160,1120,8 do
    for count=1,12 do
        for _,factor in ipairs(scales) do
            local parent={FindFirstChildOfClass=function()return {Scale=factor}end}
            local host={Parent=parent,AbsoluteSize={X=logical*factor,Y=100*factor}}
            local width=api.LayoutUnits.width(host)
            local cols,cell=api.NativeBatch.plan(width,count)
            assert(cols>=1 and cols<=3 and cols<=count)
            assert(cols*cell+(cols-1)*8 <= math.floor(width))
            local heights={}
            for i=1,count do heights[i]=35+((i*19+logical)%208)end
            local positions,height=api.NativeBatch.positions(cols,cell,heights)
            for i,xy in ipairs(positions)do
                assert(xy.x>=0 and xy.y>=0 and xy.x+cell<=math.floor(width) and xy.y+heights[i]<=height)
                for j=i+1,count do
                    local p2=positions[j]
                    assert(xy.x+cell<=p2.x or p2.x+cell<=xy.x or xy.y+heights[i]<=p2.y or p2.y+heights[j]<=xy.y)
                end
            end
            cases+=1
        end
    end
end
print("AUDIT RESPONSIVE non-overlapping layout scenarios PASS",cases)
''',p)
    source=Path("Arcsen.lua").read_text()
    store=source[source.index("    loc.API.SettingsStore={}"):source.index("    w.personalPath=")]
    test=p/'store.luau'
    test.write_text(r'''
local files,writes,waiting={},0,{}
local task={delay=function(_,f)table.insert(waiting,f)end}
local function ding()end
local function readfile()end
local file="ExperienceSettings/Arcsen/ArcsenSettings.json"
local fail
local w={personal={On=true},personalize=table.clone,read=function(k)return files[k]end,
write=function(k,v) if fail==k then return false end writes+=1 files[k]=v return true end}
local api={Active={Key="secret",Token=300,Model="model",Temperature=.5},Draft={},
ChatPreferences={Style="Instant",APIKey="secret"},NormalizeChatPreferences=table.clone,
DisplayTimeFormat="12Hours (AM/PM)",NativePlaylist={volume=2,speed=.75,loop=true},
ProviderByModel={model=true},Rows={Model={Button={}},Token={Input={},Label={}},Temperature={Input={},Label={}}},
GetTemperatureLabel=function()return "T"end,GetModelMaxTokens=function()return 250 end,
GetTemperatureMax=function()return 2 end,ApplyChatBackgroundTransparency=function()end}
local loc={API=api}
local function boot()
''' +store+r'''
    local s=loc.API.SettingsStore
    s.ready=true
    return s
end
local s=boot()
s.historySort="Oldest Activity"
s.queue() s.queue()
waiting[1]() assert(writes==0)
waiting[2]() assert(writes==2)
local d=files[file]
assert(d.Tools.Audio.Volume==2 and d.Tools.Audio.Loop and d.Tools.Audio.PlaybackSpeed==.75)
assert(d.ChatSettings.Style=="Instant" and not d.ChatSettings.APIKey)
assert(not d.APISettings.SaveEnabled and not d.APISettings.Model)
assert(s.flush() and writes==2)
s.optIn=true assert(s.flush())
assert(files[file].APISettings.Model=="model" and not files[file].APISettings.Key)
files[file]={SchemaVersion=1}
s=boot()
assert(s.historySort=="Oldest Activity")
api.DisplayTimeFormat=""
s.apply(s.data)
assert(s.optIn and api.Draft.Token==250 and api.Draft.Temperature==.5 and api.DisplayTimeFormat=="12Hours (AM/PM)")
s.optIn=false
fail=file..".bak"
assert(not s.flush())
fail=nil
assert(s.flush() and not files[file..".bak"].APISettings.Model and not files[file].APISettings.Model)
api.PolicyReadOnly=true
assert(not s.flush())
api.PolicyReadOnly=false
files[file]={SchemaVersion=3}
s=boot()
assert(s.locked and not s.flush())
print("AUDIT settings fixtures PASS")
''')
    subprocess.run(["luau",str(test)],check=True)
