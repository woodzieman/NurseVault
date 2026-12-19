#!/usr/bin/env python3
"""Import Davis's Drug Guide for Nurses, 16th ed. ("Davis drug guide.pdf")
into the bundled DrugInfo drug cards — HYBRID mode.

Why hybrid: the existing 2,546 cards are mostly newer Merck/Elsevier
monographs (2026 retrieval, with a nursing quick-reference summary).
Replacing them with a 2019 edition would be a regression, so:

  * Merck/Elsevier cards with substantial content  -> KEPT untouched.
  * Davis-sourced / thin / stub cards             -> REPLACED with the
    new guide's monograph, but only when the extraction passes quality
    gates (start-guard: Classification near the top; >=4 core sections;
    section-loss guard vs. the card being replaced; length floor).
  * Drugs in the guide with no card at all         -> NEW card created
    (folder + names.txt + drug-information.txt, Davis format).
  * Anything ambiguous (fuzzy match too weak, duplicate generic,
    extraction too thin)                            -> SKIPPED, reported.

Segmentation: the PDF's running headers are unreliable (ABBYY OCR reads
most page numbers as "1" and headers lag a page), so monographs are
split on TITLE lines — "<generic> (<pronunciation>)" (or a split
combination title) — confirmed by a "Classification" line nearby.
Pages 105-1342 of the PDF are the drug monographs; front matter,
Canada/herbal appendices and the index are excluded.

Usage:
    python3 scripts/import_davis16.py            # plan only (no writes)
    python3 scripts/import_davis16.py --apply    # write DrugInfo files

Outputs: .davis16_plan.json (always), .davis16_applied.json (--apply).
"""
import difflib
import json
import re
import sys
from pathlib import Path

import fitz  # PyMuPDF

ROOT = Path(__file__).resolve().parent.parent
PDF = ROOT / "Davis drug guide.pdf"
DRUG_INFO = ROOT / "DrugInfo"
FIRST_PAGE, LAST_PAGE = 105, 1342  # 1-based PDF pages of drug monographs

HEADER_LINE = re.compile(r"^(\d{1,4}\s+)?[A-Za-z][A-Za-z\-\/ ]{2,45}\s*(\d{1,4})?$")
TITLE_A = re.compile(r"^[^A-Za-z]*([A-Za-z][A-Za-z\-\/+ ]{2,50}?)[^\w]*\(([A-Za-z][A-Za-z\-\s]{3,50})\)[^\w]*$")
TITLE_B_NAME = re.compile(r"^[^A-Za-z]*([A-Za-z][A-Za-z\-\/ ]{2,50}?)\s*\(([^)]*)\)\s*$")
BARE_NAME = re.compile(r"^[^A-Za-z]*([A-Za-z][A-Za-z\-\/ ]{2,40})[^\w]*$")
PRON_LINE = re.compile(r"^\([a-z][a-z\-\s]*-[a-z][a-z\-\s]*\)\s*$")
COMBO_LINE = re.compile(r"^[^A-Za-z]*([A-Za-z][A-Za-z\-\/ ]{9,60})[^\w]*$")
CORE_HEADERS = [
    "classification", "indications", "action", "pharmacokinetics",
    "contraindications", "adverse reactions", "route/dosage", "route/dose",
    "nursing implications", "interactions", "evaluation",
]
# OCR-mangled title generics -> canonical generic key.
ALIASES = {
    "mifostine": "amifostine", "lofen": "baclofen",
    "rclopidogrel": "clopidogrel", "ado-trastuzumab": "ado-trastuzumab emtansine",
    "azathloprine": "azathioprine", "busplrone": "buspirone",
    "clonlidine": "clonidine", "clsplatin": "cisplatin",
    "diclofenact": "diclofenac", "diltlazem": "diltiazem",
    "efaviren": "efavirenz", "ketorolact": "ketorolac",
    "qabapentin": "gabapentin", "qguanfacine": "guanfacine",
    "qlipizide": "glipizide", "qranisetron": "granisetron",
    "dexlanso": "dexlansoprazole",
}


def norm_key(name: str) -> str:
    """Lowercased, slash->hyphen, parenthetical qualifiers stripped."""
    n = re.sub(r"\([^)]*\)", "", name)
    n = n.replace("/", "-").strip().lower()
    n = re.sub(r"\s+", " ", n)
    return n.strip(" .,-")


def extract_segments():
    doc = fitz.open(PDF)
    assert doc.page_count >= LAST_PAGE, doc.page_count
    assert "abacavir" in doc[FIRST_PAGE - 1].get_text()[:40], "FIRST_PAGE wrong"
    assert "zolpidem" in doc[LAST_PAGE - 1].get_text()[:200], "LAST_PAGE wrong"
    lines = []  # (text, pdf_page_1based)
    for pno in range(FIRST_PAGE, LAST_PAGE + 1):
        raw = doc[pno - 1].get_text().splitlines()
        # Drop running header (first line) and footer (last line) when they
        # look like "<page> <drug>" / "<drug> <page>" / lone drug name.
        if len(raw) > 5 and HEADER_LINE.match(raw[0].strip()):
            raw = raw[1:]
        if len(raw) > 5 and HEADER_LINE.match(raw[-1].strip()):
            raw = raw[:-1]
        for line in raw:
            # ABBYY marks hyphenation wraps with a soft hyphen; keep a plain
            # hyphen so the Swift parser's mid-word join logic still fires.
            lines.append((line.replace("\u00ad", "-"), pno))
    doc.close()

    def has_classification(start, window=12):
        return any(
            l.strip().lower() == "classification"
            for l, _ in lines[start:start + window]
        )

    def is_title_shape(idx):
        """True if lines[idx] looks like a monograph title (Case A or D)."""
        text = lines[idx][0].strip()
        m = TITLE_A.match(text)
        if m and "-" in m.group(2):
            return True
        if BARE_NAME.match(text) and idx + 1 < len(lines) \
                and PRON_LINE.match(lines[idx + 1][0].strip()):
            return True
        return False

    def classification_before_next_title(start):
        """Index of the Classification line after `start`, or None if another
        title-shaped line (or >15 lines) intervenes. Class monographs list
        several drugs before one shared Classification; real monographs
        have only brand lines between title and Classification."""
        for j in range(start, min(start + 15, len(lines))):
            if lines[j][0].strip().lower() == "classification":
                return j
            if j != start and is_title_shape(j):
                return None
        return None

    candidates = []  # (start_index, end_index_exclusive, generic_display)
    i = 0
    while i < len(lines):
        text = lines[i][0].strip()
        m = TITLE_A.match(text)
        if m and "-" in m.group(2) and not any(c.isdigit() or c == ":" for c in m.group(1)) \
                and classification_before_next_title(i + 1) is not None:
            candidates.append((i, i + 1, m.group(1).strip().strip("+")))
            i += 1
            continue
        m = TITLE_B_NAME.match(text)
        if m and i + 1 < len(lines) and PRON_LINE.match(lines[i + 1][0].strip()) \
                and classification_before_next_title(i + 2) is not None:
            candidates.append((i, i + 2, m.group(1).strip()))
            i += 2
            continue
        m = BARE_NAME.match(text)
        if m and i + 1 < len(lines) and PRON_LINE.match(lines[i + 1][0].strip()) \
                and classification_before_next_title(i + 2) is not None:
            candidates.append((i, i + 2, m.group(1).strip()))
            i += 2
            continue
        m = COMBO_LINE.match(text) if "/" in text else None
        if m and i + 4 < len(lines) and any(
            lines[j][0].strip().startswith("(") and "-" in lines[j][0]
            for j in range(i + 1, min(i + 5, len(lines)))
        ) and classification_before_next_title(i + 1) is not None:
            # Combination title may wrap over name lines before the
            # (split) pronunciation line.
            j = i + 1
            name_parts = [m.group(1).strip()]
            while j < len(lines) and not lines[j][0].strip().startswith("("):
                if lines[j][0].strip():
                    name_parts.append(lines[j][0].strip())
                j += 1
            generic = " ".join(name_parts).strip("#* \u2022")
            candidates.append((i, j + 1, generic))
            i = j + 1
            continue
        i += 1

    # Acceptance pass. Class monographs (AMINOGLYCOSIDES, ...) list several
    # drug titles within a few lines of each other, each followed by the
    # class's single Classification. Real monographs are >= 1 page apart
    # and their first 900 chars contain no other title. Rejected titles cut
    # the previous segment: the text after them (class list / fragment) is
    # discarded, never merged into the previous drug.
    STOPWORDS = {"evaluation", "adverse", "route", "nursing", "contraindications",
                 "pharmacokinetics", "interactions", "indications", "action",
                 "classification", "availability", "general", "schedule",
                 "therapeutic", "pharmacologic", "desired", "outcomes", "decreased"}
    accepted, rejected_starts = [], set()
    for cand in candidates:
        start, end, generic = cand
        title_text = lines[start][0]
        first_word = re.match(r"[^A-Za-z]*([A-Za-z]+)", title_text)
        if any(c in title_text for c in ".:\u2022") or (first_word and first_word.group(1).lower() in STOPWORDS):
            rejected_starts.add(start); continue
        body_end = min(
            [c[0] for c in candidates if c[0] > start] + [len(lines)]
        )
        head = "\n".join(l for l, _ in lines[end:body_end])[:900].lower()
        if accepted and start - accepted[-1][0] < 30:
            rejected_starts.add(start); continue
        if "classification" not in head[:700]:
            rejected_starts.add(start); continue
        if any(is_title_shape(k) for k in range(end, min(end + 25, len(lines)))):
            rejected_starts.add(start); continue
        accepted.append(cand)

    segments = []
    for k, (start, end, generic) in enumerate(accepted):
        body_end = accepted[k + 1][0] if k + 1 < len(accepted) else len(lines)
        cut = min([s for s in rejected_starts if start < s < body_end] + [body_end])
        body_end = cut
        body_lines = [l for l, _ in lines[end:body_end]]
        # Brands: lines between the title and the first Classification.
        brands = []
        for line in body_lines[:15]:
            if line.strip().lower() == "classification":
                break
            for item in re.split(r",", line):
                item = item.strip().lstrip("-*\u2022 \u00a9").strip()
                if len(item) >= 3 and not PRON_LINE.match(item) and item not in brands \
                        and (item[0].isupper() or item[0].isdigit()):
                    brands.append(item)
        body = "\n".join(body_lines).strip()
        body = re.sub(r"\n{3,}", "\n\n", body)
        segments.append({
            "generic_display": generic,
            "key": norm_key(generic),
            "brands": brands[:12],
            "body": body,
            "pdf_first": lines[start][1],
            "pdf_last": lines[body_end - 1][1] if body_end > start else lines[start][1],
            "complete": k + 1 < len(accepted),
        })
    return segments


def header_set(body: str):
    low = body.lower()
    return {h for h in CORE_HEADERS if h in low}


def existing_source(path: Path) -> str:
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            head = fh.read(4000)
    except OSError:
        return "missing"
    if "Updated with Davis" in head[:300]:
        return "davis"
    if "merckmanuals.com" in head or "Drug Information Provided by Elsevier" in head \
            or "NURSING QUICK-REFERENCE SUMMARY" in head:
        return "merck"
    return "other"


def build_plan(segments):
    folders = sorted(p.name for p in DRUG_INFO.iterdir() if p.is_dir())
    key_to_folders = {}
    for folder in folders:
        key_to_folders.setdefault(norm_key(folder.split(" and ")[0]), []).append(folder)

    def resolve(seg):
        key = ALIASES.get(seg["key"], seg["key"])
        if key in key_to_folders:
            cands = key_to_folders[key]
            if len(cands) == 1:
                return cands[0], "exact"
            # Duplicate generic: disambiguate by brand intersection.
            hits = []
            for c in cands:
                try:
                    with open(DRUG_INFO / c / "names.txt", encoding="utf-8", errors="replace") as fh:
                        names = fh.read()
                except OSError:
                    names = ""
                if any(b.lower() in names.lower() for b in seg["brands"]):
                    hits.append(c)
            return (hits[0], "brand") if len(hits) == 1 else (None, "ambiguous-generic")
        scored = sorted(
            ((difflib.SequenceMatcher(None, key, k).ratio(), k) for k in key_to_folders),
            reverse=True,
        )
        if scored and scored[0][0] >= 0.93:
            near = [k for r, k in scored if r >= 0.90]
            if len(near) == 1:
                return key_to_folders[near[0]][0], f"fuzzy-{scored[0][0]:.2f}"
            # Several near-identical keys (a fragment duplicate plus the real
            # card): keep the healthiest (largest) drug-information.txt.
            best = max((key_to_folders[k][0] for k in near),
                       key=lambda f: (DRUG_INFO / f / "drug-information.txt").stat().st_size
                       if (DRUG_INFO / f / "drug-information.txt").is_file() else 0)
            return best, f"fuzzy-{scored[0][0]:.2f}"
        if scored and scored[0][0] >= 0.88 and (len(scored) == 1 or scored[0][0] > scored[1][0] + 0.05):
            return key_to_folders[scored[0][1]][0], f"fuzzy-{scored[0][0]:.2f}"
        # Brand rescue: an OCR-mangled generic ("unotripian") still carries
        # a clean brand ("Axert") that only one folder's names.txt holds.
        clean_brands = [b for b in seg["brands"]
                        if len(b) >= 4 and "(" not in b and "/" not in b]
        if clean_brands:
            hits = []
            for folder in folders:
                try:
                    with open(DRUG_INFO / folder / "names.txt", encoding="utf-8", errors="replace") as fh:
                        names = fh.read().lower()
                except OSError:
                    continue
                def brand_lines(text):
                    return {re.sub(r"[^a-z0-9]", "", ln[2:].lower())
                            for ln in text.splitlines() if ln.strip().startswith("- ")}
                if any(re.sub(r"[^a-z0-9]", "", b.lower()) in brand_lines(names)
                       for b in clean_brands):
                    hits.append(folder)
            if len(hits) == 1:
                return hits[0], "brand-rescue"
            if len(hits) > 1:
                ranked = sorted(
                    ((difflib.SequenceMatcher(None, key, norm_key(f.split(" and ")[0])).ratio(), f)
                     for f in hits), reverse=True)
                def fsize(f):
                    p = DRUG_INFO / f / "drug-information.txt"
                    return p.stat().st_size if p.is_file() else 0
                if ranked[0][0] >= 0.4 and (ranked[0][0] > ranked[1][0] + 0.1
                                            or fsize(ranked[0][1]) > 2 * max(fsize(ranked[1][1]), 1)):
                    return ranked[0][1], "brand-rescue"
                return None, "ambiguous-brand"
        return None, "no-match"

    # Merge segments that resolve to the same existing folder.
    merged = []
    by_folder = {}
    for seg in segments:
        folder, how = resolve(seg)
        if folder and folder in by_folder:
            prev = by_folder[folder]
            prev["body"] = (prev["body"] + "\n\n" + seg["body"]).strip()
            prev["pdf_last"] = seg["pdf_last"]
            prev["complete"] = seg["complete"]
            prev["brands"] = list(dict.fromkeys(prev["brands"] + seg["brands"]))[:12]
            continue
        if folder:
            by_folder[folder] = seg
        merged.append(seg)
    segments = merged

    plan = []
    for seg in segments:
        base = {
            "generic": seg["generic_display"], "key": seg["key"],
            "pdf_pages": [seg["pdf_first"], seg["pdf_last"]],
            "chars": len(seg["body"]), "headers": sorted(header_set(seg["body"])),
            "brands": seg["brands"], "complete": seg["complete"],
        }
        folder, how = resolve(seg)
        if folder:
            path = DRUG_INFO / folder / "drug-information.txt"
            src = existing_source(path)
            with open(path, encoding="utf-8", errors="replace") as fh:
                old = fh.read()
            if not path.is_file():
                old = ""
            base.update(folder=folder, match=how, existing_source=src, old_chars=len(old))
            if src == "merck" and len(old) >= 3000:
                base.update(decision="keep", reason="Merck/Elsevier card, substantial — newer than 16th ed.")
                plan.append(base); continue
            # Replace gates for Davis/other cards.
            new_headers = header_set(seg["body"])
            old_headers = header_set(old)
            if len(seg["body"]) < 1200 or len(new_headers) < 4:
                base.update(decision="keep", reason=f"extraction too thin ({len(seg['body'])} chars, {len(new_headers)} headers)")
            elif not seg["body"][:400].lower().startswith(("classification", "therapeutic", "pharmacologic")) \
                    and "classification" not in seg["body"][:400].lower():
                base.update(decision="keep", reason="start-guard: no Classification near top")
            elif not seg["complete"] and len(new_headers) < 3:
                base.update(decision="keep", reason="last monograph incomplete")
            elif old_headers - new_headers and len(old) >= 1500 and len(old_headers - new_headers) > 1:
                base.update(decision="keep", reason=f"would drop sections {sorted(old_headers - new_headers)}")
            else:
                base.update(decision="replace", reason=f"{src} card -> Davis 16th ed. ({how})")
            plan.append(base); continue
        # No folder: ambiguous matches are skipped, not guessed.
        if how.startswith("ambiguous") and not seg.get("_body_checked"):
            base.update(decision="skip", reason=f"ambiguous match ({how})")
            plan.append(base); continue
        # No folder: create only for a clean, confident extraction that is
        # not a near-miss of an existing generic.
        if len(seg["key"]) < 5 or any(c in seg["generic_display"] for c in ".:\u2022") \
                or not any(len(w) >= 4 and w.isalpha() for w in re.split(r"[^A-Za-z]+", seg["key"])) \
                or seg["generic_display"].strip().lower().split()[0:1] in (["evaluation"], ["adverse"], ["route"], ["nursing"], ["vaccine"]):
            base.update(decision="skip", reason="junk generic title")
            plan.append(base); continue
        if len(seg["body"]) < 1200 or len(header_set(seg["body"])) < 4 or not seg["complete"]:
            base.update(decision="skip", reason="no folder and extraction fails create gates")
        else:
            display = seg["generic_display"].replace("/", "-").strip()
            folder = f"{display} and {seg['brands'][0]}" if seg["brands"] else display
            base.update(decision="create", folder=folder, match="none", reason="new card from Davis 16th ed.")
        plan.append(base)
    return plan, segments


def main():
    apply = "--apply" in sys.argv
    segments = extract_segments()
    # build_plan may merge segments resolving to the same folder; the
    # apply loop MUST zip against the merged list it returns, or every
    # file after the first merge gets the previous drug's body.
    plan, segments = build_plan(segments)
    with open(ROOT / ".davis16_plan.json", "w", encoding="utf-8") as fh:
        fh.write(json.dumps(plan, indent=1))
    counts = {}
    for p in plan:
        counts[p["decision"]] = counts.get(p["decision"], 0) + 1
    print(f"segments: {len(segments)}  plan: {counts}")
    for p in plan:
        if p["decision"] != "keep":
            print(f"  {p['decision']:8} {p.get('folder', p['generic'])[:52]:52} pdf {p['pdf_pages']} {p['chars']}c hdr={len(p['headers'])} {p['reason']}")
    if not apply:
        print("plan only — re-run with --apply to write DrugInfo files")
        return
    applied = []
    for p, seg in zip(plan, segments):
        if p["decision"] not in ("replace", "create"):
            continue
        folder = DRUG_INFO / p["folder"]
        folder.mkdir(parents=True, exist_ok=True)
        with open(folder / "drug-information.txt", "w", encoding="utf-8") as fh:
            fh.write("=== Updated with Davis's Drug Guide for Nurses (16th ed.) ===\n\n"
                     + seg["body"].strip() + "\n")
        if p["decision"] == "create":
            lines = [f"Drug: {seg['generic_display']}", f"Generic name: {seg['generic_display']}",
                     f"Trade/Brand names ({len(seg['brands'])}):"]
            lines += [f"  - {b}" for b in seg["brands"]]
            with open(folder / "names.txt", "w", encoding="utf-8") as fh:
                fh.write("\n".join(lines) + "\n")
        applied.append([p["decision"], p["folder"], p["pdf_pages"], len(seg["body"])])
    with open(ROOT / ".davis16_applied.json", "w", encoding="utf-8") as fh:
        fh.write(json.dumps(applied, indent=1))
    print(f"APPLIED {len(applied)} (replace+create)")


if __name__ == "__main__":
    main()
