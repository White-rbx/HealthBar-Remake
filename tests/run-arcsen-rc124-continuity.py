"""BF-02: run the original context builder and session hint against synthetic records."""
import argparse
import subprocess
import tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau")
args=parser.parse_args()
source=(root/"Arcsen.lua").read_text()
start=source.index("    w.contextLimits=")
end=source.index("    local function contains(text,phrases)",start)
production=source[start:end]
with tempfile.TemporaryDirectory() as t:
    file=Path(t)/"continuity.luau"
    file.write_text("local w={}\n"+production+"\n"+(root/"tests"/"arcsen-rc124-continuity.luau").read_text())
    subprocess.run([str(Path(args.luau).resolve()),str(file)],check=True)
assert "loc.API.Workspace.continuityHint(continuity)" in source
assert "startingChat.RequestSystemPrompt..=continuityHint" in source
print("PASS production generation consumes local session hint")
