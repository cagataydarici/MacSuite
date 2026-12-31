import Foundation

/// UI language. Turkish is the source language and English is the pivot for
/// translations of additional languages.
public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case turkish = "tr"
    case english = "en"
    case german = "de"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "English"
        case .german: return "Deutsch"
        }
    }

    /// Locale used for dates and numbers in the UI.
    public var localeIdentifier: String {
        switch self {
        case .turkish: return "tr_TR"
        case .english: return "en_US"
        case .german: return "de_DE"
        }
    }
}

/// Catalog for languages added on top of the Turkish/English source pairs.
/// Keys are the English source strings (`L`) or `%@` format templates (`LF`);
/// missing entries fall back to English at the call site.
public enum TranslationCatalog {
    /// Returns the translation of `english` for `language`, or `nil` when the
    /// language is served directly by the Turkish/English pairs or the entry is missing.
    public static func lookup(english: String, language: AppLanguage) -> String? {
        switch language {
        case .turkish, .english:
            return nil
        case .german:
            return german[english]
        }
    }

    /// Renders a `%@` template with string arguments. Supports positional
    /// placeholders (`%2$@`) so translations can reorder arguments.
    public static func format(_ template: String, arguments: [String]) -> String {
        guard !arguments.isEmpty else {
            return template.replacingOccurrences(of: "%%", with: "%")
        }
        return String(format: template, arguments: arguments.map { $0 as CVarArg })
    }

    /// Number of German entries loaded at runtime.
    public static var germanEntryCount: Int { german.count }

    /// Loaded German table, exposed for completeness tests.
    static var germanTable: [String: String] { german }

    private static let german: [String: String] = {
        guard let data = GermanTranslations.json.data(using: .utf8),
              let table = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            return [:]
        }
        return table
    }()
}
