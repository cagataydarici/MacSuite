import Foundation

public enum MaintenanceStatus: String, Sendable {
    case ok
    case notice
    case unavailable
}

public struct MaintenanceCheck: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let detail: String
    public let status: MaintenanceStatus
    public let systemImage: String
    public let commandHint: String?

    public init(id: String, title: String, detail: String, status: MaintenanceStatus, systemImage: String, commandHint: String? = nil) {
        self.id = id
        self.title = title
        self.detail = detail
        self.status = status
        self.systemImage = systemImage
        self.commandHint = commandHint
    }
}

public struct MaintenanceReport: Sendable {
    public let generatedAt: Date
    public let checks: [MaintenanceCheck]

    public init(generatedAt: Date = Date(), checks: [MaintenanceCheck]) {
        self.generatedAt = generatedAt
        self.checks = checks
    }
}

/// Salt okunur bakım denetimleri: Spotlight durumu, yerel APFS anlık görüntüleri ve yetki gerektiren
/// işlemler için dürüst yönlendirme. Kabuk kullanılmaz, yetki yükseltilmez, hiçbir şey silinmez.
public struct MaintenanceEngine {
    public typealias CommandRunner = ([String]) -> String?

    public let home: URL
    private let runner: CommandRunner

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser, runner: @escaping CommandRunner = MaintenanceEngine.runReadOnly) {
        self.home = home
        self.runner = runner
    }

    public func report() -> MaintenanceReport {
        let spotlight = Self.parseSpotlightStatus(runner(["/usr/bin/mdutil", "-s", "/"]))
        let snapshots = Self.parseLocalSnapshots(runner(["/usr/bin/tmutil", "listlocalsnapshots", "/"]))

        var checks: [MaintenanceCheck] = []

        let spotlightCheck: MaintenanceCheck
        switch spotlight {
        case .some(true):
            spotlightCheck = MaintenanceCheck(
                id: "spotlight", title: "Spotlight dizini",
                detail: "Spotlight dizinleme bu disk için etkin görünüyor.",
                status: .ok, systemImage: "magnifyingglass"
            )
        case .some(false):
            spotlightCheck = MaintenanceCheck(
                id: "spotlight", title: "Spotlight dizini",
                detail: "Spotlight dizinleme kapalı görünüyor. Açmak için Sistem Ayarları › Spotlight kullanılabilir.",
                status: .notice, systemImage: "magnifyingglass"
            )
        case .none:
            spotlightCheck = MaintenanceCheck(
                id: "spotlight", title: "Spotlight dizini",
                detail: "`mdutil -s /` yanıtı okunamadı (izin veya sistem kısıtı).",
                status: .unavailable, systemImage: "magnifyingglass"
            )
        }
        checks.append(spotlightCheck)

        if snapshots.isEmpty {
            checks.append(MaintenanceCheck(
                id: "snapshots", title: "Yerel APFS anlık görüntüleri",
                detail: "`tmutil listlocalsnapshots /` yerel Time Machine anlık görüntüsü bildirmedi.",
                status: .ok, systemImage: "clock.arrow.2.circlepath"
            ))
        } else {
            checks.append(MaintenanceCheck(
                id: "snapshots", title: "Yerel APFS anlık görüntüleri",
                detail: "\(snapshots.count) yerel anlık görüntü bulundu (\(snapshots.prefix(3).joined(separator: ", "))\(snapshots.count > 3 ? "…" : "")). MacSuite bunları otomatik silmez; yönetim Time Machine / Disk İzgesi'ne bırakılır.",
                status: .notice, systemImage: "clock.arrow.2.circlepath"
            ))
        }

        checks.append(MaintenanceCheck(
            id: "dns", title: "DNS önbelleği",
            detail: "Temizlik yönetici yetkisi gerektirir; MacSuite yetki yükseltmez ve komut çalıştırmaz. İstersen Terminal'de kendin uygulayabilirsin.",
            status: .unavailable, systemImage: "network",
            commandHint: "sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder"
        ))
        checks.append(MaintenanceCheck(
            id: "disk", title: "Disk doğrulama",
            detail: "APFS First Aid doğrulaması uzun sürebilir ve Disk İzgesi gerektirir; MacSuite bunu otomatik başlatmaz. Disk SMART durumu Donanım sayfasında raporlanır.",
            status: .unavailable, systemImage: "internaldrive",
            commandHint: "/System/Applications/Utilities/Disk Utility.app"
        ))
        return MaintenanceReport(checks: checks)
    }

    // MARK: - Parsers (test edilebilir)

    /// `mdutil -s /` çıktısından dizinleme durumunu çıkarır. Belirsizse nil.
    public static func parseSpotlightStatus(_ output: String?) -> Bool? {
        guard let output = output?.lowercased() else { return nil }
        if output.contains("indexing enabled") { return true }
        if output.contains("indexing disabled") { return false }
        return nil
    }

    /// `tmutil listlocalsnapshots /` çıktısındaki anlık görüntü adlarını döndürür.
    public static func parseLocalSnapshots(_ output: String?) -> [String] {
        guard let output else { return [] }
        let names = output
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.contains("com.apple.TimeMachine.") }
            .map { line -> String in
                let parts = line.split(separator: ".")
                if parts.count >= 3 { return parts.suffix(2).joined(separator: ".") }
                return line
            }
        return Array(Set(names)).sorted()
    }

    public static func runReadOnly(_ arguments: [String]) -> String? {
        guard let executable = arguments.first, FileManager.default.isExecutableFile(atPath: executable) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = Array(arguments.dropFirst())
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do { try process.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
