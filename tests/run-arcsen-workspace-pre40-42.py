"""Run Pre.40–42 fixtures against sections of production Luau."""
import argparse
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
fixture_dir = root / "tests"
source = (root / "Arcsen.lua").read_text()

def clip(first, last):
    start = source.index(first)
    return source[start:source.index(last, start)]

shared = """
local c_fr=Instance.new("Frame")
local c_scr=Instance.new("ScrollingFrame")
c_scr.Parent=c_fr
c_scr.AbsoluteSize=Vector2.new(225,255)
local ASMBorder,LJMRound
local function Stroke(parent)
    local stroke=Instance.new("UIStroke")
    stroke.Parent=parent
    return stroke
end
"""
pre41 = """
local c_box={Text=""}
local f1=Instance.new("Frame")
local scr=Instance.new("Frame")
scr.Parent=f1
loc.API.Workspace={stopWatchdog=function() end,redact=function(value) return value end,clean=function(value) return value end}
loc.API.ChatList={}
loc.API.ChatData={}
loc.API.DraftChatTitle=function(value) return value end
loc.API.UpdateSendButton=function() end
loc.API.RenderChat=function() end
loc.API.ClearThinkingStatus=function() end
loc.API.SetThinkingStatus=function() end
loc.API.SetChatState=function() end
local function meg() end
local function addchat(_,_,id)
    local tab=Instance.new("TextButton")
    tab.Name=id
    tab.Parent=scr
    local scale=Instance.new("UIScale")
    scale.Scale=0.8
    scale.Parent=tab
    table.insert(loc.API.ChatList,tab)
    return tab
end
"""
composer = """
local chat=Instance.new("Frame")
chat.AbsoluteSize=Vector2.new(360,600)
local c_input=Instance.new("Frame")
c_fr.Parent=chat
c_input.Parent=chat
local c_box=Instance.new("TextBox")
c_box.Parent=c_input
c_box.TextEditable=true
c_box.TextSize=22
c_box.Font=Enum.Font.SourceSans
c_box.CursorPosition=1
c_box.SelectionStart=-1
c_box.Focused=signal()
c_box.FocusLost=signal()
function methods:CaptureFocus() self._focused=true end
function methods:IsFocused() return self._focused end
local c_attach=Instance.new("ScrollingFrame")
c_attach.Parent=c_fr
local c_options=Instance.new("ScrollingFrame")
c_options.Parent=c_fr
local c_b_send=Instance.new("TextButton")
local c_b_more=Instance.new("TextButton")
c_b_send.Parent=c_input
c_b_more.Parent=c_input
local c_state=false
local workspace={CurrentCamera={ViewportSize=Vector2.new(360,600)}}
loc.API.PendingInputFiles={}
""" + clip("c_b_send.Position =", "c_b_send.BorderMode") + clip("c_b_more.Position =", "c_b_more.BorderMode")

test_sections = {
    40: [clip("loc.WorkspaceButton=", "-- meg() message rendering")],
    41: [
        pre41,
        clip("loc.WorkspaceButton=", "loc.WorkspaceMenuPosition="),
        clip("do\n    local w=loc.API.Workspace\n    scr.Position", "local function addchat(file,"),
        "do local w=loc.API.Workspace\n" + clip("    w.titleMatches=", "    w.history=") + "\nend",
        clip("loc.API.Workspace.sameDraftAttachments=", "-- New-message indicators"),
        clip("loc.API.FailGeneration =", "loc.API.GenerateResponseCore ="),
        clip("loc.API.CancelGeneration =", "loc.API.RefreshPendingAttachmentUI ="),
    ],
    "457-welcome": [
        """local c_box=Instance.new("TextBox")
local DateTime={now=function() return {ToLocalTime=function() return {Hour=15} end} end}
loc.API.Default={UserNickname="User"}
local clipboard,stored=nil,nil
local function writefile(_,value) stored=value end
local function readfile() return stored end
local function isfile() return stored~=nil end
local encoded
s.HttpService.JSONEncode=function(_,value) encoded=table.clone(value); return "fixture" end
s.HttpService.JSONDecode=function() return table.clone(encoded) end
local ColorSequenceKeypoint={new=function(...) return {...} end}
loc.API.RenderChat=function(id) loc.API.ActiveChatID=id; loc.API.Workspace.refreshWelcome() end
""",
        clip("loc.API.EscapeRichText =", "loc.API.FormatSyntax ="),
        clip("loc.API.Workspace = {}", "\ndo\n    local w=loc.API.Workspace\n    local sequence=0"),
        clip("-- Welcome is a local sibling", "loc.API.RenderChat = function"),
    ],
    "4510-editor": [
        composer,
        """local utf8=table.clone(utf8)
local clipboardWritten,clipboardValue
local clipboardReads=0
local clipboardReaderAvailable=true
local function setclipboard(value) clipboardWritten=value end
local function getclipboard()
    clipboardReads+=1
    return clipboardReaderAvailable and clipboardValue or nil
end
local lastToast=""
local function ding(message) lastToast=message end
loc.API.ChatData={}
loc.API.ChatPreferences={UserRichText=true}
local gpt=Instance.new("Frame")
loc.IsArcsenChatOpen=function() return gpt.Position.X.Offset==0 end
loc.ResetMessageCounter=function() end
loc.UpdateMessageCounter=function() end
loc.ChatWasOpen=true
""",
        clip("    gpt:GetPropertyChangedSignal(\"Position\"):Connect", "\n\n    loc.ResetMessageCounter()"),
        clip("loc.API.EscapeRichText =", "loc.API.FormatSyntax ="),
        clip("-- Composer formatting is stored", "loc.API.GetTaskSummary ="),
        clip("-- Absolute GUI measurements", "loc.API.NativeResponseFullPrompt ="),
        clip("local function meg(txt", '  b_body:SetAttribute("ArcsenIsSyn"') + "\nend",
        clip("-- The native TextBox remains", "-- Welcome is a local sibling"),
        clip("loc.API.ComposeUserContent =", "loc.API.PruneAttachmentQuota ="),
    ],
    "4511-layout": [
        composer,
        """local positions=0
loc.API.ComposerEditor={position=function() positions+=1 end}
loc.API.InputFormatting={range=function(_,position) return position end}
local changes=0
loc.API.ChatScroll={viewportChanging=function() changes+=1 end}
c_scr.CanvasPosition=Vector2.new(0,170)
""",
        clip("-- Shared offline lexer.", "loc.API.NativeComponentIssue ="),
        clip("-- Absolute GUI measurements", "loc.API.NativeResponseFullPrompt ="),
        clip("loc.API.ChatPreferences = {", "-- Accept either HEX or RGB"),
        clip("-- Adaptive composer layout", "-- Welcome is a local sibling"),
    ],
    42: [
        "loc.API.Workspace={}\nloc.API.ChatPreferences={}",
        clip("local function meg(txt", '  b_body:SetAttribute("ArcsenIsSyn"') + "\nend",
        clip("loc.API.Workspace.buildPreview=", "-- Native Settings category"),
        "do local w=loc.API.Workspace\n" + clip("    w.usageMetrics=", "    w.usageSummary=") + "\nend",
    ],
}

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau", help="path to the Luau CLI")
args = parser.parse_args()
simulation = (fixture_dir / "arcsen-pre43-sim-gui.luau").read_text()
with tempfile.TemporaryDirectory(prefix="arcsen-workspace-") as tmp:
    for milestone, sections in test_sections.items():
        name = f"arcsen-pre{milestone}.luau" if isinstance(milestone, str) else f"arcsen-workspace-pre{milestone}-fixtures.luau"
        fixture = (fixture_dir / name).read_text()
        script = Path(tmp) / f"pre{milestone}.luau"
        script.write_text("\n".join([simulation, shared, *sections, fixture]))
        subprocess.run([str(Path(args.luau).resolve()), str(script)], check=True)
