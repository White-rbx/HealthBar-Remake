"""Deterministic build from canonical grouped modules; no remote code/loading."""
from pathlib import Path
import hashlib,json,re,zipfile,xml.etree.ElementTree as ET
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
raw={};normalized={};priornorm={};edges=0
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
    if k in rollbackEdits:
        for e in reversed(rollbackEdits[k]):prev=prev[:e['offset']]+e['old'].encode()+prev[e['end']:]
        assert sha(prev)==v['parityPreviousSHA256'],k
    priornorm[k]=pat.sub(lambda m:b'if script then require(script.Parent.'+m.group(2)+b') else require("./'+m.group(2)+b'")',prev)
    flat=priornorm[k]
    old=flat.replace(b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45',b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255))') if k=='src:View' else flat
    assert sha(old)==v['previousSHA256'],(k,'unexpected implementation change')
assert edges==M['edgeCount']==193
glue=b''.join(read('host/'+p) for p in ('resolver.lua','mount_prefix.lua','client_bridge.lua','launcher.lua'))
assert glue.count(b'table.freeze(Bundle)')==1
newglue=glue.replace(b'table.freeze(Bundle)',read('host/experience_settings.lua')+b'\n' + b'table.freeze(Bundle)')
header=b'-- Arcsen modular Private QA (generated from src/). Local Fixture default.\n-- Authorized native host only; static local module resolution.\n-- See docs/Android_QA_TH.md. Do not edit this generated artifact.\nlocal factories = {}\n\n'
def bundle(rollback=False,parityRollback=False):
    out=bytearray(read('host/rollback_header.lua') if rollback else header);locations={}
    for k,v in P.items():
        body=priornorm[k] if rollback or parityRollback else normalized[k]
        if rollback and k=='src:View':body=body.replace(b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255)).Rotation=45',b'self:gradient(self.bar,C.fromRGB(85,170,255),C.fromRGB(0,85,255))')
        tag=v['previousTag'] if rollback else 'MODULAR'
        out.extend(f'-- BEGIN {tag} {k} SHA256 {sha(body)}\nfactories["{k}"] = function(require, script)\n'.encode())
        locations[k]={'offset':len(out),'bytes':len(body),'bundledSHA256':sha(body)}
        out.extend(body);out.extend(f'end\n-- END ORIGINAL {k}\n\n'.encode())
    out.extend(glue if rollback or parityRollback else newglue)
    return bytes(out),locations
new,loc=bundle();prior,_=bundle(True);previous,_=bundle(parityRollback=True)
assert sha(prior)==M['baselineBundleSHA256'],'historical rollback Lua mismatch'
assert sha(previous)==M['parity']['baselineBundleSHA256'],'e947af6 rollback Lua mismatch'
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
model=host(new);oldmodel=host(prior);previousModel=host(previous)
assert sha(oldmodel)==M['baselineHostSHA256'],'historical rollback host mismatch'
assert sha(previousModel)==M['parity']['baselineHostSHA256'],'e947af6 rollback host mismatch'
files={'Arcsen_Private_QA.lua':new,'Arcsen_Private_QA_Single_File_Host.rbxmx':model}
for name,data in files.items():(D/name).write_bytes(data)
report={**M,'bundleSHA256':sha(new),'hostSHA256':sha(model),'modules':{k:{**v,**loc[k]} for k,v in P.items()}}
(D/'Arcsen_Modular_Dependency_Manifest.json').write_text(json.dumps(report,indent=2)+'\n')
oldfiles={'Arcsen_Private_QA.lua':previous,'Arcsen_Private_QA_Single_File_Host.rbxmx':previousModel}
def zip_entry(z,name,data):
    info=zipfile.ZipInfo(name,(1980,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=0o644<<16;z.writestr(info,data)
with zipfile.ZipFile(D/'Arcsen_Modular_Rollback.zip','w') as z:
    for name,data in oldfiles.items():zip_entry(z,name,data)
    zip_entry(z,'SHA256.txt',''.join(f'{sha(data)}  {name}\n' for name,data in oldfiles.items()).encode())
    zip_entry(z,'README.txt',b'Exact e947af6 modular QA client and disabled native host, verified against the frozen prior hashes. Stop the current play test before importing the previous host. Keep Fixture mode.\n')
print('PASS | 65 application + 11 QA modules; 193 dual-branch dependencies unchanged; topological order valid')
print('PASS | prior module hashes reconstructed; 72 modules unchanged; targeted four visual modules')
print('PASS | 76 bundle slices individually hash verified, exact prior rollback, identical host XML structure')
print('PASS | generated Lua/RBXMX',len(new),len(model),sha(new),sha(model))
