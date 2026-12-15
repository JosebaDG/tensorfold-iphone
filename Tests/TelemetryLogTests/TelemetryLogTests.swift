import XCTest
@testable import TelemetryLog

final class TelemetryLogTests: XCTestCase {
    func testAutochatDoesNotPrimeBeforeTheReply() {
        XCTAssertFalse(TelemetryLog.primeBeforeReply(autochat: true))
        XCTAssertTrue(TelemetryLog.primeBeforeReply(autochat: false))
    }

    func testOffUnlessTheArgumentIsPresent() {
        XCTAssertFalse(TelemetryLog.enabled(arguments: ["TensorFold"]))
        XCTAssertTrue(TelemetryLog.enabled(arguments: ["TensorFold", "-tfTelemetry"]))
    }

    func testFileNameIsTheDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 23))!
        XCTAssertEqual(TelemetryLog.fileName(for: date, timeZone: calendar.timeZone), "2026-12-15.jsonl")
    }

    func testLineOmitsTokPerSecUnlessGenerating() {
        let idle = TelemetrySample(
            date: "2026-12-15T12:00:00Z", event: "idle",
            footprintBytes: 100, availableBytes: 200, thermal: 0,
            decodeTokPerSec: 11.7, cacheMB: 3584, contextTokens: 8192
        )
        let idleLine = TelemetryLog.line(idle)
        XCTAssertFalse(idleLine.contains("decodeTokPerSec"))
        XCTAssertTrue(idleLine.contains("\"event\":\"idle\""))
        XCTAssertTrue(idleLine.contains("\"cacheMB\":3584"))
        XCTAssertTrue(idleLine.contains("\"contextTokens\":8192"))
        XCTAssertTrue(idleLine.contains("\"footprintBytes\":100"))
        XCTAssertTrue(idleLine.contains("\"availableBytes\":200"))

        let generating = TelemetrySample(
            date: idle.date, event: "generation",
            footprintBytes: 4_000_000_000, availableBytes: 1_500_000_000, thermal: 1,
            decodeTokPerSec: 11.7, cacheMB: 3584, contextTokens: 8192
        )
        let line = TelemetryLog.line(generating)
        XCTAssertTrue(line.contains("\"event\":\"generation\""))
        XCTAssertTrue(line.contains("\"decodeTokPerSec\":11.70"))
        XCTAssertTrue(line.contains("\"thermal\":1"))
    }

    func testSummaryReadsPeakAndMinimum() {
        let jsonl = """
        {"footprintBytes":1000,"availableBytes":5000}
        {"footprintBytes":4325,"availableBytes":800}
        {"footprintBytes":2000,"availableBytes":900}
        """
        let summary = TelemetryLog.summary(jsonl: jsonl)
        XCTAssertEqual(summary.count, 3)
        XCTAssertEqual(summary.peakFootprintBytes, 4325)
        XCTAssertEqual(summary.minAvailableBytes, 800)
        XCTAssertEqual(TelemetryLog.summary(jsonl: "").count, 0)
    }
}
