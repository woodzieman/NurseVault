import XCTest
@testable import NurseVault

/// `modelDownloadStatusLine` (AssistantModelSetupView.swift) — the one
/// pure formatting helper in the model-setup surface. Pins the byte
/// conversion, the speed/ETA thresholds, and the sentinel handling:
/// callers pass a negative ETA before enough samples exist for an
/// estimate, and a non-positive rate before the smoothed speed warms
/// up — neither may leak into the status line.
final class AssistantModelSetupTests: XCTestCase {

    func testBytesOnly() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 536_870_912, rateBytesPerSec: 0, etaSeconds: -1),
            "0.50 GB received · resumes where it left off")
    }

    func testRateWithoutETA() {
        // 10,485,760 B/s = 10.0 MB/s; ETA sentinel stays hidden.
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 1_073_741_824, rateBytesPerSec: 10_485_760, etaSeconds: -1),
            "1.00 GB received · 10.0 MB/s · resumes where it left off")
    }

    func testETAInSeconds() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 0, rateBytesPerSec: 0, etaSeconds: 45),
            "0.00 GB received · ~45 s left · resumes where it left off")
    }

    func testETAInMinutesRoundsAndUsesWholeMinutes() {
        // 125 s → "~2 min left" (total/60, rounded to whole minutes).
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 0, rateBytesPerSec: 0, etaSeconds: 125),
            "0.00 GB received · ~2 min left · resumes where it left off")
    }

    func testETABoundary60SecondsShowsMinutes() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 0, rateBytesPerSec: 0, etaSeconds: 60),
            "0.00 GB received · ~1 min left · resumes where it left off")
    }

    func testETA59SecondsShowsSeconds() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 0, rateBytesPerSec: 0, etaSeconds: 59),
            "0.00 GB received · ~59 s left · resumes where it left off")
    }

    func testFullLine() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 2_147_483_648, rateBytesPerSec: 52_428_800, etaSeconds: 300),
            "2.00 GB received · 50.0 MB/s · ~5 min left · resumes where it left off")
    }

    func testNegativeRateHidden() {
        XCTAssertEqual(
            modelDownloadStatusLine(bytesReceived: 0, rateBytesPerSec: -5, etaSeconds: -1),
            "0.00 GB received · resumes where it left off")
    }
}
