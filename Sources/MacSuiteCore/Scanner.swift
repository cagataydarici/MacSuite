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

    /// `.developer` dışındaki kategoriler için tekil kök klasör (Geliştirici kategorisi birden çok kökü tarar).
    public func rootURL(for category: CleanCategory) -> URL {
        switch category {
        case .cache: return home.appendingPathComponent("Library/Caches", isDirectory: true)
        case .log: return home.appendingPathComponent("Library/Logs", isDirectory: true)
        case .developer: return home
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
        if category == .developer {
            return scanDeveloperCaches()
        }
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

            if let item = makeItem(child: child, category: category, keys: keys, displayPath: displayPath(for: child, category: category), note: Self.note(for: name, category: category), preferFastDiskUsage: true) {
                result.append(item)
            }
        }
        return result
    }

    /// Geliştirici kategorisi: yalnızca beyaz listedeki önbellek köklerinin doğrudan alt öğelerini tarar.
    private func scanDeveloperCaches() -> [ScanItem] {
        let keys: [URLResourceKey] = [.isSymbolicLinkKey, .contentModificationDateKey]
        var result: [ScanItem] = []
        for root in SafetyPolicy.developerCacheRoots(home: home) {
            guard let children = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: keys,
                options: []
            ) else { continue }
            let note = Self.developerNote(forRoot: root)
            for child in children {
                if child.lastPathComponent == ".DS_Store" { continue }
                let display = (child.path as NSString).abbreviatingWithTildeInPath
                if let item = makeItem(child: child, category: .developer, keys: keys, displayPath: display, note: note, preferFastDiskUsage: true) {
                    result.append(item)
                }
            }
        }
        return result
    }

    private func makeItem(
        child: URL,
        category: CleanCategory,
        keys: [URLResourceKey],
        displayPath: String,
        note: String?,
        preferFastDiskUsage: Bool = false
    ) -> ScanItem? {
        guard let values = try? child.resourceValues(forKeys: Set(keys)),
              values.isSymbolicLink != true else {
            return nil
        }
        // Büyük önbelleklerde (npm, Gradle, pub...) Swift enumerator'ı yavaş kalır; du -sk çok daha hızlıdır.
        let size: Int64
        if preferFastDiskUsage, let fast = DiskUsage.bytes(at: child), fast > 0 {
            size = fast
        } else {
            size = Self.allocatedSize(of: child, fileManager: fileManager)
        }
        guard size > 0 else { return nil }
        return ScanItem(
            name: child.lastPathComponent,
            path: child.path,
            displayPath: displayPath,
            category: category,
            byteSize: size,
            modifiedAt: values.contentModificationDate,
            safety: category.safety,
            note: note
        )
    }

    private static func developerNote(forRoot root: URL) -> String {
        let last = root.lastPathComponent
        let parent = root.deletingLastPathComponent().lastPathComponent
        if parent == "Xcode" && last == "DerivedData" { return "Xcode türetilmiş derleme verisi — yeniden derlenir." }
        if last == "_cacache" { return "npm içerik önbelleği — yeniden indirilebilir." }
        if last == "caches" && parent == ".gradle" { return "Gradle önbelleği — yeniden indirilebilir." }
        if last == "repository" && parent == ".m2" { return "Maven yerel deposu — yeniden indirilebilir." }
        if last == ".pub-cache" || parent == ".pub-cache" { return "Dart/Flutter paket önbelleği — yeniden indirilebilir." }
        if last == "cache" && parent == "registry" { return "Cargo kayıt önbelleği — yeniden indirilebilir." }
        if last == "cache" && parent == "install" { return "Bun paket önbelleği — yeniden indirilebilir." }
        return "Geliştirici önbelleği — yeniden oluşturulur."
    }

    private func displayPath(for child: URL, category: CleanCategory) -> String {
        let base: String
        switch category {
        case .cache: base = "~/Library/Caches/"
        case .log: base = "~/Library/Logs/"
        case .developer: base = "~/"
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
