"""Build a fixture-only native LocalScript from the directly integrated Arcsen.lua.
Legacy host, transport and executable capabilities are omitted."""
from pathlib import Path
import hashlib
import re
import subprocess
root=Path(__file__).resolve().parents[1]
b=(root/'Arcsen.lua').read_bytes()
baseline=subprocess.check_output(['git','show','825b7ad:Arcsen.lua'],cwd=root)
assert hashlib.sha1(b'blob '+str(len(baseline)).encode()+b'\0'+baseline).hexdigest()=='6d524df9d85a601eb5e77170fa274f50ada1b56f'
source=b.decode()
original=baseline.decode().splitlines(keepends=True)
def src(a,z):
    # Select source intervals by the unchanged adjacent source anchors, rather
    # than old line offsets. Source edits inside these intervals are preserved.
    left=''.join(original[a-1:a+3])
    right=''.join(original[z:z+4])
    start=source.index(left)
    end=source.index(right,start)
    return source[start:end]
def clip(a,z):
    start=source.index(a)
    return source[start:source.index(z,start)]
def edit(s,old,new):
    assert s.count(old)==1, repr(old)
    return s.replace(old,new)
def part(a,z):
    return f'\n-- RC.1.2.3 original lines {a}-{z}\n'+src(a,z)
prefix=(root/'qa'/'initial_start.luau').read_text()
suffix=(root/'qa'/'initial_bind.luau').read_text()
ui=clip('gpt.Name = "Arcsen"', 'local c_attach = Instance.new("ScrollingFrame")')
# The original callback uses PolicyReadOnly; preserve behavior, track animation.
ui=edit(ui,'local c_state = false','local c_state = false\nchat.LayoutOrder = 0')
ui=edit(ui,'c_b_send.Position = UDim2.new(1,-130,0,0)','c_b_send.Position = UDim2.new(1,-130,0,0)')
# Use the original message constructor through its local presentation-only path.
meg=clip("local function meg(txt",'  b_body:SetAttribute("ArcsenIsSyn"')
meg=edit(meg,'main.RichText = messageOptions.RichText or messageOptions.IsSyn','main.RichText = messageOptions.RichText == true -- local escaped formatting only')
meg=edit(meg,'main.AutomaticSize = Enum.AutomaticSize.XY','main.AutomaticSize = Enum.AutomaticSize.Y')
meg+='  return nil\nend\n'
# Preserve original tab constructor but remove dependencies on unsupported persistence
# and command mode. A session-only fixture owns the records.
history=part(14067,14345)
history=edit(history,'Tween(scale, {Scale = 0}, 0.1).Completed:Wait()','scale.Scale = 0')
history=edit(history,'Tween(options, {Size = UDim2.new(1,0,0,0)}, 0.2).Completed:Wait()','options.Size = UDim2.new(1,0,0,0)')
# Existing local tab options operate on bounded session-only ChatData.
# Do not mount command-mode code.
start=history.index('      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.IsHereChat then')
end=history.index('      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.RequestMeta then',start)
history=history[:start]+history[end:]
# Only supported instances in this candidate. Tween jobs tracked on cleanup.
editor=part(20918,21334)
start=editor.index("    local function copy()")
end=editor.index("    local function format(flag)",start)
editor=editor[:start]+"""    local function copy()
        if loc.API.PolicyReadOnly then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Copy.")
    end
    local function paste()
        if loc.API.PolicyReadOnly or not c_box.TextEditable then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Paste.")
    end
"""+editor[end:]
composer=part(21336,21581)
# The two functions below include a native branch and a legacy-only branch
# in Arcsen.lua. Only the reviewed native branch is distributed.
draw=clip("loc.API.DrawMessageCore = function", "    loc.API.DrawChatForMessage = ")
draw+='    return nil\nend\n'
generate=clip("loc.API.GenerateResponse = function", "    local expectedRun = ")
generate+='    return false\nend\n'
# Keep the same SendMessage implementation and shared append/promotion path.
# The QA runtime has no command bridge, provider request or file access.
send=clip("loc.API.SendMessage = function", "-- Chat persistence stores")
# Exclude unreachable HereChat/command and message editing branches, not shared submission.
start=send.index("    loc.API.SendMessageActiveChat =")
end=send.index("    loc.API.UserText = ",start)
send=send[:start]+send[end:]
create=clip("loc.API.CreateChat = function","loc.API.PendingInputFiles =")
start=create.index("    else\n        loc.API.GUIDOK")
end=create.index("    loc.API.GUIDOK = nil",start)
create=create[:start]+"    else return nil, \"Local Fixture required\" end\n"+create[end:]
# RC124 acceptance uses the original validator/panel renderer only for fixed
# illustration fixtures. No general Native/Math response ingestion is added.
native=clip("loc.API.NativeScalar = function","-- Shared offline lexer.")
diagnostics=clip("-- Locate only a complete top-level object","loc.API.ScanNativeObject = function")
fallback=clip("loc.API.NativeComponentIssue = function","-- Native Math consumes display text only.")
renderer=clip("loc.API.RenderNativeResponse = function","loc.API.RC124IllustrationFixture=function")
renderer=edit(renderer,"local write=setclipboard or toclipboard or set_clipboard","local write=nil -- authorized native QA has no clipboard adapter")
acceptance=clip("loc.API.RC124IllustrationFixture=function","loc.API.NativeCapabilityExamples =")
# Pure production attachment-data check; no picker, local files or credentials.
attachment_check="loc.API.AttachmentFiles={}\ndo local api=loc.API; local files=api.AttachmentFiles\n"+clip("    local function binaryFormat(data)","    function files.classify(path,data)")+"end\n"
continuity="do local w=loc.API.Workspace\n"+clip("    w.contextLimits=","    local function contains(text,phrases)")+"end\n"
redact="do local w=loc.API.Workspace\n"+clip("    w.redact=function","    w.personalPath=")+"end\n"
parts=[prefix,part(231,348),part(511,546),"""
local ASMBorder,LJMRound = "ASMBorder","LJMRound"
loc.NativeTweenOwner=ownTween
loc.API = {PolicyReadOnly=false, Workspace={}, ChatData={}, ChatList={}, ChatPreferences={InputTextSize=22,AutoResizeInput=true,UserRichText=false}, PendingInputFiles={},
    NewMessageMarkerStates={},PendingNewMessageMarkers={},MaxAttachmentsPerRequest=3,AttachmentQuotaLimit=15}
local api=loc.API
local w=api.Workspace
""",ui,part(997,1018),meg,part(2313,2415),
edit(part(2416,3086),'if workspace then workspace.write(usageFile,{version=1,counts=counts},4096) end','-- QA session-only: no persistent settings usage writer.'),
part(3704,3706),part(3752,3926),part(3943,3952),
"do local w=loc.API.Workspace\n"+clip("    w.prefix=function", "    w.history=function")+"end\n",
"do local w=loc.API.Workspace\n"+clip("    w.historyPage=function", "    w.loadedMessages=function")+"end\n",
clip("loc.WorkspaceButton=function","loc.OpenWorkspaceMenu=function"),
clip("loc.API.ChatList = {}", "local function addchat("),history,
clip("loc.API.Workspace.sameDraftAttachments=", "-- New-message indicators"),
clip("loc.API.ColorToRGB = function", "loc.API.HexToColor ="),
part(4904,4922),
"""
local function ding(message)
    vers.RichText=false
    vers.Text=tostring(message)
end
""",editor,composer,clip("-- Welcome is a local sibling", "loc.API.RenderChat = function"),
clip("-- A session-only diagnostic buffer.", "loc.API.DrawMessageCore = function"),draw,
clip("loc.API.DrawMessage=function","-- New messages retain their sent timestamp"),
clip("loc.API.CreateChatScrollController=", "-- The native TextBox remains"),
clip("loc.API.RenderChat = function", "loc.API.TitleChat ="),
clip("loc.API.DraftChatTitle = function","-- Animation is presentation-only"),
create,
clip("loc.API.UpdateSendButton = function","-- Context-sensitive chat-tip"),
clip("loc.API.IsImageCorrection=function", "loc.API.PerformImageSearch = function"),
redact,continuity,attachment_check,diagnostics,native,fallback,renderer,acceptance,
generate,send,suffix]
out=''.join(parts)
out='\n'.join(line.rstrip() for line in out.splitlines())+'\n'
# Refuse to emit known external/executable capabilities into the native candidate.
assert not re.search(r"\b(?:loadstring|readfile|writefile|getgenv|setclipboard|getclipboard|HttpGet|request|require)\s*\(",out)
assert "ArcsenCommand" not in out and "CoreGui" not in out
# Acceptance projection includes no privileged adapter names or general Math/AI parser.
assert not re.search(r"\b(?:getgenv|loadstring|readfile|writefile|setclipboard|getclipboard|toclipboard|set_clipboard|HttpGet|http_request|getcustomasset|listfiles)\b",out)
assert "loc.API.NativeMath = {}" not in out and "loc.API.ParseNativeResponse = function" not in out
(root/'Arcsen_QA.lua').write_text(out)
print('Wrote',len(out.encode()),'bytes',len(out.splitlines()),'lines')
