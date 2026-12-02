"""Run Pre.43 production Luau sections with a local Roblox API simulation."""
import argparse
import json
import re
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
fixture_dir = root / "tests"
source = (root / "Arcsen.lua").read_text()

def clip(first, last):
    start = source.index(first)
    return source[start:source.index(last, start)]

def luau(value):
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False).replace("\\u0000", "\\000")
    if isinstance(value, dict):
        return "{" + ",".join("[" + luau(key) + "]=" + luau(item) for key, item in value.items()) + "}"
    if isinstance(value, list):
        return "{" + ",".join(map(luau, value)) + "}"
    if isinstance(value, bool):
        return str(value).lower()
    return "nil" if value is None else str(value)

def raw(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))

prompt = clip("    GenerativeUIPrompt = [=[", "]=],")
examples = re.findall(r"(\[\[ARCSEN_UI:(\{.*?\})\]\])", prompt, flags=re.S)
assert len(examples) == 3, "Expected three fully formed prompt examples"
fixtures = json.loads((fixture_dir / "arcsen-generative-pre43-fixtures.json").read_text())
payload = {descriptor: json.loads(descriptor) for _, descriptor in examples}
motion = next(wire for wire, spec in payload.items() if spec["title"] == "Moving tile")
game = raw(fixtures["game"])
payload[game] = fixtures["game"]
for case in fixtures["invalid"]:
    case["raw"] = raw(case.pop("descriptor"))
    payload[case["raw"]] = json.loads(case["raw"])

definitions = "\n".join([
    "local payloads=" + luau(payload),
    "local wires=" + luau([example[0] for example in examples]),
    "local motionRaw=" + luau(motion),
    "local gameRaw=" + luau(game),
    "local invalid=" + luau(fixtures["invalid"]),
])
production = "\n".join([
    "do local w=loc.API.Workspace\n" + clip("    w.redact=function", "    w.personalPath=") + "\nend",
    clip("loc.API.NormalizeChatUIHeight =", "-- Sandbox setting"),
    clip("loc.API.GetProviderTruncationDiagnostic =", "loc.API.PerformRequest ="),
    clip("loc.API.ExtractChatUIMarker =", "-- Some models return valid UI JSON"),
    clip("loc.API.ChatUIAllowedClasses =", "loc.API.RestoreChatUIComponent ="),
    clip("loc.API.CreateChatUIComponent =", "loc.API.BuildChatUIExplorerSnapshot ="),
])
tests = (fixture_dir / "arcsen-generative-pre43-checks.luau").read_text()
simulation = (fixture_dir / "arcsen-pre43-sim-gui.luau").read_text()
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau", help="path to the Luau CLI")
args = parser.parse_args()
with tempfile.TemporaryDirectory(prefix="arcsen-pre43-") as tmp:
    script = Path(tmp) / "pre43.luau"
    script.write_text("\n".join([simulation, definitions, tests.replace("-- PRODUCTION SECTION", production)]))
    subprocess.run([str(Path(args.luau).resolve()), str(script)], check=True)
