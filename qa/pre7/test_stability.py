"""Run from repository root with Python 3 and Luau CLI on PATH. No Roblox or network."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

source = Path("Arcsen.lua").read_text(encoding="utf-8")


def section(start, end):
    i = source.index(start)
    return source[i:source.index(end, i)]


suite = r"""
local loc={API={},CharacterArt={}}
local api,art=loc.API,loc.CharacterArt
local written,writes=nil,0
api.Workspace={
    redact=function(s)return s end,
    read=function()return written, written==nil end,
    write=function(_,data)writes+=1;written=data;return true end,
}
local n=0
local function check(value)
    n+=1
    assert(value,"check "..n)
end
""" + section("    function art.assetID(", "    function art.frameSlots(") + section(
    "loc.API.NativeTools={}", "-- Curated registry"
) + section("loc.API.AssetLibrary={}", "-- One reusable, paginated") + """
local tools,search=api.NativeTools,{}
api.NativeAssetSearch=search
""" + section("loc.API.WebTurn={}", "loc.API.ThinkingPreference={}") + "\nlocal web=api.WebTurn\n" + section(
    "    function search.query(raw)", "    function search.filters("
) + section("    local function clean(value,max)\n", "    local function durationOf(") + section(
    "    function search.imageID(", "    function search.normalizeImage("
) + section("    function search.normalizeMetadata(", "    local function execute(work,") + section(
    '    local categories={Decal="Decal"', "    function search.store(kind,"
) + r"""
local clock,queue,controls=0,{},{}
local os={clock=function()return clock end}
local task={delay=function(_,fn)table.insert(queue,fn)end,defer=function(fn)table.insert(queue,fn)end}
local note={}
local Instance={new=function()return note end}
local UDim2,Color3,Enum={new=function()end},{fromRGB=function()end},{AutomaticSize={Y=true}}
local function ListLayout()end
local panel={Parent={},Destroying={Connect=function()end},IsA=function()return false end}
panel.Parent.IsA=panel.IsA
art.visibleTree=function()return true end
local function addset(_,_,_,_,_,build)build(panel);return panel end
local function o(_,_,title,_,_,caption,_,_,_,_,fn)
    local row={Button={Text=caption},SetToggle=function()end}
    controls[title]=function()fn(nil,"button",row)end
    return row
end
local cleared=0
api.LearningProjects={clear=function()cleared+=1 end}
""" + section("    loc.API.DangerZone=addset(", "end,loc.API.ToolsRoot)") + r"""
local enable=controls["Enable local reset"]
local urls=controls["Clear URL connections"]
local history=controls["Clear asset search history"]
local reset=controls["Reset native tools"]
local library=api.AssetLibrary
local playlist=api.NativePlaylist
check(web.bookmark("youtube.com")~=nil)
check(web.bookmark("youtube.com")~=nil and #web.connections()==1)
search.remember("ทดสอบ","All")
check(search.history()[1].scope=="All")
check(playlist.add("123","Test"))
check(library.add("Audio","123","Test"))
local prior=writes
reset();reset();check(cleared==0)
enable();reset();urls();check(#web.connections()==1 and cleared==0)
urls();check(#web.connections()==0 and #search.history()==1)
check(playlist.count()==1 and writes==prior)
enable();history();clock=11;history();check(#search.history()==1)
queue[1]();history();check(#search.history()==0 and writes==prior)
enable();reset();tools.panelChanged(true);tools.panelChanged(false);reset();check(cleared==0)
enable();reset();api.PolicyReadOnly=true;reset();api.PolicyReadOnly=false;reset();check(cleared==0)
web.bookmark("youtube.com");search.remember("rain","Audio")
tools.watch("Reset",function()playlist.persist();playlist.persist()end)
enable();reset();reset();check(cleared==1 and writes==prior+1)
check(#web.connections()==0 and #search.history()==0)
check(playlist.count()==0 and library.get("Audio:123")==nil)
check(library.get("Image:102724716852923").builtIn)
check(#written.Playlists[1].Tracks==0 and #written.Assets.Audio==0)
check(not tools.allowed("Image") and not tools.allowed("Audio"))
api.Workspace.write=function()error("write failed")end
enable();reset();reset();check(note.Text:find("unverified")~=nil)
local page={}
""" + section("    function page.mergeResults(", "    local function mount(args)") + r"""
local native,kind,status,list=search,"Decal",{},{}
local old,store={},{}
local mounted=old
local function permitted()return true end
local function extraType(k)return k=="Decal" end
local function refresh()end
local function updateThumbnails()end
""" + section("        local function acceptStorePage(", "        local function browseStore(") + r"""
local function fresh()return {pending={},nextPage={},items={},notes={}}end
store=fresh()
local items=search.storePage("Decal",{creatorStoreAssets={false,{asset={id=1,assetTypeId=13}},{asset={id=1,assetTypeId=13}},{asset={id=2,assetTypeId=62}}}})
check(#items==1)
for _,token in ipairs({"A","B","A"})do acceptStorePage(store,kind,items,token) end
check(#store.items==1 and not store.nextPage.Decal)
store=fresh()
for i=1,10 do acceptStorePage(store,kind,items,tostring(i))end
check(not store.nextPage.Decal)
tools.setAllowed("CreatorStore",true);tools.setAllowed("AssetMetadata",true)
store=fresh()
native.store=function()store=fresh();return items,"old","old" end
loadStore(kind,"old",false);table.remove(queue)()
check(#store.items==0 and not store.nextPage.Decal)
native.store=function()error("failure")end
loadStore(kind,"a",false);table.remove(queue)()
check(not store.busy and not store.pending.Decal and store.notes.Decal=="Store unavailable")
native.store=function()return items,"ok","abc"end
loadStore(kind,"b",false);table.remove(queue)()
check(#store.items==1 and store.nextPage.Decal=="abc")
native.store=function()return nil,"Store HTTP 429" end
loadStore(kind,"b",true);table.remove(queue)()
check(not store.nextPage.Decal and store.blocked=="Store HTTP 429")
print(n,"checks passed")
"""

with TemporaryDirectory() as folder:
    script = Path(folder) / "checks.luau"
    script.write_text(suite, encoding="utf-8")
    subprocess.run(["luau", str(script)], check=True)
