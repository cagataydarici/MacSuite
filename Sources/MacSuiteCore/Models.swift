import Foundation

// MARK: - Kategori ve güvenlik seviyeleri

public enum CleanCategory: String, CaseIterable, Codable, Sendable {
    case cache
    case log
    case developer
    case trash

    public var title: String {
        switch self {
        case .cache: return "Önbellek"
        case .log: return "Log"
        case .developer: return "Geliştirici"
        case .trash: return "Çöp Kutusu"
        }
    }

    public var detail: String {
        switch self {
        case .cache:
            return "Uygulama önbellekleri — silinirse yeniden oluşturulur veya yeniden indirilir."
        case .log:
            return "Uygulama ve sistem logları — güvenle silinebilir."
        case .developer:
            return "Geliştirici araç zinciri önbellekleri (Xcode DerivedData, npm, Gradle, Maven, pub, Cargo, Bun) — silinirse yeniden oluşturulur veya indirilir."
        case .trash:
            return "Çöp Kutusu içeriği — yalnızca kalıcı olarak silinebilir."
        }
    }

    public var safety: SafetyLevel {
        switch self {
        case .cache: return .caution
        case .log: return .safe
        case .developer: return .caution
        case .trash: return .caution
        }
    }
}

public enum SafetyLevel: String, Codable, Sendable {
    case safe
    case caution

    public var title: String {
        switch self {
        case .safe: return "Güvenli"
        case .caution: return "Dikkat"
        }
    }
}

// MARK: - Tarama modeli

public struct ScanItem: Codable, Hashable, Sendable, Identifiable {
    public let name: String
    public let path: String
    public let displayPath: String
    public let category: CleanCategory
    public let byteSize: Int64
    public let modifiedAt: Date?
    public let safety: SafetyLevel
    public let note: String?

    public var id: String { path }

    public init(
        name: String,
        path: String,
        displayPath: String,
        category: CleanCategory,
        byteSize: Int64,
        modifiedAt: Date?,
        safety: SafetyLevel,
        note: String? = nil
    ) {
        self.name = name
        self.path = path
        self.displayPath = displayPath
        self.category = category
        self.byteSize = byteSize
        self.modifiedAt = modifiedAt
        self.safety = safety
        self.note = note
    }
}

public struct ScanReport: Codable, Sendable {
    public let generatedAt: Date
    public let items: [ScanItem]

    public init(generatedAt: Date = Date(), items: [ScanItem]) {
        self.generatedAt = generatedAt
        self.items = items
    }

    public var totalBytes: Int64 {
        items.reduce(0) { $0 + $1.byteSize }
    }

    public func totalBytes(for category: CleanCategory) -> Int64 {
        items.filter { $0.category == category }.reduce(0) { $0 + $1.byteSize }
    }

    public func items(in category: CleanCategory) -> [ScanItem] {
        items.filter { $0.category == category }
    }
}

// MARK: - Biçimlendirme

public enum ByteFormatter {
    /// İnsan tarafından okunabilir boyut: "2.6 GB", "978 MB", "0 B" gibi.
    public static func string(_ bytes: Int64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        let units = ["KB", "MB", "GB", "TB"]
        var value = Double(bytes) / 1024.0
        var index = 0
        while value >= 1024 && index < units.count - 1 {
            value /= 1024
            index += 1
        }
        if value >= 10 {
            return String(format: "%.0f %@", value, units[index])
        }
        return String(format: "%.1f %@", value, units[index])
    }
}
