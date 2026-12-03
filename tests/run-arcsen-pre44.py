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
native = clip("loc.API.ValidateNativeRecoveryObject =", "loc.API.BuildSystemPrompt =")
fixture = (tests / "arcsen-pre44-viewport.luau").read_text().replace("-- PRODUCTION", native+"\n"+production)
examples = []
for marker in re.finditer(r"\[\[ARCSEN_UI:(?=\{)", production):
    tail=production[marker.end():]
    if tail.startswith('{"title":"My scene"'):
        continue
    document, stop=json.JSONDecoder().raw_decode(tail)
    assert tail[stop:stop+2]=="]]", document.get("title")
    examples.append((tail[:stop], document))
assert examples, "Viewport prompt must include complete examples"
fixture += "\n" + clip("loc.API.RepairChatUIJSONSyntax =", "-- Some models return valid UI JSON")
fixture += "\n" + clip("loc.API.ValidateChatUIComponent =", "loc.API.ChatUIApplyBinding =")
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
print("PROMPT_BYTES",#scene.prompt(false),#scene.prompt(true))
"""
fixture += "\n" + clip("loc.API.ExtractChatUIPlainJSON =", "loc.API.ChatUIAllowedClasses =")
fixture += "\n" + clip("loc.API.BuildSystemPrompt =", "-- Editor integration reads")
fixture += "\n" + clip("-- Detect protocol-shaped output", "loc.API.GenerateResponseCore =")
fixture += "\n" + clip("loc.API.GenerateResponse = function", "loc.API.RetryFrom = function")
core = clip("    CorePrompt = [=[", "]=],").split("[=[",1)[1]
generative = clip("    GenerativeUIPrompt = [=[", "]=],").split("[=[",1)[1]
fixture += "\nlocal core443=" + luau(core) + "\nlocal generative443=" + luau(generative)
fixture += "\n" + (tests / "arcsen-pre443-uat.luau").read_text()
fixture += "\n" + (tests / "arcsen-pre45-composition.luau").read_text()
native_examples = dict((raw, json.loads(raw)) for raw in re.findall(
    r"\[\[ARCSEN_NATIVE\]\](\{.*?\})\[\[/ARCSEN_NATIVE\]\]",
    clip("loc.API.NativeCapabilityExamples =", "loc.API.BuildSystemPrompt ="), re.S))
fixture += "\nlocal nativeExamples=" + luau(native_examples)
fixture += "\nloc.API.NativeResponsePrompt=[=[" + clip("loc.API.NativeResponsePrompt = [=[", "]=]").split("[=[", 1)[1] + "]=]"
fixture += "\nloc.API.NativeResponseFullPrompt=[=[" + clip("loc.API.NativeResponseFullPrompt = [=[", "]=]").split("[=[", 1)[1] + "]=]"
fixture += "\ndo local w=loc.API.Workspace\n" + clip(
    "    local function contains(text,phrases)", "    w.estimate=") + "\nend"
fixture += "\n" + (tests / "arcsen-pre45-prompt.luau").read_text()
scroll_production = clip("loc.API.CreateChatScrollController=", "\ndo\n    local layout=c_scr:FindFirstChildOfClass")
scroll = scroll_production + "\nlocal createController=loc.API.CreateChatScrollController\n" + (tests / "arcsen-pre433-scroll.luau").read_text()
ghost = (tests / "arcsen-pre443-ghost.luau").read_text()
ghost_production = "\n".join([
    clip("-- A session-only diagnostic buffer.", "loc.API.DrawMessageCore ="),
    clip("loc.API.DrawMessage=function", "-- New messages retain their sent timestamp"),
    clip("loc.API.CreateChatScrollController=", "-- Welcome is a local sibling"),
])
ghost = ghost.replace("-- PRODUCTION EXCERPTS", ghost_production)
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau")
args = parser.parse_args()
with tempfile.TemporaryDirectory(prefix="arcsen-pre44-") as tmp:
    for name, script in [("viewport", fixture), ("scroll", scroll), ("ghost", ghost)]:
        path = Path(tmp) / (name + ".luau")
        version = "local ver={sion=" + luau(re.search(r'sion = "([^"]+)"', source)[1]) + "}"
        path.write_text(version + "\n" + simulation + "\n" + script)
        subprocess.run([str(Path(args.luau).resolve()), str(path)], check=True)
