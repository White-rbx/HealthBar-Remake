#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LUAU:=luau}"
: "${LUAU_COMPILE:=luau-compile}"
mkdir -p evidence
if [[ -f ../Arcsen_QA.lua ]]; then
    python3 tools/build.py --check-distribution | tee evidence/build.log
else
    python3 tools/build.py | tee evidence/build.log
fi
python3 tools/prepare_tests.py
python3 tools/host_test_setup.py
# Host fragments are composed into the two compiled artifacts, not standalone sources.
(find src tests -name '*.lua' -type f; printf '%s\n' dist/Arcsen_Private_QA.lua dist/Arcsen_QA.lua host/Arcsen_Private_QA_Server.lua host/PrivateQAIdentity.lua host/PrivateQAConfig.example.lua host/PrivateQABootstrap.example.lua bundle-tests/QAIdentityTest.lua bundle-tests/NativeGroupedTest.lua bundle-tests/BundleHostTest.lua bundle-tests/BundleAutoHostTest.lua bundle-tests/BundleTest.lua bundle-tests/MockNativeHost.lua) | sort | while read -r f; do
    "$LUAU_COMPILE" "$f" >/dev/null
    printf 'PASS | compile %s\n' "$f"
done | tee evidence/compile.log
for dir in tests bundle-tests; do
    (
      for f in "$dir"/run*.lua; do
         [[ "$f" == *run_modular_visual.lua || "$f" == *run_parity_targeted.lua || "$f" == *run_original_first.lua ]] && continue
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
"$LUAU" bundle-tests/integrated_qa_contract.lua | tee evidence/integrated-qa.log
"$LUAU" bundle-tests/qa_identity_contract.lua | tee evidence/qa-identity.log
"$LUAU" tests/run_original_first.lua | tee evidence/original-first-modular.log
"$LUAU" bundle-tests/run_original_first.lua | tee evidence/original-first-bundled.log
"$LUAU" bundle-tests/original_first_host.lua | tee evidence/original-first-host.log
"$LUAU" bundle-tests/native_original_entry.lua | tee evidence/native-original-entry.log
if [[ -n "${ARCSEN_ORIGINAL_REFERENCE:-}" ]]; then
    python3 tools/verify_original.py "$ARCSEN_ORIGINAL_REFERENCE" | tee evidence/original-source.log
else
    python3 tools/verify_original.py | tee evidence/original-source.log
fi
"$LUAU" tests/export_live_wire.lua > evidence/actual-luau-wires.jsonl
(cd backend && python3 test_gateway.py) 2>&1 | tee evidence/backend.log
python3 tools/report.py
