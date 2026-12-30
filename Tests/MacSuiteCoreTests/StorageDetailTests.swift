import XCTest
@testable import MacSuiteCore

final class StorageDetailTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeHome() throws -> URL {
        let url = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteDetail-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func write(_ relativePath: String, bytes: Int, in root: URL) throws -> URL {
        let url = root.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x33, count: bytes).write(to: url)
        return url
    }

    func testCategoryDetailListsRealChildrenSortedBySize() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }
        try write("Library/Caches/com.example.Small/blob.bin", bytes: 4096, in: home)
        try write("Library/Caches/com.example.Large/data.bin", bytes: 32768, in: home)
        let link = home.appendingPathComponent("Library/Caches/symlink")
        try fileManager.createSymbolicLink(at: link, withDestinationURL: home.appendingPathComponent("Library/Caches/com.example.Large"))

        let analyzer = StorageAnalyzer(home: home)
        let cacheRoot = home.appendingPathComponent("Library/Caches", isDirectory: true)
        let total = try XCTUnwrap(DiskUsage.bytes(at: cacheRoot))
        let category = StorageCategoryResult(
            id: "caches",
            title: "Önbellekler",
            systemImage: "shippingbox.fill",
            bytes: total,
            displayPath: cacheRoot.path,
            note: nil,
            isAccessible: true
        )
        let detail = analyzer.detail(for: category, maxEntries: 10, maxChildren: 20)
        XCTAssertTrue(detail.accessible)
        XCTAssertEqual(detail.entries.map(\.name), ["com.example.Large", "com.example.Small"])
        XCTAssertEqual(detail.entries.map(\.isDirectory), [true, true])
        XCTAssertGreaterThanOrEqual(detail.entries[0].bytes, 32768)
        XCTAssertGreaterThanOrEqual(detail.entries[0].bytes, detail.entries[1].bytes)
        XCTAssertFalse(detail.entries.contains { $0.name == "symlink" })
        XCTAssertNil(detail.message)
    }

    func testCategoryDetailRespectsMaxEntriesAndReportsMissingFolder() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }
        for index in 0..<5 {
            try write("Files/file\(index).bin", bytes: 2048 * (index + 1), in: home)
        }
        let root = home.appendingPathComponent("Files", isDirectory: true)
        let category = StorageCategoryResult(
            id: "files", title: "Dosyalar", systemImage: "folder", bytes: 1,
            displayPath: root.path, note: nil, isAccessible: true
        )
        let detail = StorageAnalyzer(home: home).detail(for: category, maxEntries: 3, maxChildren: 3)
        XCTAssertTrue(detail.accessible)
        XCTAssertEqual(detail.entries.count, 3)
        XCTAssertEqual(detail.scannedChildren, 3)
        XCTAssertNotNil(detail.message)

        let missing = StorageCategoryResult(
            id: "missing", title: "Yok", systemImage: "folder", bytes: 0,
            displayPath: home.appendingPathComponent("Olmayan", isDirectory: true).path, note: nil, isAccessible: false
        )
        let missingDetail = StorageAnalyzer(home: home).detail(for: missing)
        XCTAssertFalse(missingDetail.accessible)
        XCTAssertTrue(missingDetail.entries.isEmpty)
        XCTAssertNotNil(missingDetail.message)
    }
}
