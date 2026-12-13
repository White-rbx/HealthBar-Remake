# Post-M9 modular transition — change manifest
- Repository branch base: loadstring commit 191d5cf25445318a9adf8cbbbc88de31f8820eaf. Original Arcsen.lua blob 6d524df9d85a601eb5e77170fa274f50ada1b56f.
- New project subtree only: ArcsenModularQA/.
- 76 canonical source files relocated. Exact old and new paths/hashes, historical factory order and dependency list in architecture.json. Existing 193 logical edges and dependency order unchanged. Import syntax alone changes to resolve groups.
- UI/View.lua: only normalized functional source change; header gradient Rotation=45 per original reference lines 785–791. Retained responsive keyboard, memory review and safe layout, not wholesale legacy UI import.
- host/: split exact previous bundle wrapper into build fragments; same authorized host interface, local fixture provider, disabled defaults, same five instances. Server/back-end integration remains inactive.
- tests/: regression bodies preserved; rewired imports, generated native hierarchy double, separate visual assertions. Prior-version blank-memory diagnostic (which depends on old workspace) remains in previous checkpoint, not current runnable suite.
- tools/: deterministic assembly, static validation, exact prior-byte rollback, local regression and report generation. No deployment.
- reference/: two exact owner-provided asset registry excerpts; no full private requirement docs uploaded.
- dist/: generated distribution; rebuild with tools/build.py, run tools/verify.sh for report and hashes. Historical checkpoints not edited.
- Pending: new device verification in RustStudio and official Roblox Android runtime; live actual provider requests remain zero. Prior owner Android preliminary 10/10 is historical.


## Final parity continuation (base e947af6)
- Four existing modules changed: src/UI/View.lua (style, root relative scale, bounded landscape My Input, stale deferred resize guard); src/UI/SettingsView.lua (original category outlines and icons); src/History/HistoryView.lua (row accents and responsive selection scale); src/Chat/MessageView.lua (role-accented plain/native inline bubbles with stable style updates).
- New host/experience_settings.lua composed at the existing pre-freeze bundle boundary. Original launcher and live bridge source remain unchanged. Fixture-only, explicit Parent, TopBar, theme, UIScale, session end and capability API.
- architecture.json and host/parity_rollback_edits.json record exact prior hashes and reverse edits. tools/build.py reconstructs both earlier packages and delivers the exact e947af6 rollback.
- tests/run_parity_targeted.lua and tests/experience_host_contract.lua, tools/host_test_setup.py and tools/verify.sh: targeted tests including 150-message history, keyboard, theme, scale, repeated lifecycle and ownership.
- tools/report.py and docs: updated reports, Thai checklist and host contract. No existing regression assertion changed, no modules added, 193 dependency edges unchanged.

### Complete changed-file inventory relative to e947af6
- README.md
- architecture.json
- docs/Android_QA_TH.md
- docs/CHANGE_MANIFEST.md
- docs/EXPERIENCE_SETTINGS_HOST.md (new)
- docs/REGRESSION_REPORT.txt
- docs/VISUAL_PARITY_REPORT.md (new)
- host/experience_settings.lua (new)
- host/parity_rollback_edits.json (new)
- src/Chat/MessageView.lua
- src/History/HistoryView.lua
- src/UI/SettingsView.lua
- src/UI/View.lua
- tests/experience_host_contract.lua (new)
- tests/run_parity_targeted.lua (new)
- tools/build.py
- tools/host_test_setup.py
- tools/report.py
- tools/verify.sh

## Integrated QA and root distribution (base 1378a3b)
- All 76 canonical source modules byte-identical; 193 logical dependencies unchanged. Source folder `src/` remains canonical, not moved.
- New root `Arcsen_QA.lua`: deterministic generated one-file distribution from canonical modules and host glue.
- host/experience_settings.lua: additive restrictive open gate and optional original-default-disabled fixture characters; historical mode unchanged.
- host/integrated_qa.lua: native owner-injected QA category, fixture-only isolated controller, return/close/reset/revocation/capability diagnostics.
- host/PrivateQAIdentity.lua, host/PrivateQAConfig.example.lua, host/PrivateQABootstrap.example.lua: server-only validated private allowlist, deny-all public config, no tester ID committed.
- host/integrated_rollback_edits.json and architecture.json: verify exact 1378a3b rollback plus both older reconstruction checks.
- tests/integrated_qa_contract.lua, tests/qa_identity_contract.lua and tools: synthetic/native doubles and reproducible distribution, reports, and evidence.
- docs: explicit integration prerequisite, feature audit including legacy gaps, visual report, Thai Android guide. No production deployment, actual live calls or physical device evidence.

The original reference branch is unchanged. Roll back private installed source to 1378a3b from the exact rollback package; do not reset shared history or delete original data.

### Changed-file inventory (this continuation)
- `Arcsen_QA.lua` (new repository-root distribution)
- `ArcsenModularQA/.gitignore` (modified)
- `ArcsenModularQA/README.md` (modified)
- `ArcsenModularQA/architecture.json` (modified)
- `ArcsenModularQA/docs/CHANGE_MANIFEST.md` (modified)
- `ArcsenModularQA/docs/INTEGRATED_QA_HOST.md` (new)
- `ArcsenModularQA/docs/QA_ANDROID_GUIDE_TH.md` (new)
- `ArcsenModularQA/docs/QA_FEATURE_COMPATIBILITY.md` (new)
- `ArcsenModularQA/docs/QA_VISUAL_PARITY_REPORT.md` (new)
- `ArcsenModularQA/docs/REGRESSION_REPORT.txt` (modified)
- `ArcsenModularQA/host/PrivateQABootstrap.example.lua` (new)
- `ArcsenModularQA/host/PrivateQAConfig.example.lua` (new)
- `ArcsenModularQA/host/PrivateQAIdentity.lua` (new)
- `ArcsenModularQA/host/experience_settings.lua` (modified)
- `ArcsenModularQA/host/integrated_qa.lua` (new)
- `ArcsenModularQA/host/integrated_rollback_edits.json` (new)
- `ArcsenModularQA/tests/integrated_qa_contract.lua` (new)
- `ArcsenModularQA/tests/qa_identity_contract.lua` (new)
- `ArcsenModularQA/tools/build.py` (modified)
- `ArcsenModularQA/tools/host_test_setup.py` (modified)
- `ArcsenModularQA/tools/report.py` (modified)
- `ArcsenModularQA/tools/verify.sh` (modified)

## Original-first integration (base 613a317)
New primary source constructor and connected initializer, original category/history structure, Saved Responses. Nine changed canonical modules; 67 unchanged; 193 edges unchanged. See ORIGINAL_FIRST_COMPARISON.md.
- Root Arcsen_QA.lua: regenerated from changed implementation.
- README.md (modified)
- architecture.json (modified)
- docs/ORIGINAL_FIRST_COMPARISON.md (new)
- docs/ORIGINAL_FIRST_HOST.md (new)
- docs/QA_ANDROID_GUIDE_TH.md (modified)
- docs/QA_FEATURE_COMPATIBILITY.md (modified)
- docs/QA_VISUAL_PARITY_REPORT.md (modified)
- docs/REGRESSION_REPORT.txt (modified)
- host/experience_settings.lua (modified)
- host/launcher.lua (modified)
- host/original_first.lua (new)
- host/original_first_rollback_edits.json (new)
- reference/original_first_spans.json (new)
- src/Chat/MessageView.lua (modified)
- src/Core/Persistence.lua (modified)
- src/Core/State.lua (modified)
- src/History/HistoryView.lua (modified)
- src/QA/NativeAcceptance.lua (modified)
- src/QA/PrivateQAController.lua (modified)
- src/UI/Layout.lua (modified)
- src/UI/SettingsView.lua (modified)
- src/UI/View.lua (modified)
- tests/original_first_host.lua (new)
- tests/run_original_first.lua (new)
- tools/build.py (modified)
- tools/report.py (modified)
- tools/verify.sh (modified)
- tools/verify_original.py (new)
- docs/CHANGE_MANIFEST.md (modified)

## Native original-entry continuation from 18edf7d
- Adopt approved empty native Menu.ChatGPT in place; preserve host-owned root and restore it on destruction.
- Connect the original TopBar and Counter, optional separately gated Settings QA, and automatic LocalScript initialization.
- Six canonical modules changed; 70 byte-identical; 193 edges unchanged.
- New native API-double startup tests run actual generated LocalScript body. Full original comparison pinned, exact 18edf7d rollback retained; Android retest pending.
- Distribution: single reviewed Arcsen_QA.lua, no production/loadstring edits.

## Direct original native source upgrade from 0877f63
- Four modules use actual approved original construction statements (Layout, View, SettingsView, HistoryView); 72 unchanged, 193 edges unchanged.
- Single distribution starts with the direct original native constructor, not duplicated in Layout service.
- 330/339 exact noncomment source-line matches across ten approved spans, verified against full original Git blob.
- Two additional native API-double tests cover partial allocation failure rollback and direct source addset/addchat/message workflow.
- Keep all approval checks, Local Fixture, real host boundary, and exact 0877f63 rollback; actual Android retest pending.

## Direct original LocalScript (continuation of feceb078)
- Original native source prefix retained and original helper functions used directly; original loc state owns the authorized application.
- Existing feature code integrated through direct lexical bindings; no runtime module resolver, module return or external installation.
- Build and verification tools dedicated to direct native artifact; prior source and rollback checkpoints preserved.
- Original source provenance: 422/433 code-line matches across 15 selected authorized native spans; scope is not full legacy monolith.
- Test results kept separate from actual mobile acceptance. No original loadstring/production branch change.

## Independent tester identity and native host diagnostics (from a1a5f0e)
- Direct LocalScript automatic entry checks server-authorized numeric tester and host preflight independently; only a ready, wired controller reports Ready.
- Bounded identity replication wait, immediate missing hierarchy diagnostics, revocation and teardown; legacy loader messages are neutral rather than unconditional success.
- Private numeric allowlist is never committed; public server example continues default deny.
- No feature module, original native source, provider restriction or legacy execution mechanism changed.

## Temporary account QA (continuation of cb0d7df)
- Read-only exact isolated account record inspection; no verified link/current session; no permission issued.
- Server-only temporary account gate consumes existing trusted native-bound session proof, reuses existing identity service default-deny, no numeric fallback, scoped expiry/revocation.
- Optional fixed-code account diagnostics in direct LocalScript; host preflight independent and temporary entitlement Fixture-only.
- Temporary code removable: account-free rehearsal reconstructs cb0d7df byte-for-byte; previous ordinary server bootstrap unchanged. No production or service deployment.
- Private identifiers/config/evidence excluded from repository; no real account operation or device acceptance.
