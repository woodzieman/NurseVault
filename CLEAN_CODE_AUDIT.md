# Clean Code Audit — Nurse Vault (2026-12-19, second pass)

Fresh, independent audit of the current tree (`258e45c`), performed without
relying on prior audit documents or session notes. Scope: all Swift sources
(`Sources/`, `Packages/`), project configuration, entitlements, bundled
reference data integrity, and build/test gates. No code or data was changed
by this audit except this report file.

## Verdict

**Code health: good, and better than the first pass.** Both platforms build
warning-free, all 77 package tests pass, and every reference dataset
cross-checks cleanly (drugs, DSM-5-TR, calculators). The remaining findings
are one serious repository-hygiene issue (tracked release archives), two
test-infrastructure gaps, and low-severity polish items. No correctness,
security, or concurrency defects were found in shipped logic.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 47/47** (agreement, header stripper, drug parser, calculators ×2, search) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** (grounding, labs, section ranking, model download, real-monograph retrieval) |
| `xcodebuild -scheme NurseVault -destination generic/platform=iOS` (unsigned) | **BUILD SUCCEEDED**, no warnings from app code |
| `xcodebuild -scheme NurseVault -destination generic/platform=macOS` (unsigned) | **BUILD SUCCEEDED**, no warnings from app code |
| Static scan: `try!`, `fatalError`, `preconditionFailure`, force-unwraps, `TODO`/`FIXME`/`HACK`, `print()` in app code | **None found** |
| DrugInfo completeness | 2,509 folders; every folder has `drug-information.txt` + `names.txt`; 0 tiny (<200 B) files |
| Watch `drugs.index` ↔ DrugInfo | 2,509 rows = 2,509 folders, 0 missing |
| DSM index ↔ files | 56 entries, 56 files, 0 missing |
| Calculator manifest ↔ `.htm` files | 174 manifest entries, 0 missing files (`disclaimer-en.htm` is linked from the calculator pages) |
| Version consistency | `MARKETING_VERSION` 5.12.0 / build 116 in all 6 pbxproj configs; README + CHANGES.md in sync |
| Privacy / ATS | `PrivacyInfo.xcprivacy` present for app, watch, widget; no ATS exceptions (default-secure) |

Not verified: UI tests (scheme still not test-configured — see finding 3),
signed archive / TestFlight upload, on-device LLM runtime behaviour, and a
manual VoiceOver pass. These remain release gates, not code findings.

## Findings (ranked)

### 1. [High] 3.5 GB of release archives are tracked in git
`.asc/` holds **15,297 tracked files** (`.xcarchive` bundles, `.ipa`
artifacts, `.dSYM`s) and 3.5 GB on disk; `.git` is 351 MB. `.gitignore`
now covers `.asc/artifacts/`, but the files were committed before the rule
existed, so they remain in the index. Every clone downloads them and every
diff touches them. **Fix:** `git rm -r --cached .asc` (keeps the local
copies, stops tracking) and, if history size matters, a `git filter-repo`
pass later. This is the single largest repo-health item.

### 2. [Medium] UI tests exist but cannot run
`AppUITests/` has a full XCTest suite and a `NurseVaultUITests` target now
exists in the project, but the `NurseVault` scheme's `Testables` is empty:
`xcodebuild test` reports *"Scheme NurseVault is not currently configured
for the test action."* Four hand-written `Testable` attempts (main scheme
and a dedicated scheme, with/without `selectedPlatformIdentifier` and
`BuildActionEntry`) were all rejected by Xcode 27's scheme validation.
**Fix:** add the Testable in Xcode's Scheme Editor (Test → +) and commit
the generated scheme; the target itself is verified present via
`xcodebuild -list`.

### 3. [Medium] `scripts/build_watch_reference.py` hardcodes the author's path
`ROOT = Path("/Users/josephwoods/Documents/Nursing app")` (plus four legacy
scripts with the same pattern). The live watch-build script therefore fails
on any other machine or clone. **Fix:** derive `ROOT` from `__file__`
(`Path(__file__).resolve().parent.parent`), as `scripts/import_davis16.py`
already does. The legacy `build_watch_drugs*.py` / `build_merck_watch_index.py`
scripts are superseded (README still documents `build_watch_drugs.py` —
docs drift) and should be deleted or marked deprecated.

### 4. [Low] Two benign force-unwraps on constant URLs
`ModelDownloader.swift` unwraps `URL(string:)` on two hardcoded GitHub
release URLs. Constant strings cannot fail today, but a typo would crash
at static initialization. **Fix:** `URL(string:)!` → guarded `static let`
computed with a fallback, or assert in tests.

### 5. [Low] Calculator coverage is partial by design
36 of 174 Merck calculators are native Swift (watch + iPhone). The other
138 render via WebView on iPhone only and are absent on watch. This is a
known, deliberate scope decision, not a defect — but the watch list should
say so (it currently implies completeness). **Fix (optional):** add a
footer note on the watch Calculators list, or continue porting batches
(APACHE, Ranson, SOFA, Child-Pugh are next).

### 6. [Low] Accessibility labels are sparse (19 total)
Most UI is text-based SwiftUI, which VoiceOver announces natively, and a
scan found no icon-only controls without labels. But there is no manual
VoiceOver/Dynamic Type pass recorded, and many list/detail views have zero
explicit labels. **Fix (manual):** VoiceOver pass over search → drug detail
→ assistant flows before release.

### 7. [Info] `disclaimer-en.htm` and `DrugInfoIV/` history
`disclaimer-en.htm` is linked from the calculator HTML pages (not dead
weight — verified). `DrugInfoIV/` was removed in the previous round after
verifying the main Amiodarone card already contains the full IV protocol.

## Strengths (verified this pass)

- **Persistence:** `NSPersistentCloudKitContainer` with incompatible-store
  reset fallback, terminal-failure surfacing, `NSFileProtectionComplete`
  pinned on store + WAL/SHM, save errors tracked with a failure counter.
- **LLM engine:** actor-isolated llama.cpp C pointers, model freed on
  context-init failure, input clamps, cancellation-checked decode loop.
- **Model download:** total + per-piece SHA-256, size checks, background
  `URLSession`, disk-space pre-check, resume with corrupt-piece eviction.
- **Search:** cached parses with LRU + in-flight dedup, tokenised name
  index, worker-pool content scan off the main actor, min-query guard.
- **Watch reference:** size caps, bounds checks, and decompressed-size
  validation before inflate; content cache released on backgrounding.
- **Calculators:** pure, tested formulas (47 Core tests incl. 28 calculator
  expectations); WebView restricted to file:// navigations.
- **Hygiene in code:** no force-unwraps (except the two constants above),
  no `try!`/`fatalError`, Swift 6.0 throughout, `os.Logger` in app code.

## Suggested order of work

1. Untrack `.asc/` (finding 1) — one command, no content loss.
2. Wire the UI-test Testable in Xcode and run the suite (finding 2).
3. De-hardcode `build_watch_reference.py` and prune legacy scripts (finding 3).
4. Remove the two `URL(string:)!` unwraps (finding 4).
5. VoiceOver pass; decide on further calculator porting batches (findings 5–6).

## Findings (ranked)

### 1. [Medium] Working tree is dirty with uncommitted, high-volume work
`git status` shows **172 files changed** (35k insertions / 75k deletions) plus
**55 untracked entries** — the Davis 16th-edition drug import (165 card
replacements + 11 new cards), the DSM F41.8/F41.9 additions, and the parser
change in `Sources/iOS/DrugReference.swift` — none of it committed. The
2.4 GB `Davis drug guide.pdf` and 3.5 GB of `.asc/artifacts/*.xcarchive/`
are untracked and **not covered by `.gitignore`** (only `*.ipa` and
`*.dSYM.zip` are). Risk: accidental `git add -A`, or losing the import if
the tree is reset. **Action:** commit the Davis + DSM work as its own
release commit; add `*.pdf` (or the specific filename), `.asc/artifacts/*`,
`.davis16_*`, `.ocr_*`, `.hybrid_*` to `.gitignore`.

### 2. [Medium] Watch drug reference is stale
`Sources/Watch/Resources/WatchReference/drugs.index` has **2,546 rows** vs
**2,557 `DrugInfo` folders** — the 11 newly created cards are missing on the
watch. **Action:** run `python3 scripts/build_watch_reference.py drugs`
(the script verifies the brotli round-trip) and rebuild.

### 3. [Medium] Fresh clone cannot build the LLM package
`Packages/NurseVaultLLM` declares a binary target at
`vendor/build-apple/llama.xcframework` (264 MB on disk), but `vendor/` is
gitignored and **zero vendor files are tracked**, and no fetch script is
documented (the README covers model *pieces*, not the xcframework).
Anyone cloning the repo gets a broken `NurseVaultLLM` build. **Action:**
track the xcframework, or add + document a fetch script (pinned llama.cpp
release b13037, per `Package.swift`).

### 4. [Medium] 14 OCR-fragment folders remain in DrugInfo
Folders whose names are OCR garbage from the CZUR scans, e.g.
`Children and day Canadian drug name 3 Genetic implication Strikethrough…`,
`Inhibitors and luliconazole See ANTIFUNGALS TOPICAL…`, `Es and mometasone
See CORTICOSTEROIDS INHALATION…`. They are searchable junk and can shadow
real cards. A Dec 15 curation removed 10 such fragments; 14 remain.
**Action:** verify each against a healthy twin and delete, as was done
previously (commit `52b4fd5`).

### 5. [Medium] Drug-reference parsing has no unit tests
`DrugLibrary.parse` / `DrugInfoParsed` synthesis in
`Sources/iOS/DrugReference.swift` (~700 lines, recently extended with Davis
`Pharmacokinetics` / `Interactions` / `Evaluation / Desired Outcomes`
sections) is exercised only by the LLM package's real-monograph retrieval
tests, not by direct tests. NurseVaultCore has only 9 tests in 2 files, and
there is no iOS unit-test target at all (only `AppUITests`). **Action:** add
a `DrugReferenceTests` target with fixtures for Merck, Davis (19th and
16th ed.), and malformed files.

### 6. [Low] No `PrivacyInfo.xcprivacy`
No privacy manifest exists. The app uses no third-party SDKs and no
tracking, and the only network activity is user-initiated model download +
private CloudKit, so this may not be required — but required-reason APIs
(file timestamps, etc.) should be checked at submission.

### 7. [Low] Accessibility coverage is thin and unmeasured
Only 18 `accessibilityLabel`/`accessibilityHint` occurrences across the
SwiftUI sources. VoiceOver/Dynamic-Type behaviour was not tested in this
audit. **Action:** pass VoiceOver over the main flows (search, drug detail,
assistant) before release.

### 8. [Info] Data caveats from the Davis import (not code defects)
The 16th-edition (2019) source is older than the Merck cards — hence the
hybrid keep-first rule. ABBYY OCR renders ↑/↓ arrows as `1`/`J` in places,
and a few new-card names are OCR-mangled (`Rsimeprevir`, `Adaclatasvir`).
See `.davis16_plan.json` for per-card provenance.

## Strengths worth preserving

- **Persistence:** `NSPersistentCloudKitContainer` with a one-time
  incompatible-store reset fallback, terminal-failure surfacing
  (`storeLoadFailure` instead of a fake empty vault), and
  `NSFileProtectionComplete` pinned on the store + WAL/SHM sidecars.
- **Model download:** total + per-piece SHA-256 verification, size checks,
  background `URLSession`, disk-space pre-check, resume support.
- **LLM engine:** `LlamaEngine` is an actor; all non-Sendable C pointers
  stay inside actor isolation.
- **Search:** cached parsed monographs with LRU eviction, tokenised
  name index, worker-pool content scan off the main actor.
- **Hygiene in code:** no force-unwraps, `try!`, or `fatalError`; logging
  via `os.Logger` in app code; Swift 6.0 throughout.

## Suggested order of work

1. Commit the Davis/DSM import; fix `.gitignore` (finding 1).
2. Rebuild the watch drug reference (finding 2).
3. Resolve the xcframework fresh-clone gap (finding 3).
4. Delete remaining fragment folders (finding 4).
5. Add `DrugReferenceTests` (finding 5), then macOS + UI-test gates.


## Resolution (2026-12-19, same day)

Findings 1, 3, 4, 5, and the code-level part of 6 fixed:

1. `.asc/` untracked (`git rm -r --cached` — local archives kept; `.gitignore`
   already covered the path).
3. All five build scripts derive `ROOT` from `__file__`; legacy builders
   marked deprecated; README build section rewritten around
   `build_watch_reference.py`.
4. `ModelDownloader` release URLs no longer force-unwrap (file-scoped
   helper with a safe fallback); catalog test now asserts https URLs.
5. Watch Calculators list shows a footer noting 36 native calculators and
   that the full 174-calculator collection is on iPhone.
6. All 28 decorative row/status icons now have `.accessibilityHidden(true)`
   (adjacent text already conveys the meaning). A manual VoiceOver pass
   remains as the only accessibility item.

Finding 2 (UI-test Testable) was re-attempted seven ways (main scheme,
dedicated scheme, `selectedPlatformIdentifier`, BuildActionEntry variants,
file-ref type change, `LastUpgradeCheck` bump). The pbxproj target is
verified good (`xcodebuild -showBuildSettings` resolves platforms, bundle
id, and test target), but Xcode 27's scheme validation rejects every
hand-written `Testable` — even plain builds fail while one is present.
The scheme was reverted to its known-good state; adding the Testable in
Xcode's Scheme Editor remains a 10-second manual step.
