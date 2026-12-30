# Changes Summary — Nurse Vault

## v5.18.4 (build 132): ITMS-91056 privacy-manifest fix (2026-12-30)

* **Double rejection, one root cause.** Build 131's submissions (Dec 27 and the Dec 30 resubmit) were both rejected by Apple's automated validation: **ITMS-91056 "Invalid privacy manifest"** for the app-root and watch-app `PrivacyInfo.xcprivacy`. The manifests used dictionary keys (`NSPrivacyAccessedAPICategory` / `NSPrivacyAccessedAPIReason`) and DiskSpace reason codes (`2A.1` / `2A.2`) that do not exist in Apple's current required-reason schema — the codes are not in Apple's published reason list at all. The `INVALID_BINARY` version state seen alongside was stale collateral from the Dec 27 re-staging (build 113→130→131): the build itself processed VALID throughout, and ASC's "Update Review" revalidation cleared the state — but each resubmit was then rejected by the same manifest validator.
* **Manifests moved to the current schema** (verified against Apple's live "Describing use of required reason API" docs): keys are now `NSPrivacyAccessedAPIType` / `NSPrivacyAccessedAPITypeReasons`. App: UserDefaults `CA92.1` + DiskSpace `E174.1` (ModelDownloader's free-space check before the on-device model download — the approved skip-download use). Watch: UserDefaults `CA92.1` only (file-size queries like `fileSizeKey`/`attributesOfItem[.size]` are not a required-reason API; the watch target uses no DiskSpace API). Widget: added UserDefaults `CA92.1` — its binary links Core's UserDefaults usage, and each executable's bundle must report the APIs it uses. Malformed plist DOCTYPE (`-apple//`) normalized to Apple's canonical `-//Apple//` in all three.
* **watchOS deployment floor raised 10.0 → 26.0** (all six `WATCHOS_DEPLOYMENT_TARGET` settings — watch app, widget extension, watch UI-test target, Debug + Release). Phase 1 of the interactive-widget workstream: `ControlWidget`/`AppIntentConfiguration` require watchOS 26 (`WidgetButton` remains iOS-only), and the package platform declaration stays `.watchOS(.v10)` because `.v26` needs swift-tools-version 6.2 (documented in `Package.swift`; the package contains no watchOS-26-only code and Xcode compiles it at the target's floor). Since 5.18.4 is the first App Store release, no existing user is affected — this is the first release's floor, not a raise for anyone. Verified: iOS/watch/macOS builds SUCCEEDED with 0 warnings; built watch app and widget appex carry `MinimumOSVersion = 26.0`. The stray `MinimumOSVersion~ipad = 9.0` key in the embedded watch app is tool-generated (not in the pbxproj, not flagged by Apple's validator) and left alone.
* **Gates (2026-12-30): ALL STAGES PASSED** on the new floor — Core 326/326, LLM 36/36, intents-check 172 in sync; app unit tests OK (iPhone 18 Pro simulator); watch UI suite test02–07 passed + test01 the documented watchOS-tap skip (Apple Watch Series 12 46mm simulator, watchOS 27.0 runtime); iOS UI suite test03–06 passed + test01/02 the documented skips. Three-platform builds SUCCEEDED with 0 warnings; the built watch app and widget appex carry `MinimumOSVersion = 26.0`.
* **Test simulators recreated:** the Xcode 27.3 / iOS-watchOS 27.0 runtime update had invalidated the gate simulators (old UDIDs `B27B9B00…`/`E7B2472A…` gone; the first gate run failed all three simulator stages on device resolution). Recreated iPhone 18 Pro (`89CB8511…`) and Apple Watch Series 12 46mm (`7DFCD6FB…` — the exact model the suite was tuned on) and updated both runners' default UDIDs; `WATCH_SIM_UDID`/`IOS_SIM_UDID` overrides unchanged.
* Build 131 → **132** (all 12 target settings). No functional or code change.

## v5.18.4 (build 131): encryption fix + submitted for review (2026-12-27)

* **Build 130 staging blockers closed:** build 130 was uploaded but the 5.18.4 version had build 113 attached and build 130's encryption state was unset (`build.encryption.missing`). `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` added to the NurseVault target (Debug + Release) — the app uses only SHA-1/SHA-256 hashing and system TLS, i.e. exempt cryptography — and build 131 was built, uploaded (VALID, `usesNonExemptEncryption=false`), attached, and submitted: **WAITING_FOR_REVIEW** (submission `2e7a6dfc-e5ec-43e7-8e64-f710b9d9df3b`). Validate: 0 blocking.
* **What's New: first-release rule, not a defect.** 5.18.4 is the app's first iOS App Store version (no prior live version exists), so Apple rejects `whatsNew` edits with "cannot be edited at this time" (verified via API both before and after attaching the correct build). The field stays empty (warning only); `fastlane/metadata/en-us/release_notes.txt` is held for the next version. App description drug count corrected 2,556 → 2,495 on ASC (and in `fastlane/metadata/en-us/description.txt`); keywords trailing-newline warning cleared.
* No functional change from 5.18.3 (build 129), which was bumped and pushed to GitHub but never uploaded to App Store Connect. Build 130 carried the empty-shell prune + “Remove Empty” work; store release notes corrected to describe it.

## v5.18.3 (build 129): empty untitled shells pruned + bulk-removable

* **Empty shells removed on launch:** the 5.18.2 repair could not retitle rows with no file, no text, and no date — they stayed "Untitled". `VaultDoc.isEmptyPlaceholder` now identifies rows with a placeholder title and no file bytes and no note/extracted text (a filename alone does not count); `Library.pruneEmptyPlaceholderDocuments()` deletes them on store load, before the title repair. Rows with a real title are never auto-pruned.
* **User-removable, reliably:** All Documents (and any list) now shows a **Remove Empty (N)** toolbar button with confirmation when empty shells are present, backed by `Library.deleteDocuments(_:)` (one save). Single and batch deletes now roll the context back on a failed save instead of vanishing from memory and resurrecting on reload.
* **Gates (2026-12-24):** Core 326/326 (incl. `testEmptyPlaceholderDetection`); iOS build SUCCEEDED.

## v5.18.2 (build 128): "Untitled" scan pile-up fixed + tour re-shows after updates

* **Untitled-document fix:** imported titles were derived from the filename stem with no empty-stem guard, so bare-extension files fell back to Core Data's "Untitled Document" default and piled up in All Documents. `FileSupport.title(forFileName:)` now guarantees a non-empty title (stem → filename → timestamped fallback); `VaultDoc.displayTitle` falls back to filename stem, then first line of note/extracted text, then date; `Library.repairUntitledDocumentTitles()` runs on store load and retitles existing placeholder rows once. List/detail views use `displayTitle`. 5 new Core tests.
* **Siri tour after every update:** the auto-show gate is now keyed on the app version (`siriTourSeenVersion` via `SiriTourGate.shouldShow`) instead of a one-time boolean, so the walkthrough reappears once after each update and stays hidden on repeat launches within a version. 3 new gate tests.
* **Gates (2026-12-24):** Core 325/325; iOS build SUCCEEDED (unsigned, signing cert unavailable in this environment — see upload note).

## v5.18.1 (build 127): drug-card truncation fix — every clipped summary value restored

* **The bug:** Davis-sourced monographs showed Quick Reference Summary values clipped mid-sentence behind a trailing "…" on the nursing card — first thing visible in the tutorial's epinephrine example ("Key Nursing Considerations" ending "…coronary insufficiency…"). The digest generator cut fragments at body-line boundaries and marked them with ellipses, and nothing downstream ever restored them; the parser added a second clip of its own, capping Davis-synthesized values at 250/300 chars.
* **Data repair:** new `scripts/repair_summary_truncation.py` scans the NURSING QUICK-REFERENCE SUMMARY block of all 2,495 `drug-information.txt` files and re-mends each clipped fragment against the monograph body (greedy prefix match, then a suffix fallback for synthesized heads), extending to the end of the source line and re-joining. Applied: **1,173 files, 1,376 values, 0 invariant failures** (every repaired value stays a subsequence of original + body text). Verified a fixed point: re-runs report **0 changes**, and an independent scan of all 4,530 summary value lines finds **0 ending in an ellipsis**. Fragments with no body counterpart — synthesized complete fields ("Emetic risk: Low") and orphan heading/table remnants that were never clipped prose — are reported and left alone.
* **Parser hardening** (`DrugInfoParser`): the synthesis caps rise to a 2,000-char safety valve (`summaryValueLimit`, used at every Davis field call site), and `snippetValue` now cuts at the last sentence end inside the window — a value can only end mid-sentence when the window contains no sentence end at all. Three regression tests: `testLongDavisNursingBulletSurvivesIntact`, `testOversizedDavisValueCutsAtSentenceBoundary`, `testRunWithoutSentenceEndsFallsBackToEllipsis`.
* **Watch:** `drugs.content`/`drugs.index` regenerated (`build_watch_reference.py drugs`) so the watch bundle carries the repaired text — index offsets shift because the blob sizes changed; builder round-trip verified, plus a spot-check that the epinephrine and Relugolix entries inflate with their repaired sentences intact. The 80-char list-row preview cap is deliberate UI; the detail view renders the full monograph in a single `Text` (no truncation by design).
* **Consumer sweep:** every summary reader renders full text — iOS detail card (reflowable `Grid`, no `lineLimit`), search-result documents, the assistant source viewer ("untruncated" by contract), and share text. Remaining character caps in the app are deliberate UI choices: watch list previews (80 chars), the assistant's conversation-history window (1,200 chars/message, 3,200 total), and result-count limits.
* **Gates (2026-12-23):** Core 320/320 (incl. the 3 new parser regressions), LLM 36/36.

## v5.18.0 (build 126): scan cleanup + the vault becomes the AI's priority source

* **Vault-priority grounding:** the AI assistant's library-wide retrieval now searches the user's **vault** — imported files, notes, and camera/OCR scans (facility policy handbooks, unit procedures, "the way we do it here" references) — as a priority source. New `VaultGrounding` (NurseVaultLLM) maps vault documents to reference sections — long handbooks are chunked on paragraph boundaries into "Part i/n" sections so the ranker selects the relevant policy *clause* instead of the whole document — and marks them with a `priorityBoost` (+0.5) applied **after** the relevance gate: facility-specific data wins ties and near-ties against bundled references, but a boost can never pull an irrelevant section past the threshold. Citations show the vault document title with its section/part label, and the confidence tier reflects the boost. New `VaultReferenceSource` (iOS) reads the vault (cached PDF extractions preferred, OCR note text as fallback; image-only documents skipped), pre-filters candidates by phrase/token match, and joins `LibraryWideProvider`'s round-robin as a sixth source; `AssistantChatView` injects `Library`. The library-wide empty-state and disclaimer copy now say answers are grounded **first** in the user's own documents. On-device inference means vault text never leaves the device.
* **Scan/import cleanup — the flip-flop resolved:** the scanner feature's accumulated history is tidied into one canonical story. The 11 one-shot scratch pipeline scripts (the 7-step Drug-card OCR cleanup that consumed CZUR scanner exports and resolved the 16 OCR-garbage DrugInfo folders, the 3-step hybrid card repair, and `dedupe_report.py`) moved to `scripts/applied/data-pipelines/` with a README documenting each (the repo's established home for applied one-shots); ~30 hidden intermediate files at the repo root were deleted (`.ocr_*` JSONs/logs/output dirs, `.hybrid_*`, `.davis16_*` incl. the 6.7 MB raw text, `.corruption_top40.json`, `.dedupe_plan.json`, `.bivalirudin_body.txt`, `scan_inventory.csv`, `dsm_*.png`) — all classified regenerable by `.gitignore`; `.gitignore` and `scripts/applied/README.md` updated to match. `VaultViews.swift` verified live (its watchOS image viewer is referenced from a same-file branch — a same-pass "dead code" deletion was caught by the build and reverted with an explanatory comment).
* **Tests:** 6 new NurseVaultLLM tests (`VaultGroundingTests`) — mapper chunking/titles/boost assignment, boost reordering a weaker vault match ahead of a stronger reference match, boost recorded in the excerpt score, and the gate-can't-be-bypassed guarantee.
* **Gates (2026-12-23):** Core 317/317, LLM 36/36; iOS / watchOS / macOS builds SUCCEEDED with 0 warnings; the full five-suite chain (`scripts/run_all_tests.sh`) — app unit tests, watch UI suite, and iOS UI suite — finished **ALL STAGES PASSED** (iOS UI: test03–06 pass, test01/02 the documented skips).

## v5.17.1 (build 125): fifth-pass audit round — iOS UI suite fixed, standing gate extended

* **Fifth-pass clean-code audit** (`CLEAN_CODE_AUDIT_PASS5.md`) — first-ever run of the iOS UI suite; two test-infrastructure defects found and fixed: `test06_siriTourAppearsOnFirstLaunch` was order-dependent and could never pass in a full-suite run (Skip marks the tour seen; earlier tests consume it) — fixed with a DEBUG-only `-debugResetTour` launch argument; `run_ui_tests.sh` now erases the simulator before each run (mirroring the watch runner) after dirty-device state failed test01's store-load wait. iOS UI suite now passes end-to-end (test03–06 pass; test01/02 documented skips). Also fixed in-pass: stale pre-cutover comments/watch footer, missing `scripts/native_calc` pipeline README (the `.htm` inputs left the tree with the WebView path), batch formatting noise.
* **Standing gate extended:** the iOS UI suite joined `make all`, `scripts/run_all_tests.sh` (`IOS_UI=0` for the fast path), and the `fastlane test` lane — the gate now covers all five suites; the full chain verified green end-to-end.
* **Docs reconciled:** historical plan checkboxes closed (calculator-intent codegen, §A-R3 watch companion, search scope enum); TODO test03 item closed; plan §A-R4 blocker note corrected.

## v5.17.0 (build 124): Part B Phase 3 cutover — all 172 calculators native

* **Full native-calculator catalog:** every remaining Merck calculator is ported to pure Swift (49 → 172 specs, `CalculatorSpecs4–13.swift`), each with hand-computed or oracle-diffed tests; the codegen pipeline in `scripts/native_calc/` (extract → IR → transpile, plus hand-port and oracle-diff harnesses) covered the remainder. Generated Siri intents regenerated to all 172 specs (`make intents-check` enforces sync).
* **WebView path deleted (Phase 3 cutover):** `ClinicalCalculatorWebView`, `ClinicalCalculator`, all 177 `Data/*.htm` files, and the legacy HTML catalog (`index.html`, `README.txt`, `Open Calculators.command`) are gone — the bundle loses ~4.5 MB (`Data/` 4.59 MB → `manifest.json` only). The list and detail views render exclusively from `WatchCalculatorCatalog`; `manifest.json` survives as provenance for the per-spec "Merck Manual source" links, and `ManifestIntegrityTests` now enforces that every manifest row maps to a native spec (the Phase 3 gate).
* **Watch:** the home Refresh row shows an in-flight spinner instead of silently doing nothing; the UI suite's test03 row scan gained a second pass from the top (hardens the documented lazy-rendering flake).
* **Tooling:** new root `Makefile` mirroring the build/test gates; `fastlane test` lane runs Core + LLM + app unit + watch UI suites and no longer requires the App Store Connect key at load time; watch-suite runner updates.
* **Gates (2026-12-23):** Core 317/317, LLM 30/30, intents-check 172 in sync; iOS / watchOS / macOS builds SUCCEEDED with 0 warnings; app unit tests 35/35 (iPhone 18 Pro simulator); watch UI suite 6 passed + the documented test01 skip (watchOS 27 simulator); zero `WKWebView` references remain in `Sources/iOS`.

## v5.16.1 (build 123): reliability & test-infrastructure batch

* **Search performance:** vault document search is debounced (300 ms) so typing no longer re-fetches and re-sorts the whole document subtree per keystroke; watch reference search pre-sorts once per query instead of per result row.
* **OCR robustness:** dismissing the import sheet or retaking a photo now cancels the stale Vision pass; the busy flag is generation-guarded so a superseded pass can't stomp a newer run's state.
* **Code organization:** assistant model-setup UI extracted into `AssistantModelSetupView` (chat view shrinks by ~100 lines); behavior unchanged.
* **Watch UI tests:** test03 now passes every run (row lookup retries and scrolls the list when a row is off-screen); test01 tries button/link/cell candidates and attaches a hierarchy dump + screenshot on failure; entry rows are no longer confused with the DEBUG "Diagnose" toolbar button.
* **Tooling:** `run_watch_ui_tests.sh` shuts the simulator down before erasing (a booted device made `simctl erase` fail with error 405), gains a single-test filter argument, a `WATCH_SKIP_ERASE` escape hatch, failure-message printing, and bash-3.2-safe arrays; `run_ui_tests.sh` gains a `UI_SIM_UDID` override; new `scripts/run_all_tests.sh` runs the Core + LLM package gates; one-off pbxproj patch scripts moved to `scripts/applied/` with a README; `fastlane/*.log` ignored.
* **Data:** Merck watch index regenerated through `build_watch_reference.py` — the two same-titled "Acute Liver Failure" articles are now disambiguated by section (the shipped index predated the pipeline's duplicate-title rule; the content blob is byte-identical).
* **Audit:** fourth-pass clean-code audit — iOS/watch/macOS builds warning-free, Core 169/169 + LLM 30/30, every dataset cross-checked; all findings fixed or dispositioned (`CLEAN_CODE_AUDIT_PASS4.md`).

## v5.16.0 (build 122): privacy manifests, Part B batch 3, watch UI tests

- **Privacy manifests:** app, watch, and widget ship
  `PrivacyInfo.xcprivacy`; the app manifest declares UserDefaults (CA92.1)
  and DiskSpace (2A.1/2A.2). `llama.framework` now ships a complete
  manifest in every xcframework slice (the app-store validator rejects
  binaries without one).
- **Part B calculator batch 3:** 13 native calculators ported (36 → 49).
- **Watch UI-test target:** `NurseVaultWatchUITests` wired into the
  `NurseVault Watch` scheme; covers the home rows, the search surface, and
  the drug-reference browse → detail → dismiss loop on the watch simulator.
- **Third-pass audit fixes:** macOS compile guard in `SiriTourView`
  (iOS-only toolbar modifiers), `#if DEBUG` guards on the three remaining
  unguarded watch `NSLog` sites, watch-test scroll stepping, CHANGES sync,
  and `.asc` index cleanup (see `CLEAN_CODE_AUDIT_PASS3.md`).

## v5.15.0 (build 121): Siri tour, AI tab navigation, Code Blue seeding fix

- **Siri tour:** a guided 10-step first-run walkthrough (Settings → Siri &
  Shortcuts to replay) with live "Try it" demos wired to the same
  `AppRouter` routes the intents use.
- **AI Assistant:** the tab now owns a `NavigationStack` like every other
  tab — navigation bar and back button in compact layout. Conversation
  context widened to a budget-based window (last 3 turns, up to 6
  messages) and retrieval defaults to 6 excerpts. All default/system
  prompts removed — the tuned medical model receives excerpts + question
  only.
- **Drug Reference index bar:** actually scrolls now (ScrollViewReader +
  per-letter Buttons; the old `List` + `scrollPosition(id:)` never
  resolved). Native scroll thumb hidden so only the alphabet bar shows.
- **Code Blue seeding:** dedupes against the store (viewContext) instead
  of the in-memory snapshot array, stopping the +14 duplicate docs per
  launch. Watch: section intent (`WatchOpenReferenceSectionIntent`) for
  voice/Shortcuts jumps. Smallpox watch-index titles disambiguated.

Gates: Core 157/157, LLM 30/30, NurseVaultTests 27/27, device build
clean.

## v5.14.0 (build 120): Siri deep integration + I Need Help tab

Workstreams 1–3 of `SIRI_INTEGRATION_TODO.md`, plus the emergency-guidance surface:

1. **Scoped search (§A-R1)** — `SearchReferenceIntent` grew an optional `SearchScope`
   AppEnum parameter (all / drugs / merckManual / dsmManual / books / documents; labs
   excluded — not a search source). Scope gates `UniversalSearchManager`'s fan-out; the
   results view shows a scoped chip with a clear action; gallery phrase
   "Search {scope} in Nurse Vault" interpolates the enum.
2. **Voice calculations, full coverage** — `CalculatorIntentEngine` (Core, unit-tested)
   + `scripts/generate_calc_intents.py` generates one typed intent per catalog spec
   (36 today; Part B batches self-enforce via `GeneratedCalculatorIntentsTests` +
   `--check` mode). No per-calc gallery phrases (Apple's 10-shortcut cap) — the curated
   OpenCalculatorIntent + entity typeahead reach the whole catalog.
3. **Watch companion (§A-R3)** — `WatchRouter` + `WatchDrugEntity`/`WatchCalculatorEntity`
   typeahead (Core's tested `DrugNameMatcher.rank`), `WatchOpenDrugCardIntent` /
   `WatchOpenCalculatorIntent`, the two-entry `WatchShortcuts` gallery, and — new —
   `WatchHomeView` consumes routes: drug = load-index-and-wait → detail, calculator =
   detail jump, both with a dismiss button (fullScreenCover).
4. **I Need Help tab + scene assessment** — `NeedHelpView` wizard + `SceneAssessment`
   (Core, 16 tests): situation-type tiles, protocol checklist, verify-per-protocol line
   always visible.
5. **Native-calculator codegen pipeline** (scripts/native_calc/) — extract → IR (172 JSON,
   tracked) → transpile → SwiftPM harness + JS oracle; `gen/` output gitignored as
   regenerable.
6. **UI-test suite can finally run** — `scripts/fetch_llama_artifact.sh` (new, idempotent)
   assembles `Packages/NurseVaultLLM/Artifacts/llama.xcframework`: the official,
   SHA-256-verified device + macOS slices from the pinned llama.cpp release plus an
   iOS-Simulator slice built from the same tag (upstream ships no simulator slice —
   without one the app cannot build for simulator and UI tests cannot run). `Package.swift`
   switches to the local path target; the artifact and its build cache are gitignored and
   fully reproducible from the script. Result: `build-for-testing` and `test` succeed on
   the iOS Simulator and `NurseVaultUITests` executes for the first time. The suite was
   also corrected against the current UI (first-run agreement gate acceptance, current
   sidebar rows, content-column Add menu / sync badge, current picker button label).

7. **34-improvement pass (2026-12-20).** Correctness: `addNote` now appends to
   the in-memory `docs` immediately and DEBUG-logs save failures (1-2); reloads
   coalesce via `scheduleReload`/`reloadTask` (3-4); `addNote`/`save`/`reload`
   carry contract doc comments (5, 7, 18); `save()`'s no-op fast path logs in
   DEBUG (6). UI bugs fixed: note-editor Save moved into the nav-bar toolbar so
   the keyboard can never cover it (8); default-title literals centralized
   (9-10). Identifiers/labels: Add menu (11), Save button (30), sync-status row
   (14), save-failure alert (32). Constants: `AssistantDefaults` key (12),
   `VaultTitles` fallbacks (9-10), named `Wait` constants in tests (22).
   Settings gains a persistent "Last save error" row (13). Docs/comments:
   searchText (15), VaultDoc optional attributes (16), Package local-path
   target (17), `docs`/`reloadTask` (28-29), Search fingerprint (31), test-file
   header + search-helper comment (24, 34). A11y/localization: searchable prompt
   as `Text` (33). Tooling: `scripts/run_ui_tests.sh` (19), README section (20),
   `.gitignore` `*.xcresult` (21). Tests: test02 now asserts real note
   persistence before and after relaunch — the regression test for audit
   finding 6 — replacing its tracked skip (23). Docs: this entry (25), audit
   finding 6 (26), TODO session log (27).

8. **Siri hardening pass (2026-12-20).** `AppRouter` side channels now clear
   symmetrically (a calculator route no longer leaves a stale assistant
   question pending to auto-send, and vice versa). `WatchRouter` moved into
   `NurseVaultCore` so watch intent routing is unit-tested like `AppRouter`'s.
   Calculator donations are keyed by spec id (manifest titles differ from
   spec titles for remapped specs, so title-keyed donations silently never
   fired); generated calc intents donate on success and open the calculator
   form on invalid input. Native-only ShockIndex now opens its detail view
   from Siri instead of dead-ending at the list root. **Spoken-result
   policy decided:** calc-intent dialogs are navigational only — computed
   values render solely in the in-app detail view, never spoken.
   Calculator entity queries resolve in requested order via Core's new
   `WatchCalculatorCatalog.byIDs`. **New `NurseVaultTests` unit-test target**
   (hosted by the app) asserts the intent shells directly — 16 tests:
   perform→router state, empty-query guards, scope defaults, entity
   round-trips, query ordering, generated-intent routing.

Gates: Core 150/150, `generate_calc_intents.py --check` green, full scheme
`xcodebuild test` on iPhone 18 Pro simulator — NurseVaultTests 16/16,
NurseVaultUITests test03 passed (test01/test02 skip-on-failure per the
documented multi-test XCUI limitation), TEST SUCCEEDED.


## v5.13.1: fix Merck Manual / DSM-5-TR article viewing (hang/blank on large topics)

Tapping a large reference topic could hang or show a blank screen. Root cause:
both detail views rendered the **entire article as a single SwiftUI `Text`** with
`.fixedSize(vertical:)` + `.textSelection(.enabled)`. Merck topics run up to
116 KB and DSM-5-TR topics up to **725 KB (~24k lines)**; a `Text` that size
forces one enormous eager layout pass (and a giant text-selection structure),
which can stall the main thread or blank the view. A secondary gap: if a topic
file failed to read, the view rendered **nothing** (no error state).

Fix:
1. **Lazy paragraph rendering** — new pure `ArticleParagraphs` (NurseVaultCore)
splits the stripped body into paragraphs (runs of non-blank lines; blank-line
runs separate; any run > 200 lines is hard-split). Both detail views now render
the paragraphs in a `LazyVStack` that is the ScrollView's direct content, so
only paragraphs near the viewport are laid out and each `.textSelection` setup
stays bounded to one paragraph. Verified against the real data: max paragraph
is 4 lines (Merck) / 59 lines (DSM), and no file produces an empty body.
2. **Error state** — a topic that fails to load now shows "Unable to Load"
instead of a blank screen.
3. Removed the now-obsolete `cachedBodyString` heuristic and its `.onChange`
(invaliation-by-character-count, audit §5.8); paragraphs are computed once per
entry load in `loadContent`.

New file `ArticleParagraphText` (DesignSystem) renders one paragraph. Tests:
`ArticleParagraphsTests` (9 cases). Gates: Core 97/97, Release device build 0/0.

## v5.13.1: drug-list alphabet index + Nursing Implications surfaced on cards

Two drug-reference usability features, plus a parser fix they surfaced:

1. **Alphabet index for the drug list** — the Drug Reference browser is now
   grouped into letter sections (A–Z) with a Contacts-style index bar pinned to
   the right edge. Tap or drag along the bar to jump to a letter; the bar only
   enables letters present in the current results (so a filtered search never
   offers dead taps). Implemented with `List` + `Section` + `.scrollPosition(id:)`
   (iOS 17) and a reusable `AlphabetIndexBar` view.
2. **Nursing Implications at the top of every card** — when a monograph has
   nursing guidance, it is now surfaced in a highlighted card at the very top of
   the drug detail view (full section text, not a snippet), above the Quick
   Reference Summary, and excluded from the collapsible sections below to avoid
   duplication. Covers 2,458 of 2,495 cards (98.5%): 298 Davis "Nursing
   Implications" sections + 2,160 Merck "Key Nursing Considerations" summaries.
3. **Parser fix (Davis detection)** — `DrugInfoParser`'s `isDavis` gate only
   matched the "Updated with Davis" stamp (248 cards), so ~77 Davis scans
   carrying just the "Davis's Drug Guide" title fell through to the Merck parser
   and lost their NURSING IMPLICATIONS / Classification sections. Detection now
   matches either marker (325 Davis cards, a clean superset; zero overlap with
   the 2,160 Merck cards). Added regression test
   `testDavisDrugGuideTitleMarkerAloneDetectsDavis`. Core suite: 88/88.

Gates: Core 88/88, LLM 30/30, Release device build (iOS + watch) 0 errors / 0 warnings.

## v5.13.1: drug-card curation (16 OCR-garbage folders resolved)

Follow-up to the fourth-pass audit (finding 1). The 16 OCR-garbage `DrugInfo`
folders flagged in `CLEAN_CODE_AUDIT.md` were resolved and verified:

- **Deleted 14** — 10 corrupt duplicates each verified against a healthy twin
  (emtricitabine/tenofovir→Descovy, phenobarbital→Luminal, aclidinium/formoterol→
  Duaklir, mycophenolate→CellCept, pamidronate→Aredia, phenazopyridine→AZO,
  empagliflozin→Jardiance, insulin degludec→Tresiba, levetiracetam→Elepsia XR,
  netupitant/palonosetron→Akynzeo) plus 4 unrecoverable sentence fragments
  whose drugs exist on clean cards (antiretroviral NRTI, anti-MS, SSRI,
  teriflunomide→AUBAGIO).
- **Renamed 2** — real cards with garbled names and no clean twin:
  `Magnesium and magnesium chloride …` → `Magnesium Chloride`, and
  `Ring and TRANSDERMAL CONTRACEP- …` → `Estradiol-Levonorgestrel Ring`
  (folder + `names.txt` `Drug:`/`Generic name:` fields + source-doc header).
- **Watch reference rebuilt** — `drugs.index`/`drugs.content` regenerated from
  the curated `DrugInfo/` (2,495 entries), round-trip verified, cross-checked
  1:1 against the folder tree; all 16 garbage generics confirmed gone from the
  index and both renamed cards present.
- Library: **2,495 cards** (was 2,509). Gates: Core 87/87, LLM 30/30, device
  build 0 errors / 0 warnings.

## Shipped (v5.13.0 / build 117): fourth-pass audit fixes + 20 improvements

Fourth clean-audit pass over everything the third pass touched: all 20 findings
fixed, plus 20 improvements. Gates: Core 87/87, LLM 30/30, device build 0 errors / 0 warnings.

### Audit fixes (all 20)
- **AppRouter deep links (F9/F10):** drug cards opened via Siri/search now carry the
  drug name (was an empty sheet title), and the "Calculators" tab in reference
  search actually shows the calculator list.
- **Manifest integrity guardrails:** `ManifestIntegrityTests` (5 tests) run against
  the real bundled manifest — no duplicate rows, no missing/orphan files, every
  ported spec resolves, mapping round-trips.
- **Calculator matching:** `CalculatorManifestMapping` reverse lookup (case-insensitive
  stems + PERC / MeanVascPres / TBW_Watson remaps) — the P0 native-rendering fix
  from the third pass, now regression-tested.
- **Manifest deduped 174 → 172 rows** (SodiumHyperglycemiaKatz exact dup;
  WHOInfantWeightForLength title-spacing dup); user-facing counts updated.
- **DrugNamesFile extracted** from `DrugNameIndex` with its own test suite — the
  monograph-name parsing (generic + brand names) is now unit-tested in Core.
- **Donations rewritten for the iOS 27 SDK:** the `IntentDonation` protocol API was
  removed; `IntentDonations` now donates real shortcut invocations via
  `IntentDonationManager.shared.donate(intent:)` — Siri Suggestions re-run the
  actual OpenDrugCard/OpenCalculator intent with the resolved entity.
- **ViewBuilder `.task` fix:** the donation task attaches through a `Group` wrapper
  in `ClinicalCalculatorDetailView` (modifiers can't chain onto if/else builders).
- All third-pass findings (native calculator routing, dedupe, mapping order,
  force-unwraps, dead code) verified fixed and covered by tests.

### Improvements (20)
1. Provenance link: native calculator detail keeps a toolbar link to the live
   Merck monograph — native rendering no longer loses the source.
2. Clear button on reference search (one tap to reset a query/scope).
3. Siri phrase gallery expanded to 17 curated phrases (`AppShortcutsProvider`).
4. Drug entity display caps brand names at 3 (+N more) — readable Shortcuts picker.
5. Entity SF Symbol thumbnails mirror the in-app sidebar icons (Spotlight/Siri).
6. Donations throttled to once per entity per launch; drug cards donate only after
   the monograph loads (no donations for failed loads).
7. `DrugNameIndex` candidate scan cached — donation lookups are dictionary hits.
8. Calculator triage tooling: `scripts/triage_calculators.py` → `calculator_triage.csv`
   (172 sources: 36 ported rows, 136 to port — 39 simple-formula, 1 moderate,
   37 multi-branch, 59 table-lookup; 104 need validated number ranges, 16 are
   multiChoice candidates) — the porting roadmap for the next batch.
9. `WatchCalculatorCatalog` titles/ids are the single source for intent entities
   and donations — no drift between Siri and the app.
10. Plan document brought current (checkboxes, scope notes, Phase B status).
11. Stale TODO resolved: MedCalcData_Pediatrics.swift entry marked stale (file was
    removed back in v5.4.6 when the HTML calculator collection landed).
12. `IntentDonations` is `@MainActor` — concurrency-clean under Swift 6 mode.
13. Calculator detail toolbar shows only when a Merck URL exists (no dead button).
14. Search-results sheet passes through the resolved drug entity, not just the name.
15. Reference-search scope enum documented as pending (UniversalSearchManager has
    no scopes yet) instead of half-implemented.
16. Triage script's spec-id scrape scoped to the catalog files only (lab/CodeBlue
    ids no longer leak into the ported count).
17. `CalculatorManifestMapping` handles manifest ids with *and* without extension.
18. Donation failures are fire-and-forget — a failed donate never touches the UI.
19. Zero-warning policy enforced on the release build (fixed 3 new warnings the
    donation rewrite introduced).
20. Release notes rewritten for TestFlight testers (below).

## v5.13.0 (build 117): third-pass audit fixes — native calculators now render natively

All eight findings from the third-pass clean audit (`CLEAN_CODE_AUDIT.md`),
implemented same day:

1. **P0 fixed — native-first calculator routing now fires on iPhone.**
   `ClinicalCalculatorDetailView.nativeSpec` compared spec ids (`"MELD"`)
   against manifest ids *with extension* (`"MELD.htm"`) — never a match, so
   all calculators silently rendered in WKWebView. It now resolves through
   the new `CalculatorManifestMapping.specID(forManifestFile:specIDs:)`
   reverse lookup (case-insensitive stems + the PERC / MeanVascPres /
   TBW_Watson remaps). The 36 ported specs (37 manifest rows — TBW_Watson
   owns two) render natively; Siri's "open calculator" deep links included.
2. **Manifest deduped: 174 → 172 rows.** Two duplicate rows removed
   (`SodiumHyperglycemiaKatz.htm` exact dup; `WHOInfantWeightForLength.htm`
   title-spacing dup) — the list had been showing both calculators twice.
   `count` field and all user-facing counts updated (watch footer, README).
3. **Regression tests** (`ManifestIntegrityTests`, 5): no duplicate rows, no
   missing files, no orphan files (disclaimer whitelisted), every ported spec
   resolves to a row, forward/reverse mapping round-trips — all run against
   the real bundled manifest in the Core suite.
4. **Mapping preference order honored** (finding 2): `matchingFileName`
   iterates remap stems in documented order instead of manifest order
   (reversed-fixture test added); `DrugNameMatcher.rank` force-unwraps
   removed (finding 3); orphaned `send()` doc comment restored in
   `AssistantChatView` (finding 4).
5. **Dead code removed** (finding 5): the calculator list's cold-launch
   retry was unreachable while `ClinicalCalculatorCatalog.load()` is
   synchronous — dropped, with a comment saying why.
6. **Drift guards** (findings 6–7): `ReferenceSectionEntity` ↔
   `ReferenceRouteSection` now fail loudly in debug builds and via a
   compile-time exhaustive switch; a `.search` route whose query equals the
   current search text now drives `UniversalSearchManager` directly instead
   of no-opping.

Gates: Core **77/77** (was 69), NurseVaultLLM 30/30, unsigned Release device
build (iOS + watch) `BUILD SUCCEEDED` with no app-code warnings.

## v5.13.0 (build 117): Siri / App Intents integration (Part A, Phases 0–1)

Voice + Shortcuts entry points into the bundled references (plan:
`SIRI_AND_NATIVE_CALCULATORS_PLAN.md`):

1. **Route bus** — `AppRouter` in NurseVaultCore (`@MainActor @Observable`,
   `AppRouter.shared`, injected via `.environment`): intents enqueue
   value-typed `ReferenceRoute`s with identity-string payloads; RootView /
   ClinicalCalculatorListView / AssistantChatView consume them on appear or
   `routeID` change, so cold launches (the intent runs before any view
   exists) and warm apps both work. Drug routes arriving mid-library-load
   retry when the last reference finishes loading.
2. **Five intents** (`Sources/iOS/Intents/`): `OpenDrugCardIntent`
   (queryable drug entity over all 2,509 cards — generic + brand names via
   a standalone `DrugNameIndex` bundle scan, no @MainActor dependency),
   `SearchReferenceIntent`, `OpenReferenceSectionIntent`,
   `OpenCalculatorIntent` (native specs; spec-id → manifest-row mapping in
   Core's `CalculatorManifestMapping`, incl. the PERC / MeanVascPres /
   TBW_Watson remaps and the native-only ShockIndex), `AskAssistantIntent`
   (prefills + sends in the library-wide chat only — the drug-card chat
   never hijacks a global route). All `openAppWhenRun`; voice output stays
   navigational — Siri never speaks clinical values.
3. **Shortcuts gallery** — `NurseVaultShortcuts` (AppShortcutsProvider).
   Free-text String parameters can't be phrase-interpolated (the metadata
   processor allows AppEntity/AppEnum only), so search/ask use static
   phrases and Siri prompts for the text after launch.
4. **Tests** — Core 69/69 (was 47): AppRouter contract, drug-name ranking
   (exact > prefix > word-prefix > contains, folded), calculator mapping.
   Device build verified (`BUILD SUCCEEDED`, AppIntents metadata exported).

Deferred per plan: `CalculateWithIntent` + donations (Part B dependency),
watchOS companion (Phase 3), search-scope parameter (UniversalSearchManager
has no scopes yet).

## v5.12.0 (build 116): Davis 16th ed. + card curation + native calculators (Dec 19, 2026)

Release prep after the Davis import (section below) and the second-pass clean
audit:

1. **Drug-card curation** (`a7e70ba`, `93987bf`) — 35 pronunciation-respelling
   duplicate folders merged away per `.dedupe_plan.json` (all 35 pairs verified
   applied: respelling folder gone, healthy card kept), Magnesium Sulfate card
   added, OCR name artifacts fixed (Daclatasvir/Daklinza and siblings), orphan
   `DrugInfoIV` dataset deleted. Library: **2,509 cards**; watch
   `drugs.index`/`drugs.content` rebuilt and cross-checked 1:1 against
   `DrugInfo/` (the two "Smallpox" rows are JYNNEOS and ACAM2000 — distinct
   vaccines, brands carried in the index `extra` field).
2. **Native calculators** (`258e45c`) — 21 new specs transcribed from the
   Merck HTML sources (36 native total, was 15); shared
   `NativeCalculatorDetailView` in NurseVaultCore; iPhone routes native-first,
   WebView only for unported calculators; 17 new tests (Core 47/47).
3. **Second-pass audit fixes** (`4a0dd8b`, `484a50f`) — findings 1, 3–6:
   `.asc/` release archives untracked (3.5 GB, kept locally), build scripts
   derive ROOT from `__file__`, ModelDownloader release URLs hardened, watch
   calculator footnotes, 28 decorative icons hidden from VoiceOver. UI-test
   target verified in pbxproj; scheme wiring left as a GUI step.
4. **Version** — 5.12.0 (116) across app/watch/widget (`93987bf`); TestFlight
   build uploaded via `fastlane upload`.

## Davis's Drug Guide 16th ed. hybrid import + clean-audit fixes (Dec 19, 2026)

The new `Davis drug guide.pdf` (16th ed., 2019) was imported into the drug
reference with a hybrid rule — newer Merck/Elsevier cards were kept, only
Davis-sourced/thin cards were replaced, and 11 drugs with no card were
created (2,543 cards after also deleting 14 OCR-fragment duplicate folders):

1. **Import** — `scripts/import_davis16.py` segments monographs on title
   lines (the PDF's running headers are unreliable), matches generics by
   exact/fuzzy/brand, and gates replacements on section completeness.
   165 cards replaced, 11 created, 360 kept, 5 skipped (ambiguous).
2. **Parser** — `DrugInfoParser` extracted from `DrugReference.swift` into
   NurseVaultCore with unit tests (Merck, Davis 19th/16th, malformed);
   Davis `Pharmacokinetics`, `Interactions`, and `Evaluation / Desired
   Outcomes` now render as their own sections.
3. **Watch** — `drugs.index`/`drugs.content` rebuilt (2,543 entries,
   round-trip verified); `build_watch_reference.py` no longer relies on
   `Path.read_bytes` (broken in some Python sandboxes).
4. **Fresh clones** — the llama.cpp xcframework is now a checksummed remote
   SwiftPM binary target (b13037) instead of a gitignored local copy.
5. **Privacy/accessibility** — `PrivacyInfo.xcprivacy` added for app, watch,
   and widget (no tracking, no data collected); one unlabeled macOS
   sidebar toggle labeled. See `CLEAN_CODE_AUDIT.md`.


## DSM-5-TR: F41.8 / F41.9 anxiety entries added (Dec 18, 2026)

The last two gaps in the bundled DSM-5-TR dataset are closed:

1. **F41.8 Other Specified Anxiety Disorder** and **F41.9 Unspecified
   Anxiety Disorder** — new entries in `DSM5TR/` (verbatim slices of the
   canonical source text at repo root, same format as every other entry).
2. **Index** — `dsm5tr_index.json` now lists 56 entries (was 54), book order
   after F06.4, specialty "Anxiety Disorders".
3. **Watch parity** — `scripts/build_watch_reference.py dsm` regenerated
   `dsm.index`/`dsm.content` (56 rows, brotli round-trip verified); the watch
   DSM-5-TR list and detail now include both entries like Merck/drugs.
4. iOS universal search picks them up automatically (index + folder bundle).


## Code Blue tab: built-in ACLS + PALS algorithm content with drug dosing

The existing **Code Blue** vault section now ships with new built-in
resuscitation material instead of starting empty:

1. **Built-in ACLS algorithm** (`CodeBlueContent.adultACLS`) — 2025 AHA adult
   ACLS for cardiac arrest: high-quality CPR, shockable-rhythm (VF/pVT) workflow
   with single-shock/immediate-CPR dosing, epinephrine dosing, amiodarone/lidocaine
   therapy, and asystole/PEA care.
2. **Built-in PALS algorithm** (`CodeBlueContent.pediatricPALS`) — 2025 AHA PALS
   for pediatric cardiac arrest: weight-based defibrillation dosing (2 J/kg →
   4 J/kg → up to 10 J/kg or adult dose), epinephrine 0.01 mg/kg dosing, amiodarone
   5 mg/kg bolus, lidocaine, and atropine for bradycardia.
3. **Drug dosing** — epinephrine, amiodarone/lidocaine, atropine, and the other
   vasopressor/antiarrhythmic dosing used during the algorithms, kept alongside
   the steps that use them.
4. **Seeding** (`Library.ensureCodeBlueContent()`) — fresh installs get the
   built-in documents through the existing default-section seeding; installs that
   already have a vault get the built-in documents added to their existing Code
   Blue section when missing (no vault reset required).
5. **Sync/search** — content flows through the existing vault path (`VaultDoc`
   notes), so it is offline-first, private-CloudKit-synced, and picked up by the
   universal search index with no further wiring.

---

## Book import: loading bar, real import, searchable text — v5.3 (build 84)

The book ingestion engine was non-functional: file-picked URLs are
security-scoped on iOS, and the old code started the scope in the
*synchronous* caller, then `defer` stopped it before the async extraction
ran — so every file read silently failed and no book was ever added.

1. **Fixed the import path** (`BooksView`, `ImportView`): the scope is now
   opened inside the engine's own reads and in `FileSupport.importFileAsync`
   (a new nonisolated wrapper so the blocking file read runs off the main
   actor). Imported books are saved with their text in `extractedText`
   (`Library.addDocument` gained the parameter) — the searchable-content
   field — and the search index now also indexes persisted `extractedText`
   for document kinds it classifies as `.other` (notably RTF books).
   Result: PDF/txt/RTF books are added *and* searchable from the universal
   search bar, including on the watch.
2. **Loading bar**: new shared `BookImportState` + `BookImportProgressOverlay`
   used by both Books and Import views; the engine reports ~100 progress
   ticks for PDFs (page-based) and coarse start/finish for text/RTF. Failed
   imports surface an error alert (scanned PDFs without a text layer get a
   specific message).
3. **Labs (tables tab) expanded**: Normal Lab Values now covers 15
   categories / ~70 tests, each with a plain-language description of what
   the test measures — electrolytes, renal, glucose/endocrine, hepatic,
   pancreatic, lipids, CBC, coagulation (+fibrinogen), cardiac, plus six new
   groups: blood gas (pH/PaCO2/PaO2/HCO3/base excess/SaO2/lactate),
   urinalysis, iron & bone (iron/TIBC/ferritin/vitamins/PTH), hormones
   (thyroid/cortisol/sex hormones/prolactin/hCG), tumor markers, and CSF.
   Ranges sourced from Medscape normal-adult values, NBME, and nursing
   references. The **watch** Lab Reference now renders all of it correctly
   (the earlier build showed nothing for lab values) in a vertical
   label/range/description layout, with all attribution sources listed.
4. **Code audit follow-through** (Nov 3 audit, committed in the previous
   build): all targets — iOS, watch, widget, macOS — build with 0 errors /
   0 warnings; also fixed a CZUR scan-state desync in ImportView (the view
   now observes the shared flow instance its progress UI depends on).
5. **DSM-5-TR dataset committed**: the 54 disorder text files that the
   index referenced but git never tracked (3.1 MB) are now in the repo,
   so a fresh clone builds the complete app.
6. Housekeeping: README (sidebar table, books) and the GitHub Pages site
   (What's New) updated for the release; fastlane metadata-validation
   ignore for the untracked helper folders.

---

## Universal Search UI fixes (from user screen recording, iOS 26)

Three layout/UX defects in the universal search flow, all fixed:

1. **Search field covered sidebar rows.** The system `.searchable` field,
   in the new iOS 26 design, floats in a Liquid Glass container at the
   *bottom* of the sidebar; list rows scrolled behind it and text showed
   through the glass. Replaced with `VaultSearchField` (new file
   `Sources/iOS/Search/VaultSearchField.swift`), a rounded field pinned
   above the sidebar list on iOS. macOS keeps the system `.searchable`.
2. **Back button overlapped the "Search Results" title.** On iOS 26 the
   floating glass back button spills below the navigation bar onto a large
   title. The results title is now inline (iOS only).
3. **Typing was cut off after two characters.** The results were shown by
   flipping the sidebar `selection` to `.searchResults`, which yanked the
   user off the search field. The collapsed split view now uses
   `preferredCompactColumn`: from 2 characters the detail column (results)
   is preferred without touching `selection`; the results screen carries its
   own copy of the search field (shared `localSearchText` binding) that
   re-focuses on appear, so the keyboard and field persist while results
   refine. Choosing a section or a result clears the query and restores the
   previous column behavior.

Also: `-debugSearch <text>` DEBUG launch argument for headless search
verification on the simulator; UI-test search helper now finds the plain
TextField on iOS. Verified on an iOS 27 simulator: sidebar, results, and
no-results states; iOS + macOS builds pass.

### Follow-up (same day): search results open the *specific* item

Selecting a result used to land on the category root (e.g. all 2,383 drugs)
instead of the chosen item. Now:

- `DrugReferenceView` / `MerckManualView` / `DsmManualView` take an
  `initialEntry` (+ `onEntryOpened`), convert their stacks to value-based
  navigation, and push the chosen entry on appear (filtering the list to it,
  so going back shows a short relevant list).
- Document results push a new `VaultDocRef` (persistent-ID URI) onto the
  vault stack owned by `RootView`; the destination resolves it via a new
  `Library.doc(withPersistentURI:)` fetch, with an in-memory-object fallback
  for OS versions whose SDK removed `NSPersistentIdentifier` (iOS 27 SDK
  note: URI→ID now goes through
  `NSPersistentStoreCoordinator.managedObjectID(for:)`, iOS 18+/macOS 15+).
- `-debugSelectResult <text>` DEBUG launch argument verifies the flow
  headlessly. Verified on the iOS 27 simulator: drug detail and DSM detail
  open directly from a search selection.

### Follow-up 2 (same day): calculators open the specific calculator

The same category-root problem applied to calculators: the deep-link handler
extracted the calculator ID and then threw it away, landing on all 174
items. The calculator stack is now value-based in RootView
(`calculatorPath` + `navigationDestination(for: CalculatorInfo.self)`),
search selection and `nursevault://calculator/<id>` deep links push the
specific calculator, and `CategoryListView` gained a name/category search
field that filters to the chosen calculator on appear. Verified on the iOS
27 simulator: selecting a BMI result opens the BMI calculator.

---

# Changes Summary — Nurse Vault (Oct 7, 2026)

## 1. GitHub Pages URLs (Marketing & Privacy)

**URLs:**
- Landing page: `https://woodzieman.github.io/NurseVault`
- Privacy policy: `https://woodzieman.github.io/NurseVault/privacy.html`

**Files changed:**
- `README.md` — Updated privacy policy link from local to external GitHub Pages URL
- `fastlane/metadata/en-us/marketing_url.txt` — `https://woodzieman.github.io/NurseVault`
- `fastlane/metadata/en-us/privacy_practice_url.txt` — `https://woodzieman.github.io/NurseVault/privacy.html`
- `fastlane/metadata/en-us/subtitle.txt` — "Offline Clinical Reference"
- `fastlane/metadata/en-us/promotional_text.txt` — "Private. Offline. No accounts."
- `fastlane/metadata/en-us/support_url.txt` — `https://woodzieman.github.io/NurseVault`
- `fastlane/metadata/en-us/description.txt` — App store description
- `fastlane/metadata/en-us/release_notes.txt` — Release notes

## 2. iPhone Image Zoom Fix

Added `ZoomableImageView` supporting:
- Pinch-to-zoom (1x to 4x) via MagnificationGesture
- Pan when zoomed in via DragGesture
- Double-tap to reset with spring animation

Changed `DocDetailView.swift` line 88: `VaultImageView` → `ZoomableImageView`

## 3. Apple Watch Fix — Sections, Documents & Navigation

The watch now reads document metadata from a summary file written by the main app,
instead of relying on its own empty Core Data store.

**New types (VaultModels.swift):**
- `WatchSection` — Identifiable: name, icon
- `WatchDoc` — Identifiable: title, fileName, mimeType, noteText, addedDateISO, sectionName, sectionIcon

**New summary (StoreLocation.swift):**
- `WatchVaultSummary` — JSON-serializable: sections array, documents array

**Library changes:**
- `watchSummary` — Loaded from App Group file on watchOS
- `writeWatchSummary()` — Writes structured metadata
- `watchSections` / `watchDocs` / `watchDocs(matching:)` / `watchDocs(in:)` — Computed properties returning Core Data data on iPhone/Mac, or summary data on watch

**Watch views (NurseVaultWatchApp.swift):**
- `WatchHomeView` — Uses `library.watchSections`
- `WatchDocListView` — Uses `WatchSection`, `library.watchDocs(in:)`, `library.watchDocs(matching:)`
- `WatchSearchView` — Uses `library.watchDocs(matching:)`
- `WatchDocDetailView` — Now takes `WatchDoc`, displays notes and metadata

## 4. Watch Zoomable Image (package-level)

`WatchZoomableImageView` moved to `VaultViews.swift` (public, `#if os(watchOS)` block).

---

## Build Status
- ✅ `NurseVaultCore` package — builds clean
- ✅ `NurseVault` iOS — builds clean (iPhone 18 Pro simulator)
- ⏭️ `NurseVault Watch` — watch simulator not available (core package compiles for watchOS)

---

# Changes Summary — Nurse Vault v4.4 (Oct 27, 2026)

## Cranial Nerve Search Fix

**Issue:** Searching for "cranial" or "cranial nerves" in the Merck Manual reference returned no results, even though the cranial nerve assessment topic was included in the index.

**Root Cause:** The empty state overlay in `MerckTopicViews.swift` showed "No Results" when content hits were empty, but didn't account for name/title matches found by `nameHits(for:)`. When searching for terms that matched topic names but not file contents, valid results were hidden behind the "No Results" overlay.

**Fix:** Changed the empty state condition from checking only `contentHits.isEmpty` to checking `visibleHits.isEmpty`, which includes both content and name/title matches. Now searches correctly show all matching topics regardless of whether they match by name or content.

**Files changed:**
- `Sources/iOS/MerckManual/MerckTopicViews.swift` — Fixed empty state condition in search results view

## App Store Upload (v4.4, build 68)

Uploaded to App Store Connect using the `asc` CLI:
- Version: 4.4
- Build number: 68
- Archive path: `.asc/artifacts/NurseVault-4.4.xcarchive`
- IPA path: `.asc/artifacts/NurseVault-4.4.ipa`
- App ID: 6816576078

**Upload workflow documented in README.md:**
```bash
# Bump version
asc xcode version edit --version "4.4" --build-number "68"

# Archive and export
asc xcode archive --project "NurseVault.xcodeproj" --scheme "NurseVault" \
  --configuration Release --clean --archive-path ".asc/artifacts/NurseVault-4.4.xcarchive" --overwrite
asc xcode export --archive-path ".asc/artifacts/NurseVault-4.4.xcarchive" \
  --ipa-path ".asc/artifacts/NurseVault-4.4.ipa" --overwrite

# Upload to App Store Connect
asc publish appstore --app 6816576078 --ipa ".asc/artifacts/NurseVault-4.4.ipa" --version 4.4 --wait
```

**Note:** The `asc publish appstore` command may report an error about "cannot create a new version" even after successful upload. Verify by checking the builds list: `asc builds list --app 6816576078 --platform IOS --output table`

---

# Changes Summary — Nurse Vault (Oct 28, 2026)

## 1. Watch Drug/Merck/DSM Detail: White Box + "(N/M)" Split — Fixed (Bug #1)

User-reported: watch Drug Reference detail showed an omnipresent white panel
blocking most content, plus a "(1/2)" split with a Prev/Next footer.

**Root cause:** an uncommitted intermediate revision of
`WatchReferenceDetailView` (Sources/Watch/WatchDrugReference.swift) paged the
entry at an 8 KB cap and painted a large `Color.white.opacity(0.9)` panel over
the scroll content (white body text on it → unreadable).

**Fix (clean removal, no page hack):**
- Deleted the dead pagination machinery (`pageIndex`/`pageSize`/`totalPages`/
  `pageRange`/`pageText`/`paginatedTitle` + ZStack + sticky footer).
- The entry now renders as one long `Text` in a `ScrollView` — no cap, no
  footer, adapts to light/dark automatically. "View continued" link, error and
  loading states retained.
- The shared `bodyText(for:)` header strip now also skips DSM header lines
  (`ICD-10-CM:`, `DSM-5-TR CONTENT:`); drug/Merck files never carry those.

**Verified on Apple Watch Series 12 simulator (watchOS 27):** new DEBUG
deep-jump hook (`-debugDetail <dataset> [title]`) + `simctl io screenshot`:
`guanFACINE` (drugs), a Merck diabetes topic, and a DSM entry all render
readable white-on-dark with no panel and no "(N/M)".

## 2. DSM-5-TR Reference: Data Fixes

- `DSM5TR/Condition.txt` was a bad extraction (source name wrapped across two
  lines): misnamed "Condition" and over-extracted through the rest of the
  anxiety chapter (133 KB). Renamed to
  `Anxiety_Disorder_Due_to_Another_Medical_Condition.txt`, truncated at the
  next-disorder boundary (matching every other file's convention), title +
  index entry updated (F06.4). All 54 index entries re-verified to resolve in
  the built iOS bundle.
- The "3 malformed ICD codes" (F15.920/F16.983/F17.203) from the earlier
  audit were a false positive — they are valid ICD-10-CM codes. No change.
- `DSM5TR_full/` (201 empty `[Criteria extracted from …]` stub templates) is
  **not** bundled anywhere; left on disk pending user decision (recommend
  delete).
- iOS DSM detail view now strips its metadata header (===/ICD/CONTENT label)
  via the cached body string, matching the Merck detail; previously it
  rendered the raw header lines.
- F41.8 Other Specified / F41.9 Unspecified Anxiety Disorder content existed
  only inside the Condition.txt bleed and is now gone from the dataset —
  proposed as 2 new entries (needs user go-ahead).

## 3. DSM-5-TR on the Watch (parity with Merck)

- `WatchReference.Name.dsm` + `WatchDsmReferenceView` ("DSM-5-TR" tab on the
  watch home; search placeholder "Disorder, symptom, or ICD code").
- `scripts/build_watch_reference.py` gained a `dsm` collector (titles/codes
  from `dsm5tr_index.json`; row `extra` = ICD code) → generates
  `Sources/Watch/Resources/WatchReference/dsm.index` (7 KB plain) +
  `dsm.content` (0.7 MB per-entry brotli, 54 entries) — auto-picked-up by the
  filesystem-synchronized Watch group. Round-trip verified by the script.
- Verified on watch sim: tab listed, 54 entries, detail shows ICD caption +
  clean body.

## 4. DSM-5-TR in Universal Search (iOS)

- `SearchResult.dsmTopic` case + row rendering (cross.case icon, "DSM-5-TR"
  category); `UniversalSearchManager` searches the DSM library alongside
  drugs/Merck/calculators/vault; selecting a hit opens the DSM-5-TR tab.
- `RootView` passes `dsmLibrary` into the manager + re-searches when the DSM
  library finishes loading (mirrors the Merck pattern).

## 5. Watch App: DEBUG Deep-Jump (testability)

- `NurseVaultWatchApp` `WatchHomeView` honors launch argument
  `-debugDetail <drugs|merck|dsm> [title]` (DEBUG builds) and opens that
  entry's detail directly — enables headless `simctl` screenshot verification
  (the watch simulator has no public UI-scripting API). Inert in Release.

## Build Status (Oct 28, 2026)

- `NurseVault` (iOS, iPhone 17 sim): **BUILD SUCCEEDED**
- `NurseVault Watch` (watchOS 27, Series 12 46mm sim): **BUILD SUCCEEDED**
  + installed/launched; drug, Merck, and DSM details verified by screenshot.

## 6. iPhone/iPad Layout: 2-Column Split + Safari-Style Menu Toggle (Bug #2)

User-reported: landscape iPhone showed a very narrow reference column plus a huge
empty third column (a stray "Select a Document" warning triangle) — poor use of
screen real estate; asked for a Safari-style way to hide the left menu.

**Root cause:** `RootView` used a 3-column `NavigationSplitView`, but every
reference/vault view owns its own `NavigationStack` inside the *content* column —
the *detail* column was a dead placeholder.

**Fix (Sources/iOS/RootView.swift):**
- Collapsed to **2 columns** (sidebar + detail): references and vault documents
  now fill the entire detail column (~70% of landscape width vs ~26% before);
  the dead placeholder column is gone.
- **Safari-style sidebar toggle**: `sidebar.leading` toolbar button (iOS) and
  ⌘0 (macOS) collapse/restore the menu column via `NavigationSplitViewVisibility`
  — hidden menu gives the reference 100% width.
- Sidebar width bounded on iOS (220–320 pt) so the content column stays dominant.
- DEBUG launch args for headless verification: `-debugSelect
  <all|drugs|calculators|merck|dsm|labs>` and `-hideSidebar` (inert in Release).

**Verified on simulators:** iPad 13" two-column layout, iPad with menu hidden
(full-width Merck Manual), iPhone 17 portrait single-column.

**Also (unblocks the macOS slice):** the multiplatform `NurseVault` target had
pre-existing macOS build breaks (committed code): unguarded
`navigationBarTitleDisplayMode` (LabsView ×3, CalculatorDetailView, ObstetricsView,
CategoryListView, EBMStatisticsView) and unguarded `.keyboardType(.decimalPad)`
(×11 across MedCalcEngine/EBMStatisticsView/OtherView). Added `#if os(iOS)`
guards + new `Sources/iOS/PlatformKeyboard.swift` with a `decimalPadKeyboard()`
cross-platform helper (no-op on macOS). macOS **BUILD SUCCEEDED** (was failing).

## 7. App Store Upload — v4.11, build 71 (Oct 29, 2026)

Shipped the Oct 28 work as a new App Store build.

- **Fixed a version-edit slip before archiving:** the earlier `asc xcode version
  edit --next-build-number` run had written `CURRENT_PROJECT_VERSION = 1` into the
  Release config (stale local max, not the remote-safe 71). Corrected to 71 and
  synced the stale Debug config to 4.11/71 as well. Watch + Watch Widget targets
  intentionally stay at 4.3/66 (inherited from project settings — the v4.10
  archive shipped the same values and App Store accepted it).
- Archive `NurseVault-4.11.xcarchive` (clean Release, `generic/platform=iOS`)
  → automatic-signing export → `NurseVault-4.11.ipa` (94 MB).
  Archive contents verified: app 4.11/71, embedded watch 4.3/66, `DSM5TR/`
  (54 files + index) in the app bundle, `dsm.index`/`dsm.content` in the watch app.
- **Uploaded to App Store Connect: build 71 `VALID`** (build ID
  `9b46d419-7d1e-4ce3-baac-0987418ad015`, App Store-eligible, TestFlight-ready,
  expires Jan 27, 2027).

**Not done (needs explicit go-ahead):** TestFlight distribution,
App Store review submission, version metadata updates.
