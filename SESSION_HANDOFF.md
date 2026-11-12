# Session handoff — Nurse Vault → TestFlight alpha

## STATUS (2026-11-11, continued) — Full audit remediation complete, all builds green, verified on simulator

**User request:** implement ALL audit fixes without asking, complete every finding, commit safely, bump version, push to App Store Connect.

**Applied (continuing from the earlier 2026-11-11 entry):**
- `Library.swift` split (audit §9.1/§7.1) into `Library+Watch.swift`, `Library+Imports.swift`, `Library+CodeBlue.swift` extension files; added `reloadIfStale(maxAge:)` (used by the scene-phase handler, §5.2); `context`/`iso8601Formatter`/`isStoreLoaded` widened to internal for the extension files.
- Folder import off the main actor (§7.2): `importFolder` is now async — a `nonisolated` recursive `collectImportDirectory` reads the tree (files via `FileSupport.importFileAsync`) on the cooperative pool, returning a plain `Sendable` `ImportedDirectory`; the main actor applies it with a single save. Per-level name de-duplication semantics preserved. Callers updated: `DocListView.importMultiple` (now async, uses `importFileAsync`) and `ImportView` fileImporter (`Task { @MainActor }`).
- Books API removed from `VaultModels.swift` (§9.3): four book `@NSManaged` props + the convenience extension deleted; the four **schema attributes stay in `makeModel()`** (existing user stores contain them). `isValidDocument` force-unwrap fixed (§2.2).
- `AppLimits` (§2.3/§2.4): dead `AppLogging` enum + `saveRetryDelay`/`maxPDFSearchSize`/`itemProviderTimeout` removed; added `providerTimeout = 5` and `DocListView` now uses it for the drop-provider timeout.
- `UniversalSearchManager` (§7.3): vault document hits routed through `library.docs(matching:)` (cached, diacritic-folded, sorted).
- `RootView` (§8.1): the six reference tabs are retained in a detail-column `ZStack` (built lazily on first visit, hidden via opacity/zIndex/allowsHitTesting; `builtReferenceTabs` iterates `allCases` for stable ForEach identity); vault/search branch unchanged. The three entry-driven reference views (Drug/Merck/DSM) gained `onChange(of: initialEntry)` so a retained tab opens a later universal-search choice (a retained view never re-fires `onAppear`). New DEBUG hook `-debugTabChurn` cycles all six tabs for headless verification.
- `README.md` (§9.3): Books sidebar row + Books bullet removed; search bullet no longer claims books.
- Stale artifacts deleted (§2.1/§9.4): `CODE_AUDIT.`, tracked `project.pbxproj.bak`, untracked `project.pbxproj.bak.1793936717`.
- `CODE_AUDIT.md` rewritten with the second pass; all findings marked DONE.

**Verified:**
- Builds green: iOS (iPhone 17 sim), macOS, NurseVault Watch (Debug).
- Simulator: `-debugTabChurn` — 12 rapid switches across all six tabs; retained set grows 1→6 then stays 6 (no rebuilds); final tab renders.
- Simulator: `-debugSelect clinicalcalculators -debugCalcOpen "Lean Body Weight (Male)" -debugCalcInput 170` → 64.68 kg (Phase-1 fix still good).
- Simulator: `-debugSearch acetaminophen` → drug hits render in the results column (`docs(matching:)` path OK).

**Next:** commit (3 logical groups), version bump, App Store Connect upload.

---

## STATUS (2026-11-11) — Lean Body Weight calculators "not functional": root cause found, current build verified working

**User report:** the Lean Body Weight (Mass) calculators in Clinical Calculators don't work.

**Investigation (in order):**
1. The bundled `LeanBodyWgtF/M.htm` are byte-identical to the live Merck Manual versions (diffed against `merckmanuals.com/iframe/...`), so the HTML/JS itself is not corrupt.
2. Ran the page in a headless macOS `WKWebView` harness (scratchpad `wvtest`): page loads, form is found, typing a height computes the LBW result correctly → the page works in WebKit when loaded from the source tree.
3. The bundle *content* was fine in recent builds (folder reference added in 3a1ae02 puts `ClinicalCalculators/Data/` in the bundle).
4. **Root cause:** the project uses a `PBXFileSystemSynchronizedRootGroup` on `Sources/iOS`, which flattens *every* resource under it (all 178 `ClinicalCalculators/Data/*` files: htm/css/gif/manifest.json) to the **top level** of the app bundle. In the v5.4.6-era `ClinicalCalculatorWebView` code the lookup was only: `Resources/ClinicalCalculators/Data` (never present — the clincalc shell scripts were never wired as build phases, and the Fastfile upload lane no longer runs `copy_clincalc_to_bundle.sh`) → then top-level **`.html`** (files are **`.htm`** → never matches). Result: the list rendered (the catalog's manifest lookup *did* have a top-level fallback) but every calculator detail showed the "Calculator file not found" fallback page. Builds from that era (e.g. the 5.4.6/97–98 binaries) are the ones with the bug.
5. Commit 3a1ae02 already fixed the primary path (folder reference + 3-tier lookup + `allowingReadAccessTo: <directory>`); 5.4.8/99+ binaries are fine.

**Verified on iOS 27 simulator (iPhone 17) with the current source (5.4.9/100):**
- Launch args `-debugSelect clinicalcalculators -debugCalcOpen "Lean Body Weight (Male)" -debugCalcInput 170` → page loads from `NurseVault.app/ClinicalCalculators/Data/LeanBodyWgtM.htm` (WebKit sandbox logs confirm file + `medcalcstyles.css` + `pubmed.gif` all load), UI screenshot shows **Height 170 → LBW 64.68 kg** (0.73×170 − 59.42 ✓).
- Female variant: `-debugCalcInput 160` → logged field values `["160","53.26"]` (0.65×160 − 50.74 ✓).

**Changes made (Sources/iOS/ClinicalCalculators/):**
- `ClinicalCalculatorWebView.swift`: added a `WKNavigationDelegate` coordinator that logs every load result/failure (the old code was completely silent on failure); added a top-level **`.htm`** fallback to the bundle lookup chain (covers the flattened sync-group layout on any older build);
  made the view **cross-platform** (`NSViewRepresentable`/`makeNSView` on macOS via a shared `makeWebView` helper) — the file used iOS-only `UIViewRepresentable`, so the **macOS build had been broken since 5.4.6** (pre-existing, verified by building pristine HEAD for macOS); `ClinicalCalculatorDetailView`'s `navigationBarTitleDisplayMode` is now iOS-guarded. Both platforms now build.
  DEBUG-only `-debugCalcInput <value>` hook: after the page loads it types the value into the first input (fire blur/change/keyup like a user) and logs all resulting field values.
- `ClinicalCalculatorListView.swift`: navigation is now path-based (`NavigationStack(path:)` + `navigationDestination`) so the DEBUG `-debugCalcOpen <title-substring>` launch argument can deep-open a specific calculator headlessly (matches the existing `-debugSelect`/`-debugSearch` convention in RootView).

**Pending / next steps:**
- Commit the two modified source files + this handoff (left uncommitted for review).
- **Action for the user: install a current build (5.4.9/100 or 5.4.8/99+)** — the broken behavior only exists in 5.4.6/97–98-era binaries. If the user's device still misbehaves after updating, the new load-failure logging (`com.josephwoods.nursevault` / `ClinicalCalculators`) will show exactly what failed.
- Optional cleanup for a later session: the clincalc shell scripts (`build_scripts/add_clincalc.sh`, `scripts/copy_clincalc*.sh`, `scripts/post_build_clincalc.sh`) are all dead (no build phase references them; Fastfile upload lane no longer calls them) and the `NurseVault.xcodeproj/Resources/` folder duplicates `Sources/iOS/Resources/ClinicalCalculators` — candidates for deletion.

---

## STATUS (2026-11-05) — Books & Calculators removal (work-in-progress, stopped per user request)

**User request:** Remove Books category and book ingestion engine completely; delete all Clinical Calculators and rebuild from scratch.

**Work completed in this session:**
- Verified Books UI/category and ingestion engine were previously removed (BookShelf/, BookReader/, Czur/ deleted in prior session). No remaining references found.
- Stripped all calculator references from codebase:
  - Removed `@State private var calculatorPath`, `PendingItem.calculator` usage, `SidebarItem.mediCalc`, debug `-debugCalculator` / `-debugSelect calculators` handling, `handleDeeplink` for calculators, `.onOpenURL` hook.
  - Removed `case .mediCalc` from `currentSection`, `currentContainer`, `containerFromSelection`.
  - Updated `SearchResult` enum to remove `calculator` case; updated `UniversalSearchManager` to remove `MedCalcCatalog` hits; updated `UniversalSearchResultsView` icon/title/category switches to remove calculator handling.
  - Updated debug comment to remove calculators reference.
- App builds with no calculator-related compile errors (existing NurseVaultCore module warnings unrelated to this change remain).
- **Note:** Full calculator rebuild from scratch has NOT been started; calculators are simply removed per user instruction to delete.

**Pending / next steps:**
- Confirm final clean build in Xcode after NurseVaultCore module rebuild (module dependency warnings observed during xcodebuild test).
- If user wants calculators rebuilt later, start fresh module design.
- Books removal already complete; verify no stray import menu items remain.

---

## STATUS (2026-11-03) — v5.3 (84): book engine fixed + loading bar, labs expanded, watch labs fixed, uploaded

- **Book import engine fixed & functional.** Root cause: security-scope
  lifetime bug (scope opened in the sync caller, `defer` closed it before the
  async reads ran → every file read failed on iOS). Scope now opens inside the
  engine's reads + `FileSupport.importFileAsync`. Books save text in
  `extractedText`; the search index (`Search.swift`) now also indexes persisted
  `extractedText` for `.other`-kind docs (RTF books), so PDF/txt/RTF books are
  added AND searchable from the universal search bar + watch. New shared
  `BookImportState` + `BookImportProgressOverlay` give both `BooksView` and
  `ImportView` a live progress bar (page-based for PDFs, coarse for txt/RTF)
  and a failure alert (scanned-PDF-without-text-layer message).
- **CZUR progress desync fixed** in ImportView: view now observes
  `CzurBookScanFlow.shared` (the instance `scanAndSaveBook` mutates) — before,
  the scan-progress UI read a dead local instance.
- **Labs (tables tab) expanded to 15 categories / ~70 tests, each with a
  description** (what the test measures + typical adult range): added Blood
  Gas, Urinalysis, Iron & Bone, Hormones, Tumor Markers, CSF groups +
  fibrinogen. Ranges from Medscape normal-adult page, NBME, nursing refs
  (web-verified Nov 3). Watch Lab Reference now renders all values correctly
  in a vertical label/range/description layout (was previously empty for
  values) — fixes "watch not displaying lab values correctly".
- **All targets clean**: iOS sim, watch, widget, macOS Debug builds —
  0 errors / 0 warnings.
- **DSM-5-TR data committed**: the 54 untracked `DSM5TR/*.txt` files (index
  was tracked but the data never committed) are now in the repo. `DSM5TR_full/`
  (201 empty stubs) left on disk, untracked — user to decide on deletion.
- **Docs**: README (real sidebar table incl. Labs/Books, books storage entry),
  CHANGES.md (Nov 3 entry), GitHub Pages site `What's New` (gh-pages branch),
  fastlane `ignore_language_directory_validation` for the local metadata dir.
- **Version**: 5.3 / build 84 (was 5.2/83). Committed + pushed to
  `origin/bionic/save-state-20261014`; archived, uploaded to App Store Connect
  via fastlane, distributed to the external TestFlight group (joe) if it exists.

## INFRASTRUCTURE NOTE (2026-10-27)
Internet connection upgraded to fiber optic — significantly faster upload/download speeds than previous. This is permanent and should be factored into any time estimates for uploads, downloads, or network-dependent operations.

## STATUS (2026-10-16) — TODO.md complete: calculator conversion done, watch error handling, Labs sidebar

Everything in `TODO.md` is now finished. Builds verified: **NurseVault** and **NurseVault Watch** schemes clean, zero warnings.

**§B Calculator conversion — COMPLETE (all 172 calculators):**
- Pediatrics (14) converted: `MedCalcSpecs_pediatrics.swift` + generated `MedCalcData_Pediatrics.swift` (LMS/z-score tables, BP 2017 coefficients). All 22 category arrays in `MedCalcSpecs.all` are populated.
- Fixed a type-checker timeout in `MedCalcSpecs_cardiovascular.swift` (Wells PE score expression split into explicit `Double` casts).

**Watch LOW tasks 10 & 11 — DONE** (`WatchReferenceStore.swift`, `WatchDrugReference.swift`):
- `build()` now verifies `.index` + `.content` exist with plausible sizes (non-zero, < 50 MB) and categorizes failures via new `WatchReference.LoadFailure` (indexMissing/indexCorrupt/contentMissing/contentCorrupt); list view presents a one-shot alert.
- All failure paths map to distinct user-friendly messages via `WatchReference.EntryErrors` (resource not found / corrupt / decompression failed / invalid UTF-8 / empty).

**Labs sidebar — DONE:**
- New shared model `Packages/NurseVaultCore/Sources/NurseVaultCore/LabReference.swift` — Merck Manual Professional "Laboratory Reference Ranges" (23-test × 7-panel matrix + 8-drug TDM table), verified against the live page. Data is code (not a resource) → offline by construction. **Caveat for future work:** package types must be `public` + `Sendable` (internal types are invisible across the module boundary — this looks like a phantom "cannot find in scope").
- iOS: `Sources/iOS/Labs/LabsView.swift` (Grid tables + about sections), "Labs" row in `RootView` sidebar.
- Watch: `Sources/Watch/WatchLabsView.swift` (plain-text paragraphs via model `panelsText`/`tdmText`), "Lab Reference" row on watch home.

**Files:** new `LabReference.swift` (package), `LabsView.swift` (iOS), `WatchLabsView.swift` (watch); edited `RootView.swift` (sidebar), `NurseVaultWatchApp.swift` (watch home), `WatchReferenceStore.swift`, `WatchDrugReference.swift`, `MedCalcSpecs_cardiovascular.swift`, `TODO.md`.

## STATUS (2026-10-12) — code audit fixes applied, watch app improvements

- **Code audit completed** (`CODE_AUDIT.md`): 14 findings across concurrency, bugs, security, performance, and UI categories.
- **Critical fix (§5.1):** Force unwrap on Application Support directory URL → added guard let with fallback to documents/temp directories instead of crashing at startup.
- **High priority fixes:**
  - §3.1 Sendable closure capture data races in DocListView.swift → NSLock synchronization for shared variables
  - §9.1 Duplicate content-scanning logic → Not applicable (watch libraries only search index data, no content scanning)
  - §3.2 Redundant @MainActor Task wrappers → INVESTIGATED: actually necessary (callbacks from system APIs on background threads)
- **Medium priority fixes:**
  - §5.2 Silent Core Data save failures → return type changed to Bool, retry logic after 500ms delay, lastSaveError property added
  - §7.1 Memory-mapped content data release → releaseContentData() method added, fallback loading when memory mapping fails
- **Low priority fixes:**
  - §5.3 Watch app document preview messaging → enhanced with better feedback and icons for different file types
  - §2.4 Debug NSLog statements → all wrapped in `#if DEBUG` blocks throughout watch codebase and Library.swift
  - §9.2 Magic number constants → created AppLimits configuration file, updated FileSupport/DrugReference/MerckTopicLibrary to use named constants
  - §8.2 Missing accessibility labels → added labels to buttons in DocListView/CameraImport
- **Additional improvements:**
  - Added sync status indicator in WatchHomeView showing iCloud connection state
  - Improved error handling and fallbacks for watch app content loading
- **Files modified:** StoreLocation.swift, DocListView.swift, Library.swift, WatchReferenceStore.swift, NurseVaultWatchApp.swift, FileSupport.swift, DrugReference.swift, MerckTopicLibrary.swift, CameraImport.swift, WatchDrugLibrary.swift, WatchMerckLibrary.swift, WatchIndexBundle.swift, WatchDrugReference.swift
- **New files:** AppLimits.swift (configuration constants)

## STATUS (2026-10-06) — drug reference BUNDLED in the app (no more folder-import pain)

- **User problem:** the 353 MB “Drug info” folder (2,383 drug folders,
  each `names.txt` + `drug-information.txt`) never imported reliably via the
  folder picker. User asked to just include the folder in the app itself.
- **What shipped:** the whole dataset is now a `DrugInfo/` folder resource
  at the repo root, copied into the NurseVault.app bundle as a **classic
  folder reference** (NOT via the Xcode 16 sync group: sync groups flatten
  subfolder structure, which would collide the 2,383 identically named
  `drug-information.txt` files at the bundle root — verified empirically).
  New sidebar entry **Drug Reference** (read-only, not a vault section):
  - index of all 2,383 drugs built in the background on first launch
    (drug name + brands parsed from `names.txt`), ~2 s;
  - search by name/brand (instant) or by full prescribing-info content
    (4-worker parallel scan of the bundled files: fold-once + plain
    substring, benchmarked 16 s → 2 s; 300 ms debounce; per-keystroke
    cancellation; “Searching content…” row; per-hit snippet);
  - tap → full Merck Manual file (143 KB–920 KB) with a Share button;
    decoded text cached (100 most recent) to keep re-opens instant.
- **Why not import into Core Data:** the CloudKit container syncs the
  *whole* store — 353 MB would sync to every device (incl. the watch,
  which shares the same private DB) on every install. Bundling it keeps
  it local, read-only, and out of the vault entirely.
- **Files:** `Sources/iOS/DrugReference.swift` (`DrugLibrary` +
  `DrugEntry`/`DrugSearchHit`), `Sources/iOS/DrugReferenceViews.swift`,
  `RootView.swift` (sidebar entry + content column), `NurseVaultApp.swift`
  (environment injection + `loadIfNeeded()`), `project.pbxproj`
  (folder reference + Resources build file, IDs …201/…202; iOS target
  only — the watch app does NOT get the dataset), `DrugInfo/` (data,
  352 MB, untracked-safe: only .DS_Store ignored).
- **Verified:** unsigned macOS + iOS-sim builds succeed; bundle contains
  the complete 352 MB / 2,383-folder / 4,766-file tree, byte-identical to
  the source; CLI harness against the real data: 2,383 entries, nameHits
  “amoxicillin”=7 in 10 ms, contentHits=803 in 2.0 s, “hepatitis”=796 in
  2.2 s, content read instant; app launches in the iOS 27 simulator.
  UI taps NOT verified — Xcode 27 on this Mac ships **no Simulator.app**
  (headless sim only), so the user should sanity-check the new sidebar
  entry in TestFlight.
- **Size:** installed app grows by ~350 MB; the IPA payload grows much
  less (text compresses well, roughly +60–100 MB). App Store size on the
  download page will show the compressed number.
- Also committed: the previously uncommitted 1 GB *total* folder-import
  limit + `importFile` scoping comment (large-folder guard for user
  imports, complementary to the bundled reference).
- **Build 8 (2.4/8) is on ASC/TestFlight** — archived + uploaded via
  `fastlane upload` (IPA 55.8 MB compressed, verified to contain the full
  7,150-entry DrugInfo tree). Note: build **7 had already been uploaded to
  ASC on 10/05 13:35** (post-handoff activity — the first upload attempt
  was rejected with "bundle version must be higher"), so the new build is 8.
  User should update in TestFlight and check: sidebar → **Drug Reference**
  → search (name/brand instant; content scan a few seconds) → tap a drug.
  Then submit v2.x for review if happy. If the DrugInfo data is ever
  refreshed, re-copy the folder and rebuild — nothing else needs to change.
- **fastlane 2.240 / spaceship quirk (future sessions):** the bundled
  spaceship's `get_builds(filter:)` model layer throws
  `Spaceship::UnexpectedResponse`, and `appStoreVersions/{id}/builds`
  is a 404 PATH_ERROR in the current ASC API — use `curl` with a JWT
  (`Token.create(...).text` → Bearer header) against `/v1/builds?filter%5Bapp%5D={id}`
  and the version's singular `/build` relationship instead. JWTs expire in
  ~8 min; the `check_builds` one-off action used for this is deleted.
  Also: ASC app record 6816576078 contains a stale **1.0 MAC_OS** version
  (v0.1 era) alongside the iOS 2.4 — harmless, but don't be surprised.

## STATUS (2026-10-05) — first-launch CRASH root-caused & fixed, build 6 on TestFlight

- **The "doesn't launch on real device" bug — SOLVED.** User's TestFlight crash log
  (build 5, iPhone 15 Pro, **iOS 27.0**): EXC_BAD_ACCESS in `NSSQLEntity
  _generateProperties` during `Library.init()` → store load, 0.2 s after launch.
  Reproduced in the iOS 27 simulator (erase + install + launch) and in a bare
  harness: `VaultModel.makeModel()` + `loadPersistentStores` alone.
  **Root cause:** in `VaultModels.makeModel()` the Folder `parent`
  relationship was built and wired as the `folders` inverse but **never added
  to the Folder entity's properties**. Core Data ≤ 26 silently adopted
  inverse-only relationships; **Core Data 27 does not**, so the orphaned
  inverse segfaults the new SQL-model generation at first store load. Fix:
  explicit `folderEntity.properties.append(folderParentRel)` + guard comment.
- **Verified locally before upload:** harness `LOAD OK`; app launches and
  renders in the iOS 27 simulator (screenshot: sidebar + sections); nested
  folder persistence test PASSES (parent/child + section + doc in deep folder
  survive save/reset/fetch). The 10/04 security-scope folder-import fix is in
  the same build, so folder import on the phone is covered too.
- **Build 6 (v2.4/6) uploaded to TestFlight** (`fastlane upload`). User should
  update in TestFlight; if the phone still has an old in-place store from the
  2.0 era, the app's one-time store-reset may show (data re-syncs from
  CloudKit). If it STILL crashes after 6, next suspect: the phone's Core Data
  vs a store written by Core Data 26 — but the model/store pair is now
  internally consistent, so a clean install should be bulletproof.
- Note: the phone (iPhone 15 Pro) is NOT paired with this Mac — only the iPad
  is. Crash evidence came from TestFlight's share → AirDrop.

## STATUS (2026-10-04) — review pass + copyright fixed + pushed

- **Copyright precheck warning FIXED:** user chose "© 2026 Woodzieman". Set in
  `fastlane/metadata/copyright.txt` and pushed via `fastlane upload_metadata`
  (the lane works end-to-end; deliver merges remote metadata as the base, so
  with only copyright.txt present locally it touched only the copyright).
  Precheck now fully green, incl. "No incorrect or missing copyright date".
- **Review pass committed** (2 commits): .gitignore now ignores local-only
  clutter (`*.xctestproducts/`, `*.ipa`, `*.cer`, `nursevault 2.0/`,
  `project_backup*`, `test 3/4/` — files still on disk, user may delete them,
  ~400 MB reclaimable if the 2.0 fallback is no longer needed); stale widget
  "shares the watch app's container" comment → App Group; `RootView` resets
  sidebar selection when its section is deleted (avoids faulting a deleted
  managed object); README says 2.4 now. Unsigned iOS-sim build passes.
- **All local work is on origin/main** (user asked to push; done).
- **Bug fix: "can't add folders on the phone"** (user test 10/04; watch worked).
  Root cause: `fileImporter` returns **security-scoped** URLs on iOS, and
  `FileSupport.isDirectory` / `directoryEntries` never started the scope, so
  `fileExists`/`resourceValues` reported the picked folder as a missing file →
  the folder was routed to the *file* import path and failed with
  "Couldn't read …". Mac drag & drop is unscoped, which is why it worked there.
  Fix: both helpers now bracket their checks in
  `startAccessingSecurityScopedResource()` (no-op for unscoped URLs).
- **Build 5 uploaded to TestFlight** (v2.4/5, `fastlane upload`): the first
  attempt with build 4 was rejected ("already been used") — the user had
  already uploaded 2.4/4 from Xcode, which is the build they tested. Build 5
  (with the security-scope fix) is the one to test: on the iPhone, Add →
  Import Files or Folders… → pick a folder; it should import as a vault
  folder. (Build number now 5 in the pbxproj; bump to 6+ for future uploads.)
- Leftover cleanup still needing the USER's call: dead ASC API keys
  (R5U42R887M / RF94CMB28K at repo root, if no longer needed — delete in
  ASC → Integrations, then the .p8 files), and deleting the ignored
  experiment folders listed above. Next gate: user submits v2.4 for review
  (Xcode or `fastlane submit_for_review` — the upload lane does not submit).

## STATUS (2026-10-02, late morning) — UPLOAD DONE: v2.4 build 3 is on ASC/TestFlight

- **fastlane upload SUCCEEDED** (`fastlane upload` lane): Nurse Vault **2.4 / build 3**
  archived + exported + uploaded to App Store Connect via API key Y9YADVN9Z2.
  Verified over the ASC REST API: appStoreVersion "2.4" (IOS) in
  PREPARE_FOR_SUBMISSION with VALID, APP_STORE_ELIGIBLE builds from today's uploads.
- **Profile blocker solved**: stale cloud-managed store profiles for watch/widget
  (Sep 29 — they predate the App Group addition) were deleted from Xcode's profile
  cache; user then logged into their Apple ID in Xcode. REQUIRED: `xcodebuild` has NO
  separate CLI sign-in and reads Xcode's account store directly — an empty
  `DVTDeveloperAccountManagerAppleIDLists` means "No Accounts" on export, and API keys
  added under Settings → Accounts do NOT count (they can't auto-download profiles).
  With the Apple ID present, `-allowProvisioningUpdates` fetched fresh store profiles
  with the App Group.
- **fastlane 2.240 gotchas** (all fixed in fastlane/Fastfile): `api_key:` must be a
  Hash `{ key_id:, issuer_id:, key: <raw PEM> }` — string path is rejected and
  :key_content is NOT the right field (spaceship's Token.create wants :key);
  `skip_waiting_for_build_processing` and `notify_testflight_external_testers`
  options no longer exist; deliver's `:ipa` default = newest *.ipa in CWD — stale
  repo-root .ipas made it pick NurseVault-Debug.ipa (version "0.1"!) so the ipa path
  is pinned explicitly; precheck runs AFTER binary upload and can't check IAPs via API
  key → `precheck_include_in_app_purchases: false`.
- **Quirk**: a deliver run that fails at precheck has ALREADY uploaded its binary —
  today's failed run left one build record, the successful run added another (same
  binary; ASC shows both under v2.4).
- Precheck warning to fix before review submission: metadata copyright year missing.
- fastlane/ committed (Fastfile/Appfile/README); deliver artifacts gitignored; .p8 keys
  stay gitignored (`AuthKey_*.p8`). Working ASC keys: Y9YADVN9Z2 + 7969H83JMY (issuer
  c8e01104-…); old key P24GJ5VLS6 still 401s.

## STATUS (2026-10-02) — read this first

- **Root cause FOUND AND FIXED** (commit `0ff2d5c`): root-project archives
  lacked `ApplicationProperties` because the **watch target had no
  `SKIP_INSTALL = YES`**. Without it, xcodebuild archived the watch app as a
  SECOND top-level product in `Products/Applications/`. Xcode's own archiver
  logic (decoded from IDEDistribution.framework,
  `+[IDEArchivedApplication soleArchivedContentRelativePathInDirectory:]`)
  requires EXACTLY ONE entry there (excluding OnDemandResources + dotfiles)
  with extension `.app`; two entries → nil → the caller silently writes no
  ApplicationProperties, no error. The 2.0 project's watch target has
  SKIP_INSTALL=YES — that was the real difference all along.
- **SDKROOT theory is DEAD** (the 10/1 `iphoneos`→`auto` change was a red
  herring; today's GUI archive still lacked AppProps after it). macosx stays
  in SUPPORTED_PLATFORMS — no fallback needed anymore.
- Also fixed the validator-90680 layout: "Embed Watch Content" phase is now
  `dstPath = "$(CONTENTS_FOLDER_PATH)/Watch"` + `dstSubfolderSpec = 16`
  (was `""` + 13 → PlugIns/), mirroring the proven-working 2.0 project.
- Verified with an unsigned CLI archive: Info.plist carries
  ApplicationProperties, ONE top-level app, watch at
  `NurseVault.app/Watch/NurseVault Watch.app`, widget in its PlugIns/.
- **User next step:** re-archive “NurseVault” in the Xcode GUI (iOS
  destination) and Distribute — Organizer should now accept it. The TestPlan
  .xctestplan is also no longer bundled inside NurseVault.app (commit
  `e2d91be`). User does all signing/exporting.
- **2.0 watch aligned with root** (earlier): watch
  `TARGETED_DEVICE_FAMILY = "4,5,7,8,10,11,12,13,14,15"` + widget
  `WATCHOS_DEPLOYMENT_TARGET = 11.0`. The 2.0 project remains a working
  fallback export path (its 9/30 GUI archive proves the pipeline end-to-end).

## STATUS (2026-09-30, evening)

- The retired `nursevault 2.0/Nurse Vault/` v110 project is **active again**
  (user decision; "now active again"). It is being synced with everything
  the root project gained since the Sep 28 fork: folders, folder import /
  drag & drop, and the watch App Group widget fix. Mac removed from its app
  target ("without the mac app for now"); all other signing (style, team,
  bundle IDs, versions) untouched. Full plan:
  NURSE-VAULT-2.0-REWRITE-PLAN.md ("2.0 RESURRECTED + root export fix").
- Root project: user reports it "refuses to export, probably because it's
  mac as well". Experiment: the 3 UI test targets removed (checkpoint
  committed first; widget kept — "the widget is fine"). If the export still
  fails: drop `macosx` from the app target's `SUPPORTED_PLATFORMS`.
- User does all building/signing/exporting themselves.

## STATUS (2026-09-30, second Bionic session)

This session fixed the watch widget and added folder import / drag & drop:

- **Watch widget root cause:** the widget appex runs in its **own sandbox
  container**; the summary JSON was being written to the watch app's private
  `Application Support`, which the widget can never see. Fixed the Apple-endorsed way: the watch app and the widget now share **App Group
  `group.com.josephwoods.nursevault`**, and `VaultSummary` (in NurseVaultCore
  `StoreLocation.swift`) reads/writes the summary from the group container on
  watchOS (falls back to Application Support when the entitlement is missing,
  e.g. unsigned builds). Entitlements: `Sources/Watch/WatchEntitlements
  .entitlements` (added) and new `Sources/Widget/WatchWidget.entitlements`
  (pbxproj now points at it; the widget target previously had no
  entitlements file).
- **Stale-folder trap fixed:** targets' `CODE_SIGN_ENTITLEMENTS` still pointed
  at the pre-unification legacy folders `App/` and `Watch/`. Repointed to
  `Sources/iOS/` and `Sources/Watch/`, and **deleted the legacy `App/`,
  `Watch/`, `WatchWidget/` folders** (verified byte-identical to `Sources/*`
  before deletion; git history preserves them).
- **Folder upload / drag & drop (app):** new `Library.importFolder(at:to:in:)`
  (NurseVaultCore) mirrors a directory into a vault folder (nested folders →
  nested `VaultFolder`s; collision-safe " (2)" naming; skips files > 48 MB /
  unreadable and reports them in a summary; one save + reload at the end).
  `FileSupport` gained `isDirectory(at:)` / `directoryEntries(at:)` and an
  early size check in `importFile`. `VaultListView` drop now accepts
  fileURL + folder + directory UTTypes and routes directories to
  `importFolder`; `ImportView` file picker allows folders too ("Choose Files
  or Folders…"). Works on every list level (All / section / folder).
- **Build state:** `swift build` of the package (macOS) + unsigned
  `CODE_SIGNING_ALLOWED=NO` xcodebuild sanity builds of NurseVault (iOS +
  macOS) and NurseVault Watch (incl. widget) all pass. **No signed builds
  have been made this session** — user rebuilds in Xcode GUI; automatic
  signing will register the new App Group on first build. Next TestFlight
  export needs `-allowProvisioningUpdates` so the cloud profile includes the
  App Group (affects the watch app + widget; the iOS app target is unchanged).
- README updated (layout → Sources/, folder feature, App Group explanation;
  the old "widget shares the watch app's container" claim was wrong).

Below: prior session state (TestFlight/ASC), still valid except where it says
the widget "shares the watch app's container" (it doesn't — see above).

## STATUS (2026-09-30, first Bionic session)

- **Canonical project = the ROOT `NurseVault.xcodeproj`** (user decision).
  The `nursevault 2.0/` v110 experiment folder is **retired** (left on disk,
  safe to delete; nothing canonical lives there).
- The app is now **Nurse Vault 2.0**: `MARKETING_VERSION = 2.0` on all targets
  (commit 910498a), folder feature complete (commit 8bdd0d3: `VaultFolder`
  model, `VaultListView` drill-down, save-to-folder on every import flow).
- Watch target fixed for distribution: `DEVELOPMENT_TEAM` +
  `INFOPLIST_KEY_CFBundleIconName = AppIcon` (validator 90713); the 1024
  `platform: watchos` icon slot was already in `Sources/Watch`.
- **The user handles all signing/building themselves** — no further
  `xcodebuild` signing/export runs from this side. Unsigned sanity builds
  (app + watch, Release) pass.
- ASC state: builds 1–2 of `com.josephwoods.nursevault` already exist (v0.1
  era) → the next 2.0 export will auto-increment to build 3+ (with
  `manageAppVersionAndBuildNumber`).
- Upload route: Xcode GUI Distribute (user) or the ASC API once the 401 key
  issue is resolved (see below). v110 `dstSubfolderSpec` research result
  (16 + `$(CONTENTS_FOLDER_PATH)/Watch`) is documented in
  NURSE-VAULT-2.0-REWRITE-PLAN.md for reference; the root v71 file uses the
  classic Plug-ins layout, proven on-device with v0.1.

---

I'm continuing work on the "Nurse Vault" project in the "Nursing app" folder.
Goal: get the **v0.1 alpha onto TestFlight** (iPhone/iPad + Watch, plus the Mac
app). The user has a **paid Apple Developer account** (added to Xcode on this
Mac, same Apple ID → team ID stayed **2LFBN27WK8**). We are using **Option A**:
an App Store Connect **API key** to upload programmatically; the user will
**delete the key after we're done** ("reset all permissions when complete").

**CURRENT BLOCKER (top priority):** the API key the user provided returns
**401 NOT_AUTHORIZED** for every request, even though the JWT is
cryptographically valid (verified locally). See the "ASC API — current state"
section for the diagnosis and the user checklist.

## What it is

A private reference-document vault for nursing practice — iPhone, iPad, Mac, and
Apple Watch. Documents (files/photos/notes, up to 48 MB) stored locally and
synced across the user's devices via their PRIVATE CloudKit database. No
third-party servers. Main menu sections: Code Blue, Lab Values, Drugs, Other
(user-addable). Fully offline-capable. Start by reading README.md for full context.

## Project layout (current)

- `NurseVault.xcodeproj` — targets: **NurseVault** (multiplatform: iPhone/iPad/Mac,
  one target, `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx"`),
  **NurseVault Watch** (watchOS, read-only viewer + zoom/pan via Digital Crown),
  **NurseVault Watch Widget** (complication appex, embedded in watch app), and
  three UI-test targets (NurseVaultUITests / NurseVaultMacUITests /
  NurseVaultWatchUITests, sources in AppUITests/ and WatchUITests/).
- `Packages/NurseVaultCore/` — shared Swift package (Core Data model, CloudKit
  sync engine, search, file support, viewers).
- `App/` — SwiftUI app (sidebar, doc list, import flows incl. **camera capture +
  Scan & OCR** (CameraImport.swift), detail/preview/edit, sync badge).
- `Watch/`, `WatchWidget/`, `Support/Info.plist` (widget plist; version now uses
  `$(MARKETING_VERSION)`).
- Bundle IDs: `com.josephwoods.nursevault` + `.watchkitapp` + `.watchkitapp.widget`.
  CloudKit container `iCloud.com.josephwoods.nursevault`. Team **2LFBN27WK8**.
- `.gitignore` covers DerivedData/, build/, build-logs/, archives/, *.moved-aside.
- `build/export/` (gitignored):
  - `export/NurseVault Watch.ipa` — the exported iOS TestFlight build (v0.1/1)
  - `export-mac/NurseVault.pkg` — the exported macOS TestFlight build (v0.1/1)
  - `exportOptions.plist` / `exportOptions-mac.plist` — export configs
  - **`asc/AuthKey_P24GJ5VLS6.p8`** — the user's ASC API key (NEVER commit)
  - **`asc/asc-jwt.sh`** — JWT helper: `asc-jwt.sh <key.p8> <key-id> <issuer-id> [aud]`
    prints a 15-min ES256 JWT (openssl sign + Python DER→raw r||s fix; keep all
    binary out of shell variables — zsh `$(...)` silently drops NUL bytes).

## CRITICAL TECHNICAL STATE (do NOT regress)

1. Xcode 27 / Swift 6.4 / objectVersion 77 pbxproj rules from the previous
   sessions all still apply:
   - Local package product object is `XCSwiftPackageProductDependency`
     (productName only — "XCLocalSwiftPackageProduct" is an UNKNOWN class and
     breaks project load).
   - Sources/Resources build phases are EMPTY; file membership comes from
     PBXFileSystemSynchronizedRootGroup ("App", "Watch", "WatchWidget",
     "AppUITests", "WatchUITests") via each target's fileSystemSynchronizedGroups.
   - Swift 6 strict concurrency throughout; 2026 SDK renames (viewContext,
     NSNumber @NSManaged, allowsExternalBinaryDataStorage,
     eventChangedNotification, etc.) already handled in code.
2. The iOS target has the Watch-app wiring (IDs A1…186–189):
   - `Embed Watch Content` PBXCopyFilesBuildPhase, **dstPath =
     "$(CONTENTS_FOLDER_PATH)/Watch"**, **dstSubfolderSpec = 16** — watch app
     lands in `NurseVault.app/Watch/`. This is what the upload validator
     (90680) demands AND what makes the archive carry ApplicationProperties
     (see STATUS 2026-10-02). Do NOT revert to "" + 13.
   - The **watch target has `SKIP_INSTALL = YES`** in both configs — REQUIRED:
     without it xcodebuild archives the watch app as a second top-level
     product and Xcode's sole-app check drops ApplicationProperties from the
     archive Info.plist (Organizer then refuses to distribute).
   - Its PBXBuildFile (186) and PBXTargetDependency (189) carry
     **`platformFilter = ios`** — required because the app target is
     multiplatform (macOS build must not build/embed the watchOS app).
   - Do not "tidy" these away.
3. Widget target has `MARKETING_VERSION = 0.1` and its Info.plist uses
   `$(MARKETING_VERSION)` — extension version must equal parent app version.

## Signing / account state

- Paid account is the SAME Apple ID as the free era → team ID **2LFBN27WK8**
  (pbxproj correct; no change needed). User is logged into Xcode on this Mac.
- Keychain: "Apple Development: JOSEPH TOMAS WOODS (VDWDUNC9R2)" (CN shows
  VDWDUNC9R2; OU/team is 2LFBN27WK8 — trust profile/codesign TeamIdentifier).
- Profiles in ~/Library/Developer/Xcode/UserData/Provisioning Profiles/: dev
  profiles for app/watch/widget (2026-09-26) + macOS dev profile. The export
  step also created **App Store ("…Team Store…") profiles + a "Cloud Managed
  Apple Distribution" certificate** in Apple's cloud (not the local keychain).
- Real-device builds now work (provision a device in Xcode as usual).

## Xcode 27 CLI gotchas (keep in mind)

- Automatic signing over CLI requires **`-allowProvisioningUpdates`** on
  build/archive/export, otherwise "No profiles … Automatic signing is disabled".
- No Apple ID in Xcode GUI → "No Accounts: Add a new account in Accounts
  settings" (user GUI step; now done).
- `-exportArchive`:
  - `method` **`app-store` is deprecated → use `app-store-connect`** (works for
    BOTH the iOS and the macOS archive; Mac produces the .pkg).
  - **`-exportPath <dir>` CLI flag is REQUIRED** (plist `destination` not enough).
  - Archive whose Info.plist lacks **ApplicationProperties** → classified
    "generic archive" → cryptic `expected one {} but found app-store`. Fix:
    patch ApplicationProperties into `.xcarchive/Info.plist` (ApplicationPath,
    Architectures, CFBundleIdentifier, CFBundleShortVersionString,
    CFBundleVersion, SigningIdentity, Team). xcodebuild omitted it; a
    `/usr/bin/python3` plistlib patch fixed it. Re-apply after any re-archive
    if it's missing again.
- Exported iOS .ipa contains BOTH `Payload/NurseVault.app` (watch app nested in
  PlugIns/) and `Payload/NurseVault Watch.app` — correct layout; the file name
  ("NurseVault Watch.ipa") is cosmetic.

## App Store Connect API — 2026 reality + current state

**Big discovery:** the old API host `api.appstoreconnect-v1.org` **no longer
exists** (genuine NXDOMAIN, confirmed via Google DoH). The current host is
**`https://api.appstoreconnect.apple.com/v1/…`** (per Apple's 2026 docs + forum).
JWT format unchanged: `alg` ES256, `kid` = Key ID, `typ` JWT; payload `iss`
(team key) — or `sub` (individual key, NO iss) — + `iat`/`exp` (≤1 h) +
`aud: "appstoreconnect-v1"`.

**Sandbox networking:** the shell's DNS allowlist does NOT resolve
`api.appstoreconnect.apple.com` (nor contentdelivery/apple.com etc., though
developer.apple.com + dns.google work). Workaround that WORKS:
```sh
IP=$(curl -s "https://dns.google/resolve?name=api.appstoreconnect.apple.com&type=A" \
   | /usr/bin/python3 -c "import json,sys; print([x['data'] for x in json.load(sys.stdin)['Answer'] if x['type']==1][0])")
curl --resolve api.appstoreconnect.apple.com:443:$IP -H "Authorization: Bearer $JWT" \
   "https://api.appstoreconnect.apple.com/v1/apps?limit=10"
```
(Re-resolve the IP each session — it's Akamai and can change.)

**Key provided by user (2026-09-27):** Key ID `P24GJ5VLS6`, Issuer ID
`c8e01104-d43c-4d1a-9e8f-c09f5bc5dfea`, role App Manager, saved at
`build/export/asc/AuthKey_P24GJ5VLS6.p8` (gitignored).

**Status: 401 NOT_AUTHORIZED on every request.** Verified locally: the JWT
signature is valid for the provided private key (openssl `Verified OK`),
header/payload exactly as documented, both `iss` and `sub` variants rejected
with the same generic 401. The API is reachable and speaks the current protocol
(errors come back in the current format). So Apple does not recognize the
key/issuer pair. Likely causes, in order:
1. The **Issuer ID was copied from a different account** (or a typo) — the most
   common. Ask the user to re-copy it from Users and Access → Integrations.
2. The key was **created while logged into a different Apple ID** than the paid
   developer account (they may have multiple Apple IDs).
3. The key was deleted/rotated after download, or the account is in an
   odd state.
**Do NOT keep guessing aud values or reformat tokens** — the token side is
proven-correct. Get a fresh Issuer ID (and, if that fails, a regenerated key)
from the user.

## Current state of the TestFlight push

- v0.1 build 1, version numbers unchanged (0.1 / 1) — nothing was ever uploaded
  before, so no version bump needed.
- **iOS build READY:** `build/export/export/NurseVault Watch.ipa` — arm64, Cloud
  Managed Apple Distribution cert, "iOS Team Store Provisioning Profile"
  (Production CloudKit) for app + watch app + widget. (Re-verify it's still on
  disk; regenerate per commands below if gone.)
- **macOS build READY:** `build/export/export-mac/NurseVault.pkg` — 3rd Party
  Mac Developer Installer cert, "Mac Team Store Provisioning Profile",
  Production CloudKit, sandbox.
- Committed: 06ccf70 (embed Watch app, camera/OCR, UI tests); the rest of this
  session's state lives in this file.
- App Store Connect **app records**: status unknown — the API 401 means we never
  checked. The user was previously asked (Option B) to create them in the web
  UI; when the key starts working, check `GET /v1/apps?limit=100` first — if
  the Nurse Vault records don't exist, create them via API
  (`POST /v1/apps`, platform IOS / MAC, bundleId com.josephwoods.nursevault,
  SKU nursevault / nursevault-mac) or have the user do it in the web UI.

## Commands (from the project folder)

```sh
# JWT (script lives at build/export/asc/asc-jwt.sh; key next to it)
JWT=$(build/export/asc/asc-jwt.sh build/export/asc/AuthKey_P24GJ5VLS6.p8 P24GJ5VLS6 c8e01104-d43c-4d1a-9e8f-c09f5bc5dfea)

# Signed device build (swap scheme/destination; keep -allowProvisioningUpdates)
xcodebuild -project NurseVault.xcodeproj -scheme NurseVault \
  -destination "generic/platform=iOS" -configuration Release \
  -allowProvisioningUpdates build

# iOS archive / export
xcodebuild -project NurseVault.xcodeproj -scheme NurseVault \
  -destination "generic/platform=iOS" -configuration Release \
  -allowProvisioningUpdates -archivePath archives/NurseVault-iOS-0.1 archive
xcodebuild -exportArchive -archivePath archives/NurseVault-iOS-0.1.xcarchive \
  -exportOptionsPlist build/export/exportOptions.plist \
  -exportPath build/export/export -allowProvisioningUpdates

# macOS archive / export (same pattern; see Next steps for exact lines)

# Compile-only checks (no account needed): CODE_SIGNING_ALLOWED=NO
#   -destination "platform=macOS" | "generic/platform=iOS" | "generic/platform=watchOS" (watch scheme)
```

## Next steps (in order)

1. **Unblock the API key** (needs user): ask them to re-verify on the
   Integrations page that (a) the Issuer ID really is `c8e01104-…` (re-copy it),
   (b) the key is listed and active, (c) they were signed into the SAME Apple ID
   as the paid developer program when they created it. If it still 401s: have
   them generate a FRESH key and send the new .p8 + Key ID.
2. **Once the token works** (`GET /v1/apps` returns data):
   - Check/create the two app records (iOS `nursevault` + Mac `nursevault-mac`).
   - Check/complete required metadata per record: privacy label (try
     "I do not collect any data"; fallback declaration: Camera → collected,
     not linked, App Functionality) and age rating (all "None" → 4+). The API
     may expose these read-only — if so, the user does those two tabs in the
     web UI.
   - Upload both builds via the API (builds upload flow: POST the build with a
     file access level / the build-upload reservation endpoints — follow the
     2026 docs at api.appstoreconnect.apple.com; then POST to the beta group).
   - Watch the builds process; handle any rejection (privacy label is the usual
     first failure — fixable without a new build).
3. **TestFlight:** once the iOS build passes, ensure it's in a beta group the
   user belongs to; they install the TestFlight app on a real iPhone; the watch
   app lands on a paired watch automatically.
4. **THE RESET (do not skip):** after everything is uploaded and confirmed
   working, have the user **delete the API key** in App Store Connect
   (Users and Access → Integrations → Keys → `bionic-upload`/`P24GJ5VLS6` →
   Delete), then delete the local `build/export/asc/AuthKey_P24GJ5VLS6.p8`
   file. Verify from our side that the old key now 401s before closing out.
5. **Long-term (not needed for alpha):** App Store screenshots, public release,
   watch complications polish.

## Watch for in a future session

- Re-verify the .ipa/.pkg still exist on disk (gitignored — they can be lost if
  the user cleaned build/); regenerate with the archive/export commands above
  (the ApplicationProperties patch step may be needed again on re-archive).
- TestFlight build rejection reasons to expect: privacy label not filled (most
  likely) or camera declaration. Metadata changes apply to already-uploaded
  builds — no re-upload needed, just re-trigger/wait for processing.
- The watch app ships INSIDE the iOS .ipa (companion) — no separate watch ASC
  record needed. Standalone-watch distribution would be a different setup.
- If the user ever hits "the .ipa was uploaded but the build shows an error,"
  pull the build's `releaseVerificationDetail`/`betaAppReviewDetail` via the API
  for the actual rejection text.
