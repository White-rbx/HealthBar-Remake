#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LUAU:=luau}"
: "${LUAU_COMPILE:=luau-compile}"
mkdir -p evidence
python3 tools/build.py | tee evidence/build.log
python3 tools/prepare_tests.py
python3 tools/host_test_setup.py
# Host fragments are composed into the two compiled artifacts, not standalone sources.
(find src tests -name '*.lua' -type f; printf '%s\n' dist/Arcsen_Private_QA.lua host/Arcsen_Private_QA_Server.lua bundle-tests/NativeGroupedTest.lua bundle-tests/BundleHostTest.lua bundle-tests/BundleTest.lua bundle-tests/MockNativeHost.lua) | sort | while read -r f; do
    "$LUAU_COMPILE" "$f" >/dev/null
    printf 'PASS | compile %s\n' "$f"
done | tee evidence/compile.log
for dir in tests bundle-tests; do
    (
      for f in "$dir"/run*.lua; do
         [[ "$f" == *run_modular_visual.lua || "$f" == *run_parity_targeted.lua ]] && continue
         "$LUAU" "$f"
      done
    ) | tee "evidence/$dir-regression.log"
done
python3 tests/verify_registry.py | tee evidence/registry.log
"$LUAU" tests/run_modular_visual.lua | tee evidence/visual.log
"$LUAU" bundle-tests/run_modular_visual.lua | tee evidence/bundled-visual.log
"$LUAU" bundle-tests/NativeGroupedTest.lua | tee evidence/grouped-native.log
"$LUAU" bundle-tests/host_contract.lua | tee evidence/host-contract.log
"$LUAU" tests/run_parity_targeted.lua | tee evidence/parity-targeted.log
"$LUAU" bundle-tests/run_parity_targeted.lua | tee evidence/parity-bundled.log
"$LUAU" bundle-tests/experience_host_contract.lua | tee evidence/experience-host.log
"$LUAU" tests/export_live_wire.lua > evidence/actual-luau-wires.jsonl
(cd backend && python3 test_gateway.py) 2>&1 | tee evidence/backend.log
python3 tools/report.py
