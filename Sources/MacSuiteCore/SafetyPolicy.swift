import Foundation

public enum SafetyError: Error, LocalizedError, Equatable {
    case outsideAllowedRoots(String)
    case allowedRootItself(String)
    case symbolicLink(String)
    case missing(String)

    public var errorDescription: String? {
        switch self {
        case .outsideAllowedRoots(let path):
            return "Güvenlik reddi: \(path) izin verilen klasörlerin dışında."
        case .allowedRootItself(let path):
            return "Güvenlik reddi: kök klasörün kendisi silinemez (\(path))."
        case .symbolicLink(let path):
            return "Güvenlik reddi: sembolik bağlantılar silinmez (\(path))."
        case .missing(let path):
            return "Öğe bulunamadı: \(path)"
        }
    }
}

/// Silme işlemleri için son savunma hattı.
/// Yalnızca şu kök klasörlerin ALTINDAKİ öğelere izin verir:
///   ~/Library/Caches, ~/Library/Logs, ~/.Trash
/// Kök klasörlerin kendisi, sembolik bağlantılar ve dışarıdaki yollar reddedilir.
public struct SafetyPolicy {
    public let home: URL
    private let fileManager: FileManager

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        fileManager: FileManager = .default
    ) {
        self.home = home
        self.fileManager = fileManager
    }

    public var allowedRoots: [URL] {
        [
            home.appendingPathComponent("Library/Caches", isDirectory: true),
            home.appendingPathComponent("Library/Logs", isDirectory: true),
            home.appendingPathComponent(".Trash", isDirectory: true)
        ] + Self.developerCacheRoots(home: home)
    }

    /// Geliştirici temizliği için izin verilen kesin önbellek kökleri.
    /// Yalnızca bu köklerin ALTINDAKİ öğeler silinebilir; köklerin kendisi ve komşu klasörler
    /// (ör. ~/.gradle/wrapper, ~/.npm/_logs) reddedilir.
    public static func developerCacheRoots(home: URL) -> [URL] {
        [
            "Library/Developer/Xcode/DerivedData",
            ".npm/_cacache",
            ".gradle/caches",
            ".m2/repository",
            ".pub-cache",
            ".cargo/registry/cache",
            ".bun/install/cache"
        ].map { home.appendingPathComponent($0, isDirectory: true) }
    }

    /// `nil` dönerse öğe silinebilir; aksi halde nedenini döner.
    public func validate(_ url: URL) -> SafetyError? {
        let standardized = url.standardizedFileURL

        // Üst dizinlerdeki symlink'leri (ör. /var → /private/var) çözerek gerçek konumu bul.
        let resolved = standardized.resolvingSymlinksInPath().standardizedFileURL
        let resolvedRoots = allowedRoots.map {
            $0.standardizedFileURL.resolvingSymlinksInPath().standardizedFileURL
        }

        // Kök klasörün kendisi (var olsun olmasın) asla silinemez.
        for root in resolvedRoots where resolved.path == root.path {
            return .allowedRootItself(standardized.path)
        }

        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: standardized.path, isDirectory: &isDirectory) else {
            return .missing(standardized.path)
        }

        // Hedefin kendisi sembolik bağlantıysa asla dokunma.
        if let values = try? standardized.resourceValues(forKeys: [.isSymbolicLinkKey]),
           values.isSymbolicLink == true {
            return .symbolicLink(standardized.path)
        }

        for root in resolvedRoots {
            let rootPath = root.path
            let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
            if resolved.path.hasPrefix(prefix) {
                let remainder = String(resolved.path.dropFirst(prefix.count))
                if !remainder.isEmpty && remainder != "." && remainder != ".." && !remainder.hasPrefix("../") {
                    return nil
                }
            }
        }

        return .outsideAllowedRoots(standardized.path)
    }

    public func isAllowed(_ url: URL) -> Bool {
        validate(url) == nil
    }
}
