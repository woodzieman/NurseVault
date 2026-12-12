# Nurse Vault Code Audit — Clean Pass (2026-12-09)

Supersedes the 2026-12-08 audit (archived at `CODE_AUDIT_BACKUPS/2026-12-08/CODE_AUDIT.md`). Scope: full clean re-pass over all four app targets and both SPM packages, with a **deep investigation of the LLM workstream** (builds 107–111, shipped 2026-12-08 afternoon — *after* the previous audit was written) and a prioritized **end-user-experience improvement roadmap** for the AI assistant.

Ground truth verified today: version 5.8.1 (111); working tree clean; `NurseVaultLLM` tests **21/21 passed** (re-run 2026-12-09); retrieval latency **measured** with an app-equivalent benchmark (§4.4); watch drug index confirmed rebuilt and in sync (§3).

---

## 1. Executive summary

Priority order:

1. **[High] Retrieval latency dominates the assistant experience.** Every library-wide question re-reads and re-folds the *entire* bundled corpus from disk: `nameHits` can only match when the **whole question** is a substring of a drug's search name (`DrugReference.swift:187-193`), so natural-language questions always fall through to `contentHits` — a full scan of 2,556 monographs (308 MB) plus 2,834 Merck topics (28 MB) plus DSM. `searchMerck` has **no** name-hit fast path at all and scans on *every* question. Measured app-equivalent (4 workers, read+fold+match): **2.5 s on an M3 Max**; iPhone-class hardware is realistically 2.5–4× slower → **~6–10 s of "Thinking…" before the model even sees a prompt**, then multi-second prefill on top. This is the single biggest UX problem in the app today (§4.2 F1).
2. **[High] The Merck + DSM grounding shipped in build 111 is effectively inert.** `LibraryWideProvider.candidateDocuments` searches Merck/DSM with `limit / 3` (2 each), appends drugs first, then truncates with `all.prefix(limit)` (`RootView.swift:1065-1079`). With the default `candidateLimit = 6`, any question producing ≥6 drug candidates **always discards every Merck and DSM result** — after paying for their full-library scans. The parallel search work is wasted and the feature never surfaces (§4.2 F2).
3. **[High] The drug candidate pool is alphabetical, not relevant.** `contentHits` returns one hit per file in scan order, and `entries` is sorted by drug name (`DrugReference.swift:146`). `buildDrugDocuments(from: hits.prefix(limit))` (`RootView.swift:1088`) therefore keeps the **first 6 alphabetically** of e.g. 398 matching monographs for "serotonin syndrome" — the right drug is usually not in the pool at all, so grounded answers cite arbitrary sources or fall back to general knowledge (§4.2 F3).
4. **[Medium-High] Monographs are re-parsed on every question, on the main actor.** `DrugLibrary.detailedContent` caches the *raw text* and re-runs `parse()` on every call (`DrugReference.swift:249-267`); `LibraryWideProvider` is `@MainActor`, so up to 6 full monograph parses land on the main thread during the thinking phase (§4.2 F4).
5. **[Medium] A corrupt download piece can trap the user in an infinite retry loop.** On SHA-256 mismatch the downloader keeps "completed pieces" (by design, for resume — `ModelDownloader.swift:60`), but if a *piece* is corrupt (same size, wrong bytes), every retry re-assembles the same bad bytes and fails identically. The release already publishes `SHA256SUMS.txt` per piece; the downloader never checks piece-level hashes (§4.2 F5).
6. **[Medium] No background-download restoration, and the "stale task" cleanup can kill live transfers.** There is no `AppDelegate`/scene-level session re-attachment: if the OS relaunches the app for a finished transfer (`sessionSendsLaunchEvents = true`), the UI still shows "Download Model" and nothing re-attaches. Worse, when the user re-taps, `downloadPart` cancels every running/suspended task it finds (`ModelDownloader.swift:326-330`) — including a **re-attached, nearly complete** background transfer from the previous launch. No `resumeData` is persisted, so an interrupted piece restarts from byte 0 (1.7 GiB) (§4.2 F6).
7. **[Medium] No device-tier or disk-space gating for a 3.3 GB model.** The download is offered on any device regardless of RAM (jetsam risk on 4 GB devices even with `increased-memory-limit`), there is no free-space pre-check, and assembly peaks at **~6.6 GB** (both pieces + the assembled file coexist until verification passes). The model also **never unloads** — `AssistantController` is an app-lifetime singleton and the code's own comment says gating/backgrounding unload/device-tier selection are still to come (`DrugAssistant.swift:47-48`) (§4.2 F7–F8).
8. **[Medium] Chat UX gaps that users feel immediately:** no Stop button during generation, no phase feedback (search vs. prefill vs. decode are all one "Thinking…"), no suggested questions, no copy/share action, plain-text rendering of markdown-shaped answers, silent truncation at `maxTokens = 512`, developer-facing "⚡ tok/s" stats shown to nurses, and raw engine error strings ("llama_process failed with code -3") surfaced as-is (§5).
9. **[Low] Documentation/count drift:** "2,383 drug monographs" comments survive at `RootView.swift:743` and `WatchDrugReference.swift:131` (actual: 2,556); the `AIAssistantView` doc comment claims lab panels are searchable but `LibraryWideProvider` never queries Labs; README's sidebar table has no AI Assistant row and the changelog heading still says v5.4.6 (§4.2 F11–F12).
10. **[Info] Hygiene is good.** No force-unwraps, `TODO/FIXME`, or stray `print()` in app/package sources; secrets (`AuthKey_*.p8`) confirmed git-ignored and untracked; the 264 MB llama xcframework and 3.4 GB GGUF are git-ignored as designed (fresh-clone bootstrap caveat in §4.2 F14); watch drug index rebuilt 2026-12-08 and verified in sync (2,556 = 2,556).

---

## 2. Repository state (verified 2026-12-09)

| Asset | State |
|---|---|
| Version | 5.8.1 (111), working tree clean, HEAD `d5aba19` |
| December LLM workstream (post-audit) | build 107 agreement-gate fix (`@State`→`@StateObject`), 108 background-URLSession download fix, 109 grounding fallback + thinking indicator + tok/s, 110 thinking toggle, 111 Merck+DSM grounding — all reviewed in this pass (§4) |
| Drug monographs | `DrugInfo/` 2,556 folders / 308 MB, all with `drug-information.txt` |
| Merck / DSM | 2,834 topics (28 MB) / 54 disorders (3.1 MB); data unchanged since Oct 9 / Nov 3 |
| Watch reference | `drugs.{index,content}` rebuilt 2026-12-08 13:48 — **2,556 index lines = 2,556 folders ✓** (yesterday's §1.1 item resolved); `dsm.*`/`merck.*` postdate their last data changes ✓ |
| LLM package | `NurseVaultLLM` 21/21 tests pass (re-run today); `spike-bench` CLI intact; vendor llama.xcframework b13037 (264 MB, git-ignored) |
| Model | MedGemma 2 E4B It UD-IQ2_M, 3,545,079,008 B, SHA-256 `cde4622…fc51`, hosted as 2 pieces on `models-v1`; not bundled |
| IV card set | `DrugInfoIV/` scaffold + 1 sample card (Amiodarone); not wired into any target yet (planned per its README) |
| `NurseVaultCore` | still **no test target** (carried forward) |

---

## 3. Re-verification of the 2026-12-08 audit

| Item | Status |
|---|---|
| §1.1 stale watch drug index | **Resolved** — rebuilt Dec 8 13:48; 2,556 entries match `DrugInfo/` exactly |
| §1.2 `monograph_report.csv` quoting | Unchanged (319 rows, csv-module parse); no action taken since |
| §1.3 no Core tests | **Still true** — carried forward |
| §1.6 stale "2,383" comments | **Still present** — `RootView.swift:743`, `WatchDrugReference.swift:131` (comment-only; not user-facing) |
| §1.7 repo hygiene | Holds; `.asc/` unchanged; vendor + LLMModels remain git-ignored |
| Agreement gate (`@StateObject` fix, build 107) | Verified in `NurseVaultApp.swift` — gate + re-acceptance sheet wired correctly |
| Download stall fix (build 108) | Verified — background session + delegate progress in `ModelDownloader`; rationale comments match the documented device failure |

---

## 4. LLM stack deep dive

### 4.1 Pipeline map (as shipped in 5.8.1)

```
User question
  → LibraryWideProvider.candidateDocuments        (RootView.swift:1052-1151)
      nameHits (whole-question substring)  →  contentHits: full 308 MB + 28 MB + 3 MB scan
      → detailedContent per hit (raw-text cache, parse() per call, @MainActor)
  → SectionRanker.retrieve                       (lexical: 2.5·title + 1.0·body + phrase + 0.75 name-boost)
  → GroundingPromptBuilder.build                 ([S#] labeled excerpts; ungrounded fallback prompt)
  → LlamaEngine.generate                         (chat template w/ gemma fallback, KV cleared per turn,
                                                  chunked prefill ≤2048, min-p 0.05 + temp 0.3 + dist,
                                                  single-turn — history never fed back)
  → streamed UI                                  (flush every 6 tokens, "Thinking…" until first token)
```

`AskAboutDrugSheet` (single monograph) shares everything downstream of the provider and is **not** affected by F1–F3 (no library scan; one cached monograph).

### 4.2 Findings

**F1 [High] Per-question full-corpus scan — the dominant latency source.**
`nameHits` (`DrugReference.swift:187`) tests `searchName.contains(normalize(entireQuestion))` — it fires only when the user types (essentially) a bare drug name. Real questions ("max dose of digoxin in renal impairment?") never match → `VaultSearch.scanContent` re-reads and re-folds all 2,556 files **every question**, with zero caching (the vault search cache in `Search.swift` covers user documents only). `searchMerck` (`RootView.swift:1113-1131`) skips name hits entirely and scans 2,834 files per question. Measured (§4.4): 2.52 s on M3 Max @ 4 workers; ~6–10 s on iPhone-class hardware — *before* parsing (F4) and prefill. The "Thinking…" indicator gives no phase information, so users cannot tell whether the app is working or frozen.

**F2 [High] Merck/DSM candidates are always truncated away (build 111 regression-in-effect).**
`RootView.swift:1065-1079`: drugs get `limit` (6), Merck `limit/3` (2), DSM `limit/3` (2); the merged list is then cut with `all.prefix(limit)` — drugs first. Whenever ≥6 drug candidates exist, **zero** Merck/DSM excerpts reach the ranker, yet their full-library scans still ran. The comment ("SectionRanker downstream will re-rank by relevance anyway, so this is just a starting pool") describes the right intent; the `prefix(limit)` defeats it.

**F3 [High] Candidate selection is alphabetical, not relevance-based.**
`scanContent` yields at most one hit per file, in file order; `entries` is sorted by drug name. `prefix(limit)` keeps the first six *alphabetically* among all matches (398 for "serotonin syndrome" in today's benchmark). Ranking quality downstream can only work over what survives this filter.

**F4 [Medium-High] Re-parse per question on the main actor.**
`detailedContent` (`DrugReference.swift:249-267`) caches raw text and calls `parse()` on every hit — up to 6 full monograph parses per question inside `@MainActor` `LibraryWideProvider`. `MerckTopicLibrary.fullText`/`DsmTopicLibrary.fullText` do cache raw strings (no re-read after first), but section assembly still happens per query. Parsing is not enormous per file, but it is main-thread work during the already-slow thinking phase, repeated identically for every question about the same drug.

**F5 [Medium] Corrupt-piece retry loop.**
`runDownload` keeps pieces after a checksum mismatch ("Completed pieces were kept, so retrying resumes" — `ModelDownloader.swift:60`). That is correct for a *truncated transfer*, but a piece that is wrong-at-full-size (bad move, flaky storage, re-uploaded asset with same size) fails forever with no self-healing path. The release publishes per-piece `SHA256SUMS.txt`; `HostedModel` carries no per-piece hashes and the downloader never verifies them. Fix: add `partSHA256: [String]` to `HostedModel`, verify each piece after download/resume, and delete-and-redownload any piece that fails.

**F6 [Medium] Background-download lifecycle gaps.**
(a) No session restoration at launch: `sessionSendsLaunchEvents = true` relaunches the app when a transfer completes, but nothing reconstructs the session/delegate/UI state (no `AppDelegate`, no launch-time check of `Models/`), so the user sees the idle "Download Model" panel again. (b) The stale-task cleanup (`ModelDownloader.swift:326-330`) assumes every running/suspended task belongs to a *previous* run — but a re-attached background session returns its **live** tasks, which get cancelled, discarding up to 1.7 GiB of progress. (c) No `resumeData` persistence: cancellation or failure loses intra-piece progress entirely. (d) Minor: progress fraction jumps to 100% instantly on resume-from-pieces (by design) but is labelled identically to live download; no speed/ETA shown.

**F7 [Medium] No device/disk gating; 6.6 GB assembly peak.**
The 3.3 GB download is offered unconditionally: no `ProcessInfo.physicalMemory` check (4 GB devices risk jetsam even with the entitlement), no `volumeAvailableCapacityForImportantUsage` pre-check, and `assemble` writes the full 3.3 GB output while both pieces still exist → **~6.6 GB peak** until verification deletes the pieces. Cheap mitigations: gate the offer at ≥6 GB RAM with explanatory copy; pre-check free space and surface "Needs ~7 GB free"; rename piece 1 → destination and append piece 2 (same-volume rename is free) to cut the peak by one piece.

**F8 [Medium] The model never unloads.**
`AssistantController.shared` holds a loaded ~3 GB Metal-resident model for the app's lifetime; its own comment defers "gating, backgrounding unload, and device-tier model selection" (`DrugAssistant.swift:47-48`). Auto-load also fires from `.task` on tab/sheet appearance — a multi-second-to-minute load with only a spinner, no elapsed-time feedback, and no way to avoid the memory residency if the user opened the tab by accident. Recommend: idle/background unload (scenePhase + timer), load-on-first-question (or explicit "Load model" button), and elapsed-time copy ("Loading… 23 s — first load can take up to a minute").

**F9 [Low-Medium] `namedInQuestion` boost almost never fires.**
`SectionRanker.swift:115-121` boosts a document when the question *contains the full folded title* ("digoxin and digitek") or a full alternate name. Verified against `DrugInfo/Digoxin and Digitek/names.txt`: `alternateNames` = folder name + trade names only (Digitek, Lanoxicaps, Lanoxin…) — **the generic name is not in the list**. So the boost fires for a brand-name query (the unit test's "lanoxicaps…") but never for the most common query pattern, the bare generic ("digoxin toxicity" contains neither "digoxin and digitek" nor any brand). The 0.75 boost is effectively dead for generic-name questions; those rely on body-token coverage alone. Fix: token-intersect title/brand/generic tokens (length ≥4, non-stopword) against query tokens.

**F10 [Low] Developer metrics in clinical UI.**
"⚡ 18.3 tok/s · 214 tokens" (`RootView.swift:930`, `DrugAssistant.swift:343`) is useful for tuning and meaningless — arguably confusing — to a nurse. Hide behind `#if DEBUG` or a Settings toggle.

**F11 [Low] Stale counts.** "2,383 drug monographs" (`RootView.swift:743`), "Browse or search 2,383 drugs" (`WatchDrugReference.swift:131`, comment only). Actual: 2,556. (Carried from yesterday's §1.6.)

**F12 [Low] Claims vs. reality.** `AIAssistantView`'s doc comment promises "lab panels" (`RootView.swift:742-744`); `LibraryWideProvider` queries drugs/Merck/DSM only — **Labs is not grounded**, despite lab-range questions ("normal range for potassium?") being exactly what nurses ask. README sidebar table omits AI Assistant; README changelog heading still says v5.4.6.

**F13 [Low] ~300 lines of duplicated chat UI.** `AskAboutDrugSheet` and `AIAssistantView` are near-identical (setup panel, download panel, chat panel, message row, sources disclosure, send/update logic). Every UX fix below must be made twice unless extracted into one shared `AssistantChatView` (parameterized by provider + title).

**F14 [Info] Fresh-clone build caveat.** `Package.swift` hard-references the git-ignored `vendor/build-apple/llama.xcframework` binary target; a fresh clone cannot resolve `NurseVaultLLM` until the xcframework is placed manually. Same for `LLMModels/` (download source of truth). Document the bootstrap (fetch script + checksums) in README, or move to a versioned remote binaryTarget.

### 4.3 What is already good (keep)

- Grounding-first contract is well designed: labeled `[S#]` excerpts, exact-quote rule for doses, explicit general-knowledge fallback with a UI badge, ungrounded-detection instead of silent hallucination.
- Single-turn grounding (fresh retrieval per question, no stale KV context) is the right call at 2–4B scale and keeps prompts inside 4K context.
- `LlamaEngine` hygiene: actor isolation of C pointers, chunked prefill with continuing positions, logits only on last chunk, cancellation between tokens, template fallback chain with one-time diagnostic, deterministic sampling (good for clinical use), `min_p`+temp sampler matching upstream idiom.
- `ModelDownloader` fundamentals: background session (survives lock/suspend), piece-granular resume, streaming assemble + SHA-256 (constant memory), stale-assembly cleanup, cancellation semantics handled correctly around delegate events, pure helpers unit-tested.
- Test suite (21 tests) covers tokenizer, ranker determinism, budget truncation, downloader pure stages, and **real-monograph** retrieval against both Merck-native and Davis-OCR text.

### 4.4 Measured retrieval cost (2026-12-09, this repo's data)

App-equivalent benchmark (read UTF-8 → `folding([.caseInsensitive, .diacriticInsensitive])` → substring match; 4 parallel workers = `AppLimits.scanWorkers`; query "serotonin syndrome"):

| Library | Files | Size | Matches | Wall time (M3 Max, 4 workers) |
|---|---|---|---|---|
| `DrugInfo/` | 2,556 | 308 MB | 398 | 2.13 s |
| `MerckTopics/` | 2,834 | 28 MB | 16 | 0.37 s |
| `DSM5TR/` | 54 | 3.1 MB | 1 | 0.03 s |
| **Total per question** | 5,444 | 339 MB | — | **2.52 s** |

Single-threaded (worst case / cold thermal state): 9.1 s. iPhone-class devices run string folding ~2.5–4× slower than an M3 Max core → plan for **~6–10 s retrieval** on phone hardware today. Add prefill (≈2–2.5K-token grounded prompt) and decode (~15–30 tok/s), and a full answer plausibly takes 20–60 s on device.

---

## 5. End-user-experience improvement roadmap (LLM assistant)

Ordered by user-visible impact. Items marked ★ are the recommended next sprint.

### A. Make answers arrive fast (retrieval) ★

1. **★ Fix F2/F3 first — one-line-ish, big quality win.** Drop the `prefix(limit)` truncation (pass the merged pool to the ranker; it already caps at `maxExcerpts`), and interleave sources (e.g. drugs 4 + Merck 1 + DSM 1 of a 6-pool) or rank *across* libraries before cutting. Simultaneously make `contentHits` pool selection relevance-aware: score hits by (a) number of query tokens found in the document, (b) match position/specificity, or simply raise the drug candidate limit to ~12–16 and let `SectionRanker` do its job (its cost is linear in candidate sections and runs off-main).
2. **★ Token-level name matching + cache.** Replace whole-question `nameHits` with token intersection against `searchName` tokens (any drug/brand token ≥4 chars in the question → candidate). Build the tokenized name index once at `DrugLibrary` load (2,556 entries — trivial memory).
3. **★ Prebuilt retrieval index (the structural fix).** Follow the watch-reference precedent: `scripts/build_grounding_index.py` emits a compact inverted index (folded token → docIDs, plus per-doc section title tokens) bundled as a few-MB asset. Query path becomes: index lookup → read top ~12 documents (~1.5 MB) → rank sections. Per-question I/O drops from 339 MB to ~2 MB; retrieval goes from seconds to milliseconds, and F1 disappears on every device tier. Interim (no new asset): build an in-memory folded-token index lazily on first assistant use in a background task, with a "Preparing reference index…" one-time state.
4. **Cache parsed documents (F4).** Store `DrugInfoParsed` (or the built `[ReferenceDocument]`) per entry id alongside the raw-text cache; move `parse`/document-building off the main actor (`nonisolated` static parse + hop). Same drug asked about twice → zero parse cost.
5. **Medical abbreviation expansion.** Nurses write "MI", "HTN", "CKD", "PO", "BID", "DVT", "PE", "GI bleed". A small curated synonym map applied in `QueryTokens.tokenize` (expand → also search original) will markedly improve hit rate for shorthand questions. Cheap, testable, no index required.

### B. Make the wait feel intentional (perceived performance) ★

6. **★ Phase-labeled progress.** Replace the single "Thinking…" with: "Searching 2,556 monographs…" → "Reading N sources…" → "Writing answer…". Users tolerate 10 s with narration; they don't tolerate silence. (Also a diagnostic: makes F1 regressions visible in support screenshots.)
7. **★ Stop button during generation.** The engine already supports it (`generate`'s stream `onTermination` cancels the task; `runGeneration` checks `Task.isCancelled` between tokens). Hold the `AsyncThrowingStream`/task in `@State`, swap Ask→Stop while busy, keep the partial answer with a "(stopped)" marker.
8. **Load-progress honesty (F8).** Show elapsed seconds while loading ("Loading model… 14 s"), consider load-on-first-question instead of on-tab-appearance, and add idle/`scenePhase` unload to release ~3 GB when the assistant is left.

### C. Make answers better (quality)

9. **★ Fix F9** (token-intersect name boost) and consider a **confidence tier**: when the top excerpt score is low-but-passing (e.g. <0.5), render the sources badge in amber ("Weak match — verify") instead of the default. Reduces false-confidence from weak grounding; pairs with the existing ungrounded badge.
10. **Tappable `[S#]` citations.** Parse `[S\d+]` out of the streamed text and render as buttons that expand/scroll to the matching source in the disclosure. Turns "sources shown" into "sources checkable" — the core trust feature of a grounded clinical answer.
11. **Markdown-lite rendering.** The model emits `**bold**`, `-` bullets, numbered lists; `Text(item.text)` shows the raw syntax. Minimal fix: line-based bullet/bold cleanup, or `AttributedString(markdown:)` per paragraph. Big perceived-quality jump for small effort.
12. **Truncation handling.** At `maxTokens = 512` answers stop mid-sentence silently. Detect finish-due-to-limit (generated == maxTokens and no EOG) and either append "…(answer limit reached — ask a more specific question)" or offer a "Continue" button that re-asks with the partial answer in context. Consider 768 for library-wide answers.
13. **Multi-turn follow-ups.** "…and in pregnancy?" currently retrieves against those words alone. Cheap version: prepend the previous question to the retrieval query (query rewriting on the client); fuller version: include the last 1–2 Q/A turns as context messages and stop clearing KV between turns of one conversation (engine change: optional `keepContext` flag). This is the most common chat-pattern failure after speed.
14. **Ground Labs (F12).** Wire `LabReference` into `LibraryWideProvider` as a third/fourth source — "normal potassium", "INR therapeutic range", "D-dimer cutoff" are high-frequency nursing questions the app can already answer verbatim. Also update the doc comment (and README) to match reality whichever way it goes.
15. **Friendlier errors + retry.** Map `LlamaError`/download errors to human copy ("The model ran into a problem — your question wasn't lost") with a Retry action; keep the technical string in a details disclosure or log. Current UI can show "llama_process failed with code -3".
16. **Suggested questions.** Empty-state chips: drug sheet → "Maximum adult dose?", "Renal impairment?", "Key interactions?", "Overdose response?"; assistant → "Serotonin syndrome signs", "Normal K⁺ range", "Metformin hold criteria". Improves discoverability and gives the ranker well-formed queries.

### D. Make the download survivable

17. **★ Per-piece SHA-256 verification (F5)** with delete-and-refetch on mismatch — ends the corrupt-piece loop; the hashes already exist in `SHA256SUMS.txt`.
18. **★ Resume UX (F6).** On launch (and on tab appearance), scan `Application Support/Models/` for pieces; show "Resume download (1.2 GB of 3.3 GB done)" instead of the cold idle state; re-attach the background session at launch instead of cancelling live tasks; persist `resumeData` for intra-piece resume.
19. **Speed + ETA + network copy.** Bytes/sec and time-remaining are easy from `didWriteData`; add "Wi-Fi recommended — this is 3.3 GB" once before starting on cellular (currently `allowsExpensiveNetworkAccess = true` silently permits cellular).
20. **Disk-space pre-check + lower assembly peak (F7).** `volumeAvailableCapacityForImportantUsage` before starting; rename-piece-1-then-append assembly to cut ~1.7 GiB off the peak.
21. **"Delete AI model" in Settings → AI Assistant.** Users must currently free 3.3 GB via iOS Settings gymnastics; a destructive-style row with confirmation completes the storage story.
22. **Device-tier gate (F7).** Below the tested RAM floor (measure on the oldest supported device; likely ≥6 GB), replace the download offer with an explanatory unavailable state rather than inviting a jetsam crash loop.

### E. Code health for the assistant (enablers)

23. **★ Extract the shared chat UI (F13)** into one `AssistantChatView` used by both surfaces — every item above lands once, not twice.
24. **Retrieval regression harness.** Extend `spike-bench --grounded-query` into a scored eval set (question → expected drug/section; plus latency assertion). Run it whenever the index/ranker changes — today, retrieval quality changes are only visible by manual spot checks.
25. **Context-size by device tier.** `contextSize: 4096` is hardcoded; 8192 is safe on 6 GB+ devices and would allow a larger excerpt budget (more sources per answer). Gate via the same tier check as #22.
26. **Housekeeping:** fix F9/F11/F12 comments and counts; add AI Assistant row + current changelog to README; document the vendor-xcframework bootstrap (F14).

---

## 6. General clean-code pass (rest of app)

- **Hygiene scan:** zero `try!`/`as!`/`fatalError`, zero `TODO/FIXME/HACK`, zero stray `print()` across `Sources/iOS`, `Sources/Watch`, and both packages' sources. Logging is unified on `os.Logger` with `privacy: .public` where appropriate.
- **Secrets:** `AuthKey_Y9YADVN9Z2.p8` confirmed matched by `.gitignore:39` (`AuthKey_*.p8`) and absent from `git ls-files`. `fastlane/` tracked files contain no key material (Appfile/Fastfile/metadata only).
- **Large binaries:** `Packages/NurseVaultLLM/vendor/` (264 MB xcframework) and `LLMModels/` (3.4 GB GGUF) are git-ignored (`.gitignore:57,60,64`) — deliberate per README; see F14 for the fresh-clone caveat.
- **December fixes verified in place:** agreement gate `@StateObject` (`NurseVaultApp.swift`), store-load retry UI (`RootView.swift` "Vault Unavailable" + `retryStoreLoad`), save-failure alerting (`saveFailureCount`), search-cache dual-limit eviction (`Search.swift:283`), scene-phase coalesced reload (`RootView.swift:326`).
- **Watch reference:** drug index rebuilt and verified in sync; dsm/merck indices postdate their data's last change. No action.
- **Tests:** `NurseVaultLLM` 21/21 green (run today). `NurseVaultCore` still has no test target — the highest-value next tests are the store load/save failure paths and `ArticleHeaderStripper` edge cases (carried forward).
- **Build sanity:** `xcodebuild -list` resolves both local packages cleanly; targets NurseVault / NurseVault Watch / NurseVault Watch Widget present. (Full device build not re-run this pass; build 111 shipped yesterday from this tree.)

---

## 7. Carried forward (unchanged from 2026-12-08)

1. `NurseVaultCore` test coverage (now also the natural home for retrieval-index tests if the index lands in Core).
2. Store-metadata push via spaceship (ASC localization "already exists" bug workaround, old §5.4).
3. Manual store provisioning profile `nv-store-580` (expires 2027-09-29) — keep documented procedure until a `match`-style setup exists.
4. `monograph_report.csv` curation (92 flags: 59 pronunciation-like, 31 no-drug-name, 2 short/numeric) feeding the IV + all-others card refresh; `DrugInfoIV/` scaffold awaits curation.
5. Consider untracking the 875 MB `.asc/` artifacts.

---

## 8. Post-audit changes (same day, session 2)

Implemented immediately after this audit, in preparation for the incoming
searchable PDF-book collection:

1. **F2 fixed** — `LibraryWideProvider` now merges sources round-robin (no
   `prefix(limit)` starvation; pool = `limit * 2`, ranker picks from all of
   it). Merck/DSM candidates actually reach the prompt now.
2. **PDF-books scaffold added** (`Sources/iOS/Books/`, ~1,100 lines +
   `scripts/build_books_index.py`): `PdfBookLibrary` (index + directory-scan
   fallback, page-aware content search over fold-once cached text),
   `PdfBookTextStore` (PDFKit extraction → disk cache keyed by content-hash
   id), reader UI (PDFView + go-to-page + Find-in-book with page jumps),
   `PdfBookReferenceProvider` (matching-pages → ranked grounding sections),
   universal-search + assistant wiring. **Invisible until a `Books/`
   resource ships** — zero user-visible change in data-less builds. The
   scaffold deliberately avoids F1's pattern for books: text is resolved and
   folded once per book (budget-cached, `AppLimits.maxBookTextCacheBytes`),
   never re-scanned from scratch per query.
3. **F12 (partial)** — the assistant now grounds a fourth source (books);
   Labs grounding remains open.
4. Verified: iOS **and** macOS builds succeed (Swift 6 mode), `NurseVaultLLM`
   tests still 21/21, packaging script exercised against a real PDF
   (stable ids, metadata + subject-folder layout, PDFKit extraction and
   form-feed round-trip confirmed).

Still open from §1: F1 (drug/Merck full-corpus scan — the prebuilt grounding
index recommendation stands), F3–F11, F13–F14.

---

## 9. Verification log (2026-12-09)

- `swift test` in `Packages/NurseVaultLLM` → 21/21 passed (0.28 s).
- App-equivalent retrieval benchmark (read+fold+match, 4 workers, query "serotonin syndrome"): DrugInfo 2.13 s / Merck 0.37 s / DSM 0.03 s on Apple M3 Max, 48 GB; single-threaded total 9.07 s. Script preserved at `/tmp/scan_cost4.swift` (recreate from §4.4 if needed).
- `git status` clean; `git log` confirms builds 107–111 timeline (all 2026-12-08 14:04–16:48, after the previous audit was written at 13:49).
- Watch index counts: `grep -c "" drugs.index` = 2,556; `ls DrugInfo | wc -l` = 2,556.
- `git check-ignore -v` confirms `AuthKey_*.p8`, `vendor/`, `LLMModels/`, `*.gguf` ignored; `git ls-files` confirms untracked.
- Line-level citations re-verified against HEAD `d5aba19` (file:line references in §4.2 are exact).
