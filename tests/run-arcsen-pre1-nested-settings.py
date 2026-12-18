#!/usr/bin/env python3
"""Run extracted production SettingsIndex and addset under a Lua 5.4 GUI mock.
Requires liblua5.4; this is not a full Luau build or a Roblox runtime test.
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import sys

MOCK = r'''
local function signal()
    local handlers={}
    local s={}
    function s:Connect(fn)
        local c={active=true}
        function c:Disconnect() self.active=false end
        handlers[#handlers+1]={fn,c}
        return c
    end
    function s:Fire(...)
        for _,h in ipairs(handlers) do if h[2].active then h[1](...) end end
    end
    return s
end
table.clone=function(t) local q={} for k,v in pairs(t) do q[k]=v end return q end
table.find=function(t,v) for i,x in ipairs(t) do if x==v then return i end end end
math.clamp=function(x,a,b) return math.max(a,math.min(x,b)) end
local function make(class)
    local props={Name=class,Visible=true,Text="",LayoutOrder=0}
    local signals,children={},{}
    local methods={}
    for _,key in ipairs({"ChildAdded","ChildRemoved","Destroying","MouseButton1Click"}) do props[key]=signal() end
    function methods:GetPropertyChangedSignal(key)
        if not signals[key] then signals[key]=signal() end
        return signals[key]
    end
    function methods:GetChildren() return table.clone(children) end
    function methods:FindFirstChild(name)
        for _,x in ipairs(children) do if x.Name==name then return x end end
    end
    function methods:IsA(name) return name==class or name=="GuiObject" end
    function methods:IsDescendantOf(target)
        local x=self.Parent
        while x do if x==target then return true end; x=x.Parent end
        return false
    end
    function methods:IsFocused() return false end
    function methods:ReleaseFocus() end
    function methods:Destroy()
        self.Destroying:Fire()
        for _,x in ipairs(self:GetChildren()) do x:Destroy() end
        self.Parent=nil
    end
    local obj
    obj=setmetatable({_mock=true,_children=children},{
        __index=function(_,k) return methods[k] or props[k] end,
        __newindex=function(_,k,v)
            if k=="Visible" then assert(type(v)=="boolean","Visible requires Boolean") end
            local old=props[k]
            if old==v then return end
            props[k]=v
            if k=="Parent" then
                if old then
                    local i=table.find(old._children,obj)
                    if i then table.remove(old._children,i) end
                    old.ChildRemoved:Fire(obj)
                end
                if v then
                    v._children[#v._children+1]=obj
                    v.ChildAdded:Fire(obj)
                end
            end
            if signals[k] then signals[k]:Fire() end
        end
    })
    return obj
end
Instance={new=make}
typeof=function(x) return type(x)=="table" and x._mock and "Instance" or type(x) end
local function noop() end
task={defer=function(fn) return {fn=fn} end,delay=function(_,fn) return {fn=fn} end,cancel=noop}
UDim2={new=function(...) return {...} end}
Vector2={new=function(x,y) return {X=x,Y=y} end}
Color3={new=noop,fromRGB=noop}
Enum={AutomaticSize={Y="Y"},BorderMode={Inset="Inset"},TextXAlignment={Left="Left"}}
local Corner,Stroke,Gradient=noop,noop,noop
local settings=make("ScrollingFrame")
settings.Parent=make("Frame")
settings.CanvasPosition=Vector2.new(0,0)
settings.AbsoluteCanvasSize=Vector2.new(0,1000)
settings.AbsoluteWindowSize=Vector2.new(0,200)
local persisted={version=1,counts={API=3,["NativeRendering/Performance"]=2,unknown=99}}
local loc={ResolveArcsenIcon=function(name) return name end,API={Workspace={
    read=function() return persisted end,
    write=function(_,value,cap) assert(cap==4096); persisted=value end
}}}
'''
TESTS = r'''
local index=loc.SettingsIndex
local function create(name,caption,parent) return addset(name,caption,100,120,140,nil,parent) end
local root=create("NativeRendering","Intelligent and Native UI")
local api=create("API","API Settings")
local manual=create("ArcScriptCenter","ArcScript Center")
local a=create("Rendering","Rendering",root)
local b=create("Performance","Performance",root)
local grand=create("Detail","Detail",a)
local function row(parent,title)
    local f=make("Frame"); f.Name="Body"; f.Parent=parent
    local label=make("TextLabel"); label.Text=title; label.Parent=f
    index.register(index.categoryFor(parent),f,label,title,nil)
    return f
end
local charts=row(a,"Native Charts")
local budget=row(b,"Resource Budget")
local hidden=row(b,"Hidden capability")
index.setAvailable(hidden,false)
local deep=row(grand,"Fine Controls")
local unrelated=row(api,"Credential")
local box=make("TextBox"); local results
index.attach(settings.Parent,box,function(_,n) results=n end)
index.loadUsage()
index.lifecycle(true)
local count=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    count=count+1
    print("PASS "..name)
end
local function click(inside) inside.Parent:FindFirstChild("more").MouseButton1Click:Fire() end
test("root layout and nested ownership",function()
    assert(root.Parent.Parent==settings and a.Parent.Parent==root and grand.Parent.Parent==a)
    assert(root.Parent.AutomaticSize=="Y" and a.Parent.AutomaticSize=="Y" and a.AutomaticSize=="Y")
    assert(index.categoryFor(deep).id=="NativeRendering/Rendering/Detail")
    assert(index.categoryFor(charts).id=="NativeRendering/Rendering")
    assert(a.Parent:FindFirstChild("CategoryIcon")~=nil)
end)
test("reject invalid parent and depth",function()
    local n=#settings:GetChildren()
    assert(not pcall(create,"Bad","Bad",{}))
    assert(not pcall(create,"Bad","Bad",manual))
    assert(not pcall(create,"Bad","Bad",charts))
    assert(not pcall(create,"Bad","Bad",grand))
    assert(not pcall(create,"Rendering","duplicate",root))
    assert(#settings:GetChildren()==n and #a:GetChildren()>0)
end)
test("root and independent expansion",function()
    assert(not root.Visible and not a.Visible and not b.Visible)
    click(a); assert(not a.Visible)
    click(root); click(a)
    assert(root.Visible and a.Visible and not b.Visible and not grand.Visible)
    click(b); assert(a.Visible and b.Visible)
    click(b); assert(a.Visible and not b.Visible)
    click(root); assert(not root.Visible and a.Visible)
    click(root); assert(root.Visible and a.Visible)
end)
test("hierarchical search opens only matching branch",function()
    index.search("native performance resource budget")
    assert(root.Visible and b.Visible and b.Parent.Visible and budget.Visible)
    assert(not a.Parent.Visible and not api.Parent.Visible and not hidden.Visible)
    assert(results==1)
end)
test("search does not change independent expansion",function()
    click(b)
    assert(b.Visible)
    index.clear()
    assert(root.Visible and a.Visible and not b.Visible and not grand.Visible)
    assert(a.Parent.Visible and b.Parent.Visible and not hidden.Visible)
end)
test("nested grandchild search reveals complete path",function()
    index.search("native rendering detail fine controls")
    assert(root.Visible and a.Visible and grand.Visible and deep.Visible)
    assert(not charts.Visible and not b.Parent.Visible and results==1)
    index.clear()
    assert(a.Visible and not grand.Visible and charts.Visible)
end)
test("category match preserves unavailable options",function()
    index.search("performance")
    assert(budget.Visible and not hidden.Visible and b.Visible and root.Visible)
    index.clear()
end)
test("unavailable ancestor cannot be bypassed by search",function()
    index.setAvailable(root.Parent,false)
    index.search("resource budget")
    assert(not root.Parent.Visible and not b.Parent.Visible and results==0)
    index.clear()
    assert(not root.Parent.Visible)
    index.setAvailable(root.Parent,true)
end)
test("root search and manual group compatibility",function()
    index.search("credential")
    assert(api.Parent.Visible and api.Visible and unrelated.Visible)
    index.clear(); assert(not api.Visible)
    index.search("arcscript")
    assert(manual.Parent.Visible and not manual.Visible)
    click(manual); assert(manual.Visible)
    index.clear()
end)
test("usage normalization and sibling sorting",function()
    local n=index.normalizeUsage({version=1,counts={API=99999999,["NativeRendering/Performance"]=3,bad=1}})
    assert(n.API==1000000 and n["NativeRendering/Performance"]==3 and n.bad==nil)
    assert(api.Parent.LayoutOrder<root.Parent.LayoutOrder)
    assert(b.Parent.LayoutOrder<a.Parent.LayoutOrder)
    for i=1,4 do index.used(index.categoryFor(charts)) end
    index.order()
    assert(a.Parent.LayoutOrder<b.Parent.LayoutOrder)
    assert(root.Parent.LayoutOrder<api.Parent.LayoutOrder)
end)
test("usage persistence retains paths and ancestors",function()
    index.lifecycle(false)
    assert(persisted.counts["NativeRendering/Rendering"]==4)
    assert(persisted.counts.NativeRendering==4 and persisted.counts.API==3)
    assert(persisted.counts["NativeRendering/Performance"]==2 and persisted.counts.unknown==nil)
    index.lifecycle(true)
end)
test("destroyed subcategory can be safely recreated",function()
    local g=grand.Parent
    g:Destroy()
    assert(index.categoryFor(g)==nil)
    local replacement=create("Detail","Detail",a)
    assert(index.categoryFor(replacement).id=="NativeRendering/Rendering/Detail")
    index.search("fine controls"); assert(results==0); index.clear()
end)
index.lifecycle(false)
print(string.format("%d/12 PASS (source-level GUI mock, not Android UAT)",count))
'''

def extract(s):
    start = s.index("loc.SettingsIndex = {}")
    end = s.index("-- The search bar is a sibling", start)
    ctor = s.index("local function addset(")
    ctor_end = s.index("local function o(parent", ctor)
    return s[start:end] + "\n" + s[ctor:ctor_end]

def run(source):
    lib = C.CDLL(C.util.find_library("lua5.4") or "liblua5.4.so.0")
    lib.luaL_newstate.restype = C.c_void_p
    lib.luaL_openlibs.argtypes = [C.c_void_p]
    lib.lua_close.argtypes = [C.c_void_p]
    lib.luaL_loadstring.argtypes = [C.c_void_p, C.c_char_p]
    lib.luaL_loadstring.restype = C.c_int
    lib.lua_pcallk.argtypes = [C.c_void_p, C.c_int, C.c_int, C.c_int, C.c_int64, C.c_void_p]
    lib.lua_pcallk.restype = C.c_int
    lib.lua_tolstring.argtypes = [C.c_void_p, C.c_int, C.c_void_p]
    lib.lua_tolstring.restype = C.c_char_p
    state = lib.luaL_newstate()
    if not state:
        raise RuntimeError("Lua allocation failed")
    try:
        lib.luaL_openlibs(state)
        code = (MOCK + "\n" + source + "\n" + TESTS).encode("utf-8")
        status = lib.luaL_loadstring(state, code) or lib.lua_pcallk(state, 0, 0, 0, 0, None)
        if status:
            raise RuntimeError(lib.lua_tolstring(state, -1, None).decode("utf-8"))
    finally:
        lib.lua_close(state)

if __name__ == "__main__":
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Arcsen.lua"
    run(extract(path.read_text(encoding="utf-8")))
