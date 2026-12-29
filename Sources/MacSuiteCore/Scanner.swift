import Foundation

public struct ScanOptions: Sendable {
    public var categories: Set<CleanCategory>
    /// Yalnızca en az bu kadar gün önce değiştirilmiş öğeleri dahil et (0 = filtre yok).
    public var minAgeDays: Int
    /// Yalnızca en az bu boyuttaki öğeleri dahil et.
    public var minSizeBytes: Int64
    /// Öğe adında aranacak metin (büyük/küçük harf duyarsız).
    public var nameFilter: String?

    public init(
        categories: Set<CleanCategory> = Set(CleanCategory.allCases),
        minAgeDays: Int = 0,
        minSizeBytes: Int64 = 0,
        nameFilter: String? = nil
    ) {
        self.categories = categories
        self.minAgeDays = minAgeDays
        self.minSizeBytes = minSizeBytes
        self.nameFilter = nameFilter
    }
}

/// Salt-okunur tarayıcı: yalnızca bilinen güvenli kök klasörleri gezer, asla silmez.
public struct SystemScanner {
    public let home: URL
    private let fileManager: FileManager

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        fileManager: FileManager = .default
    ) {
        self.home = home
        self.fileManager = fileManager
    }

    public func rootURL(for category: CleanCategory) -> URL {
        switch category {
        case .cache: return home.appendingPathComponent("Library/Caches", isDirectory: true)
        case .log: return home.appendingPathComponent("Library/Logs", isDirectory: true)
        case .trash: return home.appendingPathComponent(".Trash", isDirectory: true)
        }
    }

    public func scan(options: ScanOptions = ScanOptions(), now: Date = Date()) -> ScanReport {
        var items: [ScanItem] = []
        for category in CleanCategory.allCases where options.categories.contains(category) {
            items.append(contentsOf: scanCategory(category))
        }

        let cutoff = now.addingTimeInterval(-Double(options.minAgeDays) * 86_400)
        items = items.filter { item in
            if item.byteSize < options.minSizeBytes { return false }
            if options.minAgeDays > 0 {
                guard let modified = item.modifiedAt, modified <= cutoff else { return false }
            }
            if let filter = options.nameFilter, !filter.isEmpty {
                if item.name.range(of: filter, options: [.caseInsensitive]) == nil { return false }
            }
            return true
        }

        items.sort { lhs, rhs in
            if lhs.byteSize != rhs.byteSize { return lhs.byteSize > rhs.byteSize }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }

        return ScanReport(items: items)
    }

    // MARK: - Kategori taraması

    private func scanCategory(_ category: CleanCategory) -> [ScanItem] {
        let root = rootURL(for: category)
        let keys: [URLResourceKey] = [.isSymbolicLinkKey, .contentModificationDateKey]
        guard let children = try? fileManager.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: keys,
            options: []
        ) else {
            return []
        }

        var result: [ScanItem] = []
        for child in children {
            let name = child.lastPathComponent
            if name == ".DS_Store" { continue }
            // MacSuite'in kendi denetim kaydı klasörleri (ve eski TemizMac geçmişi) log temizliğinde hedef olmamalı.
            if category == .log && (name == "MacSuite" || name == "TemizMac") { continue }

            guard let values = try? child.resourceValues(forKeys: Set(keys)),
                  values.isSymbolicLink != true else {
                continue
            }

            let size = Self.allocatedSize(of: child, fileManager: fileManager)
            guard size > 0 else { continue }

            result.append(ScanItem(
                name: name,
                path: child.path,
                displayPath: displayPath(for: child, category: category),
                category: category,
                byteSize: size,
                modifiedAt: values.contentModificationDate,
                safety: category.safety,
                note: Self.note(for: name, category: category)
            ))
        }
        return result
    }

    private func displayPath(for child: URL, category: CleanCategory) -> String {
        let base: String
        switch category {
        case .cache: base = "~/Library/Caches/"
        case .log: base = "~/Library/Logs/"
        case .trash: base = "~/.Trash/"
        }
        return base + child.lastPathComponent
    }

    // MARK: - Boyut hesabı

    /// Bir dosya/dizinin diskte kapladığı gerçek alanı (allocated size) hesaplar.
    /// Sembolik bağlantıları takip etmez ve saymaz.
    public static func allocatedSize(of url: URL, fileManager: FileManager = .default) -> Int64 {
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .totalFileAllocatedSizeKey,
            .fileAllocatedSizeKey,
            .fileSizeKey
        ]

        guard let top = try? url.resourceValues(forKeys: keys), top.isSymbolicLink != true else {
            return 0
        }

        if top.isRegularFile == true {
            return Int64(top.totalFileAllocatedSize ?? top.fileAllocatedSize ?? top.fileSize ?? 0)
        }

        guard top.isDirectory == true else { return 0 }

        var total: Int64 = 0
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: { _, _ in true }
        ) else {
            return 0
        }

        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: keys),
                  values.isSymbolicLink != true else {
                continue
            }
            if values.isRegularFile == true {
                total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
            }
        }
        return total
    }

    // MARK: - Bilinen önbellek ipuçları

    private static func note(for name: String, category: CleanCategory) -> String? {
        guard category == .cache else { return nil }
        switch name.lowercased() {
        case "lima":
            return "Linux VM imaj önbelleği — silinirse VM imajları yeniden indirilebilir."
        case "google":
            return "Chrome tarayıcı önbelleği — oturumlar ve şifreler etkilenmez."
        case "ollama":
            return "Ollama indirme önbelleği — modeller ~/.ollama klasöründe kalır."
        case "homebrew":
            return "Homebrew indirme önbelleği — yeniden indirilebilir."
        case "pip":
            return "Python pip önbelleği — yeniden indirilebilir."
        case "com.github.githubclient.shipit":
            return "GitHub istemcisi güncelleme önbelleği — yeniden indirilebilir."
        default:
            return nil
        }
    }
}
