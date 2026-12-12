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
