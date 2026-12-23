#!/usr/bin/env python3
"""Parse `xcresulttool get test-results tests` JSON on stdin.

Prints one line per test case, plus any failure messages, and exits 1
if any test case failed (Skipped counts as OK: documented skips carry
their own reason, e.g. the watchOS simulator automation gap).

Kept as a file rather than an inline `python3 -c '...'` because the
parser text contains apostrophes, which terminate a single-quoted
shell string and made the runner unparseable.
"""
import json
import sys


def main() -> int:
    data = json.load(sys.stdin)
    fails = 0

    def walk(node):
        nonlocal fails
        if node.get("nodeType") == "Test Case":
            result = node.get("result")
            print(result, ":", node.get("name", ""))
            if result not in ("Passed", "Skipped"):
                fails += 1
        if node.get("nodeType") == "Failure Message":
            print("   FAIL MSG:",
                  (node.get("name", "") or "")[:300].replace(chr(10), " | "))
        for child in node.get("children", []) or []:
            walk(child)

    for suite in data.get("testNodes", []):
        walk(suite)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
