"""RC.1.2.4 source-only window corner structural parity regression.

Run: python qa/test_window_corner_parity.py [path-to-Arcsen.lua]
Extracts the actual initialization block and uses mock GUI children.
This does not establish Roblox or Android runtime acceptance.
"""
from pathlib import Path
import ctypes
import ctypes.util
import shutil
import subprocess
import sys
import tempfile

source_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Arcsen.lua"
source = source_path.read_text(encoding="utf-8")
anchor = "gpt.BorderSizePixel = 5\ndo\n"
end_anchor = "\n\nlocal f1 = Instance.new(\"Frame\")"
assert source.count(anchor) == 1, "window corner anchor changed"
start = source.index(anchor) + len("gpt.BorderSizePixel = 5\n")
end = source.index(end_anchor, start)
block = source[start:end]
TEST = r'''
local gpt={children={}}
local function child(name,class,radius)
    local x={Name=name,ClassName=class,CornerRadius=radius}
    function x:IsA(t) return self.ClassName==t end
    return x
end
function gpt:FindFirstChild(name)
    for _,x in ipairs(self.children) do if x.Name==name then return x end end
end
function gpt:FindFirstChildOfClass(class)
    for _,x in ipairs(self.children) do if x.ClassName==class then return x end end
end
local UDim={new=function(scale,offset) return offset end}
local function Corner(scale,offset,parent)
    parent.children[#parent.children+1]=child("UICorner","UICorner",offset)
end
local function apply()
-- SOURCE_BLOCK
end
local ok,bad=0,0
local function expect(name,value)
    if value then ok=ok+1; print("PASS "..name)
    else bad=bad+1; print("FAIL "..name) end
end
local named=child("UICorner","UICorner",3)
gpt.children={named}
apply()
expect("original named corner retained and set to radius 8", named.CornerRadius==8 and #gpt.children==1)
local unrelated=child("AlternateRound","UICorner",23)
named.CornerRadius=3
gpt.children={unrelated,named}
apply()
expect("original named corner takes precedence",named.CornerRadius==8 and unrelated.CornerRadius==23 and #gpt.children==2)
local alternate=child("CustomRound","UICorner",4)
gpt.children={alternate}
apply()
expect("existing alternate corner retained",alternate.CornerRadius==8 and #gpt.children==1)
local invalid=child("UICorner","Frame",12)
alternate.CornerRadius=4
gpt.children={invalid,alternate}
apply()
expect("wrong-class name does not override actual corner",invalid.CornerRadius==12 and alternate.CornerRadius==8 and #gpt.children==2)
gpt.children={}
apply()
expect("missing corner created once",#gpt.children==1 and gpt.children[1].CornerRadius==8)
apply()
expect("repeated initialization does not duplicate corner",#gpt.children==1 and gpt.children[1].CornerRadius==8)
print("RESULT "..ok.."/"..(ok+bad).." PASS")
if bad>0 then error(bad.." failed") end

'''
script = TEST.replace("-- SOURCE_BLOCK", block)
for name in ("luau", "lua5.4", "lua"):
    exe = shutil.which(name)
    if exe:
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "test.luau"
            path.write_text(script, encoding="utf-8")
            sys.exit(subprocess.run([exe, str(path)]).returncode)

library = ctypes.util.find_library("lua5.4")
if not library:
    sys.exit("BLOCKED: install Luau CLI or Lua 5.4 to execute the predicate test")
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
