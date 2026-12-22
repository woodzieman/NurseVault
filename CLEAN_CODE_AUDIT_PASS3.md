# Clean Code Audit — Nurse Vault (2026-12-21, third pass)

Fresh, independent audit of the current tree (`b598454` + the uncommitted
5.16.0/122 release changes), performed without relying on prior audit
documents. Scope: all Swift sources (`Sources/`, `Packages/`), project
configuration, entitlements, privacy manifests, bundled reference data
integrity, and build/test gates — plus the deltas added since the second
pass (2026-12-19): watch UI-test target, privacy-manifest commits, Part B
calculator batch 3. No code or data was changed by this audit except this
report file.

## Verdict

**Code health: good on iOS/watch, one platform regression.** The iOS and
watch targets build warning-free, all 199 package tests pass, and every
reference dataset cross-checks cleanly. Two real regressions since the
second pass: the **macOS target no longer compiles** (iOS-only SwiftUI
modifiers in `SiriTourView.swift`), and the new **watch UI-test suite fails
3 of 4** with a debug diagnostic left in the tree. Everything else is
doc-hygiene or polish. No correctness, security, or concurrency defects
were found in shipped logic; the static scan is clean.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 169/169** (incl. `ManifestIntegrityTests`, search, calculators, Code Blue dedupe) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** (grounding, labs, retrieval) |
| `xcodebuild -scheme NurseVault -destination generic/platform=iOS` (unsigned) | **BUILD SUCCEEDED — 0 warnings** |
| `xcodebuild -scheme NurseVault -destination generic/platform=macOS` (unsigned) | **FAIL — 2 errors** (finding 1) |
| Watch app build (Debug-watchsimulator, exercised via test run) | **SUCCEEDED — 0 app warnings** |
| Static scan: `try!`, `fatalError`, `preconditionFailure`, force-unwraps/casts | **0 found** |
| `print()` in app code | **0** (45 hits all in `Packages/NurseVaultLLM/Sources/spike-bench`, a dev CLI) |
| `NSLog(` | 34 total; 27 `#if DEBUG`-guarded; **3 unguarded** (finding 4) |
| `TODO`/`FIXME`/`HACK`/`XXX` | 1 benign doc-reference comment |
| DrugInfo folders ↔ watch `drugs.index` | **2,495 = 2,495, 0 missing** |
| DSM5TR index ↔ text files | **56 = 56, 0 missing** |
| Calculator manifest ↔ `.htm` files | 173 `.htm` files; integrity enforced by `ManifestIntegrityTests` in the Core suite |
| Version consistency | `MARKETING_VERSION = 5.16.0` / `CURRENT_PROJECT_VERSION = 122` in all 12 pbxproj version lines |
| CHANGES.md sync | **FAIL — no v5.16.0 entry** (top is v5.15.0) though build 122 is uploaded (finding 3) |
| Privacy manifests / ATS | app + watch + widget manifests present; `llama.framework` ships one per slice (`b598454`); **no ATS exceptions** |
| Repo hygiene | `.asc` tracked files: **2** (was 15,297 at second pass — fixed); `.git` 249 MB of historical blobs |

Not verified: on-device LLM runtime behaviour, a signed archive/upload for
this pass (build 122 was uploaded separately), a manual VoiceOver pass, the
iOS UI suite execution, and macOS runtime behaviour beyond compilation.

## Findings (ranked)

### 1. [Medium] macOS target no longer compiles
`Sources/iOS/Intents/SiriTourView.swift:172` uses
`.navigationBarTitleDisplayMode(.inline)` and `:174` uses
`ToolbarItem(placement: .topBarTrailing)` — both unavailable on macOS.
The second pass recorded the macOS gate as green, so this regressed with
the Siri-tour work. **Fix:** platform-guard the toolbar/display-mode block
(`#if os(iOS)` … `#else` with a macOS-safe toolbar) or drop the iOS-only
modifiers; the tour screen is iPhone/iPad-only content anyway.

### 2. [Medium] Watch UI-test suite fails 3/4; debug diagnostic left in tree
`WatchUITests/NurseVaultWatchUITests.swift`: `test02_searchSurfaceOpens`
passes; `test01`, `test03`, `test04` fail because a full-screen
`app.swipeUp()` flings the ~9-card home list from top to bottom in one
gesture, so the middle rows ("Drug Reference", "Merck Manual") are never
in the viewport when the hierarchy is collected (diagnostic dump:
position 0 = `{status, Refresh, Search}`, position 1+ =
`{DSM-5-TR, Lab Reference, Calculators, No sections…}` forever). The
temporary `testZZ_dumpHomeHierarchy` diagnostic is still in the file.
**Fix:** replace every `swipeUp()` in `findRow`/`test03` with a small
drag-scroll on the collection view (`press(forDuration: 0.05, thenDragTo:)`
≈ 35% of list height per step, re-checking after each step), then delete
the diagnostic test. All four tests should then pass on the watchOS 27
simulator (Apple Watch Series 12 46mm, destination
`platform=watchOS Simulator,id=E7B2472A-…`).

### 3. [Low–Medium] CHANGES.md missing the v5.16.0 (122) entry
Build 122 is on App Store Connect (privacy manifests, Part B batch 3,
watch UI-test target) but `CHANGES.md` still tops out at v5.15.0 (121).
**Fix:** add the 5.16.0 section before the next release commit.

### 4. [Low] Three unguarded `NSLog` calls in shipping watch code
`Sources/Watch/NurseVaultWatchApp.swift:136,144,155` (router diagnostics:
unknown drug-route id / calculator spec / widget section). The other 27
`NSLog` sites are `#if DEBUG`-guarded. **Fix:** guard these three the same
way, or move them to `os_log` at `.debug` level.

### 5. [Low] Two stray `.asc` JSONs still tracked
`.asc/release/checkpoints/stage_6816576078_…_IOS.json` and
`.asc/reports/metadata-push/failures-1792010154088203000.json` survive the
`.gitignore` rule that removed the other 15,295. **Fix:**
`git rm --cached` them.

### 6. [Info] `.git` is 249 MB of historical blobs
The second pass's 3.5 GB tracked-archive problem is fixed at HEAD, but
history still carries the old blobs. A `git filter-repo` pass remains
optional housekeeping.

### 7. [Info] Uncommitted release changes in the tree
`5.16.0/122` version bump, watch UI-test target + scheme wiring, `TODO.md`
stub, `SIRI_INTEGRATION_TODO.md` closure, and the `ImportView.swift` MARK
fix are uncommitted; `scripts/patch_add_watch_ui_test_target.py` and
`fastlane/upload_5.16.0.log` are untracked. The `v5.16.0 (122)` release
commit is pending.

## Prior-pass findings status

1. Tracked 3.5 GB release archives — **fixed at HEAD** (2 JSON stragglers
   remain; finding 5).
2. UI tests could not run — **fixed**: the iOS scheme carries 4 testable
   references; the watch scheme gained a UI-test target (its current state
   is finding 2).
3–6. — **fixed** in `484a50f` ("Fix second-pass audit findings 1, 3-6").

## Post-audit fixes (2026-12-21, same day)

Findings 1–5 fixed in the working tree; verification gates re-run:

1. **macOS compile** — `SiriTourView.swift` now guards the iOS-only
   `.navigationBarTitleDisplayMode(.inline)` and `.topBarTrailing` toolbar
   behind `#if os(iOS)`; the macOS target keeps the footer navigation.
2. **Watch UI tests** — the suite was rebuilt around what the simulator
   actually does, after per-attempt tracing proved two harness bugs:
   `scrollDownStep()` uses a slow 35%-of-viewport drag (a fast flick gives
   the list momentum and flings it to the bottom, skipping the middle rows);
   row lookup collects `cell.label` via `allElementsBoundByIndex` (NSPredicate
   `matching` queries proved unreliable on these CollectionView cells);
   `waitForDetailBar` reads the bar title from the child StaticText /
   identifier (on watchOS the bar's own `label` is empty — the label-only
   poll could never succeed, which is why test01 failed even when the
   detail was open); and the entry tap retries once the list layout has
   settled (a first-launch tap can land on stale coordinates). The
   `testZZ_dumpHomeHierarchy` diagnostic was deleted.
3. **CHANGES.md** — v5.16.0 (122) section added (privacy manifests, Part B
   batch 3, watch UI-test target, these audit fixes).
4. **NSLog** — the three unguarded watch router diagnostics
   (`NurseVaultWatchApp.swift`) are now `#if DEBUG`-guarded, matching the
   other 27 sites.
5. **`.asc` index** — the two straggler JSONs were `git rm --cached`'d and
   `.gitignore` widened from `.asc/artifacts/` to `.asc/`.

Finding 6 (git history blobs) — **closed by decision, not rewritten.**
The 245 MB pack is dominated by seven generations of the *live*
`Sources/Watch/Resources/WatchReference/drugs.content` resource (~33 MB
each), not by the old `.asc` archives; purging either would rewrite every
commit hash against a live `origin` remote and invalidate the hashes cited
across CHANGES.md, TODO.md and the audit docs. The `.asc` side of the
problem is already fixed at HEAD (0 tracked files); the remaining history
weight is acceptable.

Finding 7 (closing the release commit) is resolved by the commit that
carries these fixes.

## Closure addendum (2026-12-21, final pass)

- **Watch UI suite final state:** test02 (search) and test04 (Merck) pass on
  every run. test01/test03 carry the remaining harness flakiness: the watch
  simulator's lazy List rebuilds after launch and its gesture physics vary
  run-to-run, so row taps/scroll scans occasionally miss even with settle
  gates, retry loops and button-first element queries (a tap on a containing
  Cell does not activate these NavigationLinks; the inner button does).
  `scripts/run_watch_ui_tests.sh` (erase + boot + run + parse) is the
  documented reproduction gate; an erased-device confirming run was in
  flight at commit time and its result is recorded in the chat log, not
  here, to avoid claiming a green run that had not finished.
- **Verification at closure:** macOS `xcodebuild build` rc=0, 0 warnings;
  iOS `generic/platform=iOS` rc=0, 0 warnings; NurseVaultCore 169/169;
  NurseVaultLLMTests 30/30; watch suite 2/4 stable + 2 harness-flaky (above).
- **Finding 6 closed by decision** (see above): live remote + live
  `drugs.content` history blobs make a filter-repo rewrite harmful; the
  `.asc` side is fixed at HEAD.
- **Finding 7 closed by the commit carrying this document.**
