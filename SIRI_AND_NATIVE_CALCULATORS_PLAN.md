# Plan: Siri Integration + Finish Native (Pure Swift) Calculators

**Created:** 2026-12-19 · **Status:** proposed · **Companion docs:** `CHANGES.md`, `CLEAN_CODE_AUDIT.md`

Two workstreams, sequenced so the calculator routing fix (P0, found 2026-12-19) lands first
and Siri's calculator intents land last.

---

## Part A — Siri / App Intents integration

### Current state (verified 2026-12-19)

- Zero Siri/Shortcuts/App Intents code anywhere (`grep` over `Sources/` + `Packages/` is empty).
- iOS deployment target **17.0** → the **App Intents** framework (iOS 16+) is fully available.
  No legacy SiriKit `INIntent` needed, and **no special entitlement** (the
  `com.apple.developer.siri` entitlement is SiriKit-only) and **no Info.plist keys** for
  basic App Shortcuts. Info.plist is generated (`GENERATE_INFOPLIST_FILE = YES`).
- `RootView` already has the exact anchors Siri needs: `SidebarItem` (every reference tab)
  and `PendingItem` (`.drug / .merck / .dsm / .book / .document`) — built for universal
  search's programmatic navigation. Siri deep links reuse this machinery.
- Entity sources are ready: `DrugLibrary` (2,509 `DrugEntry`: `drugName` + `brandNames` +
  folded keys), `MerckTopicLibrary` (2,834), `DsmTopicLibrary` (56), labs tables,
  `WatchCalculatorCatalog` (36 native calc specs → 172 after Part B).
- `UniversalSearchManager.performSearch(query)` already fans out across all bundled
  references — a search intent wraps it instead of duplicating it.

### Architecture decisions

1. **App Intents, not SiriKit.** One declaration each covers Siri voice, the Shortcuts
   app, Spotlight suggestions, and the Action button; `perform()` is plain Swift and
   unit-testable without a device.
2. **Intents live in the app target** (`Sources/iOS/Intents/`) because they touch app
   state (router + libraries). If the watch phase wants shared definitions, extract a
   small `NurseVaultIntents` SPM target later — don't preempt.
3. **Routing: introduce `AppRouter`** (`@Observable`, injected via `.environment`) holding
   `selection: SidebarItem?`, `pendingItem: PendingItem?`, `searchQuery: String?`.
   RootView's equivalent `@State` moves behind it so an intent can set the route while
   `openAppWhenRun = true` brings the app forward. (Minimal-diff alternative: a
   "pending route" in `UserDefaults` consumed on appear — rejected; the router is
   ~half a day and removes the notification dance.)
4. **Medical safety posture:** voice output stays *navigational* ("Opening the epinephrine
   card in Nurse Vault") — **no spoken dosing from Siri**. Anything that surfaces clinical
   values renders in-app under the existing "verify against your institution's protocol"
   disclaimer (`NativeCalculatorDetailView` already enforces this). This also keeps App
   Review risk low: no entitlements, no data collection, `PrivacyInfo.xcprivacy` unchanged.

### Phases

**Phase 0 — Router refactor (~0.5 day)**
- [x] Extract `AppRouter` from RootView's `selection`/`pendingItem`/search state; RootView
      observes it; universal search keeps working unchanged (it already writes the same state).
- [x] All intents conform with `openAppWhenRun = true` and set router state in `perform()`.

**Phase 1 — Lookup & open (core value, shippable on its own) (~2–3 days)**
- [x] `OpenDrugCardIntent` — `QueryDescriptor` over a `DrugQueryEntity` built from
      `DrugLibrary.entries` (generic + brand names ≈ 5–7k query strings; suggestions ranked
      by folded prefix match). Build the entity index lazily once per launch **reusing**
      `DrugLibrary.loadIfNeeded()` — never rescan 2,509 folders.
      Phrases: "Open *X* in Nurse Vault", "Look up *X* in Nurse Vault".
      perform(): exact folded match → `pendingItem = .drug(entry)`; ambiguous → open
      universal search results for the term.
- [~] `SearchReferenceIntent` — free-text `query` ✓; **scope enum still pending**
      (UniversalSearchManager has no scopes yet — needs its own focused pass).
- [x] `OpenReferenceSectionIntent` — enum parameter over the reference tabs; sets
      `selection`. Phrases: "Open Code Blue in Nurse Vault", "Open the drug reference".
- [x] `OpenCalculatorIntent` — `QueryDescriptor` over `WatchCalculatorCatalog` titles;
      opens the native spec detail.
- [x] Unit tests: each intent's `perform()` → expected router state (resolve paths:
      exact / fuzzy / ambiguous / not-found).

**Phase 2 — Deeper integration (~1–2 days)**
- [x] `AskAssistantIntent` — pre-fills and sends in `AssistantChatView`. The model-
      not-downloaded case routes into the chat, whose existing model-check UI is the
      actionable path (a separate dialog would duplicate it).
- [ ] `CalculateWithIntent` (stretch — lands after Part B Phase 2) — runs a native spec with
      provided parameters, returns result rows as `.dialog` **plus** opens the detail view;
      parameter schema generated from each spec's `fields`; every dialog ends with the
      verify-per-protocol line.
- [x] Programmatic **donation** of recently viewed drugs/calculators (Siri Suggestions)
      — `IntentDonations.swift`, throttled once per entity per launch; drug cards
      donate only after the monograph loads.
- [x] `AppShortcutsProvider` gallery: curated top ~10 phrases (17 total) (faster Siri recognition,
      discoverability in the Shortcuts app).
- [x] Spotlight: entity suggestions pick up automatically; SF Symbol thumbnails on
      drug/calculator/section entities mirror the in-app sidebar icons.

**Phase 3 — Watch + polish (~1 day)**
- [ ] watchOS companion intents (App Intents availability is satisfied by the watch
      deployment target): "Hey Siri, open epinephrine on my Watch". Duplicate minimal
      intent types in the watch target, or extract the shared package from Phase 2 if the
      surface grows.
- [x] Docs: README section + CHANGES.md entry. No App Store listing/privacy changes needed.

### Risks / notes
- Phrase collisions with other medical apps → always include "Nurse Vault" in phrases.
- ~7k-name suggestion index must stay off the main thread at launch ( DrugLibrary load is
  already async — hook the entity index onto it).
- No background/spoken clinical answers (safety + review posture).

**Estimate: ~5–7 focused days; Phase 1 alone is a releasable increment.**

---

## Part B — Finish converting calculators to pure Swift

### Current state (verified 2026-12-19)

- Manifest `Sources/iOS/Resources/ClinicalCalculators/Data/manifest.json`: **174 rows but
  172 unique files** — `SodiumHyperglycemiaKatz.htm` is an exact duplicate row;
  `WHOInfantWeightForLength.htm` appears twice with differing fields. README's "174"
  overstates; dedupe first.
- Native specs: **36** in NurseVaultCore (`WatchCalculators.swift` batch 1 = 15,
  `CalculatorSpecs2.swift` batch 2 = 21); pure `@Sendable compute` closures; hand-computed
  tests (`CalculatorSpecs2Tests`, 17 tests; Core suite 47/47).
- **P0 BUG — iOS native-first routing never fires.** `ClinicalCalculator.id` is the file
  name *with* extension (`"AtrialFibCHADSVASc.htm"`); spec ids have no extension
  (`"AtrialFibCHADSVASc"`). `ClinicalCalculatorDetailView` compares them directly
  (`$0.id == calculator.id`) → always nil → **all 174 still render in WKWebView on
  iPhone**. Commit 258e45c's "iOS routes native-first" was never actually effective on
  iOS. The watch is unaffected (its list reads `WatchCalculatorCatalog` directly).
- ID-mapping gaps that surface the moment routing is fixed (script-verified):
  | spec id | manifest reality | fix |
  |---|---|---|
  | `PERC` | `perc.htm` (case) | case-insensitive compare |
  | `MeanArterialPressure` | `MeanVascPres.htm` ("Mean Vascular Pressure") | explicit remap |
  | `TBW_Watson` | TWO files: `TBW_W_Watson.htm` / `TBW_M_Watson.htm` | check spec fields; split into two specs or add a sex choice |
  | `ShockIndex` | **no manifest source at all** | decide: keep as extra watch-only spec or locate intended source |
- Remaining unported: **~140 files** (172 unique − 32 matched).
- HTML bundle cost: `Data/` = **4.9 MB** (174 htm + css + images) plus a WKWebView process
  per open today.
- Field kinds available: `number(unit:)`, `choice`, `multiChoice`. Gaps the remaining set
  will hit: unit-system toggles (lb/kg, in/cm — expressible as `choice`), **lookup-table
  calculators** (BP percentiles ×3, WHO infant weight ×2 — need transcribed constant
  tables), possibly date inputs (audit first).

### Phases

**Phase 0 — Routing fix + manifest cleanup (P0, ~0.5 day)**
- [x] Fix matching in `ClinicalCalculatorDetailView`: normalize both sides
      (lowercased, extension-stripped `URL(fileURLWithPath:).deletingPathExtension()`)
      plus the four explicit remaps above.
- [x] Dedupe `manifest.json` (174 → 172 rows).
- [x] Regression test: every spec id resolves to exactly one manifest entry and vice
      versa (fails on future orphans/dupes); wire into the Core suite.
- [x] Correct the watch footer ("the full 174-calculator collection is on iPhone").
- [x] Ship in build 117 — shipping as v5.13.0 (117).

**Phase 1 — Infrastructure for scale (~1 day)**
- [x] Audit the remaining sources (`scripts/triage_calculators.py` → `calculator_triage.csv`:
      136 to port = 39 simple-formula / 1 moderate / 37 multi-branch / 59 table-lookup;
      104 use JS range validation, 16 are multiChoice candidates) → triage
      simple-formula vs table-lookup vs multi-branch; confirm whether any need new field
      kinds (`date`? validated `number` ranges?) beyond `choice`-expressible toggles.
- [ ] Lookup-table support: transcribed constant tables in code with source attribution
      (same verbatim-bundled posture as the htm files; `formulaNote` + `merck_page` kept).
- [ ] Batch protocol (proven by batch 2): per batch — transcribe from `Data/*.htm`,
      spec + `formulaNote` quoting source, ≥1 hand-computed test per spec incl. edge
      cases (missing input, boundaries), Core suite green, docs count updated.
- [ ] File organization: `CalculatorSpecs3.swift`, `4.swift`, … catalog `all` concatenates.

**Phase 2 — Porting batches (~140 specs, 8–10 batches × 15–18) (~6–9 days)**
- [ ] Order: high-use/simple first (AlcoholScreen, ArterialBloodGas, BODE, …),
      table-heavy last (BP percentiles, WHO growth).
- [ ] Per batch: spot-check a random sample against the live Merck widget
      (`widget_url` in manifest); record formula ambiguities in `formulaNote`.

**Phase 3 — Cutover to pure Swift (~1 day)**
- [ ] Gate: routing regression test green for **all** entries (no manifest row without a
      native spec) — only then remove the fallback.
- [ ] Flip the iOS list to render from the native catalog (manifest kept only for
      `merck_page` provenance links, or slimmed to {file, title, merck_page}).
- [ ] Delete the WebView path: `ClinicalCalculatorWebView`, the `#if os(iOS)` fallback
      branch, `Data/*.htm` + css + images + `index.html` from the bundle (**−4.9 MB**),
      `grep -rn "WKWebView" Sources/iOS` → zero calculator hits.
- [ ] Docs: README ("174 medical calculators" → accurate native count), watch footer,
      CHANGES.md; record app-size delta.

### Risks
- **Formula transcription errors are a patient-safety issue** → hand-computed tests for
  every spec + source-quoting `formulaNote` + second-pass review diff vs the htm
  (batch-2 pattern), and never delete the WebView path before the gate in Phase 3.
- Table-heavy calculators carry large constants — verify against published table samples.
- Licensing posture unchanged: formulas transcribed with attribution, `merck_page`
  provenance links preserved (same as batches 1–2 and the bundled htm).

---

## Cross-plan sequencing

1. **B-Phase 0 first** (live bug; unblocks honest "native" claims) → build 117.
2. **A-Phase 0+1 in parallel** (router + lookup/open intents) → build 117/118.
3. **B-Phases 1–2** batches roll through builds; **A-Phase 2** calculator intents land
   once the native catalog is complete.
4. **B-Phase 3** cutover + **A-Phase 3** watch/polish close the releases.

**Combined estimate: ~13–18 focused days; every phase ends shippable.**
