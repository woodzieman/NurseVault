#!/bin/bash
# One-command full test gate.
#
#   ./scripts/run_all_tests.sh           # core + LLM packages + app unit +
#                                        # watch UI + iOS UI (standing gate as
#                                        # of the fifth-pass audit, 2026-12-23)
#   IOS_UI=0 ./scripts/run_all_tests.sh  # skip the iOS UI suite (fast path;
#                                        # needs the assembled llama.xcframework
#                                        # — see scripts/fetch_llama_artifact.sh)
#
# The UI stages self-manage their simulators (fresh erase + boot before each
# run); no manual simulator setup is needed.
#
# Each stage reports pass/fail; the script exits non-zero if any stage fails.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

fail=0

echo "=== [1/5] NurseVaultCore package tests ==="
if (cd Packages/NurseVaultCore && swift test 2>&1 | tail -4); then
  echo "core: OK"
else
  echo "core: FAILED"; fail=1
fi

echo "=== [2/5] NurseVaultLLM package tests ==="
if (cd Packages/NurseVaultLLM && swift test 2>&1 | tail -4); then
  echo "llm: OK"
else
  echo "llm: FAILED"; fail=1
fi

echo "=== [3/5] App unit tests (NurseVaultTests) ==="
if xcodebuild test -project NurseVault.xcodeproj -scheme NurseVault \
     -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
     -only-testing:NurseVaultTests 2>&1 | tail -4; then
  echo "unit: OK"
else
  echo "unit: FAILED"; fail=1
fi

echo "=== [4/5] Watch UI suite ==="
if ./scripts/run_watch_ui_tests.sh; then
  echo "watch UI: OK"
else
  echo "watch UI: FAILED"; fail=1
fi

if [ "${IOS_UI:-1}" != "0" ]; then
  echo "=== [5/5] iOS UI suite (NurseVaultUITests) ==="
  if ./scripts/run_ui_tests.sh; then
    echo "iOS UI: OK"
  else
    echo "iOS UI: FAILED"; fail=1
  fi
else
  echo "=== [5/5] iOS UI suite: skipped (IOS_UI=0) ==="
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "ALL STAGES PASSED"
else
  echo "ONE OR MORE STAGES FAILED"
fi
exit "$fail"
