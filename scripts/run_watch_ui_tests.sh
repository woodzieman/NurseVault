#!/bin/bash
# Reproducible gate for the watch UI-test suite.
#
# The watchOS simulator accumulates state across UI-test sessions (installed
# app state, caches), and the home list's lazy SwiftUI rendering gets
# progressively less deterministic as a result. Erasing and re-booting the
# device before each run keeps the suite reproducible:
#
#   ./scripts/run_watch_ui_tests.sh                  # full suite, fresh device
#   ./scripts/run_watch_ui_tests.sh test01           # one test (prefix match)
#   WATCH_SKIP_ERASE=1 ./scripts/run_watch_ui_tests.sh   # keep device state
#
# Device: Apple Watch Series 12 (46mm), watchOS 27 simulator.
set -uo pipefail

UDID="${WATCH_SIM_UDID:-E7B2472A-9FEC-4B81-8F5D-965474CF678E}"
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
xcrun xcresulttool get test-results tests --path /tmp/watchuitests.xcresult 2>/dev/null \
  | python3 -c '
import json, sys
d = json.load(sys.stdin)
fails = 0
def walk(n):
    global fails
    if n.get("nodeType") == "Test Case":
        r = n.get("result")
        print(r, ":", n.get("name", ""))
        # Skipped tests carry a documented reason (e.g. test01's watchOS
        # simulator automation gap) — they must not redden the gate.
        if r not in ("Passed", "Skipped"):
            fails += 1
    if n.get("nodeType") == "Failure Message":
        print("   FAIL MSG:", (n.get("name", "") or "")[:300].replace(chr(10), " | "))
    for c in n.get("children", []) or []:
        walk(c)
for s in d.get("testNodes", []):
    walk(s)
sys.exit(1 if fails else 0)'
parse_rc=$?
# A failed xcodebuild (compile error, simulator problem, ...) must never
# look like a passing suite even if the bundle parsed cleanly.
if [ "$rc" -ne 0 ]; then
  echo "xcodebuild exited $rc — suite did not run cleanly"
  exit "$rc"
fi
exit "$parse_rc"
