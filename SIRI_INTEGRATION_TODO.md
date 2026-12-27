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
- [x] **WatchUITests for intent routing — done (verified 2026-12-23, v5.17.0):** the
      watch *consumption* side (jump host, dismiss) is now UI-tested — test05
      (calculator intent route opens + dismisses), test06 (drug intent route), and
      test07 (section intent pushes the destination) all pass on the watchOS 27
      simulator; the routing *logic* stays unit-tested (`WatchRouter` in
      `NurseVaultCore` + `WatchRouterTests`, 7 tests). Suite runner: 6 passed +
      the documented test01 skip, exit 0.
      *The watch app does not link the LLM package, so it needs no xcframework
      workaround; the simulator-slice infrastructure is iOS-only by design.*
- [x] **Part B porting batches — complete (2026-12-23, v5.17.0):** all 172 specs
      native (`CalculatorSpecs4–13.swift`), generated intents regenerated to 172
      (`make intents-check` enforces sync). Phase 3 cutover applied in the same
      batch: the WebView path and `Data/*.htm` are deleted, the list renders
      solely from `WatchCalculatorCatalog`, and `ManifestIntegrityTests` enforces
      that every manifest row maps to a native spec. Core 317/317.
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
- **test01 drug-list entry tap** (dispositioned 2026-12-22 — documented
  skip, not an app defect): XCUI taps on *pushed-screen* list rows do not
  activate value-based `NavigationLinks` on the watchOS 27 simulator —
  element hittable, frame correct, screenshot-verified list; home-screen row
  taps always activate. Four verified iterations (candidate queries, tap
  ladder, `isHittable` gate, scroll re-sync) each screenshot- or log-verified
  the gap; full investigation in `CLEAN_CODE_AUDIT_PASS4.md` → "Post-audit
  fixes". test01 now `XCTSkip`s on exactly this condition and fails loudly on
  real regressions (no candidate / never hittable); the runner parser counts
  Skipped as OK. test02/03/04 pass. (The earlier "relaunch row-query" note
  referred to a since-replaced test; store persistence across relaunch
  remains proven out-of-band and closed.)

## v5.16.1 (build 123) — reliability & test-infrastructure batch (2026-12-21)

Fourth-pass clean-code audit (`CLEAN_CODE_AUDIT_PASS4.md`): iOS/watch/macOS
builds warning-free, Core 169/169 + LLM 30/30, all datasets cross-checked.
Findings fixed or dispositioned:

- Fixed pre-audit and verified: iOS build breakage (`AssistantSurfaceConfig`
  access level), `simctl erase` failing on a booted device, "248 pt" comments.
- Fixed this pass: Merck duplicate title (index regenerated via
  `build_watch_reference.py` — 2 disambiguated title lines, content blob
  byte-identical); `ocrInProgress` stuck on cancel (generation guard in
  `CameraImport`); CHANGES.md stale date + v5.16.1 entries; Smallpox naming
  (no action — the build script's extra-suffix rule already produces the
  disambiguated index titles).
- New bug found + fixed while fixing: `run_watch_ui_tests.sh` exited **0** on
  a failed test build (a stale xcresult passed the existence check; xcodebuild's
  rc was never propagated). The script now removes the stale bundle before the
  run and propagates the exit code — proven when the next run correctly
  reported 65.
- test01 diagnostics landed: failure attachments (hierarchy dump + screenshot)
  via `XCTContext.runActivity` + `activity.add` — note ObjC `addAttachment:`
  is renamed in Swift, and `XCUIElement` has **no** `activate()`. Root cause
  found (see "Known app issues" above); dispositioned as a documented `XCTSkip` (v5.16.1) — no further tap-strategy iteration.
- Runner tooling also gained: single-test filter arg, `WATCH_SKIP_ERASE`,
  failure-message printing, bash-3.2-safe arrays (`run_watch_ui_tests.sh`);
  `UI_SIM_UDID` override (`run_ui_tests.sh`); new `scripts/run_all_tests.sh`
  (Core + LLM package gates); one-off pbxproj patchers moved to
  `scripts/applied/` with a README; `fastlane/*.log` ignored.
- Final gate (2026-12-22): iOS/watch/macOS builds SUCCEEDED, 0 warnings;
  Core 169/169; LLM 30/30; watch suite 3 passed + test01 documented skip.
  Batch committed as v5.16.1/123.
