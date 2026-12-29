import XCTest
@testable import MacSuiteCore

final class DeveloperCleanupTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeHome() throws -> URL {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteDev-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func write(_ relativePath: String, bytes: Int, in home: URL) throws {
        let url = home.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x5C, count: bytes).write(to: url)
    }

    func testDeveloperScanUsesWhitelistedCacheRootsOnly() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        try write(".gradle/caches/modules-2/files.bin", bytes: 8192, in: home)
        try write(".gradle/wrapper/dists/zip.bin", bytes: 4096, in: home)
        try write(".npm/_cacache/content-v2/blob.bin", bytes: 4096, in: home)
        try write(".npm/_logs/debug.log", bytes: 2048, in: home)
        try write("Library/Developer/Xcode/DerivedData/App-abc/Build/out.o", bytes: 2048, in: home)
        try write(".m2/repository/com/example/lib.jar", bytes: 3072, in: home)

        let report = SystemScanner(home: home).scan(
            options: ScanOptions(categories: [.developer])
        )

        // .m2/repository kökünün doğrudan alt öğesi "com" klasörüdür (com/example/lib.jar).
        XCTAssertEqual(Set(report.items.map(\.name)), ["modules-2", "content-v2", "App-abc", "com"])
        XCTAssertEqual(report.items.count, 4)
        XCTAssertTrue(report.items.allSatisfy { $0.category == .developer })
        // Beyaz liste dışındaki komşu klasörler taranmamalı
        XCTAssertFalse(report.items.contains { $0.name == "wrapper" || $0.name == "dists" || $0.name == "_logs" })

        let policy = SafetyPolicy(home: home)
        // Alt öğeler silinebilir
        XCTAssertNil(policy.validate(home.appendingPathComponent(".gradle/caches/modules-2")))
        XCTAssertNil(policy.validate(home.appendingPathComponent("Library/Developer/Xcode/DerivedData/App-abc")))
        // Kök klasörün kendisi ve komşu klasörler reddedilir
        guard case .allowedRootItself = policy.validate(home.appendingPathComponent(".gradle/caches")) else {
            return XCTFail("Geliştirici kökü silinemez olmalı")
        }
        guard case .outsideAllowedRoots = policy.validate(home.appendingPathComponent(".gradle/wrapper/dists/zip.bin")) else {
            return XCTFail("Beyaz liste dışındaki komşu klasör reddedilmeli")
        }
        guard case .outsideAllowedRoots = policy.validate(home.appendingPathComponent(".npm/_logs/debug.log")) else {
            return XCTFail("npm logları bu kategorinin dışında")
        }
    }

    func testCleanerMovesDeveloperCacheToInjectedTrashAndLogs() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        try write(".gradle/caches/modules-2/files.bin", bytes: 8192, in: home)
        let report = SystemScanner(home: home).scan(options: ScanOptions(categories: [.developer]))
        let item = try XCTUnwrap(report.items.first)

        let fakeTrash = home.appendingPathComponent("FakeTrash", isDirectory: true)
        try fileManager.createDirectory(at: fakeTrash, withIntermediateDirectories: true)
        let cleaner = Cleaner(
            policy: SafetyPolicy(home: home),
            history: HistoryStore(home: home),
            trashMover: { url in
                let destination = fakeTrash.appendingPathComponent(url.lastPathComponent)
                try FileManager.default.moveItem(at: url, to: destination)
                return destination
            }
        )

        let result = cleaner.clean(item: item)

        XCTAssertEqual(result.status, .movedToTrash)
        XCTAssertEqual(result.category, .developer)
        XCTAssertFalse(fileManager.fileExists(atPath: item.path))
        XCTAssertEqual(HistoryStore(home: home).load().first?.category, .developer)
    }
}
