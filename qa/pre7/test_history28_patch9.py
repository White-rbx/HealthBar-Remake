"""Run the actual draft, history, backup and persistence code against an in-memory filesystem."""
import subprocess,tempfile
from pathlib import Path
src=Path('Arcsen.lua').read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
code=r'''
local n=0
local function check(v) n+=1;assert(v,"case "..n) end
local function copy(v)
    if type(v)~="table" then return v end
    local obj={}
    for k,val in pairs(v) do obj[k]=copy(val) end
    return obj
end
local function identity(x)return x end
local function noop()end
local api={ChatData={},Workspace={},ChatFile="primary",NormalizeChatPreferences=function()return {}end,
    SafeRetryOptions=noop,CopySceneIntent=noop,NativeCapabilityExamples={},InputFormatting={messageRuns=noop},
    ApplyChatBackgroundTransparency=noop,EnsureArcsenStorage=noop,TabMemory={sync=noop,transfer=noop},
    WebTurn={transfer=noop},ColorToRGB=noop,StatePalette={Normal={}},RenderChat=noop}
local loc={API=api}
local w=api.Workspace
local nextID=0
function w.id() nextID+=1;return "tab-"..nextID end
w.syncTabs=noop;w.refreshTabs=noop;w.prefix=identity;w.clean=identity;w.redact=identity
w.loadedMessages=identity;w.messageID=w.id;w.safeReplayFields=noop;w.contextSetting=noop
w.stickers={};w.reactions={};w.readVariants=noop;w.cloneData=copy;w.storageData=copy
w.shareText=function(t)return (tostring(t or ""):gsub("SECRET","[redacted]"))end
local function addchat(_,title,id)
    api.ChatData[id].TitleLabel={Text=title}
    return {Name=id}
end
local fs,objects={},{}
local archive="ExperienceSettings/Arcsen/AllTabChat.json"
local broken=false
local http={GenerateGUID=w.id}
local s={HttpService=http}
function http:JSONEncode(data)
    local key="json"..(#objects+1)
    table.insert(objects,copy(data))
    return key
end
function http:JSONDecode(raw) return copy(assert(objects[tonumber(raw:match("^json(%d+)$"))])) end
local function isfile(k)return fs[k]~=nil end
local function readfile(k)return fs[k]end
local function writefile(k,v) if broken and k=="primary" then return false end;fs[k]=v end
local function warn()end
local task={delay=function(_,fn)fn()end}
'''+part('    w.dates=function(chat)','    w.rename=function(')+part('    local function displayDate(value)','    w.highlight=function')+part('loc.API.DraftChatTitle = function','\nend\n')+'\nend\n'+part('loc.API.CreateChat = function','loc.API.PendingInputFiles = loc.API.PendingInputFiles or {}')+part('loc.API.Workspace.recordSubmission=', '-- New-message indicators')+part('    function w.archiveDrafts(data)','\nend\n\ndo')+part('-- Local transcript mirror.', 'new.MouseButton1Click:Connect(function()')+r'''
local b=api.HistoryBackup
b.bind()
local history={}
for i=1,65 do history[tostring(i)]={Messages={},Title="Chat "..i} end
check(#w.history(history,"","Recent Activity")==40)
check(#w.history(history,"","Recent Activity",nil,80)==65)
local id=api.CreateChat("")
check(api.ChatData[id].Tab.Name==id)
check(#w.history(api.ChatData,"","Recent Activity")==1)
check(api.SaveChats())
check(http:JSONDecode(fs.primary).Chats[id].PendingFirstReply)
local draft=api.ChatData[id]
local message={role="user",text="สวัสดี SECRET",timestamp=12,attachments={{path="private"}}}
w.recordSubmission(draft,message,{})
check(api.SaveChats())
check(#b.parse(fs[archive])==1)
local file=b.parse(fs[archive])[1]
check(file.Messages[1].text=="สวัสดี [redacted]" and not file.Messages[1].attachments)
api.ChatData={}
api.LoadChats()
draft=api.ChatData[id]
check(draft.IsDraft and draft.HistoryDraft and draft.Messages[1].canRetry)
local tab=draft.Tab
table.insert(draft.Messages,{role="assistant",text="reply",timestamp=14})
check(w.promoteDraft(id,draft) and draft.Tab==tab and not draft.IsDraft)
api.ChatData.here={IsHereChat=true,Messages={}}
api.ChatData.closed={NoSessionMemory=true,Messages={}}
api.ChatData.retired={IsOpenChat=true,Messages={}}
check(api.SaveChats())
local snapshot=fs[archive]
check(#b.parse(snapshot)==1 and #b.parse(snapshot)[1].Messages==2)
local function count()local j=0;for _ in pairs(api.ChatData)do j+=1 end;return j end
local before=count()
b.action("Import");b.action("Import");check(count()==before)
draft.Messages[1].text="keep current"
b.action("Import");check(count()==before and b.status:find("1 ID conflicts",1,true))
b.cancel();b.action("Import");check(count()==before)
fs[archive]="bad";b.action("Import");check(count()==before)
fs[archive]=snapshot;b.action("Import");check(count()==before)
broken=true;b.action("Import");broken=false;check(count()==before)
local doc=http:JSONDecode(snapshot)
doc.Chats[1].Messages[2].luaScriptCode="ignored"
doc.Chats[1].Messages[2].imageSources={"ignored"}
fs[archive]=http:JSONEncode(doc)
b.action("Import");check(count()==before)
b.action("Import");check(count()==before+1 and draft.Messages[1].text=="keep current")
for _,chat in pairs(api.ChatData)do
    if chat.RestoredFrom then
        check(chat.NoSessionMemory and chat.NoGlobalMemory and chat.Tab and chat.ID~=id)
        local reply=chat.Messages[2]
        check(reply.WorkspaceReplay and not reply.luaScriptCode and not reply.imageSources)
    end
end
b.action("Import");b.action("Import");check(count()==before+1)
local external=fs[archive]
check(api.SaveChats() and fs[archive]==external)
b.action("Export");check(fs[archive]==external)
b.action("Export");check(fs[archive]~=external)
doc.Chats[1].Messages[1].role="system"
check(not pcall(b.parse,http:JSONEncode(doc)))
doc.Chats[1].Messages[1].role="user"
table.insert(doc.Chats,doc.Chats[1])
check(not pcall(b.parse,http:JSONEncode(doc)))
api.PolicyReadOnly=true
local old=fs[archive]
b.action("Export");b.action("Export")
check(fs[archive]==old)
print(n,"Pre.7.28-p9 history and recovery checks passed")
'''
with tempfile.TemporaryDirectory() as tmp:
    p=Path(tmp)/'history.luau'
    p.write_text(code)
    subprocess.run(['luau',str(p)],check=True)
