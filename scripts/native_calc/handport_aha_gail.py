#!/usr/bin/env python3
"""Hand-port aha_prev + gail2018 into CalculatorSpecs7.swift.

Both transpiled cleanly except for page-local helpers whose bodies
use globals and coefficient tables (calcRiskLogit / absRisk). This
script takes the transpiler's computed bodies, extracts the tables
from the source pages, and injects faithful Swift ports of the
helpers as local functions inside each compute closure.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')
REPORT = os.path.join(HERE, 'gen', 'report.json')


def fmt(x):
    v = float(x)
    return repr(v) if not v.is_integer() else f'{int(v)}.0'


def indexed_table(src, name):
    rows = {}
    for i, body in re.findall(rf'{name}\[(\d+)\]\s*=\s*\[([^\]]*)\];', src):
        rows[int(i)] = [fmt(v) for v in body.split(',') if v.strip()]
    width = max(len(v) for v in rows.values())
    return ('let ' + name + ': [[Double]] = [' + ', '.join(
        '[' + ', '.join(rows.get(i, ['0.0'] * width)) + ']' for i in range(max(rows) + 1)) + ']\n')


def literal_table(src, name):
    m = re.search(rf'{name}\s*=\s*\[([^\]]*)\];', src)
    if not m:
        return ''
    vals = ', '.join(fmt(v) for v in m.group(1).split(',') if v.strip())
    return f'let {name}: [Double] = [{vals}]\n'


def zip_set(src, div_id):
    m = re.search(rf'id="{div_id}"[^>]*>\s*([^<]*)', src)
    return sorted(set(m.group(1).split())) if m else []


def indent_block(text, prefix='        '):
    return '\n'.join(prefix + line if line.strip() else line for line in text.splitlines())


def swift_name(stem):
    parts = re.split(r'[^0-9A-Za-z]+|(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])', stem)
    parts = [p for p in parts if p]
    return parts[0].lower() + ''.join(p[:1].upper() + p[1:] for p in parts[1:])


def spec_block(stem, report, prelude_lines):
    title = re.sub(r'\s+', ' ', report.get('title') or stem).strip()
    note = f"Merck dataset {report['file']}"
    fields_text = '\n'.join('            ' + f for f in report.get('fields') or [])
    body = report.get('computed', '')
    prelude = '\n'.join(prelude_lines) + ('\n' if prelude_lines else '')
    return (
        f'    public static let {swift_name(stem)} = WatchCalculatorSpec(\n'
        f'        id: {json.dumps(stem, ensure_ascii=False)},\n'
        f'        title: {json.dumps(title, ensure_ascii=False)},\n'
        f'        category: "Cardiac & Respiratory",\n'
        f'        formulaNote: {json.dumps(note, ensure_ascii=False)},\n'
        f'        fields: [\n{fields_text}\n        ],\n'
        f'        compute: {{ inputs in\n'
        f'            var rows: [WatchCalcRow] = []\n'
        f'{prelude}{body}\n'
        f'            return rows\n'
        f'        }}\n'
        f'    )'
    )


def build_aha_prev(report):
    src = open(os.path.join(DATA, 'aha_prev.htm')).read()
    prelude = [indent_block(indexed_table(src, 'coeff'))]
    for i in (1, 2, 3):
        zips = zip_set(src, f'sdi{i}')
        prelude.append(f'        let sdi{i}Zips: Set<String> = [{", ".join(json.dumps(z) for z in zips)}]')
    # calcRiskLogit(n): RL sum over coeff[0...22][n], then a1c/uacr/sdi
    # factors. Variable names match the transpiled computed body.
    prelude.append('        var sdig = 0.0')
    prelude.append(indent_block('''func calcRiskLogit(_ n: Double) -> Double {
        var RL = coeff[0][Int(n)] * (Age - 55.0) / 10.0 +
            coeff[1][Int(n)] * ((Age - 55.0) / 10.0) * ((Age - 55.0) / 10.0) +
            coeff[2][Int(n)] * ((Total_cholesterol - HDL_cholesterol) * 0.02586 - 3.5) +
            coeff[3][Int(n)] * (HDL_cholesterol * 0.02586 - 1.3) / 0.3 +
            coeff[4][Int(n)] * (min(Systolic_blood_pressure, 110.0) - 110.0) / 20.0 +
            coeff[5][Int(n)] * (max(Systolic_blood_pressure, 110.0) - 130.0) / 20.0 +
            coeff[6][Int(n)] * Diabetes +
            coeff[7][Int(n)] * Smoker +
            coeff[8][Int(n)] * (min(BMI, 30.0) - 25.0) / 5.0 +
            coeff[9][Int(n)] * (max(BMI, 30.0) - 30.0) / 5.0 +
            coeff[10][Int(n)] * (min(eGFR, 60.0) - 60.0) / -15.0 +
            coeff[11][Int(n)] * (max(eGFR, 60.0) - 90.0) / -15.0 +
            coeff[12][Int(n)] * On_Hypertension_Med +
            coeff[13][Int(n)] * On_Statin_Med +
            coeff[14][Int(n)] * On_Hypertension_Med * (max(Systolic_blood_pressure, 110.0) - 130.0) / 20.0 +
            coeff[15][Int(n)] * On_Statin_Med * ((Total_cholesterol - HDL_cholesterol) * 0.02586 - 3.5) +
            coeff[16][Int(n)] * (Age - 55.0) / 10.0 * ((Total_cholesterol - HDL_cholesterol) * 0.02586 - 3.5) +
            coeff[17][Int(n)] * (Age - 55.0) / 10.0 * (HDL_cholesterol * 0.02586 - 1.3) / 0.3 +
            coeff[18][Int(n)] * (Age - 55.0) / 10.0 * (max(Systolic_blood_pressure, 110.0) - 130.0) / 20.0 +
            coeff[19][Int(n)] * (Age - 55.0) / 10.0 * Diabetes +
            coeff[20][Int(n)] * (Age - 55.0) / 10.0 * Smoker +
            coeff[21][Int(n)] * (max(BMI, 30.0) - 30.0) / 5.0 +
            coeff[22][Int(n)] * (Age - 55.0) / 10.0 * (min(eGFR, 60.0) - 60.0) / -15.0 +
            coeff[31][Int(n)]
        var a1c_factor: Double
        if HbA1C == 0.0 { a1c_factor = coeff[30][Int(n)] }
        else if Diabetes != 0.0 { a1c_factor = (HbA1C - 5.3) * coeff[28][Int(n)] }
        else { a1c_factor = (HbA1C - 5.3) * coeff[29][Int(n)] }
        var uacr_factor: Double
        if UACR == 0.0 { uacr_factor = coeff[27][Int(n)] }
        else { uacr_factor = log(UACR) * coeff[26][Int(n)] }
        var sdi_factor: Double
        if Zip_Code == 0.0 { sdi_factor = coeff[25][Int(n)]; sdig = 0.0 }
        else {
            var ztxt = String(Int(Zip_Code))
            while ztxt.count < 5 { ztxt = "0" + ztxt }
            if sdi1Zips.contains(ztxt) { sdi_factor = 0.0; sdig = 1.0 }
            else if sdi2Zips.contains(ztxt) { sdi_factor = coeff[23][Int(n)]; sdig = 2.0 }
            else if sdi3Zips.contains(ztxt) { sdi_factor = coeff[24][Int(n)]; sdig = 3.0 }
            else { sdi_factor = Double.nan; sdig = 4.0 }
        }
        return RL + a1c_factor + uacr_factor + sdi_factor
    }'''))
    # The helper captures input vars, so it must be defined after the
    # input guards but before its first call: split the prelude into
    # tables (kept) and the helper (injected at the first call site).
    helper = prelude.pop()  # last prelude entry is the helper
    block = spec_block('aha_prev', report['aha_prev'], prelude)
    # sdig == 4 (zip in no SDI region): JS paints every risk 'N/A'
    # via nasdig()/na30s() instead of propagating NaN.
    out_lines = []
    for _l in block.splitlines():
        if 'WatchCalcRow("SDI group"' in _l:
            _l = _l.replace('calcFixed(SDI_group', 'sdig == 4.0 ? "N/A" : calcFixed(SDI_group')
        if 'WatchCalcRow("10 year' in _l or 'WatchCalcRow("30 year' in _l:
            _l = _l.replace('calcFixed(', 'sdig == 4.0 ? "N/A" : calcFixed(', 1)
        out_lines.append(_l)
    block = '\n'.join(out_lines)
    lines = block.splitlines()
    idx = next(i for i, l in enumerate(lines) if 'calcRiskLogit(' in l)
    # Walk back over the if-chain head (the `if ... {` line opening
    # the chain, plus any `} else` lines) so the helper lands outside
    # the chain, not inside its first branch.
    while idx > 0 and re.match(r'\s*(if .*\{|\}.*else.*\{|\}\s*)$', lines[idx - 1]):
        idx -= 1
    lines.insert(idx, helper)
    return '\n'.join(lines) + '\n'


def build_gail(report):
    src = open(os.path.join(DATA, 'gail2018.htm')).read()
    prelude = []
    for name in ('AR50', 'BrCaCI', 'CompMort'):
        prelude.append(indent_block(indexed_table(src, name)))
    body0 = report['gail2018'].get('computed', '')
    for name in ('NB_data', 'A50NB_data', 'AM_data', 'AF_data', 'NR_data', 'AFNR_data'):
        if f'let {name}:' in body0:
            continue  # transpiler already emitted it
        decl = literal_table(src, name)
        if decl:
            prelude.append(indent_block(decl))
    prelude.append(indent_block('''func absRisk(_ T1: Double, _ T2: Double, _ REN: Double, _ REN_Beta: Double, _ RR: Double, _ RR50: Double, _ doAVG: Double) -> Double {
        let Strt_Intvl = floor(T1) - 20.0 + 1.0
        let NumbrIntvl = ceil(T2) - floor(T1)
        if T1 < 20.0 || T1 > 90.0 { return Double.nan }
        var RskWrk = 0.0
        var Cum_H = 0.0
        var jj = 1.0
        while jj <= NumbrIntvl {
            let j_intvl = Strt_Intvl + (jj - 1.0)
            var One_AR_RR = j_intvl <= 30.0 ? AR50[0][Int(REN_Beta)] * RR : AR50[1][Int(REN_Beta)] * RR50
            if doAVG != 0.0 { One_AR_RR = 1.0 }
            var IntgrlLngth: Double
            if NumbrIntvl > 1.0 && jj > 1.0 && jj < NumbrIntvl { IntgrlLngth = 1.0 }
            else if NumbrIntvl > 1.0 && jj == 1.0 { IntgrlLngth = 1.0 - (T1 - floor(T1)) }
            else if NumbrIntvl > 1.0 && jj == NumbrIntvl {
                IntgrlLngth = (T2 - floor(T2)) * (T2 > floor(T2) ? 1.0 : 0.0) + (T2 == floor(T2) ? 1.0 : 0.0)
            }
            else if NumbrIntvl == 1.0 { IntgrlLngth = T2 - T1 }
            else { IntgrlLngth = 0.0 }
            let cur_age_grp = Int(floor((j_intvl + 19.0) / 5.0)) - 3
            let h1 = BrCaCI[cur_age_grp][Int(REN)]
            let h2 = CompMort[cur_age_grp][Int(REN)]
            let Hj = h1 * One_AR_RR + h2
            let PI_j = ((One_AR_RR * h1 / Hj) * exp(-Cum_H)) * (1.0 - exp(-Hj * IntgrlLngth))
            RskWrk += PI_j
            Cum_H += Hj * IntgrlLngth
            jj += 1.0
        }
        return 100.0 * RskWrk
    }'''))
    return spec_block('gail2018', report['gail2018'], prelude)


def main():
    report = json.load(open(REPORT))
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 7 (HAND-PORTED)\n'
               '//\n'
               '// aha_prev + gail2018: transpiler bodies with page-local\n'
               '// helpers (calcRiskLogit / absRisk) and coefficient tables\n'
               '// hand-ported from the source pages — see\n'
               '// scripts/native_calc/handport_aha_gail.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n')
    content += build_aha_prev(report) + '\n\n' + build_gail(report) + '\n}\n'
    path = os.path.join(CORE, 'CalculatorSpecs7.swift')
    open(path, 'w').write(content)
    # Register in the catalog (de-duplicated), after the batch-6 entries.
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    for name in ('ahaPrev', 'gail2018'):
        cat = re.sub(rf'(?m)^\s+{re.escape(name)},$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    # Insert after the last generated-batch entry line.
    last_batch = max(cat[:insert_at].rfind('\n        ', 0, insert_at), insert_at)
    cat = cat[:insert_at] + '\n        ahaPrev,\n        gail2018,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} (aha_prev, gail2018)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
