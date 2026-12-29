import Darwin
import Foundation

public enum StartupItemKind: String, Codable, Sendable, CaseIterable {
    case userAgent
    case backgroundItem
    case globalAgent
    case globalDaemon
    case systemAgent
    case systemDaemon

    public var title: String {
        switch self {
        case .userAgent: return "Kullanıcı Ajanı"
        case .backgroundItem: return "Giriş / Arka Plan Öğesi"
        case .globalAgent: return "Sistem Ajanı (/Library)"
        case .globalDaemon: return "LaunchDaemon (/Library)"
        case .systemAgent: return "Apple Ajanı"
        case .systemDaemon: return "Apple Daemon"
        }
    }

    public var shortTitle: String {
        switch self {
        case .userAgent: return "Kullanıcı Ajanı"
        case .backgroundItem: return "Arka Plan"
        case .globalAgent: return "Sistem Ajanı"
        case .globalDaemon: return "Daemon"
        case .systemAgent: return "Apple Ajanı"
        case .systemDaemon: return "Apple Daemon"
        }
    }
}

public enum StartupControl: String, Sendable {
    case userToggleable
    case adminRequired
    case systemProtected
    case managedInSystemSettings

    public var title: String {
        switch self {
        case .userToggleable: return "MacSuite ile açılıp kapatılabilir"
        case .adminRequired: return "Yönetici izni gerekir (salt okunur)"
        case .systemProtected: return "Apple sistem öğesi (korunuyor)"
        case .managedInSystemSettings: return "Sistem Ayarları'ndan yönetilir"
        }
    }
}

public enum StartupRisk: String, Sendable {
    case ok
    case unknown
    case unsigned
    case missingProgram
    case system

    public var title: String {
        switch self {
        case .ok: return "Uygun"
        case .unknown: return "Yayıncı bilinmiyor"
        case .unsigned: return "İmzasız"
        case .missingProgram: return "Program eksik"
        case .system: return "Apple"
        }
    }

    public var isWarning: Bool {
        self == .unknown || self == .unsigned || self == .missingProgram
    }
}

public struct StartupItem: Identifiable, Sendable, Hashable {
    public let id: String
    public let label: String
    public let name: String
    public let path: String?
    public let program: String?
    public let kind: StartupItemKind
    public let publisher: String?
    public let isEnabled: Bool
    /// nil = bilinmiyor (ör. system domain daemon'ları `launchctl list` kullanıcı alanında görünmez)
    public let isLoaded: Bool?
    public let runAtLoad: Bool
    public let keepAlive: Bool
    public let control: StartupControl
    public let risk: StartupRisk
    public let detail: String?

    public var displayPath: String {
        guard let path else { return "—" }
        return (path as NSString).abbreviatingWithTildeInPath
    }
}

public struct StartupScanResult: Sendable {
    public let generatedAt: Date
    public let items: [StartupItem]

    public init(generatedAt: Date = Date(), items: [StartupItem]) {
        self.generatedAt = generatedAt
        self.items = items
    }

    public var userAgentItems: [StartupItem] { items.filter { $0.kind == .userAgent } }
    public var enabledUserAgentCount: Int { userAgentItems.filter(\.isEnabled).count }
    public var userManagedCount: Int { items.filter { $0.control == .userToggleable }.count }
    public var warningCount: Int { items.filter { $0.risk.isWarning }.count }
}

public enum StartupActionError: Error, LocalizedError, Equatable {
    case notToggleable(String)
    case sourceMissing(String)
    case conflict(String)
    case fileOperationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .notToggleable(let name):
            return "Bu öğe MacSuite ile açılıp kapatılamaz: \(name)"
        case .sourceMissing(let name):
            return "Öğenin plist dosyası bulunamadı: \(name)"
        case .conflict(let name):
            return "Hedef klasörde aynı adlı dosya zaten var: \(name)"
        case .fileOperationFailed(let message):
            return "Dosya işlemi başarısız: \(message)"
        }
    }
}

/// Başlangıç öğelerini analiz eder: kullanıcı LaunchAgents (açılıp kapatılabilir), /Library ajanları ve daemon'ları,
/// Apple sistem öğeleri ve `sfltool dumpbtm` ile Giriş/Arka Plan Öğeleri. Yayıncı imzası `codesign` ile doğrulanır.
public final class StartupManager {
    public typealias LaunchctlRunner = ([String]) -> Bool

    public let home: URL
    private let fileManager: FileManager
    private let launchctlRunner: LaunchctlRunner?

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        fileManager: FileManager = .default,
        launchctlRunner: LaunchctlRunner? = nil
    ) {
        self.home = home
        self.fileManager = fileManager
        self.launchctlRunner = launchctlRunner
    }

    public var userAgentsDirectory: URL {
        home.appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    public var disabledDirectory: URL {
        home.appendingPathComponent("Library/Application Support/MacSuite/DisabledLaunchAgents", isDirectory: true)
    }

    // MARK: - Tarama

    public func scan(includeLibrary: Bool = true, includeBTM: Bool = true, includeSystem: Bool = false) -> StartupScanResult {
        let loadedLabels = isTestEnvironment ? [] : Self.launchctlLoadedLabels()

        struct Source {
            let url: URL
            let kind: StartupItemKind
            let enabled: Bool
            let control: StartupControl
            let plistDisabled: Bool
        }

        var sources: [Source] = []
        for url in plistURLs(in: userAgentsDirectory) {
            sources.append(Source(url: url, kind: .userAgent, enabled: true, control: .userToggleable, plistDisabled: false))
        }
        for url in plistURLs(in: disabledDirectory) {
            sources.append(Source(url: url, kind: .userAgent, enabled: false, control: .userToggleable, plistDisabled: false))
        }
        if includeLibrary {
            for url in plistURLs(in: URL(fileURLWithPath: "/Library/LaunchAgents", isDirectory: true)) {
                sources.append(Source(url: url, kind: .globalAgent, enabled: true, control: .adminRequired, plistDisabled: false))
            }
            for url in plistURLs(in: URL(fileURLWithPath: "/Library/LaunchDaemons", isDirectory: true)) {
                sources.append(Source(url: url, kind: .globalDaemon, enabled: true, control: .adminRequired, plistDisabled: false))
            }
        }
        if includeSystem {
            for url in plistURLs(in: URL(fileURLWithPath: "/System/Library/LaunchAgents", isDirectory: true)) {
                sources.append(Source(url: url, kind: .systemAgent, enabled: true, control: .systemProtected, plistDisabled: true))
            }
            for url in plistURLs(in: URL(fileURLWithPath: "/System/Library/LaunchDaemons", isDirectory: true)) {
                sources.append(Source(url: url, kind: .systemDaemon, enabled: true, control: .systemProtected, plistDisabled: true))
            }
        }

        // İmza kontrollerini (codesign) eşzamanlı önceden hesapla; her program için bir kez çağrılır.
        var signatureCache: [String: SignatureInfo] = [:]
        var programs = Set<String>()
        for source in sources where source.kind != .systemAgent && source.kind != .systemDaemon {
            guard let plist = Self.readPlist(source.url), let program = Self.programPath(from: plist) else { continue }
            guard fileManager.isExecutableFile(atPath: program) else { continue }
            if program.hasPrefix("/System/") || program.hasPrefix("/usr/") || program.hasPrefix("/bin/") || program.hasPrefix("/sbin/") { continue }
            programs.insert(program)
        }
        if !programs.isEmpty {
            let lock = NSLock()
            let semaphore = DispatchSemaphore(value: 6)
            let group = DispatchGroup()
            let queue = DispatchQueue(label: "macsuite.startup.signatures", attributes: .concurrent)
            for program in programs {
                group.enter()
                queue.async {
                    semaphore.wait()
                    var local: [String: SignatureInfo] = [:]
                    let info = Self.signatureInfo(for: program, cache: &local)
                    semaphore.signal()
                    lock.lock()
                    signatureCache[program] = info
                    lock.unlock()
                    group.leave()
                }
            }
            group.wait()
        }

        var items: [StartupItem] = []
        for source in sources {
            if let item = parseAgentPlist(
                at: source.url,
                kind: source.kind,
                enabled: source.enabled,
                control: source.control,
                plistDisabled: source.plistDisabled,
                loadedLabels: loadedLabels,
                signatureCache: &signatureCache
            ) {
                items.append(item)
            }
        }

        // `sfltool dumpbtm` bazı sistemlerde (yüksek yük / servis gecikmesi) dakikalarca yanıt vermeyebilir;
        // 8 sn zaman aşımıyla sınırlanır, yanıt gelmezse BTM bölümü atlanır ve diğer öğeler gösterilir.
        if includeBTM, !isTestEnvironment, let output = Self.runProcessText("/usr/bin/sfltool", ["dumpbtm"], timeout: 8) {
            items.append(contentsOf: Self.parseBTMItems(output))
        }

        items.sort { lhs, rhs in
            let left = Self.kindOrder(lhs.kind)
            let right = Self.kindOrder(rhs.kind)
            if left != right { return left < right }
            if lhs.isEnabled != rhs.isEnabled { return lhs.isEnabled && !rhs.isEnabled }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
        return StartupScanResult(generatedAt: Date(), items: items)
    }

    // MARK: - Etkinleştirme / devre dışı bırakma (yalnızca kullanıcı ajanları)

    /// Kullanıcı LaunchAgent'ını güvenli ve geri alınabilir biçimde devre dışı bırakır / etkinleştirir.
    /// Devre dışı bırakma: `launchctl bootout` + plist'i `DisabledLaunchAgents` klasörüne taşıma.
    /// Etkinleştirme: plist'i geri taşıma + `launchctl bootstrap`.
    public func setEnabled(_ item: StartupItem, enabled: Bool) throws {
        guard item.kind == .userAgent, item.control == .userToggleable else {
            throw StartupActionError.notToggleable(item.name)
        }
        guard let path = item.path, path.hasSuffix(".plist") else {
            throw StartupActionError.sourceMissing(item.name)
        }
        let itemURL = URL(fileURLWithPath: path).standardizedFileURL
        func normalizedDirectory(_ url: URL) -> String {
            var normalized = url.resolvingSymlinksInPath().standardizedFileURL.path
            // APFS firmlink: /private/var ile /var aynı dizindir; karşılaştırmayı tek biçime indir.
            if normalized.hasPrefix("/private/var/") || normalized.hasPrefix("/private/tmp/") || normalized.hasPrefix("/private/etc/") {
                normalized.removeFirst("/private".count)
            }
            while normalized.count > 1 && normalized.hasSuffix("/") {
                normalized.removeLast()
            }
            return normalized
        }
        let itemDirectory = normalizedDirectory(itemURL.deletingLastPathComponent())
        guard itemDirectory == normalizedDirectory(userAgentsDirectory)
            || itemDirectory == normalizedDirectory(disabledDirectory) else {
            throw StartupActionError.notToggleable(item.name)
        }
        let filename = itemURL.lastPathComponent
        let activeURL = userAgentsDirectory.appendingPathComponent(filename)
        let disabledURL = disabledDirectory.appendingPathComponent(filename)

        if enabled {
            guard fileManager.fileExists(atPath: disabledURL.path) else {
                if fileManager.fileExists(atPath: activeURL.path) { return }
                throw StartupActionError.sourceMissing(item.name)
            }
            if fileManager.fileExists(atPath: activeURL.path) {
                throw StartupActionError.conflict(filename)
            }
            do {
                try fileManager.createDirectory(at: userAgentsDirectory, withIntermediateDirectories: true)
                try fileManager.moveItem(at: disabledURL, to: activeURL)
            } catch {
                throw StartupActionError.fileOperationFailed(error.localizedDescription)
            }
            _ = runLaunchctl(["bootstrap", "gui/\(getuid())", activeURL.path])
        } else {
            guard fileManager.fileExists(atPath: activeURL.path) else {
                if fileManager.fileExists(atPath: disabledURL.path) { return }
                throw StartupActionError.sourceMissing(item.name)
            }
            _ = runLaunchctl(["bootout", "gui/\(getuid())", activeURL.path])
            do {
                try fileManager.createDirectory(at: disabledDirectory, withIntermediateDirectories: true)
                if fileManager.fileExists(atPath: disabledURL.path) {
                    throw StartupActionError.conflict(filename)
                }
                try fileManager.moveItem(at: activeURL, to: disabledURL)
            } catch let error as StartupActionError {
                throw error
            } catch {
                throw StartupActionError.fileOperationFailed(error.localizedDescription)
            }
        }
    }

    // MARK: - Parsers (test edilebilir)

    public static func parseLaunchctlList(_ output: String) -> Set<String> {
        var labels = Set<String>()
        for line in output.split(separator: "\n").dropFirst() {
            let parts = line.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count == 3 else { continue }
            let label = parts[2].trimmingCharacters(in: .whitespaces)
            if !label.isEmpty { labels.insert(label) }
        }
        return labels
    }

    /// `sfltool dumpbtm` çıktısındaki Giriş / Arka Plan Öğeleri'ni (legacy ve developer kayıtları hariç) ayrıştırır.
    static func parseBTMItems(_ output: String) -> [StartupItem] {
        var blocks: [[String: String]] = []
        var current: [String: String]?

        for rawLine in output.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(rawLine)
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("#"), trimmed.hasSuffix(":") {
                let middle = trimmed.dropFirst().dropLast()
                if !middle.isEmpty, middle.allSatisfy({ $0.isNumber }) {
                    if let current { blocks.append(current) }
                    current = [:]
                    continue
                }
            }
            guard current != nil, let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if !key.isEmpty, !key.hasPrefix("#") {
                current?[key] = value
            }
        }
        if let current { blocks.append(current) }

        var items: [StartupItem] = []
        for (index, block) in blocks.enumerated() {
            guard let name = block["Name"], !name.isEmpty, name != "(null)" else { continue }
            let rawType = block["Type"] ?? ""
            let typeToken = rawType.split(separator: " ").first.map(String.init)?.lowercased() ?? ""
            if typeToken.contains("legacy") || typeToken.contains("developer") { continue }

            let identifier = block["Identifier"] ?? "btm-\(index)"
            let disposition = (block["Disposition"] ?? "").lowercased()
            let enabled = disposition
                .replacingOccurrences(of: "[", with: "")
                .replacingOccurrences(of: "]", with: "")
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .contains("enabled")

            let developer = block["Developer Name"].flatMap { $0 == "(null)" || $0.isEmpty ? nil : $0 }
            let urlString = block["URL"].flatMap { $0 == "(null)" || $0.isEmpty ? nil : $0 }
            let path = urlString.flatMap { URL(string: $0)?.path ?? $0 }
            let executable = block["Executable Path"].flatMap { $0 == "(null)" || $0.isEmpty ? nil : $0 }

            items.append(StartupItem(
                id: "background:\(identifier):\(index)",
                label: identifier,
                name: name,
                path: path,
                program: executable,
                kind: .backgroundItem,
                publisher: developer,
                isEnabled: enabled,
                isLoaded: nil,
                runAtLoad: false,
                keepAlive: false,
                control: .managedInSystemSettings,
                risk: developer == nil ? .unknown : .ok,
                detail: "Tür: \(typeToken) · Sistem Ayarları › Genel › Giriş Öğeleri bölümünden yönetilir."
            ))
        }
        return items
    }

    // MARK: - Plist ayrıştırma

    private struct SignatureInfo {
        let publisher: String?
        let unsigned: Bool
        let adHoc: Bool
    }

    private func plistURLs(in directory: URL) -> [URL] {
        guard let children = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return children
            .filter { $0.pathExtension.lowercased() == "plist" }
            .sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
    }

    private static func readPlist(_ url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
    }

    private static func programPath(from plist: [String: Any]) -> String? {
        let raw = (plist["Program"] as? String) ?? ((plist["ProgramArguments"] as? [String])?.first)
        return raw.map { ($0 as NSString).expandingTildeInPath }
    }

    private func parseAgentPlist(
        at url: URL,
        kind: StartupItemKind,
        enabled: Bool,
        control: StartupControl,
        plistDisabled: Bool,
        loadedLabels: Set<String>,
        signatureCache: inout [String: SignatureInfo]
    ) -> StartupItem? {
        guard let plist = Self.readPlist(url) else { return nil }

        let label = (plist["Label"] as? String) ?? url.deletingPathExtension().lastPathComponent
        let program = Self.programPath(from: plist)
        let runAtLoad = (plist["RunAtLoad"] as? Bool) ?? false
        var keepAlive = false
        if let value = plist["KeepAlive"] as? Bool {
            keepAlive = value
        } else if let dictionary = plist["KeepAlive"] as? [String: Any], !dictionary.isEmpty {
            keepAlive = true
        }
        let fileDisabled = plistDisabled ? ((plist["Disabled"] as? Bool) ?? false) : false
        let effectiveEnabled = enabled && !fileDisabled

        var publisher: String?
        var risk: StartupRisk = .ok
        var details: [String] = []

        let isAppleSystem = kind == .systemAgent || kind == .systemDaemon
        if isAppleSystem {
            publisher = "Apple"
            risk = .system
        } else if let program {
            if fileManager.isExecutableFile(atPath: program) {
                if program.hasPrefix("/System/") || program.hasPrefix("/usr/") || program.hasPrefix("/bin/") || program.hasPrefix("/sbin/") {
                    // SIP korumalı Apple sistem ikilileri: codesign çağrısına gerek yok.
                    publisher = "Apple"
                    risk = .ok
                } else {
                    let signature = Self.signatureInfo(for: program, cache: &signatureCache)
                    publisher = signature.publisher
                    if signature.unsigned {
                        risk = .unsigned
                        details.append("İmzasız çalıştırılabilir dosya")
                    } else if signature.publisher == nil {
                        risk = .unknown
                        details.append(signature.adHoc ? "Ad-hoc imza — yayıncı doğrulanamıyor" : "Yayıncı bilgisi yok")
                    }
                }
            } else {
                risk = .missingProgram
                details.append("Program bulunamadı: \(program)")
            }
        } else {
            risk = .unknown
            details.append("Program yolu belirtilmemiş")
        }

        if !effectiveEnabled {
            details.append(fileDisabled ? "plist içinde Disabled = true" : "MacSuite tarafından devre dışı bırakıldı")
        } else if !isAppleSystem && !enabled {
            details.append("Devre dışı")
        }

        let isLoaded: Bool?
        switch kind {
        case .userAgent, .globalAgent:
            isLoaded = effectiveEnabled ? loadedLabels.contains(label) : false
        case .globalDaemon, .systemAgent, .systemDaemon, .backgroundItem:
            isLoaded = nil
        }

        let id = "\(kind.rawValue):\(url.path)"
        return StartupItem(
            id: id,
            label: label,
            name: label,
            path: url.path,
            program: program,
            kind: kind,
            publisher: publisher,
            isEnabled: effectiveEnabled,
            isLoaded: isLoaded,
            runAtLoad: runAtLoad,
            keepAlive: keepAlive,
            control: control,
            risk: risk,
            detail: details.isEmpty ? nil : details.joined(separator: " · ")
        )
    }

    // MARK: - İmza doğrulama (codesign)

    private static func signatureInfo(for executablePath: String, cache: inout [String: SignatureInfo]) -> SignatureInfo {
        if let cached = cache[executablePath] { return cached }
        let result: SignatureInfo
        // Kabuk/betik dosyaları (#! ile başlayanlar) imzalı Mach-O değildir; codesign çalıştırmaya gerek yok.
        if let handle = FileHandle(forReadingAtPath: executablePath),
           let header = try? handle.read(upToCount: 2),
           header == Data([0x23, 0x21]) {
            try? handle.close()
            let shebang = SignatureInfo(publisher: nil, unsigned: true, adHoc: false)
            cache[executablePath] = shebang
            return shebang
        }
        if let text = runProcessText(
            "/usr/bin/codesign",
            ["-dv", "--verbose=2", executablePath],
            mergeStandardError: true,
            requireZeroExit: false,
            timeout: 5
        ) {
            if text.contains("not signed at all") {
                result = SignatureInfo(publisher: nil, unsigned: true, adHoc: false)
            } else {
                let authorities = text.split(separator: "\n").compactMap { line -> String? in
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    guard trimmed.hasPrefix("Authority=") else { return nil }
                    return String(trimmed.dropFirst("Authority=".count))
                }
                let adHoc = text.contains("Signature=adhoc")
                result = SignatureInfo(publisher: authorities.first, unsigned: false, adHoc: adHoc)
            }
        } else {
            result = SignatureInfo(publisher: nil, unsigned: false, adHoc: false)
        }
        cache[executablePath] = result
        return result
    }

    // MARK: - launchctl / yardımcılar

    private var isTestEnvironment: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private func runLaunchctl(_ arguments: [String]) -> Bool {
        if let launchctlRunner { return launchctlRunner(arguments) }
        return Self.runProcessText("/bin/launchctl", arguments, timeout: 6) != nil
    }

    private static func launchctlLoadedLabels() -> Set<String> {
        guard let output = runProcessText("/bin/launchctl", ["list"], timeout: 4) else { return [] }
        return parseLaunchctlList(output)
    }

    private static func runProcessText(
        _ path: String,
        _ arguments: [String],
        mergeStandardError: Bool = false,
        requireZeroExit: Bool = true,
        timeout: TimeInterval? = nil
    ) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        if mergeStandardError {
            process.standardError = pipe
        } else {
            process.standardError = Pipe()
        }
        do {
            try process.run()
        } catch {
            return nil
        }

        final class OutputBox: @unchecked Sendable {
            var data = Data()
        }
        let box = OutputBox()
        let readDone = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .utility).async {
            box.data = pipe.fileHandleForReading.readDataToEndOfFile()
            readDone.signal()
        }

        if let timeout {
            let deadline = Date().addingTimeInterval(max(0.1, timeout))
            while process.isRunning && Date() < deadline {
                usleep(20_000)
            }
            if process.isRunning {
                process.terminate()
                usleep(150_000)
                if process.isRunning {
                    kill(process.processIdentifier, SIGKILL)
                }
            }
        }
        process.waitUntilExit()
        readDone.wait()
        let data = box.data
        if requireZeroExit, process.terminationStatus != 0 { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func kindOrder(_ kind: StartupItemKind) -> Int {
        switch kind {
        case .userAgent: return 0
        case .backgroundItem: return 1
        case .globalAgent: return 2
        case .globalDaemon: return 3
        case .systemAgent: return 4
        case .systemDaemon: return 5
        }
    }
}
