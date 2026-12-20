import XCTest
import NurseVaultCore

/// The scene-assessment engine is the safety-critical router of the "I Need
/// Help" tab: pure, deterministic, and conservative — any doubt defaults to
/// the cardiac-arrest pathway. These tests pin every branch, including an
/// exhaustive walk of the whole answer space.
final class SceneAssessmentTests: XCTestCase {

    // MARK: Helpers

    private func step(_ answers: SceneAssessmentAnswers) -> SceneStep? {
        SceneAssessment.nextStep(answers: answers)
    }

    private func questionID(_ answers: SceneAssessmentAnswers) -> String? {
        if case .question(let q)? = step(answers) { return q.id }
        return nil
    }

    private func result(_ answers: SceneAssessmentAnswers) -> SceneTriageResult? {
        if case .result(let r)? = step(answers) { return r }
        return nil
    }

    /// Walks every branch of the tree, collecting all reachable results.
    private func collectResults(
        from answers: SceneAssessmentAnswers,
        depth: Int = 0
    ) -> [SceneTriageResult] {
        precondition(depth < 8, "assessment tree must terminate")
        guard let step = step(answers) else { return [] }
        switch step {
        case .result(let result):
            return [result]
        case .question(let question):
            var collected: [SceneTriageResult] = []
            for choice in question.choices {
                var next = answers
                next.apply(choice.mutation)
                collected.append(contentsOf: collectResults(from: next, depth: depth + 1))
            }
            return collected
        }
    }

    // MARK: Question order

    func testFirstStepIsTheAgeQuestion() {
        XCTAssertEqual(questionID(SceneAssessmentAnswers()), "age-group")
    }

    func testAdultPathAsksResponsiveThenBreathingThenComplaint() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        XCTAssertEqual(questionID(answers), "responsive")
        answers.apply(.responsive(.no))
        XCTAssertEqual(questionID(answers), "breathing")
        answers.apply(.breathingNormally(.yes))
        XCTAssertNotNil(result(answers), "unresponsive-but-breathing resolves without a complaint question")

        answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.yes))
        XCTAssertEqual(questionID(answers), "complaint")
    }

    func testNewbornBranchSkipsResponsiveAndComplaint() {
        var answers = SceneAssessmentAnswers(ageGroup: .newborn)
        XCTAssertEqual(questionID(answers), "newborn-breathing")
        answers.apply(.breathingNormally(.yes))
        XCTAssertNotNil(result(answers))
    }

    // MARK: Cardiac-arrest defaults (the conservative core)

    func testCantTellResponsiveDefaultsToAdultArrestPathway() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.cantTell))
        let result = try? XCTUnwrap(result(answers))
        XCTAssertEqual(result?.algorithmID, "acls-adult")
        XCTAssertEqual(result?.urgency, .startNow)
    }

    func testAdultNotBreathingRoutesToACLSCardiacArrest() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.no))
        answers.apply(.breathingNormally(.no))
        let result = try? XCTUnwrap(result(answers))
        XCTAssertEqual(result?.algorithmID, "acls-adult")
        XCTAssertEqual(result?.urgency, .startNow)
        XCTAssertFalse(result?.immediateActions.isEmpty ?? true)
    }

    func testBreathingCantTellIsTreatedAsArrest() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.no))
        answers.apply(.breathingNormally(.cantTell))
        XCTAssertEqual(result(answers)?.algorithmID, "acls-adult")
    }

    func testChildArrestRoutesToPALS() {
        var answers = SceneAssessmentAnswers(ageGroup: .child)
        answers.apply(.responsive(.no))
        answers.apply(.breathingNormally(.no))
        XCTAssertEqual(result(answers)?.algorithmID, "pals-pediatric")
        XCTAssertEqual(result(answers)?.urgency, .startNow)
    }

    func testUnresponsiveButBreathingEscalatesWithoutAlgorithm() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.no))
        answers.apply(.breathingNormally(.yes))
        let result = try? XCTUnwrap(result(answers))
        XCTAssertEqual(result?.urgency, .activateResponse)
        XCTAssertNil(result?.algorithmID)
    }

    // MARK: Newborn branches

    func testNewbornNotBreathingRoutesToNRP() {
        var answers = SceneAssessmentAnswers(ageGroup: .newborn)
        answers.apply(.breathingNormally(.no))
        let result = try? XCTUnwrap(result(answers))
        XCTAssertEqual(result?.algorithmID, "nrp-neonatal")
        XCTAssertEqual(result?.urgency, .startNow)
    }

    func testNewbornBreathingWellIsMonitorWithQuickReference() {
        var answers = SceneAssessmentAnswers(ageGroup: .newborn)
        answers.apply(.breathingNormally(.yes))
        let result = try? XCTUnwrap(result(answers))
        XCTAssertEqual(result?.urgency, .monitor)
        XCTAssertEqual(result?.algorithmID, "peds-quick-reference")
    }

    // MARK: Complaint mapping (table-driven)

    func testComplaintRoutingTable() {
        let expectations: [(PatientAgeGroup, PresentingComplaint, String?)] = [
            (.adult, .troubleBreathing, "respiratory-distress"),
            (.child, .troubleBreathing, "peds-respiratory-distress"),
            (.adult, .slowHeartRate, "bradycardia"),
            (.child, .slowHeartRate, "peds-bradycardia"),
            (.adult, .fastHeartRate, "tachycardia"),
            (.child, .fastHeartRate, "peds-tachycardia"),
            (.adult, .strokeSigns, "acute-stroke"),
            (.child, .strokeSigns, nil),
            (.adult, .seizure, nil),
            (.child, .seizure, "peds-status-epilepticus"),
            (.adult, .infectionSigns, "sepsis"),
            (.child, .infectionSigns, nil),
            (.adult, .shockSigns, nil),
            (.child, .shockSigns, "peds-shock"),
            (.adult, .other, nil),
            (.child, .other, nil)
        ]
        for (ageGroup, complaint, expectedID) in expectations {
            var answers = SceneAssessmentAnswers(ageGroup: ageGroup)
            answers.apply(.responsive(.yes))
            answers.apply(.complaint(complaint))
            let result = try? XCTUnwrap(result(answers), "\(ageGroup) + \(complaint) must resolve")
            XCTAssertEqual(result?.algorithmID, expectedID,
                           "\(ageGroup) + \(complaint) → expected '\(expectedID ?? "nil")'")
            XCTAssertEqual(result?.urgency, .activateResponse)
        }
    }

    // MARK: Exhaustive walk — every reachable result is well-formed

    func testExhaustiveWalkResolvesAndIsWellFormed() {
        let results = collectResults(from: SceneAssessmentAnswers())
        // Reachable leaves: adult/child = 8 complaints + 3 breathing answers +
        // 1 cant-tell-responsive = 12 each; newborn = 2. Total 26.
        XCTAssertEqual(results.count, 26, "the walk should reach every branch")
        // The point of routing into the Code Blue corpus: every built-in
        // algorithm must be reachable from the wizard.
        let reachable = Set(results.compactMap { $0.algorithmID })
        for algorithm in CodeBlueContent.allAlgorithms {
            XCTAssertTrue(reachable.contains(algorithm.id),
                          "built-in algorithm '\(algorithm.id)' is unreachable from the wizard")
        }
        for result in results {
            XCTAssertFalse(result.headline.isEmpty)
            XCTAssertFalse(result.why.isEmpty)
            XCTAssertFalse(result.immediateActions.isEmpty)
            for action in result.immediateActions {
                XCTAssertFalse(action.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            XCTAssertFalse(result.assistantPrompt.isEmpty,
                           "every result must offer the AI walkthrough")
            XCTAssertTrue(result.assistantPrompt.contains(result.headline))
            if let algorithmID = result.algorithmID {
                XCTAssertNotNil(CodeBlueContent.allAlgorithms.first { $0.id == algorithmID },
                                "result routes to unknown algorithm '\(algorithmID)'")
            }
        }
    }

    func testExhaustiveWalkTerminatesWithinFourQuestions() {
        // Depth-bounded walk: no answer sequence may require more than four
        // questions (age → responsive → breathing|complaint → done).
        func walk(_ answers: SceneAssessmentAnswers, depth: Int) {
            if depth > 4 {
                XCTFail("assessment did not resolve within 4 questions: \(answers.summary)")
                return
            }
            guard let step = step(answers) else { return }
            switch step {
            case .result: return
            case .question(let question):
                for choice in question.choices {
                    var next = answers
                    next.apply(choice.mutation)
                    walk(next, depth: depth + 1)
                }
            }
        }
        walk(SceneAssessmentAnswers(), depth: 0)
    }

    // MARK: Answers plumbing

    func testSummaryReflectsAnswers() {
        var answers = SceneAssessmentAnswers()
        XCTAssertEqual(answers.summary, "no answers yet")
        answers.apply(.ageGroup(.child))
        answers.apply(.responsive(.no))
        answers.apply(.breathingNormally(.cantTell))
        XCTAssertTrue(answers.summary.contains("child/infant patient"))
        XCTAssertTrue(answers.summary.contains("responsive: no"))
        XCTAssertTrue(answers.summary.contains("breathing normally: not sure"))
    }

    func testApplyOverwritesPreviousAnswerOfSameKind() {
        var answers = SceneAssessmentAnswers(ageGroup: .adult)
        answers.apply(.responsive(.yes))
        answers.apply(.responsive(.no))
        XCTAssertEqual(answers.responsive, .no)
    }

    func testUrgencyOrdering() {
        XCTAssertTrue(SceneUrgency.startNow < SceneUrgency.activateResponse)
        XCTAssertTrue(SceneUrgency.activateResponse < SceneUrgency.monitor)
    }
}
