# Clean Code Audit — Nurse Vault (2026-12-23, fifth pass)

Independent audit of the **Part B Phase 3 cutover batch** — commits `a45eee2`
(v5.17.0/124: all 172 calculators native, WebView path deleted), `d199ee5`
(release-notes refresh), `00a60cd` (gate-result doc sync) — on top of the
fourth-pass baseline (`eb9b467`, v5.16.1/123). Scope: the 265-file batch
diff (rewritten catalog/list, 10 new spec files + tests, the watch-app and
fastlane changes, the `scripts/native_calc` pipeline, the new Makefile),
plus a full-tree re-scan and every build/test gate.

## Pre-audit state

The batch was committed and the tree clean before this pass started; all
package/build gates had already been run green in the working session
(results below). The audit therefore evaluated a committed, compiling tree —
unlike pass 4, no pre-audit repairs were needed to make the gates run.

## Verdict

**Code health: good — the cutover batch itself is clean; the audit's
substantive findings are in the never-before-run iOS UI suite** (two test-
infrastructure defects, one deterministic) **plus three low-severity
doc/format findings — all five fixed in-pass.** No correctness, security, or
concurrency defects were found in shipped app logic. The new spec/helper code
is careful (JS `Math.round` half-up semantics mirrored explicitly, NaN
propagated rather than trapped, table clamps at |z| ≥ 3.09, every spec carries
a source-quoting `formulaNote`).

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 317/317** (incl. `ManifestIntegrityTests` ×5 enforcing manifest ↔ native-spec mapping post-cutover) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** |
| `make intents-check` | **Pass — 172 specs in sync** |
| `xcodebuild` iOS / watchOS / macOS (unsigned, generic) | **BUILD SUCCEEDED ×3 — 0 warnings** |
| App unit tests (iPhone 18 Pro, iOS 27 simulator) | **Pass — 35/35** (IntentTests, AssistantHistory, SiriTour, new AssistantModelSetupTests); re-run after the in-pass comment/format edits — still 35/35-equivalent (Core re-run 317/317) |
| Watch UI suite (fresh-erase Apple Watch Series 12, watchOS 27) | **Pass — 6 passed + test01 documented skip, exit 0** — test03's hardened second-pass scan held; test05/06/07 (intent-route consumption) pass |
| iOS UI suite (`./scripts/run_ui_tests.sh`) — **first run in any audit** | Dirty device: test01 + test06 FAILED, test02/01 skipped (see findings 1–2). Fresh device: test01's hard assertions passed (documented relaunch skip), test02 documented picker skip, test03/04/05 passed, **test06 still failed — order-dependency defect (finding 1)**. After the in-pass fixes: **Pass — test03/04/05/06 passed, test01/test02 documented skips, rc 0** (runner auto-erased the device; the only log warnings are toolchain noise — an `ld` deprecation for the test bundle and the AppIntents metadata processor, zero source warnings) |
| Static scan: `try!`, `fatalError`, `preconditionFailure`, `as!` | **0 in sources** (only hits are inside gitignored `build/`/`.build/` artifacts) |
| `print()` in shipped code | **0** (2 hits are `contentFingerprint(` — same false positive as pass 4) |
| `NSLog(` | 29 active sites, **all `#if DEBUG`-guarded** (stack-aware check) — pass-4 finding stays fixed |
| `TODO`/`FIXME`/`HACK`/`XXX` in sources | **0** (hits only in gitignored toolchain artifacts) |
| Empty `catch` blocks | **0** |
| Calculator manifest ↔ native specs | **172 rows ↔ 172 specs**, enforced by `ManifestIntegrityTests` (green in Core); `Data/` = `manifest.json` only |
| Stale-reference sweep (`174`, `WKWebView`, `.htm`, `index.html`, old counts) | Code: clean after finding 1's fixes; historical CHANGES/README entries describe their versions correctly; `scripts/native_calc` `.htm` reads documented via finding 2's README |
| Version consistency | `MARKETING_VERSION = 5.17.0` / `CURRENT_PROJECT_VERSION = 124` in all 12 pbxproj sites = CHANGES.md top entry = README top entry |
| Privacy manifests / entitlements | Unchanged by the batch (no new API surfaces; provenance links are plain `https` `URL`s) |
| Repo hygiene | 8,327 tracked files (incl. this report + the new pipeline README); tracked binaries are legitimate assets only (app icons, screenshots, one test-fixture PDF); `.git` ≈ 250 MB historical blobs; `scripts/native_calc/gen/` ignored |

Not verified: on-device LLM runtime behaviour, a signed archive/upload, a
manual VoiceOver pass, and watch-suite repeatability beyond the single
fresh-erase run above. (The iOS UI suite — unverified in passes 1–4 — was
run and fixed in this pass; see findings 1–2.)

## Findings (ranked)

### 1. [Medium — fixed in-pass] `test06_siriTourAppearsOnFirstLaunch` can never pass in a full-suite run (order-dependent)
First-ever audit run of the iOS UI suite (passes 1–4 all left it unverified).
On a **freshly erased** simulator test06 still failed: the tour did not
auto-appear. Root cause is test design, not the app: `SiriTourView`'s Skip
button fires `finish()` → `onFinish()` → `siriTourSeen = true` (Skip marks
the tour seen, by design), and every earlier test's `launchAndSettle`
consumes the first-launch tour with that Skip. Test06 runs last
(alphabetical), so by the time it launches the flag is always set and the
tour can never re-appear — a deterministic in-suite failure that only
"passes" when test06 runs alone on a first-launch device. Fixed following
the repo's established DEBUG-arg pattern (`-debugCalcOpen`,
`-watchTestRoute`): `RootView` gained a `#if DEBUG` `-debugResetTour`
launch argument that clears the flag, and test06 launches with it. Release
builds are unaffected (argument handling is compiled out).

### 2. [Medium — fixed in-pass] iOS UI runner lacks the fresh-device erase the watch runner has (dirty-state failures)
On the un-erased device, test01 also failed its store-load wait ("Code Blue
seeding never appeared") with leftover notes from earlier runs in the list —
accumulated simulator state, while the identical code passed on a fresh
device. `run_watch_ui_tests.sh` erases before every run for exactly this
reason (its header documents the same lazy-state drift); `run_ui_tests.sh`
had no equivalent. Fixed: the runner now shuts down + erases the target
simulator before each run (UDID resolved from the default device or
`IOS_SIM_UDID`; `IOS_SKIP_ERASE=1` escape hatch; warning + no-erase when the
name doesn't match a known UDID), mirroring the watch runner's semantics
including the boot-state 405 workaround.

### 3. [Low — fixed in-pass] Shipped comments and the watch footer still described the pre-cutover split
`Sources/Watch/WatchCalculators.swift` (header + bottom footer) and
`Packages/NurseVaultCore/…/WatchCalculators.swift` (header) still told users
the iPhone renders "the full 172-calculator HTML collection via WKWebView"
and the watch a "curated native set" — and the watch footer printed "the full
172-calculator collection is on iPhone." After the cutover both platforms
render the same native catalog and no HTML exists anywhere in the bundle.
Fixed: headers rewritten to the post-cutover reality (pointing at git history
and `ir/` for the original sources); footer now reads "…the same catalog as
on iPhone." User-visible text change; no logic touched.

### 4. [Low — fixed in-pass] The codegen pipeline's inputs left the tree without documentation
Every `scripts/native_calc` tool reads the Merck `.htm` sources from
`Sources/iOS/Resources/ClinicalCalculators/Data/` — which the batch reduced
to `manifest.json`. Re-running extraction or the oracle diff now fails with
an unexplained missing-input error. Fixed: added `scripts/native_calc/README.md`
documenting the five pipeline stages and the exact restore command
(`git checkout eb9b467 -- …/Data`, the last commit carrying the 178 files).
Note: `transpile.py` and everything downstream reads the committed `ir/*.json`,
so only `extract.py` and the oracle need the sources back.

### 5. [Low — fixed in-pass] Formatting noise in the batch diff
Seven runs of 2+ consecutive blank lines and one missing separator between
`calcJsRound` and the following doc comment in the Core `WatchCalculators.swift`
(artifact of batch concatenation). Collapsed; no code semantics touched
(verified by re-running the Core suite after the change).

### 6. [Info — no action] `Dictionary(uniqueKeysWithValues:)` in the rewritten catalog
`ClinicalCalculatorCatalog.load()` builds `pagesByFileName` with
`uniqueKeysWithValues:`, which traps if the manifest ever contains duplicate
`file` values. Defended in depth: the manifest is bundled read-only, and
`ManifestIntegrityTests.testNoDuplicateRows` + the round-trip tests fail the
Core gate on any duplicate. A trap here would be a build-time-caught
data-corruption scenario, not a runtime one — left as is.

### 7. [Info — fixed before this pass] App Store release notes were stale
`fastlane/metadata/en-us/release_notes.txt` still described the 5.12/5.13-era
changes (last store upload 5.13.2/119). Refreshed for v5.17.0 in `d199ee5`
before this audit began; listed for completeness.

## Process note

The batch that this audit covers was committed only after every gate had been
run green in-session (including both simulator suites) — the pass-4 process
note ("every batch ends at a verified gate") was followed, and the batch's
gates were re-run here. The cutover's danger zone (formula transcription) is
covered by 148 new hand-computed or oracle-diffed tests (Core 169 → 317).

The two substantive findings were only reachable because this pass ran the
iOS UI suite for the first time — passes 1–4 listed it as "not verified."**
Recommendation: add the iOS UI suite to the standing gate (`make all` or the
`fastlane test` lane) now that it is reproducible; an unrun gate rots
invisibly, which is exactly how a deterministically-failing test survived
three audits.**

**UPDATE (same day, post-audit): the recommendation was implemented.**
`scripts/run_all_tests.sh` now runs the iOS UI stage by default (`IOS_UI=0`
opts out), `make all` includes `ios-ui`, and the `fastlane test` lane runs
`scripts/run_ui_tests.sh` — the standing gate is now every suite the repo
has: Core + LLM + app unit + watch UI + iOS UI. The full gate chain was
re-run end-to-end to verify the new definition (see the commit message).
**
