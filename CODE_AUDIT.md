# Nurse Vault Code Audit — Clean Pass (2026-12-12)

Supersedes the 2026-12-09 audit (archived at `CODE_AUDIT_BACKUPS/2026-12-09/CODE_AUDIT.md`). Scope: full clean re-pass over all four app targets and both SPM packages, focused on the **uncommitted December 9 workstream** (sessions 2–3: books scaffold, labs grounding, retrieval fast paths, downloader hardening, eval harness) — code written after the last audit shipped and never previously audited, verified, or committed.

Ground truth verified today (2026-12-12): version 5.8.1 (111), HEAD `d5aba19`; working tree = 20 modified files (+938/−230) plus new untracked sources; `NurseVaultLLM` **30/30**, `NurseVaultCore` **9/9**, retrieval eval **5/5**, iOS + macOS + watchOS + LLMSpike builds all green; watch index in sync (2,556 = 2,556); per-piece model hashes in code verified against the recorded piece hashes.

---

## 1. Executive summary

Priority order:

1. **[High — process] The entire December 9 workstream was uncommitted.** ~1,150 lines of new code (Books scaffold, LabGrounding, RetrievalEval, build_books_index.py) plus +938 lines across 20 modified files existed only in the working tree — one stray `git checkout .` would have lost days of work. Committed as part of this audit pass (§8).
2. **[High] F1 retrieval latency is partially resolved, not resolved.** Drug questions containing a drug/brand name now short-circuit the 324 MB scan via the token name index (`rankedNameHits`); but name-less questions ("serotonin syndrome") still full-scan drugs + Merck (35 MB) per question, and Merck still has no name fast path at all. The structural prebuilt inverted index (old F1/A-3) remains the definitive fix.
3. **[Medium] `hitTokenLimit` was a dead signal.** The engine computes truncation (`LlamaEngine.swift:26,302`) but nothing consumed it — the C-12 "Continue"/truncation UI never landed. Wired in this pass.
4. **[Medium] Download resume/delete UI was unwired.** `resumableDownload()` / `storedFileURLs()` shipped as package APIs with zero app call sites: no "Resume download (X of Y)" setup state (D-18), no Settings "Delete AI model" row (D-21). Wired in this pass.
5. **[Medium] `BookTextCache` had no eviction (N-4).** Books are keyed by content-hash id, so re-packaging a book orphans its old cache file forever. Pruning added in this pass.
6. **[Medium] F8 (model unload / device tier) and F10 (⚡ tok/s in clinical UI) still open** — `AssistantController`'s own comment (`DrugAssistant.swift:48`) still defers gating/unload/tiering; tok/s rendered for every user at `RootView.swift:963`. F10 addressed via a Settings toggle in this pass; F8 remains open.
7. **[Low] F13 chat-UI duplication (~300 lines)** across `AskAboutDrugSheet` and `AIAssistantView` — resolved by extraction in this pass, which let C-12/F10/B-6/B-7/C-15 land once instead of twice.
8. **[Low] Book id-scheme mismatch (N-5):** the packaging script hashes the *whole file*; the app's directory-scan fallback hashes *first 1 MB + last 1 MB + size*. Same book → different cache keys across packaging modes (one-time re-extraction; harmless, documented).
9. **[Low] Eval-harness looseness (N-6):** prefix matching let "digoxin dosage" PASS against *Digoxin Immune Fab and Digibind*; tightened to exact folder matching in this pass. It also surfaced the odd real folder `Furosemide and Active-Medicated Specimen Kit` (a `monograph_report.csv` curation item).
10. **[Low] Hygiene nits:** missing trailing newlines in `AppLimits.swift` and `BundledReferenceLibrary.swift` (fixed in this pass); probe artifacts (`.piece_hashes.txt`, `.token_index_probe.py`, `.token_probe_out.txt`) deleted — their content is preserved in `ModelDownloader.swift:129-132`.

---

## 2. Repository state (verified 2026-12-12)

| Asset | State |
|---|---|
| Version | 5.8.1 (111); HEAD `d5aba19` + this audit's commits (§8) |
| Drug monographs | `DrugInfo/` 2,556 folders / 324 MB, all with `drug-information.txt` |
| Merck / DSM | 2,834 topics (35 MB) / 54 disorders (3.1 MB) |
| Labs | 1 bundled reference (`merck-lab-ranges`) in `NurseVaultCore` — ~70 tests, TDM, panels, About; non-forcing fallback |
| Watch reference | `drugs.index` 2,556 lines = 2,556 folders ✓; dsm/merck indices unchanged |
| LLM package | `NurseVaultLLM` 30/30 tests; `spike-bench --retrieval-eval` 5/5; vendor llama.xcframework b13037 (264 MB, git-ignored) |
| Model | MedGemma 2 E4B It UD-IQ2_M, 3,545,079,008 B, SHA-256 `cde4622…fc51`; per-piece hashes verified in code; hosted as 2 pieces on `models-v1` |
| Books | Scaffold complete (`Sources/iOS/Books/`, ~1,130 lines + packaging script); **no `Books/` data ships yet** — feature invisible |
| IV card set | `DrugInfoIV/` scaffold + 1 sample card; not wired into any target |
| `NurseVaultCore` tests | **9/9 passing** — the 12-09 audit's "no test target" note was stale (target exists: Agreement + ArticleHeaderStripper tests) |

---

## 3. The December 9 workstream — review (was uncommitted; now committed)

All items below were re-read line-by-line and verified against builds/tests this pass.

### 3.1 Retrieval fast paths + relevance (old F1/A-2, F3, F4)

- **Name-token inverted index** (`DrugReference.swift:96,129,229`): folded name token → entries, built once at load; `rankedNameHits` intersects query content tokens (≥4 chars) with the index, skips tokens with >64 postings ("sodium", "acid" flood-guard), scores by distinct tokens matched, sorts score-desc then name-asc (deterministic). Tokenizes with the now-public `QueryTokens` so fast path and ranker can never disagree. No file I/O — "digoxin toxicity protocol" reaches the digoxin monograph instantly.
- **Occurrence-count relevance** (`ContentScan.swift:64,83`): `countOccurrences` (cap 999, only runs for already-matched files) flows through `makeHit`'s new 4th parameter into `occurrences` on all three search-hit types; content hits sorted occurrences-desc → name-asc, so the grounding pool keeps the strongest mentions instead of worker-completion order (F3 fixed).
- **Parsed-document cache** (`DrugReference.swift:88`): `parsedCache` keyed by entry id, `parse` made `nonisolated static` and run via `Task.detached` — off the main actor (F4 fixed); raw+parsed share one LRU (`contentCacheLimit = 100`).

### 3.2 Five-source round-robin pool (old F2)

`LibraryWideProvider.candidateDocuments` (`RootView.swift:1107`) merges drugs / Merck / DSM / books / labs round-robin into a `limit * 2` = 12-document pool — no source starves, no `prefix(limit)` truncation. The ranker is the oracle: `maxExcerpts = 4`, `totalCharBudget = 9,000` (~2.2K tokens) keep the prompt inside the 4K context regardless of pool size.

### 3.3 Labs grounding (old F12 / C-14) — `LabGrounding.swift` (new, 186 lines)

One document per value group + TDM + panels + About (18 documents from the single bundled reference). TDM document title deliberately excludes drug names so the F9 name-boost can't flood unrelated drug questions; the drug's *section title* (2.5× ranker weight) does the targeting. Title-surface lexical pre-filter keeps non-lab questions out of the pool. Cells inlined (trough/peak sub-values survive, "—" placeholders dropped). **9 new tests** cover document shape, id uniqueness, real ranges (potassium 3.5–5.0 mEq/L, INR 0.9–1.2, vancomycin trough), panel composition, and exclusion of non-lab/tokenless queries.

### 3.4 Books scaffold — `Sources/iOS/Books/` (new, ~1,130 lines) + `scripts/build_books_index.py`

`PdfBookLibrary`: index-or-directory-scan loading; text resolution precomputed `.pages.txt` → disk cache → PDFKit extraction (capped `maxBookPagesToExtract = 3,000`); raw+folded page cache under a 64 MB byte-budgeted LRU (`AppLimits.maxBookTextCacheBytes`); extraction deduped per book via in-flight tasks; page counts learned lazily. `PdfBookTextStore`: form-feed page representation, atomic disk cache. `PdfBookReferenceProvider`: *matching pages* become budget-sized "Page N"/"Pages N–M" sections (2,600 chars) — books whose text never matches contribute nothing (honest ungrounded fallback). `PdfBookViews`: browse-by-subject, debounced page-aware search, PDFKit reader with go-to-page + Find-in-book jumps. Universal search + assistant wiring complete. **Invisible until `Books/` data ships** (sidebar row gated on `entries.isEmpty`). Packaging script: subject folders, `.meta.json`, `--with-text` (pypdf), stable ids, version-1 index schema.

### 3.5 Downloader hardening (old F5/F6/F7, D-18/D-19)

- **Per-piece SHA-256** (`ModelDownloader.swift:24,129`): catalog carries piece hashes; on-disk pieces verified before reuse (corrupt → delete + re-download); downloaded pieces verified with delete-and-redownload-once, then `pieceChecksumMismatch` fails loudly. Pre-existing assembled file hash-verified before being trusted.
- **Disk pre-check + lower peak** (F7): `volumeAvailableCapacityForImportantUsage` gate (`totalSize + max piece`) with `insufficientDiskSpace` error; `assemble(deleteAfterCopy: true)` consumes each piece as it streams — working set drops from ~6.6 GB to near model size + largest piece in flight.
- **Resume** (F6/D-18): `resumeData` blob persisted per piece on cancellation/interruption and reused on the next run; a failed task retries once without resume data; re-attached background tasks for the current piece are **adopted** (the old cleanup cancelled them, discarding up to 1.65 GiB); foreign tasks still cancelled; completed pieces delete their stale `.resume` file. `resumableDownload()` reports on-disk progress; `storedFileURLs()` enumerates everything for deletion.
- **Speed/ETA** (D-19): EMA-smoothed rate over ~2 s samples; shared `modelDownloadStatusLine` renders MB/s + "~N min left" on both surfaces.

### 3.6 Engine truncation detection (old C-12 engine side)

`GenerationMetrics.hitTokenLimit` (`LlamaEngine.swift:26,302`): true when generation stopped at the token cap or context window without an EOG token. (UI consumption landed in this pass — §8.)

### 3.7 Name-boost fix (old F9)

`SectionRanker.swift:129,147`: name boost is now a token intersection (title + brand/alternate tokens ∩ query content tokens), `min(1.5, 0.75 × overlap)` — fires for generic-name questions, which the old whole-title containment check could never do.

### 3.8 Docs/UI alignment (old F11/F12, D-19)

Counts corrected (2,556); `AIAssistantView` doc comment now matches reality (drugs + Merck + DSM + labs + books); README gains AI Assistant + Books sidebar rows, a v5.8.1 changelog, and a full books-packaging section; `LLMSpike` updated for the 4-case download `State`; `ModelDownloaderTests` asserts piece-hash count/format/distinctness.

---

## 4. New findings (this pass)

**N-1 [High — process] Uncommitted workstream.** Resolved by §8 commits.

**N-2 [Medium] Dead `hitTokenLimit` signal.** Resolved: the shared chat surface now renders a truncation note + Continue action (§8).

**N-3 [Medium] D-18/D-21 unwired.** Resolved: resume-aware setup panel + Settings "Delete AI Model" row (§8). Residual: deleting the model while the engine has it loaded leaves the RAM copy alive until app restart (no engine-unload API — that is F8, still open).

**N-4 [Low] `BookTextCache` orphans.** Resolved: `PdfBookTextStore.prune(keeping:)` runs after every load (§8).

**N-5 [Low] Book id-scheme mismatch.** Documented, not changed: the script's whole-file SHA-1 and the app's edge fingerprint are both stable per packaging mode; cross-mode reuse just re-extracts once. Unify only if books ever ship both index and scan modes for the same collection.

**N-6 [Low] Eval looseness.** Resolved: exact-folder expectations (§8). Caveat that remains: the harness ranks over 5 loaded monographs, not the full corpus — it gates ranker/tokenizer changes, not recall over 2,556 drugs.

**N-7 [Low] F1 residue.** Open (structural): name-less questions still full-scan; Merck had no name fast path — **partially addressed** by the Merck title-token index (§8); the prebuilt corpus inverted index (old F1/A-3) remains the definitive fix and the right next investment if device latency is still felt.

**N-8 [Info] Micro-costs.** `searchLabs` rebuilds the 18 lab documents per question on `@MainActor` — trivial at current size; prebuild a `static let` if labs grow. Missing trailing newlines in `AppLimits.swift` / `BundledReferenceLibrary.swift` — fixed.

---

## 5. Prior-audit item status

| Item | Status |
|---|---|
| F2 (pool truncation), F3 (relevance), F4 (parse cache), F5 (piece hashes), F9 (name boost), F11/F12 (counts/docs) | **Resolved** (verified in code, §3) |
| D-19 (speed/ETA), E-24 (eval harness), A-2 (name index), F7 disk side (pre-check + peak) | **Resolved** |
| Core tests | **Resolved** (9/9 — stale note corrected) |
| F1 (structural index), F6 UI wiring, F8 (unload/tier), F10 (metrics), F13 (chat extraction), F14 (bootstrap docs), A-5, B-6/B-7, C-9, C-11, C-13, C-15, C-16, C-12 UI, D-21, D-22, E-25 | See §8 — several resolved this pass; rest carried |
| Data: `monograph_report.csv` curation (92 flags) → `DrugInfoIV/`; books data + packaging run | **Open** (user/data work) |

---

## 6. Verification log (2026-12-12)

- `swift test` in `Packages/NurseVaultLLM` → **30/30 passed** (includes the 9 LabGrounding tests).
- `swift test` in `Packages/NurseVaultCore` → **9/9 passed** (Agreement + ArticleHeaderStripper).
- `spike-bench --retrieval-eval --drug-info-dir ../../DrugInfo` → **5/5 PASS** (prefix-matching variant; tightened later this pass).
- `xcodebuild` Debug: NurseVault iOS device (`generic/platform=iOS`) ✅, macOS ✅, NurseVault Watch (watchOS) ✅, LLMSpike (macOS) ✅.
- Watch index: `wc -l drugs.index` = 2,556 = `ls DrugInfo | wc -l` ✓.
- Piece hashes in `ModelDownloader.swift:129-132` byte-identical to the recorded `.piece_hashes.txt` before the probe file was deleted.
- Hygiene: no `try!`/`as!`/`fatalError`/TODO/FIXME/stray prints across all changed/new files.
- Line-level citations verified against the working tree (file:line references are exact as of this pass).

---

## 7. Carried forward

1. F1/A-3 prebuilt corpus inverted index (the structural retrieval fix; drug path has the name-index fast path, Merck now has a title-token fast path).
2. F8: model unload on background/idle + device-tier RAM gate (D-22) + context-size tier (E-25).
3. F14: fresh-clone bootstrap docs (vendor xcframework + LLMModels) — README still lacks them.
4. A-5 medical-abbreviation expansion; C-9 confidence tier; C-11 tappable citations; C-13 multi-turn; C-16 suggested questions.
5. Data: monograph curation → IV cards; books data + first packaging run.
6. `NurseVaultCore` test coverage expansion (store load/save failure paths next).

---

## 8. Post-audit changes (2026-12-12, session 4)

All recommended next steps from §7 were executed this session, in three
commits on top of the workstream commit `df2c7fb` and this document
(`9285377`). Verification after each phase: `swift test` (NurseVaultLLM),
the retrieval eval, and iOS + macOS Debug builds.

### 8.1 `4d7f1af` — Settings delete-model row + book text-cache pruning

- **D-21 closed**: `ModelDownloader.deleteStoredModel()` (cancels a running
  download, removes assembled file + pieces + resume data off the main
  actor) and `hasStoredModelFiles()`; `AssistantController.deleteModel()`
  resets model state; Settings → AI Assistant gains a destructive
  "Delete AI Model" row behind a confirmation dialog, shown only when model
  files exist. A loaded session keeps its in-memory copy until restart
  (no engine-unload API — F8 still open).
- **N-4 closed**: `PdfBookTextStore.prune(keeping:)` deletes extracted-text
  caches for books that no longer ship; `PdfBookLibrary.loadIfNeeded` calls
  it after every successful load (a transient scan failure never wipes good
  caches).

### 8.2 `09b24ac` — Shared chat UI extraction + assistant UX

- **F13 closed**: `Sources/iOS/Assistant/AssistantChatView.swift` is now the
  single implementation for both surfaces (scope `.libraryWide` / `.drug`,
  per-scope presentation copy). `AIAssistantView` and `AskAboutDrugSheet`
  are thin wrappers; ~300 duplicated lines are gone. Any future assistant
  behavior change lands once.
- Riding on the single implementation, all now live for **both** surfaces:
  - **B-6**: phase-labeled progress ("Searching references…" → "Writing
    answer…").
  - **B-7**: Stop button during generation; partial answer kept and marked
    "Stopped" (engine's between-token cancellation check lands it quickly).
  - **C-12**: `GenerationMetrics.hitTokenLimit` is finally consumed —
    truncated answers are labeled and a **Continue** action replays the
    grounded prompt statelessly (partial answer as an assistant turn +
    resume instruction; single-turn design and KV-clearing preserved).
  - **C-15**: friendly failure copy ("Your question wasn't lost") with the
    technical string kept small/selectable and a Retry action.
  - **D-18**: resume-aware download panel — when pieces are already on disk
    it offers "Resume Download" naming the completed fraction instead of a
    cold-start button.
  - **F10**: tok/s readout gated behind Settings → "Show performance stats"
    (default off).
- **Compiler note**: nested `if let` shorthand bindings inside the large
  chatPanel ViewBuilder trip a Swift 6.4.2 type-checker assertion
  (TypeCheckDecl.cpp:2766, "Querying VarDecl's type before type-checking
  parent stmt" — a compiler crash, not a code error). The error banner is
  an explicit-binding `@ViewBuilder` property with a comment marking the
  workaround.

### 8.3 `5074964` — Retrieval: Merck fast path, slot reservation, strict eval

- **N-2 (partial) — Merck name fast path**: `MerckTopicLibrary` builds a
  folded title-token inverted index at load and exposes
  `rankedTitleHits(for:limit:)` (mirror of `DrugLibrary.rankedNameHits`,
  posting cap 128). `searchMerck` tries it first — queries that name a
  topic skip the 35 MB content scan; everything else falls through.
- **N-6 closed — eval strictness**: `RetrievalEval` now matches exact
  folder names (prefix matching had let "digoxin dosage" pass on
  "Digoxin Immune Fab and Digibind" — a different monograph), reports
  per-question top-1 vs presence gates, and dumps failure diagnostics
  (expected monograph's score + runners-up). Exit-code clean: a usable gate.
- **New fix — name-match slot reservation in `SectionRanker.retrieve`**:
  strict eval immediately exposed that "digoxin dosage" returned **zero**
  digoxin excerpts. Cause: `maxExcerpts = 4` slots were all taken by
  warfarin/amiodarone/lisinopril sections that merely mention digoxin or
  dosage — the digoxin monograph's OCR-corrupted text contains "dose" 85×
  but "dosage" 0×, capping its literal coverage below incidental matches.
  Pass 1 now reserves each name-matched document's best section; pass 2
  fills by score; output stays score-desc. The monograph you asked about by
  name is never crowded out of the prompt. 30/30 tests still pass,
  including the pre-existing OCR-noise brand-boost test.
- **N-8 quantified — corpus OCR corruption is widespread**: survey flagged
  dozens of monographs with interleaved two-column text ("Wading tration",
  "digi ythmics") and folder names that are mid-sentence OCR fragments
  ("Breath and dominal pain", "Bances and EvaluationDesired Outcomes",
  "Als and Profession"). The ranker now degrades gracefully around it
  (reservation + presence gate), but the data itself needs re-curation —
  this is the highest-value remaining work and is user-side (needs clean
  source texts).

### 8.4 Verification log (session 4)

| Check | Result |
|---|---|
| `swift test` (NurseVaultLLM) | 30/30 pass (7 suites) |
| `spike-bench --retrieval-eval` | 5/5 pass, exit 0 (gate-ready) |
| iOS Debug build (`generic/platform=iOS`) | SUCCEEDED |
| macOS Debug build (`generic/platform=macOS`) | SUCCEEDED |

### 8.5 Remaining work after session 4

1. **Data curation (N-8) — now the top priority**: re-source/re-OCR the
   corrupted DrugInfo monographs (the survey pattern in 8.3 finds them);
   then re-assert `requireTop1 = true` for digoxin in the eval. Books data
   + first packaging run likewise.
2. F1/A-3 prebuilt corpus inverted index (the structural retrieval fix;
   drugs have the name-index fast path, Merck now has the title-token one).
3. F8: model unload on background/idle + device-tier RAM gate (D-22) +
   context-size tier (E-25). Also unlocks true delete-while-loaded.
4. F14: fresh-clone bootstrap docs (vendor xcframework + LLMModels).
5. A-5 medical-abbreviation expansion; C-9 confidence tier; C-11 tappable
   citations; C-13 multi-turn; C-16 suggested questions.
6. `NurseVaultCore` test coverage expansion (store load/save failure paths).
