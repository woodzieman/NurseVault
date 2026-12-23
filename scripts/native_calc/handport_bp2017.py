#!/usr/bin/env python3
"""Hand-port BloodPressurePercent2017 into CalculatorSpecs13.swift.

Ports calcVars (sex-specific spline knots), calcPercentile (12
coefficient arrays per sex x systolic/diastolic), the pp=99..1
percentile scan, adult (<13 vs >=13) classification, and the LMS
Height Z-score via the shared calcZScoreInterp / calcZtoPercentile.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')


def fmt(x):
    v = float(x)
    return repr(v) if not v.is_integer() else f'{int(v)}.0'


def literal_array(src, name):
    m = re.search(rf'{name}\s*=\s*\[([^\]]*)\];', src)
    if not m:
        return None
    return [fmt(v) for v in m.group(1).split(',') if v.strip()]


def indexed_table(src, name):
    rows = {}
    for i, body in re.findall(rf'{name}\[(\d+)\]\s*=\s*\[([^\]]*)\];', src):
        rows[int(i)] = [fmt(v) for v in body.split(',') if v.strip()]
    width = max(len(v) for v in rows.values())
    return ('let ' + name + ': [[Double]] = [' + ', '.join(
        '[' + ', '.join(rows.get(i, ['0.0'] * width)) + ']' for i in range(max(rows) + 1)) + ']\n')


def main():
    src = open(os.path.join(DATA, 'BloodPressurePercent2017.htm')).read()
    ir = json.load(open(os.path.join(HERE, 'ir', 'BloodPressurePercent2017.json')))
    def num(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        opts = ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in f['unit_options'])
        cases = chr(10).join('            case %d: %s = %sRaw * %s + 0.0' % (i, fid, fid, float(u_['value'].split('|')[0])) for i, u_ in enumerate(f['unit_options']))
        return ('CalcField("' + fid + '", "' + label + '", .number(unit: nil)),',
                'CalcField("' + fid + '_unit", "' + label + ' unit", .choice(options: [' + opts + '])),',
                '        guard let ' + fid + 'Raw = calcNumber(inputs, "' + fid + '") else { return nil }\n'
                '        guard let ' + fid + 'U = inputs["' + fid + '_unit"],\n'
                '            let ' + fid + 'Ui = [' + opts + '].firstIndex(of: ' + fid + 'U) else { return nil }\n'
                '        let ' + fid + ': Double\n'
                '        switch ' + fid + 'Ui {\n            ' + cases + '\n'
                '            default: ' + fid + ' = ' + fid + 'Raw\n        }')
    fields, decls = [], []
    for fid, label in [('Age', 'Age'), ('Height', 'Height'), ('Systolic_BP', 'Systolic BP'), ('Diastolic_BP', 'Diastolic BP')]:
        parts = num(fid, label)
        fields += [parts[0], parts[1]]
        decls.append(parts[2])
    sex_f = next(x for x in ir['fields'] if x['id'] == 'Sex')
    fields.append('CalcField("Sex", "Sex", .choice(options: [' + ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in sex_f['options']) + '])),')
    # Coefficient arrays: FS/FD (female systolic/diastolic), MS/MD (male).
    coeff_names = ['b0', 'b1', 'b2', 'b3', 'b4', 'ba1', 'ba2', 'ba3', 'ba4', 'bb1', 'bb2', 'bb3', 'bb4']
    suffixes = [('sysFS', 'female systolic'), ('sysFD', 'female diastolic'), ('sysMS', 'male systolic'), ('sysMD', 'male diastolic')]
    coeff_decls = []
    for suffix, _ in suffixes:
        for base in coeff_names:
            vals = literal_array(src, base + suffix)
            if vals is None:
                print(f'WARNING: {base}{suffix} not found', file=sys.stderr)
                continue
            coeff_decls.append(f'        let {base}{suffix}: [Double] = [{", ".join(vals)}]')
    tables = indexed_table(src, 'LMS_F') + indexed_table(src, 'LMS_M')
    body = '\n'.join(decls) + '''
        guard let sexSel = inputs["Sex"] else { return nil }
        let Sex: Double = sexSel == "Female" ? 1.0 : 2.0
        guard abs(Sex) != 0 else { return nil }
        let Age_Months = 12.0 * Age
        let Height_Z = Sex == 1.0 ? calcZScoreInterp(LMS_F, Age_Months, Height) : calcZScoreInterp(LMS_M, Age_Months, Height)
        guard abs(Height_Z) <= 3.09 else {
            return [WatchCalcRow("Height Z-score", calcFixed(Height_Z, 2) + " (out of range)")]
        }
        // calcVars: sex-specific spline knots.
        let (t1m, t2m, t3m, t4m, t5m, ta1m, ta2m, ta3m, ta4m, ta5m, tb1m, tb2m, tb3m, tb4m, tb5m, HeightFactor): (Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double)
        if Sex == 1.0 {
            (t1m, t2m, t3m, t4m, t5m, ta1m, ta2m, ta3m, ta4m, ta5m, tb1m, tb2m, tb3m, tb4m, tb5m, HeightFactor) = (106.7, 140.7, 154.0, 160.5, 168.9, 5.00, 10.70, 13.16, 14.51, 17.33, 6.701, 16.438, 46.80, 84.46, 203.608, 147.0)
        } else {
            (t1m, t2m, t3m, t4m, t5m, ta1m, ta2m, ta3m, ta4m, ta5m, tb1m, tb2m, tb3m, tb4m, tb5m, HeightFactor) = (107.8, 140.0, 154.5, 166.4, 179.1, 5.06, 10.79, 13.22, 14.51, 17.30, -15.0, 8.9, 50.375, 112.684, 250.04, 150.0)
        }
        let w = (Age - 10.0) * (Height - HeightFactor)
        func knot(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double) -> Double {
            let x2a = max(a - b, 0.0), x2b = max(a - c, 0.0), x2c = max(a - d, 0.0)
            return pow(x2a, 3.0) - pow(x2b, 3.0) * (e - b) / (e - c) + pow(x2c, 3.0) * (c - b) / (e - c)
        }
        let x2 = knot(Height, t1m, t4m, t5m, t5m)
        let x3 = knot(Height, t2m, t4m, t5m, t5m)
        let x4 = knot(Height, t3m, t4m, t5m, t5m)
        let y2 = knot(Age, ta1m, ta4m, ta5m, ta5m)
        let y3 = knot(Age, ta2m, ta4m, ta5m, ta5m)
        let y4 = knot(Age, ta3m, ta4m, ta5m, ta5m)
        let w2 = knot(w, tb1m, tb4m, tb5m, tb5m)
        let w3 = knot(w, tb2m, tb4m, tb5m, tb5m)
        let w4 = knot(w, tb3m, tb4m, tb5m, tb5m)
        let x2s = x2 / 100.0, x3s = x3 / 100.0, x4s = x4 / 100.0
        let y2s = y2 / 100.0, y3s = y3 / 100.0, y4s = y4 / 100.0
        let w2s = w2 / 10000.0, w3s = w3 / 10000.0, w4s = w4 / 10000.0
        func percentile(_ i: Int, _ b0: [Double], _ b1: [Double], _ b2: [Double], _ b3: [Double], _ b4: [Double], _ ba1: [Double], _ ba2: [Double], _ ba3: [Double], _ ba4: [Double], _ bb1: [Double], _ bb2: [Double], _ bb3: [Double], _ bb4: [Double]) -> Double {
            floor(b0[i] + b1[i] * Height + b2[i] * x2s + b3[i] * x3s + b4[i] * x4s + ba1[i] * Age + ba2[i] * y2s + ba3[i] * y3s + ba4[i] * y4s + bb1[i] * w + bb2[i] * w2s + bb3[i] * w3s + bb4[i] * w4s)
        }
        func scan(_ bp: Double, _ sfx: String) -> (Double, [Double]) {
            var pct = 0.0
            var table = [Double](repeating: 0.0, count: 100)
            for pp in stride(from: 99, through: 1, by: -1) {
                let v = percentile(pp - 1, arr(sfx, "b0"), arr(sfx, "b1"), arr(sfx, "b2"), arr(sfx, "b3"), arr(sfx, "b4"), arr(sfx, "ba1"), arr(sfx, "ba2"), arr(sfx, "ba3"), arr(sfx, "ba4"), arr(sfx, "bb1"), arr(sfx, "bb2"), arr(sfx, "bb3"), arr(sfx, "bb4"))
                table[pp] = v
                if pct == 0.0 && bp >= v { pct = Double(pp) }
            }
            if bp <= table[1] { pct = 1.0 }
            else if bp == table[50] { pct = 50.0 }
            else if bp == table[90] { pct = 90.0 }
            else if bp == table[95] { pct = 95.0 }
            return (pct, table)
        }
        func arr(_ suffix: String, _ base: String) -> [Double] {
            switch suffix {
            case "sysFS": return base == "b0" ? b0sysFS : base == "b1" ? b1sysFS : base == "b2" ? b2sysFS : base == "b3" ? b3sysFS : base == "b4" ? b4sysFS : base == "ba1" ? ba1sysFS : base == "ba2" ? ba2sysFS : base == "ba3" ? ba3sysFS : base == "ba4" ? ba4sysFS : base == "bb1" ? bb1sysFS : base == "bb2" ? bb2sysFS : base == "bb3" ? bb3sysFS : bb4sysFS
            case "sysFD": return base == "b0" ? b0sysFD : base == "b1" ? b1sysFD : base == "b2" ? b2sysFD : base == "b3" ? b3sysFD : base == "b4" ? b4sysFD : base == "ba1" ? ba1sysFD : base == "ba2" ? ba2sysFD : base == "ba3" ? ba3sysFD : base == "ba4" ? ba4sysFD : base == "bb1" ? bb1sysFD : base == "bb2" ? bb2sysFD : base == "bb3" ? bb3sysFD : bb4sysFD
            case "sysMS": return base == "b0" ? b0sysMS : base == "b1" ? b1sysMS : base == "b2" ? b2sysMS : base == "b3" ? b3sysMS : base == "b4" ? b4sysMS : base == "ba1" ? ba1sysMS : base == "ba2" ? ba2sysMS : base == "ba3" ? ba3sysMS : base == "ba4" ? ba4sysMS : base == "bb1" ? bb1sysMS : base == "bb2" ? bb2sysMS : base == "bb3" ? bb3sysMS : bb4sysMS
            default: return base == "b0" ? b0sysMD : base == "b1" ? b1sysMD : base == "b2" ? b2sysMD : base == "b3" ? b3sysMD : base == "b4" ? b4sysMD : base == "ba1" ? ba1sysMD : base == "ba2" ? ba2sysMD : base == "ba3" ? ba3sysMD : base == "ba4" ? ba4sysMD : base == "bb1" ? bb1sysMD : base == "bb2" ? bb2sysMD : base == "bb3" ? bb3sysMD : bb4sysMD
            }
        }
        let sysSfx = Sex == 1.0 ? "sysFS" : "sysMS"
        let diaSfx = Sex == 1.0 ? "sysFD" : "sysMD"
        let (sysPct, sysTable) = scan(Systolic_BP, sysSfx)
        let (diaPct, diaTable) = scan(Diastolic_BP, diaSfx)
        func classify(_ bp: Double, _ table: [Double], _ isSys: Bool) -> String {
            if Age >= 13.0 {
                if bp >= 140.0 { return "Stage 2 HTN" }
                if bp >= 130.0 { return "Stage 1 HTN" }
                if bp >= 120.0 { return "Elevated BP" }
                return "Not elevated"
            }
            if bp >= 140.0 || bp >= table[95] + 12.0 { return "Stage 2 HTN" }
            if bp >= 130.0 || bp >= table[95] { return "Stage 1 HTN" }
            if bp >= 120.0 || bp >= table[90] { return "Elevated BP" }
            return "Not elevated"
        }
        return [
            WatchCalcRow("Height Z-score", calcFixed(Height_Z, 2)),
            WatchCalcRow("Height percentile", calcFixed(calcZtoPercentile(Height_Z), 1) + " %"),
            WatchCalcRow("Systolic BP percentile", calcFixed(sysPct, 1) + " %"),
            WatchCalcRow("Diastolic BP percentile", calcFixed(diaPct, 1) + " %"),
            WatchCalcRow("Systolic classification", classify(Systolic_BP, sysTable, true)),
            WatchCalcRow("Diastolic classification", classify(Diastolic_BP, diaTable, false)),
        ]
        }
    )'''
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 13 (HAND-PORTED)\n'
               '//\n'
               '// BloodPressurePercent2017 — see\n'
               '// scripts/native_calc/handport_bp2017.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               '    public static let bloodPressurePercent2017 = WatchCalculatorSpec(\n'
               '        id: "BloodPressurePercent2017",\n'
               '        title: "Blood pressure percentiles, 0 to 17 years (2017 standard)",\n'
               '        category: "Cardiac & Respiratory",\n'
               '        formulaNote: "2017 AAP BP percentile spline model (calcVars / calcPercentile) — Merck dataset BloodPressurePercent2017.htm",\n'
               '        fields: [\n'
               + chr(10).join('            ' + f for f in fields)
               + '\n        ],\n'
               '        compute: { inputs in\n'
               + chr(10).join('        ' + t for t in tables.splitlines() if t.strip())
               + '\n'
               + chr(10).join(coeff_decls)
               + '\n'
               + body + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs13.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    cat = re.sub(r'(?m)^\s+bloodPressurePercent2017,$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        bloodPressurePercent2017,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} (bloodPressurePercent2017)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
