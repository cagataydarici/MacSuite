import XCTest
@testable import MacSuiteCore

final class SuiteCoreTests: XCTestCase {
    private let fileManager = FileManager.default

    // MARK: - SystemMonitor

    func testSystemMonitorProducesRealMetrics() {
        let monitor = SystemMonitor()
        _ = monitor.sample()
        usleep(300_000)
        let snapshot = monitor.sample()

        XCTAssertFalse(snapshot.info.macOSVersion.isEmpty)
        XCTAssertFalse(snapshot.info.hardwareModel.isEmpty)
        XCTAssertGreaterThan(snapshot.info.logicalCores, 0)
        XCTAssertGreaterThan(snapshot.memory.totalBytes, 0)
        XCTAssertGreaterThan(snapshot.memory.usedBytes, 0)
        XCTAssertLessThanOrEqual(snapshot.memory.usedBytes, snapshot.memory.totalBytes)
        XCTAssertEqual(snapshot.cpu.perCore.count, snapshot.info.logicalCores)
        XCTAssertGreaterThanOrEqual(snapshot.cpu.total, 0)
        XCTAssertLessThanOrEqual(snapshot.cpu.total, 100)
        XCTAssertGreaterThan(snapshot.disk.totalBytes, 0)
        XCTAssertGreaterThanOrEqual(snapshot.disk.readBytesPerSecond, 0)
        XCTAssertGreaterThanOrEqual(snapshot.network.totalReceivedBytes, 0)
        XCTAssertNil(snapshot.gpu.usagePercent, "GPU kullanımı Intel/AMD'de genel API ile ölçülemez; nil olmalı")
    }

    func testHardwareDiagnosticsReport() {
        let report = HardwareDiagnostics().report()
        XCTAssertFalse(report.system.hardwareModel.isEmpty)
        XCTAssertEqual(report.sensors.count, 4)
        XCTAssertTrue(report.sensors.allSatisfy { !$0.isAvailable }, "SMC sensörleri bu sürümde desteklenmiyor olarak işaretlenmeli")
        XCTAssertNotNil(report.disk.smartStatus)
    }

    // MARK: - HealthScore

    private func makeSnapshot(
        diskUsedFraction: Double,
        pressure: MemoryPressureLevel,
        swapUsedBytes: Int64
    ) -> SystemSnapshot {
        let total: Int64 = 100 * 1_073_741_824
        let diskTotal: Int64 = 200 * 1_073_741_824
        let memory = MemorySample(
            totalBytes: total, usedBytes: total / 2, freeBytes: total / 3,
            wiredBytes: total / 8, compressedBytes: 0, cachedBytes: total / 6,
            swapTotalBytes: 4 * 1_073_741_824, swapUsedBytes: swapUsedBytes, pressure: pressure
        )
        let disk = DiskSample(
            totalBytes: diskTotal, freeBytes: Int64(Double(diskTotal) * (1 - diskUsedFraction)),
            readBytesPerSecond: 0, writeBytesPerSecond: 0
        )
        let cpu = CPUSample(perCore: [10, 10, 10, 10], total: 10)
        let network = NetworkSample(downloadBytesPerSecond: 0, uploadBytesPerSecond: 0, totalReceivedBytes: 0, totalSentBytes: 0)
        let gpu = GPUSample(name: "Test GPU", usagePercent: nil)
        let info = SystemInfo(
            macOSVersion: "15.0", buildNumber: "test", hardwareModel: "TestMac", architecture: "x86_64",
            cpuModel: "Test CPU", physicalCores: 4, logicalCores: 8, totalMemoryBytes: total,
            uptime: 100, loadAverage: [0.1, 0.1, 0.1]
        )
        return SystemSnapshot(timestamp: Date(), cpu: cpu, memory: memory, disk: disk, network: network, gpu: gpu, info: info)
    }

    func testHealthScorePerfectAndWorstCase() {
        let healthy = makeSnapshot(diskUsedFraction: 0.5, pressure: .normal, swapUsedBytes: 0)
        let perfect = HealthCalculator.evaluate(snapshot: healthy, reclaimableBytes: 0, smartStatus: "Verified", batteryHealthPercent: nil)
        XCTAssertEqual(perfect.score, 100)
        XCTAssertEqual(perfect.grade, "Mükemmel")
        XCTAssertTrue(perfect.factors.isEmpty)

        let bad = makeSnapshot(diskUsedFraction: 0.96, pressure: .critical, swapUsedBytes: 2 * 1_073_741_824)
        let score = HealthCalculator.evaluate(
            snapshot: bad,
            reclaimableBytes: 6 * 1_073_741_824,
            smartStatus: "Failing",
            batteryHealthPercent: 70
        )
        // 100 - 30 (disk) - 20 (bellek) - 5 (swap) - 5 (temizlenebilir) - 15 (SMART) - 10 (pil) = 15
        XCTAssertEqual(score.score, 15)
        XCTAssertEqual(score.grade, "Kritik")
        XCTAssertEqual(Set(score.factors.map(\.id)), ["disk", "memory-pressure", "swap", "junk", "smart", "battery"])
    }

    // MARK: - ProcessManager

    func testProcessManagerFindsOwnProcessAndProtections() {
        let manager = ProcessManager()
        _ = manager.sample()
        usleep(250_000)
        let processes = manager.sample()

        XCTAssertGreaterThan(processes.count, 5)
        let own = processes.first { $0.pid == getpid() }
        XCTAssertNotNil(own, "Kendi test sürecimiz listede olmalı")
        XCTAssertGreaterThan(own?.memoryBytes ?? 0, 0)
        XCTAssertEqual(own?.protectionReason, "MacSuite'in kendi süreci")

        XCTAssertNotNil(ProcessManager.protectionReason(pid: 1, name: "launchd", uid: 0))
        XCTAssertNotNil(ProcessManager.protectionReason(pid: 999, name: "WindowServer", uid: 88))
        XCTAssertNotNil(ProcessManager.protectionReason(pid: 999, name: "some-daemon", uid: 0))
        XCTAssertNil(ProcessManager.protectionReason(pid: 999, name: "Safari", uid: 501))

        let fakeProtected = RunningProcess(
            pid: getpid(), parentPID: 1, name: "test", path: "", user: "test", uid: 501,
            threads: 1, cpuPercent: 0, memoryBytes: 0, startTime: nil, state: "Çalışıyor",
            protectionReason: "Korumalı test"
        )
        XCTAssertEqual(ProcessManager.terminate(fakeProtected, force: true), .protected("Korumalı test"))
    }

    // MARK: - StorageAnalyzer

    func testStorageAnalyzerCategoriesAndLargeFiles() throws {
        let tempHome = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteStorage-\(UUID().uuidString)", isDirectory: true)
        defer { try? fileManager.removeItem(at: tempHome) }
        try fileManager.createDirectory(at: tempHome.appendingPathComponent("Downloads"), withIntermediateDirectories: true)
        try fileManager.createDirectory(at: tempHome.appendingPathComponent("Documents"), withIntermediateDirectories: true)
        try fileManager.createDirectory(at: tempHome.appendingPathComponent("Library/Caches/App"), withIntermediateDirectories: true)
        try Data(repeating: 0xAA, count: 2 * 1024 * 1024).write(to: tempHome.appendingPathComponent("Downloads/big.bin"))
        try Data(repeating: 0xBB, count: 1024).write(to: tempHome.appendingPathComponent("Documents/note.txt"))
        try Data(repeating: 0xCC, count: 4096).write(to: tempHome.appendingPathComponent("Library/Caches/App/cache.bin"))

        let analyzer = StorageAnalyzer(home: tempHome)
        let result = analyzer.scan(options: StorageScanOptions(
            largeFileThresholdBytes: 1024 * 1024,
            includeApplications: false,
            maxLargeFiles: 10
        ))

        let downloads = try XCTUnwrap(result.categories.first { $0.id == "downloads" })
        XCTAssertGreaterThanOrEqual(downloads.bytes, 2 * 1024 * 1024)
        XCTAssertTrue(downloads.isAccessible)

        let caches = try XCTUnwrap(result.categories.first { $0.id == "caches" })
        XCTAssertGreaterThanOrEqual(caches.bytes, 4096)

        XCTAssertEqual(result.largeFiles.count, 1)
        XCTAssertEqual(result.largeFiles.first?.name, "big.bin")
        XCTAssertFalse(result.categories.contains { $0.id == "applications" })
    }

    // MARK: - AppUninstaller

    func testAppUninstallerPlanAndUninstallWithInjectedTrash() throws {
        let tempHome = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteUninstall-\(UUID().uuidString)", isDirectory: true)
        defer { try? fileManager.removeItem(at: tempHome) }

        let appURL = tempHome.appendingPathComponent("Applications/TestApp.app")
        let contents = appURL.appendingPathComponent("Contents")
        try fileManager.createDirectory(at: contents.appendingPathComponent("MacOS"), withIntermediateDirectories: true)
        let plist: [String: Any] = [
            "CFBundleIdentifier": "com.example.testapp",
            "CFBundleName": "TestApp",
            "CFBundleShortVersionString": "1.2.3",
            "CFBundlePackageType": "APPL"
        ]
        let plistData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try plistData.write(to: contents.appendingPathComponent("Info.plist"))
        try Data(repeating: 0x01, count: 64 * 1024).write(to: contents.appendingPathComponent("MacOS/TestApp"))

        let support = tempHome.appendingPathComponent("Library/Application Support/com.example.testapp")
        try fileManager.createDirectory(at: support, withIntermediateDirectories: true)
        try Data(repeating: 0x02, count: 8192).write(to: support.appendingPathComponent("data.bin"))
        try fileManager.createDirectory(at: tempHome.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        try Data(repeating: 0x03, count: 512).write(to: tempHome.appendingPathComponent("Library/Preferences/com.example.testapp.plist"))
        let cache = tempHome.appendingPathComponent("Library/Caches/com.example.testapp")
        try fileManager.createDirectory(at: cache, withIntermediateDirectories: true)
        try Data(repeating: 0x04, count: 4096).write(to: cache.appendingPathComponent("cache.bin"))

        let fakeTrash = tempHome.appendingPathComponent("FakeTrash", isDirectory: true)
        try fileManager.createDirectory(at: fakeTrash, withIntermediateDirectories: true)

        let uninstaller = AppUninstaller(
            home: tempHome,
            trashMover: { url in
                let destination = fakeTrash.appendingPathComponent("\(UUID().uuidString)-\(url.lastPathComponent)")
                try FileManager.default.moveItem(at: url, to: destination)
                return destination
            }
        )

        let apps = uninstaller.installedApps(roots: [tempHome.appendingPathComponent("Applications")])
        let app = try XCTUnwrap(apps.first { $0.bundleID == "com.example.testapp" })
        XCTAssertEqual(app.name, "TestApp")
        XCTAssertEqual(app.version, "1.2.3")
        XCTAssertFalse(app.isSystem)
        XCTAssertGreaterThan(app.bytes, 0)

        let plan = uninstaller.plan(for: app)
        XCTAssertEqual(Set(plan.leftovers.map(\.kind)), ["Application Support", "Preferences", "Caches"])
        XCTAssertGreaterThan(plan.totalBytes, app.bytes)

        let result = try uninstaller.uninstall(plan: plan)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.movedPaths.count, 4)
        XCTAssertFalse(fileManager.fileExists(atPath: appURL.path))
        XCTAssertFalse(fileManager.fileExists(atPath: support.path))
        XCTAssertFalse(fileManager.fileExists(atPath: cache.path))

        let systemApp = InstalledApp(
            name: "Safari", bundleID: "com.apple.Safari", version: "1", path: "/System/Applications/Safari.app",
            bytes: 1, modifiedAt: nil, isSystem: true
        )
        XCTAssertThrowsError(try uninstaller.uninstall(plan: AppUninstallPlan(app: systemApp, leftovers: []))) { error in
            XCTAssertEqual(error as? UninstallError, .protectedSystemApp("Safari"))
        }
    }

    // MARK: - SecurityAuditor

    func testSecurityAuditorReturnsChecks() {
        let checks = SecurityAuditor().run()
        XCTAssertEqual(Set(checks.map(\.id)), ["filevault", "firewall", "gatekeeper", "sip"])
        XCTAssertTrue(checks.allSatisfy { !$0.detail.isEmpty })
    }

    // MARK: - MetricsHistory & ChartWindow

    func testMetricsHistoryStoreAndChartWindow() {
        let tempHome = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteMetrics-\(UUID().uuidString)", isDirectory: true)
        defer { try? fileManager.removeItem(at: tempHome) }
        let store = MetricsHistoryStore(home: tempHome)
        let now = Date()
        let p1 = MetricPoint(timestamp: now.addingTimeInterval(-7200), cpuPercent: 10, memoryUsedBytes: 100, downloadBytesPerSecond: 1, uploadBytesPerSecond: 1)
        let p2 = MetricPoint(timestamp: now.addingTimeInterval(-600), cpuPercent: 20, memoryUsedBytes: 200, downloadBytesPerSecond: 2, uploadBytesPerSecond: 2)
        let p3 = MetricPoint(timestamp: now.addingTimeInterval(-30), cpuPercent: 30, memoryUsedBytes: 300, downloadBytesPerSecond: 3, uploadBytesPerSecond: 3)
        store.appendMinuteSample(p1)
        store.appendMinuteSample(p2)
        store.appendMinuteSample(p3)

        let loaded = store.load(since: now.addingTimeInterval(-3600))
        XCTAssertEqual(loaded.map(\.cpuPercent), [20, 30])

        let live = [p2, p3]
        XCTAssertEqual(ChartWindow.minute1.points(live: live, persisted: loaded, now: now).map(\.cpuPercent), [30])
        XCTAssertEqual(ChartWindow.hour24.points(live: live, persisted: loaded, now: now).map(\.cpuPercent), [20, 30])
    }

    // MARK: - AuditLog

    func testAuditLogAppendAndLoad() {
        let tempHome = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteAudit-\(UUID().uuidString)", isDirectory: true)
        defer { try? fileManager.removeItem(at: tempHome) }
        let log = AuditLog(home: tempHome)
        log.append(AuditRecord(operation: "test.op", detail: "deneme", success: true, bytes: 42))
        log.append(AuditRecord(operation: "test.fail", detail: "hata", success: false))
        let records = log.load()
        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(records.first?.operation, "test.op")
        XCTAssertEqual(records.first?.bytes, 42)
        XCTAssertEqual(records.last?.success, false)
    }
}
