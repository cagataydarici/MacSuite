import Foundation

public struct SystemSnapshotRecord: Codable, Sendable, Identifiable, Hashable {
    public let timestamp: Date
    public let healthScore: Int
    public let cpuPercent: Double
    public let memoryUsedBytes: Int64
    public let memoryTotalBytes: Int64
    public let diskFreeBytes: Int64
    public let diskTotalBytes: Int64
    public let swapUsedBytes: Int64
    public let processCount: Int
    public let topProcessName: String?
    public let topProcessCPU: Double?
    public let hardwareModel: String
    public let macOSVersion: String
    public let smartStatus: String?
    public let batteryHealthPercent: Double?

    public var id: Double { timestamp.timeIntervalSince1970 }

    public var memoryFraction: Double {
        guard memoryTotalBytes > 0 else { return 0 }
        return min(1, max(0, Double(memoryUsedBytes) / Double(memoryTotalBytes)))
    }

    public var diskUsedFraction: Double {
        guard diskTotalBytes > 0 else { return 0 }
        return min(1, max(0, Double(diskTotalBytes - diskFreeBytes) / Double(diskTotalBytes)))
    }

    public init(
        timestamp: Date,
        healthScore: Int,
        cpuPercent: Double,
        memoryUsedBytes: Int64,
        memoryTotalBytes: Int64,
        diskFreeBytes: Int64,
        diskTotalBytes: Int64,
        swapUsedBytes: Int64,
        processCount: Int,
        topProcessName: String?,
        topProcessCPU: Double?,
        hardwareModel: String,
        macOSVersion: String,
        smartStatus: String?,
        batteryHealthPercent: Double?
    ) {
        self.timestamp = timestamp
        self.healthScore = healthScore
        self.cpuPercent = cpuPercent
        self.memoryUsedBytes = memoryUsedBytes
        self.memoryTotalBytes = memoryTotalBytes
        self.diskFreeBytes = diskFreeBytes
        self.diskTotalBytes = diskTotalBytes
        self.swapUsedBytes = swapUsedBytes
        self.processCount = processCount
        self.topProcessName = topProcessName
        self.topProcessCPU = topProcessCPU
        self.hardwareModel = hardwareModel
        self.macOSVersion = macOSVersion
        self.smartStatus = smartStatus
        self.batteryHealthPercent = batteryHealthPercent
    }
}

/// Sistem durumu anlık görüntüleri arşivi: `~/Library/Application Support/MacSuite/system-history.jsonl`.
/// Satır başına bir JSON kaydı; okuma sırasında bozuk satırlar atlanır.
public struct SystemHistoryStore {
    public let fileURL: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.fileURL = home
            .appendingPathComponent("Library/Application Support/MacSuite", isDirectory: true)
            .appendingPathComponent("system-history.jsonl", isDirectory: false)
    }

    public func append(_ record: SystemSnapshotRecord) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(record), var line = String(data: data, encoding: .utf8) else { return }
        line.append("\n")
        if fileManager.fileExists(atPath: fileURL.path) {
            if let handle = try? FileHandle(forWritingTo: fileURL) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: Data(line.utf8))
            }
        } else {
            try? Data(line.utf8).write(to: fileURL)
        }
    }

    public func load(since: Date? = nil, limit: Int? = nil) -> [SystemSnapshotRecord] {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var records: [SystemSnapshotRecord] = []
        for line in text.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  let record = try? decoder.decode(SystemSnapshotRecord.self, from: data) else { continue }
            if let since, record.timestamp < since { continue }
            records.append(record)
        }
        records.sort { $0.timestamp < $1.timestamp }
        if let limit, limit > 0, records.count > limit {
            records = Array(records.suffix(limit))
        }
        return records
    }

    public func latest() -> SystemSnapshotRecord? {
        load(limit: 1).last
    }
}
