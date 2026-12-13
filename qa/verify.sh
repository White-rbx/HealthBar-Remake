#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
LUAU=${LUAU:-luau}
COMPILE=${LUAU_COMPILE:-luau-compile}
python3 qa/build_initial.py
python3 qa/run_test.py
"$COMPILE" Arcsen.lua >/dev/null
for f in Arcsen_QA.lua qa/NativeEntryTest.lua qa/HistoricalEntryTest.lua qa/MockNative.lua qa/test_initial.luau qa/test_historical.luau; do
    "$COMPILE" "$f" >/dev/null
done
(cd qa; "$LUAU" test_initial.luau; "$LUAU" test_historical.luau)
