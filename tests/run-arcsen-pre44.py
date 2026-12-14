"""Exercise the production viewport runtime in a deterministic Luau harness."""
import argparse
import json
import re
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
tests = root / "tests"
source = (root / "Arcsen.lua").read_text()

def clip(first, last):
    start = source.index(first)
    return source[start:source.index(last, start)]

def luau(value):
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, dict):
        return "{" + ",".join("[" + luau(key) + "]=" + luau(item) for key, item in value.items()) + "}"
    if isinstance(value, list):
        return "{" + ",".join(map(luau, value)) + "}"
    if isinstance(value, bool):
        return str(value).lower()
    return "nil" if value is None else str(value)

simulation = (tests / "arcsen-pre43-sim-gui.luau").read_text()
production = clip("-- Scene fields and constructors", "loc.API.ValidateChatUIComponent =")
native = clip("-- Absolute GUI measurements", "loc.API.NativeResponseFullPrompt =") + "\n" + clip("loc.API.RenderPolicy=", "loc.API.BuildSystemPrompt =")
diagnostics = clip("-- Generation diagnostics and outbound JSON validation.", "-- ===== API backend")
fixture = (tests / "arcsen-pre44-viewport.luau").read_text().replace("-- PRODUCTION", diagnostics+"\n"+native+"\n"+production)
examples = []
for marker in re.finditer(r"\[\[ARCSEN_UI:(?=\{)", production):
    tail=production[marker.end():]
    if tail.startswith('{"title":"My scene"'):
        continue
    document, stop=json.JSONDecoder().raw_decode(tail)
    assert tail[stop:stop+2]=="]]", document.get("title")
    examples.append((tail[:stop], document))
assert examples, "Viewport prompt must include complete examples"
fixture += "\n" + clip("loc.API.RepairChatUIJSONSyntax =", "-- Explicit, permitted UI turns")
fixture += "\n" + clip("loc.API.ValidateChatUIComponent =", "loc.API.ChatUIApplyBinding =")
fixture += "\n" + clip("loc.API.IsImageCorrection=function", "loc.API.PerformImageSearch = function")
fixture += "\n" + clip("loc.API.IsChatUICreationRequest =", "-- Scan only a single JSON object.")
fixture += "\n" + clip("loc.API.ExtractChatUIMarker =", "-- Repair only unambiguous JSON")
fixture += "\n" + clip("loc.API.GetProviderTruncationDiagnostic =", "loc.API.PerformRequest =")
fixture += "\nlocal promptExamples=" + luau(dict(examples)) + "\nlocal sceneExamplesForRendering=table.clone(promptExamples)"
fixture += """
s.HttpService.JSONDecode=function(_,raw) return assert(promptExamples[raw],"Expected a prompt fixture") end
for raw,doc in pairs(promptExamples) do
    local extracted,prose=loc.API.ExtractChatUIMarker("A [[ARCSEN_UI:"..raw.."]] B")
    assert(extracted==raw and prose=="A  B")
    local validated,reason=loc.API.ValidateChatUIComponent(extracted,nil,true)
    assert(validated and validated.title==doc.title,reason)
    print("PASS prompt wire: "..doc.title)
end
assert(loc.API.GetResponseRoute("A","Create a 3D model with Native UI sliders")=="Generative")
assert(loc.API.GetResponseRoute("A","Explain how a ViewportFrame works")=="Standard")
local prefs=loc.API.ChatPreferences
loc.API.ChatPreferences={NewAIResponse=true}
assert(loc.API.GetResponseRoute("A","Create a Native chart")=="Native")
loc.API.ChatPreferences=prefs
print("PASS 3 route checks")
do
loc.API.ChatPreferences={NewAIResponse=true}
local legacy=loc.API.GetResponseRouteCore("A","Show me a sunset photo")
assert(legacy=="Native","fixture must exercise the previous false Native route")
local r,expects,guide,scene,native,blocked=loc.API.GetResponseRoute("A","Show me a sunset photo")
assert(r=="Standard" and not expects and not guide and not scene and not native and blocked==true)
print("PASS RC124 explicit photo request is no longer routed to generated art or a newly enabled search")
r,expects,guide,scene,native,blocked=loc.API.GetResponseRoute("A","Find a photo of a cat")
assert(r=="Standard" and not blocked and loc.API.ShouldSearchImages("Find a photo of a cat"))
print("PASS RC124 existing eligible standard route remains unchanged")
r,expects,guide,scene,native,blocked=loc.API.GetResponseRoute("A","ขอรูปแมว")
assert(r=="Standard" and blocked==true)
print("PASS RC124 newly recognized Thai retrieval fails closed without activating transport")
assert(loc.API.GetResponseRoute("A","Draw a sunset using shapes")=="Native")
assert(loc.API.GetResponseRoute("A","Explain how image search works")=="Standard")
assert(not loc.API.ShouldSearchImages("Find a photo of a cat, plain text only"))
print("PASS RC124 explicit drawing, ordinary explanation and text-only instruction remain distinct")
loc.API.ChatPreferences=prefs
end
print("PROMPT_BYTES",#scene.prompt(false),#scene.prompt(true))
"""
fixture += "\n" + clip("loc.API.ExtractChatUIPlainJSON =", "loc.API.ChatUIAllowedClasses =")
fixture += "\n" + clip("loc.API.BuildSystemPrompt =", "-- Editor integration reads")
fixture += "\n" + clip("-- Detect protocol-shaped output", "loc.API.GenerateResponseCore =")
fixture += "\n" + clip("loc.API.GenerateResponse = function", "loc.API.RetryFrom = function")
core = clip("    CorePrompt = [=[", "]=],").split("[=[",1)[1]
generative = clip("    GenerativeUIPrompt = [=[", "]=],").split("[=[",1)[1]
fixture += "\nlocal core443=" + luau(core) + "\nlocal generative443=" + luau(generative)
fixture += "\ndo local mathRenderer=loc.API.NativeMath\n" + (tests / "arcsen-pre443-uat.luau").read_text()
fixture += "\nloc.API.NativeMath=mathRenderer\nend"
fixture += "\n" + clip("loc.API.SyntaxGlobals =", "-- Composer formatting")
fixture += "\n" + (tests / "arcsen-pre45-composition.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4521-math.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4522-markdown.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4526-preview.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4527-syntax.luau").read_text()
native_examples = dict((raw, json.loads(raw)) for raw in re.findall(
    r"\[\[ARCSEN_NATIVE\]\](\{.*?\})\[\[/ARCSEN_NATIVE\]\]",
    clip("loc.API.NativeCapabilityExamples =", "loc.API.BuildSystemPrompt ="), re.S))
graph_examples = [
    document
    for filename in ("arcsen-pre4514-graphs.json", "arcsen-pre4517-science.json")
    for document in json.loads((tests / filename).read_text())
]
native_examples.update({json.dumps(document,ensure_ascii=False,separators=(",",":")):document for document in graph_examples})
fixture += "\nlocal nativeExamples=" + luau(native_examples)
fixture += "\nloc.API.NativeResponsePrompt=[=[" + clip("loc.API.NativeResponsePrompt = [=[", "]=]").split("[=[", 1)[1] + "]=]"
fixture += "\nloc.API.NativeResponseFullPrompt=[=[" + clip("loc.API.NativeResponseFullPrompt = [=[", "]=]").split("[=[", 1)[1] + "]=]"
fixture += "\ndo local w=loc.API.Workspace\n" + clip(
    "    local function contains(text,phrases)", "    w.estimate=") + "\nend"
fixture += "\n" + (tests / "arcsen-pre45-prompt.luau").read_text()
fixture += "\n" + clip("loc.API.GetTaskSummary = function", "-- Workspace preferences")
fixture += "\ndo local w=loc.API.Workspace\n" + clip("    w.prefix=function(value,limit)", "    w.dates=function") + "\nend"
fixture += "\n" + (tests / "arcsen-pre458-reliability.luau").read_text()
fixture += "\n" + clip("loc.API.UIRecovery={}", "loc.API.FailGeneration = function")
fixture += "\n" + (tests / "arcsen-pre4519-recovery.luau").read_text()
fixture += "\ndo local w=loc.API.Workspace\n" + clip(
    "    w.contextLimits=", "    local function contains(text,phrases)") + "\nend"
fixture += "\n" + clip("loc.API.ComposeUserContent =", "loc.API.PruneAttachmentQuota =")
fixture += """
local base64={encode=function() return "iVBORw0KGgpmaXh0dXJl" end}
local function readfile(path)
    if path=="synthetic.png" or path=="image.custom" then return "\\137PNG\\r\\n\\26\\nfixture" end
    if path=="synthetic.pdf" or path=="paper" then return "%PDF-fixture" end
    if path=="changed" then return "text replacing an approved binary" end
    error("Unknown attachment")
end
"""
fixture += "\n" + clip("loc.API.NormaliseWorkspacePath =", "loc.API.IsProtectedWorkspaceFile =")
fixture += "\n" + clip("loc.API.TextAttachmentExtensions =", "loc.API.AddInputFile =")
fixture += """
do
    local image={path="image.custom",kind="image",mimeType="image/png"}
    local pdf={path="paper",kind="document",mimeType="application/pdf"}
    local binary,missing=loc.API.LoadMultimodalAttachments({attachments={image,pdf}},"Gemini")
    assert(#binary==2 and #missing==0 and binary[1].mimeType=="image/png" and binary[2].mimeType=="application/pdf")
    print("PASS submitted binary transport uses validated metadata for extensionless and unknown-extension files")
    local okDeep,whyDeep=pcall(loc.API.LoadMultimodalAttachments,{attachments={image}},"DeepSeek")
    local okOpen,whyOpen=pcall(loc.API.LoadMultimodalAttachments,{attachments={pdf}},"OpenAI")
    assert(not okDeep and whyDeep:find("text-only",1,true) and not okOpen and whyOpen:find("PDF attachments are not supported",1,true))
    print("PASS provider limitations still apply to content-sniffed media")
    binary,missing=loc.API.LoadMultimodalAttachments({attachments={
        {path="changed",kind="image",mimeType="image/png"},
        {path="ExperienceSettings/Arcsen/private.bin",kind="image",mimeType="image/png"},
    }},"Gemini")
    assert(#binary==0 and #missing==2 and missing[1].reason:find("does not match",1,true)
        and missing[2].reason:find("Protected",1,true))
    print("PASS media is revalidated for signature and path ownership before payload construction")
end
"""
fixture += "\n" + clip("loc.API.ResponseGuard =", "loc.API.ParseAssistantResponse =")
fixture += "\n" + clip("loc.API.ParseAssistantResponse =", "-- Maintain the legacy parsed-response fields used by image search and state UI.") + "\nreturn loc.API.ParsedMessages\nend"
fixture += "\n" + (tests / "arcsen-pre4523-response.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4524-routing.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4525-diagnostics.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre458-transport.luau").read_text()
transport = diagnostics + "\n" + (tests / "arcsen-pre45121-http.luau").read_text().replace(
    "-- PRODUCTION", clip("loc.API.ResponseGuard =", "loc.API.ContentText ="))
scroll_production = clip("-- Absolute GUI measurements", "loc.API.NativeResponseFullPrompt =") + "\n" + clip("loc.API.CreateChatScrollController=", "\ndo\n    local layout=c_scr:FindFirstChildOfClass")
scroll = scroll_production + "\nlocal createController=loc.API.CreateChatScrollController\n" + (tests / "arcsen-pre433-scroll.luau").read_text()
ghost = (tests / "arcsen-pre443-ghost.luau").read_text()
ghost_production = "\n".join([
    clip("-- A session-only diagnostic buffer.", "loc.API.DrawMessageCore ="),
    clip("loc.API.DrawMessage=function", "-- New messages retain their sent timestamp"),
    clip("loc.API.CreateChatScrollController=", "-- The native TextBox remains"),
])
ghost = ghost.replace("-- PRODUCTION EXCERPTS", ghost_production)
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau")
parser.add_argument("--descriptor", type=Path, help="locally inspect a sanitized JSON descriptor from disk")
parser.add_argument("--descriptor-kind", choices=["scene", "native"], help="envelope for a detached descriptor")
args = parser.parse_args()
fixture += "\n" + (tests / "arcsen-pre4527-prompt.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre4528-stabilization.luau").read_text()
fixture += "\n" + clip("loc.API.ChatPreferences = {", "-- Accept either HEX or RGB")
fixture += "\n" + (tests / "arcsen-pre4529-compatibility.luau").read_text()
fixture += "\n" + (tests / "arcsen-rc1-rendering.luau").read_text()
fixture += "\n" + (tests / "arcsen-rc12-reliability.luau").read_text()
if args.descriptor:
    raw = args.descriptor.read_text()
    try:
        document = json.loads(raw)
    except ValueError:
        document = None
    kind = args.descriptor_kind or ("scene" if isinstance(document, dict) and "scene3d" in document else "native")
    fixture += "\nlocal inspectedRaw=" + luau(raw) + "\nlocal inspectedDoc=" + luau(document)
    native = "true" if kind == "native" else "false"
    fixture += """
do
    local trace=loc.API.GenerationTrace
    trace.set(true)
    trace.inspectNext=true
    s.HttpService.JSONDecode=function(_,raw)
        assert(raw==inspectedRaw or raw:match("^%s*(.-)%s*$")==inspectedRaw:match("^%s*(.-)%s*$"))
        return assert(inspectedDoc,"Invalid JSON")
    end
    loc.API.ChatUIMode="Allow"
    loc.API.ChatPreferences.NewAIResponse=true
    local native=KIND
    local wire=native and "[[ARCSEN_NATIVE]]"..inspectedRaw.."[[/ARCSEN_NATIVE]]" or "[[ARCSEN_UI:"..inspectedRaw.."]]"
    local meta={ChatUIMode="Allow",ExpectsChatUI=not native,NativeResponseEnabled=true,NativeIntent=native and "composition" or nil}
    local text,parts=loc.API.ProtectNativeResponse(wire,{finishReason="STOP"})
    local spec,_,failure,issue=loc.API.ResolveUIResponse(text,nil,meta,parts)
    if native and failure and issue and issue.code=="NATIVE_COMPONENT_REQUIRED" then
        local parsed,_,nativeIssue=loc.API.ParseNativeResponse(loc.API.RestoreNativeResponse(text,parts))
        for _,part in ipairs(parsed) do if part.kind=="block" then failure=nil; issue=nil; break end end
        if nativeIssue then issue=nativeIssue end
    end
    if failure then
        trace.record(meta,issue and issue.stage or "Descriptor validation",issue)
        print(trace.export())
    else
        print("LOCAL DESCRIPTOR ACCEPTED ("..(native and "Native" or "scene")..")")
    end
end
""".replace("KIND",native)
with tempfile.TemporaryDirectory(prefix="arcsen-pre44-") as tmp:
    for name, script in [("viewport", fixture), ("scroll", scroll), ("ghost", ghost), ("transport", transport)]:
        path = Path(tmp) / (name + ".luau")
        version = "local ver={sion=" + luau(re.search(r'sion = "([^"]+)"', source)[1]) + "}"
        path.write_text(version + "\n" + simulation + "\n" + script)
        subprocess.run([str(Path(args.luau).resolve()), str(path)], check=True)
