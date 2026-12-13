#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${LUAU:=luau}"
: "${LUAU_COMPILE:=luau-compile}"
: "${ARCSEN_ORIGINAL_REFERENCE:?Provide the pinned original Arcsen.lua}"
mkdir -p direct-evidence
python3 tools/import_direct_native.py "$ARCSEN_ORIGINAL_REFERENCE" --check | tee direct-evidence/original-source.log
python3 tools/build_direct_original.py | tee direct-evidence/build.log
python3 tools/verify_direct_provenance.py "$ARCSEN_ORIGINAL_REFERENCE" | tee direct-evidence/provenance.log
python3 tools/prepare_direct_tests.py | tee direct-evidence/test-setup.log
(find src tests -name '*.lua' -type f; printf '%s\n' direct-dist/Arcsen_QA.lua direct-tests/BundleTest.lua direct-tests/BundleHostTest.lua direct-tests/BundleAutoHostTest.lua direct-tests/MockNativeHost.lua direct-tests/QAIdentityTest.lua host/Arcsen_Private_QA_Server.lua host/PrivateQAIdentity.lua host/PrivateQAConfig.example.lua host/PrivateQABootstrap.example.lua host/PrivateQAArcAccountGate.lua host/PrivateQAArcAccountBootstrap.example.lua host/PrivateQAArcAccountConfig.example.lua direct-tests/QAArcAccountGateTest.lua) | sort | while read -r f; do
    "$LUAU_COMPILE" "$f" >/dev/null
    printf 'PASS | compile %s\n' "$f"
done | tee direct-evidence/compile.log
# Actual delivery as a CLI script has no authorized LocalScript context, no side effects.
"$LUAU" direct-dist/Arcsen_QA.lua
for dir in tests direct-tests; do
 (
 for f in "$dir"/run*.lua; do
    [[ "$f" == *run_modular_visual.lua || "$f" == *run_parity_targeted.lua || "$f" == *run_original_first.lua ]] && continue
    "$LUAU" "$f"
 done
 ) | tee "direct-evidence/$dir-regression.log"
done
python3 tests/verify_registry.py | tee direct-evidence/registry.log
for f in run_modular_visual run_parity_targeted run_original_first host_contract experience_host_contract integrated_qa_contract qa_identity_contract original_first_host native_original_entry direct_local_only direct_startup_diagnostics qa_arc_account_contract direct_arc_account_diagnostics; do
 "$LUAU" "direct-tests/$f.lua" | tee "direct-evidence/$f.log"
done
"$LUAU" direct-tests/export_live_wire.lua > direct-evidence/actual-luau-wires.jsonl
# Backend test checks the actual generated direct wire fixture; previous logs kept intact.
mkdir -p evidence
if [[ -f evidence/actual-luau-wires.jsonl ]]; then cp evidence/actual-luau-wires.jsonl direct-evidence/prior-luau-wires.jsonl; fi
cp direct-evidence/actual-luau-wires.jsonl evidence/actual-luau-wires.jsonl
(cd backend && python3 test_gateway.py) 2>&1 | tee direct-evidence/backend.log
if [[ -f direct-evidence/prior-luau-wires.jsonl ]]; then cp direct-evidence/prior-luau-wires.jsonl evidence/actual-luau-wires.jsonl; fi
# Rehearse removal without touching the QA distribution or production branch.
python3 tools/build_direct_original.py --without-temporary-account-qa | tee direct-evidence/account-removal-build.log
python3 tools/prepare_direct_tests.py --without-temporary-account-qa
"$LUAU_COMPILE" direct-release-check/Arcsen_QA.lua >/dev/null
"$LUAU" direct-release-check/Arcsen_QA.lua
for f in native_original_entry direct_local_only direct_startup_diagnostics; do
 "$LUAU" "direct-release-tests/$f.lua" | tee "direct-evidence/account-removal-$f.log"
done
(
 for f in direct-release-tests/run*.lua; do
    [[ "$f" == *run_modular_visual.lua || "$f" == *run_parity_targeted.lua || "$f" == *run_original_first.lua ]] && continue
    "$LUAU" "$f"
 done
) | tee direct-evidence/account-removal-regression.log
python3 tools/verify_account_qa_release.py | tee direct-evidence/account-removal-guard.log
python3 tools/report_direct_original.py
