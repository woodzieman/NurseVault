# Applied one-shot data pipelines

Scratch pipelines that mutated the **tracked reference data** (`DrugInfo/`
cards, vault imports). Like the pbxproj patches one level up, these are
**applied and kept for history only** — re-running them against the current
data would corrupt it or duplicate entries. They lived as hidden dotfile
scripts in the repo root until the 2026-12-23 scan-cleanup pass, which moved
them here and dropped the leading dots (the root `.gitignore` patterns like
`.ocr_*` match at any depth, so dot-prefixed names here would be untracked);
their intermediate artifacts (`.ocr_*`, `.hybrid_*`, `.davis16_*` JSON/TXT/logs,
several MB) were deleted the same day — `.gitignore` always classified them
as regenerable, and the regenerable inputs (CZUR scan exports, source PDFs)
live outside the repo. The scripts' internals still reference the old
dot-prefixed artifact names — accurate for the runs that produced them.

| Pipeline | Scripts (run order) | What it did | Status |
|---|---|---|---|
| Drug-card OCR cleanup | `ocr_inventory.py` → `ocr_classify.py` → `ocr_extract.py` → `ocr_extract2.py` → `ocr_crop.py` → `ocr_parse.py` → `ocr_apply.py` | Vision-OCR'd the CZUR scanner export (`~/CZURImagePlusDoc/…`) and resolved 16 OCR-garbage `DrugInfo/` folders (commit `0e51e50`, 2026-12-21) | applied |
| Hybrid card repair | `hybrid_plan.py` → `hybrid_build.py` → `hybrid_apply.py` | Merged the OCR-extracted text with existing card bodies (difflib) to repair garbled sections | applied |
| DrugInfo dedupe report | `dedupe_report.py` | Dry-run report grouping duplicate DrugInfo folders (Merck > Davis quality ranking); deletion candidates only | applied (report-only; `--delete` never run as a batch) |

Related but still in `scripts/` (referenced by CHANGES/audits):
`import_davis16.py` — the Davis Drug Interactions import that produced the
16 drug-interaction tables.
