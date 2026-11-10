# CODE_AUDIT.md

NurseVault iOS / macOS Swift Code Audit

Generated: 2026-11-10

## 1. Executive summary

1. **[Critical] Orphaned Core Data inverse relationship segfaults on store load** — §5.1 — `Packages/NurseVaultCore/Sources/NurseVaultCore/VaultModels.swift:276-282`.
2. **[Critical] Unconditional scene-phase-triggered full library reload** — §5.2 — `Sources/iOS/RootView.swift:266-269`.
3. **[High] Stale async task state mutation in reference detail views** — §5.3 — `Sources/iOS/DrugReferenceViews.swift:257-265`, `Sources/iOS/DSMManual/DsmManualViews.swift:233-239`, `Sources/iOS/MerckManual/MerckTopicViews.swift:248-255`.
4. **[High] Detail-column navigation container churn** — §8.1 — `Sources/iOS/RootView.swift:146-215`.
5. **[Medium] Labs reference catalog force-subscript (fixed this session)** — §5.4 — `Sources/iOS/Labs/LabsView.swift:7`.
6. **[Medium] Topic-library dictionary construction traps** — §5.5 — `Sources/iOS/MerckManual/MerckTopicLibrary.swift:354`, `Sources/iOS/DSMManual/DsmTopicLibrary.swift:236`.
7. **[Medium] Library store class monolith** — §9.1 — `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:1-1081`.

## 2. Quick wins

- No blocking quick wins remain. The two highest-yield quick wins were completed this session: stale task guards (§5.3) and the Labs catalog force-subscript (§5.4). Debug `print` cleanup was not pursued because the codebase already routes through `Logger`/`OSLog`/`NSLog` in the audited paths.

## 3. Concurrency

### 3.1 Library mutation and reload boundaries

- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:30-120` (class declaration, `@MainActor @Observable`), `Library.reload(...)`, `markStoreLoaded()`.
- **What:** All `Library` state mutations and reload entry points are MainActor-isolated; background fetches use `NSPersistentCloudKitContainer` background contexts and hop back via `Task { @MainActor in ... }`.
- **Why:** Correct, but every future background callback must keep the hop; missed hops are a data-race/high-severity risk.
- **Action:** Keep `@MainActor` on all store-mutating methods; add audit for new callbacks.
- **Severity:** Low.

### 3.2 Task-group content scans

- **Location:** `Sources/iOS/DrugReference.swift:226`, `Sources/iOS/MerckManual/MerckTopicLibrary.swift:241`, `Sources/iOS/DSMManual/DsmTopicLibrary.swift:175`.
- **What:** Parallel content scans use `withTaskGroup`; each worker checks `Task.isCancelled`.
- **Why:** Cancellation is checked per entry; cache eviction still needs review.
- **Action:** Confirm cache/eviction ordering under cancellation.
- **Severity:** Low.

## 4. API modernity

- **What:** Clean `xcodebuild` Debug build produced no Swift compiler warnings for the NurseVault target after a clean build (only an AppIntents metadata-processing notice).
- **Why:** No deprecated API or modernisation targets surfaced.
- **Action:** Re-run before release builds; watch for `UIGraphicsImageRenderer`/`PDFOutline` deprecations flagged in commit `a411613`.
- **Severity:** Low.

## 5. Bugs / logic errors

### 5.1 Orphaned Core Data inverse relationship

- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/VaultModels.swift:270-290`.
- **What:** The `VaultFolder.parent` inverse relationship was wired for the child but the parent entity property was not appended, leaving an orphaned inverse; Core Data 27 segfaults during store load.
- **Why:** Critical — directly explains the first-launch crash root cause documented in `SESSION_HANDOFF.md`.
- **Action:** Keep explicit `properties.append(...)` for every inverse (pattern already applied; regression risk if model changes).
- **Severity:** Critical.

### 5.2 Scene-phase-triggered full library reload

- **Location:** `Sources/iOS/RootView.swift:264-270`.
- **What:** `.onChange(of: scenePhase)` calls `Task { await library.reload() }` on every `.active` transition.
- **Why:** Full reload re-indexes and rewrites the watch summary on each foreground return; combined with store load this is the leading suspect for the "fresh boot" symptom.
- **Action:** Consider coalescing reloads / skipping redundant reloads.
- **Severity:** High.

### 5.3 Stale async task state mutation

- **Location:** `Sources/iOS/DrugReferenceViews.swift:257-265`, `Sources/iOS/DSMManual/DsmManualViews.swift:233-239`, `Sources/iOS/MerckManual/MerckTopicViews.swift:248-255`.
- **What:** Detail-view tasks awaited content and then wrote state without an explicit cancellation check.
- **Why:** When the destination changes, `.task(id:)` cancels the prior task; stale writes can tear down or corrupt view state during drug/section switches.
- **Action:** Cancellation guards applied this session; keep them on future task additions.
- **Severity:** High.

### 5.4 Labs reference catalog force-subscript

- **Location:** `Sources/iOS/Labs/LabsView.swift:7`.
- **What:** `var reference: LabReference = LabReferences.all[0]` — unconditional array subscript.
- **Why:** Latent crash if the catalog ever becomes empty.
- **Action:** Fixed this session via `LabReferences.all.first ?? LabReferences.fallback`.
- **Severity:** Medium.

### 5.5 Topic-library dictionary construction

- **Location:** `Sources/iOS/MerckManual/MerckTopicLibrary.swift:354`, `Sources/iOS/DSMManual/DsmTopicLibrary.swift:236`.
- **What:** `Dictionary(uniqueKeysWithValues:)` used to group topics by specialty.
- **Why:** Traps on duplicate keys; grouping sources are dictionaries, so currently safe, but fragile.
- **Action:** Replace with `Dictionary(uniqueKeysWithValues:)` → safe grouped construction. **DONE** (2026-11-10): replaced with an explicitly sorted, de-duplicated key grouping; build green.
- **Severity:** Medium.

## 6. Security

- **What:** Camera usage description present (`NurseVault.xcodeproj/project.pbxproj:354,400`); camera/OCR content stays on-device; no network calls in the camera/OCR path.
- **Why:** No security findings requiring code change.
- **Action:** None.
- **Severity:** Low.

## 7. Performance

### 7.1 Library and content-scan hot paths

- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:1-1081`, `Packages/NurseVaultCore/Sources/NurseVaultCore/Search.swift:1-368`.
- **What:** Single store class (1081 LOC) plus search cache/PDF extraction scheduling.
- **Why:** Large cohesive class increases regression surface; search index maintained on reload.
- **Action:** Split store class by responsibility over time.
- **Severity:** Medium.

## 8. SwiftUI / UI

### 8.1 Detail-column navigation container churn

- **Location:** `Sources/iOS/RootView.swift:146-215`.
- **What:** `NavigationSplitView` detail content swaps between child-owned `NavigationStack`s (reference tabs) and RootView-owned `NavigationStack(path:)` (vault/search branches).
- **Why:** High — implicated in crash reports during section switches and drug-to-drug navigation.
- **Action:** Unify on a single navigation container ownership model.
- **Severity:** High.

## 9. Dead code / duplication / refactor

### 9.1 Store class monolith

- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:1-1081`.
- **What:** One class owns store load, sync, search index, watch summary, CRUD, imports.
- **Why:** 1081 LOC in one type; high edit risk.
- **Action:** Decompose by concern.
- **Severity:** Low.

### 9.2 Content-scan duplication

- **Location:** `Sources/iOS/DrugReference.swift`, `Sources/iOS/MerckManual/MerckTopicLibrary.swift`, `Sources/iOS/DSMManual/DsmTopicLibrary.swift`.
- **What:** Parallel content-scan implementations repeated across three libraries.
- **Why:** Duplication maintenance burden.
- **Action:** Extract shared scan helper.
- **Severity:** Low.

## 10. Cross-cutting recommendations

- Adopt a single navigation container ownership model for all detail content (§8.1).
- Keep task cancellation guards on all async state writes (§5.3).
- Coalesce foreground-return reloads (§5.2).

## 11. What was NOT audited

- Metal kernels and domain-specific algorithm correctness.
- Build settings / scheme configuration / Xcode project structure beyond shared schemes.
- Third-party SPM/CocoaPods internals.
- Deep test coverage.
- Localization correctness.
- Instruments-based performance profiling / runtime trace analysis.

## 12. Verification

- **§5.1** — open `Packages/NurseVaultCore/Sources/NurseVaultCore/VaultModels.swift`, lines 270-290; confirm inverse wiring.
- **§5.2** — open `Sources/iOS/RootView.swift`, lines 264-270; confirm scene-phase reload.
- **§5.3** — open `Sources/iOS/DrugReferenceViews.swift`, lines 255-266; confirm task/state ordering.
- **§8.1** — open `Sources/iOS/RootView.swift`, lines 146-215; confirm branch-level container swaps.

---

# Audit fixes applied this session (2026-11-10)

- **§5.3:** Added `Task.isCancelled` guards before committing async content into view state (Drug, Merck, DSM detail views).
- **§5.4:** Replaced force subscript with `LabReferences.all.first ?? LabReferences.fallback`; follow-up pass re-pointed the fallback itself away from the force subscript (`LabReferences.all[0]`), then to the catalog member directly.
- **§8.1 / §5.2:** Added `Logger` diagnostics around scene-phase reload and selection changes; task-start logging in drug detail.

# Audit fixes still recommended

- **§8.1:** Unify navigation container ownership (single `NavigationStack` model).
- **§9.1 / §7.1:** Decompose the 1081-line Library class.
