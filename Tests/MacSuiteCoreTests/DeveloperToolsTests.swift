import XCTest
@testable import MacSuiteCore

final class DeveloperToolsTests: XCTestCase {
    private let fileManager = FileManager.default

    func testToolchainScannerUsesInjectedRunner() {
        let scanner = ToolchainScanner(runner: { path, args in
            if path.hasSuffix("swift") { return "Apple Swift version 6.2.4 (swiftlang-6.2.4)\nTarget: x86_64-apple-macosx" }
            if path.hasSuffix("node") { return "v22.11.0\n" }
            if path.hasSuffix("xcode-select") { return "/Applications/Xcode.app/Contents/Developer\n" }
            return nil
        })
        let entries = scanner.scan()
        XCTAssertEqual(entries.count, 14)
        let swift = entries.first { $0.id == "swift" }
        XCTAssertEqual(swift?.available, true)
        XCTAssertTrue(swift?.version.hasPrefix("Apple Swift version 6.2.4") ?? false)
        let node = entries.first { $0.id == "node" }
        XCTAssertEqual(node?.version, "v22.11.0")
        let xcode = entries.first { $0.id == "xcode" }
        XCTAssertEqual(xcode?.version, "/Applications/Xcode.app/Contents/Developer")
        XCTAssertEqual(entries.first { $0.id == "bun" }?.available, false)
    }

    func testPortScannerParsesLsofOutputAndProtectsSystemProcesses() {
        let output = """
        p1234
        cnode
        u501
        n127.0.0.1:3000
        p4321
        cControlCenter
        u0
        n*:7000
        p555
        cpython3
        u501
        n*:8080
        """
        let bindings = PortScanner.parseLsofOutput(output, ownPID: 9999)
        XCTAssertEqual(bindings.map(\.port), [3000, 7000, 8080])
        let node = bindings.first { $0.port == 3000 }
        XCTAssertEqual(node?.pid, 1234)
        XCTAssertEqual(node?.processName, "node")
        XCTAssertEqual(node?.isProtected, false)
        XCTAssertEqual(bindings.first { $0.port == 7000 }?.isProtected, true)
        XCTAssertEqual(bindings.first { $0.port == 8080 }?.isProtected, false)
        XCTAssertTrue(PortScanner.parseLsofOutput(nil).isEmpty)
    }

    func testProjectScannerFindsTargetsAndQuarantineRejectsUnsafePaths() throws {
        let root = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteProject-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: root.appendingPathComponent("app/node_modules/pkg"), withIntermediateDirectories: true)
        try fileManager.createDirectory(at: root.appendingPathComponent("src"), withIntermediateDirectories: true)
        try Data(repeating: 0x41, count: 2048).write(to: root.appendingPathComponent("app/node_modules/pkg/index.js"))
        try Data(repeating: 0x42, count: 1024).write(to: root.appendingPathComponent("src/main.swift"))
        defer { try? fileManager.removeItem(at: root) }

        let results = ProjectCleanupScanner().scan(roots: [root])
        XCTAssertEqual(results.count, 1)
        let candidates = results[0].candidates
        XCTAssertEqual(candidates.map(\.name), ["node_modules"])
        XCTAssertTrue(candidates[0].path.hasSuffix("app/node_modules"))

        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteProjectHome-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: home) }

        let fakeOutside = ProjectCleanupCandidate(id: "/tmp/x/node_modules", rootPath: "/tmp/x", path: "/tmp/x/node_modules", name: "node_modules", bytes: 10, modifiedAt: nil)
        let badName = ProjectCleanupCandidate(id: root.appendingPathComponent("src").path, rootPath: root.path, path: root.appendingPathComponent("src").path, name: "src", bytes: 10, modifiedAt: nil)
        let badOutcome = ProjectCleanupScanner.moveToQuarantine(candidates: [fakeOutside, badName], allowedRoots: [root], home: home)
        XCTAssertTrue(badOutcome.moved.isEmpty)
        XCTAssertEqual(badOutcome.failures.count, 2)

        let outcome = ProjectCleanupScanner.moveToQuarantine(candidates: candidates, allowedRoots: [root], home: home)
        XCTAssertEqual(outcome.moved.count, 1)
        XCTAssertTrue(outcome.failures.isEmpty)
        XCTAssertFalse(fileManager.fileExists(atPath: candidates[0].path))
        let archive = QuarantineStore(home: home).loadEntries()
        XCTAssertEqual(archive.first?.category, "Project")
        XCTAssertEqual(archive.first?.source, "project-cleanup")
        XCTAssertTrue(fileManager.fileExists(atPath: root.appendingPathComponent("src/main.swift").path))
    }

    func testOpenFileScannerParsesDeduplicatesAndSkipsDevices() {
        let output = """
        p77
        f0
        n/dev/null
        f1
        n/Users/dev/project/main.swift
        f2
        n/Users/dev/project/main.swift
        f3
        n/Users/dev/project/.env
        f4
        n/tmp
        """
        let entries = OpenFileScanner.parse(output, limit: 10)
        XCTAssertEqual(entries.map(\.path), ["/Users/dev/project/main.swift", "/Users/dev/project/.env", "/tmp"])
        XCTAssertEqual(OpenFileScanner.parse(output, limit: 1).map(\.path), ["/Users/dev/project/main.swift"])
        XCTAssertTrue(OpenFileScanner.parse(nil).isEmpty)
        XCTAssertTrue(OpenFileScanner.parse("p1\nnrelative/path\n").isEmpty)
    }

    func testCrashLogScannerQuarantineMovesOnlyUserReports() throws {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteCrashCleanup-\(UUID().uuidString)", isDirectory: true)
        let reports = home.appendingPathComponent("Library/Logs/DiagnosticReports", isDirectory: true)
        let system = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteSystemReports-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: reports, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: system, withIntermediateDirectories: true)
        defer {
            try? fileManager.removeItem(at: home)
            try? fileManager.removeItem(at: system)
        }

        let oldDate = Date(timeIntervalSinceNow: -40 * 86_400)
        let oldURL = reports.appendingPathComponent("Old.ips")
        let recentURL = reports.appendingPathComponent("Recent.crash")
        let notesURL = reports.appendingPathComponent("notes.txt")
        let systemURL = system.appendingPathComponent("System.ips")
        try Data("old".utf8).write(to: oldURL)
        try Data("recent".utf8).write(to: recentURL)
        try Data("notes".utf8).write(to: notesURL)
        try Data("system".utf8).write(to: systemURL)
        try fileManager.setAttributes([.modificationDate: oldDate], ofItemAtPath: oldURL.path)

        let scanner = CrashLogScanner(home: home, systemReportsURL: system)
        let entries = scanner.scan(limit: 50)
        XCTAssertEqual(Set(entries.map(\.name)), ["Old.ips", "Recent.crash", "System.ips"])
        XCTAssertEqual(scanner.oldEntries(olderThan: 30, from: entries).map(\.name), ["Old.ips"], "Only old user reports are eligible for cleanup")

        let outside = CrashLogEntry(id: systemURL.path, name: "System.ips", path: systemURL.path, modifiedAt: oldDate, bytes: 6)
        let nestedPath = reports.appendingPathComponent("sub/Evil.ips").path
        let nested = CrashLogEntry(id: nestedPath, name: "Evil.ips", path: nestedPath, modifiedAt: oldDate, bytes: 6)
        let notes = CrashLogEntry(id: notesURL.path, name: "notes.txt", path: notesURL.path, modifiedAt: oldDate, bytes: 5)
        let rejected = scanner.quarantine([outside, nested, notes])
        XCTAssertTrue(rejected.moved.isEmpty)
        XCTAssertEqual(rejected.failures.count, 3)
        XCTAssertTrue(fileManager.fileExists(atPath: systemURL.path))

        let outcome = scanner.quarantine(scanner.oldEntries(olderThan: 30, from: entries))
        XCTAssertEqual(outcome.moved.map(\.name), ["Old.ips"])
        XCTAssertTrue(outcome.failures.isEmpty)
        XCTAssertEqual(outcome.movedBytes, 3)
        XCTAssertFalse(fileManager.fileExists(atPath: oldURL.path))
        XCTAssertTrue(fileManager.fileExists(atPath: recentURL.path))
        let archive = QuarantineStore(home: home).loadEntries()
        XCTAssertEqual(archive.count, 1)
        XCTAssertEqual(archive.first?.category, "Diagnostic")
        XCTAssertEqual(archive.first?.source, "crash-log-cleanup")
    }

    func testCrashLogScannerFiltersAndSortsReports() throws {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteCrash-\(UUID().uuidString)", isDirectory: true)
        let reports = home.appendingPathComponent("Library/Logs/DiagnosticReports", isDirectory: true)
        try fileManager.createDirectory(at: reports, withIntermediateDirectories: true)
        try Data("crash".utf8).write(to: reports.appendingPathComponent("Older.ips"))
        try Data("crash2".utf8).write(to: reports.appendingPathComponent("Newer.crash"))
        try Data("ignore".utf8).write(to: reports.appendingPathComponent("notes.txt"))
        defer { try? fileManager.removeItem(at: home) }

        let entries = CrashLogScanner(home: home, systemReportsURL: nil).scan()
        XCTAssertEqual(entries.count, 2)
        XCTAssertEqual(Set(entries.map(\.name)), ["Older.ips", "Newer.crash"])
    }
}
