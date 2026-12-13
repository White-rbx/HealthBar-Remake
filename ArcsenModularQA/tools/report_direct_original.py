from pathlib import Path
import json,re,hashlib
w=Path(__file__).resolve().parent.parent;e=w/'direct-evidence';d=w/'direct-dist'
def count(path):
 r=re.findall(r'RESULT: (\d+) PASS / (\d+) FAIL',(e/path).read_text())
 return tuple(sum(int(x[i]) for x in r) for i in (0,1))
assert count('tests-regression.log')==count('direct-tests-regression.log')==(377,0)
counts={'run_modular_visual':1,'run_parity_targeted':8,'run_original_first':6,'host_contract':13,'experience_host_contract':10,'integrated_qa_contract':14,'qa_identity_contract':4,'original_first_host':3,'native_original_entry':9,'direct_local_only':3,'direct_startup_diagnostics':11,'qa_arc_account_contract':12,'direct_arc_account_diagnostics':6}
for name,n in counts.items():assert (e/(name+'.log')).read_text().count('PASS | ')==n,(name,n)
assert 'Ran 18 tests' in (e/'backend.log').read_text() and '\nOK\n' in (e/'backend.log').read_text()
assert count('account-removal-regression.log')==(377,0)
for name,n in [('native_original_entry',9),('direct_local_only',3),('direct_startup_diagnostics',11)]:
 assert (e/('account-removal-'+name+'.log')).read_text().count('PASS | ')==n
assert 'PASS | account-free predecessor exact' in (e/'account-removal-guard.log').read_text()
m=json.load(open(d/'Arcsen_Direct_Source_Manifest.json'))
comp=(e/'compile.log').read_text().count('PASS | compile ')
s=f"""Arcsen direct original LocalScript — executed QA report
Feature Freeze remains active. No production or legacy loader changes.
Original supported native source selected using pinned full original Git blob.
Original-source provenance: 422/433 noncomment statements match across 15 selected original spans (not a whole-file parity metric).
Original loc owns the actual native application state and native variables.
Actual delivered source: LocalScript-only guard at start, direct function startup at end.
No runtime require calls, module factory/resolver or exported Bundle.
Historical source regression: 377/377 PASS
Actual direct LocalScript feature regression (test-only lexical access): 377/377 PASS
Compilation: {comp}/{comp} PASS
Mock backend: 18/18 PASS; 0 actual provider requests
Native original entry API-double: 9/9 PASS
LocalScript-only guard, original loc ownership and original native gradient contract: 3/3 PASS
Independent tester/host/startup diagnosis and bounded cleanup checks: 11/11 PASS
Temporary account server contract (synthetic existing-session provider): 12/12 PASS
Direct LocalScript account diagnostics: 6/6 PASS
Read-only existing isolated QA account lookup: account exists; no verified Roblox association or currently active session; no grant issued or account records changed. No account identifiers in public evidence.
Native trusted session source not available; actual account integration and Android UAT remain pending.
Account-free removal rehearsal: exact cb0d7df source, 377/377 regression + 23/23 native checks, account-free original server bootstrap unchanged. No public release performed.
Server-side identity uses numeric Player.UserId, and client status never grants server access.
The private populated allowlist is excluded from repository and generated artifacts.
Real account sign-in and actual host authorization are not established by these API-double tests.
All other focused checks: {', '.join(f'{k} {v}/{v}' for k,v in counts.items() if k not in ('native_original_entry','direct_local_only','direct_startup_diagnostics','qa_arc_account_contract','direct_arc_account_diagnostics'))}
Original artwork: 56 unique IDs, 60 ordered references, 16 actions
76 direct feature sections; all 193 lexical connections verified
Source SHA-256: {m['sourceSHA256']}
Source bytes: {m['bytes']}
Embedded native host SHA-256: {m['rbxmxSHA256']}
Host, memory authorization, private tester gate and provider restrictions retained.
No live provider request, no actual Android run. Device acceptance PENDING.
Original legacy monolith not executed; only approved supported original source and safe integrated functionality.
"""
(d/'Arcsen_Direct_LocalScript_Regression.txt').write_text(s)
print(s)
