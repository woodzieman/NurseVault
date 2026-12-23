import Foundation

// MARK: - Native calculators, batch 8 (HAND-PORTED)
//
// Unit-conversion pages (unitConvert() instead of *_fx) —
// see scripts/native_calc/handport_converters.py.

extension WatchCalculatorCatalog {

    public static let basic = WatchCalculatorSpec(
        id: "Basic",
        title: "Basic Unit Coversions",
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset Basic.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: ["#", "$", "%O2", "%", "/mm^3", "10^12/L", "10^3/microL", "10^3/mm^3", "10^9/L", "atm", "bar", "beats/min", "bpm", "breaths/min", "centimeters", "cents", "cmH2O", "cmHg", "cm^2", "cm", "days", "degC", "degF", "dyn-sec-cm-5", "eq", "fL", "fractionO2", "fraction", "ftH2O", "ft", "g/dL_Alb", "g/dL", "g/L_Alb", "gallon", "gm/day", "gm/day", "gm/dL", "gm/kg/day", "gm/kg", "gm/L", "gm/sqcm", "gm_BUN", "gm", "hrs", "hr", "inches", "index", "inH2O", "inHg", "in", "IU/L", "kcal/day", "kg", "kilograms", "km/hr", "km/sec", "knots", "kPa", "L/min", "L/sec", "lb", "Liter", "litresO2", "L", "m/sec", "mbar", "mcg/dL", "mcg/kg", "mcgm/mL", "mcmol/L_Bili", "mcmol/L_Cr", "mEq/L/hr", "mEq/L_Na", "meq/L", "mEq/L", "mEq", "mg%_Bili", "mg%_Cr", "mg%", "mg/day", "mg/dL_Bili", "mg/dL_BUN", "mg/dL_Ca", "mg/dL_Chol", "mg/dL_Cr", "mg/dL_Glu", "mg/dL_HDL", "mg/dL", "mg/kg", "mg/mL", "mg", "micm", "miles/hr", "miles/sec", "million/mm^3", "mins", "min", "mIU/mL", "mL/dL", "mL/hr", "mL/L", "mL/min", "mL/sec", "mL/sqm", "mL", "mm/hr", "mmHg", "mmol/L_BUN", "mmol/L_Ca", "mmol/L_Chol", "mmol/L_Glu", "mmol/L_HDL", "mmol/L_Na", "mmol/L", "mmol_BUN", "mm", "months", "mOsm/dL", "mOsm/kg", "mo", "m", "ng/kg/min", "ng/mL", "nm", "none", "number", "Pascal", "pg", "ph", "points", "pounds", "psi", "ratio", "score", "secs", "sec", "sqcm", "sqm", "sqrcm", "sqrm", "torr", "u/L", "Vol%", "weeks", "yd", "years", "yr"])),
            CalcField("to_unit", "To", .choice(options: ["#", "$", "%O2", "%", "/mm^3", "10^12/L", "10^3/microL", "10^3/mm^3", "10^9/L", "atm", "bar", "beats/min", "bpm", "breaths/min", "centimeters", "cents", "cmH2O", "cmHg", "cm^2", "cm", "days", "degC", "degF", "dyn-sec-cm-5", "eq", "fL", "fractionO2", "fraction", "ftH2O", "ft", "g/dL_Alb", "g/dL", "g/L_Alb", "gallon", "gm/day", "gm/day", "gm/dL", "gm/kg/day", "gm/kg", "gm/L", "gm/sqcm", "gm_BUN", "gm", "hrs", "hr", "inches", "index", "inH2O", "inHg", "in", "IU/L", "kcal/day", "kg", "kilograms", "km/hr", "km/sec", "knots", "kPa", "L/min", "L/sec", "lb", "Liter", "litresO2", "L", "m/sec", "mbar", "mcg/dL", "mcg/kg", "mcgm/mL", "mcmol/L_Bili", "mcmol/L_Cr", "mEq/L/hr", "mEq/L_Na", "meq/L", "mEq/L", "mEq", "mg%_Bili", "mg%_Cr", "mg%", "mg/day", "mg/dL_Bili", "mg/dL_BUN", "mg/dL_Ca", "mg/dL_Chol", "mg/dL_Cr", "mg/dL_Glu", "mg/dL_HDL", "mg/dL", "mg/kg", "mg/mL", "mg", "micm", "miles/hr", "miles/sec", "million/mm^3", "mins", "min", "mIU/mL", "mL/dL", "mL/hr", "mL/L", "mL/min", "mL/sec", "mL/sqm", "mL", "mm/hr", "mmHg", "mmol/L_BUN", "mmol/L_Ca", "mmol/L_Chol", "mmol/L_Glu", "mmol/L_HDL", "mmol/L_Na", "mmol/L", "mmol_BUN", "mm", "months", "mOsm/dL", "mOsm/kg", "mo", "m", "ng/kg/min", "ng/mL", "nm", "none", "number", "Pascal", "pg", "ph", "points", "pounds", "psi", "ratio", "score", "secs", "sec", "sqcm", "sqm", "sqrcm", "sqrm", "torr", "u/L", "Vol%", "weeks", "yd", "years", "yr"])),
        ],
        compute: { inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = ["#", "$", "%O2", "%", "/mm^3", "10^12/L", "10^3/microL", "10^3/mm^3", "10^9/L", "atm", "bar", "beats/min", "bpm", "breaths/min", "centimeters", "cents", "cmH2O", "cmHg", "cm^2", "cm", "days", "degC", "degF", "dyn-sec-cm-5", "eq", "fL", "fractionO2", "fraction", "ftH2O", "ft", "g/dL_Alb", "g/dL", "g/L_Alb", "gallon", "gm/day", "gm/day", "gm/dL", "gm/kg/day", "gm/kg", "gm/L", "gm/sqcm", "gm_BUN", "gm", "hrs", "hr", "inches", "index", "inH2O", "inHg", "in", "IU/L", "kcal/day", "kg", "kilograms", "km/hr", "km/sec", "knots", "kPa", "L/min", "L/sec", "lb", "Liter", "litresO2", "L", "m/sec", "mbar", "mcg/dL", "mcg/kg", "mcgm/mL", "mcmol/L_Bili", "mcmol/L_Cr", "mEq/L/hr", "mEq/L_Na", "meq/L", "mEq/L", "mEq", "mg%_Bili", "mg%_Cr", "mg%", "mg/day", "mg/dL_Bili", "mg/dL_BUN", "mg/dL_Ca", "mg/dL_Chol", "mg/dL_Cr", "mg/dL_Glu", "mg/dL_HDL", "mg/dL", "mg/kg", "mg/mL", "mg", "micm", "miles/hr", "miles/sec", "million/mm^3", "mins", "min", "mIU/mL", "mL/dL", "mL/hr", "mL/L", "mL/min", "mL/sec", "mL/sqm", "mL", "mm/hr", "mmHg", "mmol/L_BUN", "mmol/L_Ca", "mmol/L_Chol", "mmol/L_Glu", "mmol/L_HDL", "mmol/L_Na", "mmol/L", "mmol_BUN", "mm", "months", "mOsm/dL", "mOsm/kg", "mo", "m", "ng/kg/min", "ng/mL", "nm", "none", "number", "Pascal", "pg", "ph", "points", "pounds", "psi", "ratio", "score", "secs", "sec", "sqcm", "sqm", "sqrcm", "sqrm", "torr", "u/L", "Vol%", "weeks", "yd", "years", "yr"].firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = ["#", "$", "%O2", "%", "/mm^3", "10^12/L", "10^3/microL", "10^3/mm^3", "10^9/L", "atm", "bar", "beats/min", "bpm", "breaths/min", "centimeters", "cents", "cmH2O", "cmHg", "cm^2", "cm", "days", "degC", "degF", "dyn-sec-cm-5", "eq", "fL", "fractionO2", "fraction", "ftH2O", "ft", "g/dL_Alb", "g/dL", "g/L_Alb", "gallon", "gm/day", "gm/day", "gm/dL", "gm/kg/day", "gm/kg", "gm/L", "gm/sqcm", "gm_BUN", "gm", "hrs", "hr", "inches", "index", "inH2O", "inHg", "in", "IU/L", "kcal/day", "kg", "kilograms", "km/hr", "km/sec", "knots", "kPa", "L/min", "L/sec", "lb", "Liter", "litresO2", "L", "m/sec", "mbar", "mcg/dL", "mcg/kg", "mcgm/mL", "mcmol/L_Bili", "mcmol/L_Cr", "mEq/L/hr", "mEq/L_Na", "meq/L", "mEq/L", "mEq", "mg%_Bili", "mg%_Cr", "mg%", "mg/day", "mg/dL_Bili", "mg/dL_BUN", "mg/dL_Ca", "mg/dL_Chol", "mg/dL_Cr", "mg/dL_Glu", "mg/dL_HDL", "mg/dL", "mg/kg", "mg/mL", "mg", "micm", "miles/hr", "miles/sec", "million/mm^3", "mins", "min", "mIU/mL", "mL/dL", "mL/hr", "mL/L", "mL/min", "mL/sec", "mL/sqm", "mL", "mm/hr", "mmHg", "mmol/L_BUN", "mmol/L_Ca", "mmol/L_Chol", "mmol/L_Glu", "mmol/L_HDL", "mmol/L_Na", "mmol/L", "mmol_BUN", "mm", "months", "mOsm/dL", "mOsm/kg", "mo", "m", "ng/kg/min", "ng/mL", "nm", "none", "number", "Pascal", "pg", "ph", "points", "pounds", "psi", "ratio", "score", "secs", "sec", "sqcm", "sqm", "sqrcm", "sqrm", "torr", "u/L", "Vol%", "weeks", "yd", "years", "yr"].firstIndex(of: toU) else { return nil }
            let fromMult = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 101325.0, 100000.0, 1.0, 1.0, 1.0, 0.01, 0.01, 98.06653543307087, 1333.22, 1.0, 0.01, 86400.0, 1.0, 0.555555555555556, 1.0, 1.0, 1e-15, 100.0, 100.0, 2989.068, 0.3048, 10.0, 1000.0, 1.0, 3.785411784, 1000.0, 1.0, 1000.0, 1.0, 1000000.0, 100.0, 98.06653543307087, 35.714, 1.0, 3600.0, 3600.0, 0.0254, 1.0, 249.089, 3386.39, 0.0254, 1.0, 1.0, 1000.0, 1000.0, 0.2777777777777778, 1000.0, 0.514444, 1000.0, 1000.0, 60000.0, 453.59237, 1.0, 3.0, 1.0, 1.0, 100.0, 0.001, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.1, 0.001, 17.1, 88.4, 1.0, 1.0, 17.1, 0.357, 0.25, 0.02586, 88.4, 0.0555, 0.02586, 1.0, 1000.0, 100.0, 0.001, 1e-06, 0.44704, 1609.344, 1000000.0, 60.0, 60.0, 1.0, 1.0, 0.01666666667, 0.1, 1.0, 60.0, 1.0, 0.001, 1.0, 133.322, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.001, 1.0, 10.0, 1.0, 1.0, 1.0, 1.0, 0.0001, 1e-09, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 453.59237, 6894.76, 100.0, 1.0, 1.0, 1.0, 1.0, 10000.0, 1.0, 10000.0, 133.322, 1.0, 1.0, 604800.0, 0.9144, 12.0, 12.0][fi], fromAdd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -17.77777777777778, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 21.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][fi]
            let toMult = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 101325.0, 100000.0, 1.0, 1.0, 1.0, 0.01, 0.01, 98.06653543307087, 1333.22, 1.0, 0.01, 86400.0, 1.0, 0.555555555555556, 1.0, 1.0, 1e-15, 100.0, 100.0, 2989.068, 0.3048, 10.0, 1000.0, 1.0, 3.785411784, 1000.0, 1.0, 1000.0, 1.0, 1000000.0, 100.0, 98.06653543307087, 35.714, 1.0, 3600.0, 3600.0, 0.0254, 1.0, 249.089, 3386.39, 0.0254, 1.0, 1.0, 1000.0, 1000.0, 0.2777777777777778, 1000.0, 0.514444, 1000.0, 1000.0, 60000.0, 453.59237, 1.0, 3.0, 1.0, 1.0, 100.0, 0.001, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.1, 0.001, 17.1, 88.4, 1.0, 1.0, 17.1, 0.357, 0.25, 0.02586, 88.4, 0.0555, 0.02586, 1.0, 1000.0, 100.0, 0.001, 1e-06, 0.44704, 1609.344, 1000000.0, 60.0, 60.0, 1.0, 1.0, 0.01666666667, 0.1, 1.0, 60.0, 1.0, 0.001, 1.0, 133.322, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.001, 1.0, 10.0, 1.0, 1.0, 1.0, 1.0, 0.0001, 1e-09, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 453.59237, 6894.76, 100.0, 1.0, 1.0, 1.0, 1.0, 10000.0, 1.0, 10000.0, 133.322, 1.0, 1.0, 604800.0, 0.9144, 12.0, 12.0][ti], toAdd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -17.77777777777778, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 21.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][ti]
            guard toMult != 0 else { return nil }
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\(calcFixed(tovalue, 2)) \(toU)")]
        }
    )

    public static let flow = WatchCalculatorSpec(
        id: "Flow",
        title: "Flow Unit Conversions",
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset Flow.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: ["L/min", "L/sec", "mL/hr", "mL/min", "mL/sec"])),
            CalcField("to_unit", "To", .choice(options: ["L/min", "L/sec", "mL/hr", "mL/min", "mL/sec"])),
        ],
        compute: { inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = ["L/min", "L/sec", "mL/hr", "mL/min", "mL/sec"].firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = ["L/min", "L/sec", "mL/hr", "mL/min", "mL/sec"].firstIndex(of: toU) else { return nil }
            let fromMult = [1000.0, 60000.0, 0.01666666667, 1.0, 60.0][fi], fromAdd = [0.0, 0.0, 0.0, 0.0, 0.0][fi]
            let toMult = [1000.0, 60000.0, 0.01666666667, 1.0, 60.0][ti], toAdd = [0.0, 0.0, 0.0, 0.0, 0.0][ti]
            guard toMult != 0 else { return nil }
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\(calcFixed(tovalue, 2)) \(toU)")]
        }
    )

    public static let length = WatchCalculatorSpec(
        id: "Length",
        title: "Length Unit Conversions",
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset Length.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: ["centimetre", "foot (US, survey)", "inch", "metre"])),
            CalcField("to_unit", "To", .choice(options: ["centimetre", "foot (US, survey)", "inch", "metre"])),
        ],
        compute: { inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = ["centimetre", "foot (US, survey)", "inch", "metre"].firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = ["centimetre", "foot (US, survey)", "inch", "metre"].firstIndex(of: toU) else { return nil }
            let fromMult = [0.01, 0.3048006096, 0.0254, 1.0][fi], fromAdd = [0.0, 0.0, 0.0, 0.0][fi]
            let toMult = [0.01, 0.3048006096, 0.0254, 1.0][ti], toAdd = [0.0, 0.0, 0.0, 0.0][ti]
            guard toMult != 0 else { return nil }
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\(calcFixed(tovalue, 2)) \(toU)")]
        }
    )

    public static let oxygen = WatchCalculatorSpec(
        id: "Oxygen",
        title: "Oxygen Delivery Units Conversions",
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset Oxygen.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: ["%O2", "litresO2(nasal)"])),
            CalcField("to_unit", "To", .choice(options: ["%O2", "litresO2(nasal)"])),
        ],
        compute: { inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = ["%O2", "litresO2(nasal)"].firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = ["%O2", "litresO2(nasal)"].firstIndex(of: toU) else { return nil }
            let fromMult = [1.0, 3.0][fi], fromAdd = [0.0, 21.0][fi]
            let toMult = [1.0, 3.0][ti], toAdd = [0.0, 21.0][ti]
            guard toMult != 0 else { return nil }
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\(calcFixed(tovalue, 2)) \(toU)")]
        }
    )

    public static let energy = WatchCalculatorSpec(
        id: "Energy",
        title: "Energy Unit Conversions",
        category: "Conversions",
        formulaNote: "Unit conversion via base-unit factors — Merck dataset Energy.htm",
        fields: [
            CalcField("from", "Value", .number(unit: nil)),
            CalcField("from_unit", "From", .choice(options: ["barrel oil equiv.", "billion electronvolt (GeV)", "British thermal unit (39.2&#176;F)", "British thermal unit (60&#176;C)", "British thermal unit (Gas ins. act reg.)", "British thermal unit (ISO/TC 12)", "British thermal unit (IST)", "British thermal unit (mean)", "British thermal unit (thermochem.)", "British thermal unit (UK gas)", "calorie (15&#176;C)", "calorie (20&#176;C)", "calorie (4&#176;C)", "calorie (IST)", "calorie (mean)", "calorie (thermochem.)", "Celsius heat unit (15&#176;C)", "Celsius heat unit", "electronvolt", "erg", "foot-pound-force (duty)", "foot-poundal", "frigorie", "hartree (u.a. of energy)", "joule (int.)", "joule", "kilocalorie (therm.)", "kilogram-force-metre", "kiloton (TNT)", "kilowatt-hour", "litre-atmosphere", "megaton (TNT)", "pound centigrade unit (15&#176;C)", "prout", "Q unit", "quad (quadrillion, Btu)", "rydberg", "therm (EEG)", "therm (US)", "thermie (15&#176;C)", "ton coal equiv.", "ton oil equiv."])),
            CalcField("to_unit", "To", .choice(options: ["barrel oil equiv.", "billion electronvolt (GeV)", "British thermal unit (39.2&#176;F)", "British thermal unit (60&#176;C)", "British thermal unit (Gas ins. act reg.)", "British thermal unit (ISO/TC 12)", "British thermal unit (IST)", "British thermal unit (mean)", "British thermal unit (thermochem.)", "British thermal unit (UK gas)", "calorie (15&#176;C)", "calorie (20&#176;C)", "calorie (4&#176;C)", "calorie (IST)", "calorie (mean)", "calorie (thermochem.)", "Celsius heat unit (15&#176;C)", "Celsius heat unit", "electronvolt", "erg", "foot-pound-force (duty)", "foot-poundal", "frigorie", "hartree (u.a. of energy)", "joule (int.)", "joule", "kilocalorie (therm.)", "kilogram-force-metre", "kiloton (TNT)", "kilowatt-hour", "litre-atmosphere", "megaton (TNT)", "pound centigrade unit (15&#176;C)", "prout", "Q unit", "quad (quadrillion, Btu)", "rydberg", "therm (EEG)", "therm (US)", "thermie (15&#176;C)", "ton coal equiv.", "ton oil equiv."])),
        ],
        compute: { inputs in
            guard let from = calcNumber(inputs, "from"), from >= 0,
                  let fromU = inputs["from_unit"],
                  let fi = ["barrel oil equiv.", "billion electronvolt (GeV)", "British thermal unit (39.2&#176;F)", "British thermal unit (60&#176;C)", "British thermal unit (Gas ins. act reg.)", "British thermal unit (ISO/TC 12)", "British thermal unit (IST)", "British thermal unit (mean)", "British thermal unit (thermochem.)", "British thermal unit (UK gas)", "calorie (15&#176;C)", "calorie (20&#176;C)", "calorie (4&#176;C)", "calorie (IST)", "calorie (mean)", "calorie (thermochem.)", "Celsius heat unit (15&#176;C)", "Celsius heat unit", "electronvolt", "erg", "foot-pound-force (duty)", "foot-poundal", "frigorie", "hartree (u.a. of energy)", "joule (int.)", "joule", "kilocalorie (therm.)", "kilogram-force-metre", "kiloton (TNT)", "kilowatt-hour", "litre-atmosphere", "megaton (TNT)", "pound centigrade unit (15&#176;C)", "prout", "Q unit", "quad (quadrillion, Btu)", "rydberg", "therm (EEG)", "therm (US)", "thermie (15&#176;C)", "ton coal equiv.", "ton oil equiv."].firstIndex(of: fromU),
                  let toU = inputs["to_unit"],
                  let ti = ["barrel oil equiv.", "billion electronvolt (GeV)", "British thermal unit (39.2&#176;F)", "British thermal unit (60&#176;C)", "British thermal unit (Gas ins. act reg.)", "British thermal unit (ISO/TC 12)", "British thermal unit (IST)", "British thermal unit (mean)", "British thermal unit (thermochem.)", "British thermal unit (UK gas)", "calorie (15&#176;C)", "calorie (20&#176;C)", "calorie (4&#176;C)", "calorie (IST)", "calorie (mean)", "calorie (thermochem.)", "Celsius heat unit (15&#176;C)", "Celsius heat unit", "electronvolt", "erg", "foot-pound-force (duty)", "foot-poundal", "frigorie", "hartree (u.a. of energy)", "joule (int.)", "joule", "kilocalorie (therm.)", "kilogram-force-metre", "kiloton (TNT)", "kilowatt-hour", "litre-atmosphere", "megaton (TNT)", "pound centigrade unit (15&#176;C)", "prout", "Q unit", "quad (quadrillion, Btu)", "rydberg", "therm (EEG)", "therm (US)", "thermie (15&#176;C)", "ton coal equiv.", "ton oil equiv."].firstIndex(of: toU) else { return nil }
            let fromMult = [6120000000.0, 1.60217733e-10, 1059.67, 1054.678, 1054.615, 1055.06, 1055.05585262, 1055.87, 1054.35, 1054.76, 4.1855, 4.1819, 4.2045, 4.18674, 4.19002, 4.184, 1899.1, 1899.18, 1.60217733e-19, 1e-07, 1.355817948, 0.04214011009, -4185.5, 4.3597482e-18, 1.000165, 1.0, 4184.0, 9.80665, 4180000000000000000.0, 3600000.0, 101.625, 4180000000000000000000.0, 1899.1, 2.9638e-14, 1055000000000000000000.0, 1055055853000000000.0, 2.1798741e-18, 105505585.3, 105480400.0, 4185500.0, 292900000.0, 418700000.0][fi], fromAdd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][fi]
            let toMult = [6120000000.0, 1.60217733e-10, 1059.67, 1054.678, 1054.615, 1055.06, 1055.05585262, 1055.87, 1054.35, 1054.76, 4.1855, 4.1819, 4.2045, 4.18674, 4.19002, 4.184, 1899.1, 1899.18, 1.60217733e-19, 1e-07, 1.355817948, 0.04214011009, -4185.5, 4.3597482e-18, 1.000165, 1.0, 4184.0, 9.80665, 4180000000000000000.0, 3600000.0, 101.625, 4180000000000000000000.0, 1899.1, 2.9638e-14, 1055000000000000000000.0, 1055055853000000000.0, 2.1798741e-18, 105505585.3, 105480400.0, 4185500.0, 292900000.0, 418700000.0][ti], toAdd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][ti]
            guard toMult != 0 else { return nil }
            let tovalue = ((from * fromMult + fromAdd) - toAdd) / toMult
            return [WatchCalcRow("Converted", "\(calcFixed(tovalue, 2)) \(toU)")]
        }
    )
}
