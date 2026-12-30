#!/bin/bash
# Reproducible gate for the watch UI-test suite.
#
# The watchOS simulator accumulates state across UI-test sessions (installed
# app state, caches), and the home list's lazy SwiftUI rendering gets
# progressively less deterministic as a result. Erasing and re-booting the
# device before each run keeps the suite reproducible:
#
#   ./scripts/run_watch_ui_tests.sh                  # full suite, fresh device
#   ./scripts/run_watch_ui_tests.sh test05_calculatorIntentRouteOpensAndDismisses
#                                                   # one test (exact method name;
#                                                   # -only-testing does not prefix-match)
#   WATCH_SKIP_ERASE=1 ./scripts/run_watch_ui_tests.sh   # keep device state
#
# Device: Apple Watch Series 12 (46mm), watchOS 27 simulator (recreated
# 2026-12-30 after the Xcode 27.3 / watchOS 27.0 runtime update invalidated
# the previous device and its UDID).
set -uo pipefail

UDID="${WATCH_SIM_UDID:-7DFCD6FB-4577-4761-827C-356090D81678}"
FILTER="${1:-}"
cd "$(dirname "$0")/.." || exit 1

if [ "${WATCH_SKIP_ERASE:-0}" != "1" ]; then
  # `simctl erase` fails with error 405 on a Booted device, and an earlier
  # failed run can leave the simulator booted — shut it down first (the
  # call fails harmlessly when the device is already shut down).
  xcrun simctl shutdown "$UDID" 2>/dev/null || true
  xcrun simctl erase "$UDID" || exit 1
fi
xcrun simctl boot "$UDID" || exit 1
xcrun simctl bootstatus "$UDID" -b || exit 1

ONLY_ARGS=()
if [ -n "$FILTER" ]; then
  ONLY_ARGS=(-only-testing:"NurseVaultWatchUITests/NurseVaultWatchUITests/${FILTER}")
fi

rm -rf /tmp/watchuitests.xcresult
# NOTE: `${ONLY_ARGS[@]+...}` — macOS ships bash 3.2, where expanding an
# empty array under `set -u` is an unbound-variable error.
# A stale bundle from an earlier run would make the existence check below
# pass even when this run's build failed before testing — start clean.
rm -rf /tmp/watchuitests.xcresult
xcodebuild test -scheme "NurseVault Watch" -project NurseVault.xcodeproj \
  -destination "platform=watchOS Simulator,id=$UDID" \
  ${ONLY_ARGS[@]+"${ONLY_ARGS[@]}"} \
  -resultBundlePath /tmp/watchuitests.xcresult | tail -40
rc=${PIPESTATUS[0]}

echo "--- results ---"
if [ ! -d /tmp/watchuitests.xcresult ]; then
  echo "NO RESULT BUNDLE — xcodebuild failed before testing (rc=$rc)"
  exit 1
fi
# Parser lives in scripts/parse_watch_results.py: the previous inline
# `python3 -c '...'` form contained an apostrophe, which terminated the
# single-quoted shell string and made this whole script a syntax error.
xcrun xcresulttool get test-results tests --path /tmp/watchuitests.xcresult 2>/dev/null \
  | python3 scripts/parse_watch_results.py
parse_rc=$?
# A failed xcodebuild (compile error, simulator problem, ...) must never
# look like a passing suite even if the bundle parsed cleanly.
if [ "$rc" -ne 0 ]; then
  echo "xcodebuild exited $rc — suite did not run cleanly"
  exit "$rc"
fi
exit "$parse_rc"
