import XCTest
@testable import MacSuiteCore

final class SmartScanTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeTempDir(_ prefix: String) throws -> URL {
        let url = fileManager.temporaryDirectory.appendingPathComponent("\(prefix)-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func writeFile(_ relativePath: String, bytes: Int, in root: URL) throws {
        let url = root.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x5A, count: bytes).write(to: url)
    }

    private func scanItem(name: String, category: CleanCategory, bytes: Int64) -> ScanItem {
        ScanItem(
            name: name,
            path: "/tmp/\(name)",
            displayPath: "~/\(name)",
            category: category,
            byteSize: bytes,
            modifiedAt: Date().addingTimeInterval(-10 * 86_400),
            safety: category.safety,
            note: nil
        )
    }

    // MARK: - RecommendationEngine

    func testRecommendationsComeFromRealScanDataAndAreSortedByImpact() {
        let report = ScanReport(items: [
            scanItem(name: "cache-a", category: .cache, bytes: 2_000_000_000),
            scanItem(name: "cache-b", category: .cache, bytes: 500_000_000),
            scanItem(name: "old.log", category: .log, bytes: 50_000_000),
            scanItem(name: "old.log2", category: .log, bytes: 20_000_000),
            scanItem(name: "derived", category: .developer, bytes: 1_200_000_000)
        ])
        let large = LargeFile(path: "/Users/test/Downloads/video.mov", name: "video.mov", bytes: 3_000_000_000, modifiedAt: nil)
        let recs = RecommendationEngine.recommendations(report: report, smartScanLargeFiles: [large])

        XCTAssertEqual(recs.map(\.id).first, "large-files")
        XCTAssertEqual(recs.first?.target, .storage)
        XCTAssertEqual(recs.first?.bytes, 3_000_000_000)
        // Azalan depolama etkisi
        XCTAssertEqual(recs.map(\.bytes), recs.map(\.bytes).sorted(by: >))
        let cache = recs.first { $0.id == "cache" }
        XCTAssertEqual(cache?.bytes, 2_500_000_000)
        XCTAssertEqual(cache?.itemCount, 2)
        XCTAssertTrue(cache?.detail.contains("7 günden eski") ?? false)
        let developer = recs.first { $0.id == "developer" }
        XCTAssertEqual(developer?.bytes, 1_200_000_000)
        XCTAssertNil(recs.first { $0.id == "trash" }, "Çöp Kutusu boşsa öneri üretilmemeli")
    }

    func testRecommendationsEmptyForCleanSystemAndIncludeQuarantine() {
        let empty = RecommendationEngine.recommendations(report: ScanReport(items: []))
        XCTAssertTrue(empty.isEmpty)

        let entry = QuarantineEntry(
            id: "q1", originalPath: "/tmp/x", storedFileName: "x", name: "x",
            byteSize: 4_000_000, quarantinedAt: Date(), category: "Önbellek", source: "cleaner"
        )
        let recs = RecommendationEngine.recommendations(report: ScanReport(items: []), quarantine: [entry])
        XCTAssertEqual(recs.count, 1)
        XCTAssertEqual(recs.first?.target, .quarantine)
        XCTAssertEqual(recs.first?.bytes, 4_000_000)
        XCTAssertEqual(recs.first?.itemCount, 1)
    }

    // MARK: - SmartScanCoordinator

    func testSmartScanRunsStagesAndCollectsRealItems() throws {
        let home = try makeTempDir("MacSuiteSmartScan")
        defer { try? fileManager.removeItem(at: home) }
        try writeFile("Library/Caches/com.example.App/demo.bin", bytes: 8192, in: home)
        try writeFile("Library/Logs/example.log", bytes: 2048, in: home)
        try writeFile(".gradle/caches/modules-2/lib.bin", bytes: 4096, in: home)

        final class ProgressBox: @unchecked Sendable {
            private let lock = NSLock()
            private var stages: [SmartScanStage] = []
            private var fractions: [Double] = []
            func record(_ progress: SmartScanProgress) {
                lock.lock()
                if stages.last != progress.stage { stages.append(progress.stage) }
                fractions.append(progress.fraction)
                lock.unlock()
            }
            var view: (stages: [SmartScanStage], fractions: [Double]) {
                lock.lock(); defer { lock.unlock() }; return (stages, fractions)
            }
        }
        let box = ProgressBox()
        let outcome = SmartScanCoordinator(home: home).scan(progress: { box.record($0) }, isCancelled: { false })

        XCTAssertFalse(outcome.isCancelled)
        XCTAssertEqual(Set(outcome.report.items.map(\.category)), [.cache, .log, .developer])
        // Tahsis edilen blok boyutları dosya boyutundan büyük olabilir; toplam öğelerin toplamına eşit olmalı.
        XCTAssertGreaterThanOrEqual(outcome.report.totalBytes, 14336)
        XCTAssertEqual(outcome.report.totalBytes, outcome.report.items.reduce(0) { $0 + $1.byteSize })
        XCTAssertEqual(outcome.report.items(in: .cache).count, 1)
        XCTAssertEqual(outcome.report.items(in: .log).count, 1)
        XCTAssertEqual(outcome.report.items(in: .developer).count, 1)
        XCTAssertGreaterThanOrEqual(outcome.duration, 0)
        let progress = box.view
        XCTAssertEqual(progress.stages.first, .preparing)
        XCTAssertEqual(progress.stages.last, .finalizing)
        XCTAssertTrue(progress.fractions.contains(1.0))
        XCTAssertTrue(progress.fractions.allSatisfy { $0 >= 0 && $0 <= 1 })
    }

    func testSmartScanHonorsCancellation() throws {
        let home = try makeTempDir("MacSuiteSmartScanCancel")
        defer { try? fileManager.removeItem(at: home) }
        try writeFile("Library/Caches/com.example.App/demo.bin", bytes: 4096, in: home)

        final class Flag: @unchecked Sendable { var cancelled = true }
        let flag = Flag()
        let outcome = SmartScanCoordinator(home: home).scan(progress: nil, isCancelled: { flag.cancelled })
        XCTAssertTrue(outcome.isCancelled)
        XCTAssertTrue(outcome.report.items.isEmpty)
        XCTAssertEqual(outcome.totalReclaimableBytes, 0)
    }
}
