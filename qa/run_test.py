from pathlib import Path
p=Path(__file__).parent
source=(p.parent/'Arcsen_QA.lua').read_text()
header='return function(env)\n'
for name in 'game script Instance Enum UDim UDim2 Vector2 Color3 ColorSequence ColorSequenceKeypoint NumberSequence NumberSequenceKeypoint TweenInfo task warn DateTime workspace typeof'.split():
    header+=f'local {name}=env.{name}\n'
(p/'NativeEntryTest.lua').write_text(header+source+'\nend\n')

# Generate the historical assertion runner from the exact preserved excerpt.
source=(p/'NativeEntryTest.lua').read_text()
assert source.count('end -- mount')==1
(p/'HistoricalEntryTest.lua').write_text(source.replace('end -- mount',(p/'historical_excerpt.luau').read_text()+'\nend -- mount'))
test=(p/'test_initial.luau').read_text()
test=test[:test.index('check("identity and host diagnostics independent"')].replace('require("./NativeEntryTest")','require("./HistoricalEntryTest")')
(p/'test_historical.luau').write_text(test+'boot()\nprint("Historical excerpt complete")\n')
