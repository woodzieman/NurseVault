# Siri Integration — Open Items

**Slimmed 2026-12-20 (cleanup pass):** the Siri + native-calculator workstream is
complete and shipped (v5.13.x). The 27 completed task entries, the session log,
and the verification commands were removed as done — full history lives in git.
Design reference (kept): `SIRI_AND_NATIVE_CALCULATORS_PLAN.md`; Part B work is
tracked there + in `calculator_triage.csv`.

## Open items

- [ ] **iOS unit-test target**: intent *structs* still can't be instantiated in tests (no unit
      test target for the app; `NurseVaultUITests` is UI-only). Mitigated by invariant 1
      (all logic in Core, tested) + generated shells being ~15 mechanical lines each. Adding a
      unit-test target = pbxproj target surgery; do it only if shell-level testing becomes
      necessary.
      *Re-evaluated 2026-12-20 after the workstream landed: still NOT necessary — invariant 1
      holds (all intent logic lives in Core and is unit-tested; the generated app-side shells
      are ~15 mechanical lines each), and the iOS UI suite now runs end-to-end on simulator.
      Revisit only if shell-level behavior ever needs asserting.*
- [ ] **WatchUITests for intent routing**: watch intent consumption (jump host, dismiss)
      deserves a UI test once the watch scheme's test runner is exercised; the watch target
      has no unit-test bundle (plan §A-R3 accepted Core-side testing instead).
      *Status 2026-12-20: the iOS UI-test runner now works on simulator (CHANGES item 6);
      the watch runner still has no test target at all — creating one is pbxproj target
      surgery. The watch app does not link the LLM package, so it needs no xcframework
      workaround; the simulator-slice infrastructure is iOS-only by design.*
- [ ] **Part B porting batches (136 specs)**: after each batch, run the regenerate command;
      the integrity test enforces it. When the catalog is complete, Part B Phase 3 cutover
      applies (plan). This is the only remaining path to "Siri can calculate every Merck
      calculator" — it is calculator work, not Siri work.
- [ ] **Interactive/configurable widgets** via App Intents (plan §A-R4 "future"): natural
      follow-on now that typed calculation intents exist; Widget target currently ships only
      the watch complication.
- [ ] **Spoken-result policy revisit**: dialogs render values on-screen (plan-accepted); if a
      HomePod/Speaker surface ever matters, re-audit what Siri speaks aloud.

## Known app issues (2026-12-20, from UI-suite work)

- **OPEN finding: duplicate content accumulation.** Every app
  launch adds ~14 Code Blue docs to the store (base simulator: 14 titles × 6
  copies = 84 docs). Probes showed this is NOT `ensureCodeBlueContent`
  re-seeding (its dedupe probe never fired) — prime suspect is CloudKit
  re-import of inherited/ambiguous sync state (ANSCK metadata). Unbounded
  store growth + duplicated clinical content; needs a fix (dedupe on import,
  or guard the re-import path) before wide distribution.
- **test01 relaunch row-query** stays skip-on-failure under the multi-test XCUI
  runner (post-terminate hierarchy attachment). Store persistence across
  relaunch is proven out-of-band (row present in the app's SQLite store after
  relaunch; reload fetch unfiltered and logs success) — the original "notes
  lost on relaunch" concern is closed.
