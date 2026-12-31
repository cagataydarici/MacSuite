import AppKit
import ServiceManagement
import SwiftUI
import MacSuiteCore

enum AppViewMode: String, CaseIterable, Identifiable {
    case simple = "simple"
    case advanced = "advanced"

    var id: String { rawValue }
    var title: String {
        L(rawValue == "simple" ? "Basit" : "Gelişmiş", rawValue == "simple" ? "Simple" : "Advanced")
    }
}

/// Renk profili: “Noir & Champagne” (füme + düşük doygunluklu mücevher tonları) veya
/// “Pure Graphite” (yalnızca grafit/çelik + tek şampanya vurgusu, yan renkler tamamen nötr).
enum ThemeProfile: String, CaseIterable, Identifiable {
    case noirChampagne = "noir"
    case pureGraphite = "graphite"
    case midnightSapphire = "sapphire"
    case roseTitanium = "rose"
    case emeraldSlate = "emerald"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .noirChampagne: return "Noir & Champagne"
        case .pureGraphite: return "Pure Graphite"
        case .midnightSapphire: return "Midnight Sapphire"
        case .roseTitanium: return "Rose Titanium"
        case .emeraldSlate: return "Emerald Slate"
        }
    }

    var detail: String {
        switch self {
        case .noirChampagne:
            return L("Füme cam + şampanya altını + düşük doygunluklu mücevher tonları (safir, erik, adaçayı, gül).", "Smoked glass + champagne gold + low-saturation jewel tones (sapphire, plum, sage, rose).")
        case .pureGraphite:
            return L("Yalnızca grafit/çelik + tek şampanya vurgusu; yan renkler tamamen nötr.", "Graphite/steel only + a single champagne accent; secondary colors fully neutral.")
        case .midnightSapphire:
            return L("Gece çeliği + buz mavisi safir vurgusu; keskin, serin ve premium iOS görünümü.", "Midnight steel + icy sapphire accent; sharp, cool and premium iOS look.")
        case .roseTitanium:
            return L("Titanyum grisi + gül altını vurgusu; yumuşak ama keskin premium görünüm.", "Titanium gray + rose-gold accent; soft yet sharp premium look.")
        case .emeraldSlate:
            return L("Arduvaz + zümrüt/adaçayı vurgusu; sakin, doğal ve prestijli görünüm.", "Slate + emerald/sage accent; calm, natural and prestigious look.")
        }
    }
}

/// Profil vurgusunu kullan veya sabit bir aksan rengi seç.
enum AccentChoice: String, CaseIterable, Identifiable {
    case theme, champagne, sapphire, rose, emerald
    var id: String { rawValue }
    var title: String {
        switch self {
        case .theme: return L("Profil Vurgusu", "Theme Accent")
        case .champagne: return L("Şampanya", "Champagne")
        case .sapphire: return L("Safir", "Sapphire")
        case .rose: return L("Gül", "Rose")
        case .emerald: return L("Zümrüt", "Emerald")
        }
    }
    func nsColor(dark: Bool) -> NSColor? {
        let c: (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)
        switch self {
        case .theme: return nil
        case .champagne: c = (0.86, 0.73, 0.49, 0.56, 0.42, 0.20)
        case .sapphire: c = (0.58, 0.80, 1.00, 0.10, 0.36, 0.66)
        case .rose: c = (0.90, 0.66, 0.68, 0.64, 0.26, 0.32)
        case .emerald: c = (0.50, 0.86, 0.68, 0.08, 0.44, 0.30)
        }
        return dark ? NSColor(calibratedRed: c.0, green: c.1, blue: c.2, alpha: 1)
                    : NSColor(calibratedRed: c.3, green: c.4, blue: c.5, alpha: 1)
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L("Sistem", "System")
        case .light: return L("Açık", "Light")
        case .dark: return L("Koyu", "Dark")
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Kullanıcı tercihleri: dil, görünüm, tema, örnekleme aralığı, menü çubuğu modu ve karantina seçenekleri.
/// Tümü `UserDefaults`'ta saklanır; uygulama yeniden başlatılmadan uygulanır.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    static let intervalOptions = [1, 2, 5]

    enum Keys {
        static let language = "settings.language"
        static let viewMode = "settings.viewMode"
        static let appearance = "settings.appearance"
        static let themeProfile = "settings.themeProfile"
        static let customAccent = "settings.customAccent"
        static let sampleInterval = "settings.sampleInterval"
        static let quarantineDuplicates = "settings.quarantineDuplicates"
        static let quarantineUninstalls = "settings.quarantineUninstalls"
        static let menuBarOnly = "settings.menuBarOnly"
        static let excludedFolders = "settings.excludedFolders"
        static let cleanupSummary = "settings.cleanupSummary"
    }

    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Keys.language) }
    }
    @Published var viewMode: AppViewMode {
        didSet { defaults.set(viewMode.rawValue, forKey: Keys.viewMode) }
    }
    @Published var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }
    @Published var themeProfile: ThemeProfile {
        didSet { defaults.set(themeProfile.rawValue, forKey: Keys.themeProfile) }
    }
    @Published var customAccent: AccentChoice {
        didSet { defaults.set(customAccent.rawValue, forKey: Keys.customAccent) }
    }
    @Published var sampleInterval: Int {
        didSet {
            if !Self.intervalOptions.contains(sampleInterval) {
                sampleInterval = 2
                return
            }
            defaults.set(sampleInterval, forKey: Keys.sampleInterval)
        }
    }
    @Published var quarantineDuplicates: Bool {
        didSet { defaults.set(quarantineDuplicates, forKey: Keys.quarantineDuplicates) }
    }
    @Published var quarantineUninstalls: Bool {
        didSet { defaults.set(quarantineUninstalls, forKey: Keys.quarantineUninstalls) }
    }
    @Published var menuBarOnly: Bool {
        didSet {
            defaults.set(menuBarOnly, forKey: Keys.menuBarOnly)
            if oldValue != menuBarOnly { applyActivationPolicy() }
        }
    }
    @Published var excludedFolders: [String] {
        didSet { defaults.set(excludedFolders, forKey: Keys.excludedFolders) }
    }
    @Published var cleanupSummaryEnabled: Bool {
        didSet { defaults.set(cleanupSummaryEnabled, forKey: Keys.cleanupSummary) }
    }
    @Published var launchAtLogin = false
    @Published var launchAtLoginError: String?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let language = AppLanguage(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .turkish
        let viewMode = AppViewMode(rawValue: defaults.string(forKey: Keys.viewMode) ?? "") ?? .advanced
        let appearance = AppAppearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        let savedProfile = ThemeProfile(rawValue: defaults.string(forKey: Keys.themeProfile) ?? "") ?? .noirChampagne
        let savedAccent = AccentChoice(rawValue: defaults.string(forKey: Keys.customAccent) ?? "") ?? .theme
        // QA: MACSUITE_THEME_PROFILE=graphite|noir uygulama açılışında profili zorlar (kalıcı yazmaz).
        let envProfile = ProcessInfo.processInfo.environment["MACSUITE_THEME_PROFILE"].flatMap(ThemeProfile.init(rawValue:))
        // QA: MACSUITE_LANGUAGE=tr|en|de arayüz dilini yalnızca bu oturum için zorlar (kalıcı yazmaz).
        let envLanguage = ProcessInfo.processInfo.environment["MACSUITE_LANGUAGE"].flatMap(AppLanguage.init(rawValue:))
        let savedInterval = defaults.integer(forKey: Keys.sampleInterval)
        let interval = Self.intervalOptions.contains(savedInterval) ? savedInterval : 5
        self.language = envLanguage ?? language
        self.viewMode = viewMode
        self.appearance = appearance
        self.themeProfile = envProfile ?? savedProfile
        self.customAccent = savedAccent
        self.sampleInterval = interval
        self.quarantineDuplicates = defaults.bool(forKey: Keys.quarantineDuplicates)
        self.quarantineUninstalls = defaults.bool(forKey: Keys.quarantineUninstalls)
        self.menuBarOnly = defaults.bool(forKey: Keys.menuBarOnly)
        self.excludedFolders = defaults.stringArray(forKey: Keys.excludedFolders) ?? []
        if defaults.object(forKey: Keys.cleanupSummary) == nil {
            self.cleanupSummaryEnabled = true
        } else {
            self.cleanupSummaryEnabled = defaults.bool(forKey: Keys.cleanupSummary)
        }
    }

    // MARK: - Başlangıçta aç (SMAppService)

    func refreshLaunchAtLogin() {
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled
        switch status {
        case .enabled:
            launchAtLoginError = nil
        case .requiresApproval:
            launchAtLoginError = L(
                "Sistem Ayarları › Genel › Giriş Öğeleri bölümünde onay bekliyor.",
                "Waiting for approval in System Settings › General › Login Items."
            )
        case .notFound:
            launchAtLoginError = L(
                "Başlangıçta açma yalnızca paketlenmiş uygulamada (dist/MacSuite.app) çalışır.",
                "Launch at login only works in the bundled app (dist/MacSuite.app)."
            )
        default:
            launchAtLoginError = nil
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
        }
        refreshLaunchAtLogin()
    }

    // MARK: - Hariç klasörler

    func isExcluded(_ path: String) -> Bool {
        let normalized = URL(fileURLWithPath: path).standardizedFileURL.path
        return excludedFolders.contains { folder in
            normalized == folder || normalized.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
        }
    }

    func addExcludedFolder(_ path: String) {
        let normalized = URL(fileURLWithPath: path).standardizedFileURL.path
        guard normalized != "/", !normalized.isEmpty, !excludedFolders.contains(normalized) else { return }
        excludedFolders.append(normalized)
    }

    func removeExcludedFolder(_ path: String) {
        excludedFolders.removeAll { $0 == path }
    }

    /// Dock simgesini gizler/açar. Menü çubuğu öğesi uygulamayı ayakta tutar.
    func applyActivationPolicy() {
        DispatchQueue.main.async {
            let app = NSApplication.shared
            if AppSettings.shared.menuBarOnly {
                app.setActivationPolicy(.accessory)
            } else {
                app.setActivationPolicy(.regular)
                app.activate(ignoringOtherApps: true)
            }
        }
    }
}

/// Source-pair helper: Turkish is the default, English is the pivot for
/// additional languages (German today) resolved through `TranslationCatalog`.
func L(_ turkish: String, _ english: String) -> String {
    let language = AppSettings.shared.language
    switch language {
    case .turkish: return turkish
    case .english: return english
    default: return TranslationCatalog.lookup(english: english, language: language) ?? english
    }
}

/// Interpolated counterpart of `L`: `turkishFormat`/`englishFormat` contain `%@`
/// placeholders and `arguments` supply their values in order. Translations may
/// reorder placeholders with positional syntax (`%2$@`).
func LF(_ turkishFormat: String, _ englishFormat: String, _ arguments: [String]) -> String {
    let language = AppSettings.shared.language
    let template: String
    switch language {
    case .turkish: template = turkishFormat
    case .english: template = englishFormat
    default: template = TranslationCatalog.lookup(english: englishFormat, language: language) ?? englishFormat
    }
    return TranslationCatalog.format(template, arguments: arguments)
}

/// Locale for UI dates and numbers, following the selected language.
var appLocale: Locale { Locale(identifier: AppSettings.shared.language.localeIdentifier) }
