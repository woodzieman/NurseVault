#!/usr/bin/env python3
"""Hand-port newbornhyperbili2022 into CalculatorSpecs12.swift.

Phototherapy / escalation / exchange thresholds from the pt/ptr/et/etr
tables (indexed by postnatal hours 12..336 and gestation band), with
the calc12/calc34 advice selection ported as plain Swift.
"""
import html as htmlmod, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')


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


def advice_text(src, var):
    m = re.search(rf'var {var}\s*=\s*(.*?);', src, re.S)
    if not m:
        return ''
    parts = re.findall(r"'((?:[^'\\]|\\.)*)'", m.group(1))
    text = ''.join(htmlmod.unescape(p.replace("\\'", "'")) for p in parts)
    return re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', ' ', text)).strip()


def main():
    src = open(os.path.join(DATA, 'newbornhyperbili2022.htm')).read()
    ir = json.load(open(os.path.join(HERE, 'ir', 'newbornhyperbili2022.json')))
    def num(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        factors = {u['value'].split('|')[0] for u in f['unit_options'] if u.get('value')}
        if len(factors) <= 1:
            return ('CalcField("' + fid + '", "' + label + '", .number(unit: nil)),',
                    '        guard let ' + fid + ' = calcNumber(inputs, "' + fid + '") else { return nil }')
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
    for fid, label in [('Bilirubin', 'Total bilirubin level'), ('Postnatal_Age', "Newborn's age"), ('Weeks_Gestation', 'Gestational age (weeks completed)')]:
        parts = num(fid, label)
        fields += [parts[0]] + ([parts[1]] if len(parts) > 2 else [])
        decls.append(parts[-1])
    for fid, label, vals in [('instability', 'Clinical instability within 24 hours?', ['Yes', 'No']),
                             ('sepsis', 'Concern for sepsis?', ['Yes', 'No']),
                             ('hemolytic', 'Hemolytic condition?', ['Yes', 'No', 'Unknown']),
                             ('hypoalb', 'Serum albumin less than 3.0 g/dL?', ['Yes', 'No', 'Unknown'])]:
        fields.append('CalcField("' + fid + '", "' + label + '", .choice(options: [' + ', '.join(json.dumps(v, ensure_ascii=False) for v in vals) + '])),')
        decls.append('        let ' + fid + ': Double = (inputs["' + fid + '"] == "Yes") ? 1.0 : 0.0')
    tables = '\n'.join('        ' + indexed_table(src, n).strip() for n in ('pt', 'ptr', 'et', 'etr'))
    adv = {k: advice_text(src, k) for k in ('photohtm', 'closephotohtm', 'belowphotohtm', 'escalatehtm', 'exchangehtm')}
    body = '\n'.join(decls) + '''
        guard (12.0...336.0).contains(Postnatal_Age) else { return nil }
        let risk = instability + sepsis + hemolytic + hypoalb
        var gvar: Double
        if Weeks_Gestation < 36.0 { gvar = 0.0 }
        else if Weeks_Gestation < 37.0 { gvar = 1.0 }
        else if Weeks_Gestation < 38.0 { gvar = 2.0 }
        else if Weeks_Gestation < 39.0 { gvar = 3.0 }
        else if Weeks_Gestation < 40.0 { gvar = 4.0 }
        else { gvar = 5.0 }
        let ageIdx = Int(calcJsRound(Postnatal_Age))
        let gIdx = Int(gvar)
        var advice: String
        if risk == 0.0 {
            let ctc = pt[ageIdx][gIdx]
            let escthresh = et[ageIdx][gIdx] - 2.0
            if Bilirubin >= ctc && Bilirubin < escthresh { advice = PHOTO }
            else if Bilirubin < ctc && abs(Bilirubin - ctc) < 2.0 { advice = CLOSE }
            else { advice = BELOW }
            let exchange = et[ageIdx][gIdx]
            if Bilirubin >= exchange { advice = EXCHANGE }
            else if Bilirubin >= exchange - 2.0 { advice = ESCALATE }
            return [
                WatchCalcRow("Phototherapy threshold", calcFixed(ctc, 1) + " mg/dL"),
                WatchCalcRow("Escalation threshold", calcFixed(exchange - 2.0, 1) + " mg/dL"),
                WatchCalcRow("Exchange threshold", calcFixed(exchange, 1) + " mg/dL"),
                WatchCalcRow("Advice", advice),
            ]
        } else {
            let gClamped = min(gvar, 3.0)
            let ctc = ptr[ageIdx][Int(gClamped)]
            let escthresh = etr[ageIdx][Int(gClamped)] - 2.0
            if Bilirubin >= ctc && Bilirubin < escthresh { advice = PHOTO }
            else if Bilirubin < ctc && abs(Bilirubin - ctc) < 2.0 { advice = CLOSE }
            else { advice = BELOW }
            let exchange = etr[ageIdx][Int(gClamped)]
            if Bilirubin >= exchange { advice = EXCHANGE }
            else if Bilirubin >= exchange - 2.0 { advice = ESCALATE }
            return [
                WatchCalcRow("Phototherapy threshold", calcFixed(ctc, 1) + " mg/dL"),
                WatchCalcRow("Escalation threshold", calcFixed(exchange - 2.0, 1) + " mg/dL"),
                WatchCalcRow("Exchange threshold", calcFixed(exchange, 1) + " mg/dL"),
                WatchCalcRow("Advice", advice),
            ]
        }
        }
    )'''
    body = (body.replace('PHOTO', json.dumps(adv['photohtm'], ensure_ascii=False))
                .replace('CLOSE', json.dumps(adv['closephotohtm'], ensure_ascii=False))
                .replace('BELOW', json.dumps(adv['belowphotohtm'], ensure_ascii=False))
                .replace('ESCALATE', json.dumps(adv['escalatehtm'], ensure_ascii=False))
                .replace('EXCHANGE', json.dumps(adv['exchangehtm'], ensure_ascii=False)))
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 12 (HAND-PORTED)\n'
               '//\n'
               '// newbornhyperbili2022 — see\n'
               '// scripts/native_calc/handport_newborn.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               '    public static let newbornHyperbili2022 = WatchCalculatorSpec(\n'
               '        id: "newbornhyperbili2022",\n'
               '        title: "Newborn Hyperbilirubinemia",\n'
               '        category: "Pediatrics",\n'
               '        formulaNote: "TSB thresholds by postnatal age (hours) and gestation band, with/without neurotoxicity risk factors — Merck dataset newbornhyperbili2022.htm",\n'
               '        fields: [\n'
               + chr(10).join('            ' + f for f in fields)
               + '\n        ],\n'
               '        compute: { inputs in\n'
               + tables + '\n'
               + body + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs12.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    cat = re.sub(r'(?m)^\s+newbornHyperbili2022,$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        newbornHyperbili2022,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} (newbornHyperbili2022)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
