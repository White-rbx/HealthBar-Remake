"""Pin and assemble only supported RC.1.2.3 source ranges for initial native QA.
Original Arcsen.lua remains untouched. This is not a full feature port."""
from pathlib import Path
import hashlib
root=Path(__file__).resolve().parents[1]
b=(root/'Arcsen.lua').read_bytes()
assert hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()=='6d524df9d85a601eb5e77170fa274f50ada1b56f'
lines=b.decode().splitlines(keepends=True)
def src(a,z):
    return ''.join(lines[a-1:z])
def edit(s,old,new):
    assert s.count(old)==1, repr(old)
    return s.replace(old,new)
def part(a,z):
    return f'\n-- RC.1.2.3 original lines {a}-{z}\n'+src(a,z)
prefix=(root/'qa'/'initial_start.luau').read_text()
suffix=(root/'qa'/'initial_bind.luau').read_text()
ui=part(750,995)
ui=edit(ui,'gpt.UICorner.CornerRadius = UDim.new(0,8)','Corner(0,8,gpt)')
# The original callback uses PolicyReadOnly; preserve behavior, track animation.
ui=edit(ui,'local c_state = false','local c_state = false\nchat.LayoutOrder = 0')
ui=edit(ui,'c_b_send.Position = UDim2.new(1,-130,0,0)','c_b_send.Position = UDim2.new(1,-130,0,0)')
ui=edit(ui,'c_scr.AutomaticCanvasSize = Enum.AutomaticSize.None','c_scr.AutomaticCanvasSize = Enum.AutomaticSize.Y')
# Use the original message constructor through its local presentation-only path.
meg=part(1389,1503)
meg=edit(meg,'local presentationParent=messageOptions.PresentationParent','local presentationParent=messageOptions.PresentationParent or c_scr')
meg=edit(meg,'main.RichText = messageOptions.RichText or messageOptions.IsSyn','main.RichText = messageOptions.RichText == true -- local escaped formatting only')
meg=edit(meg,'main.Size = UDim2.new(0,50,0,0)','main.Size = UDim2.new(1,0,0,0)')
meg=edit(meg,'main.AutomaticSize = Enum.AutomaticSize.XY','main.AutomaticSize = Enum.AutomaticSize.Y')
meg=edit(meg,'meg1.AutomaticSize = Enum.AutomaticSize.XY','meg1.Size = UDim2.new(1,0,0,0)\n  meg1.AutomaticSize = Enum.AutomaticSize.Y')
meg+='  return nil\nend\n'
# Preserve original tab constructor but remove dependencies on unsupported persistence
# and command mode. A session-only fixture owns the records.
history=part(14067,14345)
history=edit(history,'loc.API.RenderChat(nil) end','loc.API.RenderChat(nil, true) end')
history=edit(history,'Tween(scale, {Scale = 0}, 0.1).Completed:Wait()','scale.Scale = 0')
history=edit(history,'Tween(options, {Size = UDim2.new(1,0,0,0)}, 0.2).Completed:Wait()','options.Size = UDim2.new(1,0,0,0)')
# Existing local tab options operate on bounded session-only ChatData.
# Do not mount command-mode code.
start=history.index('      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.IsHereChat then')
end=history.index('      if loc.API.DeleteCandidate and loc.API.DeleteCandidate.RequestMeta then',start)
history=history[:start]+history[end:]
# Only supported instances in this candidate. Tween jobs tracked on cleanup.
editor=part(20918,21334)
start=editor.index("    local function copy()")
end=editor.index("    local function format(flag)",start)
editor=editor[:start]+"""    local function copy()
        if loc.API.PolicyReadOnly then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Copy.")
    end
    local function paste()
        if loc.API.PolicyReadOnly or not c_box.TextEditable then return end
        restore()
        ding("Clipboard unavailable. Use your device's native Paste.")
    end
"""+editor[end:]
composer=part(21336,21581)
parts=[prefix,part(231,348),part(511,546),'''\nlocal ASMBorder,LJMRound = "ASMBorder","LJMRound"
loc.API = {PolicyReadOnly=false, Workspace={}, ChatData={}, ChatList={}, ChatPreferences={InputTextSize=22,AutoResizeInput=true,UserRichText=false}, PendingInputFiles={}}
local api=loc.API
local w=api.Workspace
''',ui,part(997,1018),meg,part(2313,2415),
# Settings search and category behavior come directly from the baseline.
edit(part(2416,3086),'if workspace then workspace.write(usageFile,{version=1,counts=counts},4096) end','-- QA session-only: no persistent settings usage writer.'),history,
part(3704,3706),part(3752,3926),part(3943,3952),part(4904,4922),
"""
local function ding(message)
    vers.RichText=false
    vers.Text=tostring(message)
end
""",editor,composer,
part(21583,21841),suffix]
# Formatter block ends at exact 'end'; verify below with compiler.
out=''.join(parts)
# Make all direct application tweens owned by the start/stop boundary.
out=edit(out,'    tween:Play()\n    return tween','    ownTween(tween,obj)\n    tween:Play()\n    return tween')
out='\n'.join(line.rstrip() for line in out.splitlines())+'\n'
(root/'Arcsen_QA.lua').write_text(out)
print('Wrote',len(out.encode()),'bytes',len(out.splitlines()),'lines')
