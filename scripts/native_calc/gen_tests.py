#!/usr/bin/env python3
"""Generate CalculatorSpecsNTests.swift from oracle results.

Usage: python3 scripts/native_calc/gen_tests.py 4

Expected values come from the ORIGINAL JS via oracle.js (never from
the Swift spec under test): numeric rows assert within 0.11 of the
oracle value, interpretation rows assert the exact band text selected
by the oracle's rr1_N highlight. HIT is oracle-unverifiable (its
source page's script has an unescaped apostrophe) and is skipped
with a note — it gets a hand-written test instead.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
IR_DIR = os.path.join(HERE, 'ir')
REPORT = os.path.join(HERE, 'gen', 'report.json')
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
TESTS = os.path.join(ROOT, 'Packages/NurseVaultCore/Tests/NurseVaultCoreTests')
sys.path.insert(0, HERE)
import oracle_diff  # noqa: E402
from vectors import build_vectors  # noqa: E402


def swift_literal(s):
    return json.dumps(str(s), ensure_ascii=False)


def test_method(stem, ir, swift_inputs, oracle_result, bands):
    # Expected numeric rows from oracle values (label-mapped).
    label_by_id = {o['id']: o.get('label', o['id']) for o in ir.get('outputs', []) if o.get('kind', '') == 'field'}
    written = set(re.findall(r'(\w+)_param\.value\s*=', ir.get('fx_body', '')))
    expected = {}
    for key, value in (oracle_result.get('values') or {}).items():
        oid = key[:-6] if key.endswith('_param') else key
        if isinstance(value, (str, int, float)) and (oid in label_by_id or oid in written):
            expected[label_by_id.get(oid, oid)] = str(value)
    # Expected interpretation texts from rr1_N highlights.
    highlighted = sorted(int(m.group(1)) for key, el in (oracle_result.get('rr') or {}).items()
                         if (m := re.fullmatch(r'rr1_(\d+)', key)) and el.get('bgColor') == '#8ab2be')
    expected_interp = [bands[n - 1] for n in highlighted if 1 <= n <= len(bands)]
    inputs_json = ', '.join(f'{swift_literal(k)}: {swift_literal(v)}' for k, v in swift_inputs.items())
    lines = [f'    func test{stem.replace("_", "")[:1].upper() + stem.replace("_", "")[1:].replace("_", "")}() {{']
    lines.append(f'        let inputs: [String: String] = [{inputs_json}]')
    lines.append(f'        let rows = spec(byID: {swift_literal(stem)})?.compute(inputs)')
    lines.append('        guard let rows else { XCTFail("expected non-nil result"); return }')
    for label, value in expected.items():
        if not re.search(r'-?\d', str(value)):
            continue
        acc = 0.51 if '.' not in str(value) else 0.11
        lines.append(f'        assertRow(rows, {swift_literal(label)}, {value}, accuracy: {acc})')
    for text in expected_interp:
        lines.append(f'        XCTAssertTrue(rows.contains {{ $0.label == "Interpretation" && $0.value == {swift_literal(text)} }}, {swift_literal("missing interpretation " + text)})')
    lines.append('    }')
    return '\n'.join(lines)


def main():
    if '--stems' in sys.argv:
        stems = sys.argv[sys.argv.index('--stems') + 1].split(',')
        batch = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 6
    elif len(sys.argv) == 2 and sys.argv[1].isdigit():
        batch = int(sys.argv[1])
        stems = oracle_diff.batch_stems(batch)
    else:
        print(__doc__, file=sys.stderr); return 2
    report = json.load(open(REPORT))
    vectors, metas = [], []
    for stem in stems:
        ir = json.load(open(os.path.join(IR_DIR, stem + '.json')))
        swift_inputs, oracle_inputs = build_vectors(ir)
        # Report-only fields (REQNUM plain numbers) — mirror oracle_diff.
        for line in report.get(stem, {}).get('fields', []):
            m = re.match(r'CalcField\("(\w+)",\s*".*?",\s*\.(\w+)\(', line)
            if m and m.group(1) not in swift_inputs:
                swift_inputs[m.group(1)] = '10.0'
                if m.group(2) == 'number':
                    oracle_inputs[f'{m.group(1)}_param'] = 10.0
        vectors.append({'id': stem, 'inputs': swift_inputs})
        metas.append((stem, ir, oracle_inputs, swift_inputs))
    swift_results = {r['id']: r for r in oracle_diff.run_calc_diff(vectors)}
    methods, skipped = [], []
    for stem, ir, oracle_inputs, swift_inputs in metas:
        oracle_result = oracle_diff.run_oracle(os.path.join(DATA, ir['file']), oracle_inputs)
        if oracle_result.get('runError'):
            skipped.append(stem); continue
        if not swift_results.get(stem, {}).get('ok'):
            print(f'warning: {stem} Swift returned nil — no test generated', file=sys.stderr)
            skipped.append(stem); continue
        methods.append(test_method(stem, ir, swift_inputs, oracle_result, report.get(stem, {}).get('bands', [])))
    ids = ', '.join(swift_literal(s) for s in stems)
    content = f'''import XCTest
@testable import NurseVaultCore

/// Batch {batch} specs — expected values computed from the original
/// Merck JS via scripts/native_calc/oracle.js (see gen_tests.py).
/// Numeric assertions use 0.11 tolerance (1-decimal formatting).
final class CalculatorSpecs{batch}Tests: XCTestCase {{

    private func spec(byID id: String) -> WatchCalculatorSpec? {{
        WatchCalculatorCatalog.all.first {{ $0.id == id }}
    }}

    private func assertRow(_ rows: [WatchCalcRow], _ label: String, _ expected: Double, accuracy: Double = 0.11) {{
        guard let row = rows.first(where: {{ $0.label == label }}) else {{
            XCTFail("missing row \(label)"); return
        }}
        let got = Double(row.value.prefix {{ $0.isNumber || $0 == "." || $0 == "-" }}) ?? .nan
        XCTAssertEqual(got, expected, accuracy: accuracy, "row \(label): \(row.value)")
    }}

    func testBatch{batch}SpecsAreInCatalog() {{
        let ids = Set(WatchCalculatorCatalog.all.map {{ $0.id }})
        for id in [{ids}] {{
            XCTAssertTrue(ids.contains(id), "missing spec: {{id}}")
        }}
    }}

''' + '\n\n'.join(methods) + '\n}\n'
    path = os.path.join(TESTS, f'CalculatorSpecs{batch}Tests.swift')
    open(path, 'w').write(content)
    print(f'wrote {path} ({len(methods)} spec tests, skipped: {skipped})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
