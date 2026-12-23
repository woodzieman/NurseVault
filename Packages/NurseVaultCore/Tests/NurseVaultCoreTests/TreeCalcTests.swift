import XCTest
@testable import NurseVaultCore

/// TreeCalc decision tools: one test per leaf path, walked
/// from the source branch tables (see handport_treecalc.py).
final class TreeCalcTests: XCTestCase {

    func testAnthraxScreeningPath0() {
        let rows = WatchCalculatorCatalog.anthraxScreening.compute(["b1": "Yes"])
        XCTAssertEqual(rows?.first?.value, "Consider health care facility referral for definitive testing and treatment")
    }

    func testAnthraxScreeningPath1() {
        let rows = WatchCalculatorCatalog.anthraxScreening.compute(["b1": "No", "b3": "Yes", "b4": "Yes"])
        XCTAssertEqual(rows?.first?.value, "Consider health care facility referral for definitive testing and treatment")
    }

    func testAnthraxScreeningPath2() {
        let rows = WatchCalculatorCatalog.anthraxScreening.compute(["b1": "No", "b3": "Yes", "b4": "No", "b5": "Yes"])
        XCTAssertEqual(rows?.first?.value, "Consider discharge home with prophylactic antibiotics / follow up instructions")
    }

    func testAnthraxScreeningPath3() {
        let rows = WatchCalculatorCatalog.anthraxScreening.compute(["b1": "No", "b3": "Yes", "b4": "No", "b5": "No"])
        XCTAssertEqual(rows?.first?.value, "Consider health care facility referral for definitive testing and treatment")
    }

    func testAnthraxScreeningPath4() {
        let rows = WatchCalculatorCatalog.anthraxScreening.compute(["b1": "No", "b3": "No"])
        XCTAssertEqual(rows?.first?.value, "Consider discharge home with prophylactic antibiotics / follow up instructions")
    }

    func testArterialBloodGasPath0() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": "<35", "b2": "<7.4"])
        XCTAssertEqual(rows?.first?.value, "Metabolic acidosis with reduced respiratory acid helping to compensate the low pH")
    }

    func testArterialBloodGasPath1() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": "<35", "b2": ">7.4"])
        XCTAssertEqual(rows?.first?.value, "Respiratory alkalosis with reduced respiratory acid causing the high pH")
    }

    func testArterialBloodGasPath2() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": "35-45", "b3": "<7.4"])
        XCTAssertEqual(rows?.first?.value, "Metabolic acidosis not compensated by respiratory change")
    }

    func testArterialBloodGasPath3() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": "35-45", "b3": "Normal"])
        XCTAssertEqual(rows?.first?.value, "Normal acid base balance")
    }

    func testArterialBloodGasPath4() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": "35-45", "b3": ">7.4"])
        XCTAssertEqual(rows?.first?.value, "Metabolic alkalosis not compensated by respiratory change")
    }

    func testArterialBloodGasPath5() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": ">45", "b4": "<7.4"])
        XCTAssertEqual(rows?.first?.value, "Respiratory acidosis")
    }

    func testArterialBloodGasPath6() {
        let rows = WatchCalculatorCatalog.arterialBloodGas.compute(["b1": ">45", "b4": ">7.4"])
        XCTAssertEqual(rows?.first?.value, "Metabolic alkalosis compensated by respiratory acid retention")
    }

    func testBarrettProgRiskPath0() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "<6 cm", "b2": "None"])
        XCTAssertEqual(rows?.first?.value, "2.4% Risk of progression")
    }

    func testBarrettProgRiskPath1() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "<6 cm", "b2": "Low grade"])
        XCTAssertEqual(rows?.first?.value, "5.3% Risk of progression")
    }

    func testBarrettProgRiskPath2() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "<6 cm", "b2": "High grade unifocal"])
        XCTAssertEqual(rows?.first?.value, "66.7% Risk of progression")
    }

    func testBarrettProgRiskPath3() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "≥6 cm", "b6": "None"])
        XCTAssertEqual(rows?.first?.value, "6.8% Risk of progression")
    }

    func testBarrettProgRiskPath4() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "≥6 cm", "b6": "Low grade"])
        XCTAssertEqual(rows?.first?.value, "35% Risk of progression")
    }

    func testBarrettProgRiskPath5() {
        let rows = WatchCalculatorCatalog.barrettProgRisk.compute(["b1": "≥6 cm", "b6": "High grade unifocal"])
        XCTAssertEqual(rows?.first?.value, "77.8% Risk of progression")
    }

    func testSmallPoxPath0() {
        let rows = WatchCalculatorCatalog.smallPox.compute(["b1": "Yes", "b3": "Yes"])
        XCTAssertEqual(rows?.first?.value, "* * * HIGH RISK OF SMALLPOX: REPORT IMMEDIATELY * * *")
    }

    func testSmallPoxPath1() {
        let rows = WatchCalculatorCatalog.smallPox.compute(["b1": "Yes", "b3": "No", "b5": "Yes"])
        XCTAssertEqual(rows?.first?.value, "* * * MODERATE RISK OF SMALLPOX: URGENT EVALUATION * * *")
    }

    func testSmallPoxPath2() {
        let rows = WatchCalculatorCatalog.smallPox.compute(["b1": "Yes", "b3": "No", "b5": "No", "b7": "4 or more Minor Criteria"])
        XCTAssertEqual(rows?.first?.value, "* * * MODERATE RISK OF SMALLPOX: URGENT EVALUATION * * *")
    }

    func testSmallPoxPath3() {
        let rows = WatchCalculatorCatalog.smallPox.compute(["b1": "Yes", "b3": "No", "b5": "No", "b7": "Less than 4 Minor Criteria"])
        XCTAssertEqual(rows?.first?.value, "Low risk of Smallpox: Manage as clinically indicated")
    }

    func testSmallPoxPath4() {
        let rows = WatchCalculatorCatalog.smallPox.compute(["b1": "No"])
        XCTAssertEqual(rows?.first?.value, "Low risk of Smallpox: Manage as clinically indicated")
    }
}
