import XCTest
@testable import MacSuiteCore

final class PrivacyScannerTests: XCTestCase {
    private let fileManager = FileManager.default

    func testPrivacyScannerMeasuresOnlyKnownBrowserCaches() throws {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuitePrivacy-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: home) }

        let cacheFile = home.appendingPathComponent("Library/Caches/Google/Chrome/Default/Cache/blob.bin")
        try fileManager.createDirectory(at: cacheFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x7A, count: 8192).write(to: cacheFile)

        let entries = PrivacyScanner(home: home).scan()
        XCTAssertEqual(entries.count, 6)
        let chrome = try XCTUnwrap(entries.first { $0.id == "chrome" })
        XCTAssertTrue(chrome.exists)
        XCTAssertTrue(chrome.accessible)
        XCTAssertNil(chrome.message)
        XCTAssertGreaterThanOrEqual(chrome.bytes, 8192)
        XCTAssertTrue(chrome.displayPath.contains("Library/Caches/Google/Chrome"))
        let safari = try XCTUnwrap(entries.first { $0.id == "safari" })
        XCTAssertFalse(safari.exists)
        XCTAssertFalse(safari.accessible)
        XCTAssertEqual(safari.bytes, 0)
        XCTAssertNotNil(safari.message)
    }
}
