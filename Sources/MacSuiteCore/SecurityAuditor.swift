import Foundation

public enum SecurityCheckStatus: String, Sendable {
    case ok
    case warning
    case unknown

    public var title: String {
        switch self {
        case .ok: return "Uygun"
        case .warning: return "Dikkat"
        case .unknown: return "Bilinmiyor"
        }
    }
}

public struct SecurityCheck: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let status: SecurityCheckStatus
    public let detail: String
    public let recommendation: String?
}

/// Yerel güvenlik durumunu salt-okunur komutlarla denetler; hiçbir ayarı değiştirmez.
public struct SecurityAuditor {
    public init() {}

    public func run() -> [SecurityCheck] {
        [
            fileVaultCheck(),
            firewallCheck(),
            gatekeeperCheck(),
            sipCheck()
        ]
    }

    private func fileVaultCheck() -> SecurityCheck {
        let output = (HardwareDiagnostics.runProcess("/usr/bin/fdesetup", ["status"]) ?? "").lowercased()
        if output.contains("filevault is on") {
            return SecurityCheck(id: "filevault", title: "FileVault", status: .ok, detail: "Disk şifreleme açık.", recommendation: nil)
        }
        if output.contains("filevault is off") {
            return SecurityCheck(
                id: "filevault", title: "FileVault", status: .warning,
                detail: "Disk şifreleme kapalı.",
                recommendation: "Sistem Ayarları › Gizlilik ve Güvenlik bölümünden FileVault'u açabilirsin."
            )
        }
        return SecurityCheck(id: "filevault", title: "FileVault", status: .unknown, detail: "Durum okunamadı.", recommendation: nil)
    }

    private func firewallCheck() -> SecurityCheck {
        let output = (HardwareDiagnostics.runProcess("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"]) ?? "").lowercased()
        if output.contains("enabled") {
            return SecurityCheck(id: "firewall", title: "Uygulama Güvenlik Duvarı", status: .ok, detail: "Güvenlik duvarı açık.", recommendation: nil)
        }
        if output.contains("disabled") {
            return SecurityCheck(
                id: "firewall", title: "Uygulama Güvenlik Duvarı", status: .warning,
                detail: "Güvenlik duvarı kapalı.",
                recommendation: "Sistem Ayarları › Ağ › Güvenlik Duvarı bölümünden açabilirsin."
            )
        }
        return SecurityCheck(id: "firewall", title: "Uygulama Güvenlik Duvarı", status: .unknown, detail: "Durum okunamadı.", recommendation: nil)
    }

    private func gatekeeperCheck() -> SecurityCheck {
        let output = (HardwareDiagnostics.runProcess("/usr/sbin/spctl", ["--status"]) ?? "").lowercased()
        if output.contains("assessments enabled") {
            return SecurityCheck(id: "gatekeeper", title: "Gatekeeper", status: .ok, detail: "Uygulama doğrulaması etkin.", recommendation: nil)
        }
        if output.contains("assessments disabled") {
            return SecurityCheck(
                id: "gatekeeper", title: "Gatekeeper", status: .warning,
                detail: "Uygulama doğrulaması kapalı.",
                recommendation: "Gatekeeper'ı kapalı tutmak önerilmez."
            )
        }
        return SecurityCheck(id: "gatekeeper", title: "Gatekeeper", status: .unknown, detail: "Durum okunamadı.", recommendation: nil)
    }

    private func sipCheck() -> SecurityCheck {
        let output = (HardwareDiagnostics.runProcess("/usr/bin/csrutil", ["status"]) ?? "").lowercased()
        // Yalnızca ilk satırdaki genel durumu değerlendir; alt korumalar (Kext Signing vb.) ayrı satırlardır.
        let statusLine = (output.split(separator: "\n").first.map(String.init) ?? output)
        if statusLine.contains("status: enabled") {
            return SecurityCheck(id: "sip", title: "Sistem Bütünlüğü Koruması (SIP)", status: .ok, detail: "SIP etkin.", recommendation: nil)
        }
        if statusLine.contains("status: disabled") {
            return SecurityCheck(
                id: "sip", title: "Sistem Bütünlüğü Koruması (SIP)", status: .warning,
                detail: "SIP devre dışı.",
                recommendation: "SIP'i kapatmak güvenlik riski oluşturur; mümkünse etkinleştir."
            )
        }
        if statusLine.contains("custom configuration") || statusLine.contains("unknown") {
            return SecurityCheck(
                id: "sip", title: "Sistem Bütünlüğü Koruması (SIP)", status: .unknown,
                detail: "Özel yapılandırma algılandı (SIP durumu: unknown / custom).",
                recommendation: "Bu cihazda özel önyükleme yapılandırması var; bazı alt korumalar kapalı olabilir. MacSuite ayarları değiştirmez."
            )
        }
        return SecurityCheck(id: "sip", title: "Sistem Bütünlüğü Koruması (SIP)", status: .unknown, detail: "Durum okunamadı.", recommendation: nil)
    }
}
