import Foundation
import IOKit
import Metal

public struct DisplayInfo: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let resolution: String
    public let isMain: Bool
}

public struct BatteryInfo: Sendable {
    public let isPresent: Bool
    public let isCharging: Bool
    public let isPluggedIn: Bool
    public let currentCapacityPercent: Double?
    public let healthPercent: Double?
    public let cycleCount: Int?
}

public struct DiskHardwareInfo: Sendable {
    public let deviceIdentifier: String?
    public let model: String?
    public let totalBytes: Int64?
    public let smartStatus: String?
    public let isSolidState: Bool?
    public let busProtocol: String?
    public let isInternal: Bool?
}

public struct SensorStatus: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let value: String
    public let isAvailable: Bool
    public let note: String
}

public struct HardwareReport: Sendable {
    public let capturedAt: Date
    public let system: SystemInfo
    public let gpuName: String?
    public let gpuVRAM: String?
    public let gpuMetal: String?
    public let displays: [DisplayInfo]
    public let disk: DiskHardwareInfo
    public let battery: BatteryInfo?
    public let sensors: [SensorStatus]
}

/// Donanım bilgilerini resmi API'lerden (sysctl, IOKit, Metal, diskutil, system_profiler) toplar.
/// Erişilemeyen sensörler için tahmini değer üretmez; durumu açıkça "desteklenmiyor" olarak bildirir.
public struct HardwareDiagnostics {
    public init() {}

    public func report() -> HardwareReport {
        let system = SystemInfoProvider.current()
        let parsedDisplays = parseDisplays()
        let gpuName = parsedDisplays.gpuName ?? MTLCreateSystemDefaultDevice()?.name
        let disk = readDiskInfo()
        let battery = readBattery()

        let sensors: [SensorStatus] = [
            SensorStatus(
                id: "cpu-temp",
                title: "CPU Sıcaklığı",
                value: "—",
                isAvailable: false,
                note: "AppleSMC özel anahtar erişimi gerektirir; bu sürümde etkin değil."
            ),
            SensorStatus(
                id: "gpu-temp",
                title: "GPU Sıcaklığı",
                value: "—",
                isAvailable: false,
                note: "GPU sensör erişimi bu sürümde etkin değil."
            ),
            SensorStatus(
                id: "fans",
                title: "Fan Devri",
                value: "—",
                isAvailable: false,
                note: "SMC fan anahtarları bu sürümde okunmuyor."
            ),
            SensorStatus(
                id: "battery-temp",
                title: "Pil Sıcaklığı",
                value: "—",
                isAvailable: false,
                note: battery == nil ? "Pil algılanmadı (masaüstü Mac)." : "Pil sensörü bu sürümde okunmuyor."
            )
        ]

        return HardwareReport(
            capturedAt: Date(),
            system: system,
            gpuName: gpuName,
            gpuVRAM: parsedDisplays.vram,
            gpuMetal: parsedDisplays.metal,
            displays: parsedDisplays.displays,
            disk: disk,
            battery: battery,
            sensors: sensors
        )
    }

    // MARK: - system_profiler (GPU + ekranlar)

    private func parseDisplays() -> (gpuName: String?, vram: String?, metal: String?, displays: [DisplayInfo]) {
        guard let text = Self.runProcess("/usr/sbin/system_profiler", ["SPDisplaysDataType"]) else {
            return (nil, nil, nil, [])
        }

        var gpuName: String?
        var vram: String?
        var metal: String?
        var displays: [DisplayInfo] = []
        var currentDisplay: (name: String, resolution: String, isMain: Bool)?
        var inDisplays = false

        func flushDisplay() {
            if let currentDisplay {
                displays.append(DisplayInfo(
                    id: "\(currentDisplay.name)-\(displays.count)",
                    name: currentDisplay.name,
                    resolution: currentDisplay.resolution,
                    isMain: currentDisplay.isMain
                ))
            }
            currentDisplay = nil
        }

        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            if trimmed == "Displays:" {
                inDisplays = true
                continue
            }
            let parts = trimmed.split(separator: ":", maxSplits: 1).map {
                String($0).trimmingCharacters(in: .whitespaces)
            }

            if inDisplays {
                if trimmed.hasSuffix(":"), parts.count == 1 {
                    flushDisplay()
                    currentDisplay = (parts[0], "—", false)
                } else if parts.count == 2 {
                    let key = parts[0].lowercased()
                    let value = parts[1]
                    if key == "resolution" {
                        currentDisplay?.resolution = value
                    } else if key == "main display" {
                        currentDisplay?.isMain = value.lowercased().hasPrefix("yes")
                    }
                }
            } else {
                if trimmed.hasSuffix(":"), parts.count == 1 {
                    let name = parts[0]
                    if !name.lowercased().contains("graphics"), !name.lowercased().contains("displays") {
                        gpuName = name
                    }
                } else if parts.count == 2 {
                    let key = parts[0].lowercased()
                    let value = parts[1]
                    if key.contains("chipset model") {
                        gpuName = value
                    } else if key.contains("vram") {
                        vram = value
                    } else if key.contains("metal") {
                        metal = value
                    }
                }
            }
        }
        flushDisplay()
        return (gpuName, vram, metal, displays)
    }

    // MARK: - Disk (diskutil -plist)

    private func readDiskInfo() -> DiskHardwareInfo {
        var identifier: String?
        var model: String?
        var total: Int64?
        var smart: String?
        var ssd: Bool?
        var bus: String?
        var isInternal: Bool?

        if let text = Self.runProcess("/usr/sbin/diskutil", ["info", "-plist", "/"]),
           let data = text.data(using: .utf8),
           let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
            identifier = (plist["ParentWholeDisk"] as? String) ?? (plist["DeviceIdentifier"] as? String)
            model = (plist["DeviceModel"] as? String) ?? (plist["MediaName"] as? String)
            if let size = plist["TotalSize"] as? NSNumber { total = size.int64Value }
            smart = plist["SMARTStatus"] as? String
            if let value = plist["SolidState"] as? NSNumber { ssd = value.boolValue }
            bus = plist["BusProtocol"] as? String
            if let value = plist["Internal"] as? NSNumber { isInternal = value.boolValue }
        }

        return DiskHardwareInfo(
            deviceIdentifier: identifier,
            model: model,
            totalBytes: total,
            smartStatus: smart,
            isSolidState: ssd,
            busProtocol: bus,
            isInternal: isInternal
        )
    }

    // MARK: - Pil (IOKit AppleSmartBattery)

    private func readBattery() -> BatteryInfo? {
        guard let matching = IOServiceMatching("AppleSmartBattery") else { return nil }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        func property(_ key: String) -> Any? {
            IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        }

        let current = (property("CurrentCapacity") as? NSNumber)?.intValue
        let maxCapacity = (property("MaxCapacity") as? NSNumber)?.intValue
        let designCapacity = (property("DesignCapacity") as? NSNumber)?.intValue
        let cycleCount = (property("CycleCount") as? NSNumber)?.intValue
        let isCharging = (property("IsCharging") as? NSNumber)?.boolValue ?? false
        let isPluggedIn = (property("ExternalConnected") as? NSNumber)?.boolValue ?? false

        let currentPercent: Double? = {
            guard let current else { return nil }
            if current <= 100 { return Double(current) }
            guard let maxCapacity, maxCapacity > 0 else { return nil }
            return min(100, Double(current) / Double(maxCapacity) * 100)
        }()

        let healthPercent: Double? = {
            guard let designCapacity, designCapacity > 0, let maxCapacity, maxCapacity > 0 else { return nil }
            let ratio = Double(maxCapacity) / Double(designCapacity) * 100
            return ratio > 150 ? nil : min(100, ratio)
        }()

        return BatteryInfo(
            isPresent: true,
            isCharging: isCharging,
            isPluggedIn: isPluggedIn,
            currentCapacityPercent: currentPercent,
            healthPercent: healthPercent,
            cycleCount: cycleCount
        )
    }

    // MARK: - Yardımcı

    static func runProcess(_ path: String, _ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = Pipe()
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
