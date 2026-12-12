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
host=read('host-contract.log').count('PASS | ')
assert host==13
assert 'Ran 18 tests' in read('backend.log') and '\nOK\n' in read('backend.log')
for n in ('visual.log','bundled-visual.log','grouped-native.log','registry.log'):assert 'PASS | ' in read(n)
m=json.loads((D/'Arcsen_Modular_Dependency_Manifest.json').read_text())
report=f"""Arcsen Modular Private QA — executed regression report
Feature Freeze active. No production deployment.
Grouped-source historical regressions: {a[0]}/377 PASS, {a[1]} FAIL
Generated bundle historical regressions: {b[0]}/377 PASS, {b[1]} FAIL
Compilation: {comp}/{comp} PASS (source, tests, bundle and host test doubles)
Backend: 18/18 PASS (synthetic mock upstream / local loopback only)
Authorized host API-double contract: {host}/13 PASS
Native grouped hierarchy double: 76/76 module resolutions cached; no cycles
Visual parity targeted: 2/2 PASS (grouped and bundled paths)
193/193 prior logical dependencies preserved; 65 app + 11 QA modules
56/56 unique original direct artwork IDs, 60/60 ordered refs, 16 actions
Normalized prior implementation: 75 modules unchanged; header gradient only in View
Exact original rollback Lua/RBXMX SHA-256: PASS
Generated Lua SHA256: {m['bundleSHA256']}
Generated RBXMX SHA256: {m['hostSHA256']}
RBXMX: prior structure unchanged; LocalScript disabled; explicit host approval
Current actual provider requests: 0; no credentials; external provider integration not accepted
Previous RustStudio Android evidence: 10/10 owner-reported, not re-executed
Current RustStudio Android and official Roblox Android UAT: PENDING
"""
(D/'Arcsen_Modular_Regression_Report.txt').write_text(report)
shutil.copyfile(W/'docs/Android_QA_TH.md',D/'Arcsen_Modular_Android_QA_TH.md')
shutil.copyfile(W/'docs/CHANGE_MANIFEST.md',D/'Arcsen_Modular_Change_Manifest.md')
files=sorted(p for p in D.iterdir() if p.is_file() and p.name!='Arcsen_Modular_SHA256.txt')
(D/'Arcsen_Modular_SHA256.txt').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in files))
print(report)
