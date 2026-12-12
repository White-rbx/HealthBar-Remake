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

Generated artifacts in dist/: single-file Lua, single-file native RBXMX, dependency manifest, exact previous rollback, regression report and SHA-256 manifest. No manually installed ModuleScripts necessary for Android testing. No dynamic runtime GitHub dependency.

The only behavior adjustment is the UI/View header gradient rotation from 90 to 45 degrees, verified against loadstring/Arcsen.lua at 191d5cf25445318a9adf8cbbbc88de31f8820eaf. The normalized source of the other 75 modules matches the previous bundle exactly. Host glue preserved byte-for-byte. No change to native security, memory consent, provider gateways, assets, or Android host structure.

Local Fixture remains default. Live provider mode remains gated and not authorized for testing in this package. No production deployment. See docs/Android_QA_TH.md and docs/CHANGE_MANIFEST.md.
