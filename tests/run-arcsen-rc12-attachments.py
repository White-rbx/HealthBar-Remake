import argparse
import hashlib
import re
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
source_bytes = (root / "Arcsen.lua").read_bytes()
source = source_bytes.decode()
core = re.search(rb"\bCorePrompt\s*=\s*\[=\[(.*?)\]=\]", source_bytes, re.S)[1].removeprefix(b"\n")
assert len(core) == 12863
assert hashlib.sha256(core).hexdigest() == "3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2"
print("PASS\tCore Prompt bytes match the verified RC.1.2 source", flush=True)
parser = argparse.ArgumentParser()
parser.add_argument("luau", type=Path)
args = parser.parse_args()


def clip(first, last):
    start = source.index(first)
    return source[start:source.index(last, start)]


picker_source = clip("do\n    local api=loc.API\n    local files=api.AttachmentFiles\n    local picker={}",
                     "loc.API.ChatOptionRows = loc.API.ChatOptionRows or {}")
media_source = (clip("local function loadLocalAttachmentAsset", "local function addattach")
                + clip("    function files.localImage", "    function api.AddSingleInputFile") + picker_source)
assert not re.search(r"\b(?:HttpService\b|(?:Request|request|HttpGet|writefile|RecordAttachmentUsage|RecordDailyTokenUsage|loadstring)\s*\()",
                     media_source)
print("PASS\tPicker media code adds no network, write, execution or quota call", flush=True)

mock = (root / "tests/arcsen-pre43-sim-gui.luau").read_text()
script = r'''
local chat=Instance.new("Frame")
local c_options=Instance.new("Frame")
local c_b_more=Instance.new("TextButton")
local c_box=Instance.new("TextBox")
local vers=Instance.new("TextLabel")
local getcustomasset
local game
function methods:ReleaseFocus() self._focused=false end
local listing,reads={},0
local folders={
    [""]={"root.txt","another.txt","docs","empty","large","formats","bad.png","huge.pdf","../escape.txt","/outside.txt","ExperienceSettings/Arcsen"},
    docs={"docs/Z.txt","note.txt","/unauthorized.txt","note.txt"},
    empty={},
    large={},
    huge={},
    formats={
        "docs/../escape.txt","formats\\Source.LUA","formats/data.json"," space.txt","Case","case","README",
        "ชื่อ ภาษาไทย","data.custom","image.asset","paper","plain.pdf","unreadable.bin","song.mp3","clip.mp4",
        "archive.zip","Tokenization.md","sessional-notes.txt","auth.txt","api.key","example.pem","Notes.tmp",
    },
}
for i=1,1515 do folders.large[i]=string.format("entry%04d.txt",i) end
for i=1,12001 do folders.huge[i]=string.format("entry%05d.txt",i) end
folders.formats[50]="late entry"
local function listfiles(path)
    listing[#listing+1]=path
    return assert(folders[path],"unavailable")
end
local function isfolder(path) return folders[path]~=nil end
local data={["root.txt"]="ไทย",["another.txt"]="more",["docs/note.txt"]="note",["docs/Z.txt"]="last",
    ["docs/report.txt"]='{"api_key":"fake-token-value"}',["bad.png"]="not a PNG",
    ["huge.pdf"]="%PDF-"..string.rep("x",4*1024*1024),
    ["formats/data.custom"]="ข้อมูล",["formats/README"]="documentation",["formats/Case"]="upper",["formats/case"]="lower",
    ["formats/image.asset"]="\137PNG\r\n\26\nsynthetic",["formats/paper"]="%PDF-synthetic",
    ["formats/plain.pdf"]="just text",["formats/archive.zip"]="PK\3\4",["formats/unreadable.bin"]="\255",
    ["formats/ space.txt"]="leading space"}
local function isfile(path) return data[path]~=nil end
local function readfile(path) reads+=1; return assert(data[path],"unavailable") end
local notices={}
local function ding(message) notices[#notices+1]=message end
local manualFocus=false
local function captureFocus() manualFocus=true end
loc.API.Workspace={prefix=function(text,n) return text:sub(1,n) end}
loc.API.Editor={MaxReadChars=30000}
loc.API.MaxAttachmentsPerRequest=3
loc.API.PendingInputFiles={}
loc.API.AttachmentUsageTimes={}
loc.API.ActiveChatID="main"
loc.API.ChatData={main={}}
loc.API.ChatOptionRows={AddFile={Box={CaptureFocus=captureFocus}}}
loc.API.RefreshPendingAttachmentUI=function() end
'''
sections = [
    mock,
    script,
    clip("local function loadLocalAttachmentAsset", "local function addattach"),
    clip("loc.API.LayoutUnits={}", "loc.API.NativeResponseFullPrompt ="),
    clip("loc.API.NormaliseWorkspacePath =", "loc.API.IsProtectedWorkspaceFile ="),
    clip("loc.API.TextAttachmentExtensions =", "loc.API.EncodeAttachmentBase64 ="),
    clip("-- Local, user-driven attachments.", "loc.API.CancelMessageEdit ="),
    picker_source,
    (root / "tests/arcsen-rc12-attachments.luau").read_text(),
    (root / "tests/arcsen-rc122-image-preview.luau").read_text(),
]
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "attachments.luau"
    path.write_text("\n".join(sections))
    subprocess.run([str(args.luau.resolve()), str(path)], check=True)
