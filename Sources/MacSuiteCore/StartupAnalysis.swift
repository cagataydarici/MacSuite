import Foundation

public enum StartupLoadLevel: String, Sendable {
    case low
    case medium
    case high

    public var title: String {
        switch self {
        case .low: return "Düşük"
        case .medium: return "Orta"
        case .high: return "Yüksek"
        }
    }
}

public struct StartupLoadFactor: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let detail: String
    public let penalty: Int

    public init(id: String, title: String, detail: String, penalty: Int) {
        self.id = id
        self.title = title
        self.detail = detail
        self.penalty = penalty
    }
}

public struct StartupLoadSummary: Sendable {
    public let score: Int
    public let level: StartupLoadLevel
    public let factors: [StartupLoadFactor]
    public let explanation: String
    public let enabledUserAgentCount: Int
    public let backgroundItemCount: Int
}

/// Başlangıç yükü göstergesi: gerçek açılış süresi macOS'ta public API ile ölçülemez;
/// bu skor yalnızca etkin öğe sayısı, RunAtLoad/KeepAlive bayrakları ve imza uyarılarından hesaplanır.
public enum StartupLoadAnalyzer {
    public static func analyze(_ result: StartupScanResult) -> StartupLoadSummary {
        let enabledUser = result.userAgentItems.filter(\.isEnabled)
        let background = result.items.filter { $0.kind == .backgroundItem && $0.isEnabled }
        let missing = enabledUser.filter { $0.risk == .missingProgram }
        let unsigned = enabledUser.filter { $0.risk == .unsigned }
        let unknown = enabledUser.filter { $0.risk == .unknown }
        let runAtLoad = enabledUser.filter(\.runAtLoad)
        let keepAlive = enabledUser.filter(\.keepAlive)

        var factors: [StartupLoadFactor] = []

        func add(_ id: String, _ title: String, _ detail: String, _ penalty: Int) {
            guard penalty > 0 else { return }
            factors.append(StartupLoadFactor(id: id, title: title, detail: detail, penalty: penalty))
        }

        let userPenalty: Int
        if enabledUser.count > 12 { userPenalty = 25 }
        else if enabledUser.count > 6 { userPenalty = 12 }
        else { userPenalty = 0 }
        add(
            "user-agents",
            "Etkin kullanıcı ajanları",
            "\(enabledUser.count) etkin kullanıcı LaunchAgent'ı girişte yükleniyor.",
            userPenalty
        )

        let backgroundPenalty: Int
        if background.count > 8 { backgroundPenalty = 15 }
        else if background.count > 3 { backgroundPenalty = 6 }
        else { backgroundPenalty = 0 }
        add(
            "background-items",
            "Giriş / Arka Plan öğeleri",
            "\(background.count) etkin Giriş/Arka Plan öğesi sistem tarafından başlatılıyor.",
            backgroundPenalty
        )

        let runPenalty: Int
        if runAtLoad.count > 8 { runPenalty = 10 }
        else if runAtLoad.count > 3 { runPenalty = 4 }
        else { runPenalty = 0 }
        add(
            "run-at-load",
            "RunAtLoad ajanları",
            "\(runAtLoad.count) etkin ajan yüklendiği anda çalışacak şekilde işaretli.",
            runPenalty
        )

        let keepAlivePenalty: Int
        if keepAlive.count > 3 { keepAlivePenalty = 8 }
        else if keepAlive.count > 0 { keepAlivePenalty = 3 }
        else { keepAlivePenalty = 0 }
        add(
            "keep-alive",
            "KeepAlive ajanları",
            "\(keepAlive.count) etkin ajan çıkarsa yeniden başlatılmak üzere işaretli.",
            keepAlivePenalty
        )

        add(
            "missing-program",
            "Programı eksik öğeler",
            "\(missing.count) etkin ajanın çalıştırılabilir dosyası bulunamadı.",
            missing.isEmpty ? 0 : min(20, 8 + missing.count * 4)
        )
        add(
            "unsigned",
            "İmzasız çalıştırılabilirler",
            "\(unsigned.count) etkin ajan imzasız bir dosyayı çalıştırıyor.",
            unsigned.isEmpty ? 0 : min(15, 6 + unsigned.count * 3)
        )
        add(
            "unknown-publisher",
            "Yayıncısı bilinmeyen öğeler",
            "\(unknown.count) etkin ajanın yayıncısı doğrulanamadı.",
            unknown.isEmpty ? 0 : min(10, 3 + unknown.count * 2)
        )

        let totalPenalty = factors.reduce(0) { $0 + $1.penalty }
        let score = max(0, 100 - totalPenalty)
        let level: StartupLoadLevel
        if score >= 80 { level = .low }
        else if score >= 55 { level = .medium }
        else { level = .high }

        let sortedFactors = factors.sorted { lhs, rhs in
            if lhs.penalty != rhs.penalty { return lhs.penalty > rhs.penalty }
            return lhs.id < rhs.id
        }

        return StartupLoadSummary(
            score: score,
            level: level,
            factors: sortedFactors,
            explanation: "Gerçek açılış süresi macOS genel API'siyle ölçülemez. Bu gösterge etkin kullanıcı ajanları, Giriş/Arka Plan öğeleri, RunAtLoad/KeepAlive bayrakları ve imza uyarılarından hesaplanır.",
            enabledUserAgentCount: enabledUser.count,
            backgroundItemCount: background.count
        )
    }
}
