#!/usr/bin/env python3
"""Pre.1 F03 source-level contract and isolated parser/quota regressions.
Requires Python 3 and liblua5.4. No provider, Roblox host, or real file I/O
is exercised by the extracted Luau-compatible logic.
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import re
import sys
import unittest

SOURCE = Path(sys.argv.pop(1)).read_text(encoding="utf-8") if len(sys.argv)>1 else (Path(__file__).resolve().parents[1]/"Arcsen.lua").read_text(encoding="utf-8")

def part(start, stop):
    a=SOURCE.index(start)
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
    if not state:
        raise RuntimeError("Lua allocation failed")
    try:
        lib.luaL_openlibs(state)
        status=lib.luaL_loadstring(state,code.encode("utf-8")) or lib.lua_pcallk(state,0,0,0,0,None)
        if status:
            raise AssertionError(lib.lua_tolstring(state,-1,None).decode("utf-8"))
    finally:
        lib.lua_close(state)

def quota_fixture(body):
    assignments="\n".join(re.findall(r"^loc\.API\.(?:MaxAttachmentsPerRequest|AttachmentQuotaLimit|AttachmentQuotaWindow) = \d+$",SOURCE,re.M))
    mock="""
local saves=0
local loc={API={AttachmentUsageTimes={}}}
loc.API.SaveAttachmentQuota=function() saves=saves+1; return true end
os.time=function() return 10000 end
"""
    run_lua(mock+assignments+"\n"+
        part("loc.API.PruneAttachmentQuota = function()","loc.API.LoadAttachmentQuota = function()")+
        part("loc.API.RecordAttachmentUsage = function(count)","loc.API.UpdateAttachmentQuotaLabel = function()")+
        body)

def image_fixture(body):
    mock="""
table.clone=function(t) local r={} for k,v in pairs(t) do r[k]=v end return r end
local loc={API={ResponseView={mask=function(text) return text,function(s) return s end end}}}
local function marker(n)
    return "[[ARCSEN_IMAGE:https://example.invalid/"..n..".png]]"
end
"""
    run_lua(mock+part("loc.API.ParseAssistantResponse = function(raw)","loc.API.SetChatState = function(")+body)

class Limits(unittest.TestCase):
    def test_f03_01_no_attachment_limit_setting(self):
        self.assertNotIn("limitattachments",re.sub(r"[^a-z0-9]","",SOURCE.lower()))

    def test_f03_02_no_image_limit_setting(self):
        self.assertNotIn("limitaisendanimage",re.sub(r"[^a-z0-9]","",SOURCE.lower()))

    def test_f03_03_fixed_attachment_caps(self):
        for key,value in [("MaxAttachmentsPerRequest",3),("AttachmentQuotaLimit",15),("AttachmentQuotaWindow",1800)]:
            self.assertEqual(re.findall(r"loc\.API\."+key+r"\s*=\s*([^\n]+)",SOURCE),[str(value)])
        self.assertIn("if #inputs==0 or #inputs+#pending>loc.API.MaxAttachmentsPerRequest then",SOURCE)
        self.assertIn("if #owner.pending>=api.MaxAttachmentsPerRequest then",SOURCE)
        self.assertIn("#session.selected+#session.pending>=api.MaxAttachmentsPerRequest",SOURCE)

    def test_send_and_edit_have_caps(self):
        for start,end in [("loc.API.SendMessage = function(rawText)","loc.API.SaveChats = function()"),
                          ("loc.API.SubmitMessageEdit = function(rawText)","loc.API.EditSubmitAttachments = {}")]:
            submit=part(start,end)
            self.assertIn("loc.API.PendingCount > loc.API.MaxAttachmentsPerRequest",submit)
            self.assertIn("loc.API.QuotaUsed + loc.API.PendingCount > loc.API.AttachmentQuotaLimit",submit)

    def test_provider_and_payload_caps(self):
        multimodal=part("loc.API.LoadMultimodalAttachments = function(","loc.API.BuildProviderMessageContent = function(")
        self.assertIn('provider == "DeepSeek"',multimodal)
        self.assertIn('provider == "OpenAI"',multimodal)
        self.assertIn("#loc.API.FileBinary > 4 * 1024 * 1024",multimodal)
        self.assertIn("requestMeta.diagnosticAttachmentBytes>16*1024*1024",multimodal)
        self.assertIn('bytes>24*1024*1024 then return issue("JSON_BYTES_LIMIT"',SOURCE)

    def test_memory_context_caps(self):
        self.assertIn('w.contextLimits={["16 KB"]=16384,["48 KB"]=49152,["96 KB"]=98304}',SOURCE)
        context=part("w.context=function(chat,userIndex,compose)","local function contains(text,phrases)")
        self.assertIn("used+bytes>limit",context)
        self.assertIn("count+#turn>200",context)
        memory=part("loc.API.RequestMemoryText = function(","loc.API.ReviewCurrentMemory = function()")
        self.assertIn('info.truncated then error("Memory output reached provider token limit; existing memory retained.',memory)

    def test_quota_window(self):
        quota_fixture("""
loc.API.AttachmentUsageTimes={8199,8200,8201,9999,10000}
assert(loc.API.PruneAttachmentQuota()==3)
assert(loc.API.AttachmentUsageTimes[1]==8201)
""")

    def test_quota_accepts_up_to_limit(self):
        quota_fixture("""
for i=1,12 do loc.API.AttachmentUsageTimes[i]=9999 end
assert(loc.API.RecordAttachmentUsage(3)==true)
assert(#loc.API.AttachmentUsageTimes==15 and saves==1)
""")

    def test_quota_denial_does_not_charge(self):
        quota_fixture("""
for i=1,14 do loc.API.AttachmentUsageTimes[i]=9999 end
assert(loc.API.RecordAttachmentUsage(2)==false)
assert(#loc.API.AttachmentUsageTimes==14 and saves==0)
assert(loc.API.RecordAttachmentUsage(1)==true)
assert(loc.API.RecordAttachmentUsage(1)==false)
assert(#loc.API.AttachmentUsageTimes==15 and saves==1)
""")

    def test_image_cap_per_bubble(self):
        image_fixture("""
loc.API.ParseAssistantResponse("Images "..marker(1)..marker(2)..marker(3)..marker(4))
assert(#loc.API.ParsedImageSources==3)
assert(loc.API.ParsedImageSources[3]=="https://example.invalid/3.png")
""")

    def test_image_cap_preserves_unique_sources(self):
        image_fixture("""
loc.API.ParseAssistantResponse(marker(1)..marker(1)..marker(2)..marker(2)..marker(3))
assert(#loc.API.ParsedImageSources==3)
assert(loc.API.ParsedImageSources[2]=="https://example.invalid/2.png")
""")

    def test_image_cap_across_bubbles(self):
        image_fixture("""
local messages=loc.API.ParseAssistantMessages("First "..marker(1)..marker(2)..
    "[[ARCSEN_MESSAGE_BREAK]]Second "..marker(3)..marker(4))
assert(#messages==2)
assert(#messages[1].imageSources==2 and #messages[2].imageSources==1)
assert(#loc.API.ParsedImageSources==3)
""")

if __name__=="__main__":
    unittest.main(verbosity=2)
