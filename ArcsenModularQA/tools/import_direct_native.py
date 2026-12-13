"""Select reviewed supported native source from a pinned original, never run it."""
from pathlib import Path
import hashlib,json,sys
w=Path(__file__).resolve().parent.parent
src=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(src).hexdigest()=='928f409b78445b76d0b795e125ae50c0dd650251eb593ae15c779385d37d4cce'
lines=src.decode().splitlines(keepends=True)
def span(a,b):return ''.join(lines[a-1:b])
m=json.load(open(w/'architecture.json'))['originalSourceUpgrade']
# Reconstitute reviewed original construction from actual original source lines,
# preserving the previously verified native/mobile adaptations.
base=(w/'src/UI/Layout.lua').read_text().splitlines(keepends=True)
for sec in m['sourceSections']:
 if sec['module']=='src:Layout':
  for old,new in sec['pairs']:
   assert lines[old-1].strip()==base[new-1].strip()
   base[new-1]=lines[old-1]
s=''.join(base);a=s.index('-- DIRECT ORIGINAL SOURCE:');b=s.index('function Layout.mountOriginal(v,parent,branding)',a)
constructor=s[a:b]
start=constructor.index('    local function Corner(');end=constructor.index('    local props=',start)
helpers=span(233,238)+span(242,265)+span(269,287)
helpers=helpers.replace('local Corner = Instance.new("UICorner")','local Corner = Instance.new("UICorner")\n  Corner.Name="UICorner"').replace('local list = Instance.new("UIListLayout")','local list = Instance.new("UIListLayout")\n    list.Name="UIListLayout"')
helpers=helpers.replace('parent:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")','parent:FindFirstChild("HeaderStroke") or Instance.new("UIStroke")')
helpers=helpers.replace('    stroke.Parent = parent','    stroke.Name = "HeaderStroke"\n    stroke.Parent = parent')
helpers+='local ASMBorder,LJMRound="ASMBorder","LJMRound"\n'
gradient=span(291,347)
assert gradient.rstrip().endswith('end')
gradient=gradient.replace('    local grad = parent:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")','''    if not ColorSequenceKeypoint or not NumberSequenceKeypoint or not NumberSequence then
        local gradient=v:gradient(parent,colors[1],colors[#colors])
        gradient.Rotation=rotation
        return gradient
    end
    local grad = parent:FindFirstChild("UIGradient") or Instance.new("UIGradient")
    grad.Name="UIGradient"''')
helpers+='local Vector2,ColorSequence=v.env.Vector2,v.env.ColorSequence\n'+gradient
constructor=constructor[:start]+helpers+constructor[end:]
body='-- Source base: pinned original Arcsen.lua (verified full blob); supported native statements only.\n'+span(510,514)+'\n'+constructor
anchor='    v.sidebar=f1;v.window=f2;v.bar=bar;v.topic=topic;v.version=vers'
assert anchor in body
body=body.replace(anchor,'''    if v.options.adoptRoot==true then
        loc.gpt,loc.f1,loc.f2,loc.bar,loc.scr,loc.inf2,loc.chat=gpt,f1,f2,bar,scr,inf2,chat
        loc.c_fr,loc.c_scr,loc.c_input,loc.c_box,loc.c_b_send,loc.c_b_more,loc.c_options=c_fr,c_scr,c_input,c_box,c_b_send,c_b_more,c_options
        loc.settingsPage,loc.settings=settingsPage,settings
        loc.IsArcsenChatOpen=function() return gpt.Visible end
    end
'''+anchor)
target=w/'direct/original_native.lua'
if '--check' in sys.argv: assert target.read_text()==body
else: target.write_text(body)
print('Direct original source candidate',len(body.encode()),'bytes')
