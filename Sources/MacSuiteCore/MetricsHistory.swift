import Foundation

public struct MetricPoint: Codable, Sendable, Identifiable, Hashable {
    public let timestamp: Date
    public let cpuPercent: Double
    public let memoryUsedBytes: Int64
    public let downloadBytesPerSecond: Double
    public let uploadBytesPerSecond: Double

    public var id: Double { timestamp.timeIntervalSince1970 }

    public init(
        timestamp: Date,
        cpuPercent: Double,
        memoryUsedBytes: Int64,
        downloadBytesPerSecond: Double,
        uploadBytesPerSecond: Double
    ) {
        self.timestamp = timestamp
        self.cpuPercent = cpuPercent
        self.memoryUsedBytes = memoryUsedBytes
        self.downloadBytesPerSecond = downloadBytesPerSecond
        self.uploadBytesPerSecond = uploadBytesPerSecond
    }
}

/// Dashboard geçmişi: saniyelik örnekler bellekte, dakikalık özetler `metrics.jsonl` dosyasında tutulur.
public struct MetricsHistoryStore {
    public let fileURL: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.fileURL = home
            .appendingPathComponent("Library/Application Support/MacSuite", isDirectory: true)
            .appendingPathComponent("metrics.jsonl", isDirectory: false)
    }

    public func appendMinuteSample(_ point: MetricPoint) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(point), var line = String(data: data, encoding: .utf8) else { return }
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

    public func load(since: Date) -> [MetricPoint] {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var points: [MetricPoint] = []
        for line in text.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  let point = try? decoder.decode(MetricPoint.self, from: data),
                  point.timestamp >= since else { continue }
            points.append(point)
        }
        return points.sorted { $0.timestamp < $1.timestamp }
    }
}

public enum ChartWindow: String, CaseIterable, Identifiable, Sendable {
    case minute1
    case minute5
    case hour1
    case hour24
    case days7

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .minute1: return "1 dk"
        case .minute5: return "5 dk"
        case .hour1: return "1 sa"
        case .hour24: return "24 sa"
        case .days7: return "7 gün"
        }
    }

    public var seconds: TimeInterval {
        switch self {
        case .minute1: return 60
        case .minute5: return 300
        case .hour1: return 3600
        case .hour24: return 86_400
        case .days7: return 7 * 86_400
        }
    }

    public var usesPersistedMinuteSamples: Bool {
        self == .hour24 || self == .days7
    }

    /// Grafik için noktaları seçer ve gerekirse eşit aralıklı örneklemeye indirger.
    public func points(live: [MetricPoint], persisted: [MetricPoint], now: Date = Date(), maxPoints: Int = 240) -> [MetricPoint] {
        let source = usesPersistedMinuteSamples ? persisted : live
        let cutoff = now.addingTimeInterval(-seconds)
        let filtered = source.filter { $0.timestamp >= cutoff && $0.timestamp <= now }
        guard filtered.count > maxPoints else { return filtered }
        let stride = max(1, filtered.count / maxPoints)
        return filtered.enumerated().compactMap { index, point in
            index % stride == 0 ? point : nil
        }
    }
}
