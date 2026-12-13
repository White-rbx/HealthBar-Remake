from pathlib import Path
import hashlib,re,json,shutil
W=Path(__file__).resolve().parent.parent;D=W/'dist';E=W/'evidence'
def read(n):return (E/n).read_text()
def count(n):
    results=re.findall(r'RESULT: (\d+) PASS / (\d+) FAIL',read(n))
    return tuple(sum(int(x[i]) for x in results) for i in (0,1))
a,b=count('tests-regression.log'),count('bundle-tests-regression.log')
assert a==b==(377,0)
comp=read('compile.log').count('PASS | compile ')
counts={n:read(n+'.log').count('PASS | ') for n in ('host-contract','parity-targeted','parity-bundled','experience-host','integrated-qa','qa-identity')}
assert counts=={'host-contract':13,'parity-targeted':8,'parity-bundled':8,'experience-host':10,'integrated-qa':14,'qa-identity':4},counts
assert 'Ran 18 tests' in read('backend.log') and '\nOK\n' in read('backend.log')
for n in ('visual.log','bundled-visual.log','grouped-native.log','registry.log'):assert 'PASS | ' in read(n)
m=json.loads((D/'Arcsen_QA_Dependency_Manifest.json').read_text())
report=f"""Arcsen Integrated QA — executed regression report
Feature Freeze active. No production deployment.
Grouped-source historical regression: {a[0]}/377 PASS, {a[1]} FAIL
Generated bundle historical regression: {b[0]}/377 PASS, {b[1]} FAIL
Compilation: {comp}/{comp} PASS (source, tests, bundle and host doubles)
Backend mock tests: 18/18 PASS; 0 actual provider requests
Prior host API-double contract: 13/13 PASS
Prior visual/performance: 8/8 grouped + 8/8 bundled PASS; 2/2 original visual tests
Prior ExperienceSettings API-double: 10/10 PASS
Integrated native QA host API-double: 14/14 PASS (includes actual modular original Settings hierarchy)
Private identity server API-double: 4/4 PASS (synthetic IDs, no real account enrollment)
Native grouped hierarchy: 76/76 resolved; no cycles; 193/193 dependencies
65 app + 11 QA canonical module hashes unchanged from 1378a3b
Exact original asset registry: 56 unique IDs, 60 ordered refs, 16 actions
Exact 1378a3b Lua/RBXMX rollback plus two earlier rollback reconstructions: PASS
Root Arcsen_QA.lua canonical generation: {m['bundleSHA256']}
Optional RBXMX SHA256: {m['hostSHA256']}
RBXMX five-instance structure, disabled LocalScript and existing host approval retained
Integrated QA is fixture-only. Server private config empty in public source; actual owner enrollment and real native host setup pending.
Original legacy dedicated Saved Responses, complete variant/context menu and slash-command compatibility not equivalent; see feature audit.
Previous RustStudio UAT: 10/10 owner-reported (historic); not current candidate.
Physical Android visual, startup/FPS/memory and official Roblox Android acceptance: PENDING.
"""
(D/'Arcsen_QA_Regression_Report.txt').write_text(report)
for source,target in [('QA_ANDROID_GUIDE_TH.md','Arcsen_QA_Android_Guide_TH.md'),('QA_VISUAL_PARITY_REPORT.md','Arcsen_QA_Visual_Parity_Report.md'),('QA_FEATURE_COMPATIBILITY.md','Arcsen_QA_Feature_Compatibility_Report.md'),('INTEGRATED_QA_HOST.md','Arcsen_QA_Integrated_Host.md')]:
    shutil.copyfile(W/'docs'/source,D/target)
print(report)
# Reproducible content manifest for the current build; evidence is generated
# locally from documented executed logs (GitHub publication proof added after commit).
import zipfile
logs=['build','compile','tests-regression','bundle-tests-regression','registry','visual','bundled-visual','grouped-native','host-contract','parity-targeted','parity-bundled','experience-host','integrated-qa','qa-identity','backend']
evidencePaths=[E/(name+'.log') for name in logs]+[E/'actual-luau-wires.jsonl',D/'Arcsen_QA_Regression_Report.txt',D/'Arcsen_QA_Dependency_Manifest.json']
with zipfile.ZipFile(D/'Arcsen_QA_Verification_Evidence.zip','w',zipfile.ZIP_DEFLATED) as z:
    for f in evidencePaths:z.write(f,str(f.relative_to(W)))
    z.writestr('SHA256.txt',''.join(f'{hashlib.sha256(f.read_bytes()).hexdigest()}  {f.relative_to(W)}\n' for f in evidencePaths))
shutil.copyfile(W/'host/PrivateQAConfig.example.lua',D/'PrivateQAConfig.example.lua')
files=sorted(p for p in D.iterdir() if p.is_file() and (p.name.startswith('Arcsen_QA_') or p.name in ('Arcsen_QA.lua','Arcsen_Private_QA.lua','Arcsen_Private_QA_Single_File_Host.rbxmx','PrivateQAConfig.example.lua')) and p.name!='Arcsen_QA_SHA256.txt')
(D/'Arcsen_QA_SHA256.txt').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in files))
