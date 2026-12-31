"""Luau regression for inline Explorer and generation failure, without network or Roblox."""
from pathlib import Path
import subprocess
import tempfile

src = Path("Arcsen.lua").read_text(encoding="utf-8")

def section(a,b):
    start=src.index(a)
    return src[start:src.index(b,start)]

suite=r'''
local n=0
local function check(ok)n+=1;assert(ok,"inline check "..n)end
local function noop()end
local function tuple(...)return {...}end
local UDim2={new=tuple,fromScale=tuple,fromOffset=tuple}
local UDim={new=tuple}
local Color3={fromRGB=tuple}
local Vector2={zero={},new=function(x,y)return setmetatable({X=x,Y=y},{__sub=function()return {Magnitude=0}end})end}
local now=0
local os={clock=function()return now end}
local delayed={}
local task={delay=function(dt,f)table.insert(delayed,f)end,spawn=function(f)f()end,wait=function(dt)now+=dt end}
local SetClipboard
local copied
local setclipboard=function(t)copied=t end
local Enum=setmetatable({},{__index=function()return {}end})
Enum.UserInputType={Touch=1}
Enum.TextTruncate={}
local nodes={}
local signal={Connect=function(self,cb) self.cb=cb;return {Disconnect=noop}end}
local Instance={}
function Instance.new(class,parent)
    local obj={ClassName=class,Name=class,Parent=parent,CaptureFocus=noop,InputBegan=setmetatable({},{__index=signal}),Destroying=signal,Text="",Visible=true}
    function obj:IsA(c)return c==class end
    function obj:GetFullName()return self.Name end
    function obj:HasTag()return false end
    function obj:GetChildren()
        self.reads=(self.reads or 0)+1
        local out={}
        for _,v in ipairs(nodes) do if v.Parent==self then table.insert(out,v) end end
        return out
    end
    function obj:GetPropertyChangedSignal(key)
        self.signals=self.signals or {}
        self.signals[key]=self.signals[key] or setmetatable({},{__index=signal})
        return self.signals[key]
    end
    function obj:GetDescendants()return {}end
    function obj:Destroy()self.Parent=nil end
    table.insert(nodes,obj)
    return obj
end
local function find(name)
    for i=#nodes,1,-1 do
        local node=nodes[i]
        if node.Name==name and node.Parent and node.Visible then return node end
    end
    error("missing "..name)
end
local function ListLayout(parent)Instance.new("UIListLayout",parent)end
local Corner=noop
local function warn(msg)print(msg)end
local gpt=Instance.new("Frame")
local c_fr=Instance.new("Frame",gpt)
local c_scr=Instance.new("ScrollingFrame",c_fr)
local chat={}
local api={ChatData={a=chat},ActiveChatID="a",Workspace={},LocalToolUI={}}
local loc={API=api,CharacterArt={visibleTree=function()return true end},CloseComposerMore=noop,ResolveArcsenIcon=function(k)return k end}
local function button(parent,name,text,cb)
    local b=Instance.new("TextButton",parent)
    b.Name=name;b.Text=text;b.click=cb;return b
end
api.LocalToolUI.button=button
function api.LocalToolUI.option(parent)return {Input=Instance.new("TextBox",parent)}end
function api.LocalToolUI.row(parent,name,controls)
    local row=Instance.new("Frame",parent)
    row.Name=name
    local t={}
    for i,c in ipairs(controls)do t[i]=button(row,c[1],c[2],c[3]) end
    return t
end
local enabled=true
local watchers={}
local tools={allowed=function()return enabled end,watch=function(key,fn)watchers[key]=fn;return noop end,ownedTree=function()return {}end}
local game={}
local ws=Instance.new("Workspace",game)
local part=Instance.new("Part",ws)
part.Name="Block";part.Transparency=0
function part:IsA(c)return c=="BasePart" end
function part:HasTag(tag)return tag=="ArcsenInspectable" or tag=="ArcsenEditable"end
function part:GetFullName()return "Workspace.Block"end
function game:GetChildren()
    local out={}
    for _,v in ipairs(nodes) do if v.Parent==game then out[#out+1]=v end end
    return out
end
function game:FindFirstChildOfClass(c)
    for _,v in ipairs(self:GetChildren()) do if v.ClassName==c then return v end end
end
function game:GetService(c)
    if c=="CollectionService" then error("Explorer must enumerate the selected parent directly") end
    error("Studio icons unavailable")
end
''' + section('    local explorer={requests=', '    loc.API.OwnedInspector=addset(') + section('loc.API.ChatLocalTools={}', '    local function urlPanel(parent,record)') + section('    function panel.mount()', '-- Settings-only tools') + r'''
local panel=api.ChatLocalTools
check(panel.open("/explorer",""))
local body=find("Body")
check(body.Parent==c_scr and body.LayoutOrder==1)
check(not pcall(find,"TaggedObjects"))
explorer.world=true -- fixture represents a session permission already granted in Settings
find("Refresh").click()
local function caption(button)
    for _,node in ipairs(nodes) do if node.Parent==button and node.Name=="NameLabel" then return node.Text end end
end
local row=find("InspectIn")
check(caption(row):find("Workspace"))
row.click()
check(caption(row):find("Workspace"))
now+=.5
row.click()
check(caption(row):find("Workspace"))
now+=.2
row.click()
row=find("InspectIn")
check(caption(row):find("Block"))
local model=Instance.new("Model",ws)
model.Name="Nested"
function model:HasTag(t)return t=="ArcsenInspectable" end
local child=Instance.new("Folder",model)
child.Name="Contents"
function child:HasTag(t)return t=="ArcsenInspectable"end
local private=Instance.new("Folder",model)
private.Name="Restricted"
local hidden=Instance.new("Part",model)
hidden.Name="Optional"
function hidden:HasTag(t)return t=="ArcsenInspectable" or t=="ArcsenHidden"end
find("Refresh").click()
local function firstRow()
    for _,v in ipairs(nodes) do if v.Name=="InspectIn" and v.Visible then return v end end
end
row=firstRow()
check(caption(row):find("Nested"))
local reads=ws.reads
row.click()
check(ws.reads==reads)
find("OpenSelected").click()
row=find("InspectIn")
check(caption(row):find("Contents") and find("ExplorerStatus").Text:find("1 hidden"))
local function childOf(parent,name)
    for _,v in ipairs(nodes)do if v.Parent==parent and v.Name==name then return v end end
end
local image=childOf(row,"ClassIcon")
local badge=childOf(row,"ClassFallback")
local function listed()
    local labels={}
    for _,v in ipairs(nodes)do if v.Name=="InspectIn" and v.Visible then labels[#labels+1]=caption(v) end end
    return table.concat(labels,",")
end
find("ShowHidden").click()
check(listed():find("Optional") and listed():find("Hidden") and not listed():find("Restricted"))
find("ShowHidden").click()
check(not listed():find("Optional"))
for i=1,#delayed do delayed[i]()end
check(image.Image=="rbxasset://textures/ClassImages.PNG")
check(badge.Text=="Fo")
check(image.ImageRectOffset.X==77*16)
for i=1,#delayed do delayed[i]()end
check(image.Image=="rbxassetid://6031094678")
local extra={}
for i=1,20 do
    local obj=Instance.new("Model",model)
    obj.Name="Z"..i
    obj.HasTag=model.HasTag
    extra[i]=obj
end
find("Refresh").click()
local scroller=find("Explorer")
check(scroller.ClassName=="ScrollingFrame" and scroller.CanvasSize[2]==21*36)
scroller.CanvasPosition=Vector2.new(0,9*36)
scroller.signals.CanvasPosition.cb()
check(listed():find("Z9") and not listed():find("Contents"))
scroller.CanvasPosition=Vector2.new(0,0);scroller.signals.CanvasPosition.cb()
for i=#delayed,1,-1 do delayed[i]() end
check(image.ImageRectOffset.X==77*16 and badge.Text=="Fo")
for _,obj in ipairs(extra)do obj.Parent=nil end
find("Refresh").click()
row.click();now+=.41;row.click()
check(listed()=="" and find("ExplorerStatus").Text:find("authorized"))
find("Out").click()
check(listed():find("Contents"))
find("Out").click()
model.Parent=nil
find("Refresh").click()
row=find("InspectIn")
check(caption(row):find("Block"))
local press={UserInputType=1,UserInputState=1,Position={X=10,Y=10}}
row.InputBegan.cb(press)
row.click(press)
check(find("CopyPath").Text=="Workspace.Block" and not copied)
find("CopySelectedPath").click()
check(copied=="Workspace.Block")
SetClipboard=function(path) copied="upper "..path end
find("CopySelectedPath").click()
check(copied=="upper Workspace.Block")
SetClipboard=function()return false end
find("CopySelectedPath").click()
check(find("ExplorerStatus").Text:find("Use Copy"))
SetClipboard=function()error("unsupported")end
find("CopySelectedPath").click()
check(find("ExplorerStatus").Text:find("Use Copy"))
SetClipboard=nil
row.click()
check(caption(row):find("Block"))
row.click()
check(not row.Visible)
check(find("Properties").Parent==find("Explorer").Parent)
check(explorer.icon("Part").Image=="rbxasset://textures/ClassImages.png")
check(explorer.icon("Part").ImageRectOffset.X==16 and explorer.icon("Workspace").ImageRectOffset.X==304)
local card=find("Direction")
find("ExpandExplorer").click()
check(card.Parent==find("ExpandedExplorer"))
find("ExpandExplorer").click()
check(card.Parent==body)
find("Out").click()
check(caption(find("InspectIn")):find("Block"))
local untagged=Instance.new("Model",ws)
untagged.Name="Map"
local tile=Instance.new("Part",untagged)
tile.Name="Tile";tile.Transparency=0
part.Parent=nil
find("Refresh").click()
check(listed()=="" and find("ExplorerStatus").Text:find("Local view"))
find("LocalView").click()
check(listed()=="Map" and find("PathLabel").Text=="Workspace")
firstRow().click();firstRow().click()
check(listed()=="Tile" and find("PathLabel").Text=="Workspace / Map")
firstRow().click()
find("Draft").click()
check(find("ExplorerStatus").Text:find("Sharing is unavailable"))
check(not explorer.permitted(tile) and not explorer.editable(tile))
find("LocalView").click()
check(not listed():find("Tile"))
part.Parent=ws;untagged.Parent=nil
-- The supplied reference opens Workspace then uses Back to reach Game.
local services={}
local names={"SoundService","Players","Lighting","MaterialService","ReplicatedFirst","ReplicatedStorage","StarterGui",
    "StarterPack","StarterPlayer","Teams","Chat","TextChatService","LocalizationService","TestService",
    "CollectionService","RunService","TweenService","PhysicsService","PathfindingService","Debris","ProximityPromptService","GuiService"}
for _,name in ipairs(names)do services[name]=Instance.new(name,game) end
local core=Instance.new("CoreGui",game)
local server=Instance.new("ServerStorage",game)
local serverScriptService=Instance.new("ServerScriptService",game)
local allowedFolder=Instance.new("Folder",services.ReplicatedStorage)
allowedFolder.Name="Assets"
local allowedModel=Instance.new("Model",allowedFolder)
allowedModel.Name="Tree"
local secret=Instance.new("ModuleScript",allowedFolder)
secret.Name="Private"
local sg=Instance.new("ScreenGui",services.StarterGui)
sg.Name="Menu"
local frame=Instance.new("Frame",sg)
frame.Name="Content"
api.ChatUIAllowedClasses={Frame=true}
local other=Instance.new("Folder",services.Players)
other.Name="PrivateChild"
local player=Instance.new("Player",services.Players)
player.Name="PublicPlayer"
local playerGui=Instance.new("Folder",player)
playerGui.Name="PlayerGui"
local blocked=Instance.new("Folder",services.ReplicatedStorage)
function blocked:HasTag(t)return t=="ArcsenHidden" end
-- Toggle on: no artificial roots and no server/protected services.
watchers.ExplorerWorld(true)
check(find("PathLabel").Text=="Workspace")
find("Out").click()
check(find("PathLabel").Text=="Game" and find("Out").Interactable==false)
check(listed():find("Workspace,Players,Lighting,MaterialService,ReplicatedFirst,ReplicatedStorage"))
check(not listed():find("CoreGui") and not listed():find("ServerStorage"))
local function selectName(name)
    for _,v in ipairs(nodes)do
        if v.Name=="InspectIn" and v.Visible and caption(v)==name then
            v.click()
            find("OpenSelected").click()
            return
        end
    end
    error("missing service "..name)
end
selectName("ReplicatedStorage")
check(find("PathLabel").Text=="ReplicatedStorage" and listed()=="Assets")
selectName("Assets")
check(listed()=="Tree")
check(explorer.localReadable(allowedModel) and not explorer.permitted(allowedModel))
check(not explorer.localReadable(secret) and not explorer.localReadable(blocked))
find("Out").click()
find("Out").click()
selectName("StarterGui")
selectName("Menu")
check(listed()=="Content")
find("Out").click();find("Out").click()
selectName("Players")
check(listed()=="PublicPlayer" and explorer.localReadable(player))
check(not explorer.localReadable(other) and not explorer.localReadable(playerGui))
selectName("PublicPlayer")
check(listed()=="" and find("ExplorerStatus").Text:find("metadata"))
find("Out").click();find("Out").click()
local scroller=find("Explorer")
check(scroller.CanvasSize[2]==23*36)
scroller.CanvasPosition=Vector2.new(0,12*36)
scroller.signals.CanvasPosition.cb()
check(listed():find("GuiService"))
check(not explorer.localReadable(core) and not explorer.localReadable(server) and not explorer.localReadable(serverScriptService))
check(not explorer.editable(allowedModel))
watchers.ExplorerWorld(false)
check(not explorer.localReadable(allowedFolder) and listed()=="")
for _,service in pairs(services)do service.Parent=nil end
core.Parent=nil;server.Parent=nil;serverScriptService.Parent=nil
watchers.ExplorerWorld(true)
check(find("PathLabel").Text=="Workspace")
local p=explorer.proposal(part,.4,chat)
panel.reviewExplorer(p)
check(find("AskFirst").Visible and part.Transparency==0)
find("Deny").click()
check(part.Transparency==0 and not explorer.approve(p,chat))
p=explorer.proposal(part,.6,chat)
panel.reviewExplorer(p)
find("AllowOnce").click()
check(part.Transparency==.6 and not explorer.approve(p,chat))
find("ExpandExplorer").click()
local expanded=find("ExpandedExplorer")
panel.beforeRender("b")
check(not expanded.Parent and not body.Parent and not panel.isOpen())
local preview={}
''' + section('    function preview.finish(meta)','    function preview.inspect(meta') + section('loc.API.FailGeneration = function','loc.API.GenerateResponseCore = function') + r'''
api.Preview17=preview
local root=Instance.new("Frame",c_scr)
local meta={preview17={root=root},diagnosticStage="HTTP transport"}
chat.RequestMeta=meta;chat.Busy=true;chat.RequestGenerationId=3
chat.Messages={{role="user"}}
local released,stopped=false,false
api.Workspace.stopWatchdog=function(m)stopped=m==meta end
api.Workspace.redact=function(t)return t end
api.UpdateSendButton=function()released=not chat.Busy end
api.RenderChat=function()error("render unavailable")end
api.FailGeneration("a",2,1,"stale")
check(chat.Busy and root.Parent==c_scr)
api.FailGeneration("a",3,1,"HTTP_SERVICE_UNAVAILABLE")
check(not root.Parent and not meta.preview17 and meta.Cancelled)
check(released and stopped and chat.RequestGenerationId==4)
check(chat.Messages[1].canRetry and chat.Messages[1].requestError:find("HTTP_SERVICE_UNAVAILABLE"))
print(n,"inline checks passed")
'''
with tempfile.TemporaryDirectory() as tmp:
    test=Path(tmp)/"inline.luau"
    test.write_text(suite,encoding="utf-8")
    subprocess.run(["luau",str(test)],check=True)

# Validate the public local directory metadata against the cached engine catalog.
import json, re, os
cache=Path(os.environ.get("ROBLOX_API_DUMP",".api-cache/Mini-API-Dump.json"))
if cache.is_file():
    catalog={c["Name"]:c for c in json.loads(cache.read_text())["Classes"]}
    services=re.findall(r'(\w+)=\d+',section('    local serviceOrder={','    -- Only public'))
    for name in services:
        assert "Service" in catalog[name]["Tags"], name
    prop_count=0
    for line in section('    explorer.properties={','    function explorer.describe(ref)').splitlines():
        match=re.match(r'\s*(\w+)=\{(.*)\},',line)
        if not match: continue
        c,body=match.groups()
        for name,kind,category in re.findall(r'\{"([^"]+)","([^"]+)","([^"]+)",false\}',body):
            prop=next(m for m in catalog[c]["Members"] if m["Name"]==name and m["MemberType"]=="Property")
            assert prop["Security"]["Read"]=="None" and prop["ValueType"]["Name"]==kind,(c,name)
            prop_count+=1
    print(len(services)+prop_count,"Explorer service/property metadata checks passed")
else:
    print("Explorer metadata check skipped: no cached API dump")
