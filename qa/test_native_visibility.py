"""Source-only RC.1.2.4 regression for native panel input ownership.

Run: python qa/test_native_visibility.py [path-to-Arcsen.lua]
Executes the original source predicate with mock GUI ancestry using Luau CLI,
Lua 5.4 CLI, or liblua5.4. This is not Roblox or Android runtime evidence.
QA2.3 artifact and its historical checksums remain pinned to 73f2d56.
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
anchor = "            local function canAct()\n"
end_anchor = "            local alignment="
assert source.count(anchor) == 1, "canAct anchor changed"
start = source.index(anchor)
end = source.index(end_anchor, start)
predicate = source[start:end]

TEST = r'''
local function make(class,parent)
    local instance={Parent=parent,Visible=true,Enabled=true}
    function instance:IsA(kind)
        return kind==class or (kind=="GuiObject" and class=="Frame") or (kind=="LayerCollector" and class=="ScreenGui")
    end
    return instance
end
local screen=make("ScreenGui")
local chat=make("Frame",screen)
local p=make("Frame",chat)
local host=make("Frame",p)
local active,granted=true,true
local function enabled() return active end
local mathOptions={authorized=function() return granted end}
-- SOURCE_PREDICATE
local pass,fail=0,0
local function check(name,expected)
    local actual=canAct()
    if actual==expected then
        pass=pass+1; print("PASS "..name)
    else
        fail=fail+1; print("FAIL "..name.." expected="..tostring(expected).." actual="..tostring(actual))
    end
end
check("visible and authorized",true)
active=false; check("disabled control",false); active=true
granted=false; check("authorization revoked",false); granted=true
host.Visible=false; check("hidden control host",false); host.Visible=true
p.Visible=false; check("hidden panel",false); p.Visible=true
chat.Visible=false; check("hidden enclosing chat window",false); chat.Visible=true
screen.Enabled=false; check("disabled ScreenGui",false); screen.Enabled=true
p.Parent=nil; check("detached panel",false); p.Parent=chat
host.Parent=nil; check("detached control host",false); host.Parent=p
check("normal reopen restores action",true)
mathOptions.authorized=nil; check("ordinary renderer without optional authorization",true)
print("RESULT "..pass.."/"..(pass+fail).." PASS")
if fail>0 then error(fail.." regression case(s) failed") end

'''
script = TEST.replace("-- SOURCE_PREDICATE", predicate)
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
