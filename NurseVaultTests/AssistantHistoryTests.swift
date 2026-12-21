import NurseVaultLLM
import XCTest
@testable import NurseVault

/// C-13 history window: budget-based (up to 6 messages / 3 turns, 1,200
/// chars each, 3,200 total) instead of the old flat 3×800 cap. The
/// window must keep the exchanges the user is following up on without
/// crowding out grounded excerpts on a 4K-token context.
final class AssistantHistoryTests: XCTestCase {

    private func user(_ text: String) -> AssistantChatItem {
        AssistantChatItem(role: .user, text: text)
    }

    private func assistant(_ text: String) -> AssistantChatItem {
        AssistantChatItem(role: .assistant, text: text)
    }

    func testEmptyAndCurrentOnlyProduceNoHistory() {
        XCTAssertTrue(AssistantChatView.historyMessages(from: []).isEmpty)
        XCTAssertTrue(AssistantChatView.historyMessages(from: [user("digoxin?")]).isEmpty)
    }

    func testExcludesCurrentQuestionAndKeepsOrder() {
        let history = AssistantChatView.historyMessages(from: [
            user("What is digoxin used for?"),
            assistant("Digoxin is a cardiac glycoside."),
            user("And in renal impairment?"),
        ])
        XCTAssertEqual(history.map(\.role), ["user", "assistant"])
        XCTAssertEqual(history.map(\.content), [
            "What is digoxin used for?",
            "Digoxin is a cardiac glycoside.",
        ])
    }

    func testKeepsThreeTurnsNotJustThreeMessages() {
        var items: [AssistantChatItem] = []
        for i in 1...4 {
            items.append(user("question \(i)"))
            items.append(assistant("answer \(i)"))
        }
        items.append(user("follow-up"))
        let history = AssistantChatView.historyMessages(from: items)
        // 6 messages = 3 full turns (exchanges 2–4), not the old 3 messages.
        XCTAssertEqual(history.count, 6)
        XCTAssertEqual(history.first?.content, "question 2")
        XCTAssertEqual(history.last?.content, "answer 4")
    }

    func testTotalCharBudgetStopsNewestFirst() {
        // Each message 1,200 chars: only two fit in the 3,200 budget.
        let long = String(repeating: "x", count: 1_200)
        let history = AssistantChatView.historyMessages(from: [
            user(long), assistant(long), user(long), assistant(long), user("new"),
        ])
        XCTAssertEqual(history.count, 2)
        XCTAssertEqual(history.map(\.role), ["user", "assistant"])
        XCTAssertLessThanOrEqual(history.reduce(0) { $0 + $1.content.count }, 3_200)
    }

    func testPerMessageTruncationAt1200() {
        let history = AssistantChatView.historyMessages(from: [
            user(String(repeating: "y", count: 2_000)),
            assistant("ok"),
            user("new"),
        ])
        XCTAssertEqual(history.first?.content.count, 1_200)
    }

    func testEmptyMessagesAreSkipped() {
        let history = AssistantChatView.historyMessages(from: [
            user("first"),
            assistant(""), // in-flight placeholder
            user("second"),
        ])
        XCTAssertEqual(history.map(\.content), ["first"])
    }
}
