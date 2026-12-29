import XCTest
@testable import MacSuiteCore

final class QuarantineTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeHome() throws -> URL {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteQuarantine-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func write(_ relativePath: String, bytes: Int, pattern: UInt8 = 0x41, in home: URL) throws -> URL {
        let url = home.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: pattern, count: bytes).write(to: url)
        return url
    }

    func testQuarantineMovesItemAndWritesMetadata() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        let file = try write("Library/Caches/com.example.App/blob.bin", bytes: 8192, in: home)
        let originalPath = file.standardizedFileURL.path
        let store = QuarantineStore(home: home)

        let outcome = store.quarantine(
            [QuarantineRequest(url: file, byteSize: 8192, category: "Önbellek")],
            source: "test"
        )

        XCTAssertTrue(outcome.succeeded)
        XCTAssertEqual(outcome.moved.count, 1)
        XCTAssertEqual(outcome.movedBytes, 8192)
        XCTAssertFalse(fileManager.fileExists(atPath: originalPath))

        let moved = try XCTUnwrap(outcome.moved.first)
        XCTAssertTrue(fileManager.fileExists(atPath: moved.storedPath))
        XCTAssertTrue(moved.storedPath.hasPrefix(store.rootDirectory.path))

        let entries = store.loadEntries()
        XCTAssertEqual(entries.count, 1)
        let entry = try XCTUnwrap(entries.first)
        XCTAssertEqual(entry.originalPath, originalPath)
        XCTAssertEqual(entry.name, "blob.bin")
        XCTAssertEqual(entry.byteSize, 8192)
        XCTAssertEqual(entry.category, "Önbellek")
        XCTAssertEqual(entry.source, "test")
        XCTAssertEqual(store.totalBytes(), 8192)
    }

    func testQuarantineAcceptsDirectoriesAndRejectsSymlinks() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        let folder = home.appendingPathComponent("Library/Caches/com.example.Folder", isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(repeating: 0x42, count: 4096).write(to: folder.appendingPathComponent("nested.bin"))

        let target = try write("Documents/target.txt", bytes: 1024, in: home)
        let link = home.appendingPathComponent("Library/Caches/target-link")
        try fileManager.createSymbolicLink(at: link, withDestinationURL: target)

        let store = QuarantineStore(home: home)
        let outcome = store.quarantine(
            [
                QuarantineRequest(url: folder, byteSize: 4096, category: "Önbellek"),
                QuarantineRequest(url: link, byteSize: 1024, category: "Önbellek")
            ],
            source: "test"
        )

        XCTAssertEqual(outcome.moved.count, 1)
        XCTAssertEqual(outcome.failures.count, 1)
        XCTAssertTrue(outcome.failures[0].message.contains("sembolik"))
        XCTAssertFalse(outcome.succeeded)
        // Klasör karantinaya taşındı, sembolik bağlantı yerinde kaldı.
        XCTAssertFalse(fileManager.fileExists(atPath: folder.path))
        XCTAssertTrue(fileManager.fileExists(atPath: link.path))
        let movedDirectory = try XCTUnwrap(outcome.moved.first?.storedPath)
        var isDirectory: ObjCBool = false
        XCTAssertTrue(fileManager.fileExists(atPath: movedDirectory, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)
        XCTAssertEqual(store.loadEntries().map(\.name), ["com.example.Folder"])
    }

    func testRestoreReturnsItemAndRejectsExistingDestination() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        let file = try write("Library/Logs/app.log", bytes: 2048, pattern: 0x37, in: home)
        let store = QuarantineStore(home: home)
        let outcome = store.quarantine(
            [QuarantineRequest(url: file, byteSize: 2048, category: "Log")],
            source: "test"
        )
        let entry = try XCTUnwrap(store.loadEntries().first)
        XCTAssertEqual(outcome.moved.count, 1)

        let restored = try store.restore(entryID: entry.id)
        XCTAssertEqual(restored.id, entry.id)
        XCTAssertTrue(fileManager.fileExists(atPath: entry.originalPath))
        XCTAssertEqual(try Data(contentsOf: URL(fileURLWithPath: entry.originalPath)), Data(repeating: 0x37, count: 2048))
        XCTAssertTrue(store.loadEntries().isEmpty)

        // Öğeyi yeniden karantinaya al, ardından orijinal konumda çakışan dosya oluştur.
        let second = try XCTUnwrap(try? store.quarantine(
            [QuarantineRequest(url: URL(fileURLWithPath: entry.originalPath), byteSize: 2048, category: "Log")],
            source: "test"
        ).moved.first)
        try Data(repeating: 0x99, count: 10).write(to: URL(fileURLWithPath: second.originalPath))

        XCTAssertThrowsError(try store.restore(entryID: second.entryID)) { error in
            XCTAssertEqual(error as? QuarantineError, .destinationExists(second.originalPath))
        }
        // Çakışan dosya korunur, karantinadaki kopya yerinde kalır.
        XCTAssertTrue(fileManager.fileExists(atPath: second.storedPath))
        XCTAssertEqual(try Data(contentsOf: URL(fileURLWithPath: second.originalPath)), Data(repeating: 0x99, count: 10))

        XCTAssertThrowsError(try store.restore(entryID: "olmayan-kayit")) { error in
            XCTAssertEqual(error as? QuarantineError, .entryNotFound)
        }
    }

    func testPurgeAndPurgeAllRemoveArchiveEntries() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }
        let store = QuarantineStore(home: home)

        let first = try write("Library/Caches/one.bin", bytes: 3072, in: home)
        let second = try write("Library/Caches/two.bin", bytes: 5120, in: home)
        let outcome = store.quarantine(
            [
                QuarantineRequest(url: first, byteSize: 3072, category: "Önbellek"),
                QuarantineRequest(url: second, byteSize: 5120, category: "Önbellek")
            ],
            source: "test"
        )
        XCTAssertEqual(outcome.moved.count, 2)
        XCTAssertEqual(store.loadEntries().count, 2)

        let byName = Dictionary(uniqueKeysWithValues: store.loadEntries().map { ($0.name, $0) })
        let movedByName = Dictionary(uniqueKeysWithValues: outcome.moved.map { ($0.name, $0) })
        let one = try XCTUnwrap(byName["one.bin"])
        let two = try XCTUnwrap(byName["two.bin"])
        let oneStoredPath = try XCTUnwrap(movedByName["one.bin"]?.storedPath)
        let twoStoredPath = try XCTUnwrap(movedByName["two.bin"]?.storedPath)
        let oneDirectory = (oneStoredPath as NSString).deletingLastPathComponent
        let twoDirectory = (twoStoredPath as NSString).deletingLastPathComponent

        let freed = try store.purge(entryID: one.id)
        XCTAssertEqual(freed, 3072)
        XCTAssertEqual(store.loadEntries().map(\.name), ["two.bin"])
        XCTAssertFalse(fileManager.fileExists(atPath: oneDirectory))
        XCTAssertTrue(fileManager.fileExists(atPath: twoStoredPath))

        let purged = store.purgeAll()
        XCTAssertEqual(purged.removedCount, 1)
        XCTAssertEqual(purged.freedBytes, 5120)
        XCTAssertTrue(store.loadEntries().isEmpty)
        XCTAssertEqual(store.totalBytes(), 0)
        XCTAssertFalse(fileManager.fileExists(atPath: twoDirectory))

        XCTAssertThrowsError(try store.purge(entryID: two.id)) { error in
            XCTAssertEqual(error as? QuarantineError, .entryNotFound)
        }
    }

    func testCleanerWithQuarantineOptionMovesAndRecordsHistory() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        try write("Library/Caches/com.example.Tool/data.bin", bytes: 8192, in: home)
        let report = SystemScanner(home: home).scan(options: ScanOptions(categories: [.cache]))
        let item = try XCTUnwrap(report.items.first)

        let cleaner = Cleaner(policy: SafetyPolicy(home: home), history: HistoryStore(home: home))
        let result = cleaner.clean(item: item, options: CleanOptions(useQuarantine: true))

        XCTAssertEqual(result.status, .quarantined)
        XCTAssertEqual(result.message, "Karantina'ya taşındı (geri yüklenebilir).")
        let storedPath = try XCTUnwrap(result.finalPath)
        XCTAssertTrue(fileManager.fileExists(atPath: storedPath))
        XCTAssertFalse(fileManager.fileExists(atPath: item.path))

        let history = HistoryStore(home: home).load()
        XCTAssertEqual(history.first?.status, .quarantined)
        XCTAssertEqual(history.first?.category, .cache)

        let store = QuarantineStore(home: home)
        let entry = try XCTUnwrap(store.loadEntries().first)
        XCTAssertEqual(entry.source, "cleaner")
        // /var ile /private/var aynı yolu gösterebilir; özgün yolun son bileşenini doğrula.
        XCTAssertTrue(entry.originalPath.hasSuffix("Library/Caches/com.example.Tool"))
        XCTAssertFalse(fileManager.fileExists(atPath: entry.originalPath))
        XCTAssertEqual(entry.category, "Önbellek")

        // Karantinadan geri yükleme öğeyi orijinal konumuna döndürür.
        try store.restore(entryID: entry.id)
        XCTAssertTrue(fileManager.fileExists(atPath: item.path))
        XCTAssertTrue(store.loadEntries().isEmpty)
    }

    func testTrashCategoryIgnoresQuarantineOption() throws {
        let home = try makeHome()
        defer { try? fileManager.removeItem(at: home) }

        try write(".Trash/eski.bin", bytes: 4096, in: home)
        let report = SystemScanner(home: home).scan(options: ScanOptions(categories: [.trash]))
        let item = try XCTUnwrap(report.items.first)
        let cleaner = Cleaner(policy: SafetyPolicy(home: home), history: HistoryStore(home: home))
        let store = QuarantineStore(home: home)

        // Kalıcı izni olmadan Çöp Kutusu atlanır; karantina seçeneği bu kuralı değiştirmez.
        let skipped = cleaner.clean(item: item, options: CleanOptions(allowPermanentTrash: false, useQuarantine: true))
        XCTAssertEqual(skipped.status, .skipped)
        XCTAssertTrue(fileManager.fileExists(atPath: item.path))
        XCTAssertTrue(store.loadEntries().isEmpty)

        // Açık izinle kalıcı silinir; karantinaya alınmaz.
        let removed = cleaner.clean(item: item, options: CleanOptions(allowPermanentTrash: true, useQuarantine: true))
        XCTAssertEqual(removed.status, .removedPermanently)
        XCTAssertFalse(fileManager.fileExists(atPath: item.path))
        XCTAssertTrue(store.loadEntries().isEmpty)
    }
}
