import Darwin
import Foundation

public struct QuarantineEntry: Codable, Identifiable, Sendable, Hashable {
    public let id: String
    public let originalPath: String
    public let storedFileName: String
    public let name: String
    public let byteSize: Int64
    public let quarantinedAt: Date
    public let category: String
    public let source: String

    public var displayOriginalPath: String {
        (originalPath as NSString).abbreviatingWithTildeInPath
    }

    public init(
        id: String,
        originalPath: String,
        storedFileName: String,
        name: String,
        byteSize: Int64,
        quarantinedAt: Date,
        category: String,
        source: String
    ) {
        self.id = id
        self.originalPath = originalPath
        self.storedFileName = storedFileName
        self.name = name
        self.byteSize = byteSize
        self.quarantinedAt = quarantinedAt
        self.category = category
        self.source = source
    }
}

public struct QuarantineRequest: Sendable {
    public let url: URL
    public let byteSize: Int64
    public let category: String

    public init(url: URL, byteSize: Int64, category: String) {
        self.url = url
        self.byteSize = byteSize
        self.category = category
    }
}

public struct QuarantineMovedItem: Sendable, Hashable {
    public let entryID: String
    public let originalPath: String
    public let storedPath: String
    public let name: String
    public let byteSize: Int64
}

public struct QuarantineFailure: Sendable, Hashable {
    public let path: String
    public let message: String
}

public struct QuarantineOutcome: Sendable {
    public let moved: [QuarantineMovedItem]
    public let failures: [QuarantineFailure]

    public var succeeded: Bool { failures.isEmpty }
    public var movedBytes: Int64 { moved.reduce(0) { $0 + $1.byteSize } }
}

public enum QuarantineError: Error, LocalizedError, Equatable {
    case entryNotFound
    case storedItemMissing
    case destinationExists(String)
    case fileOperationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .entryNotFound: return "Karantina kaydı bulunamadı."
        case .storedItemMissing: return "Karantinadaki öğe diskte bulunamadı."
        case .destinationExists(let path): return "Öğenin orijinal konumunda zaten bir dosya var: \(path)"
        case .fileOperationFailed(let message): return "Dosya işlemi başarısız: \(message)"
        }
    }
}

/// Geri alınabilir silme arşivi: öğeler `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` altında
/// saklanır; her kayıt orijinal yolu, boyutu ve kategorisiyle `.meta.json` dosyasında tutulur.
/// Sembolik bağlantılar reddedilir; yalnızca normal dosya ve klasörler kabul edilir.
public final class QuarantineStore {
    public let home: URL
    private let fileManager: FileManager
    private let metaFileName = ".meta.json"

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser, fileManager: FileManager = .default) {
        self.home = home
        self.fileManager = fileManager
    }

    public var rootDirectory: URL {
        home
            .appendingPathComponent("Library/Application Support/MacSuite", isDirectory: true)
            .appendingPathComponent("Quarantine", isDirectory: true)
    }

    // MARK: - Okuma

    public func loadEntries() -> [QuarantineEntry] {
        guard let directories = try? fileManager.contentsOfDirectory(
            at: rootDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var entries: [QuarantineEntry] = []
        for directory in directories {
            let metaURL = directory.appendingPathComponent(metaFileName)
            guard let data = try? Data(contentsOf: metaURL),
                  let entry = try? decoder.decode(QuarantineEntry.self, from: data) else {
                continue
            }
            entries.append(entry)
        }
        return entries.sorted { $0.quarantinedAt > $1.quarantinedAt }
    }

    public func totalBytes() -> Int64 {
        loadEntries().reduce(0) { $0 + $1.byteSize }
    }

    // MARK: - Karantinaya alma

    public func quarantine(_ requests: [QuarantineRequest], source: String) -> QuarantineOutcome {
        guard !requests.isEmpty else { return QuarantineOutcome(moved: [], failures: []) }
        do {
            try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        } catch {
            let message = "Karantina klasörü oluşturulamadı: \(error.localizedDescription)"
            return QuarantineOutcome(moved: [], failures: requests.map { QuarantineFailure(path: $0.url.path, message: message) })
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        var moved: [QuarantineMovedItem] = []
        var failures: [QuarantineFailure] = []

        for request in requests {
            let url = request.url
            var info = stat()
            guard lstat(url.path, &info) == 0 else {
                failures.append(QuarantineFailure(path: url.path, message: "Dosya bulunamadı."))
                continue
            }
            let fileType = info.st_mode & 0o170000
            guard fileType == 0o100000 || fileType == 0o040000 else {
                failures.append(QuarantineFailure(path: url.path, message: "Yalnızca normal dosya ve klasörler karantinaya alınır; sembolik bağlantılar reddedildi."))
                continue
            }

            let name = url.lastPathComponent.isEmpty ? "item" : url.lastPathComponent
            let id = UUID().uuidString
            let directory = entryDirectory(id)
            let destination = directory.appendingPathComponent(name)
            let entry = QuarantineEntry(
                id: id,
                originalPath: url.standardizedFileURL.path,
                storedFileName: name,
                name: name,
                byteSize: max(0, request.byteSize),
                quarantinedAt: Date(),
                category: request.category,
                source: source
            )

            do {
                try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
                try fileManager.moveItem(at: url, to: destination)
                let metaData = try encoder.encode(entry)
                try metaData.write(to: directory.appendingPathComponent(metaFileName), options: .atomic)
                moved.append(QuarantineMovedItem(
                    entryID: id,
                    originalPath: entry.originalPath,
                    storedPath: destination.path,
                    name: name,
                    byteSize: entry.byteSize
                ))
            } catch {
                // Kısmi başarısızlıkta öğeyi yerine geri koymayı dene.
                if fileManager.fileExists(atPath: destination.path), !fileManager.fileExists(atPath: url.path) {
                    try? fileManager.moveItem(at: destination, to: url)
                }
                try? fileManager.removeItem(at: directory)
                failures.append(QuarantineFailure(path: url.path, message: "Karantinaya taşınamadı: \(error.localizedDescription)"))
            }
        }
        return QuarantineOutcome(moved: moved, failures: failures)
    }

    // MARK: - Geri yükleme / kalıcı silme

    @discardableResult
    public func restore(entryID: String) throws -> QuarantineEntry {
        guard let entry = loadEntries().first(where: { $0.id == entryID }) else {
            throw QuarantineError.entryNotFound
        }
        let directory = entryDirectory(entry.id)
        let source = directory.appendingPathComponent(entry.storedFileName)
        guard fileManager.fileExists(atPath: source.path) else {
            throw QuarantineError.storedItemMissing
        }
        let destination = URL(fileURLWithPath: entry.originalPath)
        if fileManager.fileExists(atPath: destination.path) {
            throw QuarantineError.destinationExists(entry.originalPath)
        }
        do {
            try fileManager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fileManager.moveItem(at: source, to: destination)
            try? fileManager.removeItem(at: directory)
        } catch {
            throw QuarantineError.fileOperationFailed(error.localizedDescription)
        }
        return entry
    }

    @discardableResult
    public func purge(entryID: String) throws -> Int64 {
        guard let entry = loadEntries().first(where: { $0.id == entryID }) else {
            throw QuarantineError.entryNotFound
        }
        do {
            try fileManager.removeItem(at: entryDirectory(entry.id))
        } catch {
            throw QuarantineError.fileOperationFailed(error.localizedDescription)
        }
        return entry.byteSize
    }

    @discardableResult
    public func purgeAll() -> (removedCount: Int, freedBytes: Int64) {
        var removed = 0
        var freed: Int64 = 0
        for entry in loadEntries() {
            do {
                try fileManager.removeItem(at: entryDirectory(entry.id))
                removed += 1
                freed += entry.byteSize
            } catch {
                continue
            }
        }
        return (removed, freed)
    }

    private func entryDirectory(_ id: String) -> URL {
        rootDirectory.appendingPathComponent(id, isDirectory: true)
    }
}
