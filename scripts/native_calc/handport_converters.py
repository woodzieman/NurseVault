#!/usr/bin/env python3
"""Hand-port the unit-conversion pages (Basic, Flow, Length, Oxygen).

These use a `unitConvert()` function instead of `*_fx`, so the
transpiler skips them. All four share one formula:
    tovalue = ((fromvalue * frommult + fromadd) - toadd) / tomult
where mult/add come from the selected unit's code string
(`|<mult>|<add>` for Flow/Length/Oxygen; `<type>|<mult>|<add>` for
Basic). Native specs resolve units by option index (firstIndex),
matching the JS selectedIndex semantics, including duplicate labels.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')

STEMS = ['Basic', 'Flow', 'Length', 'Oxygen', 'Energy']


def fmt(x):
    v = float(x)
    return repr(v) if not v.is_integer() else f'{int(v)}.0'


def parse_units(src, name):
    m = re.search(rf'<select[^>]*name="{name}"[^>]*>(.*?)</select>', src, re.S)
    out = []
    for value, label in re.findall(r'<option[^>]*value="([^"]*)"[^>]*>([^<]*)</option>', m.group(1)):
        out.append((value, label.strip()))
    return out


def build_spec(stem):
    src = open(os.path.join(DATA, stem + '.htm')).read()
    title = re.search(r'medCalcFontTitleBox">\s*(.*?)\s*</span>', src, re.S).group(1).strip()
    from_units, to_units = parse_units(src, 'from_unit'), parse_units(src, 'to_unit')
    # Basic-style codes have a type segment: <type>|<mult>|<add>
    style = 'basic' if len(from_units[1][0].split('|')) >= 4 else 'flow'
    def code_parts(code):
        parts = code.split('|')
        return (parts[2], parts[3]) if style == 'basic' else (parts[1], parts[2])
    def arrays(units):
        labels, mults, adds = [], [], []
        for value, label in units[1:]:  # drop the Pull-Down placeholder
            if not label:
                continue
            m_, a_ = code_parts(value)
            labels.append(label); mults.append(fmt(m_)); adds.append(fmt(a_))
        return labels, mults, adds
    fl, fm, fa = arrays(from_units)
    tl, tm, ta = arrays(to_units)
    def arr(vals):
        return '[' + ', '.join(json.dumps(v, ensure_ascii=False) for v in vals) + ']'
    def numarr(vals):
        return '[' + ', '.join(vals) + ']'
    name = stem.lower() if stem != 'Basic' else 'basic'
    return f'''    public static let {name} = WatchCalculatorSpec(
        id: {json.dumps(stem)},
        title: {json.dumps(title)},
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset {stem}.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: {arr(fl)})),
            CalcField("to_unit", "To", .choice(options: {arr(tl)})),
        ],
        compute: {{ inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = {arr(fl)}.firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = {arr(tl)}.firstIndex(of: toU) else {{ return nil }}
            let fromMult = {numarr(fm)}[fi], fromAdd = {numarr(fa)}[fi]
            let toMult = {numarr(tm)}[ti], toAdd = {numarr(ta)}[ti]
            guard toMult != 0 else {{ return nil }}
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\\(calcFixed(tovalue, 2)) \\(toU)")]
        }}
    )'''


def main():
    blocks = [build_spec(s) for s in STEMS]
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 8 (HAND-PORTED)\n'
               '//\n'
               '// Unit-conversion pages (unitConvert() instead of *_fx) —\n'
               '// see scripts/native_calc/handport_converters.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               + '\n\n'.join(blocks) + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs8.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    for name in ('basic', 'flow', 'length', 'oxygen', 'energy'):
        cat = re.sub(rf'(?m)^\s+{name},$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        basic,\n        flow,\n        length,\n        oxygen,\n        energy,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} ({len(STEMS)} converter specs)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
