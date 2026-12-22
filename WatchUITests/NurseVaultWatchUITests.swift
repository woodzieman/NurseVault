import XCTest
import CoreGraphics

/// UI tests for the watch app's reference-consumption surfaces: home rows →
/// bundled drug reference → entry detail → dismiss (back). Everything here
/// is self-contained — the bundled `drugs.index`/`merck.index` datasets, no
/// CloudKit or iPhone sync needed.
///
/// Note on typing: `typeText` on watchOS-simulator text fields fails with
/// "Neither element nor any descendant has keyboard focus" (synthetic
/// keyboard events don't reach watch fields), so this suite drives the
/// browse/tap surfaces instead of typed search queries. Search typing is
/// covered on the iOS side.
///
/// `@MainActor`: XCTest's UI APIs are main-actor-isolated; the class
/// annotation keeps the test bodies warning-free while the base-class
/// `setUpWithError` override keeps its non-isolated signature.
@MainActor final class NurseVaultWatchUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Each test (re)creates the app object: XCUIAutomation's APIs are
    /// main-actor-isolated, and the base-class `setUpWithError` can't be.
    private func attachApp() {
        app = XCUIApplication(bundleIdentifier: "com.josephwoods.nursevault.watchkitapp")
    }

    /// Scrolls the list down by one safe step (~45% of the viewport).
    /// A full-screen `swipeUp` flings the short card list top-to-bottom in
    /// a single gesture; because the swipe distance exceeds the viewport,
    /// the middle rows never appear in a collected frame and are skipped
    /// entirely. Steps at or below the viewport height guarantee overlap
    /// between consecutive frames, so no row can hide in a gap.
    private func scrollDownStep() {
        let list = app.collectionViews.firstMatch
        guard list.waitForExistence(timeout: 5) else { return }
        // Ultra-slow press-and-drag from the gap below the last visible
        // card: fast flicks give the list momentum and fling it to the
        // bottom (skipping the middle rows); short fast holds can read as
        // a tap on a row. 1 s over ~35% of the height scrolls one card
        // with no momentum and no tap ambiguity.
        let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.90))
        let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        start.press(forDuration: 1.0, thenDragTo: end)
        sleep(1)
    }

    /// Waits until the visible cell set stops changing. SwiftUI keeps
    /// laying the list out for a while after a first launch; scanning
    /// mid-animation sees compressed frames that skip rows (a 248 pt
    /// viewport cannot stably show five 56-86 pt cards).
    @discardableResult
    private func waitForSettledList(maxSeconds: Int = 20) -> Bool {
        var previous: [String] = []
        for _ in 0..<maxSeconds {
            let labels = app.cells.allElementsBoundByIndex.map { $0.label }
            if !labels.isEmpty && labels == previous { return true }
            previous = labels
            sleep(1)
        }
        return false
    }

    /// Finds a home list row by label. The home is a lazily-rendered
    /// CollectionView, so wait for the first cell before searching (cold
    /// starts can take seconds to render rows — querying an empty hierarchy
    /// just burns timeouts), then page down one swipe at a time, rechecking
    /// cells/buttons/static texts after each scroll.
    private func findRow(_ label: String) -> XCUIElement? {
        // 60 s: the first launch after a fresh install renders the list
        // much slower than subsequent launches.
        guard app.cells.firstMatch.waitForExistence(timeout: 60) else { return nil }
        // Start from the top so the first scan position is deterministic.
        for _ in 0..<3 { app.swipeDown() }
        sleep(1)
        waitForSettledList()
        var previous: [String] = []
        // 14 patient steps: on a first launch the list renders slowly and
        // the middle rows can take ~30-60 s to appear; a fast scan runs
        // out of positions before they do.
        for attempt in 0..<14 {
            if attempt > 0 {
                scrollDownStep()
                sleep(1)
            }
            let cells = app.cells.allElementsBoundByIndex
            let labels = cells.map { $0.label }
            if attempt > 0 && labels == previous {
                // Stuck at a scroll edge (a flick can fling the list to the
                // bottom and skip rows): reset to the top and rescan.
                for _ in 0..<3 { app.swipeDown() }
                sleep(1)
                continue
            }
            previous = labels
            // Collect labels the way the home-rows test does (proven on the
            // simulator): NSPredicate `matching` queries proved unreliable
            // for these CollectionView cells, plain label inspection is not.
            // Buttons are queried first because on watchOS a tap on the
            // containing Cell has been observed not to activate the
            // NavigationLink, while the inner button does.
            for query in [app.buttons, app.cells, app.staticTexts] {
                let elements = query.allElementsBoundByIndex
                if let hit = elements.first(where: {
                    $0.label.localizedCaseInsensitiveContains(label)
                }) {
                    return hit
                }
            }
        }
        return nil
    }

    /// After pushing a detail, waits for a navigation bar whose title is
    /// neither empty nor the list's own title. On watchOS the bar's title
    /// lives in a child StaticText — the bar's own `label` is empty and its
    /// `identifier` carries the route name — so all three are candidates.
    private func waitForDetailBar(excluding excluded: [String]) -> String? {
        for _ in 0..<10 {
            for bar in app.navigationBars.allElementsBoundByIndex {
                let candidates = [bar.label, bar.identifier]
                    + bar.staticTexts.allElementsBoundByIndex.map { $0.label }
                if let other = candidates.first(where: {
                    !$0.isEmpty && !excluded.contains($0) && $0 != "Back"
                }) {
                    return other
                }
            }
            sleep(1)
        }
        return nil
    }

    /// Home → Drug Reference → first bundled entry → detail → swipe-back.
    /// The full consumption loop, no sync involved.
    func test01_drugReferenceOpenEntryAndDismiss() throws {
        attachApp()
        app.terminate()
        app.launch()
        // First launch on a fresh simulator can be slow (and a system
        // alert or the async library reload can land mid-search); give the
        // home a moment to settle before looking for rows.
        _ = app.navigationBars["Nurse Vault"].waitForExistence(timeout: 20)
        sleep(2)
        // The home list rebuilds once the async library reload lands; a
        // row lookup or tap that races the rebuild can miss or no-op, so
        // retry find+tap until the list actually opens.
        var opened = false
        for _ in 0..<3 {
            if let row = findRow("Drug Reference") {
                row.tap()
                if app.navigationBars["Drug Reference"].waitForExistence(timeout: 8) {
                    opened = true
                    break
                }
            }
            sleep(1)
        }
        XCTAssertTrue(opened, "Drug Reference screen did not open")
        waitForSettledList()

        // First page of the bundled index (sorted A→Z). Skip the search
        // field's cell and the "Show more" button; the first remaining
        // cell is an entry row. On a first launch the list layout can still
        // be settling when the rows first appear and a tap can land on
        // stale coordinates, so retry with a fresh cell.
        var detailBar: String?
        for attempt in 0..<3 {
            if attempt > 0 { sleep(1) }
            // Prefer the row's Button element: on watchOS a tap on the
            // containing Cell has been observed not to activate the
            // NavigationLink, while the inner button does.
            for query in [app.buttons, app.cells] {
                let entry = query.allElementsBoundByIndex.first(where: { element in
                    let l = element.label
                    return !l.isEmpty
                        && l != "Drug name, brand, or class"
                        && l != "Back"
                        && !l.hasPrefix("Show")
                })
                guard let entry else { continue }
                entry.tap()
                detailBar = waitForDetailBar(
                    excluding: ["Drug Reference", "Nurse Vault"])
                if detailBar != nil { break }
            }
            if detailBar != nil { break }
        }
        XCTAssertNotNil(detailBar, "entry detail did not open")

        // Dismiss: swipe right pops back to the list.
        app.swipeRight()
        sleep(1)
        XCTAssertTrue(app.navigationBars["Drug Reference"].waitForExistence(timeout: 15),
                      "swipe-right did not dismiss the detail")
    }

    /// The global search surface opens with its field (typing itself is
    /// not testable on the watch simulator — see the file header).
    func test02_searchSurfaceOpens() throws {
        attachApp()
        app.terminate()
        app.launch()
        let row = findRow("Search")
        XCTAssertNotNil(row, "Search row not found on home")
        guard let row else { return }
        row.tap()
        sleep(1)
        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 20),
                      "Search screen did not open")
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 10),
                      "search field missing")
    }

    /// Home lists all five bundled reference destinations. Rows render
    /// lazily and the list is taller than the screen, so page down and
    /// collect every visible row label until all five are seen.
    func test03_homeShowsReferenceDestinations() throws {
        attachApp()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.navigationBars["Nurse Vault"].waitForExistence(timeout: 20),
                      "Watch home did not appear")
        guard app.cells.firstMatch.waitForExistence(timeout: 60) else {
            XCTFail("home list rendered no rows")
            return
        }
        waitForSettledList()
        let wanted = ["Drug Reference", "Merck Manual", "DSM-5-TR",
                      "Lab Reference", "Calculators"]
        var seen = Set<String>()
        func missing() -> [String] {
            wanted.filter { w in
                !seen.contains { $0.localizedCaseInsensitiveContains(w) }
            }
        }
        // Up to three passes: the home list rebuilds once the async
        // library reload lands, and a pass that races the rebuild can
        // miss rows that a later pass sees.
        for pass in 0..<3 {
            if pass > 0 {
                waitForSettledList()
            }
            for _ in 0..<8 {
                for cell in app.cells.allElementsBoundByIndex {
                    seen.insert(cell.label)
                }
                if missing().isEmpty { break }
                scrollDownStep()
            }
            if missing().isEmpty { break }
        }
        XCTAssertTrue(missing().isEmpty,
                      "missing home rows \(missing()); seen: \(seen.sorted())")
    }

    /// The second bundled dataset (Merck Manual) opens standalone.
    func test04_merckManualOpens() throws {
        attachApp()
        app.terminate()
        app.launch()
        // Same rebuild-race retry as test01: find+tap until the screen
        // actually opens.
        var opened = false
        for _ in 0..<3 {
            if let row = findRow("Merck Manual") {
                row.tap()
                if app.navigationBars["Merck Manual"].waitForExistence(timeout: 8) {
                    opened = true
                    break
                }
            }
            sleep(1)
        }
        XCTAssertTrue(opened, "Merck Manual screen did not open")
    }
}
