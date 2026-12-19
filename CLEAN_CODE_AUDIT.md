# Clean Code Audit — Nurse Vault (2026-12-19)

Fresh audit, performed independently of `CODE_AUDIT.md` / `AUDIT_FIXES_SUMMARY.md`
and prior session notes. Scope: all Swift sources (`Sources/`, `Packages/`),
project configuration, entitlements, data integrity of the bundled references,
and build/test gates. No code or data was changed by this audit except this
report file.

## Verdict

**Code health: good.** The app builds, both package test suites pass, and the
risky subsystems (Core Data/CloudKit store, on-device LLM, model download,
search) show deliberate hardening. The open risks are mostly *repository
hygiene and stale generated data*, not defects in shipped logic.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 9/9** (Agreement, ArticleHeaderStripper) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** (grounding, labs, section ranking, model download, real-monograph retrieval) |
| `xcodebuild -scheme NurseVault -destination generic/platform=iOS` (unsigned) | **BUILD SUCCEEDED** (watch app embedded) |
| Static scan: `try!`, `fatalError`, `preconditionFailure`, force-unwraps, `TODO`/`FIXME`/`HACK`, hardcoded `/Users/` paths, embedded secrets | **None found** |
| `print()` in app code | Only in `spike-bench` CLI tooling (appropriate there) |
| DSM index ↔ files | Consistent: 56 entries, 56 files, 0 missing |
| DrugInfo completeness | 2,557 folders; every folder has `drug-information.txt` + `names.txt`; 0 tiny (<200 B) files |

Not verified: macOS build, UI tests (need simulator/device), signed archive /
TestFlight upload, on-device LLM runtime behaviour. Those remain release-gate
items, not findings.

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

All findings fixed and committed (`dc8f797`):

1. Working tree committed; `.gitignore` now covers `*.pdf`, import
   artifacts, and `.asc/artifacts/`.
2. Watch drug reference rebuilt — 2,543 entries, round-trip verified.
3. `llama` is now a checksummed remote SwiftPM binary target (b13037);
   verified by deleting local artifacts and rebuilding.
4. All 14 fragment folders deleted after twin verification.
5. `DrugInfoParser` extracted to NurseVaultCore with 5 unit tests
   (Core suite now 14/14).
6. `PrivacyInfo.xcprivacy` added for app/watch/widget; verified in the
   built bundle. (Still confirm required-reason declarations at
   submission if new APIs are added.)
7. Sidebar toggle labeled; remaining accessibility work is a manual
   VoiceOver pass, which cannot be automated here.
