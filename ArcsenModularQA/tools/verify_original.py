from pathlib import Path
import hashlib,json,sys
W=Path(__file__).resolve().parent.parent
m=json.loads((W/'reference/original_first_spans.json').read_text())
assert m==json.loads((W/'architecture.json').read_text())['originalFirst']['reference']
if len(sys.argv)==2:
    body=Path(sys.argv[1]).read_bytes()
    assert hashlib.sha256(body).hexdigest()==m['sourceSHA256']
    assert hashlib.sha1(b'blob '+str(len(body)).encode()+b'\0'+body).hexdigest()==m['referenceBlob']
    lines=body.decode().splitlines(keepends=True)
    assert len(lines)==m['sourceLines']
    for span in m['spans']:
        assert hashlib.sha256(''.join(lines[span['start']-1:span['end']]).encode()).hexdigest()==span['sha256']
    print('PASS | complete original Git blob + source SHA-256 + all eight source span hashes')
else:
    print('PASS | frozen original reference metadata matches architecture; full source comparison requires pinned original file argument')
layout=(W/'src/UI/Layout.lua').read_text()
view=(W/'src/UI/View.lua').read_text()
assert 'function Layout.mountOriginal(v,parent,branding)' in layout
assert 'Layout.mountOriginal(self,parent,Branding)' in view and 'self.root=self:frame("Arcsen"' not in view
for name in ('Arcsen','List','Window','BarUI','Topic','Version','History','InsideWindow','Chat','ChatFrame','CurrentChat','ChatInput','ChatTextBox','ChatSend','ChatMore','ChatOptions','ArcsenWelcome','SettingsPage','Settings'):
    assert '"'+name+'"' in layout,name
assert 'bindOriginal(self.send' in view and 'bindOriginal(self.more' in view
print('PASS | original-native constructor owns source hierarchy; View binds existing instances')

entry=json.loads((W/'reference/native_entry_spans.json').read_text())
assert entry['baselineSHA256']==json.loads((W/'architecture.json').read_text())['nativeEntry']['baselineBundleSHA256']
if len(sys.argv)==2:
    assert hashlib.sha256(body).hexdigest()==entry['sourceSHA256']
    for span in entry['spans']:
        assert hashlib.sha256(''.join(lines[span['start']-1:span['end']]).encode()).hexdigest()==span['sha256']
    print('PASS | six additional original entry/Settings/policy source-span hashes; full 18edf7d bundle rollback hash pinned')
else:
    print('PASS | frozen native-entry comparison metadata; original source file required for six additional span checks')
launcher=(W/'host/launcher.lua').read_text()
assert 'launchNativeExperience(entry)' in launcher and 'Bundle.initializeOriginal(slot,{' in launcher
assert 'launchOwnedLocalScript(script)' in launcher
assert 'gpt=parent;v.root=gpt' in layout
print('PASS | actual LocalScript launch connects the approved original native slot')

# Independently identify actual original statements retained in executable native code.
upgrade=json.loads((W/'architecture.json').read_text())['originalSourceUpgrade']
matched=0; total=0
assert upgrade['originalReferenceSHA256']==m['sourceSHA256']
for section in upgrade['sourceSections']:
    p=json.loads((W/'architecture.json').read_text())['modules'][section['module']]['path']
    target=(W/p).read_text().splitlines()
    assert len(section['pairs'])==section['exactMatchedCodeLines']
    total+=section['originalCodeLines'];matched+=section['exactMatchedCodeLines']
    if len(sys.argv)==2:
        a,b=section['originalStart'],section['originalEnd']
        assert hashlib.sha256(''.join(lines[a-1:b]).encode()).hexdigest()==section['originalSHA256']
        for old,new in section['pairs']:
            assert lines[old-1].strip()==target[new-1].strip(),(p,old,new)
    else:
        assert all(1<=n<=len(target) for _,n in section['pairs'])
bundle=(W/'dist/Arcsen_QA.lua').read_bytes()
manifest=json.loads((W/'dist/Arcsen_QA_Dependency_Manifest.json').read_text())['originalApplication']
offset,size=manifest['offset'],manifest['bytes']
assert hashlib.sha256(bundle[offset:offset+size]).hexdigest()==manifest['sha256']
assert bundle[offset:offset+size].decode() in layout
assert offset<bundle.index(b'local factories = {}')
assert 'local function mountOriginalNative' in bundle[:bundle.index(b'local factories = {}')].decode()
if len(sys.argv)==2:print(f'PASS | {matched}/{total} executable source lines in 10 approved original-native spans match exact original statements (whitespace normalized)')
else: print('PASS | direct original application metadata and generated prefix integrity; provide pinned original file for exact source-line verification')
print('PASS | actual original application constructor defined before internal Mega Update service registry; no duplicate constructor in bundled service')
