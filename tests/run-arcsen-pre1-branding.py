"""Pre.1 branding source regression (mock GUI, no Roblox runtime).
Run: python tests/run-arcsen-pre1-branding.py [path-to-Arcsen.lua]
"""
from pathlib import Path
import ctypes
import ctypes.util
import shutil
import subprocess
import sys
import tempfile

path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Arcsen.lua"
source = path.read_text(encoding="utf-8")
start_anchor = "topic.Text = "
end_anchor = '\n\nlocal vers = Instance.new("TextLabel")'
assert source.count(start_anchor) == 1, "header title anchor changed"
start = source.index(start_anchor)
end = source.index(end_anchor, start)
source_block = source[start:end]
TEST = r'''
local topic,bar,vAI
local UDim2={fromScale=function(x,y) return {x,y} end}
local Vector2={new=function(x,y) return {x,y} end}
local Color3={fromRGB=function(r,g,b) return {r,g,b} end}
local Enum={Font={GothamBold="GothamBold"}}
local function make(class,name)
    local obj={ClassName=class,Name=name,children={},ZIndex=5,ImageTransparency=0,TextTransparency=0,
        Image="legacy-image",Text="legacy-text",Size={40,40},Position={10,10}}
    function obj:IsA(c) return self.ClassName==c end
    function obj:FindFirstChild(n) for _,child in ipairs(self.children) do if child.Name==n then return child end end end
    return setmetatable(obj,{__newindex=function(t,k,v)
        rawset(t,k,v)
        if k=="Parent" and v and v.children then v.children[#v.children+1]=t end
    end})
end
local Instance={new=function(c) return make(c,c) end}
local function apply()
-- SOURCE
end
local n,fail=0,0
local function check(label,pass)
    n=n+1
    if pass then print("PASS "..label) else fail=fail+1; print("FAIL "..label) end
end
local function setup(class)
    bar=make("Frame","BarUI"); topic=make("TextLabel","Topic")
    vAI=make(class,"z8_ChatGPT")
end
setup("ImageButton")
local original=make("TextLabel","Counter")
original.ZIndex=2147483646
original.Parent=vAI
local pos,size=vAI.Position,vAI.Size
apply()
local mark=vAI:FindFirstChild("ArcsenBrandMark")
check("header retains title, cyan mark, parent and instance name",topic.Name=="Topic" and topic.Parent==bar and topic.Text:find("✦",1,true) and topic.Text:find("Arcsen",1,true) and topic.Text:find("88,235,255",1,true))
check("image button receives visual mark",mark and mark.Text=="✦" and vAI.ImageTransparency==1 and mark.TextColor3[1]==88 and mark.TextColor3[2]==235 and mark.TextColor3[3]==255)
check("original button identity, image and geometry preserved",vAI.Name=="z8_ChatGPT" and vAI.Image=="legacy-image" and vAI.Position==pos and vAI.Size==size)
check("visual mark does not own pointer input or selection",mark and mark.Active==false and mark.Selectable==false)
check("unread counter untouched and remains above logo",mark and vAI:FindFirstChild("Counter")==original and original.ZIndex>mark.ZIndex)
apply()
check("repeat apply reuses exactly one brand mark",mark and vAI:FindFirstChild("ArcsenBrandMark")==mark and #vAI.children==2)
setup("TextButton")
apply()
mark=vAI:FindFirstChild("ArcsenBrandMark")
check("TextButton retains original text identity with mark display",mark and vAI.Text=="legacy-text" and vAI.TextTransparency==1 and mark.Text=="✦")
setup("ImageButton")
local collision=make("Frame","ArcsenBrandMark");collision.Parent=vAI
apply()
check("unexpected name collision preserves original visible image",vAI.ImageTransparency==0 and vAI:FindFirstChild("ArcsenBrandMark")==collision and #vAI.children==1)
setup("Frame")
apply()
check("unsupported host is left unmodified",#vAI.children==0 and vAI.ImageTransparency==0)
print("RESULT "..(n-fail).."/"..n.." PASS")
if fail>0 then error(fail.." failed") end

'''
script = TEST.replace("-- SOURCE", source_block)
for name in ("luau", "lua5.4", "lua"):
    exe = shutil.which(name)
    if exe:
        with tempfile.TemporaryDirectory() as directory:
            fixture = Path(directory) / "branding.luau"
            fixture.write_text(script, encoding="utf-8")
            sys.exit(subprocess.run([exe, str(fixture)]).returncode)
library = ctypes.util.find_library("lua5.4")
if not library:
    sys.exit("BLOCKED: Luau CLI or Lua 5.4 is required")
lua = ctypes.CDLL(library)
lua.luaL_newstate.restype = ctypes.c_void_p
lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lua.lua_pcallk.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_longlong, ctypes.c_void_p]
lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lua.lua_tolstring.restype = ctypes.c_char_p
lua.lua_close.argtypes = [ctypes.c_void_p]
state = lua.luaL_newstate()
if not state:
    sys.exit("Could not allocate Lua interpreter")
lua.luaL_openlibs(state)
try:
    error = lua.luaL_loadstring(state, script.encode("utf-8")) or lua.lua_pcallk(state, 0, 0, 0, 0, None)
    if error:
        print(lua.lua_tolstring(state, -1, None).decode("utf-8", errors="replace"), file=sys.stderr)
finally:
    lua.lua_close(state)
sys.exit(error)
