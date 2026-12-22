#!/bin/bash
# One-command full test gate.
#
#   ./scripts/run_all_tests.sh           # core package + app unit + watch UI
#   IOS_UI=1 ./scripts/run_all_tests.sh  # + the iOS UI suite (needs a booted
#                                        # iPhone simulator and the assembled
#                                        # llama.xcframework — see
#                                        # scripts/fetch_llama_artifact.sh)
#
# Each stage reports pass/fail; the script exits non-zero if any stage fails.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

fail=0

echo "=== [1/4] NurseVaultCore package tests ==="
if (cd Packages/NurseVaultCore && swift test 2>&1 | tail -4); then
  echo "core: OK"
else
  echo "core: FAILED"; fail=1
fi

echo "=== [2/4] App unit tests (NurseVaultTests) ==="
if xcodebuild test -project NurseVault.xcodeproj -scheme NurseVault \
     -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
     -only-testing:NurseVaultTests 2>&1 | tail -4; then
  echo "unit: OK"
else
  echo "unit: FAILED"; fail=1
fi

echo "=== [3/4] Watch UI suite ==="
if ./scripts/run_watch_ui_tests.sh; then
  echo "watch UI: OK"
else
  echo "watch UI: FAILED"; fail=1
fi

if [ "${IOS_UI:-0}" = "1" ]; then
  echo "=== [4/4] iOS UI suite (NurseVaultUITests) ==="
  if ./scripts/run_ui_tests.sh; then
    echo "iOS UI: OK"
  else
    echo "iOS UI: FAILED"; fail=1
  fi
else
  echo "=== [4/4] iOS UI suite: skipped (set IOS_UI=1 to include) ==="
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "ALL STAGES PASSED"
else
  echo "ONE OR MORE STAGES FAILED"
fi
exit "$fail"
