#!/usr/bin/env python3
"""Triage the bundled Merck calculator sources for the native-Swift port.

Plan Part B, Phase 1 bullet 1: "Audit the remaining sources (script: input
count/types per htm) -> triage simple-formula vs table-lookup vs
multi-branch; confirm whether any need new field kinds beyond
choice-expressible toggles."

Reads every calculator .htm in
`Sources/iOS/Resources/ClinicalCalculators/Data/`, extracts structural
signals (input types, radio groups, tables, script size, JS range
validation), classifies each source, marks the ones already ported to a
native `WatchCalculatorSpec`, and writes `calculator_triage.csv`.

Classification rules (documented in the plan's risk section):
  simple-formula  <=6 text inputs, <=2 radio groups, no big tables
  table-lookup    a table with >20 rows (percentiles / growth charts)
  multi-branch    >4 binary toggles (radio groups + selects + checkboxes)
  moderate        everything in between (port case by case)

Usage:  python3 scripts/triage_calculators.py [--out calculator_triage.csv]
"""
import argparse
import csv
import html
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "Sources/iOS/Resources/ClinicalCalculators/Data"
# Only the native catalog files declare WatchCalculatorSpec ids; other Core
# files use `id:` for lab/CodeBlue data and must not be scraped.
SPECS_GLOBS = [
    "Packages/NurseVaultCore/Sources/NurseVaultCore/WatchCalculators.swift",
    "Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs*.swift",
]

# Spec ids whose manifest source names diverge (mirrors
# CalculatorManifestMapping.swift in NurseVaultCore).
REMAPS = {
    "MeanArterialPressure": ["MeanVascPres"],
    "TBW_Watson": ["TBW_M_Watson", "TBW_W_Watson"],
}
NATIVE_ONLY = {"ShockIndex"}


def ported_stems() -> dict:
    """manifest file stem (lowercased) -> spec id, from the Swift catalog."""
    out = {}
    paths = []
    for pattern in SPECS_GLOBS:
        paths.extend(ROOT.glob(pattern))
    for path in paths:
        text = open(str(path), encoding="utf-8", errors="replace").read()
        for spec_id in re.findall(r'id:\s*"([A-Za-z0-9_]+)"', text):
            if spec_id in NATIVE_ONLY:
                continue
            stems = REMAPS.get(spec_id, [spec_id])
            for stem in stems:
                out.setdefault(stem.lower(), spec_id)
    return out


TAG = re.compile(r"<[^>]+>")


def analyze(path: Path, stems: dict) -> dict:
    raw = open(str(path), encoding="utf-8", errors="replace").read()
    low = raw.lower()
    title_m = re.search(r"<title>(.*?)</title>", raw, re.S | re.I)
    title = html.unescape(TAG.sub("", title_m.group(1))).strip() if title_m else ""

    inputs = re.findall(r"<input\b[^>]*>", low)
    text_inputs = sum(1 for i in inputs if 'type="text"' in i or "type='text'" in i)
    radios = [i for i in inputs if 'type="radio"' in i]
    checkboxes = sum(1 for i in inputs if 'type="checkbox"' in i)
    radio_groups = len({re.search(r'name="([^"]+)"', i).group(1)
                        for i in radios if re.search(r'name="([^"]+)"', i)})
    selects = low.count("<select")
    tables = low.count("<table")
    rows = low.count("<tr")
    script_bytes = sum(len(m) for m in re.findall(r"<script\b.*?</script>", low, re.S))
    minmax = ("minmaxcheck" in low) or ("minmax(" in low) or ("maxvalue" in low)
    stem = path.stem.lower()
    spec = stems.get(stem, "")
    return {
        "file": path.name,
        "title": title,
        "text_inputs": text_inputs,
        "radio_groups": radio_groups,
        "checkboxes": checkboxes,
        "selects": selects,
        "tables": tables,
        "table_rows": rows,
        "script_bytes": script_bytes,
        "size_bytes": len(raw),
        "js_range_validation": "yes" if minmax else "",
        "ported_spec": spec,
        "class": classify(text_inputs, radio_groups, selects, checkboxes, rows),
    }


def classify(text_inputs, radio_groups, selects, checkboxes, rows) -> str:
    toggles = radio_groups + selects + checkboxes
    if rows > 20:  # a >20-row table is a lookup table (percentiles/growth)
        return "table-lookup"
    if toggles > 4:
        return "multi-branch"
    if text_inputs <= 6 and radio_groups <= 2:
        return "simple-formula"
    return "moderate"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(ROOT / "calculator_triage.csv"))
    args = ap.parse_args()

    stems = ported_stems()
    files = sorted(p for p in DATA.glob("*.htm") if p.name != "disclaimer-en.htm")
    rows = [analyze(p, stems) for p in files]

    order = {"simple-formula": 0, "moderate": 1, "multi-branch": 2, "table-lookup": 3}
    rows.sort(key=lambda r: (r["ported_spec"] != "", order[r["class"]], r["file"]))

    with open(args.out, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    ported = [r for r in rows if r["ported_spec"]]
    unported = [r for r in rows if not r["ported_spec"]]
    print(f"sources: {len(rows)}  (ported: {len(ported)}, to port: {len(unported)})")
    for cls in ("simple-formula", "moderate", "multi-branch", "table-lookup"):
        n = sum(1 for r in unported if r["class"] == cls)
        print(f"  to-port {cls:<15} {n}")
    print(f"  ported rows          {len(ported)}")
    rangeval = sum(1 for r in unported if r["js_range_validation"])
    print(f"unported using JS range validation: {rangeval}"
          "  -> candidate for validated number ranges")
    multi = sum(1 for r in unported if r["checkboxes"] > 3)
    print(f"unported with >3 checkboxes: {multi}  -> multiChoice candidates")
    print(f"wrote {args.out}")


if __name__ == "__main__":
    main()
