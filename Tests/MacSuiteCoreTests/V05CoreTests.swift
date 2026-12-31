import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import MacSuiteCore

final class V05CoreTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeTempDir(_ prefix: String = "MacSuiteV05") throws -> URL {
        let url = fileManager.temporaryDirectory.appendingPathComponent("\(prefix)-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func writeFile(_ relativePath: String, bytes: Int, in root: URL) throws -> URL {
        let url = root.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x4B, count: bytes).write(to: url)
        return url
    }

    // MARK: - Treemap

    func testTreemapLayoutIsProportionalAndContained() {
        let bounds = CGRect(x: 0, y: 0, width: 400, height: 200)
        let items = [
            TreemapItem(id: "a", title: "A", value: 50),
            TreemapItem(id: "b", title: "B", value: 25),
            TreemapItem(id: "c", title: "C", value: 15),
            TreemapItem(id: "d", title: "D", value: 10),
            TreemapItem(id: "zero", title: "Sıfır", value: 0)
        ]
        let tiles = TreemapLayout.squarify(items: items, in: bounds)
        XCTAssertEqual(tiles.count, 4)
        XCTAssertEqual(Set(tiles.map(\.id)).count, 4)
        let totalArea = Double(bounds.width * bounds.height)
        var areaSum = 0.0
        for tile in tiles {
            XCTAssertGreaterThanOrEqual(tile.rect.minX, bounds.minX - 0.001)
            XCTAssertGreaterThanOrEqual(tile.rect.minY, bounds.minY - 0.001)
            XCTAssertLessThanOrEqual(tile.rect.maxX, bounds.maxX + 0.02)
            XCTAssertLessThanOrEqual(tile.rect.maxY, bounds.maxY + 0.02)
            XCTAssertGreaterThan(tile.rect.width, 0)
            XCTAssertGreaterThan(tile.rect.height, 0)
            let area = Double(tile.rect.width * tile.rect.height)
            areaSum += area
            XCTAssertEqual(area / totalArea, tile.value / 100.0, accuracy: 0.002)
        }
        XCTAssertEqual(areaSum, totalArea, accuracy: 0.5)
        // İlk satır en büyük öğeyle başlar; sol üst köşe onun.
        XCTAssertEqual(tiles[0].id, "a")
        XCTAssertEqual(tiles[0].rect.minX, bounds.minX, accuracy: 0.001)
        XCTAssertEqual(tiles[0].rect.minY, bounds.minY, accuracy: 0.001)
    }

    func testTreemapLayoutHandlesDegenerateInput() {
        XCTAssertTrue(TreemapLayout.squarify(items: [], in: CGRect(x: 0, y: 0, width: 100, height: 100)).isEmpty)
        XCTAssertTrue(TreemapLayout.squarify(items: [TreemapItem(id: "a", title: "A", value: 10)], in: .zero).isEmpty)
        XCTAssertTrue(TreemapLayout.squarify(items: [TreemapItem(id: "neg", title: "N", value: -5)], in: CGRect(x: 0, y: 0, width: 10, height: 10)).isEmpty)
    }

    // MARK: - Storage progress & cancel

    func testStorageScanReportsProgressAndCompletes() throws {
        let home = try makeTempDir("MacSuiteStorage")
        defer { try? fileManager.removeItem(at: home) }
        try writeFile("Library/Caches/com.example.App/blob.bin", bytes: 8192, in: home)

        final class ProgressBox: @unchecked Sendable {
            private let lock = NSLock()
            private var values: [StorageScanProgress] = []
            func append(_ value: StorageScanProgress) { lock.lock(); values.append(value); lock.unlock() }
            var all: [StorageScanProgress] { lock.lock(); defer { lock.unlock() }; return values }
        }
        let box = ProgressBox()
        let result = StorageAnalyzer(home: home).scan(
            options: StorageScanOptions(largeFileThresholdBytes: 1024),
            progress: { box.append($0) },
            isCancelled: { false }
        )

        let unwrapped = try XCTUnwrap(result)
        let cache = try XCTUnwrap(unwrapped.categories.first { $0.id == "caches" })
        XCTAssertEqual(cache.bytes, 8192)
        XCTAssertTrue(cache.isAccessible)
        let progress = box.all
        XCTAssertEqual(progress.first?.phase, "Hazırlanıyor")
        XCTAssertEqual(progress.last?.phase, "Tamamlandı")
        XCTAssertEqual(progress.last?.completed, progress.last?.total)
        XCTAssertGreaterThanOrEqual(progress.count, 3)
        XCTAssertTrue(progress.contains { $0.phase == "Büyük dosyalar taranıyor" })
        XCTAssertTrue(progress.allSatisfy { $0.total == progress.last?.total })
    }

    func testStorageScanHonorsCancellation() throws {
        let home = try makeTempDir("MacSuiteStorageCancel")
        defer { try? fileManager.removeItem(at: home) }
        try writeFile("Library/Caches/com.example.App/blob.bin", bytes: 4096, in: home)

        let cancelled = StorageAnalyzer(home: home).scan(
            options: StorageScanOptions(largeFileThresholdBytes: 0),
            progress: nil,
            isCancelled: { true }
        )
        XCTAssertNil(cancelled)
    }

    // MARK: - Görsel benzerlik (dHash)

    private func writeGradientPNG(to url: URL, vertical: Bool, noisy: Bool = false, checker: Bool = false, checkerRows: Int = 0) throws {
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let width = 120
        let height = 100
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let raw = context.data else {
            XCTFail("CGContext oluşturulamadı")
            return
        }
        let data = raw.assumingMemoryBound(to: UInt8.self)
        for y in 0..<height {
            for x in 0..<width {
                let t: Double = vertical ? Double(y) / Double(height - 1) : Double(x) / Double(width - 1)
                var value = Int((t * 255).rounded())
                if checker || (checkerRows > 0 && y >= height - checkerRows) {
                    value = ((x / 10 + y / 10) % 2 == 0) ? 240 : 15
                }
                if noisy {
                    value += ((x &* 7 &+ y &* 13) % 3) - 1
                }
                value = min(255, max(0, value))
                let offset = (y * width + x) * 4
                data[offset] = UInt8(value)
                data[offset + 1] = UInt8(value)
                data[offset + 2] = UInt8(value)
                data[offset + 3] = 255
            }
        }
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            XCTFail("PNG hedefi oluşturulamadı")
            return
        }
        CGImageDestinationAddImage(destination, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
    }

    func testPerceptualHashGroupsSimilarPhotosAndSkipsDistinct() throws {
        let root = try makeTempDir("MacSuiteSimilar")
        defer { try? fileManager.removeItem(at: root) }
        let a = root.appendingPathComponent("a-horizontal.png")
        let b = root.appendingPathComponent("b-horizontal-noise.png")
        let c = root.appendingPathComponent("c-vertical.png")
        try writeGradientPNG(to: a, vertical: false)
        try writeGradientPNG(to: b, vertical: false, noisy: true)
        try writeGradientPNG(to: c, vertical: true, checker: true)

        let hashA = try XCTUnwrap(PerceptualHash.dHash(of: a))
        let hashB = try XCTUnwrap(PerceptualHash.dHash(of: b))
        let hashC = try XCTUnwrap(PerceptualHash.dHash(of: c))
        XCTAssertLessThanOrEqual(PerceptualHash.hammingDistance(hashA, hashB), 10)
        XCTAssertGreaterThan(PerceptualHash.hammingDistance(hashA, hashC), 10)

        let result = DuplicateFinder().scan(
            roots: [root],
            options: DuplicateScanOptions(
                minimumFileSize: 1_000_000,
                detectSimilarImages: true,
                similarityThreshold: 10,
                similarImageMinimumSize: 0
            )
        )
        XCTAssertTrue(result.groups.isEmpty)
        XCTAssertEqual(result.similarGroups.count, 1)
        let group = try XCTUnwrap(result.similarGroups.first)
        XCTAssertEqual(group.kind, .similar)
        XCTAssertTrue(group.isSimilar)
        XCTAssertEqual(Set(group.files.map(\.name)), ["a-horizontal.png", "b-horizontal-noise.png"])
        XCTAssertEqual(group.sha256, PerceptualHash.hex(hashA))
        XCTAssertEqual(group.duplicateCount, 1)
        XCTAssertGreaterThan(result.totalSimilarReclaimableBytes, 0)
        XCTAssertEqual(result.similarFileCount, 1)
        // İlk dosya en eski olan (önerilen sakla) olmalı; iki dosya farklı inode.
        XCTAssertEqual(group.files.filter(\.isHardLinkCopy).count, 0)
    }


    func testSimilarityThresholdControlsPhotoGrouping() throws {
        let root = try makeTempDir("MacSuiteThreshold")
        defer { try? fileManager.removeItem(at: root) }
        let a = root.appendingPathComponent("a-horizontal.png")
        let b = root.appendingPathComponent("b-horizontal-checker-band.png")
        try writeGradientPNG(to: a, vertical: false)
        try writeGradientPNG(to: b, vertical: false, checkerRows: 20)
        let hashA = try XCTUnwrap(PerceptualHash.dHash(of: a))
        let hashB = try XCTUnwrap(PerceptualHash.dHash(of: b))
        let distance = PerceptualHash.hammingDistance(hashA, hashB)
        XCTAssertGreaterThan(distance, 0)
        XCTAssertLessThanOrEqual(distance, 10)

        func scan(threshold: Int) -> DuplicateScanResult {
            DuplicateFinder().scan(
                roots: [root],
                options: DuplicateScanOptions(
                    minimumFileSize: 1_000_000,
                    detectSimilarImages: true,
                    similarityThreshold: threshold,
                    similarImageMinimumSize: 0
                )
            )
        }

        XCTAssertTrue(scan(threshold: distance - 1).similarGroups.isEmpty, "A stricter threshold must exclude the pair")
        let grouped = scan(threshold: distance)
        XCTAssertEqual(grouped.similarGroups.count, 1)
        XCTAssertEqual(Set(grouped.similarGroups.first?.files.map(\.name) ?? []), ["a-horizontal.png", "b-horizontal-checker-band.png"])
        XCTAssertEqual(grouped.similarGroups.first?.similarityBits, distance)
        XCTAssertEqual(scan(threshold: 14).similarGroups.count, 1)
    }

    func testDuplicateScanAcrossMultipleRoots() throws {
        let rootA = try makeTempDir("MacSuiteRootA")
        let rootB = try makeTempDir("MacSuiteRootB")
        defer {
            try? fileManager.removeItem(at: rootA)
            try? fileManager.removeItem(at: rootB)
        }
        let data = Data((0..<2048).map { UInt8($0 % 251) })
        let fileA = rootA.appendingPathComponent("one.bin")
        let fileB = rootB.appendingPathComponent("two.bin")
        try data.write(to: fileA)
        try data.write(to: fileB)

        let result = DuplicateFinder().scan(
            roots: [rootA, rootB],
            options: DuplicateScanOptions(minimumFileSize: 1024, detectSimilarImages: false)
        )
        XCTAssertEqual(result.roots.count, 2)
        XCTAssertEqual(result.groups.count, 1)
        XCTAssertEqual(Set(result.groups[0].files.map(\.name)), ["one.bin", "two.bin"])
        XCTAssertEqual(result.groups[0].kind, .exact)
        // Kazanılabilir alan tahsis edilen blok boyutuna göre hesaplanır (en az dosya boyutu).
        XCTAssertGreaterThanOrEqual(result.totalReclaimableBytes, 2048)
        XCTAssertEqual(result.totalReclaimableBytes, result.groups[0].files.dropFirst().first?.allocatedBytes)
    }

    func testDuplicateTrasherMovesToQuarantineAndRejectsHardLinks() throws {
        let home = try makeTempDir("MacSuiteDupQuarantine")
        defer { try? fileManager.removeItem(at: home) }
        let file = try writeFile("Documents/dup.bin", bytes: 2048, in: home)
        let duplicate = DuplicateFile(
            path: file.path,
            bytes: 2048,
            allocatedBytes: 4096,
            modifiedAt: Date(),
            isHardLinkCopy: false
        )
        let hardLink = DuplicateFile(
            path: file.path,
            bytes: 2048,
            allocatedBytes: 4096,
            modifiedAt: Date(),
            isHardLinkCopy: true
        )

        let outcome = DuplicateTrasher().moveToQuarantine([hardLink, duplicate], home: home)
        XCTAssertEqual(outcome.movedPaths, [duplicate.path])
        XCTAssertEqual(outcome.failures.count, 1)
        XCTAssertEqual(outcome.movedBytes, 4096)
        XCTAssertFalse(fileManager.fileExists(atPath: file.path))

        let entries = QuarantineStore(home: home).loadEntries()
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries.first?.category, "Yinelenen Dosya")
        XCTAssertEqual(entries.first?.source, "duplicates")
        XCTAssertTrue(entries.first?.originalPath.hasSuffix("Documents/dup.bin") ?? false)
    }

    // MARK: - AppUninstaller → Karantina

    func testUninstallerQuarantineMovesAppAndLeftovers() throws {
        let home = try makeTempDir("MacSuiteUninstallQ")
        defer { try? fileManager.removeItem(at: home) }
        let appURL = try writeFile("Applications/TestSuite.app/Contents/Info.plist", bytes: 2048, in: home)
        let appRoot = home.appendingPathComponent("Applications/TestSuite.app", isDirectory: true)
        let leftover = try writeFile("Library/Logs/TestSuite/leftover.log", bytes: 1024, in: home)

        let app = InstalledApp(
            name: "TestSuite",
            bundleID: "com.example.testsuite",
            version: "1.0",
            path: appRoot.path,
            bytes: 4096,
            modifiedAt: Date(),
            isSystem: false
        )
        let plan = AppUninstallPlan(
            app: app,
            leftovers: [LeftoverItem(path: leftover.path, bytes: 1024, kind: "Logs")]
        )
        let result = try AppUninstaller(home: home).uninstallToQuarantine(plan: plan)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.movedPaths.count, 2)
        XCTAssertEqual(result.movedBytes, 5120)
        XCTAssertFalse(fileManager.fileExists(atPath: appRoot.path))
        XCTAssertFalse(fileManager.fileExists(atPath: leftover.path))
        XCTAssertTrue(fileManager.fileExists(atPath: appURL.deletingLastPathComponent().path) == false)

        let store = QuarantineStore(home: home)
        let entries = store.loadEntries()
        XCTAssertEqual(entries.count, 2)
        XCTAssertTrue(entries.allSatisfy { $0.category == "Uygulama" && $0.source == "uninstaller" })
        let appEntry = try XCTUnwrap(entries.first { $0.name == "TestSuite.app" })
        try store.restore(entryID: appEntry.id)
        XCTAssertTrue(fileManager.fileExists(atPath: appRoot.path))

        var protected = app
        protected = InstalledApp(
            name: "Safari",
            bundleID: "com.apple.Safari",
            version: nil,
            path: "/Applications/Safari.app",
            bytes: 1,
            modifiedAt: nil,
            isSystem: true
        )
        let protectedPlan = AppUninstallPlan(app: protected, leftovers: [])
        XCTAssertThrowsError(try AppUninstaller(home: home).uninstallToQuarantine(plan: protectedPlan)) { error in
            XCTAssertEqual(error as? UninstallError, .protectedSystemApp("Safari"))
        }
    }

    // MARK: - Startup load summary

    private func makeStartupItem(
        index: Int,
        kind: StartupItemKind = .userAgent,
        enabled: Bool = true,
        risk: StartupRisk = .ok,
        runAtLoad: Bool = false,
        keepAlive: Bool = false
    ) -> StartupItem {
        StartupItem(
            id: "\(kind.rawValue)-\(index)",
            label: "com.example.item\(index)",
            name: "Item \(index)",
            path: "/tmp/item\(index).plist",
            program: "/tmp/program\(index)",
            kind: kind,
            publisher: risk == .ok ? "Example" : nil,
            isEnabled: enabled,
            isLoaded: enabled,
            runAtLoad: runAtLoad,
            keepAlive: keepAlive,
            control: kind == .userAgent ? .userToggleable : .managedInSystemSettings,
            risk: risk,
            detail: nil
        )
    }

    func testStartupLoadAnalyzerScoresCleanAndHeavyConfigurations() {
        let clean = StartupScanResult(items: [
            makeStartupItem(index: 1),
            makeStartupItem(index: 2)
        ])
        let cleanSummary = StartupLoadAnalyzer.analyze(clean)
        XCTAssertEqual(cleanSummary.score, 100)
        XCTAssertEqual(cleanSummary.level, .low)
        XCTAssertTrue(cleanSummary.factors.isEmpty)
        XCTAssertEqual(cleanSummary.enabledUserAgentCount, 2)

        var items: [StartupItem] = []
        for index in 0..<14 {
            let risk: StartupRisk
            if index < 3 { risk = .unsigned }
            else if index == 3 { risk = .missingProgram }
            else { risk = .ok }
            items.append(makeStartupItem(
                index: index,
                risk: risk,
                runAtLoad: index < 4,
                keepAlive: index < 2
            ))
        }
        for index in 100..<105 {
            items.append(makeStartupItem(index: index, kind: .backgroundItem))
        }
        // Devre dışı ajanlar hesaba katılmamalı.
        items.append(makeStartupItem(index: 200, enabled: false, risk: .unsigned, runAtLoad: true, keepAlive: true))

        let heavy = StartupScanResult(items: items)
        let summary = StartupLoadAnalyzer.analyze(heavy)
        XCTAssertEqual(summary.enabledUserAgentCount, 14)
        XCTAssertEqual(summary.backgroundItemCount, 5)
        // 25 (ajan) + 6 (arka plan) + 4 (RunAtLoad) + 3 (KeepAlive) + 12 (eksik) + 15 (imzasız) = 65
        XCTAssertEqual(summary.score, 35)
        XCTAssertEqual(summary.level, .high)
        XCTAssertEqual(summary.factors.first?.id, "user-agents")
        XCTAssertEqual(summary.factors.first?.penalty, 25)
        XCTAssertEqual(summary.factors.reduce(0) { $0 + $1.penalty }, 65)
        XCTAssertTrue(summary.explanation.contains("ölçülemez"))
    }

    // MARK: - System history archive

    private func makeSnapshot(at date: Date, cpu: Double, health: Int = 80) -> SystemSnapshotRecord {
        SystemSnapshotRecord(
            timestamp: date,
            healthScore: health,
            cpuPercent: cpu,
            memoryUsedBytes: 20_000_000_000,
            memoryTotalBytes: 48_000_000_000,
            diskFreeBytes: 8_000_000_000,
            diskTotalBytes: 240_000_000_000,
            swapUsedBytes: 1_000_000_000,
            processCount: 700,
            topProcessName: "node",
            topProcessCPU: 42.5,
            hardwareModel: "iMac20,2",
            macOSVersion: "15.7.5",
            smartStatus: "Verified",
            batteryHealthPercent: nil
        )
    }

    func testSystemHistoryStoreRoundTripFilterAndLimit() throws {
        let home = try makeTempDir("MacSuiteSysHistory")
        defer { try? fileManager.removeItem(at: home) }
        let store = SystemHistoryStore(home: home)
        let now = Date()
        let first = makeSnapshot(at: now.addingTimeInterval(-200), cpu: 10, health: 90)
        let second = makeSnapshot(at: now.addingTimeInterval(-100), cpu: 55, health: 70)
        let third = makeSnapshot(at: now, cpu: 85, health: 60)
        store.append(first)
        store.append(second)
        store.append(third)

        let all = store.load()
        XCTAssertEqual(all.count, 3)
        XCTAssertEqual(all.map(\.cpuPercent), [10, 55, 85])
        XCTAssertEqual(all.map(\.healthScore), [90, 70, 60])
        XCTAssertEqual(all.last?.hardwareModel, "iMac20,2")
        XCTAssertEqual(all.last?.topProcessName, "node")

        let recent = store.load(since: now.addingTimeInterval(-150))
        XCTAssertEqual(recent.map(\.cpuPercent), [55, 85])
        let limited = store.load(limit: 2)
        XCTAssertEqual(limited.map(\.cpuPercent), [55, 85])
        XCTAssertEqual(store.latest()?.cpuPercent, 85)
        XCTAssertEqual(third.memoryFraction, 20.0 / 48.0, accuracy: 0.0001)
        XCTAssertEqual(third.diskUsedFraction, 232.0 / 240.0, accuracy: 0.0001)
    }
}
