# Siri Integration — Open Items

**Slimmed 2026-12-20 (cleanup pass):** the Siri + native-calculator workstream is
complete and shipped (v5.13.x). The 27 completed task entries, the session log,
and the verification commands were removed as done — full history lives in git.
Design reference (kept): `SIRI_AND_NATIVE_CALCULATORS_PLAN.md`; Part B work is
tracked there + in `calculator_triage.csv`.

## Open items

- [x] **iOS unit-test target** (done 2026-12-20, v5.14.0): `NurseVaultTests`
      (hosted by the app, synchronized `NurseVaultTests/` folder, in the
      `NurseVault` scheme) runs 16 `IntentTests` asserting intent shells
      directly — perform→router state, empty-query guards, scope defaults,
      entity round-trips, query ordering, generated-intent routing. The
      pbxproj addition is scripted in `scripts/patch_add_unit_test_target.py`
      (hand-edited configs initially nested inside the preceding
      `XCBuildConfiguration` — the section marker shared a line with its
      closing `};`; fixed by closing that config first).
- [ ] **WatchUITests for intent routing**: the watch *routing logic* is now unit-tested
      (`WatchRouter` moved into `NurseVaultCore` + `WatchRouterTests`, 5 tests, v5.14.0);
      what still deserves a UI test is watch *consumption* (jump host, dismiss) once the
      watch scheme's test runner is exercised; the watch target has no unit-test bundle.
      *The watch app does not link the LLM package, so it needs no xcframework
      workaround; the simulator-slice infrastructure is iOS-only by design.*
- [ ] **Part B porting batches (123 specs left)**: 49 of 172 native now — batches 1–2
      (36) plus batch 3 (13 single-formula/conversion specs, `CalculatorSpecs3.swift`,
      generated intents regenerated to 49). After each batch, run the regenerate command;
      the integrity test enforces it. Transpiler covers only 9 mechanical stems; the
      rest need hand transcription with hand-computed tests. When the catalog is
      complete, Part B Phase 3 cutover applies (plan). This is calculator work,
      not Siri work.
- [~] **Interactive/configurable widgets** via App Intents (plan §A-R4 "future"): the
      section intent shipped (`WatchOpenReferenceSectionIntent` + `WatchRouter` section
      channel, watch app pushes the destination). Per-button complication actions are
      blocked on the deployment target: `WidgetButton` is iOS-only and `ControlWidget`
      needs watchOS 26 (current target: watchOS 10). Revisit only if the watchOS floor
      is raised to 26.
- [x] **Spoken-result policy** (decided 2026-12-20, v5.14.0): calc-intent dialogs are
      navigational only — `CalculatorIntentEngine.dialogText` never contains a computed
      value; results render solely in the in-app detail view under the verify-per-protocol
      line. Revisit only if a HomePod/Speaker surface ever matters.

## Known app issues (2026-12-20, from UI-suite work)

- ~~**OPEN finding: duplicate content accumulation.**~~ **CLOSED 2026-12-21
  (v5.15.0/121, `c5af188`):** root cause was `ensureCodeBlueContent` checking
  `docs(in:)` over `reload()`'s throwaway background-context snapshot — the
  identity (`===`) checks missed existing docs and re-seeded all 14 algorithms
  per launch. Seeding now dedupes against the store's context
  (`existingCodeBlueTitles(context:)` + pure `missingAlgorithms` helper,
  unit-tested; Core 155/155). The earlier "dedupe probe never fired" reading
  was a misdiagnosis of the same stale-snapshot bug. Ships in 121 + 122.
- **test01 relaunch row-query** stays skip-on-failure under the multi-test XCUI
  runner (post-terminate hierarchy attachment). Store persistence across
  relaunch is proven out-of-band (row present in the app's SQLite store after
  relaunch; reload fetch unfiltered and logs success) — the original "notes
  lost on relaunch" concern is closed.
