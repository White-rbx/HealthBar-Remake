"""Run the production Settings page, registry and row helper in the Roblox UI mock."""
import argparse
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
tests = root / "tests"
source = (root / "Arcsen.lua").read_text()

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau", type=Path)
args = parser.parse_args()

first = source.index('local settingsPage=Instance.new("Frame")')
last = source.index("\n\n--[[ \naddset(name", first)
simulation = (tests / "arcsen-pre43-sim-gui.luau").read_text()
simulation = simulation.replace(
    "Destroying=signal(),InputBegan", "ChildAdded=signal(),ChildRemoved=signal(),MouseButton1Click=signal(),FocusLost=signal(),Destroying=signal(),InputBegan",
).replace(
    "if values.Parent then table.remove(values.Parent._children,table.find(values.Parent._children,self)) end",
    "if values.Parent then local old=values.Parent; table.remove(old._children,table.find(old._children,self)); old.ChildRemoved:Fire(self) end",
).replace(
    "values[key]=value\n                if self._properties",
    "values[key]=value\n                if key=='Parent' and value then value.ChildAdded:Fire(self) end\n                if self._properties",
)
fixture = (tests / "arcsen-pre4520-settings.luau").read_text()
native_start = source.index("loc.API.NativeRenderingFrame=addset")
native_end = source.index("\ndo\n    local policy=loc.API.RenderPolicy", native_start)
preview_start = source.index("-- Shared offline lexer.")
preview_end = source.index("loc.API.NativeComponentIssue =", preview_start)
fixture = fixture.replace("-- NATIVE SETTINGS", source[preview_start:preview_end] + "\n" + source[native_start:native_end])
preamble = '''local inf2=Instance.new("Frame")
local oset=true
local function Stroke() end
local function Gradient() end
function methods:IsFocused() return self.focused==true end
function methods:ReleaseFocus() self.focused=false end
'''
with tempfile.TemporaryDirectory(prefix="arcsen-settings-") as temp:
    script = Path(temp) / "settings.luau"
    script.write_text(simulation + "\n" + preamble + source[first:last] + "\n" + fixture)
    subprocess.run([str(args.luau.resolve()), str(script)], check=True)
