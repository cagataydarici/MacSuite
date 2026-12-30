import Foundation

public enum SmartScanStage: String, CaseIterable, Sendable {
    case preparing
    case caches
    case logs
    case developer
    case trash
    case largeFiles
    case finalizing

    public var title: String {
        switch self {
        case .preparing: return "Hazırlanıyor"
        case .caches: return "Uygulama önbellekleri"
        case .logs: return "Log dosyaları"
        case .developer: return "Geliştirici önbellekleri"
        case .trash: return "Çöp Kutusu"
        case .largeFiles: return "Büyük dosyalar"
        case .finalizing: return "Sonuçlar derleniyor"
        }
    }

    public var detail: String {
        switch self {
        case .preparing: return "Kullanıcı klasörleri ve beyaz liste denetleniyor"
        case .caches: return "~/Library/Caches altındaki uygulama önbellekleri ölçülüyor"
        case .logs: return "~/Library/Logs altındaki uygulama logları ölçülüyor"
        case .developer: return "Xcode DerivedData, npm, Gradle, Maven, pub, Cargo, Bun"
        case .trash: return "Çöp Kutusu içeriği (yalnızca açık onayla kalıcı silinir)"
        case .largeFiles: return "İndirilenler, Belgeler, Masaüstü, Filmler, Müzik, Resimler (≥ 500 MB)"
        case .finalizing: return "Öneriler ve toplam kazanılabilir alan hesaplanıyor"
        }
    }

    public var systemImage: String {
        switch self {
        case .preparing: return "scope"
        case .caches: return "shippingbox.fill"
        case .logs: return "doc.text.fill"
        case .developer: return "hammer.fill"
        case .trash: return "trash.fill"
        case .largeFiles: return "doc.badge.plus"
        case .finalizing: return "checkmark.seal.fill"
        }
    }
}

public struct SmartScanProgress: Sendable {
    public let stage: SmartScanStage
    public let stageIndex: Int
    public let stageCount: Int
    public let fraction: Double
    public let message: String
    public let foundBytes: Int64
    public let foundItems: Int

    public init(
        stage: SmartScanStage,
        stageIndex: Int,
        stageCount: Int,
        fraction: Double,
        message: String,
        foundBytes: Int64,
        foundItems: Int
    ) {
        self.stage = stage
        self.stageIndex = stageIndex
        self.stageCount = stageCount
        self.fraction = fraction
        self.message = message
        self.foundBytes = foundBytes
        self.foundItems = foundItems
    }
}

public struct SmartScanOutcome: Sendable {
    public let report: ScanReport
    public let largeFiles: [LargeFile]
    public let volumeTotalBytes: Int64
    public let volumeFreeBytes: Int64
    public let duration: TimeInterval
    public let isCancelled: Bool

    public var totalReclaimableBytes: Int64 { report.totalBytes }
    public var largeFileBytes: Int64 { largeFiles.reduce(0) { $0 + $1.bytes } }
    public var totalItemCount: Int { report.items.count + largeFiles.count }
}

/// Akıllı Taraç: gerçek aşamalı, iptal edilebilir tarama. Yapay gecikme yoktur; her aşama
/// mevcut `SystemScanner` / `StorageAnalyzer` gerçek API'lerini çağırır.
public struct SmartScanCoordinator {
    public let home: URL

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    public func scan(
        progress: (@Sendable (SmartScanProgress) -> Void)? = nil,
        isCancelled: @escaping @Sendable () -> Bool = { false }
    ) -> SmartScanOutcome {
        let startedAt = Date()
        let stages = SmartScanStage.allCases
        let scanner = SystemScanner(home: home)
        let volume = StorageAnalyzer.volumeInfo(home: home)
        var report = ScanReport(items: [])
        var largeFiles: [LargeFile] = []

        func fraction(for stage: SmartScanStage) -> Double {
            switch stage {
            case .preparing: return 0.03
            case .caches: return 0.30
            case .logs: return 0.44
            case .developer: return 0.68
            case .trash: return 0.78
            case .largeFiles: return 0.94
            case .finalizing: return 1.0
            }
        }

        func emit(_ stage: SmartScanStage, _ message: String) {
            let index = stages.firstIndex(of: stage) ?? 0
            progress?(SmartScanProgress(
                stage: stage,
                stageIndex: index,
                stageCount: stages.count,
                fraction: fraction(for: stage),
                message: message,
                foundBytes: report.totalBytes + largeFiles.reduce(0) { $0 + $1.bytes },
                foundItems: report.items.count + largeFiles.count
            ))
        }

        func cancelledOutcome() -> SmartScanOutcome {
            SmartScanOutcome(
                report: report,
                largeFiles: largeFiles,
                volumeTotalBytes: volume.total,
                volumeFreeBytes: volume.free,
                duration: Date().timeIntervalSince(startedAt),
                isCancelled: true
            )
        }

        emit(.preparing, "Hazırlanıyor…")
        if isCancelled() { return cancelledOutcome() }

        let categoryStages: [(SmartScanStage, CleanCategory)] = [
            (.caches, .cache),
            (.logs, .log),
            (.developer, .developer),
            (.trash, .trash)
        ]
        for (stage, category) in categoryStages {
            if isCancelled() { return cancelledOutcome() }
            emit(stage, "\(category.title) taranıyor…")
            let partial = scanner.scan(options: ScanOptions(categories: [category]))
            report = ScanReport(generatedAt: partial.generatedAt, items: report.items + partial.items)
            if isCancelled() { return cancelledOutcome() }
            emit(stage, "\(category.title) tamamlandı")
        }

        if isCancelled() { return cancelledOutcome() }
        emit(.largeFiles, "Büyük dosyalar taranıyor…")
        largeFiles = StorageAnalyzer(home: home).findLargeFiles(
            minBytes: 500 * 1024 * 1024,
            maxCount: 40,
            isCancelled: isCancelled
        )
        if isCancelled() { return cancelledOutcome() }
        emit(.largeFiles, "Büyük dosyalar tamamlandı")

        emit(.finalizing, "Sonuçlar derleniyor…")
        let outcome = SmartScanOutcome(
            report: report,
            largeFiles: largeFiles,
            volumeTotalBytes: volume.total,
            volumeFreeBytes: volume.free,
            duration: Date().timeIntervalSince(startedAt),
            isCancelled: false
        )
        return outcome
    }
}
