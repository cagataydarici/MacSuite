import Darwin
import Foundation

public enum ProcessSortOrder: String, CaseIterable, Identifiable, Sendable {
    case cpu
    case memory
    case name

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpu: return "CPU"
        case .memory: return "Bellek"
        case .name: return "Ad"
        }
    }
}

public struct RunningProcess: Identifiable, Sendable, Hashable {
    public let pid: Int32
    public let parentPID: Int32
    public let name: String
    public let path: String
    public let user: String
    public let uid: UInt32
    public let threads: Int
    public let cpuPercent: Double
    public let memoryBytes: Int64
    public let startTime: Date?
    public let state: String
    public let protectionReason: String?

    public var id: Int32 { pid }
    public var isProtected: Bool { protectionReason != nil }
}

public enum ProcessTerminationError: Error, LocalizedError, Equatable {
    case protected(String)
    case notFound
    case permissionDenied
    case failed(Int32)

    public var errorDescription: String? {
        switch self {
        case .protected(let reason):
            return "Korumalı işlem: \(reason)"
        case .notFound:
            return "İşlem artık çalışmıyor."
        case .permissionDenied:
            return "İzin reddedildi (işlem başka bir kullanıcıya/sisteme ait)."
        case .failed(let code):
            return "İşlem sonlandırılamadı (errno: \(code))."
        }
    }
}

/// Çalışan işlemleri libproc API'leriyle gerçek zamanlı örnekler; kritik sistem süreçlerini korur.
public final class ProcessManager {
    private static let criticalNames: Set<String> = [
        "kernel_task", "launchd", "WindowServer", "loginwindow",
        "opendirectoryd", "syslogd", "powerd", "configd",
        "watchdogd", "mds", "mds_stores", "coreservicesd"
    ]

    private var previousCPUTimes: [Int32: (user: UInt64, system: UInt64)] = [:]
    private var previousSampleTime: Date?
    private var userCache: [UInt32: String] = [:]
    private var pathCache: [Int32: String] = [:]

    public init() {}

    // MARK: - Örnekleme

    public func sample(now: Date = Date()) -> [RunningProcess] {
        let pids = Self.listPIDs()
        let elapsed = previousSampleTime.map { now.timeIntervalSince($0) } ?? 0
        let ownPID = getpid()

        var results: [RunningProcess] = []
        var newTimes: [Int32: (user: UInt64, system: UInt64)] = [:]
        // PATH_MAX tamponu döngü dışında bir kez ayrılır (700+ süreçte tekrar tekrar 16 KB ayırmayı önler).
        let pathBufferSize = 4 * Int(MAXPATHLEN)
        var pathBuffer = [CChar](repeating: 0, count: pathBufferSize)

        for pid in pids where pid > 0 {
            var bsd = proc_bsdinfo()
            let bsdSize = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsd, bsdSize) == bsdSize else { continue }

            let path: String
            if let cached = pathCache[pid] {
                path = cached
            } else {
                let pathLength = proc_pidpath(pid, &pathBuffer, UInt32(pathBufferSize))
                path = pathLength > 0 ? String(cString: pathBuffer) : ""
                if !path.isEmpty { pathCache[pid] = path }
            }

            var comm = Self.stringFromTuple(bsd.pbi_name)
            if comm.isEmpty { comm = Self.stringFromTuple(bsd.pbi_comm) }
            let name = !comm.isEmpty ? comm : (path.isEmpty ? "pid \(pid)" : URL(fileURLWithPath: path).lastPathComponent)

            var cpuPercent = 0.0
            var footprint: Int64 = 0

            var rusage = rusage_info_v2()
            let rusageResult = withUnsafeMutablePointer(to: &rusage) { pointer -> Int32 in
                pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rebound in
                    proc_pid_rusage(pid, RUSAGE_INFO_V2, rebound)
                }
            }
            if rusageResult == 0 {
                footprint = Int64(rusage.ri_phys_footprint)
                let userTime = rusage.ri_user_time
                let systemTime = rusage.ri_system_time
                newTimes[pid] = (userTime, systemTime)
                if let previous = previousCPUTimes[pid], elapsed > 0.05 {
                    let previousTotal = previous.user + previous.system
                    let currentTotal = userTime + systemTime
                    if currentTotal >= previousTotal {
                        let deltaSeconds = Double(currentTotal - previousTotal) / 1_000_000_000.0
                        cpuPercent = deltaSeconds / elapsed * 100.0
                    }
                }
            }

            var task = proc_taskinfo()
            let taskSize = Int32(MemoryLayout<proc_taskinfo>.size)
            let threads: Int
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &task, taskSize) == taskSize {
                threads = Int(task.pti_threadnum)
                if footprint == 0 { footprint = Int64(task.pti_resident_size) }
            } else {
                threads = 0
            }

            let uid = bsd.pbi_uid
            let state = Self.stateText(bsd.pbi_status)
            let startTime = bsd.pbi_start_tvsec > 0
                ? Date(timeIntervalSince1970: TimeInterval(bsd.pbi_start_tvsec))
                : nil

            let protectionReason = Self.protectionReason(pid: pid, name: name, uid: uid, ownPID: ownPID)

            results.append(RunningProcess(
                pid: pid,
                parentPID: Int32(bitPattern: bsd.pbi_ppid),
                name: name,
                path: path,
                user: userName(for: uid),
                uid: uid,
                threads: threads,
                cpuPercent: cpuPercent,
                memoryBytes: footprint,
                startTime: startTime,
                state: state,
                protectionReason: protectionReason
            ))
        }

        previousSampleTime = now
        previousCPUTimes = newTimes
        if pathCache.count > 1000 {
            let activePIDs = Set(results.map(\.pid))
            pathCache = pathCache.filter { activePIDs.contains($0.key) }
        }

        return results.sorted { lhs, rhs in
            if lhs.cpuPercent != rhs.cpuPercent { return lhs.cpuPercent > rhs.cpuPercent }
            if lhs.memoryBytes != rhs.memoryBytes { return lhs.memoryBytes > rhs.memoryBytes }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    // MARK: - Sonlandırma

    public static func protectionReason(pid: Int32, name: String, uid: UInt32, ownPID: Int32 = getpid()) -> String? {
        if pid == 1 { return "PID 1 — launchd (sistem başlatıcı)" }
        if criticalNames.contains(name) { return "Kritik sistem süreci" }
        if pid == ownPID { return "MacSuite'in kendi süreci" }
        if uid == 0 { return "Sistem (root) süreci — ek yetki gerekir" }
        return nil
    }

    /// İşlemi sonlandırır (SIGTERM; force=true ise SIGKILL). Korunan işlemler için her zaman hata döner.
    public static func terminate(_ process: RunningProcess, force: Bool) -> ProcessTerminationError? {
        if let reason = process.protectionReason {
            return .protected(reason)
        }
        let signal = force ? SIGKILL : SIGTERM
        if kill(process.pid, signal) == 0 { return nil }
        switch errno {
        case ESRCH: return .notFound
        case EPERM: return .permissionDenied
        default: return .failed(errno)
        }
    }

    // MARK: - Yardımcılar

    private static func listPIDs() -> [Int32] {
        let required = proc_listallpids(nil, 0)
        let capacity = max(Int(required) + 64, 1024)
        var pids = [Int32](repeating: 0, count: capacity)
        let bufferSize = Int32(capacity * MemoryLayout<Int32>.size)
        let returned = proc_listallpids(&pids, bufferSize)
        guard returned > 0 else { return [] }
        return pids.filter { $0 > 0 }
    }

    private static func stringFromTuple<T>(_ value: T) -> String {
        var copy = value
        return withUnsafeBytes(of: &copy) { raw in
            let bytes = raw.bindMemory(to: UInt8.self)
            let end = bytes.firstIndex(of: 0) ?? bytes.count
            return String(decoding: bytes.prefix(end), as: UTF8.self)
        }
    }

    private func userName(for uid: UInt32) -> String {
        if let cached = userCache[uid] { return cached }
        var name = "\(uid)"
        if let password = getpwuid(uid), let cName = password.pointee.pw_name {
            name = String(cString: cName)
        }
        userCache[uid] = name
        return name
    }

    private static func stateText(_ status: UInt32) -> String {
        switch Int32(status) {
        case SIDL: return "Boşta"
        case SRUN: return "Çalışıyor"
        case SSLEEP: return "Uyuyor"
        case SSTOP: return "Durmuş"
        case SZOMB: return "Zombi"
        default: return "Bilinmiyor"
        }
    }
}
