# Current distribution — original direct native LocalScript
The root Arcsen_QA.lua is a LocalScript-only source, not a ModuleScript or a runtime module bundle. Current build: python3 tools/build_direct_original.py --write-distribution. Current test entry: ARCSEN_ORIGINAL_REFERENCE=path/to/the/pinned/Arcsen.lua bash tools/verify_direct_original.sh. See docs/DIRECT_ORIGINAL_LOCALSCRIPT.md.
The earlier grouped source and reports below are retained as maintenance/reference and rollback evidence; they do not define the installed application's entry point. The previous build.py generates historical artifacts in dist/ only; it must not overwrite the root direct LocalScript.

# Arcsen Modular Private QA
Feature Freeze; Post-M9 integration baseline. This directory is the canonical maintenance source, not a remote loader. Existing repository files and the loadstring branch remain untouched.

- src/: 65 application ModuleScripts + 11 QA modules in 14 folders. Native ModuleScript hierarchy follows the folder structure. The app entry is Core/Arcsen; QA entrypoint is QA/PrivateQAController. Use the generated host for device testing.
- host/: original authorized host boundary, static local factory resolver, host template and existing optional server relay (disabled by default).
- backend/: preserved inactive backend and mock-based tests. No provider credentials, active connection, or deployment.
- tests/: historical regression bodies with import path changes only; isolated native test doubles and new visual test.
- architecture.json: frozen module inventory, source hashes, prior hashes, 193 dependency edges and original topological order.
- reference/: only the two owner-supplied artwork appendix excerpts; full original requirement documents/checkpoints remain in prior archives.

Run from this directory with Python 3, Luau CLI and luau-compile on PATH:

    python3 tools/build.py
    bash tools/verify.sh

Generated artifacts in dist/: single-file Lua, single-file native RBXMX, dependency manifest, exact e947af6 rollback, regression report and SHA-256 manifest. No manually installed ModuleScripts necessary for Android testing. No dynamic runtime GitHub dependency.

Final parity: targeted UI/View, UI/SettingsView, History/HistoryView and Chat/MessageView visual refinements. The other 72 modules remain byte-identical to e947af6. See docs/VISUAL_PARITY_REPORT.md and docs/EXPERIENCE_SETTINGS_HOST.md for the explicit fixture-only host interface. Existing native security, memory consent, provider gateways, assets and Android host structure remain unchanged.

Local Fixture remains default. Live provider mode remains gated and not authorized for testing in this package. No production deployment. See docs/Android_QA_TH.md and docs/CHANGE_MANIFEST.md.

## Integrated QA / single-file GitHub distribution
Root `Arcsen_QA.lua` is the deterministic primary distribution artifact (Fixture-only QA). Source remains canonical in `ArcsenModularQA/src/`; do not edit the generated file directly. Update one reviewed ModuleScript by instance in an authorized test experience; no runtime network loader.

- `python3 tools/build.py --write-distribution` regenerates the root artifact and optional RBXMX.
- `python3 tools/build.py --check-distribution` verifies committed root bytes against canonical source.
- `bash tools/verify.sh` runs historical and targeted tests; compile, dependency and asset checks; generates reports/evidence.

See `docs/INTEGRATED_QA_HOST.md`, `docs/QA_ANDROID_GUIDE_TH.md`, `docs/QA_FEATURE_COMPATIBILITY.md`, and `docs/QA_VISUAL_PARITY_REPORT.md`. The new host-only glue creates QA in a supplied native original Settings container and never changes production data or the legacy loader. Server-only `host/PrivateQAIdentity.lua` + empty private config template provide private tester enrollment; actual deployment/enrollment not performed. The previous 76 modules are unchanged. A source URL is not a runtime host.

## Original-first native initialization
Arcsen_QA.lua now creates supported original native chassis via Layout.mountOriginal and binds Mega Update modules to it. Bundle.initializeOriginal(ownedHost, options) starts original blank fixture session; native LocalScript entry defaults to this path. Optional integrated QA category is still separate and privately gated. See docs/ORIGINAL_FIRST_HOST.md and docs/ORIGINAL_FIRST_COMPARISON.md. Repeat source comparison with ARCSEN_ORIGINAL_REFERENCE=/path/to/pinned/Arcsen.lua bash tools/verify.sh; original source inspected as data only. No legacy privileged execution.

## Automatic original native entry (continuation of 18edf7d)
For the original-style authorized native ExperienceSettings host, install the single root Arcsen_QA.lua directly as a LocalScript under the approved ScreenGui. Its automatic entry adopts the existing empty Menu.ChatGPT frame, connects Menu.TopBar.Holder.z8_ChatGPT, and starts a blank fixture session (closed by default). ModuleScript API remains available but is not required. See docs/NATIVE_ENTRY_HOST.md and docs/NATIVE_ENTRY_COMPARISON.md; this path is fixture-only and cannot mount the legacy CoreGui host.

## Direct original supported source upgrade (continuation of 0877f63)
The original native construction statements are now used directly, including original addset, addchat and MessageOut construction. The executable original native constructor is placed before the in-file Mega Update service registry. No separate ModuleScripts are required. See docs/ORIGINAL_SOURCE_UPGRADE.md and docs/NATIVE_ENTRY_HOST.md. This is a deliberately bounded supported-native source upgrade, not executable reuse of the full restricted legacy monolith.
