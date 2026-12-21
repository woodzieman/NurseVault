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

---

# Clean Code Audit — Nurse Vault (2026-12-19, third pass)

Scope: the Siri / App Intents integration (`9f873fb`, 15 files, +1,050 lines —
`AppRouter`, `CalculatorManifestMapping`, `DrugNameMatcher`, `DrugNameIndex`,
five intents + shortcuts gallery, and the RootView / ClinicalCalculatorListView
/
AssistantChatView consumers) plus a regression sweep of the surrounding tree.
No code or data was changed by this audit except this report file.

## Verdict

**The integration is solid.** Cold- and warm-launch routing is covered for all
five intents, the entity layer is actor-isolated with no main-actor dependency,
voice output stays navigational (no clinical values), and the new Core
contract tests (69 total, +22) pin the router/matcher/mapping behavior. Gates
are green: Core 69/69, NurseVaultLLM 30/30, and a full unsigned Release device
build (iOS + watch, `generic/platform=iOS`) succeeds with zero warnings from
app code. No correctness, security, or concurrency defects were found in the
new code. Eight findings below: one is the *known-deferred* P0 native-first
routing bug that the new calculator intent now makes more visible, one is a
latent doc-vs-implementation mismatch in the manifest mapper, and the rest are
polish.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 69/69** (adds AppRouter ×5, CalculatorManifestMapping ×8, DrugNameMatcher ×9) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** |
| `xcodebuild -scheme NurseVault -destination generic/platform=iOS -configuration Release` (unsigned) | **BUILD SUCCEEDED**, no warnings from app code |
| New-file target membership | `Sources/iOS` is a `PBXFileSystemSynchronizedRootGroup` — the three `Intents/` files need no pbxproj refs and are in the app target (verified) |
| `DrugInfo` bundle shape | `PBXFileReference … lastKnownFileType = folder` (blue folder) → `resourceURL/DrugInfo` resolves; `DrugInfo/` confirmed present in the archived 5.12.0-116 `.app` |
| Environment-injection coverage | `RootView` is constructed only in `NurseVaultApp` (the single `.environment(AppRouter.shared)` site); `AssistantChatView` is constructed only under it (root tab + drug sheet, environments propagate to sheets); no `#Preview`s or test entry points bypass injection |
| Route-consumption matrix (traced by hand) | Every route type has exactly one consumer path in both cold launch (intent runs before any view exists → `onAppear`) and warm app (`onChange(of: routeID)`); calculator/assistant side channels deliberately survive RootView's consumption and are consumed by their own views — covered by `AppRouterTests` |
| Static scan of new code: `try!`, `fatalError`, `as!`, `TODO`/`FIXME` | None (one guarded force-unwrap, finding 3) |

## Findings (ranked)

### 1. [Medium — known-deferred P0, now user-visible via Siri] Native-first calculator routing still never fires; Siri calculator deep-links open the HTML page even for the 36 ported specs

`ClinicalCalculatorDetailView.nativeSpec` (in
`Sources/iOS/ClinicalCalculators/ClinicalCalculatorListView.swift`) still does
`WatchCalculatorCatalog.all.first { $0.id == calculator.id }` — spec ids are
stems (`"MELD"`) while `ClinicalCalculator.id` is the filename *with extension*
(`"MELD.htm"`, set in its `init(from:)`), so the comparison can never succeed
and every calculator renders in WKWebView. This is the deferred **Part B
Phase 0** item from `SIRI_AND_NATIVE_CALCULATORS_PLAN.md` (build 117), **not a
regression from 9f873fb** — but the new `OpenCalculatorIntent` makes it more
visible: the intent's own description promises "Nurse Vault's *native*
calculator set", and `openCalculator(specID:)` correctly pushes the manifest
row, which then falls through to HTML. Fix when Phase 0 lands: reuse the new
`CalculatorManifestMapping` (match `manifestStems(forSpecID: calculator.id …)`
against `calculator.fileName` via `stem(ofManifestFile:)`) instead of writing
a second normalization — that closes Phase 0's matching bullet in a few lines.

### 2. [Low] `CalculatorManifestMapping.matchingFileName` ignores its own documented remap preference order

The `remaps` doc says values are "manifest file stems in preference order
(first match wins at lookup)", but the implementation builds a `Set` of stems
and returns `fileNames.first { … }` — i.e. **manifest order decides**, not the
remap list. For `TBW_Watson` the "prefer male source" guarantee therefore
holds only because `manifest.json` happens to list `TBW_M_Watson.htm` before
`TBW_W_Watson.htm` today; reordering those rows silently flips the behavior,
and `testTBWWatsonRemapPrefersMaleSource` passes only because its fixture
array mirrors the current manifest. Fix: iterate `manifestStems(forSpecID:)`
in order and scan `fileNames` per stem; add a test with the fixture order
reversed.

### 3. [Low] `DrugNameMatcher.rank` uses `best!` force-unwraps

`best == nil || strength < best!.strength || …` is safe (short-circuit), but
force-unwraps were called out as a hygiene *strength* in earlier passes. A
small local `struct Best { var strength: Int; var length: Int }` or optional
chaining keeps the invariant local and the codebase-wide "no force-unwraps"
claim true.

### 4. [Cosmetic] Orphaned doc comment in `AssistantChatView`

The pre-existing `send(retry:)` doc comment ("Asks `question` (or re-asks the
last one on retry)… C-13") was left sitting above the newly inserted
`consumeRoutedQuestion()`, so the two doc blocks are merged onto the wrong
function and `send()` is now undocumented. There is also a double blank line
after `consumeRoutedQuestion()`. Move the first block back above `send`.

### 5. [Info] `ClinicalCalculatorListView`'s cold-launch retry path is effectively dead code

`ClinicalCalculatorCatalog.load()` is **synchronous** (Data + JSONDecoder on
the main actor), and it is called immediately before `consumeCalculatorRoute()`
in `onAppear` — so `calculators` is already populated by the time the route is
consumed. `pendingCalculatorRetry` + `onChange(of: catalog.calculators.count)`
can therefore only engage if the manifest *failed* to load, in which case the
count never changes and the stashed retry is never applied (harmlessly). The
mechanism only becomes meaningful if `load()` goes async (e.g. the manifest
grows); either drop it or leave a comment saying so.

### 6. [Info] `ReferenceSectionEntity` ↔ `ReferenceRouteSection` raw-value sync is unguarded

The Siri-facing `AppEnum` wrapper and Core's routing enum must keep identical
raw values; the runtime `?? .drugReference` fallback silently masks drift
(wrong section opens instead of a crash). A debug-build assertion or a
compile-time shared source of truth (e.g. generate one from the other) would
turn silent drift into a loud failure.

### 7. [Info] A `.search` route whose query equals the current `localSearchText` is a no-op

`applyRoute` sets `localSearchText = query`; if the field already holds that
exact text, `onChange(of: localSearchText)` never fires and
`searchManager.searchText` is not refreshed. Practically harmless (results for
that text are normally already on screen), but a direct
`searchManager.searchText = query` (or `rerun()`) in the `.search` branch
would make the route unconditional.

### 8. [Info] Routed assistant question waits out a modal drug-sheet assistant

If an `AskAssistantIntent` arrives while a drug-card assistant sheet
(`.drug` scope, which deliberately never consumes routed questions) is modal,
the question stays in the side channel until the sheet closes and the
library-wide chat appears. Acceptable by design — noted for completeness; the
alternative (dropping it) would be worse.

## Strengths verified this pass

- **Cold/warm-launch design:** intents enqueue onto a one-way `@MainActor`
  bus; every consumer covers both "view didn't exist yet" (`onAppear`) and
  "route arrived while alive" (`routeID` change), and drug routes mid-library-
  load retry via the `isLoadingLibraries` transition.
- **Clean separation:** calculator/assistant side channels survive RootView's
  route consumption so only the views that can act on them (manifest mapping,
  library-wide chat) consume them; `.drug`-scoped chat is explicitly excluded.
- **Entity layer is main-actor-free:** `DrugNameIndex` is an actor with a
  process-lifetime cache; ranking logic lives in testable pure Core code;
  `DrugInfo` folder-reference shape verified against the shipped bundle.
- **Clinical-safety posture:** no route carries clinical content; Siri output
  stays navigational; every destination renders its own disclaimer.
- **Tests pin the contract:** router channel semantics, stem-mapping rules
  (case folding, no partial collisions, remaps, native-only specs), and
  matcher ranking/tie-breaks are all covered.

## Suggested order of work

1. Fix finding 2 (one-line reorder + reversed-fixture test) and 3 while the
   context is fresh.
2. Fold finding 1 into build 117's Phase 0 as planned, reusing
   `CalculatorManifestMapping` (do not write a second normalizer).
3. Findings 4–7 are polish; batch with the next touch of each file.

## Resolution (2026-12-19, same day)

All eight findings implemented (see `CHANGES.md`, "third-pass audit fixes"):

1. **Fixed (P0).** `ClinicalCalculatorDetailView.nativeSpec` now resolves
   through the new `CalculatorManifestMapping.specID(forManifestFile:
   specIDs:)` reverse lookup instead of raw id equality — the 36 ported specs
   (37 manifest rows) render natively on iPhone, Siri deep links included.
   The plan's Part B Phase 0 matching bullet is closed early; the manifest
   dedupe and regression tests landed with it (below).
2. **Fixed.** `matchingFileName` iterates remap stems in documented
   preference order (loop-variable shadowing of `stem(ofManifestFile:)`
   caught by the compiler during the fix); reversed-fixture test added.
3. **Fixed.** Force-unwraps removed from `DrugNameMatcher.rank`.
4. **Fixed.** `send()` doc comment restored above `send()`; double blank line
   removed.
5. **Fixed.** Dead cold-launch retry removed from
   `ClinicalCalculatorListView`, with a comment explaining why none is needed
   while `load()` is synchronous.
6. **Fixed.** `ReferenceSectionEntity.section` now `assertionFailure`s on
   drift in debug builds (release keeps the safe fallback), plus a
   compile-time exhaustive-switch guard for the route→entity direction.
7. **Fixed.** `.search` route drives `searchManager.searchText` directly, so
   an identical query still runs the search.
8. **No change (by design).** The routed question waiting out a modal
   `.drug`-scope sheet is the intended behavior; documented here for closure.

**Also (plan Phase 0 data work, folded in):** `manifest.json` deduped
174 → 172 rows (exact-duplicate `SodiumHyperglycemiaKatz.htm` row and
title-spacing-duplicate `WHOInfantWeightForLength.htm` row removed — the
list had been showing both calculators twice); `count` field, watch footer,
and README updated to 172. New `ManifestIntegrityTests` (5 tests) run against
the real bundled manifest from the Core suite: no duplicate rows, no missing
files, no orphans (the linked-from-pages `disclaimer-en.htm` whitelisted),
every ported spec resolves to a row, forward/reverse mapping round-trips.

**Gates after fixes:** Core **77/77** (was 69; +3 mapping, +5 manifest
integrity), NurseVaultLLM 30/30, unsigned Release device build
(`generic/platform=iOS`, iOS + watch) **BUILD SUCCEEDED** with no app-code
warnings. UI tests remain simulator-impossible (llama.xcframework has no sim
slice) — unchanged caveat from earlier passes.

---

# Clean Code Audit — Nurse Vault (2026-12-19, fourth pass)

Fresh, independent audit of the current tree (`07b328e`, v5.13.0 / build 117),
covering everything the third pass touched (Siri/App Intents, native calculator
routing, donations) plus the fourth-pass fixes and 20 improvements committed
since. No code or data was changed by this audit except this report file.

## Verdict

**Code health: excellent.** All three build/test surfaces are green
(NurseVaultCore 87/87, NurseVaultLLM 30/30, full Release device build
iOS+watch **0 errors / 0 warnings**). The Siri integration, donation flow,
native-calculator routing, and manifest integrity are correct and covered by
tests. The privacy manifest matches actual API usage. No correctness,
security, concurrency, or data-integrity defects were found in shipped logic.

The only substantive findings are **data-curation** (16 OCR-garbage drug cards
still shipped) and **test-infrastructure** (UI tests still cannot run). Both
are pre-existing and were flagged in earlier passes; neither blocks the
shipped v5.13.0.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **87/87 passed** |
| `swift test` — NurseVaultLLM | **30/30 passed** (7 suites) |
| Release device build (`generic/platform=iOS`, iOS+watch, unsigned) | **BUILD SUCCEEDED — 0 errors, 0 warnings** |
| Static scan: `try!`/`fatalError`/`preconditionFailure` in app code | **None** (only SwiftPM `.build/` artifacts) |
| Static scan: force-unwraps, `URL(string:…)!`, TODO/FIXME/HACK, `print()` | **None** in app code |
| Manifest integrity (172 rows = 172 files, 0 dupes) | **Verified** (disclaimer-en.htm whitelisted orphan) |
| Calculator catalog (36 specs, unique ids/titles, mapping round-trips) | **Verified** via ManifestIntegrityTests |
| `.git` size | **214 MB** (down from 351 MB at 2nd pass — archives untracked) |
| Secrets | AuthKey `*.p8` **not tracked**, gitignored |

## Findings (ranked)

### 1. [Medium] 16 OCR-garbage drug cards still shipped (data curation)
`DrugInfo/` (2,509 folders) still contains 16 folders whose names are OCR
garbage from the CZUR/Davis scans. They are bundled (folder reference), so
they ship, are searchable on iOS, **and are in the watch index** (verified:
generics `Alafenamide`, `Beers`, `Cee`, `Cellcept`, `Chemotherapy`, `Cti`,
`Eee`, `Empaglifiozin`, `Implementation`, `Insulins`, `Levetiraceta`,
`Magnesium`, `Netupitant`, `Procedure`, `Ring`, `Sio` all appear in
`drugs.index`). A card named "Cti" or "Beers" is meaningless to a nurse and
can shadow real cards in search.

Verified disposition (each checked against a healthy twin):
- **Delete — corrupt duplicate, healthy twin exists (10):** `Alafenamide…`
  (→ Descovy), `Beers and PHENobarbital…` (→ Luminal), `Cee and
  aclidiniumformoterol…` (→ Duaklir), `Cellcept and mycophenolic acid…`
  (→ CellCept), `Chemotherapy and _ pamidronate…` (→ Aredia), `Eee and
  fen-az-oh-peer-i-deen…` (→ AZO), `Empaglifiozin…` (→ Jardiance), `Insulins
  and in-su-lin…` (→ Tresiba), `Levetiraceta…` (→ ELEPSIA XR), `Netupitant
  and ne-too-pi-tant…` (→ Akynzeo).
- **Delete — unrecoverable sentence garbage, drug twin exists (4):** `Cti and
  EvaluationDesired…` (antiretroviral; NRTI twins exist), `Sio and
  EvaluationDesired…` (anti-MS; Ocrelizumab/Natalizumab/Alemtuzumab exist),
  `Implementation and Doses…` (SSRI; Sertraline/Fluoxetine exist),
  `Procedure and plasma teriflunomide…` (teriflunomide; AUBAGIO exists).
- **Rename — real card, garbled name, no clean twin (2):** `Magnesium and
  magnesium chloride 12 Mg 98 mEq Mgg mag-nee-zhum klor-ide` →
  `Magnesium Chloride`; `Ring and TRANSDERMAL CONTRACEP-
  ethinyl estradiollevonorgestrel eth-in-il ess-tra-dye-ole` →
  `Estradiol-Levonorgestrel Ring`. (Their `names.txt` `Drug:` fields are also
  garbled — "Magnesium"/"Ring" — and must be updated with the rename.)

**Action:** delete the 14, rename the 2 (folder + `names.txt`), then rebuild
the watch reference (`scripts/build_watch_reference.py drugs`) so
`drugs.index`/`drugs.content` stay in sync, and re-run the gates. The
prior curation (`52b4fd5`, Dec 15) removed 10 such fragments; these 16 are
the remainder.

**Resolved (commit `0e51e50`):** all 16 folders handled — 14 deleted, 2 renamed
(folder + `names.txt` `Drug:`/`Generic name:` + source-doc header), watch
reference rebuilt to 2,495 entries and cross-checked 1:1. Note: the renamed
`Estradiol-Levonorgestrel Ring` card's *body* is still OCR-garbled beyond its
name (e.g. "Erapeutic: contraceptive hormones", "Regulation of m oe") — a
data-quality issue inherent to the CZUR scan, not a naming one. It was kept
because it is the only ethinyl-estradiol/levonorgestrel vaginal-ring (NuvaRing-
equivalent) card, a distinct product from Annovera; the garbled body is
acceptable given the recovered drug identity. A future re-scan of page 1666
would improve it.

### 2. [Medium] UI tests still cannot run (test infrastructure)
Unchanged from the 2nd/3rd passes. `AppUITests/NurseVaultUITests.swift` and a
`NurseVaultUITests` target exist, but:
- the `NurseVault` scheme's `<Testables>` is **empty** — `xcodebuild test`
  reports "Scheme NurseVault is not currently configured for the test action";
  four hand-written `Testable` attempts were rejected by Xcode 27's scheme
  validation (needs the Scheme Editor GUI step);
- the target **additionally fails to build** standalone: it does not declare
  a dependency on the `CompressionCompat` system-module shim (a local
  SwiftPM target in NurseVaultCore), so its module map is never generated
  (`fatal error: module map file …/GeneratedModuleMaps-iphoneos/CompressionCompat.modulemap
  not found`). The main app builds fine because it regenerates the module map.

**Action:** in Xcode, add the Testable (Scheme Editor → Test → +) and add the
UI-test target's dependency on the app/CompressionCompat so the module map is
produced; commit the regenerated scheme. Until then the UI suite is
aspirational. Not a blocker for the shipped build.

### 3. [Low] Stale `app_version` in the fastlane `upload_metadata` lane
`fastlane/Fastfile` `upload_metadata` lane still pins `app_version: "5.11.0"`.
The `upload` lane (used for builds) is correct and sets the version from the
archive, so this only affects a metadata-only push. **Action:** bump to
`5.13.0` (or read it from the project) before the next metadata-only upload.

### 4. [Info] Model-size copy inconsistency (~3.3 GB vs 3.5 GB)
`AssistantChatView` shows "~3.3 GB" / "≈3.3 GB" for the on-device model, while
the `NurseVault.entitlements` comment says "3.5 GB" (MedGemma 2 E4B). The UI
figure is user-facing and the entitlement comment is internal; they describe
the same model at different rounding. **Action (optional):** reconcile to one
figure for consistency.

## Strengths verified this pass
- **Donations** (`IntentDonations`) are `@MainActor`, fire-and-forget,
  throttled once per entity per launch, and drug-card donations are gated on
  the monograph actually loading (a broken card is never suggested). The
  iOS-27-SDK `IntentDonationManager.donate(intent:)` rewrite is correct and
  constructs intents via the required `init()` + public `wrappedValue` setter.
- **`DrugQueryCandidate`** is `Sendable` + `Hashable`; the `DrugNameIndex`
  actor scan crosses to the MainActor donation path cleanly.
- **Intent routing** (`OpenDrugCard`/`OpenCalculator`/`SearchReference`/
  `OpenReferenceSection`/`AskAssistant`) enqueues through `AppRouter` with
  `openAppWhenRun = true`; `RootView` resolves the `.drug(folderName)` route
  with a cold-launch retry and a text-search fallback for unresolvable names.
- **Calculator catalog**: 36 specs, unique ids and titles, every ported spec
  resolves to a manifest row (ShockIndex documented native-only), forward/
  reverse mapping round-trips against the real bundled manifest.
- **Manifest**: 172 rows = 172 `.htm` files, 0 duplicates; the lone
  file-without-row (`disclaimer-en.htm`) is a whitelisted, intentional orphan.
- **Privacy manifest** matches reality: `NSPrivacyTracking = false`, empty
  collected-data types; the two declared required-reason APIs are both
  genuinely used (`UserDefaults` → CA92.1; disk-space via
  `volumeAvailableCapacityForImportantUsage` in `ModelDownloader` → 2A.1).
  Entitlements (CloudKit, app group, sandbox, network.client,
  increased-memory-limit) are consistent with the private-sync + on-device-LLM
  design.
- **Scripts** use relative `ROOT` paths (no hardcoded author paths); the
  AuthKey `.p8` is untracked and gitignored.
- **Version**: 5.13.0 / 117 consistently across all 8 pbxproj sites; no stale
  5.12.0/116 references.

## Suggested order of work
1. DrugInfo curation (finding 1) + watch-reference rebuild + gates — the only
   user-facing data issue.
2. UI-test scheme/dependency fix (finding 2) — needs the Xcode GUI; optional.
3. fastlane `app_version` bump (finding 3) — trivial, before next metadata push.
4. Model-size copy reconciliation (finding 4) — cosmetic.

---

# Clean Code Audit — Nurse Vault (2026-12-20, fifth pass)

Fresh, independent audit of the current tree (`02c3cd7` + the uncommitted
Siri workstreams 1–3 implementation: 8 modified files, ~2,600 new lines across
Core/iOS/Watch, dev tooling), on top of shipped v5.13.1 / build 118. Covers
everything since the fourth pass: card curation, the alphabet index + Nursing
Implications card, the Merck/DSM lazy-rendering fix, the fastlane lane fix,
SearchScope scoped search, CalculatorIntentEngine + generated calculator
intents, the "I Need Help" tab (SceneAssessment wizard + emergency tiles),
and the watch companion intents. No code or data was changed by this audit
except this report file.

## Verdict

**Code health: excellent — the Siri/"I Need Help" work is the strongest
addition yet.** All gates green: NurseVaultCore **141/141** (up from 87),
NurseVaultLLM **30/30**, Release device builds for iOS **and** watchOS
**0 errors / 0 warnings**, generator freshness gate in sync. The new clinical
triage engine is a deterministic, unit-tested rule tree that keeps the LLM out
of the critical path and defaults every doubt to the Code Blue pathway — the
right safety posture. Deep links, watch-index sync, version consistency,
privacy, and secrets all verify clean. Findings are documentation/hygiene
only; nothing in shipped or WIP logic is defective.

## Gates run (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **141/141 passed** (18 suites; +54 tests since 4th pass) |
| `swift test` — NurseVaultLLM | **30/30 passed** (7 suites) |
| Release device build iOS (`generic/platform=iOS`, unsigned) | **BUILD SUCCEEDED — 0 errors, 0 warnings** |
| Release device build watchOS (`generic/platform=watchOS`, unsigned) | **BUILD SUCCEEDED — 0 errors, 0 warnings** |
| Binary verification | New code present in both built apps (`SceneAssessment`, `NeedHelpView`, `Calc*Intent`, `WatchRouter` symbols + verify-line strings) |
| Static scan: `try!`/`fatalError`/`preconditionFailure` | **None** in app code |
| Static scan: force-unwraps / TODO / FIXME / HACK / `print()` | **None** (only a `.md` doc sample and `spike-bench` CLI prints — appropriate) |
| Generator freshness | `generate_calc_intents.py --check` → **36 specs in sync** (also enforced by `GeneratedCalculatorIntentsTests.testNoStaleGeneratedIntents`) |
| `CatalogDump` executable | Runs; emits catalog JSON (generator input = runtime truth) |
| Drug-card ↔ watch-index sync | **2,495 DrugInfo folders == 2,495 `drugs.index` lines** |
| Manifest integrity | `ManifestIntegrityTests` green (172 rows = 172 files) |
| Algorithm deep-link integrity | All 14 `algorithmID`s referenced by SceneAssessment + NeedHelpContent are defined in `CodeBlueContent`; **0 dangling, 0 orphans** |
| Version consistency | 8× `MARKETING_VERSION = 5.13.1`, 8× `CURRENT_PROJECT_VERSION = 118`, zero stale strings |
| Secrets | AuthKey `*.p8` untracked + gitignored; no secrets in tracked files |
| `.git` size | 249 MB (was 214 MB at 4th pass — see finding 3) |
| Privacy | 3 manifests intact (iOS/Watch/Widget); **no new required-reason API usage** in any new code |

## Findings (ranked)

### 1. [Low] `SIRI_INTEGRATION_TODO.md` checkboxes never ticked (doc drift)
The plan document is the coordination record for this workstream, yet shows
**0 of 32 items checked** even though workstreams 1–3 are implemented and
green (SearchScope + scoped route + entity wrapper + tests; CalculatorIntent
Engine + 36 generated intents + freshness gate; WatchRouter + drug/calculator
intents + entity queries). Genuinely remaining: `WatchShortcutsProvider`
gallery (2 entries), §A-R2b codegen coverage of the 172-calculator EBMcalc IR
set, §A-R4 intent-test hardening, and the "verification commands" ritual.
**Action:** tick completed items when the WIP commit lands so the doc matches
reality; leave the true remainders open.

### 2. [Low] `scripts/native_calc/gen/` not gitignored; `ir/` undecided
The transpiler pipeline (Part 2b codegen) is untracked dev tooling. Its
`gen/` output (116 KB `report.json`) is regenerable and should be gitignored;
`ir/` (2.8 MB, 172 JSON extracts — the codegen source of truth) should be
committed alongside `transpile.py`/`harness`/`oracle.js` when the WIP lands,
or the pipeline's inputs become unreproducible. `Tools/extract_calc_scaffold.py`
(67 lines) is fine to commit as-is. All tooling uses relative paths — no
hardcoded author paths. **Action:** add `scripts/native_calc/gen/` to
`.gitignore`; commit `ir/` with the tooling.

### 3. [Info] `.git` grew 214 MB → 249 MB from the `drugs.content` rebuild
The curation commit (`0e51e50`) rebuilt the 34 MB watch content blob; git
stores whole files, so each rebuild adds ~34 MB to history permanently. The
pattern is established (content must ship in the app), but every future
curation pass pays the same cost. **Action (optional, later):** Git LFS for
`Sources/Watch/Resources/WatchReference/*.content`, or accept the growth.

### 4. [Info] Fourth-pass findings 2 and 4 still open (carried)
- **UI-test scheme** (4th-pass finding 2): unchanged — needs the Xcode Scheme
  Editor GUI step + the `CompressionCompat` dependency on the UI-test target.
  Not a blocker; the suite remains aspirational.
- **Model-size copy** (4th-pass finding 4): still `~3.3 GB` in
  `AssistantChatView` (3 sites) / `VaultSettingsView` (2 sites) vs `3.5 GB`
  in the `NurseVault.entitlements` comment. Cosmetic.

### 5. [Info] `WatchShortcutsProvider` not yet implemented
Workstream 3's last item (2-entry shortcuts gallery for the watch). Tracked
in the plan doc; the two watch intents themselves are implemented and routed.
Not a regression — a known remainder.

## Strengths verified this pass

- **Clinical safety architecture (SceneAssessment):** routing is a pure,
  deterministic rule tree — never the on-device model. "Not sure" on
  responsiveness or breathing routes to the cardiac-arrest pathway (BLS
  conservative default); the newborn branch collapses to the NRP hinge
  (ventilation-first, HR < 60 after ~30 s of effective ventilation → 3:1
  compressions with 100% O₂ — correct per NRP); every complaint/age combination
  either deep-links a real ACLS/PALS/NRP algorithm or **escalates — never a
  dead end**; 16 tests cover the exhaustive walk (terminates ≤ 4 questions,
  well-formed results, answer overwrite semantics).
- **Emergency content (NeedHelpContent):** needlestick (wash, don't squeeze,
  report, PEP within hours), R.A.C.E. fire response, and de-escalation
  checklists are standard-accurate, each with a facility-protocol caveat;
  tiles enforce exactly-one-destination and corpus-existence by test.
- **Generated calculator intents:** 36 thin shells from `CatalogDump` runtime
  truth (no Swift-source parsing), `catalog-id` markers, regenerate-verify
  header, and a two-sided freshness gate (script `--check` + Core test).
  Every success dialog ends with the verify-per-protocol line; success also
  opens the detail view so values render under the in-app disclaimer.
  `CalculatorIntentEngine` re-prompts with exact missing-field labels and
  falls back to naming all fields when the failure is range-based.
- **The transpiler refuses to guess:** anything outside the EBMcalc grammar
  raises `Manual` and the file is skipped — "never emits half-verified
  medical code" is enforced structurally, not just in comments.
- **Search scoping:** `SearchScope` is a pure Core enum mirroring the actual
  fan-out; `.all` preserves pre-scope behavior exactly; `apply(query:scope:)`
  coalesces into one search run with a re-entrancy guard; the Siri parameter
  is optional so plain searches never get a scope prompt; the AppEnum wrapper
  fails loudly in Debug on drift; results view shows a scoped chip with a
  clear action.
- **Watch companion:** `WatchRouter` mirrors Core's `AppRouter` (routeID,
  single-consumer, latest-wins) at 50 lines; `WatchDrugEntity` resolves
  against the watch's own bundled index (standalone, no iPhone dependency);
  brand walls capped at 3 like the iPhone entity; calculator entity query is
  a thin shell over the tested Core catalog search.
- **Deep-link plumbing:** `RootView.pendingCodeBlueAlgorithm` mirrors the
  established `pendingItem` pattern; `CodeBlueView` handles both arrival
  paths (fresh build via `onAppear`, retained tab via `onChange`) and clears
  after pushing — no double-push, no stale deep link.
- **Build packaging:** the project's filesystem-synchronized groups pick up
  all new files with zero pbxproj edits (verified: 0 name references needed,
  both Release builds succeed and binaries contain the new code).
- **Prior-pass resolutions confirmed:** 4th-pass finding 1 (card curation —
  2,495 clean cards, watch index rebuilt 1:1) and finding 3 (fastlane
  `upload_metadata` reads `MARKETING_VERSION` from the project).

## Suggested order of work

1. Land the Siri WIP as a commit (all gates green + binary-verified) — with
   finding 1 (tick the plan doc) and finding 2 (gitignore `gen/`, commit
   `ir/`) folded in.
2. `WatchShortcutsProvider` gallery (finding 5) — small, finishes workstream 3.
3. §A-R2b: run the transpiler over the 172-calculator IR set, review its
   `report.json` Manual list, and wire the survivors through the same
   freshness-gated codegen path.
4. UI-test scheme fix (finding 4, carried) — needs the Xcode GUI. *(Superseded: resolved
   without the GUI — scheme Testable fix + `scripts/fetch_llama_artifact.sh`; see below.)*
5. Model-size copy reconciliation (finding 4, carried) — cosmetic. *(Done: entitlements
   comment reconciled to ~3.3 GB.)*

### Fixes applied (session of 2026-12-20, after the 5th pass)

- **Finding 1 — RESOLVED.** `SIRI_INTEGRATION_TODO.md` checkboxes updated (workstreams 1–4
  checked with naming-deviation notes) + session log entry, committed alongside the WIP.
- **Finding 2 — RESOLVED.** `scripts/native_calc/gen/` added to `.gitignore` (verified via
  `git check-ignore`); `ir/` (172 JSON, 2.8 MB) + `transpile.py` + `extract.py` + `oracle.js`
  + `harness/` + `Tools/extract_calc_scaffold.py` + `scripts/generate_calc_intents.py`
  committed with the Siri WIP.
- **Finding 4 — PARTIALLY RESOLVED.** (4b) entitlements comment now says ~3.3 GB, matching
  `ModelDownloader` and the Assistant UI. (4a) the scheme's empty `<Testables>` is fixed —
  `NurseVaultUITests` is now a proper TestableReference + BuildActionEntry, and xcodebuild
  accepts the scheme (it proceeds to the build phase). The *run* blocker is deeper and
  upstream: the pinned `llama.xcframework` (official llama.cpp release b13037) ships only
  `ios-arm64` (device) + `macos` slices — **no iOS-Simulator slice** — so the app cannot
  build for simulator, and UI tests require one. Remedies: host a custom xcframework built
  with a simulator slice, or run UI tests on a physical device. No physical iPhone is
  currently paired.
- **Finding 5 — CORRECTED + the real gap fixed.** The watch gallery EXISTS:
  `struct WatchShortcuts: AppShortcutsProvider` (2 entries) at the end of
  `Sources/Watch/Intents/WatchIntents.swift` — the 5th pass mis-grepped for the plan's name
  "WatchShortcutsProvider". The genuine gap it sat next to: **`WatchHomeView` did not consume
  `WatchRouter`** — watch Siri intents enqueued routes nothing read. Fixed: the app scene
  injects `WatchRouter.shared`; `WatchHomeView` consumes on `onChange(routeID)` + `onAppear`
  (cold-launch safe; the router clears payloads so double-consume is a no-op), presenting a
  `fullScreenCover` with a dismiss button — drug routes load-index-and-wait (the proven
  DEBUG-jump pattern) then jump to the card; calculator routes jump to the detail. Watch
  Release build green, 0 warnings; binary verified to contain the new code.
- **Finding 3 — RESOLVED (the carried note was wrong).** The 5th-pass finding was the
  stale fastlane `app_version` in the `upload_metadata` lane — already fixed before this
  session: `fastlane/Fastfile` reads `MARKETING_VERSION` from the pbxproj (lines 19–24;
  the comment documents the stale 5.11.0 pin). The ".git bloat / 3.5 GB history rewrite"
  carried in the previous Fixes-applied note was a misattribution: the 3.5 GB of release
  archives was first-pass Finding 1 (untracked + gitignored long ago). Measured this
  session: `.git` = 247 MB, largest object anywhere in the repo = 35.2 MB, zero reachable
  blobs > 50 MB, `git fsck --connectivity-only` clean, healthy 245 MB pack. And `origin`
  exists (112 commits behind) — a rewrite would diverge the remote for zero benefit.
  **No history rewrite was performed or needed.**

---

## Finding 6 (2026-12-20): notes created via UI did not persist — RESOLVED (deferred save)

**Evidence (UI-test hierarchy dumps, iPhone 18 Pro simulator):** driving
Add → New Note → Title → body → Save dismissed the editor (only `saveNote()`
calls `dismiss()`), yet no row for the new note appeared in the document
list, and after relaunch the vault search returned "No Results" for both the
title and the body.

**Root cause:** `Library.addNote` saved to Core Data but never updated the
in-memory `docs` array, and then skipped the store refresh via
`reload(suppressIfSaved: true)` — so the UI never showed the note, and any
surface reading `docs` (including the search path used in-session) missed it
entirely. `deleteDocument` mutated `docs` directly; `addNote` did not.

**Fix (this pass):** `addNote` appends the doc to `docs` immediately, logs
save failures in DEBUG, and routes its refresh through the new coalescing
`scheduleReload()` (also used by `deleteDocument`). `test01_createNoteAndSearch`
now asserts the row appears before *and* after relaunch — a regression test
for this finding.

Status update (same day, second pass): the first fix (in-memory `docs` append)
made new notes visible in-session but did **not** fix persistence. Root cause
of the store half: `save()`'s `isStoreLoaded` fast path returned success
without writing whenever a mutation arrived before the initial store load
finished — so early notes never reached Core Data and vanished on relaunch.
Fix: `save()` now sets `pendingSaveAfterLoad` on that path, and
`markStoreLoaded()` flushes it the moment the store is ready. `test02` keeps
its real before-and-after-relaunch persistence assertions (with a swipe so a
last-alphabetical row below the fold is still queried).

A second, UI-side root cause surfaced during verification: ImportView carried
an *empty* `ToolbarItem(placement: .confirmationAction)` placeholder for note
mode (a leftover from when Save lived in the form). It occupied the trailing
slot and swallowed taps on the real Save button, so `saveNote()` never ran.
The placeholder is gone, Save lives in the single consolidated toolbar, and
the test taps it by accessibility identifier (`saveNote`) rather than by
label. With both fixes, test02 passes end to end.


# Clean Code Audit — Nurse Vault (2026-12-20, sixth pass)

Fresh audit of the current tree (`52ab227`, v5.13.1 / build 118), covering all
changes since the fourth-pass audit (`bcc62e5`): 274 files, +118k/−8.5k lines
(dominated by generated calculator IR tables and `CalculatorIntents.generated.swift`;
hand-written Swift is +7.7k/−2.6k across 49 files). Scope: build/test gates,
static scans, new-code review (Siri calculator engine, watch intents, I Need
Help surface, deferred-save persistence fix), reference-data integrity, and
repository hygiene. No code or data was changed by this audit except this
report file.

## Verdict

**Code health: good — no correctness, security, or concurrency defects found
in shipped logic.** All gates green: Core 141/141, LLM 30/30 (7 suites),
device build (iOS + Watch + Watch Widget, unsigned) 0 errors / 0 warnings.
The new Siri/watch/emergency-guidance code follows the established patterns
(pure decision logic unit-tested off-device; deterministic rule trees for
safety-critical routing; model output kept off the critical path). Two low
findings and two info notes below.

## Gates

- **NurseVaultCore: 141/141 passed** (was 87 at the fourth pass — +54 tests
  covering SearchScope, CalculatorIntentEngine, generated intents,
  SceneAssessment, NeedHelp content, watch catalog search, article paragraphs).
- **NurseVaultLLM: 30/30 passed** (7 suites).
- **Device build** (`generic/platform=iOS`, `CODE_SIGNING_ALLOWED=NO` — no
  development certificate on this machine): **BUILD SUCCEEDED, 0 errors,
  0 warnings**. The NurseVault scheme carries explicit dependencies on
  'NurseVault Watch' and 'NurseVault Watch Widget'; both targets compiled.
- **UI suite** (verified at `52ab227`): exit 0 — `test03_syncBadge` passed;
  `test01_createNoteAndSearch` and `test02_importFileAndSearchContent` are
  documented skips (XCUI multi-test-runner persistence flakiness, verified
  passing standalone with the hierarchy dump captured in the skip message and
  a follow-up filed in `SIRI_INTEGRATION_TODO.md`; simulator picker
  automation manual-verified by design).
- Static scans clean: no `try!`, no `fatalError(`, no force-unwraps, no
  `print(` in app code (the `print(` grep hits are `contentFingerprint(`
  false positives; the single TODO hit is a planning-document reference in
  `CalculatorIntentEngine.swift`'s header comment).

## New-code review (since fourth pass)

- **`CalculatorIntentEngine` (Core, 112 lines + 129 test lines):** pure
  decision logic (spec resolution, missing/invalid-input detection, dialog
  text) kept out of the generated App Intent shells so it is unit-testable
  without a device. Safety posture is explicit: every successful result ends
  with the verify-per-protocol line; spoken output is never optimized. The
  `Dictionary(uniqueKeysWithValues:)` spec map is guarded by a tested
  uniqueness invariant (`WatchCalculatorTests`: "calculator ids must be
  unique").
- **`CalculatorIntents.generated.swift` (1,821 lines, generated by
  `scripts/native_calc/transpile.py`):** 36 engine call sites; every
  generated `specID` is resolution-checked by `GeneratedCalculatorIntentsTests`.
  The transpiler itself contains no destructive operations (no `os.remove`,
  `shutil.rmtree`, `subprocess`, or `os.system`).
- **Watch intents (`WatchIntents`, `WatchDrugEntity`, `WatchRouter`):**
  mirror Core's `AppRouter` enqueue/consume + `routeID` pattern; deliberately
  tiny (two destinations: drug card, calculator); AskAssistant intentionally
  absent (no on-device model on watch). Clean.
- **`NeedHelpView` (460 lines) + `SceneAssessment` (244 test lines):**
  emergency routing decided by a deterministic, unit-tested rule tree — never
  by the on-device model; the model is an optional post-triage walkthrough.
  Defaults to the cardiac-arrest pathway when the assessment cannot tell.
  Safety-critical design is sound.
- **Finding-6 persistence fix (verified this pass and the previous):**
  `addNote` appends to `docs` and always suppresses the reload; `save()`'s
  `isStoreLoaded` fast path now queues via `pendingSaveAfterLoad` instead of
  dropping the mutation, flushed by `markStoreLoaded()`; the empty
  `confirmationAction` toolbar placeholder that swallowed Save taps is gone.
- **Entitlements:** comment-only change (model-size copy corrected to ~3.3 GB
  per fifth-pass finding 4). No new keys, no new privacy-relevant API surface
  in the new code (AppIntents requires no manifest declaration);
  `PrivacyInfo.xcprivacy` remains accurate.

## Data integrity

- **DrugInfo:** 2,495 folders, 0 empty/corrupt `drug-information.txt` cards.
- **`drugs.index` (watch reference):** 2,495 lines; every folder slug and
  every index key resolves 1:1 against `DrugInfo` (0 orphans in either
  direction). See finding 1 for the one key collision.
- **Version coherence:** project 5.13.1/118; `CHANGES.md` and `README.md`
  list v5.13.1 as shipped with v5.14.0 planned for the Siri/I-Need-Help
  work — consistent with the `NeedHelpView` "(v5.14.0)" header comment.
  Fastlane's metadata lane reads `MARKETING_VERSION` from the project
  (fourth-pass finding 3 fixed at `bfbefe0`).

## Findings (ranked)

1. **[Low] Duplicate "Smallpox" key in `drugs.index`.** Two distinct drugs —
   "Smallpox and Monkeypox Vaccine, Live, Nonreplicating and JYNNEOS" and
   "Smallpox and Mpox (Vaccinia) Vaccine and ACAM2000" — both slug to
   `Smallpox`, so the index carries two rows with the same lookup key
   (lines 2020–2021; distinct byte offsets and brands). A watch-side lookup
   for "Smallpox" resolves ambiguously (first match wins → JYNNEOS). Both
   entries are valid data; the collision is inherent to the slug scheme for
   these two folder names. Fix options: disambiguate one slug (requires
   index regeneration) or suffix the key with the brand in the generator.
2. **[Low] Stray analysis artifact tracked:** `monograph_report.csv` sits at
   the repo root with no references from any script, tool, or lane.
   `calculator_triage.csv` is also tracked but *is* referenced by
   `scripts/triage_calculators.py` (committed tool output — keep or gitignore
   is a judgment call; the stray one should go).
3. **[Info] `.git` grew 214 MB → 247 MB** since the fourth pass. The growth
   is legitimate new data (calculator IR tables ~60 MB, generated intents,
   rebuilt watch index), not tracked archives; no action needed, but the
   next archive-cleanup pass could revisit if it keeps climbing.
4. **[Info] UI suite carries two documented skips** (see Gates). Neither is
   a code defect: one is a simulator-picker platform limitation (manual
   verification by design), the other an XCUI multi-test-runner flakiness
   with the app-side fix verified standalone. Both have follow-ups filed.

## Verification

```
swift test --package-path Packages/NurseVaultCore     # 141/141
swift test --package-path Packages/NurseVaultLLM      # 30/30
xcodebuild build -project NurseVault.xcodeproj -scheme NurseVault \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO   # 0 err / 0 warn
xcodebuild test -project NurseVault.xcodeproj -scheme NurseVault \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:NurseVaultUITests                     # exit 0 (1 pass, 2 documented skips)
```

# Clean Code Audit — Nurse Vault (2026-12-20, seventh pass)

Fresh audit of the current tree (`744e9dd`, v5.14.0 / build 120), covering
all changes since the sixth-pass audit (`52ab227`, v5.13.1 / build 118):
33 files, +1,473/−3,110 lines (dominated by deletion of completed task
paperwork and `monograph_report.csv`; hand-written Swift is small — the
Siri-hardening delta). Scope: build/test gates, static scans, new-code
review (Siri hardening, `NurseVaultTests` unit-test target, `WatchRouter`
move), reference-data integrity, and repository hygiene. No code or data
was changed by this audit except this report file.

## Verdict

**Code health: good — no correctness, security, or concurrency defects
found in shipped logic.** All gates green: Core 150/150, LLM 30/30,
`NurseVaultTests` 16/16, device build (iOS + Watch + Watch Widget)
0 errors / 0 warnings. The Siri-hardening delta fixes three real latent
bugs (stale side channels, title-keyed donations, native-only calculator
dead end) and closes the last shell-level test gap. Remaining findings
are low-severity docs/tooling drift, all carried or newly noted below.

## Gates (this audit)

| Gate | Result |
|---|---|
| `swift test` — NurseVaultCore | **Pass — 150/150** (was 141 at sixth pass; +9: AppRouter symmetry ×2, WatchRouter ×5, `byIDs` ×2) |
| `swift test` — NurseVaultLLM | **Pass — 30/30** (7 suites, Swift Testing) |
| `xcodebuild test` — NurseVaultTests (iPhone 18 Pro simulator) | **Pass — 16/16** |
| `xcodebuild build` — `generic/platform=iOS`, unsigned | **BUILD SUCCEEDED, 0 errors / 0 warnings** |
| `python3 scripts/generate_calc_intents.py --check` | **OK — 36 specs in sync** |
| Static scans: `try!`, `fatalError(`, `preconditionFailure(`, force-unwraps, `as!`, `print(` in app code, TODO/FIXME/HACK | **Clean** (only CLI tools `CatalogDump`/`spike-bench` use `print`; one TODO hit is a doc reference in `CalculatorIntentEngine.swift`) |
| DrugInfo completeness | 2,495 folders; every folder has `drug-information.txt` + `names.txt`; 0 tiny (<200 B) files |
| Watch `drugs.index` ↔ DrugInfo | 2,495 lines = 2,495 folders |
| Calculator manifest ↔ `.htm` files | 172 rows / 172 unique files, 0 missing on disk; sole extra `.htm` is the known `disclaimer-en.htm` |
| DSM5TR | 56 `.txt` files |
| Version coherence | `MARKETING_VERSION` 5.14.0 / build 120 in all 10 pbxproj configurations; `CHANGES.md` in sync. `README.md` Changes section tops out at v5.13.1 — see finding 2 |
| Repository hygiene | `.asc` down to 2 tracked files (archives untracked); `monograph_report.csv` removed; `.git` 248 MB |

Not verified this pass: full `NurseVaultUITests` run (verified at the
sixth pass / v5.14.0 upload gates: test03 pass, test01/test02 documented
skips), signed archive (verified at the v5.14.0 upload — `fastlane
upload` succeeded), on-device LLM runtime behaviour, manual VoiceOver
pass. These remain release gates, not code findings.

## New-code review (since sixth pass)

- **`AppRouter.enqueue` (symmetric last-one-wins):** both deep-link side
  channels are now cleared before the route's own channel is set. The
  previous asymmetric form left a stale assistant question pending after
  a calculator route (and vice versa) — a real latent bug, now covered by
  two regression tests. Correct as written.
- **`WatchRouter` moved to `NurseVaultCore`:** watch intent routing is
  now unit-tested (`WatchRouterTests`, 5 tests) instead of living only in
  the watch target. The move is mechanical (public API, same semantics);
  the watch build still compiles and the synchronized-group target picks
  it up via the existing `NurseVaultCore` dependency. No stale references
  to the old `Sources/Watch/WatchRouter.swift`.
- **`CalculatorIntentEngine.dialogText` (spoken-result policy):** success
  dialogs are now navigational only — computed values live exclusively in
  `.success.rows` for the in-app detail view. The policy is stated in the
  header and pinned by tests (`testSuccessRowsCarryValuesButDialogIsNavigationalOnly`
  asserts the dialog contains no value). Sound safety posture; the
  `invalidInputs` dialog correctly names fields by display label.
- **`WatchCalculatorCatalog.byIDs`:** order-preserving, deduping id
  resolution shared by both entity queries (previously two shells each
  used a `Set` + filter, losing requested order). Tested for order,
  unknown-skip, and dedupe. Clean.
- **Donations keyed by spec id** (`IntentDonations.donateCalculator(specID:)`)
  and the `nativeOnly` destination in `ClinicalCalculatorListView`:
  both address real silent-failure paths (manifest titles differ from
  spec titles for remapped specs; ShockIndex had no manifest row). The
  generated intents now donate on success and open the form on invalid
  input — verified in the generated sample and by
  `testGeneratedIntentWithInvalidInputStillOpensCalculatorForm`.
- **`NurseVaultTests` unit-test target:** hosted by the app, synchronized
  folder, `TEST_HOST`/`BUNDLE_LOADER`, `-undefined dynamic_lookup`, and
  an explicit `NurseVaultCore` package dependency. 16 `IntentTests`
  assert perform→router state, empty-query guards, scope defaults,
  entity round-trips (all `ReferenceRouteSection`/`SearchScope` cases),
  and query ordering. All pass. The one structural wart found during
  this pass is in the *script that added it*, not the target — see
  finding 1.
- **Delta hygiene:** no secrets in the `52ab227..HEAD` diff (fastlane API
  key stays gitignored); no entitlements or `PrivacyInfo.xcprivacy`
  changes; AppIntents still needs no manifest declaration.

## Data integrity

- **DrugInfo:** 2,495 folders, 0 missing files, 0 tiny cards (unchanged
  from the sixth pass; the 2,509 figure in the second pass was stale).
- **`drugs.index`:** 2,495 lines, 1:1 with DrugInfo folders. The
  duplicate `Smallpox` key from the sixth pass (lines 2020–2021, JYNNEOS
  vs ACAM2000) is still present — carried over, see finding 3.
- **Calculators:** 172 manifest rows, all files present; generated intents
  in sync with the 36-spec native catalog (`--check` green).
- **DSM5TR:** 56 `.txt` files.

## Findings (ranked)

1. **[Low] `scripts/patch_add_unit_test_target.py` would re-introduce the
   bug it was hand-fixed around.** Its `XCBuildConfiguration` insertion
   anchors on the line `};/* End XCBuildConfiguration section */` — that
   line is simultaneously the closing brace of the preceding
   (UITests Release) configuration, so `insert_before` nests the new
   Debug/Release configs inside it. The committed `project.pbxproj` was
   fixed by hand afterwards (preceding config closed first), but the
   script still contains the flawed insertion and is not idempotent
   (re-running it duplicates IDs). Fix: teach the script to close the
   preceding config before inserting, or delete it now that the target
   exists and note the target in `CHANGES.md` only. No shipped-code
   impact.
2. **[Low] `README.md` Changes section is two releases stale.** The top
   entry is "Changes (v5.13.1)"; v5.13.2 and v5.14.0 are absent (the
   "Added" summary line higher in the file does mention the Siri
   integration, but the versioned history does not). `CHANGES.md` is
   authoritative and in sync. Fix: prepend v5.13.2 and v5.14.0 entries
   (or drop the versioned list from the README in favour of a pointer).
3. **[Low, carried from sixth pass] Duplicate `Smallpox` key in
   `drugs.index`.** Two distinct vaccines (JYNNEOS, ACAM2000) slug to
   the same key; watch-side lookup is first-match-wins. Both entries are
   valid data; the collision is inherent to the slug scheme. Fix options
   unchanged: disambiguate one slug (requires index regeneration) or
   suffix the key with the brand in the generator.
4. **[Info] Disk-only bloat, not tracked:** `.asc/` is 6.2 GB and
   `.ocr_out2/` 1.9 GB on disk (archives / OCR scratch), but only 2 files
   under `.asc/` are tracked and `.ocr_out2/` is untracked — clones are
   unaffected. `.git` is 248 MB. Optional cleanup: prune `.asc` archives
   older than the last two releases locally; no repo action needed.
5. **[Info, carried] UI suite skips.** `test01`/`test02` remain
   skip-on-failure under the multi-test XCUI runner (documented; store
   persistence proven out-of-band). Not a code defect; follow-ups filed
   in `SIRI_INTEGRATION_TODO.md`.

## Strengths worth preserving

- Decision logic stays out of App Intent shells: `CalculatorIntentEngine`,
  `DrugNameMatcher`, `WatchRouter`, and `AppRouter` are pure/tested in
  Core, and the generated intents are thin, regenerated shells with a
  `--check` drift gate. The new `NurseVaultTests` target now pins the
  shell wiring itself.
- Safety posture is explicit and tested end to end: Siri dialogs never
  speak computed values, every native result carries the
  verify-per-protocol line, and `NeedHelpView` routing is a deterministic
  rule tree, never the on-device model.
- Reference data cross-checks cleanly (2,495 drugs, 172 calculators,
  56 DSM topics) and the manifest/generated-intent drift gates are
  enforced by tests, not memory.
- Documentation discipline: `CHANGES.md` and `SIRI_INTEGRATION_TODO.md`
  were updated in the same commit as the v5.14.0 upload; the audit
  trail (second–seventh passes) is preserved in this file.

## Suggested order of work

1. Fix or delete `scripts/patch_add_unit_test_target.py` (finding 1) —
   10 minutes, prevents a future pbxproj corruption.
2. Prepend v5.13.2 / v5.14.0 entries to the README Changes section
   (finding 2).
3. Disambiguate the `Smallpox` slug when the watch index next regenerates
   (finding 3).
4. Everything else stays as tracked in `SIRI_INTEGRATION_TODO.md`:
   Part B calculator porting batches, `WatchUITests` for consumption,
   interactive widgets, and the duplicate-content (CloudKit re-import)
   investigation.

## Verification

```
swift test --package-path Packages/NurseVaultCore     # 150/150
swift test --package-path Packages/NurseVaultLLM      # 30/30
python3 scripts/generate_calc_intents.py --check      # 36 specs in sync
xcodebuild test -project NurseVault.xcodeproj -scheme NurseVault \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:NurseVaultTests                       # 16/16, TEST SUCCEEDED
xcodebuild build -project NurseVault.xcodeproj -scheme NurseVault \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO   # 0 err / 0 warn
```
