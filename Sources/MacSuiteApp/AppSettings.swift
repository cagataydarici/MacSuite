import AppKit
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case turkish = "tr"
    case english = "en"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }
}

enum AppViewMode: String, CaseIterable, Identifiable {
    case simple = "simple"
    case advanced = "advanced"

    var id: String { rawValue }
    var title: String {
        L(rawValue == "simple" ? "Basit" : "Gelişmiş", rawValue == "simple" ? "Simple" : "Advanced")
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
        static let sampleInterval = "settings.sampleInterval"
        static let quarantineDuplicates = "settings.quarantineDuplicates"
        static let quarantineUninstalls = "settings.quarantineUninstalls"
        static let menuBarOnly = "settings.menuBarOnly"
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

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let language = AppLanguage(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .turkish
        let viewMode = AppViewMode(rawValue: defaults.string(forKey: Keys.viewMode) ?? "") ?? .advanced
        let appearance = AppAppearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        let savedInterval = defaults.integer(forKey: Keys.sampleInterval)
        let interval = Self.intervalOptions.contains(savedInterval) ? savedInterval : 2
        self.language = language
        self.viewMode = viewMode
        self.appearance = appearance
        self.sampleInterval = interval
        self.quarantineDuplicates = defaults.bool(forKey: Keys.quarantineDuplicates)
        self.quarantineUninstalls = defaults.bool(forKey: Keys.quarantineUninstalls)
        self.menuBarOnly = defaults.bool(forKey: Keys.menuBarOnly)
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

/// Basit iki dilli metin yardımcısı (Türkçe varsayılan, İngilizce beta kapsam).
func L(_ turkish: String, _ english: String) -> String {
    AppSettings.shared.language == .english ? english : turkish
}
