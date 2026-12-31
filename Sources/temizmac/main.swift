import Foundation
import MacSuiteCore

let appVersion = "0.1.0"

// MARK: - Yardımcılar

func stderrPrint(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func fail(_ message: String, code: Int32 = 2) -> Never {
    stderrPrint("Hata: \(message)")
    exit(code)
}

func padded(_ text: String, _ width: Int) -> String {
    if text.count >= width { return text }
    return text + String(repeating: " ", count: width - text.count)
}

func printJSON<T: Encodable>(_ value: T) {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? encoder.encode(value), let text = String(data: data, encoding: .utf8) else {
        fail("JSON çıktısı üretilemedi.", code: 1)
    }
    print(text)
}

func makeDateFormatter() -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "tr_TR")
    formatter.dateFormat = "dd.MM.yyyy HH:mm"
    return formatter
}

func confirm(_ prompt: String) -> Bool {
    print(prompt, terminator: " ")
    fflush(stdout)
    guard let answer = readLine() else { return false }
    let normalized = answer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return ["e", "evet", "y", "yes", "d", "devam"].contains(normalized)
}

// MARK: - Argüman ayrıştırma

struct CLIArguments {
    var command: String = "help"
    var json = false
    var assumeYes = false
    var dryRun = false
    var permanent = false
    var quarantine = false
    var categories: Set<CleanCategory>?
    var minSizeMB: Double = 0
    var olderThanDays: Int = 0
    var match: String?
    var limit: Int = 20
}

func parseArguments(_ raw: [String]) -> CLIArguments {
    var result = CLIArguments()
    var index = 0

    while index < raw.count {
        let arg = raw[index]

        func takeValue() -> String? {
            index += 1
            return index < raw.count ? raw[index] : nil
        }

        switch arg {
        case "help", "--help", "-h":
            result.command = "help"
        case "version", "--version":
            result.command = "version"
        case "scan", "clean", "history", "doctor", "ports":
            result.command = arg
        case "--json":
            result.json = true
        case "--yes", "-y":
            result.assumeYes = true
        case "--dry-run":
            result.dryRun = true
        case "--permanent":
            result.permanent = true
        case "--quarantine":
            result.quarantine = true
        case "--category":
            guard let value = takeValue() else {
                fail("--category için değer gerekli: cache, log, developer, trash")
            }
            var set = result.categories ?? []
            for part in value.split(separator: ",") {
                let key = part.trimmingCharacters(in: .whitespaces).lowercased()
                switch key {
                case "cache", "caches":
                    set.insert(.cache)
                case "log", "logs":
                    set.insert(.log)
                case "developer", "dev", "gelistirici", "geliştirici":
                    set.insert(.developer)
                case "trash":
                    set.insert(.trash)
                default:
                    fail("Geçersiz kategori: \(part) (geçerli: cache, log, developer, trash)")
                }
            }
            result.categories = set
        case "--min-size":
            guard let value = takeValue(), let number = Double(value), number >= 0 else {
                fail("--min-size için MB cinsinden sayı gerekli (ör. 100)")
            }
            result.minSizeMB = number
        case "--older-than":
            guard let value = takeValue(), let number = Int(value), number >= 0 else {
                fail("--older-than için gün cinsinden tam sayı gerekli (ör. 7)")
            }
            result.olderThanDays = number
        case "--match":
            guard let value = takeValue(), !value.isEmpty else {
                fail("--match için metin gerekli")
            }
            result.match = value
        case "--limit":
            guard let value = takeValue(), let number = Int(value), number > 0 else {
                fail("--limit için pozitif tam sayı gerekli")
            }
            result.limit = number
        default:
            if arg.hasPrefix("-") {
                fail("Bilinmeyen seçenek: \(arg) (yardım için: temizmac help)")
            } else {
                fail("Bilinmeyen komut: \(arg) (yardım için: temizmac help)")
            }
        }
        index += 1
    }

    return result
}

func makeScanOptions(_ args: CLIArguments) -> ScanOptions {
    ScanOptions(
        categories: args.categories ?? Set(CleanCategory.allCases),
        minAgeDays: args.olderThanDays,
        minSizeBytes: Int64(args.minSizeMB * 1024 * 1024),
        nameFilter: args.match
    )
}

// MARK: - Çıktılar

func printHelp() {
    print("""
    MacSuite \(appVersion) — Mac'in için güvenli temizlik motoru

    KULLANIM
      temizmac <komut> [seçenekler]

    KOMUTLAR
      scan       Bilinen temizlenebilir klasörleri tara ve raporla (salt okunur)
      clean      Seçili öğeleri Çöp Kutusu'na taşı (Çöp Kutusu için kalıcı siler; --quarantine ile geri yüklenebilir arşive taşır)
      doctor     Developer environment, toolchains and cache roots (read-only; --json)
      ports      Listening TCP ports with PID/process (read-only; --json)
      history    Son temizlik kayıtlarını göster
      version    Sürüm bilgisini yaz
      help       Bu yardımı göster

    SEÇENEKLER
      --category <cache|log|developer|trash>   Yalnızca bu kategori(ler)i dahil et (virgülle birden fazla)
      --min-size <MB>                En az bu boyuttaki öğeler
      --older-than <gün>             En az bu kadar gün önce değiştirilmiş öğeler
      --match <metin>                Öğe adında arama (büyük/küçük harf duyarsız)
      --dry-run                      clean: hiçbir şeyi silmeden önizleme
      --yes, -y                      clean: onay sormadan uygula
      --permanent                    clean: Çöp Kutusu'nu kalıcı olarak boşalt
      --quarantine                   clean: Çöp Kutusu dışındaki öğeleri MacSuite Karantinası'na taşı (geri yüklenebilir)
      --json                         Çıktıyı JSON olarak ver
      --limit <n>                    history: son n kayıt (varsayılan 20)

    ÖRNEKLER
      temizmac scan
      temizmac scan --category cache --min-size 100
      temizmac clean --category cache --match lima --dry-run
      temizmac clean --category log --yes
      temizmac scan --category developer
      temizmac doctor --json
      temizmac ports
      temizmac clean --category developer --quarantine --dry-run
      temizmac clean --category trash --permanent --yes
      temizmac history --limit 10
    """)
}

func printReport(_ report: ScanReport) {
    print("MacSuite — Tarama Raporu (\(makeDateFormatter().string(from: report.generatedAt)))")
    print("")
    guard !report.items.isEmpty else {
        print("Temizlenecek öğe bulunamadı.")
        return
    }

    let headers = ["Kategori", "Boyut", "Güvenlik", "Öğe", "Yol"]
    let rows = report.items.map { item in
        [item.category.title, ByteFormatter.string(item.byteSize), item.safety.title, item.name, item.displayPath]
    }

    var widths = headers.map { $0.count }
    for row in rows {
        for (column, cell) in row.enumerated() {
            widths[column] = max(widths[column], cell.count)
        }
    }

    func line(_ cells: [String]) -> String {
        var output: [String] = []
        for (column, cell) in cells.enumerated() {
            output.append(column == cells.count - 1 ? cell : padded(cell, widths[column]))
        }
        return output.joined(separator: "  ")
    }

    print(line(headers))
    print(widths.map { String(repeating: "─", count: $0) }.joined(separator: "  "))
    for row in rows {
        print(line(row))
    }

    print("")
    print("Toplam: \(ByteFormatter.string(report.totalBytes)) taranabilir")
    let parts = CleanCategory.allCases
        .map { "\($0.title): \(ByteFormatter.string(report.totalBytes(for: $0)))" }
        .joined(separator: " · ")
    print("  \(parts)")

    let noted = report.items.filter { $0.note != nil }
    if !noted.isEmpty {
        print("")
        print("Notlar:")
        for item in noted {
            print("  • \(item.name): \(item.note ?? "")")
        }
    }

    print("")
    print("Silmek için: temizmac clean --yes    ·    Önizleme: temizmac clean --dry-run")
}

func printCleanPreview(_ items: [ScanItem], permanent: Bool, quarantine: Bool) {
    let total = items.reduce(Int64(0)) { $0 + $1.byteSize }
    print("Temizlenecek \(items.count) öğe (toplam \(ByteFormatter.string(total))):")
    for item in items {
        let action: String
        if item.category == .trash {
            action = permanent ? "KALICI silinecek" : "atlanacak — --permanent gerekli"
        } else {
            action = quarantine ? "MacSuite Karantinası'na taşınacak (geri yüklenebilir)" : "Çöp Kutusu'na taşınacak"
        }
        print("  • [\(item.category.title)] \(item.name) — \(ByteFormatter.string(item.byteSize))  (\(action))")
    }
}

// MARK: - Komutlar

func runScan(_ args: CLIArguments) {
    let scanner = SystemScanner()
    let report = scanner.scan(options: makeScanOptions(args))
    if args.json {
        printJSON(report)
    } else {
        printReport(report)
    }
}

func runClean(_ args: CLIArguments) {
    let scanner = SystemScanner()
    let report = scanner.scan(options: makeScanOptions(args))

    if report.items.isEmpty {
        if args.json {
            printJSON([CleanResult]())
        } else {
            print("Temizlenecek öğe bulunamadı.")
        }
        return
    }

    if args.dryRun {
        if args.json {
            printJSON(report)
        } else {
            print("Önizleme (dry-run) — hiçbir şey silinmedi:")
            print("")
            printCleanPreview(report.items, permanent: args.permanent, quarantine: args.quarantine)
            print("")
            print("Toplam: \(ByteFormatter.string(report.totalBytes))")
        }
        return
    }

    if !args.json {
        printCleanPreview(report.items, permanent: args.permanent, quarantine: args.quarantine)
        print("")
    }

    if !args.assumeYes {
        if args.json {
            fail("--json ile clean için --yes de gerekli.")
        }
        let trashCount = report.items.filter { $0.category == .trash }.count
        var note = ""
        if trashCount > 0 && args.permanent {
            note = " DİKKAT: \(trashCount) Çöp Kutusu öğesi KALICI olarak silinecek!"
        }
        guard confirm("Devam edilsin mi?\(note) [e/H]") else {
            print("İptal edildi. Hiçbir şey silinmedi.")
            exit(0)
        }
        print("")
    }

    let cleaner = Cleaner()
    let results = cleaner.clean(
        items: report.items,
        options: CleanOptions(allowPermanentTrash: args.permanent, useQuarantine: args.quarantine)
    )

    if args.json {
        printJSON(results)
        return
    }

    for result in results {
        switch result.status {
        case .movedToTrash:
            print("  ✔ \(result.name) → Çöp Kutusu (\(ByteFormatter.string(result.byteSize)))")
        case .quarantined:
            print("  ✔ \(result.name) → Karantina (\(ByteFormatter.string(result.byteSize)))")
        case .removedPermanently:
            print("  ✔ \(result.name) kalıcı olarak silindi (\(ByteFormatter.string(result.byteSize)))")
        case .skipped:
            print("  ⏭ \(result.name) atlandı — \(result.message)")
        case .failed:
            print("  ✖ \(result.name) — \(result.message)")
        }
    }

    let quarantined = results.filter { $0.status == .quarantined }
    let trashed = results.filter { $0.status == .movedToTrash }
    let removed = results.filter { $0.status == .removedPermanently }
    let skippedCount = results.filter { $0.status == .skipped }.count
    let failedCount = results.filter { $0.status == .failed }.count
    let quarantinedBytes = quarantined.reduce(Int64(0)) { $0 + $1.byteSize }
    let trashedBytes = trashed.reduce(Int64(0)) { $0 + $1.byteSize }
    let removedBytes = removed.reduce(Int64(0)) { $0 + $1.byteSize }

    print("")
    print("Tamamlandı: \(quarantined.count) öğe Karantina'ya taşındı (\(ByteFormatter.string(quarantinedBytes))), " +
          "\(trashed.count) öğe Çöp Kutusu'na taşındı (\(ByteFormatter.string(trashedBytes))), " +
          "\(removed.count) kalıcı silindi (\(ByteFormatter.string(removedBytes))), " +
          "\(skippedCount) atlandı, \(failedCount) hata.")
    if quarantinedBytes > 0 {
        print("Not: Karantina'daki öğeler geri yüklenebilir; kalıcı silinene kadar diskte yer kaplamaya devam eder (MacSuite → Karantina).")
    }
    if trashedBytes > 0 {
        print("Not: Çöp Kutusu'na taşınan öğeler, Çöp Kutusu boşaltılana kadar diskte yer kaplamaya devam eder.")
    }
    if failedCount > 0 {
        exit(1)
    }
}

func runHistory(_ args: CLIArguments) {
    let entries = HistoryStore().load(limit: args.limit)
    if args.json {
        printJSON(entries)
        return
    }
    guard !entries.isEmpty else {
        print("Henüz temizlik geçmişi yok.")
        return
    }
    let formatter = makeDateFormatter()
    for entry in entries {
        print("\(formatter.string(from: entry.date))  \(entry.status.title)  " +
              "\(entry.category.title)  \(entry.name)  (\(ByteFormatter.string(entry.byteSize)))")
    }
}

// MARK: - Developer commands

func runDoctor(_ args: CLIArguments) {
    struct CacheEntry: Encodable { let name: String; let path: String; let bytes: Int64 }
    struct DoctorReport: Encodable {
        let generatedAt: Date
        let toolchain: [ToolchainEntry]
        let developerCaches: [CacheEntry]
        let totalCacheBytes: Int64
    }
    let home = FileManager.default.homeDirectoryForCurrentUser
    let roots: [(String, String)] = [
        ("Xcode DerivedData", "Library/Developer/Xcode/DerivedData"),
        ("npm cache", ".npm/_cacache"),
        ("Gradle caches", ".gradle/caches"),
        ("Maven repository", ".m2/repository"),
        ("pub cache", ".pub-cache"),
        ("Cargo registry cache", ".cargo/registry/cache"),
        ("Bun install cache", ".bun/install/cache")
    ]
    let caches: [CacheEntry] = roots.map { name, rel in
        let url = home.appendingPathComponent(rel, isDirectory: true)
        let bytes = FileManager.default.fileExists(atPath: url.path) ? (DiskUsage.bytes(at: url) ?? 0) : 0
        return CacheEntry(name: name, path: "~/" + rel, bytes: bytes)
    }
    let report = DoctorReport(
        generatedAt: Date(),
        toolchain: ToolchainScanner().scan(),
        developerCaches: caches,
        totalCacheBytes: caches.reduce(0) { $0 + $1.bytes }
    )
    if args.json {
        printJSON(report)
        return
    }
    print("MacSuite — Developer Environment\n")
    print("Toolchains:")
    for tool in report.toolchain {
        let mark = tool.available ? "✔" : "·"
        print("  \(mark) \(padded(tool.name, 20)) \(tool.version)")
    }
    print("\nDeveloper caches (read-only):")
    for cache in caches.sorted(by: { $0.bytes > $1.bytes }) {
        print("  \(padded(ByteFormatter.string(cache.bytes), 10))  \(padded(cache.name, 22)) \(cache.path)")
    }
    print("\nToplam: \(ByteFormatter.string(report.totalCacheBytes)) — temizlik için: temizmac clean --category developer --quarantine --dry-run")
}

func runPorts(_ args: CLIArguments) {
    let bindings = PortScanner().scan()
    if args.json {
        printJSON(bindings)
        return
    }
    guard !bindings.isEmpty else {
        print("Dinleyen TCP portu bulunamadı.")
        return
    }
    print("Port   PID     Süreç                       Adres                 Koruma")
    print("─────  ──────  ──────────────────────────  ────────────────────  ──────")
    for binding in bindings {
        print("\(padded("\(binding.port)", 5))  \(padded("\(binding.pid)", 6))  \(padded(binding.processName, 26))  \(padded(binding.address, 20))  \(binding.isProtected ? "korumalı" : "-")")
    }
}

// MARK: - Giriş noktası

let args = parseArguments(Array(CommandLine.arguments.dropFirst()))

switch args.command {
case "scan":
    runScan(args)
case "clean":
    runClean(args)
case "doctor":
    runDoctor(args)
case "ports":
    runPorts(args)
case "history":
    runHistory(args)
case "version":
    print("temizmac \(appVersion)")
case "help":
    printHelp()
default:
    printHelp()
}
