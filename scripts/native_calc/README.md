# scripts/native_calc — native-calculator codegen pipeline

The toolchain that ported the Merck Manual's 172 clinical calculators from
HTML/JS to native Swift specs (Part B, completed v5.17.0/build 124).

## Stages

1. `extract.py` — Merck EBMcalc `.htm` sources → structured IR JSON (`ir/*.json`).
2. `transpile.py` — IR → Swift spec bodies (covers only mechanical stems).
3. `gen_specs.py` / `gen_tests.py` / `gen_treecalc_tests.py` — batch spec
   scaffolding + generated test vectors; `handport_*.py` — the hand
   transcriptions for the non-mechanical calculators (each carries its
   source references in comments).
4. `oracle.js` + `oracle_diff.py` + `vectors.py` — run the original Merck
   JS (the oracle) and the Swift spec (via `harness/`, the `CalcDiff`
   executable) over identical input vectors and diff numeric/interpretation
   rows. `.oracle_vectors.json` records the pinned vectors.
5. After any catalog change: `make intents` regenerates the App Intents,
   and `ManifestIntegrityTests` (Core) enforces manifest ↔ spec integrity.

## The `.htm` inputs are no longer in the tree

The Phase 3 cutover (v5.17.0) deleted `Sources/iOS/Resources/ClinicalCalculators/Data/*.htm`
along with the WebView path — `Data/` now holds only `manifest.json` (provenance).
These scripts read the `.htm` sources from that directory, so re-running them
requires restoring the sources first from the last commit that had them:

```
git checkout eb9b467 -- Sources/iOS/Resources/ClinicalCalculators/Data
# ... run the pipeline ...
git rm -q Sources/iOS/Resources/ClinicalCalculators/Data/*.htm   # restore the cutover state
```

The IR JSONs in `ir/` are committed, so `transpile.py` and everything
downstream of extraction can run without the `.htm` files; only `extract.py`
(and the oracle, which evaluates the original JS) needs them back.
