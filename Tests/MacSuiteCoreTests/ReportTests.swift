import XCTest
@testable import MacSuiteCore

final class ReportTests: XCTestCase {
    private func makeInput(cleanupName: String = "eski-cache") -> ReportInput {
        let memory = MemorySample(
            totalBytes: 48 * 1_073_741_824, usedBytes: 30 * 1_073_741_824, freeBytes: 4 * 1_073_741_824,
            wiredBytes: 3 * 1_073_741_824, compressedBytes: 1 * 1_073_741_824, cachedBytes: 10 * 1_073_741_824,
            swapTotalBytes: 7 * 1_073_741_824, swapUsedBytes: 1 * 1_073_741_824, pressure: .normal
        )
        let disk = DiskSample(totalBytes: 223 * 1_073_741_824, freeBytes: 10 * 1_073_741_824, readBytesPerSecond: 2_000_000, writeBytesPerSecond: 500_000)
        let network = NetworkSample(downloadBytesPerSecond: 1_500_000, uploadBytesPerSecond: 120_000, totalReceivedBytes: 5_000_000_000, totalSentBytes: 900_000_000)
        let cpu = CPUSample(perCore: [12, 34, 56, 78], total: 45)
        let info = SystemInfo(
            macOSVersion: "15.7.5", buildNumber: "24G624", hardwareModel: "TestMac1,1", architecture: "Intel (x86_64)",
            cpuModel: "Test CPU", physicalCores: 4, logicalCores: 8, totalMemoryBytes: 48 * 1_073_741_824,
            uptime: 90_060, loadAverage: [1.5, 2.5, 3.5]
        )
        let snapshot = SystemSnapshot(timestamp: Date(), cpu: cpu, memory: memory, disk: disk, network: network, gpu: GPUSample(name: "Test GPU", usagePercent: nil), info: info)
        let health = HealthScore(score: 82, grade: "İyi", factors: [
            HealthFactor(id: "disk", title: "Disk doluluğu yükseliyor", detail: "Disk kullanımı %86.", penalty: 10)
        ])
        let hardware = HardwareReport(
            capturedAt: Date(), system: info, gpuName: "Test GPU", gpuVRAM: "8 GB", gpuMetal: "Metal 2",
            displays: [DisplayInfo(id: "d1", name: "Test Display", resolution: "1920 x 1080", isMain: true)],
            disk: DiskHardwareInfo(deviceIdentifier: "disk1", model: nil, totalBytes: 223 * 1_073_741_824, smartStatus: "Verified", isSolidState: true, busProtocol: "SATA", isInternal: true),
            battery: nil,
            sensors: [SensorStatus(id: "cpu-temp", title: "CPU Sıcaklığı", value: "—", isAvailable: false, note: "SMC erişimi yok")]
        )
        let security = [
            SecurityCheck(id: "filevault", title: "FileVault", status: .warning, detail: "Disk şifreleme kapalı.", recommendation: "Aç."),
            SecurityCheck(id: "gatekeeper", title: "Gatekeeper", status: .ok, detail: "Etkin.", recommendation: nil)
        ]
        let storage = StorageScanResult(
            generatedAt: Date(),
            volumeTotalBytes: 223 * 1_073_741_824,
            volumeFreeBytes: 10 * 1_073_741_824,
            categories: [
                StorageCategoryResult(id: "android", title: "Android SDK", systemImage: "smartphone", bytes: 14 * 1_073_741_824, displayPath: "~/Library/Android", note: nil, isAccessible: true)
            ],
            largeFiles: [
                LargeFile(path: "/Users/test/Downloads/buyuk.dmg", name: "buyuk.dmg", bytes: 2 * 1_073_741_824, modifiedAt: Date())
            ]
        )
        let startup = [
            StartupItem(id: "user:1", label: "com.example.agent", name: "com.example.agent", path: "/Users/test/Library/LaunchAgents/com.example.agent.plist", program: "/Users/test/bin/agent", kind: .userAgent, publisher: nil, isEnabled: true, isLoaded: true, runAtLoad: true, keepAlive: false, control: .userToggleable, risk: .unsigned, detail: "İmzasız")
        ]
        let processes = [
            RunningProcess(pid: 101, parentPID: 1, name: "light", path: "", user: "test", uid: 501, threads: 2, cpuPercent: 5, memoryBytes: 10_000_000, startTime: nil, state: "Uyuyor", protectionReason: nil),
            RunningProcess(pid: 102, parentPID: 1, name: "heavy", path: "", user: "test", uid: 501, threads: 8, cpuPercent: 75, memoryBytes: 500_000_000, startTime: nil, state: "Çalışıyor", protectionReason: nil)
        ]
        let cleanup = [
            HistoryEntry(date: Date(), name: cleanupName, path: "/tmp/x", category: .cache, byteSize: 5_000_000, status: .movedToTrash, message: "Çöp Kutusu'na taşındı.")
        ]
        let audit = [
            AuditRecord(date: Date(), operation: "app.uninstall", detail: "TestApp", success: true, bytes: 1_000_000)
        ]
        return ReportInput(
            appVersion: "9.9.9",
            system: info,
            snapshot: snapshot,
            health: health,
            hardware: hardware,
            securityChecks: security,
            storage: storage,
            startupItems: startup,
            processes: processes,
            cleanupHistory: cleanup,
            auditLog: audit
        )
    }

    func testReportBuilderAndJSONRoundTrip() throws {
        let document = ReportBuilder.build(makeInput(), now: Date(timeIntervalSince1970: 1_800_000_000))
        let data = try XCTUnwrap(ReportExporter.data(for: document, format: .json))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ReportDocument.self, from: data)

        XCTAssertEqual(decoded.schemaVersion, "1.0")
        XCTAssertEqual(decoded.app.name, "MacSuite")
        XCTAssertEqual(decoded.app.version, "9.9.9")
        XCTAssertEqual(decoded.system.hardwareModel, "TestMac1,1")
        XCTAssertEqual(decoded.health?.score, 82)
        XCTAssertEqual(decoded.metrics?.cpuTotalPercent, 45)
        XCTAssertEqual(decoded.hardware?.displays.count, 1)
        XCTAssertEqual(decoded.security.count, 2)
        XCTAssertEqual(decoded.storage?.categories.count, 1)
        XCTAssertEqual(decoded.storage?.largeFiles.first?.name, "buyuk.dmg")
        XCTAssertEqual(decoded.startup?.count, 1)
        XCTAssertEqual(decoded.topProcesses.count, 2)
        XCTAssertEqual(decoded.topProcesses.first?.name, "heavy", "Süreçler CPU'ya göre azalan sıralanmalı")
        XCTAssertEqual(decoded.cleanupHistory.count, 1)
        XCTAssertEqual(decoded.auditLog.first?.operation, "app.uninstall")

        let json = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(json.contains("\"schemaVersion\""))
        XCTAssertTrue(json.contains("\"generatedAt\""))
    }

    func testCSVExportSectionsAndEscaping() throws {
        let document = ReportBuilder.build(makeInput(cleanupName: "rapor, \"kopya\""))
        let data = try XCTUnwrap(ReportExporter.data(for: document, format: .csv))
        let csv = String(decoding: data, as: UTF8.self)

        XCTAssertTrue(csv.hasPrefix("Bölüm,Öğe,Değer,Ayrıntı\n"))
        XCTAssertTrue(csv.contains("Genel,macOS,15.7.5,Build 24G624"))
        XCTAssertTrue(csv.contains("Sağlık,Puan,82 / 100,İyi"))
        XCTAssertTrue(csv.contains("Güvenlik,FileVault,Dikkat,"))
        XCTAssertTrue(csv.contains("Depolama,Android SDK,14 GB,"))
        XCTAssertTrue(csv.contains("Başlangıç,com.example.agent,Etkin,"))
        XCTAssertTrue(csv.contains("Süreçler,heavy (PID 102),75.0% CPU,"))
        XCTAssertTrue(csv.contains("\"rapor, \"\"kopya\"\"\""), "Virgül ve tırnak içeren alan CSV kurallarına göre kaçırılmalı")
        XCTAssertTrue(csv.contains("Denetim Kaydı,app.uninstall,Başarılı,"))
        XCTAssertGreaterThan(csv.split(separator: "\n").count, 20)

        // Formül enjeksiyonu önlemi: = ile başlayan hücre kesme işaretiyle etkisizleştirilir.
        let formulaDocument = ReportBuilder.build(makeInput(cleanupName: "=HYPERLINK(\"http://example.com\")"))
        let formulaData = try XCTUnwrap(ReportExporter.data(for: formulaDocument, format: .csv))
        let formulaCSV = String(decoding: formulaData, as: UTF8.self)
        XCTAssertTrue(formulaCSV.contains("'=HYPERLINK"), "Formül enjeksiyonu engellenmeli")
    }

    func testHTMLExportEscapesUntrustedText() throws {
        let document = ReportBuilder.build(makeInput(cleanupName: "<script>alert('x')</script>"))
        let data = try XCTUnwrap(ReportExporter.data(for: document, format: .html))
        let html = String(decoding: data, as: UTF8.self)

        XCTAssertTrue(html.contains("<!DOCTYPE html>"))
        XCTAssertTrue(html.contains("MacSuite · Sistem Raporu"))
        XCTAssertTrue(html.contains("Sistem Sağlığı"))
        XCTAssertTrue(html.contains("Test GPU"))
        XCTAssertTrue(html.contains("Android SDK"))
        XCTAssertTrue(html.contains("Güvenlik"))
        XCTAssertTrue(html.contains("Başlangıç Öğeleri"))
        XCTAssertTrue(html.contains("En Yoğun İşlemler"))
        XCTAssertTrue(html.contains("hiçbir veri ağa gönderilmedi"))
        XCTAssertFalse(html.contains("<script>alert('x')</script>"), "HTML özel karakterleri kaçırılmalı")
        XCTAssertTrue(html.contains("&lt;script&gt;alert(&#39;x&#39;)&lt;/script&gt;"))
    }
}
