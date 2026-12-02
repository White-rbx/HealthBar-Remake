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
    examples.append(document)
assert examples, "Viewport prompt must include complete examples"
fixture += "\nfor _,doc in ipairs(" + luau(examples) + ') do assert(scene.validate(doc,48)); print("PASS prompt: "..doc.title) end'
scroll_production = clip("loc.API.CreateChatScrollController=", "\ndo\n    local controller=loc.API.CreateChatScrollController")
scroll = scroll_production + "\nlocal createController=loc.API.CreateChatScrollController\n" + (tests / "arcsen-pre433-scroll.luau").read_text()
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau")
args = parser.parse_args()
with tempfile.TemporaryDirectory(prefix="arcsen-pre44-") as tmp:
    for name, script in [("viewport", fixture), ("scroll", scroll)]:
        path = Path(tmp) / (name + ".luau")
        path.write_text(simulation + "\n" + script)
        subprocess.run([str(Path(args.luau).resolve()), str(path)], check=True)
