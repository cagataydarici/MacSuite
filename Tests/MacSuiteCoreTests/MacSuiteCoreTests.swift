import XCTest
@testable import MacSuiteCore

final class MacSuiteCoreTests: XCTestCase {
    private var tempHome: URL!
    private let fileManager = FileManager.default

    override func setUpWithError() throws {
        tempHome = fileManager.temporaryDirectory
            .appendingPathComponent("MacSuiteTests-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: tempHome, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempHome, fileManager.fileExists(atPath: tempHome.path) {
            try? fileManager.removeItem(at: tempHome)
        }
    }

    @discardableResult
    private func makeFile(_ relativePath: String, bytes: Int = 1024, modified: Date? = nil) throws -> URL {
        let url = tempHome.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0xAB, count: bytes).write(to: url)
        if let modified {
            try fileManager.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
        }
        return url
    }

    // MARK: - ByteFormatter

    func testByteFormatter() {
        XCTAssertEqual(ByteFormatter.string(0), "0 B")
        XCTAssertEqual(ByteFormatter.string(512), "512 B")
        XCTAssertEqual(ByteFormatter.string(1536), "1.5 KB")
        XCTAssertEqual(ByteFormatter.string(Int64(2.6 * 1024 * 1024 * 1024)), "2.6 GB")
        XCTAssertEqual(ByteFormatter.string(Int64(978) * 1024 * 1024), "978 MB")
    }

    // MARK: - SystemScanner

    func testScannerFindsCachesLogsAndTrash() throws {
        try makeFile("Library/Caches/BigApp/blob.bin", bytes: 64 * 1024)
        try makeFile("Library/Caches/SmallApp/blob.bin", bytes: 1024)
        try makeFile("Library/Logs/app.log", bytes: 512)
        try makeFile("Library/Logs/MacSuite/history.jsonl", bytes: 128)
        try makeFile(".Trash/old.bin", bytes: 2048)

        let report = SystemScanner(home: tempHome).scan()

        XCTAssertEqual(report.items(in: .cache).count, 2)
        XCTAssertEqual(report.items(in: .log).count, 1, "MacSuite'in kendi log klasörü taranmamalı")
        XCTAssertFalse(report.items(in: .log).contains { $0.name == "MacSuite" })
        XCTAssertEqual(report.items(in: .trash).count, 1)
        XCTAssertEqual(report.items.first?.name, "BigApp", "En büyük öğe ilk sırada olmalı")
        XCTAssertEqual(report.items.first?.displayPath, "~/Library/Caches/BigApp")
        XCTAssertTrue(report.totalBytes > 0)
        XCTAssertEqual(report.totalBytes, report.items.reduce(0) { $0 + $1.byteSize })
    }

    func testScanOptionsFilterBySizeNameCategoryAndAge() throws {
        let oldDate = Date().addingTimeInterval(-30 * 86_400)
        try makeFile("Library/Caches/BigApp/big.bin", bytes: 64 * 1024)
        try makeFile("Library/Caches/SmallApp/small.bin", bytes: 1024)
        let oldDir = tempHome.appendingPathComponent("Library/Caches/OldApp", isDirectory: true)
        try makeFile("Library/Caches/OldApp/data.bin", bytes: 8 * 1024)
        try fileManager.setAttributes([.modificationDate: oldDate], ofItemAtPath: oldDir.path)
        try makeFile("Library/Logs/app.log", bytes: 512)

        let scanner = SystemScanner(home: tempHome)

        let bySize = scanner.scan(options: ScanOptions(minSizeBytes: 10 * 1024))
        XCTAssertEqual(bySize.items.map(\.name), ["BigApp"])

        let byName = scanner.scan(options: ScanOptions(nameFilter: "small"))
        XCTAssertEqual(byName.items.map(\.name), ["SmallApp"])

        let byCategory = scanner.scan(options: ScanOptions(categories: [.log]))
        XCTAssertEqual(byCategory.items.map(\.name), ["app.log"])

        let byAge = scanner.scan(options: ScanOptions(minAgeDays: 7))
        XCTAssertEqual(byAge.items.map(\.name), ["OldApp"])
    }

    // MARK: - SafetyPolicy

    func testSafetyPolicyAllowsOnlyInsideAllowedRoots() throws {
        let policy = SafetyPolicy(home: tempHome)

        let cacheItem = try makeFile("Library/Caches/App/data.bin", bytes: 4096)
        let cacheRoot = tempHome.appendingPathComponent("Library/Caches/App", isDirectory: true)
        XCTAssertNil(policy.validate(cacheRoot))
        XCTAssertNil(policy.validate(cacheItem))

        let logItem = try makeFile("Library/Logs/app.log", bytes: 128)
        XCTAssertNil(policy.validate(logItem))

        let outside = try makeFile("Documents/important.txt", bytes: 128)
        guard case .outsideAllowedRoots = policy.validate(outside) else {
            return XCTFail("İzin verilen köklerin dışındaki yol reddedilmeli")
        }

        for root in policy.allowedRoots {
            guard case .allowedRootItself = policy.validate(root) else {
                return XCTFail("Kök klasörün kendisi reddedilmeli: \(root.path)")
            }
        }

        guard case .outsideAllowedRoots = policy.validate(tempHome) else {
            return XCTFail("Ana dizin reddedilmeli")
        }
        guard case .outsideAllowedRoots = policy.validate(URL(fileURLWithPath: "/")) else {
            return XCTFail("Kök dizin reddedilmeli")
        }

        let missing = tempHome.appendingPathComponent("Library/Caches/Yok")
        guard case .missing = policy.validate(missing) else {
            return XCTFail("Olmayan öğe reddedilmeli")
        }
    }

    func testSafetyPolicyRejectsSymbolicLinks() throws {
        let policy = SafetyPolicy(home: tempHome)
        let secret = try makeFile("Documents/secret.txt", bytes: 256)
        try fileManager.createDirectory(
            at: tempHome.appendingPathComponent("Library/Caches", isDirectory: true),
            withIntermediateDirectories: true
        )
        let link = tempHome.appendingPathComponent("Library/Caches/EvilLink")
        try fileManager.createSymbolicLink(at: link, withDestinationURL: secret)

        guard case .symbolicLink = policy.validate(link) else {
            return XCTFail("Sembolik bağlantı reddedilmeli")
        }
    }

    // MARK: - Cleaner

    func testCleanerMovesToTrashWithInjectedMover() throws {
        try makeFile("Library/Caches/App/data.bin", bytes: 4096)
        let report = SystemScanner(home: tempHome).scan(options: ScanOptions(categories: [.cache]))
        let item = try XCTUnwrap(report.items.first)

        let fakeTrash = tempHome.appendingPathComponent("FakeTrash", isDirectory: true)
        try fileManager.createDirectory(at: fakeTrash, withIntermediateDirectories: true)

        let cleaner = Cleaner(
            policy: SafetyPolicy(home: tempHome),
            history: HistoryStore(home: tempHome),
            trashMover: { url in
                let destination = fakeTrash.appendingPathComponent(url.lastPathComponent)
                try FileManager.default.moveItem(at: url, to: destination)
                return destination
            }
        )

        let result = cleaner.clean(item: item)

        XCTAssertEqual(result.status, .movedToTrash)
        XCTAssertEqual(result.byteSize, item.byteSize)
        XCTAssertFalse(fileManager.fileExists(atPath: item.path))
        XCTAssertEqual(result.finalPath, fakeTrash.appendingPathComponent(item.name).path)

        let history = HistoryStore(home: tempHome).load()
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history.first?.status, .movedToTrash)
        XCTAssertEqual(history.first?.name, item.name)
    }

    func testCleanerTrashRequiresPermanentFlag() throws {
        try makeFile(".Trash/old.bin", bytes: 2048)
        let report = SystemScanner(home: tempHome).scan(options: ScanOptions(categories: [.trash]))
        let item = try XCTUnwrap(report.items.first)

        let cleaner = Cleaner(policy: SafetyPolicy(home: tempHome), history: HistoryStore(home: tempHome))

        let skipped = cleaner.clean(item: item)
        XCTAssertEqual(skipped.status, .skipped)
        XCTAssertTrue(fileManager.fileExists(atPath: item.path), "Bayrak yokken dosya silinmemeli")
        XCTAssertTrue(HistoryStore(home: tempHome).load().isEmpty)

        let removed = cleaner.clean(item: item, options: CleanOptions(allowPermanentTrash: true))
        XCTAssertEqual(removed.status, .removedPermanently)
        XCTAssertFalse(fileManager.fileExists(atPath: item.path))
        XCTAssertEqual(HistoryStore(home: tempHome).load().count, 1)
    }

    func testCleanerRejectsForgedItemOutsideAllowedRoots() throws {
        let important = try makeFile("Documents/important.txt", bytes: 512)
        let forged = ScanItem(
            name: "important.txt",
            path: important.path,
            displayPath: "~/Documents/important.txt",
            category: .cache,
            byteSize: 512,
            modifiedAt: nil,
            safety: .safe
        )
        let cleaner = Cleaner(policy: SafetyPolicy(home: tempHome), history: HistoryStore(home: tempHome))

        let result = cleaner.clean(item: forged)

        XCTAssertEqual(result.status, .failed)
        XCTAssertTrue(result.message.contains("Güvenlik reddi"))
        XCTAssertTrue(fileManager.fileExists(atPath: important.path))
    }
}
