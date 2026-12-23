"""Exercise production art validation and recovery with fixed offline JSONDecode fixtures."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

src = Path("Arcsen.lua").read_text(encoding="utf-8")
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]

suite=r'''
local api={}
local loc={API=api}
local s={HttpService={}}
local recovery={}
''' + part("loc.API.NativeSchema = {","-- Shared offline lexer.") + part(
    "loc.API.ValidateNativeRecoveryObject = function", "loc.API.ProtectNativeResponse = function"
) + part("loc.API.NativeComponentIssue = function","loc.API.NativeResponsePlain = function") + part(
    "    local nativeOpen,nativeClose=", "    recovery.envelope=envelope"
) + r'''
local n=0
local function check(ok)n+=1;assert(ok,"art check "..n)end
local function make(count,stroke)
    local shapes={}
    for i=1,count do
        shapes[i]={type="ellipse",x=i,y=3,width=20,height=10,fill={20,40,80},stroke=stroke}
    end
    local leaf={type="illustration",label="Fixture",viewBox={100,100},shapes=shapes}
    return {type="interactive-panel",states={},layout={type="group",children={leaf}}}
end
local good=make(18)
local heavy=make(14,{10,20,30})
local defs,_,err,cost=api.ValidateNativeInteractivePanel(good)
check(defs and cost==216)
local _,_,failure=api.ValidateNativeInteractivePanel(heavy)
check(failure and failure.code=="ART_BUDGET")
local tooMany=make(49)
local _,_,limit=api.ValidateNativeInteractivePanel(tooMany)
check(limit and limit.code=="ART_SHAPES")
local json='{"type":"interactive-panel"}'
local doc=good
function s.HttpService:JSONDecode(body)assert(body==json);return doc end
local block=nativeOpen..json..nativeClose
check(envelope(block,true)==block)
check(envelope("[[ARCSEN_STATE:Good]] "..block,true)==block)
local fence=string.rep(string.char(96),3)
check(envelope(nativeOpen..fence.."json\n"..json.."\n"..fence..nativeClose,true)==block)
check(not envelope(block..block,true))
check(not envelope("prose "..block,true))
check(not envelope(block.." trailing",true))
check(not envelope(nativeOpen..'{"LocalScriptLua":"x"}'..nativeClose,true))
doc=heavy
local replacement,problem=envelope(block,true)
check(not replacement and problem.code=="ART_BUDGET")
print(n,"art checks passed")
'''
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"art.luau"
    path.write_text(suite,encoding="utf-8")
    subprocess.run(["luau",str(path)],check=True)
