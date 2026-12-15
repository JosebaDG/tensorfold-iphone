import XCTest
@testable import BenchmarkPlan

final class BenchmarkPlanTests: XCTestCase {
    func testMissingFlagLeavesTheAppAlone() {
        let plan = BenchmarkPlan.parse(arguments: ["TensorFold"])
        XCTAssertFalse(plan.enabled)
        XCTAssertTrue(plan.combos.isEmpty)
        XCTAssertTrue(plan.followUpContexts.isEmpty)

        let cachesOnly = BenchmarkPlan.parse(arguments: ["TensorFold", "-tfBenchCaches", "2560"])
        XCTAssertFalse(cachesOnly.enabled)

        let explicitOff = BenchmarkPlan.parse(arguments: ["TensorFold", "-tfBenchmark", "NO"])
        XCTAssertFalse(explicitOff.enabled)
    }

    func testBareFlagUsesTheDefaultList() {
        let plan = BenchmarkPlan.parse(arguments: ["TensorFold", "-tfBenchmark", "-tfBenchFast", "1"])
        XCTAssertTrue(plan.enabled)
        XCTAssertEqual(plan.tokens, 200)
        XCTAssertEqual(plan.followUpContexts, [8192, 16384])
        XCTAssertEqual(plan.combos.map(\.cacheMB), [2560, 3584, 4096, 4608, 5120])
        XCTAssertTrue(plan.combos.allSatisfy { $0.contextTokens == 4096 && $0.fast && $0.modeName == "rápido" })
        XCTAssertEqual(plan.combos.first?.id, "2560:4096:1")
    }

    func testArgumentDomainMatchesLaunchArguments() {
        let plan = BenchmarkPlan.parse(
            arguments: ["TensorFold"],
            argumentDomain: [
                "tfBenchmark": true,
                "tfBenchCaches": "2560, 3584",
                "tfBenchContexts": "8192",
                "tfBenchFast": "0",
                "tfBenchTokens": 32,
                "tfBenchSkip": "2560:8192",
                "tfBenchSHA": "abc",
                "tfBenchPin": "dfc9e456c",
                "tfBenchRun": "run-1",
                "tfBenchReset": "YES",
            ]
        )
        XCTAssertTrue(plan.enabled)
        XCTAssertTrue(plan.reset)
        XCTAssertEqual(plan.runID, "run-1")
        XCTAssertEqual(plan.sha, "abc")
        XCTAssertEqual(plan.pin, "dfc9e456c")
        XCTAssertEqual(plan.tokens, 32)
        XCTAssertTrue(plan.followUpContexts.isEmpty)
        XCTAssertEqual(plan.combos, [
            BenchCombo(cacheMB: 2560, contextTokens: 8192, fast: false),
            BenchCombo(cacheMB: 3584, contextTokens: 8192, fast: false),
        ])
        XCTAssertTrue(plan.skips(plan.combos[0]))
        XCTAssertFalse(plan.skips(plan.combos[1]))
    }

    func testExplicitListsDoNotAddTheLongWindows() {
        let plan = BenchmarkPlan.parse(arguments: [
            "TensorFold", "-tfBenchmark",
            "-tfBenchCaches", "4096,4608",
            "-tfBenchContexts", "4096",
            "-tfBenchSkip", "4096:4096:1,no-es-una",
            "-tfBenchTokens", "0",
        ])
        XCTAssertEqual(plan.combos.map(\.id), ["4096:4096:1", "4608:4096:1"])
        XCTAssertTrue(plan.followUpContexts.isEmpty)
        XCTAssertEqual(plan.tokens, 200)
        XCTAssertTrue(plan.skips(plan.combos[0]))
        XCTAssertFalse(plan.skips(plan.combos[1]))
        XCTAssertTrue(plan.combos[0].matches(skipToken: "4096:4096"))
        XCTAssertFalse(plan.combos[0].matches(skipToken: "4096:4096:0"))
    }

    func testBestCachePrefersSpeedThenSmallerPeakThenSmallerCache() {
        let scores = [
            BenchScore(cacheMB: 5120, decodeTokS: 10, peakBytes: 100),
            BenchScore(cacheMB: 4096, decodeTokS: 12, peakBytes: 900),
            BenchScore(cacheMB: 3584, decodeTokS: 12, peakBytes: 800),
            BenchScore(cacheMB: 2560, decodeTokS: 12, peakBytes: 800),
        ]
        XCTAssertEqual(BenchmarkPlan.bestCache(scores), 2560)
        XCTAssertNil(BenchmarkPlan.bestCache([]))
    }

    func testJSONLResumeIgnoresOtherRuns() {
        let jsonl = """
        {"run":"a","combo":"2560:4096:1","status":"start"}
        {"run":"a","combo":"2560:4096:1","status":"ok","cacheMB":2560,"decodeTokS":11.5,"peakBytes":1000}
        {"run":"a","combo":"3584:4096:1","status":"start"}
        {"run":"b","combo":"4096:4096:1","status":"ok","cacheMB":4096,"decodeTokS":99,"peakBytes":1}
        {"run":"a","status":"done"}
        """
        XCTAssertEqual(BenchmarkPlan.settledComboIDs(jsonl: jsonl, runID: "a"), ["2560:4096:1"])
        XCTAssertEqual(BenchmarkPlan.unfinishedComboID(jsonl: jsonl, runID: "a"), nil)
        let open = """
        {"run":"a","combo":"2560:4096:1","status":"ok","decodeTokS":1,"cacheMB":2560,"peakMB":2}
        {"run":"a","combo":"5120:4096:1","status":"start"}
        """
        XCTAssertEqual(BenchmarkPlan.unfinishedComboID(jsonl: open, runID: "a"), "5120:4096:1")
        let scores = BenchmarkPlan.scores(jsonl: jsonl, comboIDs: ["2560:4096:1", "4096:4096:1"], runID: "a")
        XCTAssertEqual(scores, [BenchScore(cacheMB: 2560, decodeTokS: 11.5, peakBytes: 1000)])
    }
}
