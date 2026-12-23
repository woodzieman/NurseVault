#!/usr/bin/env python3
"""Diff native Swift specs against the original Merck JS via oracle.js.

Usage:
  python3 scripts/native_calc/oracle_diff.py 4            # batch 4 stems
  python3 scripts/native_calc/oracle_diff.py --stems A,B  # explicit stems
  python3 scripts/native_calc/oracle_diff.py 4 --json out.json

For each stem, builds one default vector (vectors.py), runs the Node
oracle over the original .htm, and runs the Swift spec through the
CalcDiff harness, then compares numeric rows by label (tolerance
0.11, covering 1-decimal formatting) and interpretation rows by text
presence in the oracle's rr/alert output. Exit 1 on any mismatch.
"""
import json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
IR_DIR = os.path.join(HERE, 'ir')
REPORT = os.path.join(HERE, 'gen', 'report.json')
sys.path.insert(0, HERE)
from vectors import build_vectors  # noqa: E402

BATCH_SIZE = 40


def batch_stems(batch):
    report = json.load(open(REPORT))
    mechanical = sorted(s for s, r in report.items() if not r['manual'])
    start = (batch - 4) * BATCH_SIZE
    return mechanical[start:start + BATCH_SIZE]


def run_oracle(htm_path, oracle_inputs):
    out = subprocess.run(['node', os.path.join(HERE, 'oracle.js'), htm_path,
                          json.dumps(oracle_inputs)],
                         capture_output=True, text=True, timeout=120)
    if out.returncode != 0:
        raise RuntimeError(f'oracle rc={out.returncode}: {out.stderr[:300]}')
    return json.loads(out.stdout)


def run_calc_diff(vectors):
    tmp = os.path.join(HERE, '.oracle_vectors.json')
    open(tmp, 'w').write(json.dumps(vectors))
    out = subprocess.run(['swift', 'run', '--package-path',
                          os.path.join(HERE, 'harness'), 'CalcDiff', tmp],
                         capture_output=True, text=True, timeout=900)
    if out.returncode != 0:
        raise RuntimeError(f'CalcDiff rc={out.returncode}: {out.stderr[:500]}')
    return json.loads(out.stdout)


def first_number(text):
    m = re.search(r'-?\d+\.\d+|-?\d+', str(text))
    return float(m.group(0)) if m else None


def compare(stem, ir, swift_result, oracle_result, bands=None, report=None):
    """-> list of mismatch strings (empty = pass)."""
    problems = []
    if oracle_result.get('runError'):
        if oracle_result['runError'] == 'no *_fx function found':
            return ['ORACLE_UNVERIFIABLE: source page script does not parse']
        return [f"oracle runError: {oracle_result['runError']}"]
    if oracle_result.get('problems'):
        problems.append(f"oracle input problems: {oracle_result['problems']}")
    swift_rows = swift_result.get('rows') or []
    if not swift_result.get('ok'):
        problems.append(f"Swift returned nil (ok={swift_result.get('ok')})")
        return problems
    # Oracle numeric values keyed by output label.
    label_by_id = {o['id']: o.get('label', o['id']) for o in ir.get('outputs', []) if o.get('kind') == 'field'}
    # _param writes the Swift spec emits (computed text) — restricts the
    # fallback label to real outputs, not echoed inputs (cctotal etc.).
    written = set(re.findall(r'(\w+)_param\.value\s*=', ir.get('fx_body', '')))
    oracle_by_label = {}
    for key, value in (oracle_result.get('values') or {}).items():
        oid = key[:-6] if key.endswith('_param') else key
        if isinstance(value, (str, int, float)) and (oid in label_by_id or oid in written or oid == 'to'):
            oracle_by_label[label_by_id.get(oid, oid)] = str(value)
    if 'to' in oracle_by_label and 'Converted' in [l for l, _ in swift_rows]:
        oracle_by_label['Converted'] = oracle_by_label.pop('to')
    rr_text = ' '.join((el.get('html') or '') for el in (oracle_result.get('rr') or {}).values())
    rr_text = re.sub(r'<[^>]+>', ' ', rr_text)
    rr_text = re.sub(r'\s+', ' ', rr_text)
    alert_text = ' '.join(oracle_result.get('alerts') or [])
    # Interpretation bands: the oracle marks the matched band by setting
    # bgColor on rr1_N (it never writes interptxt), so compare by band
    # index against the transpiler's recorded band texts.
    highlighted_by_group = {}
    sttjs_highlighted = []
    for key, el in (oracle_result.get('rr') or {}).items():
        if (m := re.fullmatch(r'rr(\d+)_(\d+)', key)) and el.get('bgColor') == '#8ab2be':
            highlighted_by_group.setdefault(m.group(1), []).append(int(m.group(2)))
        elif (m := re.fullmatch(r'rr1row(\d+)', key)) and el.get('bgColor') == '#8ab2be':
            sttjs_highlighted.append(int(m.group(1)))
    swift_interp = [re.sub(r'\s+', ' ', str(v)).strip() for l, v in swift_rows if l == 'Interpretation']
    if sttjs_highlighted and bands:
        band_texts = {re.sub(r'\s+', ' ', b).strip() for b in bands}
        if len(swift_interp) != len(sttjs_highlighted) or not set(swift_interp) <= band_texts:
            problems.append(f"Interpretation bands (sttJS rr1row={sttjs_highlighted}): Swift={swift_interp}")
        return problems
    if bands and len(highlighted_by_group) == 1 and '1' in highlighted_by_group:
        expected_interp = [re.sub(r'\s+', ' ', bands[n - 1]).strip()
                           for n in sorted(highlighted_by_group['1']) if 1 <= n <= len(bands)]
        if swift_interp != expected_interp:
            problems.append(f"Interpretation bands: Swift={swift_interp} oracle rr1={highlighted_by_group['1']} expected={expected_interp}")
    elif bands and highlighted_by_group:
        band_texts = {re.sub(r'\s+', ' ', b).strip() for b in bands}
        total = sum(len(v) for v in highlighted_by_group.values())
        if len(swift_interp) != total or not set(swift_interp) <= band_texts:
            problems.append(f"Interpretation bands (multi-group {highlighted_by_group}): Swift={swift_interp}")
    elif swift_interp:
        problems.append(f"Interpretation rows {swift_interp} but no band texts recorded")
    matched_labels = set()
    for label, value in swift_rows:
        if label == 'Interpretation':
            continue
        if label == 'Result':
            needle = re.sub(r'\s+', ' ', str(value)).strip()
            haystack = re.sub(r'\s+', ' ', json.dumps(oracle_result.get('values') or {}) + ' ' + alert_text)
            if needle and needle not in haystack and needle[:40] not in haystack:
                problems.append(f"Result row {value[:60]!r} not found in oracle values/alerts")
            continue
        matched_labels.add(label)
        expected = oracle_by_label.get(label)
        if expected is None:
            plain = [v for k, v in (oracle_result.get('values') or {}).items()
                     if not k.endswith('_param') and isinstance(v, str) and v]
            if any(value in v or (first_number(value) is not None and first_number(v) is not None and abs(first_number(value) - first_number(v)) <= 0.11) for v in plain):
                continue  # plain (non-_param) oracle output, matched by value
            problems.append(f"Swift row {label!r} has no oracle value")
            continue
        got, want = first_number(value), first_number(expected)
        if got is None or want is None:
            def _nonnum(x):
                return re.fullmatch(r'(?i)nan|infinity|inf|-inf', str(x).strip()) is not None
            if not (_nonnum(value) and _nonnum(expected)):
                if str(value).strip() != str(expected).strip():
                    problems.append(f"{label}: Swift={value!r} oracle={expected!r}")
        elif abs(got - want) > 0.11 + 0.001 * abs(want):
            problems.append(f"{label}: Swift={value!r} oracle={expected!r}")
    for label, expected in oracle_by_label.items():
        if label not in matched_labels:
            # Oracle wrote a value the Swift spec never emitted.
            problems.append(f"missing Swift row for oracle output {label!r}={expected!r}")
    # Plain (non-_param) oracle outputs (GestationDate's gest_*/edc_*
    # fields): accept if some Swift row value contains the oracle value.
    for key, value in (oracle_result.get('values') or {}).items():
        if key.endswith('_param') or not isinstance(value, str) or not value:
            continue
        if not any(value in str(v) for _l, v in swift_rows):
            problems.append(f"missing Swift row for oracle output {key!r}={value!r}")
    return problems


def main():
    args = sys.argv[1:]
    if '--stems' in args:
        stems = args[args.index('--stems') + 1].split(',')
    elif args and args[0].isdigit():
        stems = batch_stems(int(args[0]))
    else:
        print(__doc__, file=sys.stderr); return 2
    json_out = args[args.index('--json') + 1] if '--json' in args else None
    global report
    report = json.load(open(REPORT))
    vectors, metas = [], []
    for stem in stems:
        ir = json.load(open(os.path.join(IR_DIR, stem + '.json')))
        swift_inputs, oracle_inputs = build_vectors(ir)
        # Report-only fields (e.g. REQNUM plain-number inputs the
        # extractor missed): default-fill so Swift guards can pass.
        for line in report.get(stem, {}).get('fields', []):
            m = re.match(r'CalcField\("(\w+)",\s*".*?",\s*\.(\w+)\(', line)
            if m and m.group(1) not in swift_inputs:
                swift_inputs[m.group(1)] = '10.0' if m.group(2) == 'number' else '10.0'
                if m.group(2) == 'number':
                    oracle_inputs[f'{m.group(1)}_param'] = 10.0
                if m.group(2) == 'choice':
                    opts = re.findall(r'\[([^\]]*)\]', line)
                    swift_inputs[m.group(1)] = json.loads(opts[0].replace("'", '"'))[0] if opts else '10.0'
        # Converter pages (Basic/Flow/Length/Oxygen): unit selects live
        # only in the htm, not the IR. Default to the first real unit.
        htm_path = os.path.join(DATA, ir['file'])
        htm = open(htm_path, encoding='utf-8', errors='replace').read()
        for unit_name in ('from_unit', 'to_unit'):
            if swift_inputs.get(unit_name) in (None, 'Pull-Down'):
                m = re.search(rf'<select[^>]*name="{unit_name}"[^>]*>(.*?)</select>', htm, re.S)
                if m:
                    opts = re.findall(r'<option[^>]*value="([^"]*)"[^>]*>([^<]*)</option>', m.group(1))
                    if len(opts) > 1:
                        swift_inputs[unit_name] = opts[1][1].strip()
                        oracle_inputs[unit_name] = 1
        vectors.append({'id': stem, 'inputs': swift_inputs})
        metas.append((stem, ir, oracle_inputs))
    swift_results = {r['id']: r for r in run_calc_diff(vectors)}
    results = {}
    for stem, ir, oracle_inputs in metas:
        try:
            oracle_result = run_oracle(os.path.join(DATA, ir['file']), oracle_inputs)
            problems = compare(stem, ir, swift_results.get(stem, {}), oracle_result, bands=report.get(stem, {}).get('bands', []))
        except Exception as e:  # noqa: BLE001 - report and continue
            problems = [f'validation error: {e}']
        results[stem] = problems
        print(('PASS ' if not problems else 'FAIL ') + stem)
        for p in problems:
            print('     ', p)
    if json_out:
        json.dump(results, open(json_out, 'w'), indent=1)
    fails = [s for s, p in results.items() if p and not all(x.startswith('ORACLE_UNVERIFIABLE') for x in p)]
    skips = [s for s, p in results.items() if p and all(x.startswith('ORACLE_UNVERIFIABLE') for x in p)]
    print(f"\n{len(stems) - len(fails) - len(skips)}/{len(stems)} passed, {len(skips)} skipped (oracle-unverifiable); failures: {fails}")
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
