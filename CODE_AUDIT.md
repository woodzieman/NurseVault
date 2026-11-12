# CODE_AUDIT.md

NurseVault iOS / macOS Swift Code Audit

Generated: 2026-11-10 · **Updated: 2026-11-11** (second pass: concurrency sweep, dead-code sweep, import/search pipeline review, calculator investigation). Scope: `Sources/iOS/**` (iOS + macOS shared), `Packages/NurseVaultCore/**`, `AppUITests/**`; watch/widget targets and bundled data excluded. `CODE_AUDIT_BACKUPS/`, `.asc/`, `build/` excluded.

Findings cite `path/to/file.swift:LINE` so you can jump straight to them in Xcode. Numbering is stable across revisions; items fixed in the 2026-11-11 session are marked **DONE** with the session date.

## 1. Executive summary

1. **[Critical] PDF-extraction completion writes into a possibly-deleted Core Data object** — §5.6 — `Packages/NurseVaultCore/Sources/NurseVaultCore/Search.swift:233-237,337-350`. Deleting a PDF while its (non-cancellable, detached) extraction task is in flight can raise a "modify a deleted object" exception at completion. **DONE (2026-11-11)**: existence guard + cancellable extraction loop.
2. **[High] Unconditional scene-phase-triggered full library reload** — §5.2 — `Sources/iOS/RootView.swift:264-270`. Every foreground return re-fetches the whole vault and rewrites the App Group summary. **DONE (2026-11-11)**: coalesced via `reloadIfStale(maxAge:)`.
3. **[High] Detail-column navigation container churn** — §8.1 — `Sources/iOS/RootView.swift:146-215`. Reference tabs' child-owned `NavigationStack`s were destroyed/rebuilt on every tab switch. **DONE (2026-11-11)**: reference tabs are retained (built lazily on first visit) so their stacks survive tab switches.
4. **[High] Dead Books feature API** — §9.3 — `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:905-965`, `VaultModels.swift:38-47,313-372`. The Books UI/ingestion was removed 2026-11-05 but the store API, model properties, README claims, and a stale Search comment remained. **DONE (2026-11-11)**: Swift API removed (schema attributes kept for store compatibility); README corrected.
5. **[Medium] Folder import does synchronous file I/O on the main actor** — §7.2 — `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:806-880`, `Sources/iOS/DocListView.swift:466-486`. **DONE (2026-11-11)**: directory walk + file reads moved off the main actor.
6. **[Medium] Universal search re-scans raw document content on the main actor per keystroke** — §7.3 — `Sources/iOS/Search/UniversalSearchManager.swift:55-58`. Bypassed the cached normalized index and was not diacritic-insensitive. **DONE (2026-11-11)**: routed through `library.docs(matching:)`.
7. **[Medium] Vestigial `searchLock` with commented-out locking and no-op `withLock {}` calls** — §3.3 — `Search.swift:82-272`, `Library.swift:62`. **DONE (2026-11-11)**: removed (all state is MainActor-isolated).
8. **[Medium] Store class monolith** — §9.1 — `Library.swift:1-1081`. **DONE (2026-11-11)**: decomposed into `Library+Watch.swift`, `Library+Imports.swift`, `Library+CodeBlue.swift` extensions (organizational split, no behavior change).
9. **[Low] Triplicated parallel content-scan + snippet implementations** — §9.2 — Drug/Merck/DSM libraries. **DONE (2026-11-11)**: shared `VaultSearch.scanContent(...)` + `snippet(...)` in NurseVaultCore.
10. **[Low] Force-unwrap in `isValidDocument`** — §2.2 — `VaultModels.swift:167`. **DONE (2026-11-11)**.

## 2. Quick wins

- **§2.1 Delete the stray `CODE_AUDIT.` fragment at the repo root** — `CODE_AUDIT.:1-39`. Unreferenced duplicate of an earlier audit draft; superseded by this file. **DONE (2026-11-11)**: deleted.
- **§2.2 Force-unwrap in `isValidDocument`** — `VaultModels.swift:167`. `!fileData!.isEmpty` is guarded by the preceding nil check, but the `!` is a trap for future edits. **DONE (2026-11-11)**: optional chaining.
- **§2.3 Dead `AppLogging` enum** — `Configuration/AppLimits.swift:36-45`. Defined, never referenced (call sites use `Logger(subsystem:)` literals or `NSLog`). **DONE (2026-11-11)**: removed.
- **§2.4 Unused / duplicated `AppLimits` constants** — `Configuration/AppLimits.swift:15-28`. `saveRetryDelay`, `minContentSearchLength`, `maxPDFSearchSize` are never read (the real values are hardcoded in `Search.swift:35`, `DrugReference.swift:211`, `DsmTopicLibrary.swift`); the 5 s drop-provider timeout in `DocListView.swift:407` is hardcoded while `itemProviderTimeout = 30` sits unused. **DONE (2026-11-11)**: dead constants removed; DocListView now uses a named 5 s constant.

## 3. Concurrency

### 3.1 Library mutation and reload boundaries
- **Location:** `Library.swift` (class declaration `@MainActor @Observable`), `Library.reload(...)`, `markStoreLoaded()`.
- **What:** All `Library` state mutations and reload entry points are MainActor-isolated; background fetches use `NSPersistentCloudKitContainer` background contexts and hop back via `Task { @MainActor in ... }`.
- **Why:** Correct; missed hops in future background callbacks would be a data race.
- **Action:** Keep `@MainActor` on all store-mutating methods; keep per-callback review.
- **Severity:** Low. (No change.)

### 3.2 Task-group content scans
- **Location:** `DrugReference.swift:232-248`, `MerckTopicLibrary.swift` (contentScan), `DsmTopicLibrary.swift:170-196`.
- **What:** Parallel content scans use `withTaskGroup`; each worker checks `Task.isCancelled`.
- **Why:** Cancellation is checked per entry; correct.
- **Action:** Keep the guard on any new worker loops.
- **Severity:** Low. (No change; implementations now shared — §9.2.)

### 3.3 Vestigial `searchLock` with commented-out locking
- **Location:** `Library.swift:59-62` (property), `Search.swift:82-87,204,216-221,269-272,325-354` (commented `lock()/unlock()` lines, no-op `withLock {}` calls, "Must be called with searchLock held" doc comments).
- **What:** The search-cache lock is disabled: every real lock call is commented out, two `withLock` calls wrap empty blocks, yet the comments still describe an active locking protocol.
- **Why:** All search-cache methods are `@MainActor`-isolated (`extension Library`), so the lock is dead weight; the stale "held lock" comments invite a future maintainer to re-enable a half-protocol.
- **Action:** Remove the `NSLock` property, the no-op `withLock` calls, and the commented lines; correct the doc comments to state MainActor isolation. **DONE (2026-11-11)**.
- **Severity:** Medium.

### 3.4 Non-cancellable detached PDF-extraction tasks
- **Location:** `Search.swift:337-353` (`schedulePDFExtraction`).
- **What:** `Task.detached` does not inherit cancellation, so cancelling `inFlightExtractions[id]` (on document deletion) cannot stop an already-running `pdfText`/`normalize` detached task.
- **Why:** A 500-page extraction keeps running after its document is gone, then executes its completion writes — the race behind §5.6.
- **Action:** Check `Task.isCancelled` after each detached `.value` await and bail before any write; add a cancellation check to the `pdfText` page loop. **DONE (2026-11-11)**.
- **Severity:** High.

## 4. API modernity

- **What:** Clean `xcodebuild` Debug builds (iOS + macOS) produced no Swift compiler warnings (only an AppIntents metadata-processing notice). A few `NSLog` calls remain (all `#if DEBUG`-gated: `Library.swift` store load/save, `DsmTopicLibrary.swift:60-67`) while most logging uses `Logger`; the dead `AppLogging` enum has been removed (§2.3).
- **Why:** Cosmetic inconsistency only; no deprecated or removed APIs in scope.
- **Action:** Leave the DEBUG `NSLog` calls; re-run before release builds.
- **Severity:** Low. (No functional change.)

## 5. Bugs / logic errors

### 5.1 Orphaned Core Data inverse relationship
- **Location:** `VaultModels.swift:268-290`.
- **What:** The `VaultFolder.parent` inverse relationship needed an explicit `properties.append` on both sides; Core Data 27 segfaults on store load when an inverse is orphaned.
- **Why:** First-launch crash root cause (documented in SESSION_HANDOFF).
- **Action:** The `link(...)` helper applies the pattern to all four relationships; keep it for any model change.
- **Severity:** Critical. (Fixed in the 2026-11-10 session; no change.)

### 5.2 Scene-phase-triggered full library reload
- **Location:** `RootView.swift:264-270` (`.onChange(of: scenePhase)` → `Task { await library.reload() }`).
- **What:** Every `.active` transition (app switcher flick, call, Control Center) triggered a full vault re-fetch plus a watch-summary rewrite (`Library.reload` → `writeSummary` → App Group file + `WidgetCenter.reloadTimelines`).
- **Why:** Repeated heavy main-actor work and App Group disk writes on routine backgrounding; leading suspect for the "fresh boot" symptom.
- **Action:** **DONE (2026-11-11)**: `Library.reloadIfStale(maxAge: 60)` coalesces foreground-return reloads (records `lastFullReloadDate` on completion); CloudKit sync-import events still force a full `reload()` since they are the reason reloads exist.
- **Severity:** High.

### 5.3 Stale async task state mutation
- **Location:** `DrugReferenceViews.swift:257-265`, `DsmManualViews.swift:233-239`, `MerckTopicViews.swift:248-255`.
- **What:** Detail-view `.task(id:)` bodies wrote state after awaits without cancellation checks; a destination change cancels the prior task and the stale write could corrupt view state.
- **Action:** **DONE (2026-11-10)**: `Task.isCancelled` guards applied; keep them on future task additions.
- **Severity:** High. (No change.)

### 5.4 Labs reference catalog force-subscript
- **Location:** `LabsView.swift:7`.
- **What:** `var reference: LabReference = LabReferences.all[0]` — unconditional subscript on the catalog.
- **Action:** **DONE (2026-11-10)**: `.first ?? fallback`.
- **Severity:** Medium. (No change.)

### 5.5 Topic-library dictionary construction
- **Location:** `MerckTopicLibrary.swift` (grouping), `DsmTopicLibrary.swift:236`.
- **What:** `Dictionary(uniqueKeysWithValues:)` grouped topics by specialty; traps on duplicate keys (currently safe because grouping sources are dictionaries).
- **Action:** **DONE (2026-11-10)**: explicitly sorted, de-duplicated key grouping.
- **Severity:** Medium. (No change.)

### 5.6 PDF-extraction completion writes into a possibly-deleted document
- **Location:** `Search.swift:337-350` (`schedulePDFExtraction` completion: `updateSearchCacheAfterPDFExtraction` + `persistExtractedText`), `Search.swift:233-237` (`persistExtractedText` sets `doc.extractedText`), `Search.swift:59-70` (`pdfText` page loop — uncancellable).
- **What:** Extraction runs in `Task.detached` (no cancellation inheritance, §3.4). If the user deletes the PDF while extraction is in flight, the completion handler later reads `doc.extractedText` (allowed on a deleted object) and then **sets** it when the text differs — Core Data raises "attempt to modify a deleted object".
- **Why:** Rare but real crash: delete a >few-second PDF import immediately after it lands; the task outlives the document.
- **Action:** **DONE (2026-11-11)**: completion bails on `Task.isCancelled`; `persistExtractedText` and the cache write are guarded by `documentStillExists(id)`; `pdfText` checks `Task.isCancelled` per page.
- **Severity:** Critical.

### 5.7 Misleading `hasCloudKitEntitlement()` that always returns true
- **Location:** `Library.swift:281-289`.
- **What:** The function name promises an entitlement check but unconditionally returns `true` (the comment admits the real check is impossible without calling `CKContainer`).
- **Why:** `refreshAccountStatus()` guards on a constant `true` — the guard is dead logic and misleads readers into thinking an entitlement check exists.
- **Action:** **DONE (2026-11-11)**: guard removed; `accountStatus` callback already handles the no-entitlement case (`.noAccount`/error → `setCloudAvailable(false)`).
- **Severity:** Low.

## 6. Security

- **What:** `AuthKey_*.p8` is covered by `.gitignore` ("API Keys - NEVER commit") and `git log --all -- AuthKey*` confirms it was never committed; camera usage description present (`project.pbxproj`); camera/OCR is on-device; WKWebView loads only bundled `file://` Merck calculator pages (no arbitrary URL loading, no remote content); the Core Data store + SQLite sidecars are pinned to `NSFileProtectionComplete` after every load (`Library.applyDataProtection`). No hardcoded secrets found in `Sources/iOS` or `NurseVaultCore`.
- **Why:** No new security exposure.
- **Action:** None.
- **Severity:** Low.

## 7. Performance

### 7.1 Library and content-scan hot paths
- **Location:** `Library.swift:1-1081`, `Search.swift:1-368`.
- **What:** Single 1081-line store class; search index is maintained with a 3 s coalescing window and LRU-ish eviction.
- **Action:** **DONE (2026-11-11)**: class split into `Library.swift` + `Library+Watch.swift` + `Library+Imports.swift` + `Library+CodeBlue.swift` (same type, extension files — no behavior change). Indexing/coalescing unchanged.
- **Severity:** Medium.

### 7.2 Folder import reads files synchronously on the main actor
- **Location:** `Library.swift:806-880` (`importFolder` → recursive `importDirectory` calling `FileSupport.importFile` per file; `Library` is `@MainActor`), `DocListView.swift:466-486` (`importMultiple` → `FileSupport.importFile` per dropped file).
- **What:** Directory traversal and per-file `Data(contentsOf:)` reads (up to the 1 GB folder limit, 48 MB/file) run on the main thread; a large folder drop freezes the UI for the whole read.
- **Why:** Visible hitch during the primary "import a folder" workflow.
- **Action:** **DONE (2026-11-11)**: tree walk + file reads moved to a `nonisolated` async collector that returns plain `Sendable` values; the main actor only applies the results to the model (single save). Security scope still brackets the whole operation.
- **Severity:** Medium.

### 7.3 Universal search document hits re-scan raw content per keystroke
- **Location:** `Search/UniversalSearchManager.swift:55-58` (`.filter { title/noteText/extractedText localizedCaseInsensitiveContains }`).
- **What:** Document hits scan every vault document's full `noteText` + `extractedText` with a case-only (non-diacritic) `localizedCaseInsensitiveContains` on the main actor — ignoring the normalized search cache that `library.docs(matching:)` already maintains.
- **Why:** Full-content main-thread work on every debounced keystroke for vaults with large documents; inconsistent with the accent-insensitive behavior of the other three result types.
- **Action:** **DONE (2026-11-11)**: `docHits` now uses `library.docs(matching: query)` (cached, folded, sorted).
- **Severity:** Medium.

## 8. SwiftUI / UI

### 8.1 Detail-column navigation container churn
- **Location:** `RootView.swift:146-215` (detail `switch selection`).
- **What:** The detail column swaps between child-owned `NavigationStack`s (six reference tabs) and the RootView-owned vault stack; switching tabs destroyed and rebuilt each tab's stack (and in-flight view state) — implicated in the historical crash reports.
- **Why:** High — tab switches discarded pushed navigation and re-ran `onAppear` work; also a crash surface during fast switching.
- **Action:** **DONE (2026-11-11)**: reference tabs are retained in a `ZStack` (built lazily on first visit, hidden via opacity/zIndex when not selected) so their stacks and state survive; the vault/search branch remains the RootView-owned path. Verified on the iOS simulator: 12 rapid switches across all six tabs keep the retained set stable at 6 (log-verified via the DEBUG `-debugTabChurn` hook) and every tab renders; the three entry-driven views gained an `onChange(of: initialEntry)` so a retained (already-appeared) tab still opens a later universal-search choice.
- **Severity:** High.

## 9. Dead code / duplication / refactor

### 9.1 Store class monolith
- **Location:** `Library.swift:1-1081`.
- **What:** One file owned store load, sync, search, watch summary, CRUD, imports.
- **Action:** **DONE (2026-11-11)**: split into four extension files (see §7.1); the class itself is unchanged.
- **Severity:** Medium. (No further decomposition recommended at this size.)

### 9.2 Content-scan duplication across three libraries
- **Location:** `DrugReference.swift:207-280`, `MerckManual/MerckTopicLibrary.swift:224-280`, `DSMManual/DsmTopicLibrary.swift:159-210` — three near-identical `contentScan` worker-pool loops + `snippet` extractors.
- **What:** The same chunked `withTaskGroup` scan and snippet windowing are implemented three times with drifting details (worker constant file-scope vs inline; `context 120` vs default).
- **Why:** Maintenance burden; fixes must be applied three times.
- **Action:** **DONE (2026-11-11)**: shared `VaultSearch.scanContent(query:targets:fileURL:workers:) -> [String: ClosedRange<Int>]` and `VaultSearch.snippet(...)` in NurseVaultCore; the three libraries now map entries → file URLs and call the shared core.
- **Severity:** Low.

### 9.3 Dead Books feature API
- **Location:** `Library.swift:905-965` (MARK: - Books: `books`, `addBook`, `toggleBookmark`, `saveBookReadingProgress`), `VaultModels.swift:38-47` (book `@NSManaged` properties), `VaultModels.swift:313-372` (book convenience extension), `Search.swift:131-133` (stale "book ingestion engine" comment), `README.md` (Books still listed as a sidebar entry).
- **What:** The Books UI, category, and ingestion engine were removed 2026-11-05, but the store API and model surface survived; nothing in iOS, watch, or widget code references `addBook`/`books`/`isBook`/bookmarks.
- **Why:** Dead public API invites new callers to a feature that no longer exists; the README documents a sidebar entry that is gone.
- **Action:** **DONE (2026-11-11)**: Swift API removed. The **schema attributes** (`totalPages`, `currentPage`, `lastReadDate`, `bookmarksStr`) remain in `VaultModel.makeModel()` — existing user stores already contain them, and dropping model attributes that live stores use would break store loading. README sidebar table corrected; stale Search comment reworded.
- **Severity:** High.

### 9.4 Stale session artifacts
- **Location:** repo root: `CODE_AUDIT.` (stray fragment, §2.1), `NurseVault.xcodeproj/project.pbxproj.bak` + `project.pbxproj.bak.1793936717`, historical `DSM5TR_TODO.md`, `AUDIT_FIXES_SUMMARY.md`, `INVESTIGATION_SUMMARY.md`, `WATCH_REFERENCE_FIX.md`, `NURSE-VAULT-2.0-REWRITE-PLAN.md`.
- **What:** The `CODE_AUDIT.` fragment and the pbxproj backups are regenerable junk; the `*.md` history docs are intentional session records.
- **Action:** **DONE (2026-11-11)**: `CODE_AUDIT.` deleted; pbxproj backups removed (the `.bak` was tracked in 0d28e0c, the timestamped one was untracked); history docs **kept** (they are the project's changelog record).
- **Severity:** Low.

## 10. Cross-cutting recommendations

- Keep task-cancellation guards on all async state writes (§5.3) and on any new detached work (§3.4 pattern: bail after `.value`).
- Keep the navigation retention model for reference tabs (§8.1); any new reference tab must render inside the retained `ZStack`.
- Coalesce periodic refreshes (`reloadIfStale`, §5.2) rather than firing full reloads from lifecycle callbacks.
- Prefer the shared `VaultSearch` scan/snippet helpers over new per-library copies (§9.2).
- When removing a feature, remove the store-API surface too (§9.3 lesson); keep schema attributes for store compatibility.

## 11. What was NOT audited

- `Sources/Watch/**` and `Sources/Widget/**` (watchOS targets) — out of scope for the iOS audit pass.
- Bundled data files (`drugs.content`, Merck/DSM/Labs/clinical-calculator HTML) — content, not code.
- Build settings / scheme configuration / Xcode project structure beyond shared schemes.
- Deep test coverage, Instruments-based profiling, Metal, localization correctness.
- The 174 Merck calculator HTML pages (byte-identical to the live Merck Manual versions; verified in the 2026-11-11 calculator investigation).

## 12. Verification

- **§5.6 (Critical)** — `Search.swift:337-350`: completion handler ran `persistExtractedText` unconditionally after the detached `.value`; `persistExtractedText` (`Search.swift:233-237`) set `doc.extractedText` with only a value-diff guard, no liveness guard; `pdfText` (`Search.swift:59-70`) looped 500 pages with no cancellation check. `deleteDocument` (`Library.swift`) calls `context.delete` + save, so the captured `doc` can be deleted mid-extraction.
- **§5.2 (High)** — `RootView.swift:264-270`: `.onChange(of: scenePhase)` fired `Task { await library.reload() }` on every `.active`; `Library.reload` (`Library.swift`) unconditionally re-fetched and then `writeSummary()` wrote the App Group file + reloaded widget timelines.
- **§8.1 (High)** — `RootView.swift:146-215`: the detail `switch` instantiated six different child views (each owning a `NavigationStack`) — a `switch` branch change is a structural identity change, so SwiftUI tore down and rebuilt the selected tab's stack on every selection change.
- **§3.4 (High)** — `Search.swift:337-353`: `Task.detached` body cannot observe cancellation of the outer task; `pruneSearchIndex` cancellation therefore only blocked *new* extractions.
- **§9.3 (High)** — `git grep` across `Sources/iOS`, `Sources/Watch`, `Sources/Widget`: zero references to `addBook`, `library.books`, `toggleBookmark`, `saveBookReadingProgress`, `markAsBook`, or the book `@NSManaged` properties; only their own definitions remained.
- **§5.1 (Critical, 2026-11-10)** — `VaultModels.swift:268-290`: all four relationships pass through `link(...)`, which appends both sides to their entities.
- **§5.3 (High, 2026-11-10)** — `DrugReferenceViews.swift:257-265` etc.: `Task.isCancelled` guards present before state commits.

---

# Session log

- **2026-11-10** — first pass: §5.3 task guards, §5.4 Labs force-subscript, §5.5 safe grouping, §5.1 inverse wiring (prior), diagnostics for §5.2/§8.1.
- **2026-11-11** — second pass (this file): calculator root-cause fix landed in-tree first (bundle lookup + logging + cross-platform WKWebView + debug hooks, see SESSION_HANDOFF). Audit then applied: §2.1–2.4, §3.3, §3.4+§5.6, §5.2, §5.7, §7.2, §7.3, §8.1, §9.1, §9.2, §9.3, §9.4. All builds (iOS, macOS, Watch) green; simulator smoke tests: `-debugTabChurn` retention cycle (12 switches, set stable at 6), Lean Body Weight calc (170 cm → 64.68 kg), universal search (`acetaminophen` → drug hits).
