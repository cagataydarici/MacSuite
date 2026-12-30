import XCTest
@testable import MacSuiteCore

final class MaintenanceTests: XCTestCase {
    func testParsersHandleSpotlightAndSnapshots() {
        XCTAssertEqual(MaintenanceEngine.parseSpotlightStatus("/:\n Indexing enabled.\n"), true)
        XCTAssertEqual(MaintenanceEngine.parseSpotlightStatus("/:\n Indexing disabled.\n"), false)
        XCTAssertNil(MaintenanceEngine.parseSpotlightStatus("unexpected output"))
        XCTAssertNil(MaintenanceEngine.parseSpotlightStatus(nil))

        let output = """
        Snapshots for disk /:
        com.apple.TimeMachine.2026-12-29-210000.local
        com.apple.TimeMachine.2026-12-30-090000.local
        com.apple.TimeMachine.2026-12-29-210000.local
        """
        let names = MaintenanceEngine.parseLocalSnapshots(output)
        XCTAssertEqual(names.count, 2)
        XCTAssertTrue(names.contains("2026-12-29-210000.local"))
        XCTAssertTrue(names.contains("2026-12-30-090000.local"))
        XCTAssertTrue(MaintenanceEngine.parseLocalSnapshots(nil).isEmpty)
    }

    func testReportUsesRealChecksAndNeverDeletes() {
        var calls: [[String]] = []
        let engine = MaintenanceEngine(runner: { args in
            calls.append(args)
            if args.first?.hasSuffix("mdutil") == true { return "/:\n Indexing enabled.\n" }
            if args.first?.hasSuffix("tmutil") == true { return "com.apple.TimeMachine.2026-12-30-090000.local\n" }
            return nil
        })
        let report = engine.report()
        XCTAssertEqual(report.checks.count, 4)
        XCTAssertEqual(report.checks.first { $0.id == "spotlight" }?.status, .ok)
        XCTAssertEqual(report.checks.first { $0.id == "snapshots" }?.status, .notice)
        XCTAssertEqual(report.checks.first { $0.id == "dns" }?.status, .unavailable)
        XCTAssertNotNil(report.checks.first { $0.id == "dns" }?.commandHint)
        XCTAssertEqual(report.checks.first { $0.id == "disk" }?.status, .unavailable)
        XCTAssertEqual(calls.count, 2)
        XCTAssertTrue(calls.allSatisfy { $0.first == "/usr/bin/mdutil" || $0.first == "/usr/bin/tmutil" })
    }
}
