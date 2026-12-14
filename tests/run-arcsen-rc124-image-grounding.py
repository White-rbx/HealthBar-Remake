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
start=source.index("loc.API.FilterRetrievedImageSources=function")
end=source.index("loc.API.PerformImageSearch = function",start)
helper=source[start:end]
tests=(root/"tests"/"arcsen-rc124-image-grounding.luau").read_text()
with tempfile.TemporaryDirectory() as t:
    p=Path(t)/"image_filter.luau"
    p.write_text("local loc={API={}}\n"+helper+"\n"+tests)
    subprocess.run([str(Path(args.luau).resolve()),str(p)],check=True)
# The production generation path must actually call the same filter.
assert "loc.API.FilterRetrievedImageSources(parsedMessages,requestMeta.ImageSearchResults)" in source
assert "requestMeta.ImageSearchResults[1]" not in source
print("PASS production generation uses exact filter and removes first-result fallback")
