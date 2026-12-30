import Darwin
import Foundation
import IOKit
import Metal

// MARK: - Örnek veri modelleri

public struct CPUSample: Sendable {
    public let perCore: [Double]
    public let total: Double

    public init(perCore: [Double], total: Double) {
        self.perCore = perCore
        self.total = total
    }
}

public enum MemoryPressureLevel: String, Sendable {
    case normal = "Normal"
    case warning = "Uyarı"
    case critical = "Kritik"
    case unknown = "Bilinmiyor"
}

public struct MemorySample: Sendable {
    public let totalBytes: Int64
    public let usedBytes: Int64
    public let freeBytes: Int64
    public let wiredBytes: Int64
    public let compressedBytes: Int64
    public let cachedBytes: Int64
    public let swapTotalBytes: Int64
    public let swapUsedBytes: Int64
    public let pressure: MemoryPressureLevel
}

public struct DiskSample: Sendable {
    public let totalBytes: Int64
    public let freeBytes: Int64
    public let readBytesPerSecond: Double
    public let writeBytesPerSecond: Double

    public var usedBytes: Int64 { max(0, totalBytes - freeBytes) }
}

public struct NetworkSample: Sendable {
    public let downloadBytesPerSecond: Double
    public let uploadBytesPerSecond: Double
    public let totalReceivedBytes: Int64
    public let totalSentBytes: Int64
}

public struct GPUSample: Sendable {
    public let name: String?
    /// macOS Intel/AMD sürücülerinde genel kullanıma açık bir GPU kullanım API'si yoktur; nil = desteklenmiyor.
    public let usagePercent: Double?
}

public struct SystemInfo: Sendable {
    public let macOSVersion: String
    public let buildNumber: String
    public let hardwareModel: String
    public let architecture: String
    public let cpuModel: String
    public let physicalCores: Int
    public let logicalCores: Int
    public let totalMemoryBytes: Int64
    public let uptime: TimeInterval
    public let loadAverage: [Double]
}

public struct SystemSnapshot: Sendable {
    public let timestamp: Date
    public let cpu: CPUSample
    public let memory: MemorySample
    public let disk: DiskSample
    public let network: NetworkSample
    public let gpu: GPUSample
    public let info: SystemInfo
}

// MARK: - Sistem bilgisi

public enum SystemInfoProvider {
    public static func current() -> SystemInfo {
        let processInfo = ProcessInfo.processInfo
        let version = processInfo.operatingSystemVersion
        let macOSVersion = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        let build = sysctlString("kern.osversion") ?? "—"
        let model = sysctlString("hw.model") ?? "Mac"
        let cpu = sysctlString("machdep.cpu.brand_string") ?? sysctlString("hw.model") ?? "Bilinmiyor"
        #if arch(arm64)
        let architecture = "Apple Silicon (arm64)"
        #elseif arch(x86_64)
        let architecture = "Intel (x86_64)"
        #else
        let architecture = "Bilinmiyor"
        #endif
        let physical = Int(sysctlInt64("hw.physicalcpu") ?? 0)
        let logical = Int(sysctlInt64("hw.logicalcpu") ?? 0)
        let memory = sysctlInt64("hw.memsize") ?? 0

        var loads = [Double](repeating: 0, count: 3)
        let loadCount = getloadavg(&loads, 3)
        let loadAverage = loadCount > 0 ? Array(loads.prefix(Int(loadCount))) : []

        return SystemInfo(
            macOSVersion: macOSVersion,
            buildNumber: build,
            hardwareModel: model,
            architecture: architecture,
            cpuModel: cpu,
            physicalCores: physical,
            logicalCores: logical,
            totalMemoryBytes: memory,
            uptime: processInfo.systemUptime,
            loadAverage: loadAverage
        )
    }

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static func sysctlInt64(_ name: String) -> Int64? {
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return value
    }
}

// MARK: - Canlı sistem monitörü

/// Gerçek zamanlı CPU, bellek, disk, ağ ve GPU örnekleri üretir.
/// Tüm değerler Apple'ın resmi çekirdek/IOKit/Metal API'lerinden okunur; desteklenmeyen metrikler nil bırakılır.
public final class SystemMonitor {
    private var previousTicks: [[UInt64]]?
    private var previousDiskCounters: (read: Int64, write: Int64)?
    private var previousDiskTime: Date?
    private var previousNetworkCounters: (rx: Int64, tx: Int64)?
    private var previousNetworkTime: Date?
    /// Metal cihaz adı her örnekte yeniden sorgulanmaz (MTLCreateSystemDefaultDevice pahalıdır).
    private lazy var cachedGPUName: String? = MTLCreateSystemDefaultDevice()?.name

    public init() {}

    public func sample(now: Date = Date()) -> SystemSnapshot {
        SystemSnapshot(
            timestamp: now,
            cpu: sampleCPU(),
            memory: sampleMemory(),
            disk: sampleDisk(now: now),
            network: sampleNetwork(now: now),
            gpu: sampleGPU(),
            info: SystemInfoProvider.current()
        )
    }

    // MARK: CPU

    private func sampleCPU() -> CPUSample {
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &info, &infoCount)
        guard result == KERN_SUCCESS, let info else {
            return CPUSample(perCore: [], total: 0)
        }
        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        }

        let coreCount = Int(cpuCount)
        let loadInfo = info.withMemoryRebound(to: processor_cpu_load_info.self, capacity: coreCount) { pointer in
            Array(UnsafeBufferPointer(start: pointer, count: coreCount))
        }
        // [user, system, idle, nice]
        let ticks: [[UInt64]] = loadInfo.map { load in
            let t = load.cpu_ticks
            return [UInt64(t.0), UInt64(t.1), UInt64(t.2), UInt64(t.3)]
        }

        let previous = previousTicks
        previousTicks = ticks

        guard let previous, previous.count == ticks.count else {
            return CPUSample(perCore: Array(repeating: 0, count: ticks.count), total: 0)
        }

        var perCore: [Double] = []
        var totalBusy = 0.0
        var totalAll = 0.0
        for (index, current) in ticks.enumerated() {
            let old = previous[index]
            func delta(_ i: Int) -> Double {
                current[i] >= old[i] ? Double(current[i] - old[i]) : 0
            }
            let user = delta(0)
            let system = delta(1)
            let idle = delta(2)
            let nice = delta(3)
            let busy = user + system + nice
            let all = busy + idle
            perCore.append(all > 0 ? min(100, busy / all * 100) : 0)
            totalBusy += busy
            totalAll += all
        }
        let total = totalAll > 0 ? min(100, totalBusy / totalAll * 100) : 0
        return CPUSample(perCore: perCore, total: total)
    }

    // MARK: Bellek

    private func sampleMemory() -> MemorySample {
        let total = SystemInfoProvider.sysctlInt64("hw.memsize") ?? 0

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let page = Int64(pageSize == 0 ? 4096 : pageSize)

        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPointer, &count)
            }
        }

        var used: Int64 = 0
        var wired: Int64 = 0
        var compressed: Int64 = 0
        var cached: Int64 = 0
        var free: Int64 = 0

        if result == KERN_SUCCESS {
            wired = Int64(stats.wire_count) * page
            compressed = Int64(stats.compressor_page_count) * page
            let purgeable = Int64(stats.purgeable_count) * page
            let internalPages = Int64(stats.internal_page_count) * page
            let externalPages = Int64(stats.external_page_count) * page
            let appMemory = max(0, internalPages - purgeable)
            used = min(total, appMemory + wired + compressed)
            cached = max(0, externalPages + purgeable)
            free = max(0, total - used - cached)
        }

        // Swap
        var swap = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.size
        let swapOK = sysctlbyname("vm.swapusage", &swap, &swapSize, nil, 0) == 0
        let swapTotal = swapOK ? Int64(swap.xsu_total) : 0
        let swapUsed = swapOK ? Int64(swap.xsu_used) : 0

        // Bellek baskısı (kern.memorystatus_vm_pressure_level)
        var pressure = MemoryPressureLevel.unknown
        var level: Int32 = 0
        var levelSize = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &levelSize, nil, 0) == 0 {
            switch level {
            case 1: pressure = .normal
            case 2: pressure = .warning
            case 4: pressure = .critical
            default: pressure = .unknown
            }
        }

        return MemorySample(
            totalBytes: total,
            usedBytes: used,
            freeBytes: free,
            wiredBytes: wired,
            compressedBytes: compressed,
            cachedBytes: cached,
            swapTotalBytes: swapTotal,
            swapUsedBytes: swapUsed,
            pressure: pressure
        )
    }

    // MARK: Disk

    private func sampleDisk(now: Date) -> DiskSample {
        let capacity = StorageAnalyzer.volumeInfo()
        var readSpeed = 0.0
        var writeSpeed = 0.0

        if let counters = Self.diskIOCounters() {
            if let previous = previousDiskCounters, let previousTime = previousDiskTime {
                let dt = now.timeIntervalSince(previousTime)
                if dt > 0.05 {
                    readSpeed = Double(max(0, counters.read - previous.read)) / dt
                    writeSpeed = Double(max(0, counters.write - previous.write)) / dt
                }
            }
            previousDiskCounters = counters
            previousDiskTime = now
        }

        return DiskSample(
            totalBytes: capacity.total,
            freeBytes: capacity.free,
            readBytesPerSecond: readSpeed,
            writeBytesPerSecond: writeSpeed
        )
    }

    private static func diskIOCounters() -> (read: Int64, write: Int64)? {
        guard let matching = IOServiceMatching("IOBlockStorageDriver") else { return nil }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }

        var read: Int64 = 0
        var write: Int64 = 0
        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let unmanaged = IORegistryEntryCreateCFProperty(service, "Statistics" as CFString, kCFAllocatorDefault, 0) {
                let value = unmanaged.takeRetainedValue()
                if let stats = value as? [String: Any] {
                    if let number = stats["Bytes (Read)"] as? NSNumber { read += number.int64Value }
                    if let number = stats["Bytes (Write)"] as? NSNumber { write += number.int64Value }
                }
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return (read, write)
    }

    // MARK: Ağ

    private func sampleNetwork(now: Date) -> NetworkSample {
        var downloadSpeed = 0.0
        var uploadSpeed = 0.0
        var totalReceived: Int64 = 0
        var totalSent: Int64 = 0

        if let counters = Self.networkCounters() {
            totalReceived = counters.rx
            totalSent = counters.tx
            if let previous = previousNetworkCounters, let previousTime = previousNetworkTime {
                let dt = now.timeIntervalSince(previousTime)
                if dt > 0.05 {
                    downloadSpeed = Double(max(0, counters.rx - previous.rx)) / dt
                    uploadSpeed = Double(max(0, counters.tx - previous.tx)) / dt
                }
            }
            previousNetworkCounters = counters
            previousNetworkTime = now
        }

        return NetworkSample(
            downloadBytesPerSecond: downloadSpeed,
            uploadBytesPerSecond: uploadSpeed,
            totalReceivedBytes: totalReceived,
            totalSentBytes: totalSent
        )
    }

    private static func networkCounters() -> (rx: Int64, tx: Int64)? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        var received: Int64 = 0
        var sent: Int64 = 0
        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let current = pointer {
            let flags = Int32(current.pointee.ifa_flags)
            if (flags & IFF_UP) != 0, (flags & IFF_LOOPBACK) == 0, let data = current.pointee.ifa_data {
                let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                received += Int64(networkData.ifi_ibytes)
                sent += Int64(networkData.ifi_obytes)
            }
            pointer = current.pointee.ifa_next
        }
        return (received, sent)
    }

    // MARK: GPU

    private func sampleGPU() -> GPUSample {
        GPUSample(name: cachedGPUName, usagePercent: nil)
    }
}
