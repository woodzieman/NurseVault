import Foundation

// MARK: - Native calculators, batch 9 (HAND-PORTED)
//
// GlycemicAssessment (4-way converter) + GestationDate
// (JS Date arithmetic) — see
// scripts/native_calc/handport_dates.py.

extension WatchCalculatorCatalog {

    public static let glycemicAssessment = WatchCalculatorSpec(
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
    )

    public static let gestationDate = WatchCalculatorSpec(
        id: "GestationDate",
        title: "Gestation Date",
        category: "Obstetrics",
        formulaNote: "EDD = LMP + 280 days; BPD days = 2*BPD + 44.2; HC/CRL days from source equations — Merck dataset GestationDate.htm",
        fields: [
            CalcField("Crown_Rump_Length", "Crown Rump Length", .number(unit: nil)),
            CalcField("Crown_Rump_Length_unit", "Crown Rump Length unit", .choice(options: ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"])),
            CalcField("Biparietal_Diameter", "Biparietal Diameter", .number(unit: nil)),
            CalcField("Biparietal_Diameter_unit", "Biparietal Diameter unit", .choice(options: ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"])),
            CalcField("Head_Circumference", "Head Circumference", .number(unit: nil)),
            CalcField("Head_Circumference_unit", "Head Circumference unit", .choice(options: ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"])),
            CalcField("current_month", "Current Date - Month", .choice(options: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec", "MM"])),

            CalcField("current_date", "Current Date - Day", .choice(options: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22", "23", "24", "25", "26", "27", "28", "29", "30", "31", "DD"])),

            CalcField("current_year", "Current Date - Year", .choice(options: ["2009", "2010", "2011", "2012", "2013", "2014", "2015", "2016", "2017", "2018", "2019", "2020", "2021", "2022", "2023", "2024", "2025", "2026", "2027", "2028", "2029", "2030", "YYYY"])),

            CalcField("lmp_month", "Last Menstrual Period - Month", .choice(options: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec", "MM"])),

            CalcField("lmp_date", "Last Menstrual Period - Day", .choice(options: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22", "23", "24", "25", "26", "27", "28", "29", "30", "31", "DD"])),

            CalcField("lmp_year", "Last Menstrual Period - Year", .choice(options: ["2009", "2010", "2011", "2012", "2013", "2014", "2015", "2016", "2017", "2018", "2019", "2020", "2021", "2022", "2023", "2024", "2025", "2026", "2027", "2028", "2029", "2030", "YYYY"])),

            CalcField("us_month", "Ultrasound Date - Month", .choice(options: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec", "MM"])),

            CalcField("us_date", "Ultrasound Date - Day", .choice(options: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22", "23", "24", "25", "26", "27", "28", "29", "30", "31", "DD"])),

            CalcField("us_year", "Ultrasound Date - Year", .choice(options: ["2009", "2010", "2011", "2012", "2013", "2014", "2015", "2016", "2017", "2018", "2019", "2020", "2021", "2022", "2023", "2024", "2025", "2026", "2027", "2028", "2029", "2030", "YYYY"])),

        ],
        compute: { inputs in
        guard let Crown_Rump_LengthRaw = calcNumber(inputs, "Crown_Rump_Length") else { return nil }
        guard let Crown_Rump_LengthU = inputs["Crown_Rump_Length_unit"],
            let Crown_Rump_LengthUi = ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"].firstIndex(of: Crown_Rump_LengthU) else { return nil }
        let Crown_Rump_Length: Double
        switch Crown_Rump_LengthUi {
            case 0: Crown_Rump_Length = Crown_Rump_LengthRaw * 10.0 + 0.0
case 1: Crown_Rump_Length = Crown_Rump_LengthRaw * 304.8 + 0.0
case 2: Crown_Rump_Length = Crown_Rump_LengthRaw * 25.4 + 0.0
case 3: Crown_Rump_Length = Crown_Rump_LengthRaw * 0.001 + 0.0
case 4: Crown_Rump_Length = Crown_Rump_LengthRaw * 1.0 + 0.0
case 5: Crown_Rump_Length = Crown_Rump_LengthRaw * 1000.0 + 0.0
case 6: Crown_Rump_Length = Crown_Rump_LengthRaw * 1e-06 + 0.0
case 7: Crown_Rump_Length = Crown_Rump_LengthRaw * 914.4 + 0.0
            default: Crown_Rump_Length = Crown_Rump_LengthRaw
        }
        guard let Biparietal_DiameterRaw = calcNumber(inputs, "Biparietal_Diameter") else { return nil }
        guard let Biparietal_DiameterU = inputs["Biparietal_Diameter_unit"],
            let Biparietal_DiameterUi = ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"].firstIndex(of: Biparietal_DiameterU) else { return nil }
        let Biparietal_Diameter: Double
        switch Biparietal_DiameterUi {
            case 0: Biparietal_Diameter = Biparietal_DiameterRaw * 10.0 + 0.0
case 1: Biparietal_Diameter = Biparietal_DiameterRaw * 304.8 + 0.0
case 2: Biparietal_Diameter = Biparietal_DiameterRaw * 25.4 + 0.0
case 3: Biparietal_Diameter = Biparietal_DiameterRaw * 0.001 + 0.0
case 4: Biparietal_Diameter = Biparietal_DiameterRaw * 1.0 + 0.0
case 5: Biparietal_Diameter = Biparietal_DiameterRaw * 1000.0 + 0.0
case 6: Biparietal_Diameter = Biparietal_DiameterRaw * 1e-06 + 0.0
case 7: Biparietal_Diameter = Biparietal_DiameterRaw * 914.4 + 0.0
            default: Biparietal_Diameter = Biparietal_DiameterRaw
        }
        guard let Head_CircumferenceRaw = calcNumber(inputs, "Head_Circumference") else { return nil }
        guard let Head_CircumferenceU = inputs["Head_Circumference_unit"],
            let Head_CircumferenceUi = ["cm", "ft", "in", "micm", "mm", "m", "nm", "yd"].firstIndex(of: Head_CircumferenceU) else { return nil }
        let Head_Circumference: Double
        switch Head_CircumferenceUi {
            case 0: Head_Circumference = Head_CircumferenceRaw * 10.0 + 0.0
case 1: Head_Circumference = Head_CircumferenceRaw * 304.8 + 0.0
case 2: Head_Circumference = Head_CircumferenceRaw * 25.4 + 0.0
case 3: Head_Circumference = Head_CircumferenceRaw * 0.001 + 0.0
case 4: Head_Circumference = Head_CircumferenceRaw * 1.0 + 0.0
case 5: Head_Circumference = Head_CircumferenceRaw * 1000.0 + 0.0
case 6: Head_Circumference = Head_CircumferenceRaw * 1e-06 + 0.0
case 7: Head_Circumference = Head_CircumferenceRaw * 914.4 + 0.0
            default: Head_Circumference = Head_CircumferenceRaw
        }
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
            return "\(monthNames[(comps.month ?? 1) - 1]) \(comps.day ?? 1), \(comps.year ?? 0)"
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
    )
}
