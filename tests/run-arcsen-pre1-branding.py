#!/usr/bin/env python3
"""Pre.1.1 approved native header and status-classification regressions.
The original Pre.1 sparkle/TopBar assertions are superseded by the owner's
logo and Function.lua ownership decisions. No real Roblox host required.
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import sys
import unittest

SOURCE=Path(sys.argv.pop(1)).read_text(encoding="utf-8") if len(sys.argv)>1 else (Path(__file__).resolve().parents[1]/"Arcsen.lua").read_text(encoding="utf-8")
start=SOURCE.index('local topic = Instance.new("TextLabel")')
end=SOURCE.index('local vers = Instance.new("TextLabel")',start)
HEADER=SOURCE[start:end]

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
local bar={}
local created={}
local Instance={new=function(class)
    local obj={class=class}
    created[#created+1]=obj
    return obj
end}
local function dimensions(x,a,y,b) return {X={Scale=x,Offset=a},Y={Scale=y,Offset=b}} end
local UDim2={new=dimensions,fromScale=function(x,y) return dimensions(x,0,y,0) end}
local Vector2={new=function(x,y) return {X=x,Y=y} end}
local Color3={new=function(...) return {...} end,fromRGB=function(...) return {...} end}
local Enum={TextXAlignment={Left="Left"},ScaleType={Fit="Fit"}}
local vAI={Image="existing",ImageTransparency=0.4,TextTransparency=0.2}
"""

def header(body):
    run_lua(MOCK+HEADER+"\nlocal logo=created[2]\n"+body)

class Branding(unittest.TestCase):
    def test_header_retains_name_and_rich_text(self):
        header('assert(topic.Name=="Topic" and topic.Text:find("Arcsen") and topic.RichText and topic.TextScaled)')

    def test_owner_asset(self):
        header('assert(logo.class=="ImageLabel" and logo.Name=="ArcsenLogo" and logo.Image=="rbxassetid://102724716852923")')

    def test_logo_window_ownership(self):
        header('assert(topic.Parent==bar and logo.Parent==bar and #created==2)')

    def test_logo_fit_and_transparent_background(self):
        header('assert(logo.ScaleType=="Fit" and logo.BackgroundTransparency==1 and logo.BorderSizePixel==0)')

    def test_title_and_logo_fit_existing_half_header(self):
        header('assert(logo.Position.X.Scale+logo.Size.X.Scale<=topic.Position.X.Scale and math.abs(topic.Position.X.Scale+topic.Size.X.Scale-.5)<.00001)')

    def test_non_interactive_logo(self):
        header('assert(logo.Active==false and logo.Interactable==false and logo.Selectable==false)')

    def test_topbar_has_no_new_brand_mutation(self):
        header('assert(vAI.Image=="existing" and vAI.ImageTransparency==.4 and vAI.TextTransparency==.2)')
        self.assertNotIn("vAI",HEADER)
        self.assertNotIn("ArcsenBrandMark",SOURCE)

    def test_title_independent_of_image_load(self):
        header('logo.IsLoaded=false; assert(topic.Text:find("Arcsen") and topic.Parent==bar)')


class HTTPStatus(unittest.TestCase):
    def setUp(self):
        a=SOURCE.index("loc.API.ProviderHTTPFailure=function(status)")
        b=SOURCE.index("loc.API.ClassifyProviderLimit = function",a)
        self.extract=SOURCE[a:b]
    def test_zero_is_not_provider_rejection(self):
        run_lua('local loc={API={}}\n'+self.extract+'''
local code,message=loc.API.ProviderHTTPFailure(0)
assert(code=="HTTP_TRANSPORT_NO_STATUS")
assert(message:find("Delivery is unconfirmed",1,true))
assert(message:find("retrying manually",1,true))
''')
    def test_existing_http_errors_remain_classified(self):
        run_lua('local loc={API={}}\n'+self.extract+'''
for status,expected in pairs({[400]="HTTP_INVALID_REQUEST",[401]="HTTP_AUTHENTICATION_FAILED",
    [403]="HTTP_ACCESS_DENIED",[429]="HTTP_USAGE_LIMIT",[503]="HTTP_SERVICE_UNAVAILABLE"}) do
    local code=loc.API.ProviderHTTPFailure(status)
    assert(code==expected)
end
''')

if __name__=="__main__":
    unittest.main(verbosity=2)
