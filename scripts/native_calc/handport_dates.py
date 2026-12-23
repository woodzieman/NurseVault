#!/usr/bin/env python3
"""Hand-port GlycemicAssessment + GestationDate into CalculatorSpecs9.swift.

GlycemicAssessment is a 4-way converter keyed on `currentvar` (last
edited field); natively the first non-nil input wins (H1 -> H2 -> AG
-> AGS) and all four rows are emitted. GestationDate uses JS Date
objects; natively Foundation Calendar with noon-anchored dates,
clamped days (Feb / 30-day months, %4 leap rule as in the source).
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
CORE = os.path.join(ROOT, 'Packages/NurseVaultCore/Sources/NurseVaultCore')

GLYCEMIC = '''    public static let glycemicAssessment = WatchCalculatorSpec(
        id: "GlycemicAssessment",
        title: "Glycemic Assessment",
        category: "Endocrine",
        formulaNote: "H2 = 10.929 * (H1 - 2.15); AG = 28.7 * H1 - 46.7; AGS = AG / 18.015 — Merck dataset GlycemicAssessment.htm",
        fields: [
            CalcField("H1", "A1C (DCCT)", .number(unit: "%")),
            CalcField("H2", "A1C (IFCC, SI units)", .number(unit: "mmol/mol")),
            CalcField("AG", "Estimated average glucose", .number(unit: "mg/dL")),
            CalcField("AGS", "Estimated average glucose (SI units)", .number(unit: "mmol/L")),
        ],
        compute: { inputs in
            guard let h1Raw = calcNumber(inputs, "H1"),
                  let h2Raw = calcNumber(inputs, "H2"),
                  let agRaw = calcNumber(inputs, "AG"),
                  let agsRaw = calcNumber(inputs, "AGS") else {
                // At least one input is required; derive from the
                // first present, in the JS's edit-priority order.
                let h1: Double
                if let v = calcNumber(inputs, "H1") { h1 = v }
                else if let v = calcNumber(inputs, "H2") { h1 = v / 10.929 + 2.15 }
                else if let v = calcNumber(inputs, "AG") { h1 = (v + 46.7) / 28.7 }
                else if let v = calcNumber(inputs, "AGS") { h1 = (v * 18.015 + 46.7) / 28.7 }
                else { return nil }
                let h2 = 10.929 * (h1 - 2.15)
                let ag = 28.7 * h1 - 46.7
                let ags = ag / 18.015
                return [
                    WatchCalcRow("A1C (DCCT)", calcFixed(h1, 1) + " %"),
                    WatchCalcRow("A1C (IFCC, SI units)", calcFixed(h2, 1) + " mmol/mol"),
                    WatchCalcRow("Estimated average glucose", calcFixed(ag, 1) + " mg/dL"),
                    WatchCalcRow("Estimated average glucose (SI units)", calcFixed(ags, 1) + " mmol/L"),
                ]
            }
            _ = (h1Raw, h2Raw, agRaw, agsRaw)
            let h1 = h1Raw
            let h2 = 10.929 * (h1 - 2.15)
            let ag = 28.7 * h1 - 46.7
            let ags = ag / 18.015
            return [
                WatchCalcRow("A1C (DCCT)", calcFixed(h1, 1) + " %"),
                WatchCalcRow("A1C (IFCC, SI units)", calcFixed(h2, 1) + " mmol/mol"),
                WatchCalcRow("Estimated average glucose", calcFixed(ag, 1) + " mg/dL"),
                WatchCalcRow("Estimated average glucose (SI units)", calcFixed(ags, 1) + " mmol/L"),
            ]
        }
    )'''


def _unit_field(fid, label, units):
    opts = [u['label'] for u in units]
    return f'CalcField("{fid}", "{label}", .number(unit: nil)),', opts


def build_gestation():
    ir = json.load(open(os.path.join(HERE, 'ir', 'GestationDate.json')))
    def sel(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        opts = ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in f['options'])
        return 'CalcField("' + fid + '", "' + label + '", .choice(options: [' + opts + '])),' + chr(10)
    def num(fid, label):
        f = next(x for x in ir['fields'] if x['id'] == fid)
        opts = ', '.join(json.dumps(o['label'], ensure_ascii=False) for o in f['unit_options'])
        return (f'CalcField("{fid}", "{label}", .number(unit: nil)),',
                f'CalcField("{fid}_unit", "{label} unit", .choice(options: [{opts}])),')
    fields = []
    num_decls = []
    for fid, label in [('Crown_Rump_Length', 'Crown Rump Length'),
                       ('Biparietal_Diameter', 'Biparietal Diameter'),
                       ('Head_Circumference', 'Head Circumference')]:
        f, u = num(fid, label)
        fields += [f, u]
        units = next(x for x in ir['fields'] if x['id'] == fid)['unit_options']
        cases = chr(10).join('case %d: %s = %sRaw * %s + 0.0' % (i, fid, fid, float(u_["value"].split("|")[0])) for i, u_ in enumerate(units))
        opts = ', '.join(json.dumps(u['label'], ensure_ascii=False) for u in units)
        num_decls.append(
            '        guard let ' + fid + 'Raw = calcNumber(inputs, "' + fid + '") else { return nil }\n'
            '        guard let ' + fid + 'U = inputs["' + fid + '_unit"],\n'
            '            let ' + fid + 'Ui = [' + opts + '].firstIndex(of: ' + fid + 'U) else { return nil }\n'
            '        let ' + fid + ': Double\n'
            '        switch ' + fid + 'Ui {\n'
            '            ' + cases + '\n'
            '            default: ' + fid + ' = ' + fid + 'Raw\n'
            '        }'
        )
    for fid, label in [('current_month', 'Current Date - Month'), ('current_date', 'Current Date - Day'),
                       ('current_year', 'Current Date - Year'), ('lmp_month', 'Last Menstrual Period - Month'),
                       ('lmp_date', 'Last Menstrual Period - Day'), ('lmp_year', 'Last Menstrual Period - Year'),
                       ('us_month', 'Ultrasound Date - Month'), ('us_date', 'Ultrasound Date - Day'),
                       ('us_year', 'Ultrasound Date - Year')]:
        fields.append(sel(fid, label))
    body = '\n'.join(num_decls) + '''
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "UTC") ?? .current
        let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        func dateFrom(_ m: String, _ d: String, _ y: String) -> Date? {
            guard let mi = inputs[m], let di = inputs[d], let yi = inputs[y],
                  let month = monthNames.firstIndex(of: mi).map({ $0 }),
                  let day = Double(di), let year = Double(yi) else { return nil }
            var dayClamped = day
            if month == 1 && dayClamped > 28 {
                dayClamped = (Int(year) % 4 == 0) ? 29 : 28
            } else if [3, 5, 8, 10].contains(month) && dayClamped > 30 {
                dayClamped = 30
            }
            var c = DateComponents()
            c.year = Int(year); c.month = month + 1; c.day = Int(dayClamped); c.hour = 12
            return cal.date(from: c)
        }
        func fmt(_ date: Date) -> String {
            let comps = cal.dateComponents([.year, .month, .day], from: date)
            return "\\(monthNames[(comps.month ?? 1) - 1]) \\(comps.day ?? 1), \\(comps.year ?? 0)"
        }
        var rows: [WatchCalcRow] = []
        if let current = dateFrom("current_month", "current_date", "current_year"),
           let lmp = dateFrom("lmp_month", "lmp_date", "lmp_year") {
            let weeks = current.timeIntervalSince(lmp) / 604800.0
            rows.append(WatchCalcRow("Gestational age (LMP)", calcFixed(weeks, 1) + " weeks"))
            rows.append(WatchCalcRow("EDD (LMP)", fmt(lmp.addingTimeInterval(280.0 * 86400.0))))
        }
        if let us = dateFrom("us_month", "us_date", "us_year") {
            let bpddays = 2.0 * Biparietal_Diameter + 44.2
            rows.append(WatchCalcRow("Gestational age (BPD)", calcFixed(bpddays / 7.0, 1) + " weeks"))
            rows.append(WatchCalcRow("EDD (BPD)", fmt(us.addingTimeInterval((-bpddays + 280.0) * 86400.0))))
            let hcdays = 7.0 * exp(1.854 + 0.010451 * Head_Circumference - 0.000029919 * pow(Head_Circumference, 2.0) + 0.000000043156 * pow(Head_Circumference, 3.0))
            rows.append(WatchCalcRow("Gestational age (HC)", calcFixed(hcdays / 7.0, 1) + " weeks"))
            rows.append(WatchCalcRow("EDD (HC)", fmt(us.addingTimeInterval((-hcdays + 280.0) * 86400.0))))
            let crldays = 7.0 * (5.2876 + 0.1584 * Crown_Rump_Length - 0.0007 * pow(Crown_Rump_Length, 2.0))
            rows.append(WatchCalcRow("Gestational age (CRL)", calcFixed(crldays / 7.0, 1) + " weeks"))
            rows.append(WatchCalcRow("EDD (CRL)", fmt(us.addingTimeInterval((-crldays + 280.0) * 86400.0))))
        }
        return rows.isEmpty ? nil : rows
        }
    )'''
    header = (
        '    public static let gestationDate = WatchCalculatorSpec(\n'
        '        id: "GestationDate",\n'
        '        title: "Gestation Date",\n'
        '        category: "Obstetrics",\n'
        '        formulaNote: "EDD = LMP + 280 days; BPD days = 2*BPD + 44.2; HC/CRL days from source equations \u2014 Merck dataset GestationDate.htm",\n'
        '        fields: [\n'
        + chr(10).join('            ' + f for f in fields)
        + '\n        ],\n'
        '        compute: { inputs in\n'
    )
    return header + body

def main():
    content = ('import Foundation\n\n'
               '// MARK: - Native calculators, batch 9 (HAND-PORTED)\n'
               '//\n'
               '// GlycemicAssessment (4-way converter) + GestationDate\n'
               '// (JS Date arithmetic) — see\n'
               '// scripts/native_calc/handport_dates.py.\n\n'
               'extension WatchCalculatorCatalog {\n\n'
               + GLYCEMIC + '\n\n' + build_gestation() + '\n}\n')
    path = os.path.join(CORE, 'CalculatorSpecs9.swift')
    open(path, 'w').write(content)
    cat_path = os.path.join(CORE, 'WatchCalculators.swift')
    cat = open(cat_path).read()
    for name in ('glycemicAssessment', 'gestationDate'):
        cat = re.sub(rf'(?m)^\s+{name},$', '', cat)
    anchor = '        volumeConversion,'
    insert_at = cat.index(anchor) + len(anchor)
    cat = cat[:insert_at] + '\n        glycemicAssessment,\n        gestationDate,' + cat[insert_at:]
    open(cat_path, 'w').write(cat)
    print(f'wrote {path} (glycemicAssessment, gestationDate)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
