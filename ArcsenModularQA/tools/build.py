"""Deterministic build from canonical grouped modules; no remote code/loading."""
from pathlib import Path
import hashlib,json,re,zipfile,sys,xml.etree.ElementTree as ET
from xml.sax.saxutils import escape
W=Path(__file__).resolve().parent.parent
D=W/'dist';D.mkdir(exist_ok=True)
M=json.loads((W/'architecture.json').read_text())
P=M['modules'];byname={k.split(':')[1]:k for k in P}
sha=lambda data:hashlib.sha256(data).hexdigest()
read=lambda p:(W/p).read_bytes()
pat=re.compile(rb'if script then require\(script\.Parent\.(?:(?:Parent\.(\w+)\.)?)(\w+)\) else require\("(?:(\./)|(\.\./(\w+)/))(\w+)"\)')
order=M['dependencyOrder'];assert len(order)==len(set(order))==len(P)==76
assert sum(k.startswith('src:') for k in P)==65
assert set(P)==set(order)
assert {str(p.relative_to(W)) for p in (W/'src').rglob('*.lua')}=={v['path'] for v in P.values()}
indices={k:i for i,k in enumerate(order)}
raw={};normalized={};priornorm={};preOriginalNorm={};preNativeNorm={};preUpgradeNorm={};edges=0
S=M["originalSourceUpgrade"]
sourceEdits=json.loads(read("host/original_source_upgrade_rollback_edits.json"))
assert set(sourceEdits)==set(S["changedModules"])
N=M["nativeEntry"]
nativeEdits=json.loads(read("host/native_entry_rollback_edits.json"))
assert set(nativeEdits["modules"])==set(N["changedModules"])
O=M['originalFirst']
originalEdits=json.loads(read('host/original_first_rollback_edits.json'))
assert set(originalEdits['modules'])==set(O['changedModules'])
def restore_edits(body,edits):
    for e in reversed(edits):body=body[:e['offset']]+e['old'].encode()+body[e['end']:]
    return body
def flat_imports(body):
    return pat.sub(lambda m:b'if script then require(script.Parent.'+m.group(2)+b') else require("./'+m.group(2)+b'")',body)
rollbackEdits=json.loads(read("host/parity_rollback_edits.json"))
assert set(rollbackEdits)==set(M["parity"]["changedModules"])
for k,v in P.items():
    body=read(v['path']);assert sha(body)==v['sha256'],k
    group=Path(v['path']).parent.name; deps=[]
    def norm(m):
        ng,name,same,cross,lg,lname=m.groups()
        assert name==lname
        key=byname[name.decode()];target=Path(P[key]['path']).parent.name
        assert key.split(':')[0]==k.split(':')[0]
        assert (target==group and same and not ng and not lg) or (target!=group and cross and ng==lg==target.encode()),(k,key)
        deps.append(key)
        assert indices[key]<indices[k],(k,key,'cycle/order')
        return b'if script then require(script.Parent.'+name+b') else require("./'+name+b'")'
    flat=pat.sub(norm,body)
    assert len(re.findall(rb'\brequire\s*\(',body))==2*len(deps)==2*v['requireBranches'],k
    assert sorted(deps)==sorted(v['dependencies']),k
    edges+=len(deps);raw[k]=body;normalized[k]=flat
    prev=body
    if k in sourceEdits:
        prev=restore_edits(prev,sourceEdits[k])
        assert sha(prev)==v["originalSourceUpgradePreviousSHA256"],k
    preUpgradeNorm[k]=flat_imports(prev)
    if k in nativeEdits['modules']:
        prev=restore_edits(prev,nativeEdits['modules'][k])
        assert sha(prev)==v['nativeEntryPreviousSHA256'],k
    preNativeNorm[k]=flat_imports(prev)
    if k in originalEdits['modules']:
        prev=restore_edits(prev,originalEdits['modules'][k])
        assert sha(prev)==v['originalFirstPreviousSHA256'],k
    preOriginalNorm[k]=flat_imports(prev)
    if k in rollbackEdits:
        for e in reversed(rollbackEdits[k]):prev=prev[:e['offset']]+e['old'].encode()+prev[e['end']:]
        assert sha(prev)==v['parityPreviousSHA256'],k
    priornorm[k]=pat.sub(lambda m:b'if script then require(script.Parent.'+m.group(2)+b') else require("./'+m.group(2)+b'")',prev)
    flat=priornorm[k]
    old=flat.replace(b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45',b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255))') if k=='src:View' else flat
    assert sha(old)==v['previousSHA256'],(k,'unexpected implementation change')
assert edges==M['edgeCount']==193
def preNativeHost(path):
    body=read(path)
    if path in nativeEdits['hosts']:
        v=nativeEdits['hosts'][path]
        assert sha(body)==v['newSHA256']==N['hosts'][path]['newSHA256']
        body=restore_edits(body,v['edits'])
        assert sha(body)==v['oldSHA256']==N['hosts'][path]['oldSHA256']
    return body
def oldhost(path):
    body=preNativeHost(path)
    if path in originalEdits['hosts']:
        v=originalEdits['hosts'][path]
        assert sha(body)==v['newSHA256']==O['hosts'][path]['newSHA256']
        body=restore_edits(body,v['edits'])
        assert sha(body)==v['oldSHA256']==O['hosts'][path]['oldSHA256']
    return body
parts=('resolver.lua','mount_prefix.lua','client_bridge.lua','launcher.lua')
glue=b''.join(oldhost('host/'+p) for p in parts)
currentGlue=b''.join(read('host/'+p) for p in parts)
assert glue.count(b'table.freeze(Bundle)')==currentGlue.count(b'table.freeze(Bundle)')==1
experience=oldhost('host/experience_settings.lua')
integrated=read('host/integrated_qa.lua')
I=M['integratedQA']
assert sha(experience)==I['experienceGlueSHA256'] and sha(integrated)==I['integratedGlueSHA256']
prevExperience=restore_edits(experience,json.loads(read('host/integrated_rollback_edits.json')))
assert sha(prevExperience)==I['previousExperienceGlueSHA256']
previousGlue=glue.replace(b'table.freeze(Bundle)',prevExperience+b'\n'+b'table.freeze(Bundle)')
baselineGlue=glue.replace(b'table.freeze(Bundle)',experience+b'\n'+integrated+b'\n'+b'table.freeze(Bundle)')
initializer=preNativeHost('host/original_first.lua');assert sha(initializer)==O['initializerSHA256']
checkpointGlue=b''.join(preNativeHost('host/'+p) for p in parts).replace(b'table.freeze(Bundle)',preNativeHost('host/experience_settings.lua')+b'\n'+integrated+b'\n'+initializer+b'\n'+b'table.freeze(Bundle)')
initializer=read('host/original_first.lua')
newglue=currentGlue.replace(b'table.freeze(Bundle)',read('host/experience_settings.lua')+b'\n'+integrated+b'\n'+initializer+b'\n'+b'table.freeze(Bundle)')
header=b'-- Arcsen modular Private QA (generated from src/). Local Fixture default.\n-- Authorized native host only; static local module resolution.\n-- See docs/Android_QA_TH.md. Do not edit this generated artifact.\nlocal factories = {}\n\n'
# The distribution starts with the actual supported original application
# constructor rather than the service table. The canonical Layout body is
# identical in native and bundled execution; only its lexical location differs.
layoutBody=normalized["src:Layout"]
start=layoutBody.index(b'-- DIRECT ORIGINAL SOURCE:')
stop=layoutBody.index(b'function Layout.mountOriginal(v,parent,branding)',start)
originalApplication=layoutBody[start:stop]
layoutService=layoutBody[:start]+layoutBody[stop:]
applicationHeader=b'-- Arcsen Private QA: supported original native source + verified Mega Update services.\n-- Authorized native host only; Local Fixture default. Single LocalScript distribution.\n-- See ArcsenModularQA/docs/ORIGINAL_SOURCE_UPGRADE.md.\n\n'+originalApplication+b'\nlocal factories = {}\n\n'
def bundle(rollback=False,parityRollback=False,integrationRollback=False,originalRollback=False,nativeRollback=False,upgradeRollback=False):
    current=not (rollback or parityRollback or integrationRollback or originalRollback or nativeRollback or upgradeRollback)
    out=bytearray(read('host/rollback_header.lua') if rollback else applicationHeader if current else header);locations={}
    for k,v in P.items():
        body=priornorm[k] if rollback or parityRollback else preOriginalNorm[k] if integrationRollback or originalRollback else preNativeNorm[k] if nativeRollback else preUpgradeNorm[k] if upgradeRollback else layoutService if k=="src:Layout" else normalized[k]
        if rollback and k=='src:View':body=body.replace(b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45',b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255))')
        tag=v['previousTag'] if rollback else 'MODULAR'
        out.extend(f'-- BEGIN {tag} {k} SHA256 {sha(body)}\nfactories["{k}"] = function(require, script)\n'.encode())
        locations[k]={'offset':len(out),'bytes':len(body),'bundledSHA256':sha(body)}
        out.extend(body);out.extend(f'end\n-- END ORIGINAL {k}\n\n'.encode())
    out.extend(glue if rollback or parityRollback else previousGlue if integrationRollback else baselineGlue if originalRollback else checkpointGlue if nativeRollback else newglue)
    return bytes(out),locations
new,loc=bundle();prior,_=bundle(True);previous,_=bundle(parityRollback=True);immediate,_=bundle(integrationRollback=True);checkpoint,_=bundle(originalRollback=True);nativeCheckpoint,_=bundle(nativeRollback=True);upgradeCheckpoint,_=bundle(upgradeRollback=True)
assert sha(prior)==M['baselineBundleSHA256'],'historical rollback Lua mismatch'
assert sha(previous)==M['parity']['baselineBundleSHA256'],'e947af6 rollback Lua mismatch'
assert sha(immediate)==I['baselineBundleSHA256'],'1378a3b rollback Lua mismatch'
assert sha(checkpoint)==O['baselineBundleSHA256'],'613a317 rollback Lua mismatch'
assert sha(nativeCheckpoint)==N['baselineBundleSHA256'],'18edf7d rollback Lua mismatch'
assert sha(upgradeCheckpoint)==S['baselineBundleSHA256'],'0877f63 rollback Lua mismatch'
assert new.count(originalApplication)==1 and new.index(originalApplication)<new.index(b'local factories = {}')
assert layoutService[:start]+originalApplication+layoutService[start:]==layoutBody
for k,v in loc.items():assert sha(new[v['offset']:v['offset']+v['bytes']])==v['bundledSHA256']
template=read('host/qa_host_template.rbxmx')
def host(source):
    assert template.count(b'__ARCSEN_SOURCE__')==1
    xml=template.replace(b'__ARCSEN_SOURCE__',escape(source.decode()).encode())
    tree=ET.fromstring(xml)
    assert tree.find('.//ProtectedString[@name="Source"]').text.encode()==source
    assert [(i.get('class'),i.find('Properties/string[@name="Name"]').text) for i in tree.iter('Item')]==[('ScreenGui','ArcsenPrivateQA'),('Frame','Host'),('TextButton','OpenQA'),('TextLabel','QAStatus'),('LocalScript','Arcsen_Private_QA')]
    assert tree.find('.//Item[@class="LocalScript"]/Properties/bool[@name="Disabled"]').text=='true'
    return xml
model=host(new);oldmodel=host(prior);previousModel=host(previous);immediateModel=host(immediate);checkpointModel=host(checkpoint);nativeCheckpointModel=host(nativeCheckpoint);upgradeCheckpointModel=host(upgradeCheckpoint)
assert sha(oldmodel)==M['baselineHostSHA256'],'historical rollback host mismatch'
assert sha(previousModel)==M['parity']['baselineHostSHA256'],'e947af6 rollback host mismatch'
assert sha(immediateModel)==I['baselineHostSHA256'],'1378a3b rollback host mismatch'
assert sha(checkpointModel)==O['baselineHostSHA256'],'613a317 rollback host mismatch'
assert sha(nativeCheckpointModel)==N['baselineHostSHA256'],'18edf7d rollback host mismatch'
assert sha(upgradeCheckpointModel)==S['baselineHostSHA256'],'0877f63 rollback host mismatch'
files={'Arcsen_QA.lua':new,'Arcsen_Private_QA.lua':new,'Arcsen_Private_QA_Single_File_Host.rbxmx':model}
for name,data in files.items():(D/name).write_bytes(data)
distribution=W.parent/'Arcsen_QA.lua'
if '--write-distribution' in sys.argv:raise SystemExit('Archived bundle: use tools/build_direct_original.py --write-distribution for the current LocalScript.')
if '--check-distribution' in sys.argv:
    assert (D/'Arcsen_QA.lua').read_bytes()==new,'archived bundle differs from canonical generation'
    print('PASS | archived dist/Arcsen_QA.lua is byte-identical to archived canonical generation')
report={**M,'bundleSHA256':sha(new),'hostSHA256':sha(model),'originalApplication':{'sha256':sha(originalApplication),'offset':new.index(originalApplication),'bytes':len(originalApplication)},'modules':{k:{**v,**loc[k]} for k,v in P.items()}}
(D/'Arcsen_QA_Dependency_Manifest.json').write_text(json.dumps(report,indent=2)+'\n')
oldfiles={'Arcsen_Private_QA.lua':upgradeCheckpoint,'Arcsen_Private_QA_Single_File_Host.rbxmx':upgradeCheckpointModel}
def zip_entry(z,name,data):
    info=zipfile.ZipInfo(name,(1980,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=0o644<<16;z.writestr(info,data)
with zipfile.ZipFile(D/'Arcsen_QA_Rollback.zip','w') as z:
    for name,data in oldfiles.items():zip_entry(z,name,data)
    zip_entry(z,'SHA256.txt',''.join(f'{sha(data)}  {name}\n' for name,data in oldfiles.items()).encode())
    zip_entry(z,'README.txt',b'Exact 0877f63 original-native-entry QA client and disabled native host, verified against the frozen prior hashes. Stop the current play test before importing the previous host. Keep Fixture mode.\n')
print('PASS | 65 application + 11 QA modules; 193 dual-branch dependencies unchanged; topological order valid')
print('PASS | original-first constructor, workflow and initialization module hashes verified; exact prior checkpoints reconstructed')
print('PASS | 76 service slices + directly embedded original application constructor hash verified, exact prior rollbacks, identical host XML structure')
print('PASS | generated Lua/RBXMX',len(new),len(model),sha(new),sha(model))
