import CoreGraphics
import CryptoKit
import Darwin
import Foundation
import ImageIO

public struct DuplicateScanOptions: Sendable {
    public var minimumFileSize: Int64
    public var includeHidden: Bool
    /// Görsel benzerlik (dHash) taraması; kesin kopya gruplarına girmeyen fotoğraflar için çalışır.
    public var detectSimilarImages: Bool
    /// İki dHash arasındaki en fazla farklı bit sayısı (64 bit üzerinden).
    public var similarityThreshold: Int
    /// Benzer fotoğraf taramasına girecek en küçük görsel boyutu (kesin kopya eşiğinden bağımsız).
    public var similarImageMinimumSize: Int64

    public init(
        minimumFileSize: Int64 = 1_048_576,
        includeHidden: Bool = false,
        detectSimilarImages: Bool = true,
        similarityThreshold: Int = 10,
        similarImageMinimumSize: Int64 = 64 * 1024
    ) {
        self.minimumFileSize = minimumFileSize
        self.includeHidden = includeHidden
        self.detectSimilarImages = detectSimilarImages
        self.similarityThreshold = similarityThreshold
        self.similarImageMinimumSize = similarImageMinimumSize
    }
}

public enum PerceptualHash {
    public static let imageExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "tiff", "tif", "bmp", "gif", "webp"
    ]

    /// 64 bitlik fark hash'i (dHash): 9×8 gri küçük resimde yatay komşu parlaklık farkları.
    public static func dHash(of url: URL) -> UInt64? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 64
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let width = 9
        let height = 8
        var pixels = [UInt8](repeating: 0, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let drawn: Bool = pixels.withUnsafeMutableBytes { buffer in
            guard let base = buffer.baseAddress,
                  let context = CGContext(
                    data: base,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width,
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                  ) else { return false }
            context.interpolationQuality = .low
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        var hash: UInt64 = 0
        var bit = 0
        for row in 0..<height {
            for column in 0..<(width - 1) {
                let left = pixels[row * width + column]
                let right = pixels[row * width + column + 1]
                if left > right { hash |= (UInt64(1) << UInt64(bit)) }
                bit += 1
            }
        }
        return hash
    }

    public static func hammingDistance(_ lhs: UInt64, _ rhs: UInt64) -> Int {
        (lhs ^ rhs).nonzeroBitCount
    }

    public static func hex(_ hash: UInt64) -> String {
        String(format: "%016llx", hash)
    }
}

public struct DuplicateFile: Identifiable, Sendable, Hashable {
    public let path: String
    public let bytes: Int64
    public let allocatedBytes: Int64
    public let modifiedAt: Date?
    /// Aynı inode'un ek sabit bağlantısı (hard link) — ek disk alanı kaplamaz.
    public let isHardLinkCopy: Bool

    public var id: String { path }
    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
    public var name: String { (path as NSString).lastPathComponent }

    public init(path: String, bytes: Int64, allocatedBytes: Int64, modifiedAt: Date?, isHardLinkCopy: Bool) {
        self.path = path
        self.bytes = bytes
        self.allocatedBytes = allocatedBytes
        self.modifiedAt = modifiedAt
        self.isHardLinkCopy = isHardLinkCopy
    }
}

public enum DuplicateGroupKind: String, Sendable {
    case exact
    case similar
}

public struct DuplicateGroup: Identifiable, Sendable {
    public let id: String
    public let sha256: String
    /// Öneri sırası: en eski değiştirilme tarihi ilk sırada (korunacak aday), ardından diğer kopyalar.
    public let files: [DuplicateFile]
    public let kind: DuplicateGroupKind
    /// Benzer fotoğraf gruplarında temsilci hash'e en uzak dHash farkı (bit).
    public let similarityBits: Int?

    public init(
        id: String,
        sha256: String,
        files: [DuplicateFile],
        kind: DuplicateGroupKind = .exact,
        similarityBits: Int? = nil
    ) {
        self.id = id
        self.sha256 = sha256
        self.files = files
        self.kind = kind
        self.similarityBits = similarityBits
    }

    public var isSimilar: Bool { kind == .similar }

    public var bytesPerFile: Int64 { files.first?.bytes ?? 0 }
    public var displayName: String { files.first?.name ?? "Dosya" }
    public var duplicateCount: Int { max(0, files.filter { !$0.isHardLinkCopy }.count - 1) }
    public var hardLinkCount: Int { files.filter(\.isHardLinkCopy).count }

    /// Bir kopya korunur; kalan normal kopyaların tahsis ettiği alan (APFS klonlarında üst sınırdır).
    public var reclaimableBytes: Int64 {
        let copies = files.filter { !$0.isHardLinkCopy }
        guard copies.count > 1 else { return 0 }
        return copies.dropFirst().reduce(Int64(0)) { $0 + max($1.allocatedBytes, 0) }
    }
}

public struct DuplicateScanProgress: Sendable {
    public let phase: String
    public let processed: Int
    public let total: Int

    public init(phase: String, processed: Int, total: Int) {
        self.phase = phase
        self.processed = processed
        self.total = total
    }
}

public struct DuplicateScanResult: Sendable {
    public let generatedAt: Date
    public let roots: [String]
    public let filesScanned: Int
    public let candidateFiles: Int
    public let bytesHashed: Int64
    public let groups: [DuplicateGroup]
    public let similarGroups: [DuplicateGroup]
    public let isCancelled: Bool

    public init(
        generatedAt: Date,
        roots: [String],
        filesScanned: Int,
        candidateFiles: Int,
        bytesHashed: Int64,
        groups: [DuplicateGroup],
        isCancelled: Bool,
        similarGroups: [DuplicateGroup] = []
    ) {
        self.generatedAt = generatedAt
        self.roots = roots
        self.filesScanned = filesScanned
        self.candidateFiles = candidateFiles
        self.bytesHashed = bytesHashed
        self.groups = groups
        self.isCancelled = isCancelled
        self.similarGroups = similarGroups
    }

    public var totalReclaimableBytes: Int64 { groups.reduce(0) { $0 + $1.reclaimableBytes } }
    public var duplicateFileCount: Int { groups.reduce(0) { $0 + $1.duplicateCount } }
    public var totalSimilarReclaimableBytes: Int64 { similarGroups.reduce(0) { $0 + $1.reclaimableBytes } }
    public var similarFileCount: Int { similarGroups.reduce(0) { $0 + $1.duplicateCount } }
    public var allGroups: [DuplicateGroup] { groups + similarGroups }
}

/// Yinelenen dosya bulucu: boyut ön elemesi → ilk 64 KB SHA-256 → tam SHA-256.
/// Sembolik bağlantılar taranmaz; aynı inode'a işaret eden sabit bağlantılar (hard link) ayrı kopya sayılmaz.
public struct DuplicateFinder {
    private struct Candidate {
        let url: URL
        let path: String
        let size: Int64
        let allocatedBytes: Int64
        let modifiedAt: Date?
    }

    public init() {}

    public func scan(
        roots: [URL],
        options: DuplicateScanOptions = DuplicateScanOptions(),
        progress: (@Sendable (DuplicateScanProgress) -> Void)? = nil,
        isCancelled: (@Sendable () -> Bool)? = nil
    ) -> DuplicateScanResult {
        let cancelled = isCancelled ?? { false }
        let fileManager = FileManager.default
        let rootPaths = roots.map { $0.standardizedFileURL.path }
        let keys: [URLResourceKey] = [
            .isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey, .isPackageKey,
            .fileSizeKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .contentModificationDateKey
        ]

        var scannedFiles = 0
        var seenPaths = Set<String>()
        var bySize: [Int64: [Candidate]] = [:]
        var imageCandidates: [Candidate] = []

        for root in roots {
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: root.path, isDirectory: &isDirectory), isDirectory.boolValue else { continue }
            guard (try? fileManager.contentsOfDirectory(atPath: root.path)) != nil else { continue }
            guard let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: keys,
                options: [],
                errorHandler: { _, _ in true }
            ) else { continue }

            var counter = 0
            for case let url as URL in enumerator {
                counter += 1
                if counter % 64 == 0 {
                    if cancelled() {
                        return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
                    }
                    progress?(DuplicateScanProgress(phase: "Dosyalar listeleniyor", processed: scannedFiles, total: 0))
                }

                let name = url.lastPathComponent
                if !options.includeHidden && name.hasPrefix(".") {
                    var childIsDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: url.path, isDirectory: &childIsDirectory), childIsDirectory.boolValue {
                        enumerator.skipDescendants()
                    }
                    continue
                }

                guard let values = try? url.resourceValues(forKeys: Set(keys)) else { continue }
                if values.isSymbolicLink == true { continue }
                if values.isDirectory == true {
                    if values.isPackage == true { enumerator.skipDescendants() }
                    continue
                }
                guard values.isRegularFile == true else { continue }
                scannedFiles += 1

                let size = Int64(values.fileSize ?? 0)
                guard size > 0 else { continue }
                let path = url.standardizedFileURL.path
                guard seenPaths.insert(path).inserted else { continue }

                let allocated = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
                let candidate = Candidate(
                    url: url,
                    path: path,
                    size: size,
                    allocatedBytes: max(allocated, 0),
                    modifiedAt: values.contentModificationDate
                )
                if size >= options.minimumFileSize {
                    bySize[size, default: []].append(candidate)
                }
                if options.detectSimilarImages,
                   PerceptualHash.imageExtensions.contains(url.pathExtension.lowercased()),
                   size >= options.similarImageMinimumSize {
                    imageCandidates.append(candidate)
                }
            }
        }

        if cancelled() {
            return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
        }

        // 1) Boyut ön elemesi: yalnızca aynı boyuttaki ≥2 dosya aday olur.
        let sizeGroups = bySize.filter { $0.value.count >= 2 }
        let candidateFiles = sizeGroups.values.reduce(0) { $0 + $1.count }
        let sortedSizeGroups = sizeGroups.sorted { lhs, rhs in
            let leftPotential = lhs.key * Int64(lhs.value.count - 1)
            let rightPotential = rhs.key * Int64(rhs.value.count - 1)
            if leftPotential != rightPotential { return leftPotential > rightPotential }
            return lhs.key > rhs.key
        }

        var bytesHashed: Int64 = 0
        var fullHashGroups: [String: [Candidate]] = [:]

        // 2) İlk 64 KB kısmi SHA-256 → 3) eşleşenler için tam SHA-256.
        for (size, candidates) in sortedSizeGroups {
            if cancelled() {
                return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
            }
            var headGroups: [String: [Candidate]] = [:]
            for candidate in candidates {
                guard let head = Self.sha256(url: candidate.url, limit: 64 * 1024, isCancelled: cancelled) else { continue }
                headGroups[head, default: []].append(candidate)
            }
            for (_, sameHead) in headGroups where sameHead.count >= 2 {
                for candidate in sameHead {
                    if cancelled() {
                        return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
                    }
                    guard let digest = Self.sha256(url: candidate.url, limit: nil, isCancelled: cancelled) else { continue }
                    bytesHashed += candidate.size
                    fullHashGroups["\(size):\(digest)", default: []].append(candidate)
                }
            }
        }

        if cancelled() {
            return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
        }

        // 4) Grupları oluştur, hard link'leri işaretle.
        var groups: [DuplicateGroup] = []
        for (key, candidates) in fullHashGroups where candidates.count >= 2 {
            let parts = key.split(separator: ":", maxSplits: 1)
            let digest = parts.count == 2 ? String(parts[1]) : key

            let sorted = candidates.sorted { lhs, rhs in
                let leftDate = lhs.modifiedAt ?? .distantFuture
                let rightDate = rhs.modifiedAt ?? .distantFuture
                if leftDate != rightDate { return leftDate < rightDate }
                return lhs.path < rhs.path
            }

            var seenInodes = Set<String>()
            var uniqueInodes = 0
            var files: [DuplicateFile] = []
            for candidate in sorted {
                var isHardLinkCopy = false
                if let inode = Self.inodeKey(for: candidate.path) {
                    if seenInodes.contains(inode) {
                        isHardLinkCopy = true
                    } else {
                        seenInodes.insert(inode)
                        uniqueInodes += 1
                    }
                } else {
                    uniqueInodes += 1
                }
                files.append(DuplicateFile(
                    path: candidate.path,
                    bytes: candidate.size,
                    allocatedBytes: candidate.allocatedBytes,
                    modifiedAt: candidate.modifiedAt,
                    isHardLinkCopy: isHardLinkCopy
                ))
            }

            // Yalnızca hard link'lerden oluşan grup ek alan kazandırmaz; listeleme.
            guard uniqueInodes >= 2 else { continue }
            groups.append(DuplicateGroup(id: key, sha256: digest, files: files))
        }

        groups.sort { lhs, rhs in
            if lhs.reclaimableBytes != rhs.reclaimableBytes { return lhs.reclaimableBytes > rhs.reclaimableBytes }
            if lhs.bytesPerFile != rhs.bytesPerFile { return lhs.bytesPerFile > rhs.bytesPerFile }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }

        // 5) Benzer fotoğraflar: kesin kopya gruplarına girmeyen görsellerde dHash ile yakınlık.
        var similarGroups: [DuplicateGroup] = []
        if options.detectSimilarImages, imageCandidates.count >= 2 {
            if cancelled() {
                return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
            }
            let exactPaths = Set(groups.flatMap { $0.files.map(\.path) })
            let candidates = imageCandidates
                .filter { !exactPaths.contains($0.path) }
                .sorted { lhs, rhs in
                    let leftDate = lhs.modifiedAt ?? .distantFuture
                    let rightDate = rhs.modifiedAt ?? .distantFuture
                    if leftDate != rightDate { return leftDate < rightDate }
                    return lhs.path < rhs.path
                }
            struct Hashed {
                let candidate: Candidate
                let hash: UInt64
            }
            var hashed: [Hashed] = []
            hashed.reserveCapacity(candidates.count)
            for (offset, candidate) in candidates.enumerated() {
                if cancelled() {
                    return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
                }
                if offset % 4 == 0 {
                    progress?(DuplicateScanProgress(
                        phase: "Benzer fotoğraflar karşılaştırılıyor",
                        processed: offset,
                        total: candidates.count
                    ))
                }
                if let hash = PerceptualHash.dHash(of: candidate.url) {
                    hashed.append(Hashed(candidate: candidate, hash: hash))
                }
            }

            struct Cluster {
                let representative: UInt64
                var members: [Hashed]
                var maxDistance: Int
            }
            var clusters: [Cluster] = []
            for item in hashed {
                if cancelled() {
                    return Self.cancelledResult(roots: rootPaths, filesScanned: scannedFiles)
                }
                var bestIndex: Int?
                var bestDistance = Int.max
                for (index, cluster) in clusters.enumerated() {
                    let distance = PerceptualHash.hammingDistance(item.hash, cluster.representative)
                    if distance <= options.similarityThreshold, distance < bestDistance {
                        bestDistance = distance
                        bestIndex = index
                        if distance == 0 { break }
                    }
                }
                if let bestIndex {
                    clusters[bestIndex].members.append(item)
                    clusters[bestIndex].maxDistance = max(clusters[bestIndex].maxDistance, bestDistance)
                } else {
                    clusters.append(Cluster(representative: item.hash, members: [item], maxDistance: 0))
                }
            }

            for cluster in clusters where cluster.members.count >= 2 {
                var seenInodes = Set<String>()
                var uniqueInodes = 0
                var files: [DuplicateFile] = []
                for member in cluster.members {
                    var isHardLinkCopy = false
                    if let inode = Self.inodeKey(for: member.candidate.path) {
                        if seenInodes.contains(inode) {
                            isHardLinkCopy = true
                        } else {
                            seenInodes.insert(inode)
                            uniqueInodes += 1
                        }
                    } else {
                        uniqueInodes += 1
                    }
                    files.append(DuplicateFile(
                        path: member.candidate.path,
                        bytes: member.candidate.size,
                        allocatedBytes: member.candidate.allocatedBytes,
                        modifiedAt: member.candidate.modifiedAt,
                        isHardLinkCopy: isHardLinkCopy
                    ))
                }
                guard uniqueInodes >= 2 else { continue }
                let hex = PerceptualHash.hex(cluster.representative)
                similarGroups.append(DuplicateGroup(
                    id: "similar:\(hex)",
                    sha256: hex,
                    files: files,
                    kind: .similar,
                    similarityBits: cluster.maxDistance
                ))
            }
            similarGroups.sort { lhs, rhs in
                if lhs.reclaimableBytes != rhs.reclaimableBytes { return lhs.reclaimableBytes > rhs.reclaimableBytes }
                return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
            }
        }

        progress?(DuplicateScanProgress(phase: "Tamamlandı", processed: scannedFiles, total: scannedFiles))
        return DuplicateScanResult(
            generatedAt: Date(),
            roots: rootPaths,
            filesScanned: scannedFiles,
            candidateFiles: candidateFiles,
            bytesHashed: bytesHashed,
            groups: groups,
            isCancelled: false,
            similarGroups: similarGroups
        )
    }

    // MARK: - Yardımcılar

    private static func cancelledResult(roots: [String], filesScanned: Int) -> DuplicateScanResult {
        DuplicateScanResult(
            generatedAt: Date(),
            roots: roots,
            filesScanned: filesScanned,
            candidateFiles: 0,
            bytesHashed: 0,
            groups: [],
            isCancelled: true
        )
    }

    private static func sha256(url: URL, limit: Int?, isCancelled: () -> Bool) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        var remaining = limit ?? Int.max
        let chunkSize = 256 * 1024
        while remaining > 0 {
            if isCancelled() { return nil }
            let toRead = min(chunkSize, remaining)
            guard let data = try? handle.read(upToCount: toRead), !data.isEmpty else { break }
            hasher.update(data: data)
            remaining -= data.count
            if data.count < toRead { break }
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private static func inodeKey(for path: String) -> String? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return "\(info.st_dev):\(info.st_ino)"
    }
}

// MARK: - Çöp Kutusu'na taşıma

public struct DuplicateRemovalFailure: Sendable, Hashable {
    public let path: String
    public let message: String

    public init(path: String, message: String) {
        self.path = path
        self.message = message
    }
}

public struct DuplicateRemovalOutcome: Sendable {
    public let movedPaths: [String]
    public let failures: [DuplicateRemovalFailure]
    public let movedBytes: Int64

    public init(movedPaths: [String], failures: [DuplicateRemovalFailure], movedBytes: Int64) {
        self.movedPaths = movedPaths
        self.failures = failures
        self.movedBytes = movedBytes
    }

    public var succeeded: Bool { failures.isEmpty }
}

/// Seçilen yinelenen dosyaları güvenli biçimde Çöp Kutusu'na taşır.
/// Yalnızca normal dosyalar (S_IFREG) kabul edilir; sembolik bağlantılar ve hard link kopyaları reddedilir.
public final class DuplicateTrasher {
    public typealias TrashMover = (URL) throws -> URL?

    private let fileManager: FileManager
    private let trashMover: TrashMover

    public init(fileManager: FileManager = .default, trashMover: TrashMover? = nil) {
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

    public func moveToTrash(_ files: [DuplicateFile]) -> DuplicateRemovalOutcome {
        var movedPaths: [String] = []
        var failures: [DuplicateRemovalFailure] = []
        var movedBytes: Int64 = 0

        for file in files {
            if file.isHardLinkCopy {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Sabit bağlantı kopyası — ek alan kazanılmaz."))
                continue
            }
            var info = stat()
            guard lstat(file.path, &info) == 0 else {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Dosya bulunamadı."))
                continue
            }
            let fileType = info.st_mode & 0o170000
            guard fileType == 0o100000 else {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Yalnızca normal dosyalar taşınır; sembolik bağlantı reddedildi."))
                continue
            }
            do {
                _ = try trashMover(URL(fileURLWithPath: file.path))
                movedPaths.append(file.path)
                movedBytes += max(0, file.allocatedBytes)
            } catch {
                failures.append(DuplicateRemovalFailure(path: file.path, message: error.localizedDescription))
            }
        }
        return DuplicateRemovalOutcome(movedPaths: movedPaths, failures: failures, movedBytes: movedBytes)
    }

    /// Seçilen yinelenen dosyaları geri yüklenebilir MacSuite Karantinası'na taşır.
    /// Çöp Kutusu'na taşımayla aynı güvenlik kuralları geçerlidir (yalnızca normal dosyalar, hard link reddi).
    public func moveToQuarantine(
        _ files: [DuplicateFile],
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> DuplicateRemovalOutcome {
        let store = QuarantineStore(home: home, fileManager: fileManager)
        var movedPaths: [String] = []
        var failures: [DuplicateRemovalFailure] = []
        var movedBytes: Int64 = 0

        for file in files {
            if file.isHardLinkCopy {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Sabit bağlantı kopyası — ek alan kazanılmaz."))
                continue
            }
            var info = stat()
            guard lstat(file.path, &info) == 0 else {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Dosya bulunamadı."))
                continue
            }
            let fileType = info.st_mode & 0o170000
            guard fileType == 0o100000 else {
                failures.append(DuplicateRemovalFailure(path: file.path, message: "Yalnızca normal dosyalar taşınır; sembolik bağlantı reddedildi."))
                continue
            }
            let outcome = store.quarantine(
                [QuarantineRequest(url: URL(fileURLWithPath: file.path), byteSize: max(0, file.allocatedBytes), category: "Yinelenen Dosya")],
                source: "duplicates"
            )
            if outcome.moved.count == 1 {
                movedPaths.append(file.path)
                movedBytes += max(0, file.allocatedBytes)
            } else {
                let message = outcome.failures.first?.message ?? "Karantinaya taşınamadı."
                failures.append(DuplicateRemovalFailure(path: file.path, message: message))
            }
        }
        return DuplicateRemovalOutcome(movedPaths: movedPaths, failures: failures, movedBytes: movedBytes)
    }
}
