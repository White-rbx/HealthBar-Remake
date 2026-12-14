"""Execute the production data-only image selection filter; no HTTP or provider calls."""
import argparse
import subprocess
import tempfile
from pathlib import Path
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("luau")
args=parser.parse_args()
root=Path(__file__).resolve().parents[1]
source=(root/"Arcsen.lua").read_text()
start=source.index("loc.API.IsImageCorrection=function")
end=source.index("loc.API.PerformImageSearch = function",start)
helper=source[start:end]
redact=source[source.index("    w.redact=function"):source.index("    w.personalPath=")]
prefix=source[source.index("    w.prefix=function"):source.index("    w.dates=function")]
clean=source[source.index("    w.clean=function"):source.index("    w.read=function")]
workspace="local loc={API={Workspace={},Active={}}}\nlocal w=loc.API.Workspace\n"+clean+"\n"+redact+"\n"+prefix
tests=(root/"tests"/"arcsen-rc124-image-grounding.luau").read_text()
with tempfile.TemporaryDirectory() as t:
    p=Path(t)/"image_filter.luau"
    p.write_text(workspace+"\n"+helper+"\n"+tests)
    subprocess.run([str(Path(args.luau).resolve()),str(p)],check=True)
# The production generation path must actually call the same filter.
assert "loc.API.FilterRetrievedImageSources(parsedMessages,requestMeta.ImageSearchResults,requestMeta.ImageQueryIntent or {})" in source
assert "requestMeta.ImageSearchResults[1]" not in source
assert "local intent,reason=loc.API.BuildImageQueryIntent(userText)" in source
assert "requestMeta.ImageQueryIntent=intent" in source
print("PASS production generation uses request-owned query metadata, exact filter and no first-result fallback")
