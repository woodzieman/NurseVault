# Nurse Vault Code Audit

Generated 2026-12-05. Scope: ~48 Swift files (~13,700 LOC excluding audit backups) across all four targets — **NurseVault** (iOS/macOS), **NurseVault Watch**, **NurseVault Watch Widget**, and the `NurseVaultCore` SPM package. This pass extends the 2026-11-11 audit to the previously-excluded watch/widget targets plus a fresh sweep of the core package, import pipeline, and SwiftUI layer. `CODE_AUDIT_BACKUPS/`, `.asc/`, `build/`, and bundled data are excluded.

Findings cite `path/to/file.swift:LINE` so you can jump straight to them in Xcode. Each item has a recommended action. **All findings have since been implemented — see §13 for the per-item status log (2026-12-05).** Compiler ground truth: clean Debug builds of all three app schemes produced **no Swift warnings** except two unused-`let` warnings (§2.1); the watch and widget targets built warning-free.

The previous audit (archived at `CODE_AUDIT_BACKUPS/2026-11-11/CODE_AUDIT.md`) is superseded by this file; its verified fixes were spot-checked as still in place (PDF-extraction cancellation guards, ZStack tab retention, shared `VaultSearch` scan helpers).

---

## 1. Executive summary

Top items to address, in priority order:

1. **[High] Watch reference cache holds up to a 50 MB blob with non-functional eviction** — §7.1 — `Sources/Watch/WatchReferenceStore.swift:263-497`. The whole `.content` file is slurped into RAM and the "prevent OOM" machinery (`setupAutomaticEviction`) has zero callers; watch-OOM risk on memory-constrained devices.
2. **[High] Store-load failure marks the vault ready anyway** — §5.1 — `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:96-116, 212`. In release builds a failed `loadPersistentStores` produces an empty vault with no error state and fresh writes into a context whose store may not exist.
3. **[High] Core Data save failures are never surfaced; folder import reports success after a failed save** — §5.2 — `Library.swift:410-423`, `Library+Imports.swift:9-28, 214-221`. Disk-full/corruption failures are invisible and the user is told "Imported N documents" while nothing persisted.
4. **[High/Security] Watch summary JSON carries clinical note text but escapes NSFileProtectionComplete** — §6.1 — `Packages/NurseVaultCore/Sources/NurseVaultCore/StoreLocation.swift:86-91, 175-185`. The store files are pinned to complete protection, but the App Group summary (titles + full `noteText`) is written with default protection — readable while the device is locked.
5. **[High] DSM content search lacks debounce and cancellation guards its siblings have** — §5.3 — `Sources/iOS/DSMManual/DsmManualViews.swift:98-107`. Every keystroke triggers an un-debounced full-content scan, and a stale scan can overwrite newer results.
6. **[High] Folder import buffers up to 1 GB of file data in RAM, then applies + saves on the main actor** — §7.2 — `Library+Imports.swift:69, 129-146, 184-215`. Memory spikes and UI stalls proportional to folder size during the primary import workflow.
7. **[Medium] Oversize-import errors are misreported as "unreadable" and size-less sources load unbounded** — §5.4 — `Packages/NurseVaultCore/Sources/NurseVaultCore/FileSupport.swift:64-77`. The catch-all rethrows its own `fileTooLarge` error as `.unreadable`; when resource values are unavailable the pre-check is skipped and `Data(contentsOf:)` loads any size fully into RAM.
8. **[Medium] Search-cache byte cap is unreachable — eviction requires BOTH limits exceeded** — §7.3 — `Search.swift:246-255`. A vault under 200 entries with large extracted text never evicts; jetsam risk on phones.
9. **[Medium] Index maintenance materializes every stale document's `fileData` (up to 48 MB external blob) just for a nil check, on the main actor** — §7.4 — `Search.swift:107-130`. Per-document SQLite external-binary reads on the main thread during indexing.
10. **[Medium] Per-row Core Data filter+sort inside view bodies** — §7.5 — `Sources/iOS/RootView.swift:429`, `Sources/iOS/DocListView.swift:487`. Sidebar badges and folder rows run a full array filter + localized sort per visible row per render.

---

## 2. Quick wins (≤30 min each)

- **§2.1 Remove the two remaining compiler warnings** — `Sources/iOS/DrugReference.swift:542, 550`. `if let first = reactionLines.first` / `overdoseLines.first` bind a value that is never used; replace with `_ =` or drop the binding (keep the emptiness check via `!isEmpty`).
- **Delete unused state/helpers** — `Sources/Watch/NurseVaultWatchApp.swift:48` (`hasSyncedData`, zero references), `Sources/iOS/DSMManual/DsmManualViews.swift:16` and `Sources/iOS/MerckManual/MerckTopicViews.swift:16` (`@State selectedSpecialty`, never read or written), `Sources/iOS/RootView.swift:607-616` (`currentSection` — no callers; `currentContainer` at :618 duplicates it).
- **Delete the dead Merck `loadContent()`** — `Sources/iOS/MerckManual/MerckTopicViews.swift:311-319`. The `.task(id: entry)` at :257-265 inlines an identical copy; DSM calls its own (`DsmManualViews.swift:235`). Delete one or make `.task` call it.
- **Fix the widget fallback comment** — `Sources/Widget/NurseVaultComplication.swift:33-38` says a missing snapshot "falls back to the plain app name" but the code at :105-110 returns "Open the app" / "Nurse Vault". Doc drift only.
- **Name the watch magic constants** — `50 * 1024 * 1024` appears three times in `WatchReferenceStore.swift:208, 211, 287`, `10 * 1024 * 1024` at :341 and in `CompressionInflate.swift:23`; page size 25 is repeated in `WatchDrugReference.swift:116`, `WatchMerckReference.swift:12,54`, `WatchDsmReference.swift:13,55`. Hoist into one named location (e.g. an extension on `AppLimits`).
- **Add accessibility labels to the gear buttons** — `Sources/iOS/RootView.swift:462-469` (iOS) and :481-489 (macOS). The adjacent sidebar-toggle button has one (:459); these icon-only settings buttons don't.

---

## 3. Concurrency

### 3.1 Vision OCR handler writes captured vars from a possibly foreign queue
- **Location:** `Sources/iOS/CameraImport.swift:256-278`
- **What:** `var performError` and `var text` are mutated inside the `VNRecognizeTextRequest` completion closure and read after `handler.perform`; the handler may run on a Vision-internal queue with no memory-ordering guarantee.
- **Why:** Technically an unsynchronized cross-thread write; benign in practice because `perform` is synchronous here, but it's the one mutable-capture pattern that Swift 6 strict concurrency rightly distrusts.
- **Action:** Read results from `handler.perform`'s return value or use an async Vision API instead of mutating captured state.
- **Severity:** Low

### 3.2 Concurrency baseline is otherwise sound
- **Location:** repo-wide
- **What:** All three app schemes build with zero concurrency warnings; the search cache and library mutation paths are uniformly `@MainActor`-isolated (the vestigial `searchLock` was removed in the prior audit); task-cancellation guards are present on PDF extraction (`Search.swift:340-357`) and on the Drug/Merck detail loaders.
- **Why:** Confirms there is no hidden warning backlog; remaining concurrency risk is concentrated in the DSM search (§5.3) and watch code (§7.1).
- **Action:** Keep `Task.isCancelled` guards on any new async state writes.
- **Severity:** Low (no action required)

---

## 4. API modernity

_No findings._ Clean builds surfaced no deprecated or removed APIs in scope. The only build noise was the AppIntents metadata-processing notice and §2.1's two unused-`let` warnings; remaining `NSLog` calls are all `#if DEBUG`-gated while most logging uses `Logger` — cosmetic inconsistency, not worth churn.

---

## 5. Bugs / logic errors

### 5.1 Store-load failure treated as success
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift:96-116`, `:212`
- **What:** When `loadPersistentStores` fails after the reset retry (or the reset itself fails), the error is only NSLog'd inside `#if DEBUG`; `applyDataProtection` and `markStoreLoaded()` run unconditionally, and `markStoreLoaded` sets `isReady = true`.
- **Why:** In release builds a failed store load yields an empty vault with no user-visible state — silent data-loss perception — and the app proceeds to write into a context whose underlying store may not exist.
- **Action:** Propagate the terminal error out of `loadStore`, keep `isReady = false` on failure, and show a recoverable error UI.
- **Severity:** High

### 5.2 Save failures recorded but never surfaced; import reports success regardless
- **Location:** `Library.swift:410-423` (`save()` stores `lastSaveError`, returns Bool), `Library+Imports.swift:9-28` (`addDocument` discards the Bool except for reload suppression), `Library+Imports.swift:214-221` (`importFolder` builds a success-claiming `FolderImportResult` even when `save()` returned false), `Search.swift:236-240` (`persistExtractedText` does `_ = save()`)
- **What:** No UI code anywhere reads `lastSaveError` (grep confirms zero readers outside `Library.swift`); mutators ignore or partially use the Bool; folder import always reports "Imported N documents".
- **Why:** Disk-full, corruption, and CloudKit record-size failures are invisible to the user while pending changes linger in `viewContext`; a later operation can silently discard them.
- **Action:** Surface `lastSaveError` (alert or banner), make `importFolder`/`addDocument` report failure honestly when `save()` returns false, and handle the save result in `persistExtractedText`.
- **Severity:** High

### 5.3 DSM content search missing debounce + cancellation guards
- **Location:** `Sources/iOS/DSMManual/DsmManualViews.swift:98-107`
- **What:** `runContentSearch()` awaits `topics.contentHits(for:)` then writes `contentHits`/`isScanning` with no minimum-query-length guard, no debounce sleep, and no `Task.isCancelled` check — unlike the Drug (`DrugReferenceViews.swift:87-106`) and Merck (`MerckTopicViews.swift:100-118`) equivalents, which have all three.
- **Why:** Every keystroke triggers an un-debounced full-content scan of 2,834 bundled articles, and a stale scan can overwrite the newer query's results after `.task(id:)` already moved on.
- **Action:** Port the Merck/Drug pattern (min-2-char guard, 300 ms sleep with `catch { return }`, cancellation guard before writes) — ideally via a shared helper (§9.3).
- **Severity:** High

### 5.4 Oversize-import error misreported; unbounded read when size unavailable
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/FileSupport.swift:64-77`
- **What:** The outer `catch` rethrows *everything* — including its own `throw VaultImportError.fileTooLarge` at :65 and :69 — as `.unreadable`; and when `resourceValues`/attributes can't report a size, the pre-check is skipped so `Data(contentsOf: url)` at :67 loads an arbitrarily large file fully into RAM before the post-hoc count check.
- **Why:** Users see "Couldn't read X… locked or corrupted" instead of the size message; size-less sources (some providers) can trigger a memory-pressure jetsam kill on import.
- **Action:** Re-throw `VaultImportError` unchanged in the catch; cap reads via `FileHandle` when resource values are unavailable.
- **Severity:** Medium

### 5.5 Watch detail "timeout protection" is nonfunctional and mislabels slow loads
- **Location:** `Sources/Watch/WatchDrugReference.swift:371-382`
- **What:** The code records a 30-second deadline, awaits an unbounded `reference.text(for:)`, then checks `Date.now > deadline` — the await itself has no timeout, so slow loads hang with "Loading…" and any load that *does* finish after 30 s additionally sets a "timed out" error even though `text` was set successfully.
- **Why:** The claimed protection doesn't exist, and success gets flagged as failure in the UI. (The Merck/DSM watch views share this loader shape.)
- **Action:** Use a real race-with-timeout around the await; don't write an error when `text` is non-nil.
- **Severity:** Medium

### 5.6 Watch document identity collides on duplicate titles
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Library+Watch.swift:40-57` (summary path uses `id: doc.title ?? doc.fileName ?? "doc-\(idx)"`; the Core Data path at :28 correctly uses objectID URIs), consumed in `Sources/Watch/NurseVaultWatchApp.swift:112, 274` (`ForEach`)
- **What:** Summary-backed watch docs use the title (falling back to fileName) as their `Identifiable.id`; two documents sharing a title produce duplicate IDs. The index fallback only applies when both are nil.
- **Why:** Duplicate ForEach identities cause missing/duplicated rows and wrong navigation destinations on the watch — plausible for a nursing vault ("Med Pass", repeated note titles).
- **Action:** Compose a stable unique id (e.g. title + fileName + addedDateISO) or persist objectID URIs in the summary.
- **Severity:** Medium

### 5.7 Concurrent folder imports can claim duplicate root names
- **Location:** `Library+Imports.swift:172-186`
- **What:** `destinationNames` is snapshotted from the current `folders` array, then a long `await collectImportDirectory` runs before the root folder is created; a second overlapping import (or a reload during the await) sees the same stale snapshot and picks the same root name.
- **Why:** Two sibling folders with identical names confuse users and search; CloudKit sync amplifies duplicates across devices.
- **Action:** Serialize imports behind one in-flight flag, or insert/reserve the root folder before awaiting the collect.
- **Severity:** Low

### 5.8 Article-body cache invalidated by a character-count heuristic
- **Location:** `Sources/iOS/DSMManual/DsmManualViews.swift:182`, `Sources/iOS/MerckManual/MerckTopicViews.swift:194`
- **What:** Cache validity is guessed from `(cachedBodyString?.count ?? 0) != text.count - headerLength(text)`; a different article whose processed length coincidentally matches skips recomputation.
- **Why:** Length equality isn't identity — a silent stale-content render is possible when `.task(id:)` swaps entries on the same view instance.
- **Action:** Invalidate explicitly in `.task(id: entry)` (clear `cachedBodyString` before loading) instead of guessing by length.
- **Severity:** Low

---

## 6. Security

### 6.1 Watch/widget summary JSON escapes NSFileProtectionComplete
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/StoreLocation.swift:86-91` (`VaultSummary.write`) and `:175-185` (`WatchVaultSummary.write`), payload built in `Library+Watch.swift:124-134`, read by `Sources/Widget/NurseVaultComplication.swift`; contrast with the store protection at `Library.swift:150-174`
- **What:** The summary files embed document titles and full `noteText` but are written with default data protection (`try? data.write(to:options:.atomic)`, no `protectionKey`); nothing sets `NSFileProtectionComplete` on either JSON file or the App Group directory, while the Core Data store and sidecars *are* pinned to complete after every load.
- **Why:** The app's stated policy (and README privacy posture) is "unreadable until fully unlocked" for clinical notes; this text escapes that policy — readable on a locked device via forensic access. This is the one genuine security gap found.
- **Action:** Apply `FileProtectionType.complete` to both summary files (or their directory) after every write, reusing `applyDataProtection`'s pattern.
- **Severity:** High

### 6.2 Store location can silently fall back to a temporary directory
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/StoreLocation.swift:18-28`
- **What:** If Application Support and Documents URLs are both unavailable, the vault root falls back to `NSTemporaryDirectory()` — OS-purgeable storage with weaker guarantees.
- **Why:** Practically unreachable on iOS/macOS, but a purge would delete the user's entire vault silently; data protection also isn't applied in that branch's spirit.
- **Action:** Hard-fail (or at minimum surface an error) instead of falling back to temp storage.
- **Severity:** Low

**Verified clean:** `AuthKey_Y9YADVN9Z2.p8` remains gitignored and uncommitted; no hardcoded secrets/tokens in any target; camera usage description present; WKWebView loads only bundled `file://` calculator pages; all `NSLog` calls are `#if DEBUG`-gated (the single unguarded log, `Library.swift:165-169`, emits store sidecar *filenames* via OSLog — no document titles or content).

---

## 7. Performance

### 7.1 Watch reference cache holds up to 50 MB with dead eviction machinery
- **Location:** `Sources/Watch/WatchReferenceStore.swift:263-305` (`text(for:)` loads the whole `.content` file via `Data(contentsOf:)`, capped at 50 MB), `:438-497` (`releaseContentData`, `evictContentIfNeeded`, `setupAutomaticEviction`, `handleMemoryWarning`)
- **What:** The entire multi-MB content blob becomes permanently resident on first entry open. The eviction safety net is dead code — `setupAutomaticEviction()` has zero callers anywhere (grep-verified), and its "memory warning" observer listens for the raw name `"UIApplication.didReceiveMemoryWarningNotification"`, which watchOS never posts; there's also no matching `removeObserver`. Doc comments at :263-267 still claim "stream decompression"/"memory mapping", neither of which exists.
- **Why:** This is exactly the watch-OOM class the comments claim was fixed: up to 50 MB resident on a memory-constrained device with no working release path, across three reference datasets (drug/Merck/DSM) that can each be opened in one session.
- **Action:** Wire eviction from view lifecycle (`onDisappear`/scene phase), or delete the dead chain and instead implement true ranged reads via `FileHandle` seek + per-entry inflate so nothing large is resident at all; fix or remove the misleading comments.
- **Severity:** High

### 7.2 Folder import buffers up to 1 GB in RAM, then applies on the main actor
- **Location:** `Library+Imports.swift:69` (`maxImportBytes = 1 GB`), `:129-146` (collect loop accumulates every file's `Data`), `:184-215` (`apply(...)` creates all managed objects with external-binary `fileData`, then one synchronous `save()`, on `@MainActor`)
- **What:** The entire directory tree — up to 1 GB of raw data — is held in memory simultaneously; materializing thousands of documents plus the single giant save runs on the main actor (the off-main collect from the prior audit fixed the *read* side, not the buffer/apply side).
- **Why:** Memory spikes and jetsam risk on iPhone during large folder drops; UI freeze proportional to file count/size at apply time.
- **Action:** Apply entries incrementally in batches with periodic saves (background context where possible), and/or cap mobile folder imports well below 1 GB.
- **Severity:** High

### 7.3 Search-cache byte ceiling unreachable — eviction requires BOTH limits
- **Location:** `Packages/NurseVaultCore/Sources/NurseVaultCore/Search.swift:246-255` (guards at :247 `count > 200` AND :255 `totalSize > 500 MB`), `Configuration/AppLimits.swift:21-25`
- **What:** Eviction fires only when the cache has more than 200 entries *and* exceeds ~500 MB total; either condition alone does nothing. A vault of e.g. 150 documents with large extracted text is never evicted.
- **Why:** The intended memory ceiling doesn't exist in practice → jetsam risk on phones as PDF extraction accumulates (compounds §5.2's uncapped `extractedText`).
- **Action:** Evict when *either* limit trips, and use a realistic byte cap for iOS (~50-100 MB).
- **Severity:** Medium

### 7.4 Index maintenance materializes external blobs just for a nil check
- **Location:** `Search.swift:107-130` (`DocKind.kind(mimeType:fileName:hasFile: doc.fileData != nil)` at ~:116; also `let fileData = doc.fileData` at :127), run from `maintainSearchIndex` on `@MainActor`
- **What:** Touching `doc.fileData` forces Core Data to read the up-to-48 MB external-binary SQLite blob for every stale document — just to test nil-ness and, in the text branch, decode it.
- **Why:** Per-document multi-MB main-thread disk reads during every index-maintenance pass over a changed vault.
- **Action:** Classify by `mimeType`/`fileName` alone where possible; hand blob materialization + decode to the existing off-main helpers for all kinds (the text branch already does this for decoding — extend it to the fetch).
- **Severity:** Medium

### 7.5 Per-row Core Data filter+sort inside view bodies
- **Location:** `Sources/iOS/RootView.swift:429` (`.badge(library.docs(in: section).count)` per sidebar row), `Sources/iOS/DocListView.swift:487` (`library.docs(in: folder).count` in `FolderRow.body`); the helpers at `Library.swift:621-639` filter *and* locale-sort the full docs array on each call
- **What:** Every visible row runs a full-array identity filter plus an O(n log n) localized sort — and only needs a count.
- **Why:** Repeated main-thread work during scrolling and any state change; classic heavy-work-in-body.
- **Action:** Precompute a `[key: Int]` count dictionary from one pass over `docs` (or add a lightweight `count(in:)`), and pass counts into rows.
- **Severity:** Medium

### 7.6 Full search-cache dictionary copied per debounced query
- **Location:** `Search.swift:273-274` (`searchCache.mapValues { $0.content }` snapshot in `docs(matching:)`), driven by `Sources/iOS/Search/UniversalSearchManager.swift:9-19, 64`
- **What:** Each keystroke burst copies the entire cache (unbounded per §7.3) into a new dictionary on the main actor before scanning — despite a comment noting MainActor isolation makes concurrent mutation impossible.
- **Why:** O(cache size) allocation per query for no safety benefit; noticeable hitch once the cache grows large.
- **Action:** Use the cache directly (all access is MainActor-isolated) or maintain a lazily-rebuilt folded-string index.
- **Severity:** Low

### 7.7 Summary writes are synchronous on reload and swallow all errors
- **Location:** `Library+Watch.swift:84-105` (`writeSummary()` → two JSON encodes + atomic file writes called from every reload), `StoreLocation.swift:90, 184` (`try? data.write(...)` discards encode/write failures)
- **What:** The App Group summary serialization and disk writes run on the main actor after every reload; failures are invisible with no retry or log.
- **Why:** Small files, so the stall is minor — but a persistently failing write leaves the watch/complication stale forever with zero diagnostic signal in release builds.
- **Action:** Return/log failures (OSLog at minimum); consider moving serialization off-main if summaries grow.
- **Severity:** Low

---

## 8. SwiftUI / UI

### 8.1 Icon-only toolbar buttons missing accessibility labels
- **Location:** `Sources/iOS/RootView.swift:462-469` (iOS gearshape), `:481-489` (macOS gearshape)
- **What:** The settings buttons' labels are a bare `Image(systemName:)` with no `.accessibilityLabel`, while the adjacent sidebar toggle has one.
- **Why:** VoiceOver reads them as unlabeled/symbol-name buttons; inconsistent with the audited neighbors.
- **Action:** Add accessibility labels (or `Label` with hidden title) on both. Listed in §2 quick wins.
- **Severity:** Low

### 8.2 Fixed-width summary keys break Dynamic Type
- **Location:** `Sources/iOS/DrugReferenceViews.swift:200-205` (`Text("\(pair.key):").frame(width: 120, alignment: .leading)`)
- **What:** The drug detail "Quick Reference Summary" pins key labels to a fixed 120-pt column.
- **Why:** Keys truncate/wrap badly at accessibility text sizes; the rest of the app uses semantic sizing.
- **Action:** Use a `Grid`/`LabeledContent`, or `.frame(minWidth:)`.
- **Severity:** Low

### 8.3 Triplicated isLoading "clear-and-restore" re-search hack
- **Location:** `Sources/iOS/RootView.swift:331-353` (three near-identical `.onChange(of: drugLibrary/merckLibrary/dsmLibrary.isLoading)` blocks)
- **What:** Re-triggering search is done by momentarily clearing and restoring `localSearchText`, which also races the bidirectional sync with `searchManager.searchText` (:354-368).
- **Why:** Duplicated logic that must be kept in triplicate; the clear/restore fires extra change notifications and can blank results mid-flight.
- **Action:** Give `UniversalSearchManager` an explicit `rerun()` and call it once when libraries finish loading (or extract one shared handler).
- **Severity:** Medium

### 8.4 Redundant timer scheduling + per-render sort in DocEditView debounce
- **Location:** `Sources/iOS/DocDetailView.swift:137-141, 165-182`
- **What:** `Timer.scheduledTimer` already installs on the main run loop, then :180 also calls `RunLoop.main.add(timer, forMode: .common)`; the block is wrapped in a pointless `Task { @MainActor }` around synchronous code; and `folderOptions` re-sorts all folders on every body render *and* inside each timer callback.
- **Why:** Confusing double-scheduling (can register the timer twice) plus avoidable per-render work in an edit sheet.
- **Action:** One scheduling call (or a Task-based debounce like the search views), and hoist `folderOptions` into state computed once on appear.
- **Severity:** Low

### 8.5 Untracked drop-import task writes @State after awaits without cancellation check
- **Location:** `Sources/iOS/DocListView.swift:283-290` (unretained `Task { @MainActor in ... }` from `.onDrop`), `:446-469` (`importMultiple` writes `importErrorMessage`/`showingImportAlert` after multiple awaits, no guard)
- **What:** The drop-import task isn't stored or cancelled; navigating away mid-import still lets it mutate a torn-down view's state and can raise the alert on an unrelated screen.
- **Why:** Low practical impact (SwiftUI usually drops writes to dead views), but it's the one unguarded async write path left in the list layer.
- **Action:** Keep the task handle or check cancellation between imports.
- **Severity:** Low

---

## 9. Dead code / duplication / refactor

### 9.1 Triplicated watch reference-view shells and diagnostics
- **Locations:** `Sources/Watch/WatchDrugReference.swift:10-103`, `Sources/Watch/WatchMerckReference.swift:8-104`, `Sources/Watch/WatchDsmReference.swift:8-104` — identical ~40-line `runDiagnostics()` (:62-97 in each), duplicated diagnostic state/alert, 150 ms debounce `.onChange`, and toolbar differing only in placeholder strings
- **What:** Three near-copy-paste views; any fix (e.g. §5.5's timeout bug) must be applied three times, and drift is already possible.
- **Action:** Collapse into one parameterized view over `WatchReference.Name` with a shared diagnostics helper.
- **Severity:** Medium

### 9.2 Duplicate zoomable image/PDF views shadowing the Core versions
- **Locations:** `Sources/Watch/NurseVaultWatchApp.swift:413-458` (`WatchZoomableImageView`) and `:460-497` (`WatchZoomablePDFView`) vs `Packages/NurseVaultCore/Sources/NurseVaultCore/VaultViews.swift:320+` (public `WatchZoomableImageView`, referenced from VaultViews' own watch branch at :192)
- **What:** The app-target copies are never instantiated — package code resolves to its own public type, and the local ones are shadowed dead code; both also declare an unused GeometryReader `proxy`.
- **Why:** Dead duplicates of a shared component invite divergence (gesture fixes applied in one copy only).
- **Action:** Delete both local structs; use Core's version if the app ever needs them.
- **Severity:** Medium

### 9.3 Duplicated article-body cache/header helpers with existing drift
- **Locations:** `Sources/iOS/DSMManual/DsmManualViews.swift:178-209` vs `Sources/iOS/MerckManual/MerckTopicViews.swift:~190-230` (`ensureCachedBodyString()` + `headerLength(_:)`), plus the search/merge/sort trio across all three reference views
- **What:** Copy-pasted with only the header-prefix list differing — and already diverged (DSM strips ICD-10-CM headers, Merck doesn't; DSM's search lacks §5.3's guards). The same body-cache helpers also duplicate on the watch (`bodyText` header strippers).
- **Action:** Extract a shared body-cache/header-strip helper parameterized by prefix list (NurseVaultCore or a shared iOS file); fold in the searchable-list logic while there — this is the structural fix for §5.3 and §8.3-style drift.
- **Severity:** Medium

### 9.4 Dead public API surface in NurseVaultCore
- **Locations:** `VaultModels.swift:107-111` (`isDescendant(of:)`), `:136-152` (`canSetParent(_:)`), `:157-162` (`isValidDocument()`); `WatchReferenceStore.swift:417-434` + `WatchDrugLibrary.swift:137` + `WatchMerckLibrary.swift:123` (`searchAsync` ×3, zero callers — all views use the synchronous `search`)
- **What:** Grep across all targets confirms each has only its declaration. Notably `moveFolder` (`Library.swift:546-549`) re-implements cycle protection inline via `isAncestor` instead of using `canSetParent`, suggesting an intended validation path was never wired up.
- **Action:** Delete the unused helpers (or wire `canSetParent` into `moveFolder`); delete or actually adopt `searchAsync`.
- **Severity:** Low

### 9.5 Misleading "memory-mapped" / "nonisolated" comments on watch code
- **Location:** `Sources/Watch/WatchReferenceStore.swift:263-267` ("Stream decompression… memory mapping fails silently"), `:436-437`, `:448` ("Nonisolated helper…" on an explicitly `@MainActor func`)
- **What:** Comments describe I/O and concurrency strategies the implementation doesn't use (plain `Data(contentsOf:)`; MainActor isolation).
- **Action:** Correct comments alongside whatever §7.1's resolution is.
- **Severity:** Low

### 9.6 Deployment-target split between watch app and widget
- **Location:** `NurseVault.xcodeproj/project.pbxproj:456, 487` (watch app: `WATCHOS_DEPLOYMENT_TARGET = 10.0`) vs `:626, 651` (widget: `11.0`)
- **What:** The widget extension requires watchOS 11 while the host app supports watchOS 10.
- **Why:** On a watchOS 10 device the Smart Stack complication silently won't exist even though the app installs; likely unintentional drift.
- **Action:** Align both to the same minimum (or document why the split is deliberate).
- **Severity:** Low

---

## 10. Cross-cutting recommendations

1. **One searchable-reference pattern.** Drug, Merck, DSM (iOS) and Drug/Merck/DSM (watch) are six copies of the same list+debounce+search+detail machinery with drift already causing a real bug (§5.3). One parameterized implementation (backed by `WatchReference`-style stores on watch, a shared library protocol on iOS) removes §5.3, most of §9.1/§9.3, and future fix-triplication in one move.
2. **Make persistence failures visible.** §5.1, §5.2, and §7.7 are the same theme: errors caught, stashed, or `try?`-swallowed with no path to the user. A single "last operation failed" surface (alert on save failure + a Settings diagnostic line) plus honest Bool propagation through mutators would close all three.
3. **Extend data protection to every file the app writes.** §6.1 is a gap in an otherwise deliberate policy (`applyDataProtection`). Route *all* writes — summaries, future exports — through one helper that sets `protectionKey = complete`.
4. **Bound what's resident and on disk per document.** §7.2/§7.3/§5.2's uncapped `extractedText` all stem from "no cap anywhere" defaults. Pick explicit ceilings (import buffer, cache bytes, persisted extracted text) in `AppLimits` and enforce them with OR-logic eviction.
5. **Verify claims in comments.** Several findings (§7.1's dead eviction, §9.2's shadowed views, §9.5, the widget comment) are comments describing code that doesn't exist or no longer runs. When fixing behavior, delete/adjust the neighboring contract comments in the same commit.

---

## 11. What was NOT audited

- Bundled data files (`DrugInfo/` ~350 MB content blobs, Merck/DSM/Labs index+content files, clinical-calculator HTML pages) — content, not code.
- `CompressionCompat` C shim internals (treated as a black box; its Swift-facing wrapper was reviewed).
- Build settings / scheme configuration beyond deployment targets and entitlements visible in `project.pbxproj`.
- Third-party dependencies: none beyond the local SPM package.
- Deep test review of `AppUITests/` and `WatchUITests/`; localization/string-catalog correctness; Instruments-based profiling (findings here identify potential hot paths only).
- CloudKit record-limit behavior for oversized `extractedText` values — flagged as a risk in §5.2 but not empirically tested against a real private database.
- The watch app's CloudKit entitlement (`iCloud.com.josephwoods.nursevault` in the watch target) may be vestigial given sync is via JSON summary — worth confirming, out of scope here.

---

## 12. Verification

Every High finding below was opened and confirmed line-by-line during this audit:

- **§7.1** — `WatchReferenceStore.swift:287-305`: `guard fileSize > 0 && fileSize < 50 * 1024 * 1024` then `contentData = try Data(contentsOf: url)`; grep for `setupAutomaticEviction` matches only its definition (:461); the observer at :476-480 registers `"UIApplication.didReceiveMemoryWarningNotification"` — a UIKit name watchOS never posts — with no removal.
- **§5.1** — `Library.swift:107-115`: on terminal error the code NSLog's inside `#if DEBUG` only, then falls through to `Self.applyDataProtection(...)` and `markStoreLoaded()` unconditionally; `isReady = true` at :212 has no success precondition.
- **§5.2** — `Library.swift:410-423`: `save()` catches, stores `lastSaveError`, returns false; grep for `lastSaveError` outside Library.swift returns zero hits; `Library+Imports.swift:214-221` builds the result struct from `tree.importedCount` regardless of `saved`.
- **§6.1** — `StoreLocation.swift:86-91`: `try? data.write(to: fileURL, options: .atomic)` with no attribute-setting call anywhere in either write path; payload includes `noteText` per `DocEntry` (:110-118) populated from user notes at `Library+Watch.swift:124-134`; contrast `Library.swift:158` which sets `FileAttributeKey.protectionKey: FileProtectionType.complete`.
- **§5.3** — `DsmManualViews.swift:98-107`: no sleep, no min-length guard, writes `contentHits`/`isScanning` immediately after the await; compare `MerckTopicViews.swift:100-118` and `DrugReferenceViews.swift:87-106`, which both have all three guards.
- **§7.2** — `Library+Imports.swift:69`: `maxImportBytes = 1 * 1024 * 1024 * 1024`; collect loop at :135-141 appends every file's `Data` into the tree; apply at :187-212 sets `doc.fileData = file.data` for each entry on the main actor followed by one `save()`.
- **§5.4** — `FileSupport.swift:64-77`: both `throw VaultImportError.fileTooLarge(...)` sites are inside a `do` whose `catch { throw VaultImportError.unreadable(...) }` at :75-76 rewraps them; the size pre-check at :64 is conditional on resource values succeeding, while :67 loads unconditionally.
- **§7.3** — `Search.swift:247`: `guard searchCache.count > AppLimits.maxSearchCacheEntries else { return }` and :255: `guard totalSize > AppLimits.maxSearchCacheBytes else { return }` — both must pass for any eviction to occur.

If any finding doesn't reproduce when you visit the line, ping me with the specific reference and I'll re-investigate.

---

## 13. Implementation session log — 2026-12-05

All findings were implemented in one follow-up session (core package → iOS → watch/widget → docs). Every change verified by clean builds of all three schemes (`NurseVault` on generic iOS Simulator, `NurseVault Watch`, `NurseVault Watch Widget`) with **zero compiler warnings**, plus `swift build` green in `Packages/NurseVaultCore`. Statuses: **DONE** = implemented as recommended; **PARTIAL** = core risk closed, remainder deliberately deferred (noted); line numbers below refer to the *pre-fix* audit.

### Bugs / logic (§5)
- §5.1 store-load failure — **DONE.** `Library.loadStore` keeps `isReady = false`, records `storeLoadFailure`, exposes `retryStoreLoad()`; RootView shows a `ContentUnavailableView` with *Try Again* on failure.
- §5.2 save failures invisible / import lies about success — **DONE.** `saveFailureCount` drives a RootView alert naming the last failed write; `FolderImportResult` gained `savedSuccessfully` + honest `refusalMessage`; `persistExtractedText` logs save failures and caps stored text at `AppLimits.maxPersistedExtractedTextChars` (2 MB, also closing §10.4's uncapped-text risk).
- §5.3 DSM search debounce — **DONE.** Min-2-char guard, 300 ms debounce, cancellation guard — parity with Drug/Merck.
- §5.4 oversize misreport / unbounded read — **DONE.** `VaultImportError` re-thrown unchanged; new `FileSupport.readCapped(at:limit:)` chunked reader used when resource values can't report a size.
- §5.5 watch fake timeout — **DONE (by removal).** The deadline check was deleted rather than replaced with a race-with-timeout: entry reads are local file + inflate bounded by `AppLimits.maxEntryDecompressedBytes`, so a plain await with honest success/error handling is the correct shape, and slow-but-successful loads no longer get flagged as errors.
- §5.6 duplicate watch doc ids — **DONE.** Summary `DocEntry` persists `persistentURI` (objectID URI); watch identity prefers it with a composed title+fileName fallback.
- §5.7 concurrent folder imports — **DONE.** Folder imports serialized behind an in-flight guard (`isFolderImportInFlight`) instead of name-reservation; overlapping drops queue rather than claiming duplicate roots.
- §5.8 length-heuristic cache invalidation — **DONE.** DSM and Merck detail views clear `cachedBodyString` in `.task(id: entry)` before loading.

### Security (§6)
- §6.1 summary JSON protection — **DONE.** New shared helpers `applyCompleteFileProtection(to:)` / `writeProtected(_:to:)` in `StoreLocation.swift`; both the App Group summary and the watch summary are written with `NSFileProtectionComplete`, matching the store policy.
- §6.2 temp-dir fallback — **PARTIAL.** The fallback branch now logs a `Logger` error; making it hard-fail is deferred as unreachable on shipping platforms (would trade a silent-degrade risk for an unbootable app in an already-broken environment).

### Performance (§7)
- §7.1 watch cache eviction — **DONE.** Dead chain (`setupAutomaticEviction`, `evictContentIfNeeded`, `handleMemoryWarning`, the UIKit notification watchOS never posts) deleted; content blob is now released via `.onChange(of: scenePhase)` in `WatchReferenceScreen` when the app leaves the foreground; misleading "stream/mapped" comments corrected.
- §7.2 folder-import RAM — **PARTIAL.** Apply is now batched (save every 25 docs, each document's `fileData` released after save) so peak residency and main-actor stall scale with batch size, not folder size. Full streaming collect (never materializing the whole tree at once) is deferred — it needs a reworked two-pass import design disproportionate to the remaining risk now that saves are incremental.
- §7.3 cache eviction AND-logic — **DONE.** Eviction fires when *either* limit trips; `maxSearchCacheBytes` lowered 500 MB → 100 MB with an empty-cache guard.
- §7.4 blob materialization for nil-check — **DONE.** `hasFile:` classification now uses fileName/mimeType proxies; no external-binary reads on the main actor during index maintenance.
- §7.5 per-row filter+sort in view bodies — **DONE.** New `documentCountPerSection()` / `documentCountPerFolder()` single-pass dictionaries; sidebar badges and folder rows take precomputed counts.
- §7.6 per-query cache snapshot copy — **DONE.** Removed; the MainActor-isolated cache is used directly.
- §7.7 summary write failures swallowed — **DONE.** Writes route through `writeProtected` which logs encode/write failures via OSLog (still synchronous; files are small).

### SwiftUI / UI (§8)
- §8.1 gear-button accessibility labels — **DONE** (iOS + macOS, `.accessibilityLabel("Settings")`).
- §8.2 fixed-width summary keys — **DONE.** `Grid`/`GridRow` replaces the 120-pt frame; Dynamic Type friendly.
- §8.3 triple isLoading hack — **DONE.** `UniversalSearchManager.rerun()` + one `.onChange(of: searchManager?.isLoadingLibraries)`.
- §8.4 debounce double-scheduling + per-render sort — **DONE.** Single `scheduledTimer`, pointless Task wrapper removed, and `folderOptions` now sorted once in `.onAppear` (picker indices also stable across renders).
- §8.5 untracked drop-import task — **DONE.** Task retained in `@State`, previous import cancelled on new drop, cancellation guard before alert writes.

### Dead code / duplication (§9)
- §9.1 triplicated watch shells — **DONE.** One `WatchReferenceScreen(name:placeholder:)` owns state, debounce, diagnostics, and cache lifecycle; `WatchMerckReferenceView`/`WatchDsmReferenceView` are now 11-line wrappers.
- §9.2 shadowed zoomable views — **DONE.** Both local copies deleted (package's public versions remain the single source).
- §9.3 duplicated header/body helpers — **DONE** for the shared parts: new `ArticleHeaderStripper` in NurseVaultCore used by DSM, Merck, and the watch detail view; search-parity guards ported (§5.3). The full type-erased tab/search *generation* is deferred (registry below covers the plumbing; erasing SwiftUI tab construction was judged risk > benefit).
- §9.4 dead public API — **DONE.** `isDescendant(of:)`/`isValidDocument()` deleted; `canSetParent(_:)` wired into `moveFolder`; all three `searchAsync` copies deleted along with their entire host files (`WatchDrugLibrary.swift`, `WatchMerckLibrary.swift` had zero references). Follow-on cleanup beyond the audit: the now-orphaned bundled indices (`WatchDrugIndex.txt`, `WatchMerckIndex.txt.zlib`) were unbundled from `Package.swift`, `WatchIndexBundle.swift` deleted, and `build_drug_guide_watch.py` / `build_merck_watch_index.py` docstrings marked LEGACY (the watch ships `Sources/Watch/Resources/WatchReference/*.{index,content}` via `build_watch_reference.py`).
- §9.5 misleading comments — **DONE** alongside §7.1.
- §9.6 deployment-target split — **DONE.** Widget `WATCHOS_DEPLOYMENT_TARGET` 11 → 10; widget and watch schemes both build clean at 10 (the complication APIs used are available there).

### Cross-cutting (§10) and beyond-audit work
- §10.1 searchable-reference pattern — **PARTIAL by design.** Watch: one shared screen for all three datasets. iOS: new `BundledReferenceLibrary` protocol (`Sources/iOS/Search/BundledReferenceLibrary.swift`, `@MainActor`) with conformances for Drug/Merck/DSM libraries; `UniversalSearchManager` takes `[any BundledReferenceLibrary]` so **adding a manual's search is one conformance + one registry entry** (RootView, references array). Tab-view generation stays explicit.
- §10.2 persistence failures visible — **DONE** (§5.1/§5.2/§7.7 above).
- §10.3 protection on every write — **DONE** (§6.1 shared helper).
- §10.4 explicit ceilings in `AppLimits` — **DONE**: `watchResourceSizeCap` (50 MB), `maxEntryDecompressedBytes` (10 MB), `maxPersistedExtractedTextChars` (2 MB), `maxSearchCacheBytes` 100 MB, OR-logic eviction.
- §10.5 comment truthfulness — **DONE** (watch store docs, widget fallback doc, Package.swift resource note).

Additional user-requested work in the same session:

- **Settings pane** — new `Sources/iOS/Settings/VaultSettingsView.swift` presented from both gear buttons: Watch Sync + per-section toggles, Security & Privacy (data-protection policy and a post-quantum note), About (version, sync status). Replaces the old watch-only settings sheet.
- **Post-quantum / NSA Dec 2026 assessment** — no app-code changes required or made: Nurse Vault contains no hand-rolled cryptography and manages no long-lived keys; all confidentiality relies on Apple platform services (CloudKit in-transit/at-rest, Data Protection key hierarchy, Secure Enclave-backed device keys) whose algorithms the OS updates independently. The NSA CNSA 2.0 guidance applies to National Security Systems, not consumer apps; platform-managed crypto is the compliant posture for this app. Documented in Settings → Security & Privacy.
- **Extensibility docs** — README gained an "Adding content and new manuals" section (drug cards via `DrugInfo/` drop-in folders; new manuals via library class + `BundledReferenceLibrary` conformance + registry entry; watch datasets via `build_watch_reference.py` + a thin `WatchReferenceScreen` wrapper).

Deferred remainder (deliberate): §6.2 hard-fail, §7.2 full streaming collect, type-erased tab generation.

### Addendum — post-quantum verification (2026-12-05, follow-up)

User asked to confirm/implement "PQ3" encryption. Verification performed: grep across all targets confirms **zero direct networking** (`URLSession`/`NWConnection`: none; the calculator WebView loads only bundled `file://` pages; `https://` strings in `LabReference.swift` are citation URLs, never fetched) and **zero cryptographic API usage** (no CryptoKit/SecKey/custom crypto anywhere). Conclusions:

- **PQ3 is Apple's iMessage-only protocol** ([security.apple.com/blog/imessage-pq3](https://security.apple.com/blog/imessage-pq3/)) with no third-party API — it cannot be implemented in, or claimed by, a non-messaging app. Adding custom "post-quantum" code would mean inventing a protocol nothing speaks (anti-pattern per §10.5).
- The app's real quantum-safety is platform-provided: iOS 26+/macOS 26+ negotiate hybrid `X25519MLKEM768` TLS by default for all Apple networking incl. CloudKit system daemons; watchOS 26 adds ML-KEM to the iPhone↔Watch link; at-rest Data Protection uses AES-256 with Secure Enclave-backed keys, which CNSA 2.0 itself mandates (quantum-resistant).
- Deployment targets were **not** raised: platform-service crypto is governed by the device OS version, not an app's minimum target — raising iOS 17 → 26 would drop users with zero security gain.
- Action taken: Settings → new **"Post-Quantum Security"** section states this specifically (no vague claims); README Privacy gained a "Post-Quantum Security posture" subsection including the guidance to use CryptoKit ML-KEM/ML-DSA *if* a server protocol is ever added. iOS scheme rebuilt clean.
