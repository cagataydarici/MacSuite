import Foundation

public struct AuditRecord: Codable, Sendable {
    public let date: Date
    public let operation: String
    public let detail: String
    public let success: Bool
    public let bytes: Int64?

    public init(date: Date = Date(), operation: String, detail: String, success: Bool, bytes: Int64? = nil) {
        self.date = date
        self.operation = operation
        self.detail = detail
        self.success = success
        self.bytes = bytes
    }
}

/// Tüm önemli işlemlerin (temizlik, kaldırma, işlem sonlandırma, bakım) denetim kaydı.
public struct AuditLog {
    public let fileURL: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.fileURL = home
            .appendingPathComponent("Library/Logs/MacSuite", isDirectory: true)
            .appendingPathComponent("audit.jsonl", isDirectory: false)
    }

    public func append(_ record: AuditRecord) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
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

    public func load(limit: Int = 100) -> [AuditRecord] {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let records = text.split(separator: "\n").compactMap { line -> AuditRecord? in
            guard let data = line.data(using: .utf8) else { return nil }
            return try? decoder.decode(AuditRecord.self, from: data)
        }
        return Array(records.suffix(max(0, limit)))
    }
}
