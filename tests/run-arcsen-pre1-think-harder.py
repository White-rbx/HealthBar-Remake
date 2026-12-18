#!/usr/bin/env python3
"""Pre.1 F04: execute original-source policy, provider body construction,
retry sampling and text readers under Lua 5.4 with local fixtures only.
No credentials, real provider connections, Roblox host, or full Luau build.
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import sys
import unittest

SOURCE=Path(sys.argv.pop(1)).read_text(encoding="utf-8") if len(sys.argv)>1 else (Path(__file__).resolve().parents[1]/"Arcsen.lua").read_text(encoding="utf-8")

def part(start,stop,offset=0):
    a=SOURCE.index(start,offset)
    return SOURCE[a:SOURCE.index(stop,a+len(start))]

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
local loc={API={ProviderByModel={},Models={},Active={Model="gpt-6-luna"},ChatData={},PolicyReadOnly=false}}
local api=loc.API
"""
def fixture(body):
    models=part("loc.API.ProviderModels = {","loc.API.Active = table.clone(loc.API.Default)")
    policy=part("loc.API.ThinkingPreference={}","loc.API.SyntaxKeywords = {")
    retry=part("function loc.API.SafeRetryOptions(config)","loc.API.UIRecovery={}")
    temperature=part("loc.API.SupportsRequestTemperature = function(modelName)","loc.API.GetTemperatureLabel = function(modelName)")
    construction=part('    if loc.API.RequestProvider == "OpenAI" then',"    local payload=loc.API.EncodeProviderPayload",SOURCE.index("loc.API.PerformRequest = function("))
    readers=part("loc.API.ContentText = function(value)","loc.API.GetProviderFinishReason = function(")
    pre="""
local think=api.ThinkingPreference
api.GetModelMaxTokens=function() return 4096 end
api.GetTemperatureMax=function() return 1 end
api.BuildProviderMessageContent=function(item) return item.content end
local s={HttpService={UrlEncode=function(_,v) return v end}}
local function build(model,level,purpose,owned)
    local config={ThinkHarderLevel=level}
    local requestMeta=owned and {ChatID="fixture"} or nil
    local messages={{role="user",content="fixture"}}
    api.RequestModel=model
    api.RequestProvider=api.ProviderByModel[model]
    api.RequestHeaders={}
    api.RequestKey="fixture-placeholder"
    api.RequestSystem="fixture"
    api.RequestToken=4096
    api.RequestTemperature=0.7
    api.RequestUsagePurpose=purpose or "Chat"
"""
    run_lua(MOCK+models+policy+retry+temperature+readers+pre+construction+"\n    return api.RequestBody\nend\n"+body)

class ThinkHarder(unittest.TestCase):
    def test_moved_to_my_input(self):
        menu=part('local title,header=category("My Input")',"-- Adaptive composer layout")
        self.assertIn('category("Think Harder · next AI response")',menu)
        self.assertIn('ipairs({"Off","Medium","High"})',menu)
        self.assertIn("ThinkingPreference.choose(level,c_box.TextEditable)",menu)
        self.assertNotIn("loc.API.ChatOptionRows.ThinkHarder",SOURCE)
        self.assertNotIn("loc.API.ActivateThinkHarder",SOURCE)

    def test_request_and_retry_wiring(self):
        core=part("loc.API.GenerateResponseCore = function(","loc.API.GenerateResponse = function(")
        self.assertLess(core.index("ApplyRetryOptions(startingChat.RequestConfig"),core.index("ThinkingPreference.claim(startingChat.RequestConfig)"))
        self.assertLess(core.index("ThinkingPreference.claim(startingChat.RequestConfig)"),core.index("SafeRetryOptions(startingChat.RequestConfig)"))
        self.assertIn("ThinkingPreference.instruction(startingChat.RequestConfig.ThinkHarderLevel)",core)
        self.assertNotIn("ThinkHarderNext",SOURCE)

    def test_all_allowlisted_models_have_matching_native_profile(self):
        fixture("""
for provider,models in pairs(api.ProviderModels) do
    for _,name in ipairs(models) do assert(think.native(name,provider),name) end
end
assert(not think.native("gpt-6.2-sol","Gemini"))
""")

    def test_level_normalization_and_prompt_only(self):
        fixture("""
assert(think.normalize(nil)=="Off" and think.normalize("max")=="Off")
assert(think.instruction("Off")=="" and think.instruction({})=="")
assert(think.instruction("Medium")~=think.instruction("High"))
assert(think.instruction("High"):find("not private chain%-of%-thought"))
local body={temperature=.7}
api.ProviderByModel["future-model"]="OpenAI"
api.Active.Model="future-model"
assert(think.choose("High",true))
assert(think.description(true):find("Prompt%-only fallback"))
assert(not think.apply(body,"OpenAI","future-model","High"))
assert(body.temperature==.7 and body.reasoning_effort==nil)
""")

    def test_one_shot_and_no_selection_charge(self):
        fixture("""
assert(think.selection()=="Off")
assert(think.choose("Medium",true))
assert(think.choose("High",true))
assert(think.prune()==0 and think.selection()=="High")
local config={}
assert(think.claim(config)=="High" and config.ThinkHarderLevel=="High")
assert(think.prune()==1 and think.selection()=="Off")
assert(think.claim({})=="Off" and think.prune()==1)
""")

    def test_read_only_and_herechat(self):
        fixture("""
api.PolicyReadOnly=true
assert(not think.choose("High",true))
api.PolicyReadOnly=false
api.ActiveChatID="here"
api.ChatData.here={IsHereChat=true}
assert(not think.choose("High",true))
api.ActiveChatID=nil
assert(not think.choose("High",false) and not think.choose("wrong",true))
assert(think.selection()=="Off" and think.prune()==0)
""")

    def test_rolling_quota_and_delayed_expiry(self):
        fixture("""
for i=1,3 do
    assert(think.choose("Medium",true))
    assert(think.claim({})=="Medium")
end
assert(think.prune()==3 and not think.choose("High",true))
local retry={ThinkHarderLevel="High"}
local v,reason=think.claim(retry)
assert(v=="Off" and reason and retry.ThinkHarderLevel=="Off")
now=1299
assert(think.prune()==3)
now=1300
assert(think.prune()==0 and think.choose("High",true))
""")

    def test_retry_saved_level_without_credentials(self):
        fixture("""
local saved=api.SafeRetryOptions({Model="gpt-6-luna",Token=5000,Temperature=.8,
    ThinkHarderLevel="High",APIKey="ignored",WebSearchKey="ignored"})
assert(saved.ThinkHarderLevel=="High" and saved.Token==4096)
assert(saved.APIKey==nil and saved.WebSearchKey==nil)
local config={Model="gpt-6.1-terra",APIKey="current"}
assert(api.ApplyRetryOptions(config,saved) and config.APIKey=="current")
assert(config.ThinkHarderLevel=="High" and think.claim(config)=="High")
local foreign={Model="deepseek-flash",APIKey="other"}
assert(not api.ApplyRetryOptions(foreign,saved) and foreign.APIKey=="other")
""")

    def test_explicit_off_overrides_saved_retry(self):
        fixture("""
assert(think.choose("Off",true))
local config={ThinkHarderLevel="High"}
assert(think.claim(config)=="Off" and think.prune()==0)
assert(api.SafeRetryOptions({Model="gpt-6-luna",ThinkHarderLevel="max"}).ThinkHarderLevel=="Off")
""")

    def test_openai_body(self):
        fixture("""
local off=build("gpt-6-luna","Off","Chat",true)
assert(off.reasoning_effort=="none" and off.temperature==.7)
for _,level in ipairs({"Medium","High"}) do
    local body=build("gpt-6-luna",level,"Chat",true)
    assert(body.reasoning_effort==level:lower() and body.temperature==nil and body.max_completion_tokens==4096)
end
local sol=build("gpt-6.2-sol","Off","Chat",true)
assert(sol.reasoning_effort==nil)
assert(build("gpt-6.2-sol","High","Chat",true).reasoning_effort=="high")
""")

    def test_gemini_body(self):
        fixture("""
for _,model in ipairs(api.ProviderModels.Gemini) do
    local medium=build(model,"Medium","Chat",true).generationConfig
    local high=build(model,"High","Chat",true).generationConfig
    assert(medium.thinkingConfig.thinkingLevel=="MEDIUM" and medium.thinkingConfig.includeThoughts==false)
    assert(high.thinkingConfig.thinkingLevel=="HIGH" and high.temperature==nil and high.maxOutputTokens==4096)
    assert(build(model,"Off","Chat",true).generationConfig.thinkingConfig==nil)
end
local bad={}
assert(not think.apply(bad,"Gemini","gemini-3.6-flash","High"))
assert(next(bad)==nil)
""")

    def test_claude_body(self):
        fixture("""
local off=build("claude-opus-5-5","Off","Chat",true)
assert(off.thinking==nil and off.output_config==nil)
for _,level in ipairs({"Medium","High"}) do
    local body=build("claude-sonnet-5-5",level,"Chat",true)
    assert(body.thinking.type=="adaptive" and body.thinking.display=="omitted")
    assert(body.output_config.effort==level:lower() and body.max_tokens==4096)
end
""")

    def test_deepseek_body(self):
        fixture("""
local off=build("deepseek-flash","Off","Chat",true)
assert(off.thinking.type=="disabled" and off.temperature==.7)
local medium=build("deepseek-flash","Medium","Chat",true)
local high=build("deepseek-flash","High","Chat",true)
assert(medium.thinking.type=="enabled" and medium.reasoning_effort=="low" and medium.temperature==nil)
assert(high.thinking.type=="enabled" and high.reasoning_effort=="high" and high.max_tokens==4096)
""")

    def test_background_and_recovery_stay_default(self):
        fixture("""
for _,p in ipairs({"Chat title","UI recovery"}) do
    assert(build("gpt-6-luna","High",p,true).reasoning_effort=="none")
    assert(build("deepseek-flash","High",p,true).thinking.type=="disabled")
end
assert(build("gpt-6-luna","High","Memory",false).reasoning_effort=="none")
""")

    def test_non_visible_thinking_blocks_ignored(self):
        fixture("""
assert(api.ContentText({{type="thinking",text="hidden"},{type="redacted_thinking",text="hidden"},
    {thought=true,text="hidden"},{type="text",text="visible"}})=="visible")
local answer=api.ReadGeminiResponse({candidates={{content={parts={{thought=true,text="hidden"},{text="visible"}}}}}})
assert(answer=="visible")
local empty,reason=api.ReadGeminiResponse({candidates={{finishReason="MAX_TOKENS",content={parts={{thought=true,text="hidden"}}}}}})
assert(empty=="" and reason:find("MAX_TOKENS"))
""")

if __name__=="__main__":
    unittest.main(verbosity=2)
