"""Release rehearsal: no temporary account dependency in stripped QA candidate.
This does not publish production or revoke any live grant.
"""
from pathlib import Path
import hashlib,json
w=Path(__file__).resolve().parent.parent
candidate=(w/'direct-release-check/Arcsen_QA.lua').read_bytes()
qa=(w/'direct-dist/Arcsen_QA.lua').read_bytes()
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(candidate)=='e1f4c9eca45ab421a1ae5a4d81a4ff8258e90ff5417c511bc697b4e2bdd964df'
assert sha((w/'host/PrivateQABootstrap.example.lua').read_bytes())=='171d925449789da19d7f7878f5af0251239ed1eba3d0aa75684892c33596f735'
for marker in (b'TEMPORARY_ACCOUNT_QA_DIAGNOSTICS',b'ArcsenQAAccountStatus',b'ArcScriptCenterTemporaryQA',b'PrivateQAArcAccountGate',b'ArcScriptCenterVerifiedSessionSource'):
    assert marker not in candidate
assert b'TEMPORARY_ACCOUNT_QA_DIAGNOSTICS' in qa and qa!=candidate
a=json.loads((w/'direct-dist/Arcsen_Direct_Source_Manifest.json').read_text())
b=json.loads((w/'direct-release-check/Arcsen_Direct_Source_Manifest.json').read_text())
assert a['temporaryAccountQADiagnostics'] and not b['temporaryAccountQADiagnostics']
assert a['sections']==b['sections'] and a['originalNativeSHA256']==b['originalNativeSHA256']
print('PASS | account-free predecessor exact; original server bootstrap unchanged; no temporary account integration required')
print('PASS | QA account diagnostics and server-only gate isolated; 76/76 integrated feature sections unchanged')
