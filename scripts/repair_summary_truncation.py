#!/usr/bin/env python3
"""Repair truncated NURSING QUICK-REFERENCE SUMMARY values in DrugInfo cards.

~990 of the bundled `DrugInfo/*/drug-information.txt` files carry summary
field values ("Drug Class:", "Routes:", "In an Overdose:", "Key Nursing
Considerations:") whose excerpts were spliced together by the original
generator with each excerpt cut mid-sentence and joined with "...".
The drug card's top "Nursing Implications" card (and the Quick Reference
Summary grid, universal-search grounding, AI grounding, and the on-watch
reference, which all read these same values) therefore showed text cut
off in the middle of a sentence.

The full source text for almost every excerpt still lives in the same
file, in the detailed sections below the summary block. This script
re-expands each truncated excerpt in place:

  * the summary block is excluded from the search body,
  * fragments are matched against the body with all whitespace removed
    (the generator spliced paragraphs without preserving spacing),
    tolerating leading labels ("Contraindications/precautions:") and
    splices (one fragment may concatenate two different body locations),
  * each matched excerpt is extended to the end of its source line, so
    the repaired value never ends mid-sentence,
  * fragments whose text is not present in the file (synthesized fields
    like "Emetic risk: Moderate/High") are left untouched,
  * a no-information-loss invariant is checked per value: every original
    character must survive, in order, in the repaired value; a value that
    fails the check is left untouched and reported.

Values are rewritten only when something actually changed. Separators
between excerpts are normalized to " ... ".

Usage:
    python3 scripts/repair_summary_truncation.py             # dry run + stats
    python3 scripts/repair_summary_truncation.py --apply     # rewrite files
    python3 scripts/repair_summary_truncation.py --report out.txt
"""
import argparse
import bisect
import glob
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DRUG_INFO = ROOT / "DrugInfo"

FIELD_KEYS = (
    "Drug Class:",
    "Routes:",
    "In an Overdose:",
    "Key Nursing Considerations:",
)
SIDE_EFFECTS_PREFIX = "Common Side Effects"
BANNER = "NURSING QUICK-REFERENCE SUMMARY"
AUTOGEN_PREFIX = "Auto-generated"

MIN_MATCH = 16        # shortest squashed match accepted as real
STRONG_MATCH = 24     # below this, the match must consume the whole candidate
PROBE_LEN = 60        # characters used to locate a match in the body
SUFFIX_TIER2 = 30     # shorter suffix probe for heading-remnant fragments
MAX_LOCATIONS = 5     # occurrences of a probe to try before giving up
MAX_PASSES = 8        # splice-segmentation iterations per fragment
EXT_HUGE = 4000       # report-only threshold for very long line remainders

LABEL_RE = re.compile(r"^[A-Za-z][A-Za-z/&()0-9.,'-]{1,60}?:")
LEAD_JUNK_RE = re.compile(r"^[^A-Za-z0-9]+")

stats = Counter()
unrepaired = []       # (file, field, excerpt, reason)
huge_exts = []        # (file, field, extension length)
value_changes = []    # (file, field, old, new)
errors = []


def squash(s):
    """Whitespace-free comparison key plus a map sq-index -> original index."""
    chars, idx_map = [], []
    for i, ch in enumerate(s):
        if not ch.isspace():
            chars.append(ch)
            idx_map.append(i)
    return "".join(chars), idx_map


def summary_block_span(lines):
    """(start, end) line indices of the summary block, or None.

    The block starts at the banner line and ends at the first line that is
    neither blank nor a summary field line.
    """
    start = None
    for i, line in enumerate(lines):
        if line.strip().startswith(BANNER):
            start = i
            break
    if start is None:
        return None
    end = start + 1
    while end < len(lines):
        t = lines[end].strip()
        if (t == "" or t.startswith(AUTOGEN_PREFIX) or t.startswith(FIELD_KEYS)
                or t.startswith(SIDE_EFFECTS_PREFIX)):
            end += 1
        else:
            break
    return start, end


def is_field_line(t):
    return t.startswith(FIELD_KEYS) or t.startswith(SIDE_EFFECTS_PREFIX)


def field_split(line):
    """(prefix, value) — the prefix is kept verbatim when rewriting."""
    for k in FIELD_KEYS:
        if line.startswith(k):
            return line[:len(k)], line[len(k):]
    if line.startswith(SIDE_EFFECTS_PREFIX):
        ci = line.find(":")
        if ci > 0:
            return line[:ci + 1], line[ci + 1:]
    return None, None


class Body:
    """The searchable monograph body (summary block removed)."""

    def __init__(self, raw, span):
        lines = raw.split("\n")
        keep = [l for i, l in enumerate(lines)
                if span is None or i < span[0] or i >= span[1]]
        self.text = "\n".join(keep)
        self.sq, self.map = squash(self.text)
        self.line_starts = []
        off = 0
        for l in self.text.split("\n"):
            self.line_starts.append(off)
            off += len(l) + 1

    def line_end(self, raw_idx):
        """Raw offset of the end of the line containing raw_idx."""
        li = bisect.bisect_right(self.line_starts, raw_idx) - 1
        start = self.line_starts[max(li, 0)]
        nl = self.text.find("\n", start)
        return len(self.text) if nl == -1 else nl

    def find_longest(self, cand):
        """Longest contiguous occurrence of cand (squashed) in the body.

        Returns (sq_pos, match_len) or None. Tries up to MAX_LOCATIONS
        occurrences of a leading probe. Short matches (< STRONG_MATCH) are
        only accepted when they consume the whole candidate, so a coincidental
        fragment can never mis-segment a value.
        """
        if len(cand) < MIN_MATCH:
            return None
        probe = cand[:PROBE_LEN]
        pos = self.sq.find(probe)
        tried = 0
        while pos != -1 and tried < MAX_LOCATIONS:
            tried += 1
            k = 0
            n = min(len(cand), len(self.sq) - pos)
            while k < n and self.sq[pos + k] == cand[k]:
                k += 1
            if k >= MIN_MATCH and (k >= STRONG_MATCH or k == len(cand)):
                return pos, k
            pos = self.sq.find(probe, pos + 1)
        return None

    def line_remainder(self, raw_after):
        """Body text from raw_after to the end of its line."""
        if raw_after >= len(self.text):
            return ""
        le = self.line_end(raw_after)
        return self.text[raw_after:le]


def match_variants(sq):
    """Yield (skip, candidate) match variants of a squashed fragment:
    as-is, label-stripped (repeatedly), and leading-junk-stripped."""
    yield 0, sq
    skip = 0
    cur = sq
    while True:
        m = LABEL_RE.match(cur)
        if not m:
            break
        skip += m.end()
        cur = cur[m.end():]
        if len(cur) >= MIN_MATCH:
            yield skip, cur
    j = LEAD_JUNK_RE.match(cur)
    if j and len(cur) - j.end() >= MIN_MATCH:
        yield skip + j.end(), cur[j.end():]


def repair_fragment(fr, body, fname, field):
    """Re-expand one digest fragment. Returns (new_fragment, changed).

    Greedy segmentation: repeatedly match the longest leading portion of
    the remaining fragment against the body (whitespace-insensitive,
    tolerating labels/splices) and extend each match to the end of its
    source line. Unmatched (synthesized) text is kept verbatim; a suffix
    fallback recovers fragments whose *head* is synthesized but whose tail
    is body text cut at its end.
    """
    out = []
    changed = False
    cur = fr
    for _ in range(MAX_PASSES):
        if len(cur.strip()) < MIN_MATCH:
            out.append(cur)
            break
        cur_sq, cur_map = squash(cur)
        lead = LEAD_JUNK_RE.match(cur_sq)
        lead_skip = lead.end() if lead else 0
        best = None  # (k, skip, sq_pos)
        for skip, cand in match_variants(cur_sq):
            if skip < lead_skip:
                continue
            hit = body.find_longest(cand)
            if hit and (best is None or hit[1] > best[0]):
                best = (hit[1], skip, hit[0])
        if best:
            k, skip, sq_pos = best
            last_frag_sq = skip + k - 1
            end_orig = cur_map[last_frag_sq] + 1 if last_frag_sq < len(cur_map) else len(cur)
            out.append(cur[:end_orig])  # label/junk prefix + matched text
            # Extend to the end of the source line containing the cut point.
            # The extension offset must come from the BODY map at the
            # body-space match end (sq_pos + k - 1) — never a fragment index.
            body_end_sq = sq_pos + k - 1
            raw_after = body.map[body_end_sq] + 1 if body_end_sq < len(body.map) else len(body.text)
            rest = body.line_remainder(raw_after)
            if rest.strip():  # whitespace-only remainders (e.g. nbsp) carry nothing
                if len(rest) > EXT_HUGE:
                    huge_exts.append((fname, field, len(rest)))
                out.append(rest)
                changed = True
            cur = cur[end_orig:]
            continue
        # --- Suffix fallback: head is synthesized, tail is body text ---
        tail_hit = suffix_match(cur_sq, body)
        if tail_hit:
            k, q, p = tail_hit  # cur_sq[-k:] == body.sq[q-j : q+p]
            head_end_sq = len(cur_sq) - k
            head_end = cur_map[head_end_sq] if head_end_sq < len(cur_map) else len(cur)
            out.append(cur[:head_end])          # synthesized head, verbatim
            out.append(cur[head_end:])          # matched tail, verbatim
            # The body window's right edge is q+p (the fragment's cut point);
            # extend from there, not from q+k.
            body_end_sq = q + p - 1
            raw_after = body.map[body_end_sq] + 1 if body_end_sq < len(body.map) else len(body.text)
            rest = body.line_remainder(raw_after)
            if rest.strip():  # whitespace-only remainders (e.g. nbsp) carry nothing
                if len(rest) > EXT_HUGE:
                    huge_exts.append((fname, field, len(rest)))
                out.append(rest)
                changed = True
            break
        out.append(cur)
        unrepaired.append((fname, field, cur.strip()[:70], "no body match"))
        break
    # Drop stray leading artifacts; trailing whitespace from a line-end
    # extension (e.g. a trailing nbsp) carries no information and would
    # make re-runs report spurious changes.
    new_fr = re.sub(r"^[.\s]+", "", "".join(out)).rstrip()
    return new_fr, (new_fr != fr or changed)


def suffix_match(cur_sq, body):
    """Longest suffix of cur_sq that occurs contiguously in the body.

    Tries the 60-char probe first, then a 30-char tier (fragments whose
    head is a synthesized heading remnant often have tails too short to
    span the boundary at 60 chars).

    Returns (k, q, p) with cur_sq[-k:] == body.sq[q-j : q+p], where
    p = len(probe) is the *fixed* right edge of the body window (the
    fragment's cut point maps to q+p) and k = p + j is the match length
    including j characters of leftward extension. Callers must extend
    from q+p, NOT q+k.
    """
    for plen in (PROBE_LEN, SUFFIX_TIER2):
        if len(cur_sq) < plen or plen < MIN_MATCH:
            continue
        probe = cur_sq[-plen:]
        q = body.sq.find(probe)
        tried = 0
        while q != -1 and tried < MAX_LOCATIONS:
            tried += 1
            j = 0
            while (q - j - 1 >= 0
                   and len(cur_sq) - plen - j - 1 >= 0
                   and body.sq[q - j - 1] == cur_sq[len(cur_sq) - plen - j - 1]):
                j += 1
            k = plen + j
            if k >= MIN_MATCH and (k >= STRONG_MATCH or k == len(cur_sq)):
                return k, q, plen
            q = body.sq.find(probe, q + 1)
    return None


def is_subsequence(old_sq, new_sq):
    it = iter(new_sq)
    return all(any(c == x for x in it) for c in old_sq)


def repair_file(path, apply):
    # Plain open() with a string path: this environment's sitecustomize shim
    # breaks pathlib's nested io.open path.
    with open(path, encoding="utf-8", newline="") as fh:
        raw = fh.read()
    lines = raw.split("\n")
    span = summary_block_span(lines)
    if span is None:
        return
    fname = path.split("/DrugInfo/")[-1]
    body = Body(raw, span)
    changed_any = False
    for i in range(span[0], span[1]):
        t = lines[i].strip()
        if not t or not is_field_line(t):
            continue
        prefix, value = field_split(t)
        # Scan any value containing an ellipsis: the generator used "..."
        # both as a fragment separator and as a truncation marker, and
        # mid-value fragments were cut mid-line, so a trailing marker alone
        # is not a sufficient detector. Values that merely carry " ... "
        # separators end up scanned-but-unchanged (repair is idempotent).
        if value is None or not ("..." in value or "\u2026" in value):
            continue
        stats["scanned_values"] += 1
        if value.rstrip().endswith(("...", "\u2026")):
            stats["truncated_values"] += 1
        frags = [f.strip() for f in re.split(r"\.\.\.|\u2026", value)]
        old_check_sq = squash(" ".join(
            re.sub(r"^[.\s]+", "", f) for f in frags if f))[0]
        new_frags = []
        for f in frags:
            if len(f.strip()) < MIN_MATCH:
                new_frags.append(f)
                continue
            stats["frags"] += 1
            nf, ch = repair_fragment(f, body, fname, prefix)
            if ch:
                stats["frags_repaired"] += 1
            new_frags.append(nf)
        new_value = " ... ".join(f for f in new_frags if f)
        new_sq = squash(new_value)[0]
        if not (is_subsequence(old_check_sq, new_sq)
                or is_subsequence(squash(value)[0], new_sq)):
            stats["failed_invariant"] += 1
            unrepaired.append((fname, prefix, value[:70], "invariant-fail"))
            continue
        # field_split keeps the space after the colon in `value`, but the
        # canonical rewrite is prefix + " " + value, so compare stripped.
        if new_value and new_value != value.strip():
            stats["values_changed"] += 1
            value_changes.append((fname, prefix, value, new_value))
            # keep the canonical "Field: value" single-space format
            lines[i] = prefix + " " + new_value
            changed_any = True
    if changed_any and apply:
        with open(path, "w", encoding="utf-8", newline="") as fh:
            fh.write("\n".join(lines))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true",
                    help="rewrite files (default: dry run)")
    ap.add_argument("--report", help="write a full before/after report here")
    args = ap.parse_args()

    files = sorted(glob.glob(str(DRUG_INFO / "*" / "drug-information.txt")))
    for path in files:
        try:
            repair_file(path, args.apply)
        except Exception as e:
            errors.append((path, repr(e)))

    print(f"files scanned:        {len(files)}")
    print(f"values scanned:       {stats['scanned_values']} (ending with truncation marker: {stats['truncated_values']})")
    print(f"values changed:       {stats['values_changed']}")
    print(f"fragments:            {stats['frags']}  repaired: {stats['frags_repaired']}")
    print(f"invariant failures:   {stats['failed_invariant']}")
    print(f"huge extensions (>{EXT_HUGE}): {len(huge_exts)}")
    for x in huge_exts[:10]:
        print("    huge:", x)
    print(f"unrepaired fragments: {len(unrepaired)}")
    for x in unrepaired[:25]:
        print("   ", x)
    if errors:
        print(f"ERRORS: {len(errors)}")
        for x in errors[:10]:
            print("   ", x)
    if args.report:
        with open(args.report, "w", encoding="utf-8") as fh:
            for fname, field, old, new in value_changes:
                fh.write(f"=== {fname} [{field}]\nOLD: {old}\nNEW: {new}\n\n")
            fh.write("=== UNREPAIRED ===\n")
            for x in unrepaired:
                fh.write(repr(x) + "\n")
        print(f"report written to {args.report}")


if __name__ == "__main__":
    main()
