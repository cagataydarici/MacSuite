import Foundation

public struct InstalledApp: Identifiable, Sendable, Hashable {
    public let name: String
    public let bundleID: String?
    public let version: String?
    public let path: String
    public let bytes: Int64
    public let modifiedAt: Date?
    public let isSystem: Bool

    public var id: String { path }
    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

public struct LeftoverItem: Identifiable, Sendable, Hashable {
    public let path: String
    public let bytes: Int64
    public let kind: String

    public var id: String { path }
    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

public struct AppUninstallPlan: Sendable {
    public let app: InstalledApp
    public let leftovers: [LeftoverItem]

    public var totalBytes: Int64 {
        app.bytes + leftovers.reduce(0) { $0 + $1.bytes }
    }
}

public struct UninstallFailure: Sendable, Hashable {
    public let path: String
    public let message: String
}

public struct UninstallResult: Sendable {
    public let appName: String
    public let movedPaths: [String]
    public let failures: [UninstallFailure]
    public let movedBytes: Int64

    public var succeeded: Bool { failures.isEmpty }
}

public enum UninstallError: Error, LocalizedError, Equatable {
    case protectedSystemApp(String)
    case appNotFound(String)
    case invalidPath(String)

    public var errorDescription: String? {
        switch self {
        case .protectedSystemApp(let name):
            return "Sistem uygulamaları kaldırılamaz: \(name)"
        case .appNotFound(let path):
            return "Uygulama bulunamadı: \(path)"
        case .invalidPath(let path):
            return "Güvenlik reddi: geçersiz uygulama yolu (\(path))"
        }
    }
}

/// Uygulama kaldırıcı: yüklü uygulamaları listeler, bundle ID / isim eşleşmesiyle artıkları bulur
/// ve yalnızca kullanıcı onayıyla Çöp Kutusu'na taşır. Sistem uygulamaları ve sembolik bağlantılar korunur.
public final class AppUninstaller {
    public typealias TrashMover = (URL) throws -> URL?

    public let home: URL
    private let fileManager: FileManager
    private let trashMover: TrashMover

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        fileManager: FileManager = .default,
        trashMover: TrashMover? = nil
    ) {
        self.home = home
        self.fileManager = fileManager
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

    // MARK: - Yüklü uygulamalar

    public func installedApps(roots: [URL]? = nil) -> [InstalledApp] {
        let searchRoots = roots ?? [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            home.appendingPathComponent("Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications", isDirectory: true)
        ]

        struct AppMeta {
            let url: URL
            let bundleID: String?
            let name: String
            let version: String?
            let modifiedAt: Date?
            let isSystem: Bool
        }

        var metas: [AppMeta] = []
        for root in searchRoots {
            guard let children = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for url in children where url.pathExtension.lowercased() == "app" {
                let values = try? url.resourceValues(forKeys: [.contentModificationDateKey])
                let bundle = Bundle(url: url)
                let bundleID = bundle?.bundleIdentifier
                let name = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent
                let version = bundle?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                let isSystem = url.path.hasPrefix("/System/") || (bundleID?.hasPrefix("com.apple.") ?? false)
                metas.append(AppMeta(
                    url: url,
                    bundleID: bundleID,
                    name: name,
                    version: version,
                    modifiedAt: values?.contentModificationDate,
                    isSystem: isSystem
                ))
            }
        }

        // Boyutları sınırlı eşzamanlılıkla hesapla (du -sk; Xcode.app gibi büyük paketlerde hızlı).
        var apps: [InstalledApp] = []
        apps.reserveCapacity(metas.count)
        let lock = NSLock()
        let semaphore = DispatchSemaphore(value: 4)
        let group = DispatchGroup()
        let queue = DispatchQueue(label: "macsuite.app-sizes", attributes: .concurrent)

        for meta in metas {
            group.enter()
            queue.async {
                semaphore.wait()
                let bytes = DiskUsage.bytes(at: meta.url) ?? SystemScanner.allocatedSize(of: meta.url)
                semaphore.signal()
                let app = InstalledApp(
                    name: meta.name,
                    bundleID: meta.bundleID,
                    version: meta.version,
                    path: meta.url.path,
                    bytes: bytes,
                    modifiedAt: meta.modifiedAt,
                    isSystem: meta.isSystem
                )
                lock.lock()
                apps.append(app)
                lock.unlock()
                group.leave()
            }
        }
        group.wait()

        return apps.sorted { lhs, rhs in
            if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
            if lhs.bytes != rhs.bytes { return lhs.bytes > rhs.bytes }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    // MARK: - Artık dosya planı

    public func plan(for app: InstalledApp) -> AppUninstallPlan {
        var found: [String: LeftoverItem] = [:]
        let library = home.appendingPathComponent("Library", isDirectory: true)

        func add(_ url: URL, kind: String) {
            let path = url.standardizedFileURL.path
            guard found[path] == nil, fileManager.fileExists(atPath: path) else { return }
            if let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]), values.isSymbolicLink == true { return }
            let bytes = SystemScanner.allocatedSize(of: url, fileManager: fileManager)
            found[path] = LeftoverItem(path: path, bytes: bytes, kind: kind)
        }

        if let bundleID = app.bundleID, !bundleID.isEmpty {
            add(library.appendingPathComponent("Application Support/\(bundleID)"), kind: "Application Support")
            add(library.appendingPathComponent("Caches/\(bundleID)"), kind: "Caches")
            add(library.appendingPathComponent("Preferences/\(bundleID).plist"), kind: "Preferences")
            add(library.appendingPathComponent("Logs/\(bundleID)"), kind: "Logs")
            add(library.appendingPathComponent("Saved Application State/\(bundleID).savedState"), kind: "Saved Application State")
            add(library.appendingPathComponent("Containers/\(bundleID)"), kind: "Containers")
            add(library.appendingPathComponent("Application Scripts/\(bundleID)"), kind: "Application Scripts")
            add(library.appendingPathComponent("HTTPStorages/\(bundleID)"), kind: "HTTPStorages")
            add(library.appendingPathComponent("WebKit/\(bundleID)"), kind: "WebKit")

            let groupRoot = library.appendingPathComponent("Group Containers", isDirectory: true)
            if let groups = try? fileManager.contentsOfDirectory(at: groupRoot, includingPropertiesForKeys: nil, options: []) {
                for group in groups {
                    let groupName = group.lastPathComponent
                    if groupName == bundleID || groupName.hasSuffix(".\(bundleID)") {
                        add(group, kind: "Group Containers")
                    }
                }
            }

            let agentsRoot = library.appendingPathComponent("LaunchAgents", isDirectory: true)
            if let agents = try? fileManager.contentsOfDirectory(at: agentsRoot, includingPropertiesForKeys: nil, options: []) {
                for agent in agents where agent.lastPathComponent.contains(bundleID) {
                    add(agent, kind: "Launch Agents")
                }
            }
        }

        // İsim bazlı eşleşme: yalnızca tekil ve nispeten güvenli konumlar.
        if !app.name.isEmpty {
            add(library.appendingPathComponent("Application Support/\(app.name)"), kind: "Application Support")
            add(library.appendingPathComponent("Logs/\(app.name)"), kind: "Logs")
            add(library.appendingPathComponent("Preferences/\(app.name).plist"), kind: "Preferences")
        }

        let leftovers = found.values.sorted { lhs, rhs in
            if lhs.bytes != rhs.bytes { return lhs.bytes > rhs.bytes }
            return lhs.path < rhs.path
        }
        return AppUninstallPlan(app: app, leftovers: leftovers)
    }

    // MARK: - Kaldırma

    private func validatedAppURL(for plan: AppUninstallPlan) throws -> URL {
        let app = plan.app
        if app.isSystem || app.path.hasPrefix("/System/") || (app.bundleID?.hasPrefix("com.apple.") ?? false) {
            throw UninstallError.protectedSystemApp(app.name)
        }
        let appURL = URL(fileURLWithPath: app.path).standardizedFileURL
        guard appURL.pathExtension.lowercased() == "app", fileManager.fileExists(atPath: appURL.path) else {
            throw UninstallError.appNotFound(app.path)
        }
        let allowedRoots = [
            URL(fileURLWithPath: "/Applications", isDirectory: true).standardizedFileURL.path + "/",
            home.appendingPathComponent("Applications", isDirectory: true).standardizedFileURL.path + "/"
        ]
        guard allowedRoots.contains(where: { appURL.path.hasPrefix($0) }) else {
            throw UninstallError.invalidPath(app.path)
        }
        return appURL
    }

    /// Uygulamayı ve doğrulanmış artıklarını Çöp Kutusu'na taşır.
    public func uninstall(plan: AppUninstallPlan) throws -> UninstallResult {
        let app = plan.app
        let appURL = try validatedAppURL(for: plan)

        var movedPaths: [String] = []
        var failures: [UninstallFailure] = []
        var movedBytes: Int64 = 0

        func move(_ url: URL, bytes: Int64) {
            do {
                _ = try trashMover(url)
                movedPaths.append(url.path)
                movedBytes += bytes
            } catch {
                failures.append(UninstallFailure(path: url.path, message: error.localizedDescription))
            }
        }

        move(appURL, bytes: app.bytes)

        let libraryPrefix = home.appendingPathComponent("Library", isDirectory: true).standardizedFileURL.path + "/"
        for leftover in plan.leftovers {
            let url = URL(fileURLWithPath: leftover.path).standardizedFileURL
            guard url.path.hasPrefix(libraryPrefix) else {
                failures.append(UninstallFailure(path: leftover.path, message: "Güvenlik reddi: bilinen klasör dışında."))
                continue
            }
            if let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]), values.isSymbolicLink == true {
                failures.append(UninstallFailure(path: leftover.path, message: "Güvenlik reddi: sembolik bağlantı."))
                continue
            }
            guard fileManager.fileExists(atPath: url.path) else { continue }
            move(url, bytes: leftover.bytes)
        }

        return UninstallResult(appName: app.name, movedPaths: movedPaths, failures: failures, movedBytes: movedBytes)
    }

    /// Uygulamayı ve doğrulanmış artıklarını geri yüklenebilir MacSuite Karantinası'na taşır.
    /// Sistem uygulamaları, `/Applications` veya `~/Applications` dışındaki yollar ve sembolik bağlantılar reddedilir.
    public func uninstallToQuarantine(plan: AppUninstallPlan) throws -> UninstallResult {
        let app = plan.app
        let appURL = try validatedAppURL(for: plan)
        let store = QuarantineStore(home: home, fileManager: fileManager)

        var movedPaths: [String] = []
        var failures: [UninstallFailure] = []
        var movedBytes: Int64 = 0

        func moveToArchive(_ url: URL, bytes: Int64) {
            let outcome = store.quarantine(
                [QuarantineRequest(url: url, byteSize: bytes, category: "Uygulama")],
                source: "uninstaller"
            )
            if outcome.moved.count == 1 {
                movedPaths.append(url.path)
                movedBytes += bytes
            } else {
                failures.append(UninstallFailure(
                    path: url.path,
                    message: outcome.failures.first?.message ?? "Karantinaya taşınamadı."
                ))
            }
        }

        moveToArchive(appURL, bytes: app.bytes)

        let libraryPrefix = home.appendingPathComponent("Library", isDirectory: true).standardizedFileURL.path + "/"
        for leftover in plan.leftovers {
            let url = URL(fileURLWithPath: leftover.path).standardizedFileURL
            guard url.path.hasPrefix(libraryPrefix) else {
                failures.append(UninstallFailure(path: leftover.path, message: "Güvenlik reddi: bilinen klasör dışında."))
                continue
            }
            if let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]), values.isSymbolicLink == true {
                failures.append(UninstallFailure(path: leftover.path, message: "Güvenlik reddi: sembolik bağlantı."))
                continue
            }
            guard fileManager.fileExists(atPath: url.path) else { continue }
            moveToArchive(url, bytes: leftover.bytes)
        }

        return UninstallResult(appName: app.name, movedPaths: movedPaths, failures: failures, movedBytes: movedBytes)
    }
}
