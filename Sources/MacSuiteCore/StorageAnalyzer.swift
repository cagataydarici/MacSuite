import Foundation

public struct StorageCategoryResult: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let systemImage: String
    public let bytes: Int64
    public let displayPath: String
    public let note: String?
    public let isAccessible: Bool
}

public struct LargeFile: Identifiable, Sendable, Hashable {
    public let path: String
    public let name: String
    public let bytes: Int64
    public let modifiedAt: Date?

    public var id: String { path }
    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

public struct StorageScanOptions: Sendable {
    public var largeFileThresholdBytes: Int64
    public var includeApplications: Bool
    public var maxLargeFiles: Int

    public init(
        largeFileThresholdBytes: Int64 = 500 * 1024 * 1024,
        includeApplications: Bool = false,
        maxLargeFiles: Int = 40
    ) {
        self.largeFileThresholdBytes = largeFileThresholdBytes
        self.includeApplications = includeApplications
        self.maxLargeFiles = maxLargeFiles
    }
}

public struct StorageScanResult: Sendable {
    public let generatedAt: Date
    public let volumeTotalBytes: Int64
    public let volumeFreeBytes: Int64
    public let categories: [StorageCategoryResult]
    public let largeFiles: [LargeFile]

    public var volumeUsedBytes: Int64 { max(0, volumeTotalBytes - volumeFreeBytes) }
}

/// Disk alanı analizi: bilinen kategorilerin gerçek boyutları + büyük dosya taraması (salt okunur).
public struct StorageAnalyzer {
    public let home: URL
    private let fileManager: FileManager

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser, fileManager: FileManager = .default) {
        self.home = home
        self.fileManager = fileManager
    }

    public static func volumeInfo(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> (total: Int64, free: Int64) {
        guard let values = try? home.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]) else {
            return (0, 0)
        }
        return (
            Int64(values.volumeTotalCapacity ?? 0),
            values.volumeAvailableCapacityForImportantUsage ?? 0
        )
    }

    public func scan(options: StorageScanOptions = StorageScanOptions()) -> StorageScanResult {
        let volume = Self.volumeInfo(home: home)
        var categories: [StorageCategoryResult] = []

        let specs = categorySpecs(options: options).filter { fileManager.fileExists(atPath: $0.url.path) }
        // Kategorileri sınırlı eşzamanlılıkla ölç (du process'leri); sonuç sırası önemli değil, sonra boyuta göre sıralanır.
        let lock = NSLock()
        let semaphore = DispatchSemaphore(value: 6)
        let group = DispatchGroup()
        let queue = DispatchQueue(label: "macsuite.storage.categories", attributes: .concurrent)

        for spec in specs {
            group.enter()
            queue.async {
                semaphore.wait()
                let measured = Self.measure(spec.url)
                semaphore.signal()
                let result = StorageCategoryResult(
                    id: spec.id,
                    title: spec.title,
                    systemImage: spec.systemImage,
                    bytes: measured.bytes,
                    displayPath: spec.displayPath,
                    note: spec.note,
                    isAccessible: measured.accessible
                )
                lock.lock()
                categories.append(result)
                lock.unlock()
                group.leave()
            }
        }
        group.wait()
        categories.sort { $0.bytes > $1.bytes }

        let largeFiles = findLargeFiles(
            minBytes: options.largeFileThresholdBytes,
            maxCount: options.maxLargeFiles
        )

        return StorageScanResult(
            generatedAt: Date(),
            volumeTotalBytes: volume.total,
            volumeFreeBytes: volume.free,
            categories: categories,
            largeFiles: largeFiles
        )
    }

    /// Belirtilen köklerde (varsayılan: kullanıcı içerik klasörleri) eşik üzerindeki büyük dosyaları bulur.
    /// Paketlerin (ör. .app) içine girmez, sembolik bağlantıları takip etmez.
    public func findLargeFiles(minBytes: Int64, roots: [URL]? = nil, maxCount: Int = 40) -> [LargeFile] {
        let defaultRoots = ["Downloads", "Desktop", "Documents", "Movies", "Music", "Pictures"]
            .map { home.appendingPathComponent($0, isDirectory: true) }
        let searchRoots = (roots ?? defaultRoots).filter { fileManager.fileExists(atPath: $0.path) }

        let keys: Set<URLResourceKey> = [
            .isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey, .isPackageKey,
            .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey
        ]

        var results: [LargeFile] = []
        for root in searchRoots {
            guard let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: Array(keys),
                options: [],
                errorHandler: { _, _ in true }
            ) else { continue }

            for case let url as URL in enumerator {
                guard let values = try? url.resourceValues(forKeys: keys), values.isSymbolicLink != true else { continue }
                if values.isDirectory == true {
                    if values.isPackage == true { enumerator.skipDescendants() }
                    continue
                }
                guard values.isRegularFile == true else { continue }
                let size = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
                if size >= minBytes {
                    results.append(LargeFile(
                        path: url.path,
                        name: url.lastPathComponent,
                        bytes: size,
                        modifiedAt: values.contentModificationDate
                    ))
                }
            }
        }
        results.sort { $0.bytes > $1.bytes }
        return Array(results.prefix(maxCount))
    }

    // MARK: - Kategoriler

    private struct CategorySpec {
        let id: String
        let title: String
        let systemImage: String
        let url: URL
        let displayPath: String
        let note: String?
    }

    private func categorySpecs(options: StorageScanOptions) -> [CategorySpec] {
        func spec(_ id: String, _ title: String, _ icon: String, _ path: String, note: String? = nil) -> CategorySpec {
            let url = path.hasPrefix("/") && !path.hasPrefix(home.path)
                ? URL(fileURLWithPath: path, isDirectory: true)
                : home.appendingPathComponent(path, isDirectory: true)
            let display = path.hasPrefix("/") && !path.hasPrefix(home.path)
                ? path
                : "~/" + path
            return CategorySpec(id: id, title: title, systemImage: icon, url: url, displayPath: display, note: note)
        }

        var specs: [CategorySpec] = [
            spec("downloads", "İndirilenler", "arrow.down.circle.fill", "Downloads"),
            spec("desktop", "Masaüstü", "menubar.dock.rectangle", "Desktop"),
            spec("documents", "Belgeler", "doc.fill", "Documents"),
            spec("movies", "Filmler", "film.fill", "Movies"),
            spec("music", "Müzik", "music.note", "Music"),
            spec("pictures", "Resimler", "photo.fill", "Pictures"),
            spec("caches", "Önbellekler", "shippingbox.fill", "Library/Caches", note: "Homebrew gibi alt önbellekleri de içerir."),
            spec("logs", "Loglar", "doc.text.fill", "Library/Logs"),
            spec("developer", "Xcode DerivedData", "hammer.fill", "Library/Developer/Xcode/DerivedData", note: "Silinirse Xcode yeniden derler."),
            spec("simulator", "Simülatör Verileri", "iphone.gen3", "Library/Developer/CoreSimulator/Devices", note: "Kullanılmayan cihazlar Xcode'dan silinebilir."),
            spec("device-backups", "iOS Cihaz Yedekleri", "iphone.and.arrow.forward", "Library/Application Support/MobileSync/Backup"),
            spec("android", "Android SDK", "smartphone", "Library/Android", note: "Eski NDK/platform sürümleri SDK Manager'dan kaldırılabilir."),
            spec("browser", "Tarayıcı Verileri", "globe", "Library/Application Support/Google/Chrome", note: "Profil verileri — otomatik silme önerilmez."),
            spec("temporary", "Geçici Dosyalar", "hourglass", "Library/Caches/TemporaryItems"),
            spec("trash", "Çöp Kutusu", "trash.fill", ".Trash"),
            spec("homebrew", "Homebrew Önbelleği", "mug.fill", "Library/Caches/Homebrew", note: "Önbellekler kategorisiyle kısmen örtüşür."),
            spec("gradle", "Gradle Önbelleği", "shippingbox.and.arrow.backward.fill", ".gradle/caches"),
            spec("npm", "npm Önbelleği", "shippingbox.and.arrow.backward.fill", ".npm/_cacache"),
            spec("cocoapods", "CocoaPods Önbelleği", "shippingbox.and.arrow.backward.fill", "Library/Caches/CocoaPods"),
            spec("pub", "Pub / Flutter Önbelleği", "shippingbox.and.arrow.backward.fill", ".pub-cache")
        ]

        if options.includeApplications {
            specs.append(spec("applications", "Uygulamalar", "app.badge.fill", "/Applications", note: "Yüklü uygulamalar — kaldırmak için Uygulamalar sekmesini kullan."))
        }
        return specs
    }

    private static func measure(_ url: URL) -> (bytes: Int64, accessible: Bool) {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return (0, true)
        }
        if !isDirectory.boolValue {
            return (SystemScanner.allocatedSize(of: url), true)
        }
        if let bytes = DiskUsage.bytes(at: url) {
            return (bytes, true)
        }
        // du erişemediyse (TCC / izin) erişilemez kabul et; sezgisel değer üretme.
        return (0, false)
    }
}
