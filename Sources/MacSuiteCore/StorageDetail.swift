import Foundation

public struct StorageDetailEntry: Identifiable, Sendable, Hashable {
    public let path: String
    public let name: String
    public let bytes: Int64
    public let isDirectory: Bool
    public let modifiedAt: Date?

    public var id: String { path }
    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

public struct StorageCategoryDetail: Sendable {
    public let categoryID: String
    public let title: String
    public let rootPath: String
    public let rootDisplayPath: String
    public let entries: [StorageDetailEntry]
    public let accessible: Bool
    public let message: String?
    public let scannedChildren: Int
}

extension StorageAnalyzer {
    /// Bir depolama kategorisinin doğrudan altındaki dosya/klasörleri gerçek boyutlarıyla listeler.
    /// Erişim yoksa bunu dürüstçe bildirir; symlink'ler atlanır; ilk `maxChildren` öğe incelenir.
    public func detail(
        for category: StorageCategoryResult,
        maxEntries: Int = 24,
        maxChildren: Int = 48,
        isCancelled: () -> Bool = { false }
    ) -> StorageCategoryDetail {
        let fileManager = FileManager.default
        let expanded = (category.displayPath as NSString).expandingTildeInPath
        let root = URL(fileURLWithPath: expanded, isDirectory: true)
        let rootDisplay = category.displayPath

        func failed(_ message: String, scanned: Int = 0) -> StorageCategoryDetail {
            StorageCategoryDetail(
                categoryID: category.id,
                title: category.title,
                rootPath: root.path,
                rootDisplayPath: rootDisplay,
                entries: [],
                accessible: false,
                message: message,
                scannedChildren: scanned
            )
        }

        guard fileManager.fileExists(atPath: root.path) else {
            return failed("Klasör bulunamadı veya bu Mac'te yok.")
        }
        let keys: [URLResourceKey] = [
            .isDirectoryKey, .isSymbolicLinkKey, .contentModificationDateKey,
            .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey
        ]
        let children: [URL]
        do {
            children = try fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: keys,
                options: []
            )
        } catch {
            return failed("Erişim yok — macOS izinleri bu klasörü kısıtlıyor (\(error.localizedDescription)).")
        }

        var entries: [StorageDetailEntry] = []
        var visited = 0
        for child in children {
            if isCancelled() { break }
            if child.lastPathComponent == ".DS_Store" { continue }
            if visited >= max(1, maxChildren) { break }
            guard let values = try? child.resourceValues(forKeys: Set(keys)),
                  values.isSymbolicLink != true else { continue }
            visited += 1
            let isDirectory = values.isDirectory == true
            let bytes: Int64
            if isDirectory {
                bytes = DiskUsage.bytes(at: child) ?? 0
            } else {
                bytes = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
            }
            guard bytes > 0 else { continue }
            entries.append(StorageDetailEntry(
                path: child.path,
                name: child.lastPathComponent,
                bytes: bytes,
                isDirectory: isDirectory,
                modifiedAt: values.contentModificationDate
            ))
        }
        entries.sort { $0.bytes > $1.bytes }
        let note: String? = children.count > max(1, maxChildren)
            ? "İlk \(visited) öğe incelendi; en büyük \(min(entries.count, maxEntries)) öğe gösteriliyor."
            : nil
        return StorageCategoryDetail(
            categoryID: category.id,
            title: category.title,
            rootPath: root.path,
            rootDisplayPath: rootDisplay,
            entries: Array(entries.prefix(maxEntries)),
            accessible: true,
            message: note,
            scannedChildren: visited
        )
    }
}
