import XCTest
@testable import MacSuiteCore

final class MenuBarSummaryTests: XCTestCase {
    private func makeSnapshot(
        cpuPercent: Double = 42.3,
        memoryUsed: Int64 = 50 * 1_073_741_824,
        memoryTotal: Int64 = 100 * 1_073_741_824,
        down: Double = 1_572_864,
        up: Double = 524_288,
        diskTotal: Int64 = 200 * 1_073_741_824,
        diskFree: Int64 = 10 * 1_073_741_824
    ) -> SystemSnapshot {
        let memory = MemorySample(
            totalBytes: memoryTotal, usedBytes: memoryUsed, freeBytes: 0, wiredBytes: 0,
            compressedBytes: 0, cachedBytes: 0, swapTotalBytes: 0, swapUsedBytes: 0, pressure: .normal
        )
        let disk = DiskSample(totalBytes: diskTotal, freeBytes: diskFree, readBytesPerSecond: 0, writeBytesPerSecond: 0)
        let network = NetworkSample(downloadBytesPerSecond: down, uploadBytesPerSecond: up, totalReceivedBytes: 0, totalSentBytes: 0)
        let info = SystemInfo(
            macOSVersion: "15.0", buildNumber: "test", hardwareModel: "TestMac", architecture: "x86_64",
            cpuModel: "Test CPU", physicalCores: 4, logicalCores: 8, totalMemoryBytes: memoryTotal,
            uptime: 1, loadAverage: []
        )
        return SystemSnapshot(
            timestamp: Date(), cpu: CPUSample(perCore: [42.3], total: cpuPercent), memory: memory,
            disk: disk, network: network, gpu: GPUSample(name: "Test GPU", usagePercent: nil), info: info
        )
    }

    func testLabelFormatsCpuAndMemory() {
        let label = MenuBarSummary.label(snapshot: makeSnapshot(), metrics: [.cpu, .memory])
        XCTAssertEqual(label, "CPU 42% · RAM 50%")
    }

    func testLabelFormatsNetworkDiskAndGPU() {
        let label = MenuBarSummary.label(snapshot: makeSnapshot(), metrics: [.network, .disk, .gpu])
        XCTAssertEqual(label, "↓ 1.5M/s ↑ 512K/s · Disk 10G · GPU —")
    }

    func testLabelEmptyAndCompactFormatters() {
        let snapshot = makeSnapshot()
        XCTAssertEqual(MenuBarSummary.label(snapshot: snapshot, metrics: []), "")
        XCTAssertEqual(MenuBarSummary.compactBytes(0), "0B")
        XCTAssertEqual(MenuBarSummary.compactBytes(1536), "1.5K")
        XCTAssertEqual(MenuBarSummary.compactBytes(1024 * 1024), "1M")
        XCTAssertEqual(MenuBarSummary.compactRate(0), "0B/s")
        XCTAssertEqual(MenuBarSummary.compactBytes(2 * 1_073_741_824), "2G")
    }
}
