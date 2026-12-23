#!/usr/bin/env python3
"""Hand-port peldcr into CalculatorSpecs10.swift.

Pediatric End-Stage Liver Disease score: LMS Z-scores for height/
weight (zScoreInterp tables LMS_{F,M}_{H,W}), age in average months
(30.4375 days, +9,000,000 ms clock offset as in the source), clamped
inputs, and the PELD formula with Bili/INR piecewise factors.
"""
import json, os, re, sys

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


def main():
    src = open(os.path.join(DATA, 'peldcr.htm')).read()
    ir = json.load(open(os.path.join(HERE, 'ir', 'peldcr.json')))
    def sel(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        opts = ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in f['options'])
        return 'CalcField("' + fid + '", "' + label + '", .choice(options: [' + opts + '])),'
    def num(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        factors = {u['value'].split('|')[0] for u in f['unit_options'] if u.get('value')}
        if len(factors) <= 1:
            return ('CalcField("' + fid + '", "' + label + '", .number(unit: nil)),', None)
        opts = ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in f['unit_options'])
        return ('CalcField("' + fid + '", "' + label + '", .number(unit: nil)),',
                'CalcField("' + fid + '_unit", "' + label + ' unit", .choice(options: [' + opts + '])),')
    def num_decl(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        units = f['unit_options']
        opts = ', '.join(json.dumps(u['label'], ensure_ascii=False) for u in units)
        cases = chr(10).join('            case %d: %s = %sRaw * %s + 0.0' % (i, fid, fid, float(u_['value'].split('|')[0])) for i, u_ in enumerate(units))
        return ('        guard let ' + fid + 'Raw = calcNumber(inputs, "' + fid + '") else { return nil }\n'
                '        guard let ' + fid + 'U = inputs["' + fid + '_unit"],\n'
                '            let ' + fid + 'Ui = [' + opts + '].firstIndex(of: ' + fid + 'U) else { return nil }\n'
                '        let ' + fid + ': Double\n'
                '        switch ' + fid + 'Ui {\n            ' + cases + '\n'
                '            default: ' + fid + ' = ' + fid + 'Raw\n        }')
    fields = []
    decls = []
    for fid, label in [('Weight', 'Weight'), ('Height', 'Height'), ('Albumin', 'Albumin'),
                       ('Bili', 'Total bilirubin'), ('INR', 'INR'), ('Creat', 'Serum creatinine')]:
        f, u = num(fid, label)
        fields.append(f)
        if u:
            fields.append(u)
            decls.append(num_decl(fid, label))
        else:
            decls.append('        guard let ' + fid + ' = calcNumber(inputs, "' + fid + '") else { return nil }')
    for fid, label in [('aday_month', 'Assessment date - Month'), ('aday_date', 'Assessment date - Day'),
                       ('aday_year', 'Assessment date - Year'), ('dob_month', 'Date of birth - Month'),
                       ('dob_date', 'Date of birth - Day'), ('dob_year', 'Date of birth - Year'),
                       ('dow_month', 'Weight measurement date - Month'), ('dow_date', 'Weight measurement date - Day'),
                       ('dow_year', 'Weight measurement date - Year'), ('doh_month', 'Height measurement date - Month'),
                       ('doh_date', 'Height measurement date - Day'), ('doh_year', 'Height measurement date - Year'),
                       ('dol_month', 'Most recent lab report date - Month'), ('dol_date', 'Most recent lab report date - Day'),
                       ('dol_year', 'Most recent lab report date - Year')]:
        fields.append(sel(fid, label))
    sex_f = next(x for x in ir['fields'] if x['id'] == 'Sex')
    fields.append('CalcField("Sex", "Birth sex", .choice(options: [' + ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in sex_f['options']) + '])),')
    hd_f = next(x for x in ir['fields'] if x['id'] == 'HD')
    fields.append('CalcField("HD", "Hemodialysis twice or >=24 hours of CVVHD in the week prior to creatinine level", .choice(options: [' + ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in hd_f['options']) + '])),')
    tables = '\n'.join('        ' + indexed_table(src, n).strip() for n in ('LMS_F_H', 'LMS_F_W', 'LMS_M_H', 'LMS_M_W'))
    body = '\n'.join(decls) + '''
        guard let sexSel = inputs["Sex"] else { return nil }
        let Sex: Double = sexSel == "Female" ? 1.0 : 2.0
        guard let hdSel = inputs["HD"] else { return nil }
        let HD: Double = hdSel == "Option 1" ? 1.0 : 0.0
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "UTC") ?? .current
        let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        func dateFrom(_ m: String, _ d: String, _ y: String) -> Date? {
            guard let mi = inputs[m], let di = inputs[d], let yi = inputs[y],
                  let month = monthNames.firstIndex(of: mi).map({ $0 }),
                  let day = Double(di), let year = Double(yi) else { return nil }
            var dayClamped = day
            if month == 1 && dayClamped > 28 { dayClamped = (Int(year) % 4 == 0) ? 29 : 28 }
            else if [3, 5, 8, 10].contains(month) && dayClamped > 30 { dayClamped = 30 }
            var c = DateComponents()
            c.year = Int(year); c.month = month + 1; c.day = Int(dayClamped); c.hour = 12
            return cal.date(from: c)
        }
        guard let aday = dateFrom("aday_month", "aday_date", "aday_year"),
              let dob = dateFrom("dob_month", "dob_date", "dob_year"),
              let dow = dateFrom("dow_month", "dow_date", "dow_year"),
              let doh = dateFrom("doh_month", "doh_date", "doh_year"),
              let dol = dateFrom("dol_month", "dol_date", "dol_year") else { return nil }
        func monthsSince(_ date: Date) -> Double {
            (date.timeIntervalSince(dob) + 9_000_000.0) / 2_629_800_000.0
        }
        let AgeMonths = monthsSince(aday)
        let AgeLabMonths = monthsSince(dol)
        let AgeHeightMonths = monthsSince(doh)
        let AgeWeightMonths = monthsSince(dow)
        guard AgeMonths <= 144, AgeMonths >= 0, AgeLabMonths >= 0,
              AgeHeightMonths >= 0, AgeWeightMonths >= 0 else { return nil }
        let ZSH = Sex == 1.0 ? calcZScoreInterp(LMS_F_H, AgeHeightMonths, Height) : calcZScoreInterp(LMS_M_H, AgeHeightMonths, Height)
        let ZSW = Sex == 1.0 ? calcZScoreInterp(LMS_F_W, AgeWeightMonths, Weight) : calcZScoreInterp(LMS_M_W, AgeWeightMonths, Weight)
        let Age = AgeMonths / 12.0
        let Age_Lab = AgeLabMonths / 12.0
        let MZS = min(ZSH, ZSW)
        var Age_Used = Age_Lab
        if Age_Used < 1.0 { Age_Used = 1.0 }
        if Age_Used > 5.5 { Age_Used = 5.5 }
        var Albumin_Used = Albumin
        if Albumin_Used < 1.0 { Albumin_Used = 1.0 }
        if Albumin_Used > 1.9 { Albumin_Used = 1.9 }
        var Bili_Used = Bili
        if Bili_Used < 1.0 { Bili_Used = 1.0 }
        if Bili_Used > 40.0 { Bili_Used = 40.0 }
        var INR_Used = INR
        if INR_Used < 1.0 { INR_Used = 1.0 }
        if INR_Used > 10.0 { INR_Used = 10.0 }
        var Creat_Used = Creat
        if HD != 0.0 || Creat > 1.3 { Creat_Used = 1.3 }
        if Creat < 0.2 { Creat_Used = 0.2 }
        var MZS_Used = MZS
        if MZS_Used < -5.0 { MZS_Used = -5.0 }
        if MZS_Used > -2.1 { MZS_Used = -2.1 }
        let Bili_Factor = Bili_Used <= 4.0 ? 0.7854 * log(Bili_Used) + 0.3434 * log(4.0) : 0.7854 * log(4.0) + 0.3434 * log(Bili_Used)
        let INR_Factor = INR_Used <= 2.0 ? 1.981 * log(INR_Used) + 0.7298 * log(2.0) : 1.981 * log(2.0) + 0.7298 * log(INR_Used)
        var P_Score = calcJsRound(10.0 * ((-0.1967 * Age_Used) - (1.842 * log(Albumin_Used)) + Bili_Factor + INR_Factor - (0.1807 * MZS_Used) + (1.453 * log(Creat_Used)) + 1.5287) + 2.82)
        if P_Score < 6.0 { P_Score = 6.0 }
        return [
            WatchCalcRow("Age", calcFixed(Age, 2)),
            WatchCalcRow("Z-score height", calcFixed(ZSH, 2)),
            WatchCalcRow("Z-score weight", calcFixed(ZSW, 2)),
            WatchCalcRow("PELD-Cr score", calcFixed(P_Score, 0)),
        ]
        }
    )'''
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 10 (HAND-PORTED)\n'
               '//\n'
               '// peldcr — see scripts/native_calc/handport_peldcr.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               '    public static let peldcr = WatchCalculatorSpec(\n'
               '        id: "peldcr",\n'
               '        title: "Pediatric End-Stage Liver Disease (PELD) Score",\n'
               '        category: "Pediatrics",\n'
               '        formulaNote: "PELD = round(10 * (-0.1967*Age_Used - 1.842*ln(Albumin_Used) + Bili_Factor + INR_Factor - 0.1807*MZS_Used + 1.453*ln(Creat_Used) + 1.5287) + 2.82), min 6 — Merck dataset peldcr.htm",\n'
               '        fields: [\n'
               + chr(10).join('            ' + f for f in fields)
               + '\n        ],\n'
               '        compute: { inputs in\n'
               + tables + '\n'
               + body + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs10.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    cat = re.sub(r'(?m)^\s+peldcr,$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        peldcr,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} (peldcr)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
