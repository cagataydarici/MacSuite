import Foundation

public enum CleanStatus: String, Codable, Sendable {
    case movedToTrash
    case quarantined
    case removedPermanently
    case skipped
    case failed

    public var title: String {
        switch self {
        case .movedToTrash: return "Çöp Kutusu'na taşındı"
        case .quarantined: return "Karantina'ya taşındı"
        case .removedPermanently: return "Kalıcı olarak silindi"
        case .skipped: return "Atlandı"
        case .failed: return "Hata"
        }
    }
}

public struct CleanOptions: Sendable {
    /// Çöp Kutusu içindekileri kalıcı olarak silmeye izin verir.
    /// Güvenlik gereği varsayılan olarak kapalıdır.
    public var allowPermanentTrash: Bool
    /// Çöp Kutusu dışındaki öğeleri (önbellek/log/geliştirici) Çöp Kutusu yerine
    /// geri yüklenebilir MacSuite karantinasına taşır.
    public var useQuarantine: Bool

    public init(allowPermanentTrash: Bool = false, useQuarantine: Bool = false) {
        self.allowPermanentTrash = allowPermanentTrash
        self.useQuarantine = useQuarantine
    }
}

public struct CleanResult: Codable, Sendable, Identifiable {
    public let name: String
    public let path: String
    public let category: CleanCategory
    public let byteSize: Int64
    public let status: CleanStatus
    public let message: String
    public let finalPath: String?

    public var id: String { path }

    public init(
        name: String,
        path: String,
        category: CleanCategory,
        byteSize: Int64,
        status: CleanStatus,
        message: String,
        finalPath: String?
    ) {
        self.name = name
        self.path = path
        self.category = category
        self.byteSize = byteSize
        self.status = status
        self.message = message
        self.finalPath = finalPath
    }
}

// MARK: - Geçmiş kaydı

public struct HistoryEntry: Codable, Sendable {
    public let date: Date
    public let name: String
    public let path: String
    public let category: CleanCategory
    public let byteSize: Int64
    public let status: CleanStatus
    public let message: String

    public init(
        date: Date,
        name: String,
        path: String,
        category: CleanCategory,
        byteSize: Int64,
        status: CleanStatus,
        message: String
    ) {
        self.date = date
        self.name = name
        self.path = path
        self.category = category
        self.byteSize = byteSize
        self.status = status
        self.message = message
    }
}

/// Temizlik geçmişini `~/Library/Logs/MacSuite/history.jsonl` dosyasına satır satır yazar.
public final class HistoryStore {
    public let fileURL: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.fileURL = home
            .appendingPathComponent("Library/Logs/MacSuite", isDirectory: true)
            .appendingPathComponent("history.jsonl", isDirectory: false)
    }

    public func append(_ entry: HistoryEntry) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(entry), var line = String(data: data, encoding: .utf8) else {
            return
        }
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

    public func load(limit: Int = 20) -> [HistoryEntry] {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let entries = text.split(separator: "\n").compactMap { line -> HistoryEntry? in
            guard let data = line.data(using: .utf8) else { return nil }
            return try? decoder.decode(HistoryEntry.self, from: data)
        }
        return Array(entries.suffix(max(0, limit)))
    }
}

// MARK: - Temizleyici

/// Öğeleri güvenli biçimde Çöp Kutusu'na taşır (varsayılan) veya Çöp Kutusu'nu boşaltır.
public final class Cleaner {
    public typealias TrashMover = (URL) throws -> URL?

    private let policy: SafetyPolicy
    private let fileManager: FileManager
    private let trashMover: TrashMover
    private let history: HistoryStore

    public init(
        policy: SafetyPolicy = SafetyPolicy(),
        fileManager: FileManager = .default,
        history: HistoryStore = HistoryStore(),
        trashMover: TrashMover? = nil
    ) {
        self.policy = policy
        self.fileManager = fileManager
        self.history = history
        if let trashMover {
            self.trashMover = trashMover
        } else {
            let fm = fileManager
            self.trashMover = { url in
                var resulting: NSURL?
                try fm.trashItem(at: url, resultingItemURL: &resulting)
                return resulting as URL?
            }
        }
    }

    public func clean(items: [ScanItem], options: CleanOptions = CleanOptions()) -> [CleanResult] {
        items.map { clean(item: $0, options: options) }
    }

    public func clean(item: ScanItem, options: CleanOptions = CleanOptions()) -> CleanResult {
        let url = URL(fileURLWithPath: item.path)

        if let safetyError = policy.validate(url) {
            return record(item: item, status: .failed, message: safetyError.localizedDescription, finalPath: nil)
        }

        // Çöp Kutusu'ndaki öğe tekrar "çöpe taşınamaz"; kalıcı silme açıkça istenmeli.
        if item.category == .trash {
            guard options.allowPermanentTrash else {
                return CleanResult(
                    name: item.name,
                    path: item.path,
                    category: item.category,
                    byteSize: item.byteSize,
                    status: .skipped,
                    message: "Çöp Kutusu için kalıcı silme gerekir (--permanent).",
                    finalPath: nil
                )
            }
            do {
                try fileManager.removeItem(at: url)
                return record(
                    item: item,
                    status: .removedPermanently,
                    message: "Çöp Kutusu'ndan kalıcı olarak silindi.",
                    finalPath: nil
                )
            } catch {
                return record(item: item, status: .failed, message: error.localizedDescription, finalPath: nil)
            }
        }

        if options.useQuarantine {
            let store = QuarantineStore(home: policy.home)
            let outcome = store.quarantine(
                [QuarantineRequest(url: url, byteSize: item.byteSize, category: item.category.title)],
                source: "cleaner"
            )
            if let moved = outcome.moved.first {
                return record(
                    item: item,
                    status: .quarantined,
                    message: "Karantina'ya taşındı (geri yüklenebilir).",
                    finalPath: moved.storedPath
                )
            }
            let message = outcome.failures.first?.message ?? "Karantinaya taşınamadı."
            return record(item: item, status: .failed, message: message, finalPath: nil)
        }

        do {
            let finalURL = try trashMover(url)
            return record(
                item: item,
                status: .movedToTrash,
                message: "Çöp Kutusu'na taşındı.",
                finalPath: finalURL?.path
            )
        } catch {
            return record(item: item, status: .failed, message: error.localizedDescription, finalPath: nil)
        }
    }

    private func record(item: ScanItem, status: CleanStatus, message: String, finalPath: String?) -> CleanResult {
        if status != .skipped {
            history.append(HistoryEntry(
                date: Date(),
                name: item.name,
                path: item.path,
                category: item.category,
                byteSize: item.byteSize,
                status: status,
                message: message
            ))
        }
        return CleanResult(
            name: item.name,
            path: item.path,
            category: item.category,
            byteSize: item.byteSize,
            status: status,
            message: message,
            finalPath: finalPath
        )
    }
}
