#!/usr/bin/env python3
"""Offline RC.1.2.3/Pre.1 reasoning-Off request body and retry regression.
Only extracted pure application logic is executed. No API, network, or host.
Usage: python3 tests/run-arcsen-pre1-off-parity.py [candidate.lua] [baseline.lua]
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import sys
import unittest

paths=sys.argv[1:]
sys.argv=sys.argv[:1]
CANDIDATE=Path(paths[0]).read_text(encoding="utf-8") if paths else (Path(__file__).resolve().parents[1]/"Arcsen.lua").read_text(encoding="utf-8")
BASELINE=Path(paths[1]).read_text(encoding="utf-8") if len(paths)>1 else None
SOURCES=[CANDIDATE]+([BASELINE] if BASELINE else [])

def part(source,start,stop,offset=0):
    a=source.index(start,offset)
    return source[a:source.index(stop,a+len(start))]

def run_lua(code):
    lib=C.CDLL(C.util.find_library("lua5.4") or "liblua5.4.so.0")
    lib.luaL_newstate.restype=C.c_void_p
    lib.luaL_openlibs.argtypes=[C.c_void_p]
    lib.lua_close.argtypes=[C.c_void_p]
    lib.luaL_loadstring.argtypes=[C.c_void_p,C.c_char_p]
    lib.luaL_loadstring.restype=C.c_int
    lib.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_int64,C.c_void_p]
    lib.lua_pcallk.restype=C.c_int
    lib.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p]
    lib.lua_tolstring.restype=C.c_char_p
    state=lib.luaL_newstate()
    if not state: raise RuntimeError("Lua allocation failed")
    try:
        lib.luaL_openlibs(state)
        status=lib.luaL_loadstring(state,code.encode("utf-8")) or lib.lua_pcallk(state,0,0,0,0,None)
        if status: raise AssertionError(lib.lua_tolstring(state,-1,None).decode("utf-8"))
    finally: lib.lua_close(state)

MOCK="""
local now=1000
os.clock=function() return now end
math.clamp=function(v,a,b) return math.max(a,math.min(b,v)) end
local loc={API={ProviderByModel={},Models={},Active={Model="gemini-3.6-flash"},ChatData={},PolicyReadOnly=false}}
local api=loc.API
api.GetModelMaxTokens=function() return 65536 end
api.GetTemperatureMax=function() return 2 end
api.BuildProviderMessageContent=function(item) return item.content end
"""

def fixture(source,body):
    models=part(source,"loc.API.ProviderModels = {","loc.API.Active = table.clone(loc.API.Default)")
    policy=part(source,"loc.API.ThinkingPreference={}","loc.API.SyntaxKeywords = {") if "loc.API.ThinkingPreference={}" in source else ""
    retry=part(source,"function loc.API.SafeRetryOptions(config)","loc.API.UIRecovery={}")
    # Extract only the actual body constructor, not URL building or transport.
    start='    elseif loc.API.RequestProvider == "Gemini" then\n        loc.API.RequestContents = {}'
    construction=part(source,start,"        loc.API.RequestURL =",source.index("loc.API.PerformRequest = function("))
    construction=construction.replace('    elseif loc.API.RequestProvider == "Gemini" then','    if loc.API.RequestProvider == "Gemini" then',1)+"    end\n"
    integration=""
    if policy:
        integration=part(source,'    -- Only the owned chat turn can request extra reasoning;', "    local payload=loc.API.EncodeProviderPayload")
    readers=part(source,"loc.API.ReadGeminiResponse = function(data)","loc.API.GetProviderFinishReason = function(")
    wrapper="""
local think=api.ThinkingPreference
local function config()
    return {Model="gemini-3.6-flash",Token=4096,Temperature=.7,APIKey="fixture-not-a-secret"}
end
local function build(config,messages,purpose,owned)
    local requestMeta=owned and {ChatID="fixture"} or nil
    api.RequestProvider="Gemini"
    api.RequestModel=config.Model
    api.RequestSystem="fixture instructions"..(think and think.instruction(config.ThinkHarderLevel) or "")
    api.RequestToken=config.Token
    api.RequestTemperature=config.Temperature
    api.RequestUsagePurpose=purpose or "Chat"
"""
    post="""
    return api.RequestBody
end
local function equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local expected={
    systemInstruction={parts={{text="fixture instructions"}}},
    contents={{role="user",parts={{text="hello"}}}},
    generationConfig={maxOutputTokens=4096,temperature=.7}
}
local single={{role="user",content="hello"}}
"""
    run_lua(MOCK+models+policy+retry+readers+wrapper+construction+integration+post+body)

class OffParity(unittest.TestCase):
    def both(self,body):
        for source in SOURCES: fixture(source,body)

    def test_new_chat_off(self):
        self.both("""
local c=config()
if think then assert(think.claim(c)=="Off") end
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_explicit_off(self):
        self.both("""
local c=config()
if think then assert(think.choose("Off",true) and think.claim(c)=="Off") end
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_legacy_retry(self):
        self.both("""
local c=config()
assert(api.ApplyRetryOptions(c,{Model="gemini-3.6-flash",Token=4096,Temperature=.7}))
if think then assert(think.claim(c)=="Off") end
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_retry_current_off(self):
        self.both("""
local saved=api.SafeRetryOptions(config())
assert(saved.APIKey==nil)
local c=config()
assert(api.ApplyRetryOptions(c,saved))
if think then assert(think.claim(c)=="Off") end
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_explicit_off_overrides_saved_high(self):
        fixture(CANDIDATE,"""
local c=config()
assert(api.ApplyRetryOptions(c,{Model=c.Model,Token=4096,Temperature=.7,ThinkHarderLevel="High"}))
assert(think.choose("Off",true) and think.claim(c)=="Off")
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_retry_other_provider_rejected(self):
        self.both("""
local c=config()
assert(not api.ApplyRetryOptions(c,{Model="gpt-6-luna",Token=4096,Temperature=.7}))
assert(c.Model=="gemini-3.6-flash")
""")

    def test_text_history(self):
        self.both("""
local c=config()
local messages={{role="user",content="first"},{role="assistant",content="answer"},{role="user",content="next"}}
local body=build(c,messages,"Chat",true)
assert(#body.contents==3 and body.contents[2].role=="model")
assert(body.contents[3].parts[1].text=="next")
assert(equal(body.generationConfig,expected.generationConfig))
""")

    def test_structured_content_fixture(self):
        self.both("""
local c=config()
local parts={{text="fixture one"},{text="fixture two"}}
local body=build(c,{{role="user",content=parts}},"Chat",true)
assert(equal(body.contents[1].parts,parts))
assert(equal(body.generationConfig,expected.generationConfig))
""")

    def test_invalid_reasoning_value_defaults_off(self):
        fixture(CANDIDATE,"""
local c=config()
c.ThinkHarderLevel="unknown"
assert(think.claim(c)=="Off")
assert(equal(build(c,single,"Chat",true),expected))
""")

    def test_off_does_not_consume_quota(self):
        fixture(CANDIDATE,"""
for i=1,4 do
    local c=config()
    assert(think.choose("Off",true) and think.claim(c)=="Off")
end
assert(think.prune()==0)
""")

    def test_visible_response_same(self):
        self.both("""
local answer=api.ReadGeminiResponse({candidates={{content={parts={{text="visible"}}}}}})
assert(answer=="visible")
""")

    def test_thought_block_not_exposed(self):
        fixture(CANDIDATE,"""
local answer=api.ReadGeminiResponse({candidates={{content={parts={{thought=true,text="not visible"},{text="visible"}}}}}})
assert(answer=="visible")
""")

    @unittest.skipIf(BASELINE is None,"Supply RC.1.2.3 source to compare immutable source sections")
    def test_baseline_body_and_model_definition_unchanged(self):
        for start,stop in [
            ("loc.API.ProviderModels = {","loc.API.Active = table.clone(loc.API.Default)"),
            ("    Default = {","    Models = {}"),
            ("    MaxTokensByModel = {","    ChatData = {}"),
            ('    elseif loc.API.RequestProvider == "Gemini" then\n        loc.API.RequestContents = {}',"        loc.API.RequestURL ="),
            ("loc.API.SupportsRequestTemperature = function(modelName)","loc.API.GetTemperatureLabel")
        ]:
            self.assertEqual(part(CANDIDATE,start,stop),part(BASELINE,start,stop))

if __name__=="__main__":
    unittest.main(verbosity=2)
