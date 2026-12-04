import argparse
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
source = (root / "Arcsen.lua").read_text()
parser = argparse.ArgumentParser()
parser.add_argument("luau", type=Path)
args = parser.parse_args()


def clip(first, last):
    start = source.index(first)
    return source[start:source.index(last, start)]


mock = (root / "tests/arcsen-pre43-sim-gui.luau").read_text()
script = r'''
local chat=Instance.new("Frame")
local c_options=Instance.new("Frame")
local c_b_more=Instance.new("TextButton")
local c_box=Instance.new("TextBox")
local listing,reads={},0
local folders={
    [""]={"root.txt","another.txt","docs","empty","large","bad.png","huge.pdf","../escape.txt","/outside.txt","ExperienceSettings/Arcsen"},
    docs={"Z.txt","note.txt","credential-content.txt","/unauthorized.txt"},
    empty={},
    large={},
}
for i=1,1515 do folders.large[i]=string.format("entry%04d.txt",i) end
local function listfiles(path)
    listing[#listing+1]=path
    return assert(folders[path],"unavailable")
end
local function isfolder(path) return folders[path]~=nil end
local data={["root.txt"]="ไทย",["another.txt"]="more",["docs/note.txt"]="note",["docs/Z.txt"]="last",
    ["docs/credential-content.txt"]='{"api_key":"fake-token-value"}',["bad.png"]="not a PNG",
    ["huge.pdf"]="%PDF-"..string.rep("x",4*1024*1024)}
local function isfile(path) return data[path]~=nil end
local function readfile(path) reads+=1; return assert(data[path],"unavailable") end
local function ding() end
loc.API.Workspace={prefix=function(text,n) return text:sub(1,n) end}
loc.API.Editor={MaxReadChars=30000}
loc.API.MaxAttachmentsPerRequest=3
loc.API.PendingInputFiles={}
loc.API.AttachmentUsageTimes={}
loc.API.ActiveChatID="main"
loc.API.ChatData={main={}}
loc.API.RefreshPendingAttachmentUI=function() end
'''
sections = [
    mock,
    script,
    clip("loc.API.NormaliseWorkspacePath =", "loc.API.IsProtectedWorkspaceFile ="),
    clip("loc.API.TextAttachmentExtensions =", "loc.API.EncodeAttachmentBase64 ="),
    clip("-- Local, user-driven attachments.", "loc.API.CancelMessageEdit ="),
    clip("do\n    local api=loc.API\n    local files=api.AttachmentFiles\n    local picker={}", "loc.API.ChatOptionRows = loc.API.ChatOptionRows or {}"),
    (root / "tests/arcsen-rc12-attachments.luau").read_text(),
]
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "attachments.luau"
    path.write_text("\n".join(sections))
    subprocess.run([str(args.luau.resolve()), str(path)], check=True)
