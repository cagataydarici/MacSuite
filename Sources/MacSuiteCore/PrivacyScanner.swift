import Foundation

public struct BrowserCacheEntry: Identifiable, Sendable, Hashable {
    public let id: String
    public let browserName: String
    public let path: String
    public let bytes: Int64
    public let exists: Bool
    public let accessible: Bool
    public let message: String?

    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }

    public init(
        id: String,
        browserName: String,
        path: String,
        bytes: Int64,
        exists: Bool,
        accessible: Bool,
        message: String?
    ) {
        self.id = id
        self.browserName = browserName
        self.path = path
        self.bytes = bytes
        self.exists = exists
        self.accessible = accessible
        self.message = message
    }
}

/// Sınırlı ve dürüst Gizlilik taraması: yalnızca bilinen tarayıcıların `~/Library/Caches` altındaki
/// önbellek klasörlerini ölçer. Çerez, geçmiş, parola, oturum token'ı veya profil verisine erişmez.
public struct PrivacyScanner {
    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    private struct Target {
        let id: String
        let name: String
        let relativePath: String
    }

    private static let targets: [Target] = [
        Target(id: "chrome", name: "Google Chrome", relativePath: "Library/Caches/Google/Chrome"),
        Target(id: "edge", name: "Microsoft Edge", relativePath: "Library/Caches/Microsoft Edge"),
        Target(id: "brave", name: "Brave", relativePath: "Library/Caches/BraveSoftware"),
        Target(id: "arc", name: "Arc", relativePath: "Library/Caches/Arc"),
        Target(id: "firefox", name: "Firefox", relativePath: "Library/Caches/Firefox"),
        Target(id: "safari", name: "Safari", relativePath: "Library/Caches/com.apple.Safari")
    ]

    public func scan() -> [BrowserCacheEntry] {
        let fileManager = FileManager.default
        return Self.targets.map { target in
            let url = home.appendingPathComponent(target.relativePath, isDirectory: true)
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
                return BrowserCacheEntry(
                    id: target.id,
                    browserName: target.name,
                    path: url.path,
                    bytes: 0,
                    exists: false,
                    accessible: false,
                    message: "Bu Mac'te bulunamadı veya yüklü değil."
                )
            }
            do {
                _ = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [])
            } catch {
                return BrowserCacheEntry(
                    id: target.id,
                    browserName: target.name,
                    path: url.path,
                    bytes: 0,
                    exists: true,
                    accessible: false,
                    message: "Erişim yok — macOS izinleri bu tarayıcı önbelleğini kısıtlıyor."
                )
            }
            let bytes = DiskUsage.bytes(at: url) ?? 0
            return BrowserCacheEntry(
                id: target.id,
                browserName: target.name,
                path: url.path,
                bytes: bytes,
                exists: true,
                accessible: true,
                message: nil
            )
        }
    }
}
