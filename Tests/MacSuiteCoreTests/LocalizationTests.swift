import XCTest
@testable import MacSuiteCore

final class LocalizationTests: XCTestCase {
    func testLanguageMetadata() {
        XCTAssertEqual(AppLanguage.allCases.map(\.rawValue), ["tr", "en", "de", "es", "ja"])
        XCTAssertEqual(AppLanguage.turkish.title, "Türkçe")
        XCTAssertEqual(AppLanguage.english.title, "English")
        XCTAssertEqual(AppLanguage.german.title, "Deutsch")
        XCTAssertEqual(AppLanguage.spanish.title, "Español")
        XCTAssertEqual(AppLanguage.japanese.title, "日本語")
        XCTAssertEqual(AppLanguage.turkish.localeIdentifier, "tr_TR")
        XCTAssertEqual(AppLanguage.english.localeIdentifier, "en_US")
        XCTAssertEqual(AppLanguage.german.localeIdentifier, "de_DE")
        XCTAssertEqual(AppLanguage.spanish.localeIdentifier, "es_ES")
        XCTAssertEqual(AppLanguage.japanese.localeIdentifier, "ja_JP")
    }

    func testCatalogLookupAndFallbacks() {
        XCTAssertEqual(TranslationCatalog.lookup(english: "Cancel", language: .german), "Abbrechen")
        XCTAssertEqual(TranslationCatalog.lookup(english: "Cancel", language: .spanish), "Cancelar")
        XCTAssertEqual(TranslationCatalog.lookup(english: "Cancel", language: .japanese), "キャンセル")
        XCTAssertEqual(TranslationCatalog.lookup(english: "%@ item(s)", language: .german), "%@ Element(e)")
        XCTAssertEqual(TranslationCatalog.lookup(english: "%@ item(s)", language: .spanish), "%@ elemento(s)")
        XCTAssertEqual(TranslationCatalog.lookup(english: "%@ item(s)", language: .japanese), "%@ 件")
        XCTAssertNil(TranslationCatalog.lookup(english: "Cancel", language: .turkish))
        XCTAssertNil(TranslationCatalog.lookup(english: "Cancel", language: .english))
        XCTAssertNil(TranslationCatalog.lookup(english: "This key does not exist", language: .german))
        XCTAssertNil(TranslationCatalog.lookup(english: "This key does not exist", language: .spanish))
        XCTAssertNil(TranslationCatalog.lookup(english: "This key does not exist", language: .japanese))
        XCTAssertEqual(TranslationCatalog.germanEntryCount, 656)
        XCTAssertEqual(TranslationCatalog.spanishEntryCount, 656)
        XCTAssertEqual(TranslationCatalog.japaneseEntryCount, 656)
        XCTAssertEqual(TranslationCatalog.germanTable.count, 656)
        XCTAssertEqual(TranslationCatalog.spanishTable.count, 656)
        XCTAssertEqual(TranslationCatalog.japaneseTable.count, 656)
    }

    func testTemplateFormattingSupportsSequentialPositionalAndLiteralPercent() {
        XCTAssertEqual(TranslationCatalog.format("%@ von %@", arguments: ["10", "20"]), "10 von 20")
        XCTAssertEqual(TranslationCatalog.format("%2$@ von %1$@", arguments: ["10", "20"]), "20 von 10")
        XCTAssertEqual(TranslationCatalog.format("%@ %% belegt", arguments: ["40"]), "40 % belegt")
        XCTAssertEqual(TranslationCatalog.format("%%", arguments: []), "%")
        XCTAssertEqual(TranslationCatalog.format("%@/100", arguments: ["85"]), "85/100")
        XCTAssertEqual(TranslationCatalog.format("Top %@", arguments: ["15"]), "Top 15")
    }

    func testAllCatalogsMatchEnglishSourcesAndPlaceholders() {
        let tables: [(String, [String: String])] = [
            ("German", TranslationCatalog.germanTable),
            ("Spanish", TranslationCatalog.spanishTable),
            ("Japanese", TranslationCatalog.japaneseTable)
        ]
        for (name, table) in tables {
            XCTAssertEqual(table.count, 656, "\(name) catalog should cover every English source key")
            for (english, translated) in table {
                XCTAssertFalse(translated.isEmpty, "Empty \(name) translation for: \(english)")
                XCTAssertEqual(
                    placeholders(in: english),
                    placeholders(in: translated),
                    "\(name) placeholder mismatch for: \(english) => \(translated)"
                )
            }
        }
        XCTAssertEqual(Set(TranslationCatalog.germanTable.keys), Set(TranslationCatalog.spanishTable.keys))
        XCTAssertEqual(Set(TranslationCatalog.germanTable.keys), Set(TranslationCatalog.japaneseTable.keys))
    }

    /// Normalizes `%%`, `%@` and positional `%1$@` tokens so translations may reorder arguments.
    private func placeholders(in value: String) -> [String] {
        let chars = Array(value)
        var result: [String] = []
        var index = 0
        while index < chars.count {
            guard chars[index] == "%", index + 1 < chars.count else {
                index += 1
                continue
            }
            let next = chars[index + 1]
            if next == "%" {
                result.append("%")
                index += 2
                continue
            }
            if next == "@" {
                result.append("@")
                index += 2
                continue
            }
            if next.isNumber {
                var cursor = index + 1
                while cursor < chars.count, chars[cursor].isNumber { cursor += 1 }
                if cursor + 1 < chars.count, chars[cursor] == "$", chars[cursor + 1] == "@" {
                    result.append("@" + String(chars[(index + 1)..<cursor]))
                    index = cursor + 2
                    continue
                }
            }
            index += 1
        }
        return result.sorted()
    }
}
