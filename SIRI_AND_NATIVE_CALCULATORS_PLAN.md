# Plan: Siri Integration + Finish Native (Pure Swift) Calculators

**Created:** 2026-12-19 · **Status:** Part A Phases 0–1 + most of Phase 2 **shipped** (builds 117–118) — remaining work detailed in "Remaining work — detailed plan" under Part A · **Companion docs:** `CHANGES.md`, `CLEAN_CODE_AUDIT.md`

Two workstreams, sequenced so the calculator routing fix (P0, found 2026-12-19) lands first
and Siri's calculator intents land last.

---

## Part A — Siri / App Intents integration

### Status update (2026-12-20) — §A-R items

- **§A-R1 (scoped search): DONE.** `SearchScope` (all/drugs/merckManual/dsmManual/books/
  documents — *no* `labs`: audit found labs is not a search source; deviation recorded),
  scope gating in `UniversalSearchManager`, scoped results chip, scope-interpolated gallery
  phrase. Core tests: `SearchScopeTests`.
- **§A-R2a (curated calculator intents): DONE, superseded by codegen.** All 36 ported specs
  now have typed generated intents (`Sources/iOS/Intents/Generated/`); the curated-gallery cap
  was relaxed to one phrase per intent per the codegen-now decision (deviation recorded in
  `SIRI_INTEGRATION_TODO.md` workstream 2). **§A-R2b (full 172-spec coverage): mechanism
  DONE, porting pending** — `CatalogDump` + generator + `GeneratedCalculatorIntentsTests`
  make every Part B batch self-enforcing; the 136 unported specs remain Part B calculator
  work (Part B + `calculator_triage.csv`).
- **§A-R3 (watch companion): DONE.** Watch-local `WatchRouter` (deviation: payloads differ —
  drug = Int entry id), `WatchDrugEntity`/`WatchCalculatorEntity` typeahead over Core's
  tested rankers, two watch intents, `WatchShortcuts` gallery (2 entries), and `WatchHomeView`
  route consumption (load-index-and-wait for drugs, detail jump for calculators, dismiss
  affordance).
- **§A-R4 (intent test hardening): PARTIAL.** Generated-intent integrity test + exhaustive
  catalog walk landed; app-target *struct instantiation* tests remain blocked (no unit-test
  target; UI-test run blocked by upstream llama.xcframework lacking an iOS-Simulator slice —
  see `CLEAN_CODE_AUDIT.md`). Mitigated by invariant 1 (all logic in Core, tested).
  *(Correction 2026-12-23: both blockers are gone — the hosted `NurseVaultTests` target
  exists since v5.14.0 (35 tests, incl. `IntentTests` pinning the intent shells), and
  `scripts/fetch_llama_artifact.sh` assembles the simulator slice.)*

*(The "Current state" snapshot below predates all of this and is kept for history.)*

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
- [x] `SearchReferenceIntent` — free-text `query` ✓ shipped; scope enum ✓ shipped as
      §A-R1 `SearchScope` (2026-12-20 — see the status update above; this list is the
      historical plan).
      (UniversalSearchManager has no scopes yet — detailed pass: §A-R1).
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
- [x] `CalculateWithIntent` (stretch — split per §A-R2: **2a** curated typed intents shipped
      in v5.14.0 on the 36 ported specs; **2b** full-catalog codegen landed with the Part B
      Phase 3 cutover, v5.17.0 — all 172 specs have generated typed intents, enforced by
      `make intents-check` + `GeneratedCalculatorIntentsTests`) —
      runs a native spec with provided parameters, returns result rows as `.dialog`
      **plus** opens the detail view; parameter schema from each spec's `fields`; every
      dialog ends with the verify-per-protocol line.
- [x] Programmatic **donation** of recently viewed drugs/calculators (Siri Suggestions)
      — `IntentDonations.swift`, throttled once per entity per launch; drug cards
      donate only after the monograph loads.
- [x] `AppShortcutsProvider` gallery: curated top ~10 phrases (17 total) (faster Siri recognition,
      discoverability in the Shortcuts app).
- [x] Spotlight: entity suggestions pick up automatically; SF Symbol thumbnails on
      drug/calculator/section entities mirror the in-app sidebar icons.

**Phase 3 — Watch + polish (~1 day)**
- [x] watchOS companion intents (§A-R3) — **DONE** (see "Status update (2026-12-20)" above):
      watch-local `WatchRouter` + drug/calculator entities + two watch intents +
      `WatchShortcuts` gallery + `WatchHomeView` route consumption; consumption side
      UI-tested (test05–07, v5.17.0). "Hey Siri, open epinephrine on my Watch" works.
- [x] Docs: README section + CHANGES.md entry. No App Store listing/privacy changes needed.

### Risks / notes
- Phrase collisions with other medical apps → always include "Nurse Vault" in phrases.
- ~7k-name suggestion index must stay off the main thread at launch ( DrugLibrary load is
  already async — hook the entity index onto it).
- No background/spoken clinical answers (safety + review posture).

**Estimate (original): ~5–7 focused days; Phase 1 alone is a releasable increment.**
Spent: Phases 0–1 + Phase 2 (all but `CalculateWithIntent`) shipped in builds 117–118 —
about 80% of the estimate. What remains is §A-R below.

### Remaining work — detailed plan (updated 2026-12-19)

**Already shipped** (commits `9f873fb`, `02987ab`, + fourth-pass improvements; in builds
117–118): `AppRouter` route bus in Core (tested) · `OpenDrugCardIntent` (QueryDescriptor
over 2,509 drug entries, generic + brand names) · `SearchReferenceIntent` (free text) ·
`OpenReferenceSectionIntent` · `OpenCalculatorIntent` (native catalog) ·
`AskAssistantIntent` · Spotlight entity suggestions + SF Symbol thumbnails · donations via
`IntentDonationManager` (iOS 27 SDK rewrite, throttled once per entity per launch) ·
17-phrase `AppShortcutsProvider` gallery · README/CHANGES docs.

Four items remain. 1–2 and 4 are iPhone-only and ship independently of Part B; 3 touches
the watch target; 2b is gated on the full native catalog.

#### §A-R1 — `SearchReferenceIntent` scope parameter (~0.5–1 day)

The intent enqueues `.search(query:)` and lands on unscoped results; "search *drugs* for
potassium" isn't expressible today.

1. `SearchScope` AppEnum (`all`, `drugs`, `merck`, `dsm`, `books`, `labs`, `documents`) —
   must be an AppEnum: the phrase/gallery metadata processor only interpolates AppEnum
   params (same constraint the gallery comments hit).
2. `UniversalSearchManager.performSearch`: gate each bundled source's query path by scope;
   default `all` preserves today's behavior exactly. Audit the fan-out first — results
   grouping and the router's `.search` consumption must stay compatible.
3. `AppRouter`: `.search(query:scope:)`; the universal-search UI keeps writing the same
   state.
4. Intent: optional `scope` parameter (default `.all`); the empty/whitespace guard stays
   (4th-pass #14). Phrases: keep "Search Nurse Vault for {query}"; add 2–3 curated scope
   phrases only if the metadata processor accepts them — verify by compiling, don't guess.
5. Tests: per-scope filtering hits only its source; `all` unchanged; empty guard; router
   state per scope.

**Accept:** "Search Nurse Vault for potassium in the drug reference" opens drug-only
results; omitted scope = current behavior; suites green.

#### §A-R2 — `CalculateWithIntent` (split: 2a now, 2b after Part B Phase 2)

Design constraint: `@Parameter`s must be static — there is no runtime parameter bag
expressible in Shortcuts. Full-catalog coverage therefore means codegen, not one dynamic
intent.

**2a — curated typed intents (~1–2 days; ships on the existing 36 specs).**
Hand-write typed intents for the 5–10 highest-use calculators (candidates from
`calculator_triage.csv`'s simple-formula list — MELD, CHA₂DS₂-VASc, GCS, MAP and friends;
pick by ward utility):
- One `@Parameter` per `CalcField` in the spec (`number(unit:)` / `choice` / `multiChoice`
  map cleanly; choice options come from the spec so they can't drift).
- `perform()`: resolve the spec from `WatchCalculatorCatalog` by id → validate (missing or
  out-of-range input → `.result(dialog:)` asking for that value; Siri re-prompts) →
  `spec.compute` → `.dialog` with the result rows **plus** enqueue `.calculator(specID:)`
  so the detail view opens behind it.
- Safety posture unchanged: values render in dialog/detail under the verify-per-protocol
  line; **never spoken** — Siri confirmation stays navigational ("Opening MELD in Nurse
  Vault"). No new entitlements, no data collection.
- Phrases keep "Nurse Vault" in every variant.

**2b — full-catalog coverage (~2–3 days + per-batch regen; gated on Part B Phase 2).**
Codegen: a `scripts/` tool reads the catalog + each spec's `fields` and emits one intent
per spec (`Calc{SpecID}Intent`, phrase = spec title + "in Nurse Vault"); generated files
join the iOS target; regenerate per porting batch; an integrity check (mirror of
`ManifestIntegrityTests`) fails the suite when a catalog spec lacks an intent. Retire 2a
hand-written duplicates only where the generated set is equivalent.

**Accept (2a):** top calculators compute end-to-end via voice/Shortcuts with hand-checked
values; missing-input re-prompt works; nothing clinical is spoken. **Accept (2b):** 100%
of catalog specs have intents; integrity check green.

#### §A-R3 — watchOS companion intents (~1 day; after 1–2a settle)

The watch target (watchOS 10.0) has its own stores (`WatchDrugReference`,
`WatchCalculators`, `WatchReferenceStore`) and App Intents availability is satisfied.

1. Surface (minimal — mirror what the watch can show): open drug card, open calculator.
   **Skip** `AskAssistant` (no on-device model on watch) and donations for now.
2. Routing: watch-side route bus mirroring `AppRouter`'s enqueue/consume pattern; the
   original "duplicate minimal intent types" default stands — extract a shared SPM target
   only if the surface grows past 2–3 intents.
3. Intents live in the watch target (`Sources/Watch/Intents/`); entity queries resolve
   against the watch's local `drugs.index` / calculator catalog — standalone, no iPhone
   dependency.
4. `openAppWhenRun = true`; phrases keep "Nurse Vault" (device disambiguation — "…on my
   Watch" — is Siri's job; the same phrase on both devices is fine).
5. Tests: the watch target has no test bundle — keep resolution/routing logic in Core
   where possible and test there (same discipline as the iOS intents).

**Accept:** "Hey Siri, open epinephrine in Nurse Vault" on Watch opens the card; the
calculator intent opens the native spec; iPhone intents unaffected.

#### §A-R4 — hardening (bundle with the above; ~0.5 day)

- **Intent-level `perform()` tests are a real gap:** only `AppRouterTests` (route level)
  exists — Phase 1's checkbox claimed the per-intent exact/fuzzy/ambiguous/not-found
  matrix, but no test file references the intents. Land it alongside §A-R1/R2.
- Gallery: extend the 17-phrase set with scope + calculation phrases as they ship
  (curated beats exhaustive; keep it ~25 max).
- Donations: calculator specs opened through `CalculateWithIntent` join the donation
  stream (same once-per-launch throttle).
- Future (not planned): the Widget target could adopt App Intents for configurable/
  interactive widgets — natural follow-on once §A-R2a exists.

#### Sequencing & estimate

| # | Item | Effort | Ships |
|---|------|--------|-------|
| 1 | §A-R1 search scope | 0.5–1 day | next build |
| 2 | §A-R2a curated calculate intents (+ §A-R4 tests) | 1.5–2.5 days | next build |
| 3 | §A-R3 watch companion intents | ~1 day | build after 1–2 |
| 4 | §A-R2b full-catalog codegen | 2–3 days + per-batch regen | after Part B Phase 2 |

Remaining total **~3–4.5 days** for items 1–3 — all shippable without Part B — plus 2b
when the catalog completes. Nothing here changes the App Review / privacy posture.

---

## Part B — Finish converting calculators to pure Swift

> **DONE 2026-12-23 (v5.17.0/build 124):** all 172 specs native, Phase 3 cutover
> applied — WebView path + `Data/*.htm` + legacy HTML catalog deleted (−4.5 MB bundle),
> manifest kept as provenance only, integrity test enforces row→spec mapping.
> Gates: Core 317/317, LLM 30/30, intents-check 172 in sync, all three platform
> builds warning-free, app unit tests 35/35, watch UI suite 6 passed + documented
> test01 skip. "Current state" below is the historical 2026-12-19 snapshot.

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
- [x] Lookup-table support: transcribed constant tables in code with source attribution
      (same verbatim-bundled posture as the htm files; `formulaNote` + `merck_page` kept).
- [x] Batch protocol (proven by batch 2): per batch — transcribe from `Data/*.htm`,
      spec + `formulaNote` quoting source, ≥1 hand-computed test per spec incl. edge
      cases (missing input, boundaries), Core suite green, docs count updated.
- [x] File organization: `CalculatorSpecs3.swift`, `4.swift`, … catalog `all` concatenates
      (final layout: `CalculatorSpecs2–13.swift`, 172 specs).

**Phase 2 — Porting batches (~140 specs, 8–10 batches × 15–18) (~6–9 days)**
- [x] Order: high-use/simple first (AlcoholScreen, ArterialBloodGas, BODE, …),
      table-heavy last (BP percentiles, WHO growth). All 172 ported by 2026-12-23.
- [x] Per batch: spot-check a random sample against the live Merck widget
      (`widget_url` in manifest); record formula ambiguities in `formulaNote`.
      Verification harness: `scripts/native_calc/` (IR → transpile → oracle diff,
      `.oracle_vectors.json`).

**Phase 3 — Cutover to pure Swift (~1 day)** — **done 2026-12-23 (v5.17.0/124)**
- [x] Gate: routing regression test green for **all** entries (no manifest row without a
      native spec) — only then remove the fallback.
      (`ManifestIntegrityTests.testEveryRowHasANativeSpec`, Core 317/317.)
- [x] Flip the iOS list to render from the native catalog (manifest kept only for
      `merck_page` provenance links, or slimmed to {file, title, merck_page}).
- [x] Delete the WebView path: `ClinicalCalculatorWebView`, the `#if os(iOS)` fallback
      branch, `Data/*.htm` + css + images + `index.html` from the bundle (**−4.9 MB**;
      measured −4.5 MB: `Data/` 4.59 MB → `manifest.json` 58 KB, plus the legacy
      `index.html`/`README.txt`/`.command` catalog),
      `grep -rn "WKWebView" Sources/iOS` → zero calculator hits. ✅ zero hits.
- [x] Docs: README ("174 medical calculators" → accurate native count), watch footer,
      CHANGES.md; record app-size delta. (CHANGES/README v5.17.0 entries; delta above.)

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
3. **B-Phases 1–2** batches roll through builds; **A-Phase 2** splits per §A-R2: curated
   `CalculateWithIntent`s ship now on the 36 ported specs, full-catalog codegen (§A-R2b)
   lands once the catalog is complete.
4. **B-Phase 3** cutover + **A-Phase 3** watch/polish close the releases.

**Combined estimate: ~13–18 focused days; every phase ends shippable.**
