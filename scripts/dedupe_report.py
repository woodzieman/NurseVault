#!/usr/bin/env python3
"""Dry-run report: group DrugInfo folders by their first meaningful body
line (a near-duplicate signature) and, per group, rank members by source
quality (Merck > Davis) and generic-name quality. Only groups whose best
member is a Merck card with a clean generic name are deletion candidates.
Usage: python3 scripts/dedupe_report.py [--delete]
"""
import collections
import difflib
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DRUG_INFO = os.path.join(ROOT, "DrugInfo")


def is_respelling(g: str) -> bool:
    parts = g.split("-")
    return len(parts) >= 3 and sum(1 for p in parts if len(p) <= 3) >= len(parts) - 1


def quality(d: str):
    try:
        with open(os.path.join(DRUG_INFO, d, "drug-information.txt"),
                  encoding="utf-8", errors="replace") as fh:
            head = fh.read(600)
    except OSError:
        head = ""
    src = 3 if ("Merck Manual" in head or "Drug Information Provided by Elsevier" in head) \
        else (2 if "Updated with Davis" in head else 1)
    g = d.split(" and ")[0]
    garbage = any(k in d.lower() for k in (
        "unknown", "see ", "genetic", "strikethrough", "disconti",
        "canadian drug name", "procedure and", "implementation and",
        "beers and", "rvices"))
    name_ok = 0 if (is_respelling(g) or garbage) else 1
    path = os.path.join(DRUG_INFO, d, "drug-information.txt")
    size = os.path.getsize(path) if os.path.isfile(path) else 0
    return (src, name_ok, size)


def sig(d: str) -> str:
    try:
        with open(os.path.join(DRUG_INFO, d, "drug-information.txt"),
                  encoding="utf-8", errors="replace") as fh:
            text = fh.read(3000)
    except OSError:
        return ""
    for line in text.splitlines():
        t = line.strip()
        if t and not t.startswith("===") and not t.startswith(("Source:", "Retrieved:", "NURSING QUICK")):
            return " ".join(t.lower().split())[:90]
    return ""


def head_text(d: str, n: int = 2500) -> str:
    try:
        with open(os.path.join(DRUG_INFO, d, "drug-information.txt"),
                  encoding="utf-8", errors="replace") as fh:
            return fh.read(n)
    except OSError:
        return ""


# Ingredient words that appear in many unrelated folders' names; matching
# on them alone produced false twins (e.g. "oxide", "levo").
BRAND_STOPWORDS = {"oxide", "levo", "insulin", "magnesium", "calcium",
                   "sodium", "potassium", "hydroxide", "sulfate", "phosphate",
                   "carbonate", "chloride", "acetate", "citrate", "nitrate",
                   "generic", "unknown", "brand", "name"}


def brand_tokens(d: str) -> set:
    """Brand tokens from the folder name and names.txt, normalized."""
    tokens = set()
    if " and " in d:
        for tok in re.split(r"[^A-Za-z0-9]+", d.split(" and ", 1)[1]):
            if len(tok) >= 5 and tok.lower() not in BRAND_STOPWORDS:
                tokens.add(tok.lower())
    try:
        with open(os.path.join(DRUG_INFO, d, "names.txt"),
                  encoding="utf-8", errors="replace") as fh:
            for line in fh:
                if line.strip().startswith("- "):
                    for tok in re.split(r"[^A-Za-z0-9]+", line.strip()[2:]):
                        if len(tok) >= 5 and tok.lower() not in BRAND_STOPWORDS:
                            tokens.add(tok.lower())
    except OSError:
        pass
    return tokens


def is_clean_generic(d: str) -> bool:
    g = d.split(" and ")[0]
    if is_respelling(g) or len(g) < 4 or not g[0].isalpha():
        return False
    return not any(k in d.lower() for k in (
        "unknown", "see ", "genetic", "strikethrough", "disconti",
        "canadian drug name", "procedure and", "implementation and",
        "beers and", "rvices"))


def main() -> None:
    folders = sorted(d for d in os.listdir(DRUG_INFO)
                     if os.path.isdir(os.path.join(DRUG_INFO, d)))
    resp = [d for d in folders if is_respelling(d.split(" and ")[0])]
    print(f"folders: {len(folders)} | respelling candidates: {len(resp)}")
    plan = []
    for d in sorted(resp):
        tokens = brand_tokens(d)
        twins = [o for o in folders
                 if o != d and is_clean_generic(o) and (tokens & brand_tokens(o))]
        if not twins:
            print(f"keep   {d[:50]:50} (no clean canonical twin)")
            continue
        # Prefer a Merck twin, then the most similar head.
        twins.sort(key=lambda o: (quality(o)[0],
                                  difflib.SequenceMatcher(None, head_text(d, 3000),
                                                          head_text(o, 3000)).ratio()),
                   reverse=True)
        keep = twins[0]
        sim = difflib.SequenceMatcher(None, head_text(d, 3000), head_text(keep, 3000)).ratio()
        # Safe when the keeper is Merck (hybrid policy: Merck supersedes
        # Davis regardless of head similarity) or heads are near-identical.
        if quality(keep)[0] == 3 or sim >= 0.85:
            plan.append((d, keep))
            print(f"DELETE {d[:50]:50} -> keep {keep[:45]} sim={sim:.2f} q={quality(keep)}")
        else:
            print(f"keep   {d[:50]:50} twin {keep[:40]} sim={sim:.2f} q={quality(keep)} "
                  f"(not Merck, not near-identical)")
    print(f"\ndeletable: {len(plan)}")
    if "--delete" in sys.argv:
        for d, keep in plan:
            r = subprocess.run(["git", "rm", "-r", "-q", f"DrugInfo/{d}"],
                               capture_output=True, text=True, cwd=ROOT)
            print(("OK   " if r.returncode == 0 else "FAIL ") + d, r.stderr.strip()[:80])
    else:
        json.dump(plan, open(os.path.join(ROOT, ".dedupe_plan.json"), "w"))
        print("plan written to .dedupe_plan.json (rerun with --delete to apply)")


if __name__ == "__main__":
    main()
