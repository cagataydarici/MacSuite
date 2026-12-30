import Foundation

public enum RecommendationTarget: String, Sendable, Hashable {
    case cache
    case logs
    case developer
    case trash
    case duplicates
    case storage
    case quarantine
}

public struct CleanupRecommendation: Identifiable, Sendable, Hashable {
    public let id: String
    public let target: RecommendationTarget
    public let title: String
    public let detail: String
    public let bytes: Int64
    public let itemCount: Int
    public let systemImage: String

    public init(
        id: String,
        target: RecommendationTarget,
        title: String,
        detail: String,
        bytes: Int64,
        itemCount: Int,
        systemImage: String
    ) {
        self.id = id
        self.target = target
        self.title = title
        self.detail = detail
        self.bytes = bytes
        self.itemCount = itemCount
        self.systemImage = systemImage
    }
}

/// Gerçek tarama verisinden öncelikli temizlik önerileri üretir. Sahte metrik veya tahmin yoktur:
/// her öneri mevcut `ScanReport`, büyük dosya listesi, yinelenen tarama sonucu veya karantina kayıtlarından gelir.
public enum RecommendationEngine {
    public static func recommendations(
        report: ScanReport,
        storage: StorageScanResult? = nil,
        smartScanLargeFiles: [LargeFile] = [],
        duplicates: DuplicateScanResult? = nil,
        quarantine: [QuarantineEntry] = []
    ) -> [CleanupRecommendation] {
        var result: [CleanupRecommendation] = []

        func addCategory(_ category: CleanCategory, target: RecommendationTarget, id: String, title: String, detail: String, icon: String) {
            let items = report.items(in: category)
            let bytes = items.reduce(Int64(0)) { $0 + $1.byteSize }
            guard !items.isEmpty, bytes > 0 else { return }
            let minutes = items.compactMap(\.modifiedAt).max().map { Date().timeIntervalSince($0) } ?? 0
            let staleNote = minutes > 7 * 86_400 ? " Öğelerin bir kısmı 7 günden eski." : ""
            result.append(CleanupRecommendation(
                id: id,
                target: target,
                title: title,
                detail: detail + staleNote,
                bytes: bytes,
                itemCount: items.count,
                systemImage: icon
            ))
        }

        addCategory(
            .cache, target: .cache, id: "cache",
            title: "Uygulama önbellekleri incelenebilir",
            detail: "Yeniden oluşturulabilir önbellek verileri bulundu; Karantina'ya taşınırsa geri yüklenebilir.",
            icon: "shippingbox.fill"
        )
        addCategory(
            .log, target: .logs, id: "logs",
            title: "Eski log dosyaları tespit edildi",
            detail: "Uygulama ve sistem logları güvenle arşivlenebilir; Karantina'dan geri alınabilir.",
            icon: "doc.text.fill"
        )
        addCategory(
            .developer, target: .developer, id: "developer",
            title: "Geliştirici önbellekleri temizlenebilir",
            detail: "Xcode DerivedData, npm, Gradle, Maven, pub, Cargo ve Bun önbellekleri yeniden indirilebilir.",
            icon: "hammer.fill"
        )
        addCategory(
            .trash, target: .trash, id: "trash",
            title: "Çöp Kutusu boşaltılabilir",
            detail: "Çöp Kutusu içeriğini boşaltmak KALICIDIR; yalnızca açık onayla silinir.",
            icon: "trash.fill"
        )

        // Büyük dosyalar: depolama taraması + akıllı tarama sonuçlarını yola göre birleştir.
        var seenLargePaths = Set<String>()
        var largeFiles: [LargeFile] = []
        for file in (storage?.largeFiles ?? []) + smartScanLargeFiles where seenLargePaths.insert(file.path).inserted {
            largeFiles.append(file)
        }
        let largeBytes = largeFiles.reduce(Int64(0)) { $0 + $1.bytes }
        if largeFiles.isEmpty == false, largeBytes > 0 {
            result.append(CleanupRecommendation(
                id: "large-files",
                target: .storage,
                title: "Büyük dosyalar gözden geçirilebilir",
                detail: "\(largeFiles.count) dosya 500 MB üzerinde. Depolama sayfasında inceleyip disk alanını değerlendirebilirsin.",
                bytes: largeBytes,
                itemCount: largeFiles.count,
                systemImage: "doc.badge.plus"
            ))
        }

        if let duplicates {
            let exact = duplicates.duplicateFileCount
            let similar = duplicates.similarFileCount
            let bytes = duplicates.totalReclaimableBytes + duplicates.totalSimilarReclaimableBytes
            if (exact > 0 || similar > 0), bytes > 0 {
                result.append(CleanupRecommendation(
                    id: "duplicates",
                    target: .duplicates,
                    title: "Yinelenen dosyalar bulundu",
                    detail: "\(exact) birebir kopya ve \(similar) benzer fotoğraf kopyası seçim bekliyor; her grupta önerilen kopya korunur.",
                    bytes: bytes,
                    itemCount: exact + similar,
                    systemImage: "doc.on.doc.fill"
                ))
            }
        }

        let quarantineBytes = quarantine.reduce(Int64(0)) { $0 + $1.byteSize }
        if quarantine.isEmpty == false, quarantineBytes > 0 {
            result.append(CleanupRecommendation(
                id: "quarantine",
                target: .quarantine,
                title: "Karantina arşivini gözden geçir",
                detail: "\(quarantine.count) öğe kalıcı silinmeyi bekliyor; disk alanı ancak kalıcı silmeyle boşalır.",
                bytes: quarantineBytes,
                itemCount: quarantine.count,
                systemImage: "archivebox.fill"
            ))
        }

        return result.sorted { lhs, rhs in
            if lhs.bytes != rhs.bytes { return lhs.bytes > rhs.bytes }
            return lhs.id < rhs.id
        }
    }
}
