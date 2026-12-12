"""Independent byte/order comparison against the two preserved source appendices."""
from pathlib import Path
import re
base=Path(__file__).resolve().parent.parent
def appendix(path):
    txt=path.read_text(encoding="utf-8").split("APPENDIX A — OFFICIAL OWNER-SUPPLIED ANIMATION ASSET REGISTRY")[1].split("Intentional repeated references:")[0]
    result={}
    for char in ("MASCOT","PET"):
        body=txt.split("\n"+char+"\n")[1].split("\nPET\n")[0]
        result[char.title()]=[(action,int(fps or 0),tuple(ids.split(", "))) for action,n,fps,ids in re.findall(r"^(.+?) \| (\d+) frame reference\(s\) \| (?:Static|(\d+) FPS)[^\n]*\n  ([\d, ]+)$",body,re.M) if int(n)==len(ids.split(", "))]
    return result
a=appendix(next((base/"reference").glob("*Summary*")))
b=appendix(next((base/"reference").glob("*Master*")))
assert a==b
registry=(base/"src/Animation/AnimationRegistry.lua").read_text()
for char in ("Mascot","Pet"):
    section=registry.split("Registry."+char+"={",1)[1].split("\n}",1)[0]
    actual=[(action,int(fps),tuple(re.findall(r'"(\d+)"',frames))) for action,fps,frames in re.findall(r'\["([^"]+)"\]=\{fps=(\d+),loop=\w+,frames=\{([^}]*)\}',section)]
    assert a[char]==actual
    refs=[x for _,_,frames in actual for x in frames]
    assert (len(actual),len(refs),len(set(refs)))==((9,40,38) if char=="Mascot" else (7,20,18))
    order=registry.split("Registry.order."+char+"={",1)[1].split("}",1)[0]
    assert [x[0] for x in actual]==re.findall(r'"([^"]+)"',order)
refs=[x for c in a.values() for _,_,frames in c for x in frames]
assert len(refs)==60 and len(set(refs))==56
print("PASS | exact original Appendix A equality (both documents): 16 actions, 60 ordered references, 56 unique direct Image Asset IDs")
