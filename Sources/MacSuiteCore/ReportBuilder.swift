import Foundation

public enum ReportFormat: String, CaseIterable, Identifiable, Sendable {
    case json
    case csv
    case html

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .json: return "JSON"
        case .csv: return "CSV"
        case .html: return "HTML"
        }
    }

    public var fileExtension: String { rawValue }
}

/// Rapor derleyicisine verilen ham veriler (her biri opsiyonel; yalnızca mevcut olanlar rapora girer).
public struct ReportInput: Sendable {
    public var appVersion: String
    public var system: SystemInfo
    public var snapshot: SystemSnapshot?
    public var health: HealthScore?
    public var hardware: HardwareReport?
    public var securityChecks: [SecurityCheck]
    public var storage: StorageScanResult?
    public var startupItems: [StartupItem]?
    public var processes: [RunningProcess]
    public var cleanupHistory: [HistoryEntry]
    public var auditLog: [AuditRecord]
    public var developerEnvironment: DeveloperEnvironment?

    public init(
        appVersion: String,
        system: SystemInfo,
        snapshot: SystemSnapshot? = nil,
        health: HealthScore? = nil,
        hardware: HardwareReport? = nil,
        securityChecks: [SecurityCheck] = [],
        storage: StorageScanResult? = nil,
        startupItems: [StartupItem]? = nil,
        processes: [RunningProcess] = [],
        cleanupHistory: [HistoryEntry] = [],
        auditLog: [AuditRecord] = [],
        developerEnvironment: DeveloperEnvironment? = nil
    ) {
        self.appVersion = appVersion
        self.system = system
        self.snapshot = snapshot
        self.health = health
        self.hardware = hardware
        self.securityChecks = securityChecks
        self.storage = storage
        self.startupItems = startupItems
        self.processes = processes
        self.cleanupHistory = cleanupHistory
        self.auditLog = auditLog
        self.developerEnvironment = developerEnvironment
    }
}

// MARK: - Rapor DTO'ları (Codable)

public struct ReportApp: Codable, Sendable {
    public let name: String
    public let version: String
}

public struct ReportSystem: Codable, Sendable {
    public let macOSVersion: String
    public let buildNumber: String
    public let hardwareModel: String
    public let architecture: String
    public let cpuModel: String
    public let physicalCores: Int
    public let logicalCores: Int
    public let totalMemoryBytes: Int64
    public let uptimeSeconds: Double
    public let loadAverage: [Double]
}

public struct ReportHealthFactor: Codable, Sendable {
    public let title: String
    public let detail: String
    public let penalty: Int
}

public struct ReportHealth: Codable, Sendable {
    public let score: Int
    public let grade: String
    public let factors: [ReportHealthFactor]
}

public struct ReportMetrics: Codable, Sendable {
    public let cpuTotalPercent: Double
    public let cpuPerCorePercent: [Double]
    public let memoryTotalBytes: Int64
    public let memoryUsedBytes: Int64
    public let memoryFreeBytes: Int64
    public let memoryWiredBytes: Int64
    public let memoryCompressedBytes: Int64
    public let memoryCachedBytes: Int64
    public let memoryPressure: String
    public let swapTotalBytes: Int64
    public let swapUsedBytes: Int64
    public let diskTotalBytes: Int64
    public let diskFreeBytes: Int64
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double
    public let networkTotalReceivedBytes: Int64
    public let networkTotalSentBytes: Int64
    public let gpuName: String?
}

public struct ReportDisplay: Codable, Sendable {
    public let name: String
    public let resolution: String
    public let isMain: Bool
}

public struct ReportDiskHardware: Codable, Sendable {
    public let deviceIdentifier: String?
    public let model: String?
    public let totalBytes: Int64?
    public let smartStatus: String?
    public let isSolidState: Bool?
    public let busProtocol: String?
    public let isInternal: Bool?
}

public struct ReportBattery: Codable, Sendable {
    public let isPresent: Bool
    public let isCharging: Bool
    public let isPluggedIn: Bool
    public let currentCapacityPercent: Double?
    public let healthPercent: Double?
    public let cycleCount: Int?
}

public struct ReportSensor: Codable, Sendable {
    public let title: String
    public let value: String
    public let isAvailable: Bool
    public let note: String
}

public struct ReportHardware: Codable, Sendable {
    public let gpuName: String?
    public let gpuVRAM: String?
    public let gpuMetal: String?
    public let displays: [ReportDisplay]
    public let disk: ReportDiskHardware
    public let battery: ReportBattery?
    public let sensors: [ReportSensor]
}

public struct ReportSecurityCheck: Codable, Sendable {
    public let id: String
    public let title: String
    public let status: String
    public let statusTitle: String
    public let detail: String
    public let recommendation: String?
}

public struct ReportStorageCategory: Codable, Sendable {
    public let id: String
    public let title: String
    public let bytes: Int64
    public let displayPath: String
    public let isAccessible: Bool
    public let note: String?
}

public struct ReportLargeFile: Codable, Sendable {
    public let name: String
    public let path: String
    public let bytes: Int64
    public let modifiedAt: Date?
}

public struct ReportStorage: Codable, Sendable {
    public let volumeTotalBytes: Int64
    public let volumeFreeBytes: Int64
    public let volumeUsedBytes: Int64
    public let categories: [ReportStorageCategory]
    public let largeFiles: [ReportLargeFile]
}

public struct ReportStartupItem: Codable, Sendable {
    public let name: String
    public let label: String
    public let kind: String
    public let isEnabled: Bool
    public let isLoaded: Bool?
    public let control: String
    public let risk: String
    public let publisher: String?
    public let program: String?
    public let runAtLoad: Bool
    public let keepAlive: Bool
}

public struct ReportProcess: Codable, Sendable {
    public let pid: Int32
    public let name: String
    public let cpuPercent: Double
    public let memoryBytes: Int64
    public let threads: Int
    public let user: String
    public let state: String
}

public struct ReportCleanupEntry: Codable, Sendable {
    public let date: Date
    public let name: String
    public let category: String
    public let byteSize: Int64
    public let status: String
    public let message: String
}

public struct ReportAuditEntry: Codable, Sendable {
    public let date: Date
    public let operation: String
    public let detail: String
    public let success: Bool
    public let bytes: Int64?
}

public struct ReportToolchainEntry: Codable, Sendable {
    public let id: String
    public let name: String
    public let available: Bool
    public let version: String
}

public struct ReportDeveloperCache: Codable, Sendable {
    public let name: String
    public let path: String
    public let bytes: Int64
}

public struct ReportDeveloperPort: Codable, Sendable {
    public let port: Int
    public let pid: Int32
    public let processName: String
    public let address: String
    public let isProtected: Bool
}

public struct ReportQuarantineSummary: Codable, Sendable {
    public let itemCount: Int
    public let totalBytes: Int64
    public let categories: [String: Int]
}

public struct ReportDeveloperEnvironment: Codable, Sendable {
    public let toolchain: [ReportToolchainEntry]
    public let caches: [ReportDeveloperCache]
    public let totalCacheBytes: Int64
    public let listeningPorts: [ReportDeveloperPort]
    public let quarantine: ReportQuarantineSummary
}

public struct ReportDocument: Codable, Sendable {
    public let schemaVersion: String
    public let generatedAt: Date
    public let app: ReportApp
    public let system: ReportSystem
    public let health: ReportHealth?
    public let metrics: ReportMetrics?
    public let hardware: ReportHardware?
    public let security: [ReportSecurityCheck]
    public let storage: ReportStorage?
    public let startup: [ReportStartupItem]?
    public let topProcesses: [ReportProcess]
    public let developer: ReportDeveloperEnvironment?
    public let cleanupHistory: [ReportCleanupEntry]
    public let auditLog: [ReportAuditEntry]
}

// MARK: - Derleyici

public enum ReportBuilder {
    public static func build(_ input: ReportInput, now: Date = Date()) -> ReportDocument {
        let system = ReportSystem(
            macOSVersion: input.system.macOSVersion,
            buildNumber: input.system.buildNumber,
            hardwareModel: input.system.hardwareModel,
            architecture: input.system.architecture,
            cpuModel: input.system.cpuModel,
            physicalCores: input.system.physicalCores,
            logicalCores: input.system.logicalCores,
            totalMemoryBytes: input.system.totalMemoryBytes,
            uptimeSeconds: input.system.uptime,
            loadAverage: input.system.loadAverage
        )

        let health = input.health.map { score in
            ReportHealth(
                score: score.score,
                grade: score.grade,
                factors: score.factors.map { ReportHealthFactor(title: $0.title, detail: $0.detail, penalty: $0.penalty) }
            )
        }

        let metrics = input.snapshot.map { snapshot in
            ReportMetrics(
                cpuTotalPercent: snapshot.cpu.total,
                cpuPerCorePercent: snapshot.cpu.perCore,
                memoryTotalBytes: snapshot.memory.totalBytes,
                memoryUsedBytes: snapshot.memory.usedBytes,
                memoryFreeBytes: snapshot.memory.freeBytes,
                memoryWiredBytes: snapshot.memory.wiredBytes,
                memoryCompressedBytes: snapshot.memory.compressedBytes,
                memoryCachedBytes: snapshot.memory.cachedBytes,
                memoryPressure: snapshot.memory.pressure.rawValue,
                swapTotalBytes: snapshot.memory.swapTotalBytes,
                swapUsedBytes: snapshot.memory.swapUsedBytes,
                diskTotalBytes: snapshot.disk.totalBytes,
                diskFreeBytes: snapshot.disk.freeBytes,
                diskReadBytesPerSecond: snapshot.disk.readBytesPerSecond,
                diskWriteBytesPerSecond: snapshot.disk.writeBytesPerSecond,
                networkDownloadBytesPerSecond: snapshot.network.downloadBytesPerSecond,
                networkUploadBytesPerSecond: snapshot.network.uploadBytesPerSecond,
                networkTotalReceivedBytes: snapshot.network.totalReceivedBytes,
                networkTotalSentBytes: snapshot.network.totalSentBytes,
                gpuName: snapshot.gpu.name
            )
        }

        let hardware = input.hardware.map { report in
            ReportHardware(
                gpuName: report.gpuName,
                gpuVRAM: report.gpuVRAM,
                gpuMetal: report.gpuMetal,
                displays: report.displays.map { ReportDisplay(name: $0.name, resolution: $0.resolution, isMain: $0.isMain) },
                disk: ReportDiskHardware(
                    deviceIdentifier: report.disk.deviceIdentifier,
                    model: report.disk.model,
                    totalBytes: report.disk.totalBytes,
                    smartStatus: report.disk.smartStatus,
                    isSolidState: report.disk.isSolidState,
                    busProtocol: report.disk.busProtocol,
                    isInternal: report.disk.isInternal
                ),
                battery: report.battery.map {
                    ReportBattery(
                        isPresent: $0.isPresent,
                        isCharging: $0.isCharging,
                        isPluggedIn: $0.isPluggedIn,
                        currentCapacityPercent: $0.currentCapacityPercent,
                        healthPercent: $0.healthPercent,
                        cycleCount: $0.cycleCount
                    )
                },
                sensors: report.sensors.map {
                    ReportSensor(title: $0.title, value: $0.value, isAvailable: $0.isAvailable, note: $0.note)
                }
            )
        }

        let security = input.securityChecks.map {
            ReportSecurityCheck(
                id: $0.id,
                title: $0.title,
                status: $0.status.rawValue,
                statusTitle: $0.status.title,
                detail: $0.detail,
                recommendation: $0.recommendation
            )
        }

        let storage = input.storage.map { result in
            ReportStorage(
                volumeTotalBytes: result.volumeTotalBytes,
                volumeFreeBytes: result.volumeFreeBytes,
                volumeUsedBytes: result.volumeUsedBytes,
                categories: result.categories.map {
                    ReportStorageCategory(
                        id: $0.id,
                        title: $0.title,
                        bytes: $0.bytes,
                        displayPath: $0.displayPath,
                        isAccessible: $0.isAccessible,
                        note: $0.note
                    )
                },
                largeFiles: result.largeFiles.map {
                    ReportLargeFile(name: $0.name, path: $0.path, bytes: $0.bytes, modifiedAt: $0.modifiedAt)
                }
            )
        }

        let startup = input.startupItems.map { items in
            items.map { item in
                ReportStartupItem(
                    name: item.name,
                    label: item.label,
                    kind: item.kind.title,
                    isEnabled: item.isEnabled,
                    isLoaded: item.isLoaded,
                    control: item.control.title,
                    risk: item.risk.title,
                    publisher: item.publisher,
                    program: item.program ?? item.path,
                    runAtLoad: item.runAtLoad,
                    keepAlive: item.keepAlive
                )
            }
        }

        let topProcesses = input.processes
            .sorted { $0.cpuPercent > $1.cpuPercent }
            .prefix(15)
            .map {
                ReportProcess(
                    pid: $0.pid,
                    name: $0.name,
                    cpuPercent: $0.cpuPercent,
                    memoryBytes: $0.memoryBytes,
                    threads: $0.threads,
                    user: $0.user,
                    state: $0.state
                )
            }

        let cleanup = input.cleanupHistory.map {
            ReportCleanupEntry(
                date: $0.date,
                name: $0.name,
                category: $0.category.title,
                byteSize: $0.byteSize,
                status: $0.status.rawValue,
                message: $0.message
            )
        }

        let audit = input.auditLog.map {
            ReportAuditEntry(date: $0.date, operation: $0.operation, detail: $0.detail, success: $0.success, bytes: $0.bytes)
        }

        let developer = input.developerEnvironment.map { environment in
            ReportDeveloperEnvironment(
                toolchain: environment.toolchain.map {
                    ReportToolchainEntry(id: $0.id, name: $0.name, available: $0.available, version: $0.version)
                },
                caches: environment.caches.map {
                    ReportDeveloperCache(name: $0.name, path: $0.path, bytes: $0.bytes)
                },
                totalCacheBytes: environment.totalCacheBytes,
                listeningPorts: environment.listeningPorts.map {
                    ReportDeveloperPort(
                        port: $0.port,
                        pid: $0.pid,
                        processName: $0.processName,
                        address: $0.address,
                        isProtected: $0.isProtected
                    )
                },
                quarantine: ReportQuarantineSummary(
                    itemCount: environment.quarantine.itemCount,
                    totalBytes: environment.quarantine.totalBytes,
                    categories: environment.quarantine.categories
                )
            )
        }

        return ReportDocument(
            schemaVersion: "1.0",
            generatedAt: now,
            app: ReportApp(name: "MacSuite", version: input.appVersion),
            system: system,
            health: health,
            metrics: metrics,
            hardware: hardware,
            security: security,
            storage: storage,
            startup: startup,
            topProcesses: topProcesses,
            developer: developer,
            cleanupHistory: cleanup,
            auditLog: audit
        )
    }
}

// MARK: - Dışa aktarıcı

public enum ReportExporter {
    public static func data(for document: ReportDocument, format: ReportFormat) -> Data? {
        switch format {
        case .json:
            return jsonData(for: document)
        case .csv:
            return csvString(for: document).data(using: .utf8)
        case .html:
            return htmlString(for: document).data(using: .utf8)
        }
    }

    public static func jsonData(for document: ReportDocument) -> Data? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try? encoder.encode(document)
    }

    // MARK: CSV

    public static func csvString(for document: ReportDocument) -> String {
        var rows: [[String]] = [["Bölüm", "Öğe", "Değer", "Ayrıntı"]]
        func add(_ section: String, _ item: String, _ value: String, _ detail: String = "") {
            rows.append([section, item, value, detail])
        }
        func bytes(_ value: Int64) -> String { ByteFormatter.string(value) }
        func speed(_ value: Double) -> String {
            if value < 1024 { return "0 B/sn" }
            return ByteFormatter.string(Int64(value)) + "/sn"
        }

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "tr_TR")
        dateFormatter.dateFormat = "dd.MM.yyyy HH:mm:ss"

        // Genel
        add("Genel", "Uygulama", "\(document.app.name) \(document.app.version)")
        add("Genel", "Rapor zamanı", dateFormatter.string(from: document.generatedAt))
        add("Genel", "macOS", document.system.macOSVersion, "Build \(document.system.buildNumber)")
        add("Genel", "Model", document.system.hardwareModel)
        add("Genel", "Mimari", document.system.architecture)
        add("Genel", "CPU", document.system.cpuModel)
        add("Genel", "Çekirdek", "\(document.system.physicalCores) fiziksel / \(document.system.logicalCores) mantıksal")
        add("Genel", "RAM", bytes(document.system.totalMemoryBytes))
        add("Genel", "Çalışma süresi", uptimeText(document.system.uptimeSeconds))
        add("Genel", "Yük ortalaması", document.system.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " "))

        // Sağlık
        if let health = document.health {
            add("Sağlık", "Puan", "\(health.score) / 100", health.grade)
            for factor in health.factors {
                add("Sağlık", factor.title, "-\(factor.penalty)", factor.detail)
            }
        }

        // Anlık metrikler
        if let metrics = document.metrics {
            add("Anlık Metrikler", "CPU toplam", String(format: "%.1f%%", metrics.cpuTotalPercent))
            add("Anlık Metrikler", "CPU çekirdekler", metrics.cpuPerCorePercent.map { String(format: "%.0f%%", $0) }.joined(separator: " "))
            add("Anlık Metrikler", "Bellek kullanılan", bytes(metrics.memoryUsedBytes), "/ \(bytes(metrics.memoryTotalBytes))")
            add("Anlık Metrikler", "Bellek baskısı", metrics.memoryPressure)
            add("Anlık Metrikler", "Bellek sıkıştırılmış", bytes(metrics.memoryCompressedBytes))
            add("Anlık Metrikler", "Swap", "\(bytes(metrics.swapUsedBytes)) / \(bytes(metrics.swapTotalBytes))")
            add("Anlık Metrikler", "Disk", "\(bytes(metrics.diskFreeBytes)) boş", "/ \(bytes(metrics.diskTotalBytes))")
            add("Anlık Metrikler", "Disk okuma", speed(metrics.diskReadBytesPerSecond), "Disk yazma: \(speed(metrics.diskWriteBytesPerSecond))")
            add("Anlık Metrikler", "Ağ indirme", speed(metrics.networkDownloadBytesPerSecond), "Yükleme: \(speed(metrics.networkUploadBytesPerSecond))")
            add("Anlık Metrikler", "Ağ toplam", bytes(metrics.networkTotalReceivedBytes), "Gönderilen: \(bytes(metrics.networkTotalSentBytes))")
            add("Anlık Metrikler", "GPU", metrics.gpuName ?? "—", "Kullanım: desteklenmiyor")
        }

        // Donanım
        if let hardware = document.hardware {
            add("Donanım", "GPU", hardware.gpuName ?? "—", "VRAM: \(hardware.gpuVRAM ?? "—") · Metal: \(hardware.gpuMetal ?? "—")")
            for display in hardware.displays {
                add("Donanım", "Ekran", display.name, "\(display.resolution)\(display.isMain ? " · ana ekran" : "")")
            }
            add("Donanım", "Disk", hardware.disk.deviceIdentifier ?? "—", "Model: \(hardware.disk.model ?? "—")")
            add("Donanım", "Disk kapasitesi", hardware.disk.totalBytes.map(bytes) ?? "—", "SMART: \(hardware.disk.smartStatus ?? "—")")
            add("Donanım", "Disk türü", hardware.disk.isSolidState.map { $0 ? "SSD" : "HDD" } ?? "—", "Veri yolu: \(hardware.disk.busProtocol ?? "—") · Dahili: \(hardware.disk.isInternal.map { $0 ? "Evet" : "Hayır" } ?? "—")")
            if let battery = hardware.battery {
                add("Donanım", "Pil", "%\(battery.currentCapacityPercent.map { String(format: "%.0f", $0) } ?? "—")", "Sağlık: %\(battery.healthPercent.map { String(format: "%.0f", $0) } ?? "—") · Döngü: \(battery.cycleCount.map { "\($0)" } ?? "—")")
            } else {
                add("Donanım", "Pil", "Algılanmadı", "Masaüstü Mac · AC güç")
            }
            for sensor in hardware.sensors {
                add("Donanım", sensor.title, sensor.isAvailable ? sensor.value : "Desteklenmiyor", sensor.note)
            }
        }

        // Güvenlik
        for check in document.security {
            add("Güvenlik", check.title, check.statusTitle, [check.detail, check.recommendation].compactMap { $0 }.joined(separator: " · "))
        }

        // Depolama
        if let storage = document.storage {
            add("Depolama", "Disk alanı", "\(bytes(storage.volumeUsedBytes)) kullanılan", "/ \(bytes(storage.volumeTotalBytes)) · \(bytes(storage.volumeFreeBytes)) boş")
            for category in storage.categories {
                add("Depolama", category.title, bytes(category.bytes), [category.displayPath, category.note].compactMap { $0 }.joined(separator: " · "))
            }
            for file in storage.largeFiles {
                add("Depolama", "Büyük dosya: \(file.name)", bytes(file.bytes), file.path)
            }
        }

        // Başlangıç
        if let startup = document.startup {
            for item in startup {
                let detail = "\(item.kind) · Risk: \(item.risk) · Yayıncı: \(item.publisher ?? "—")\(item.runAtLoad ? " · RunAtLoad" : "")\(item.keepAlive ? " · KeepAlive" : "")"
                add("Başlangıç", item.name, item.isEnabled ? "Etkin" : "Devre dışı", detail)
            }
        }

        // Süreçler
        for process in document.topProcesses {
            add("Süreçler", "\(process.name) (PID \(process.pid))", String(format: "%.1f%% CPU", process.cpuPercent), "\(bytes(process.memoryBytes)) · \(process.threads) iş parçacığı · \(process.user)")
        }

        // Geliştirici ortamı
        if let developer = document.developer {
            for tool in developer.toolchain {
                add("Geliştirici Ortamı", tool.name, tool.available ? tool.version : "yüklü değil")
            }
            add("Geliştirici Önbellekleri", "Toplam", bytes(developer.totalCacheBytes))
            for cache in developer.caches {
                add("Geliştirici Önbellekleri", cache.name, bytes(cache.bytes), cache.path)
            }
            for port in developer.listeningPorts {
                add("Dinleyen Portlar", ":\(port.port)", "\(port.processName) (PID \(port.pid))", "\(port.address)\(port.isProtected ? " · korumalı" : "")")
            }
            let quarantineCategories = developer.quarantine.categories.keys.sorted()
                .map { "\($0): \(developer.quarantine.categories[$0] ?? 0)" }
                .joined(separator: " · ")
            add(
                "Karantina",
                "Özet",
                "\(developer.quarantine.itemCount) öğe",
                "\(bytes(developer.quarantine.totalBytes))\(quarantineCategories.isEmpty ? "" : " · " + quarantineCategories)"
            )
        }

        // Temizlik geçmişi
        for entry in document.cleanupHistory {
            add("Temizlik Geçmişi", entry.name, entry.status, "\(bytes(entry.byteSize)) · \(entry.category) · \(dateFormatter.string(from: entry.date))")
        }

        // Denetim kaydı
        for entry in document.auditLog {
            let bytesText = entry.bytes.map { " · \(bytes($0))" } ?? ""
            add("Denetim Kaydı", entry.operation, entry.success ? "Başarılı" : "Başarısız", "\(entry.detail)\(bytesText) · \(dateFormatter.string(from: entry.date))")
        }

        return rows.map { $0.map(csvEscape).joined(separator: ",") }.joined(separator: "\n") + "\n"
    }

    private static func csvEscape(_ field: String) -> String {
        var value = field
        // CSV/formül enjeksiyonu önlemi: =, +, @ veya sayı olmayan - ile başlayan hücrelere kesme işareti eklenir.
        if let first = value.first {
            let risky = first == "=" || first == "+" || first == "@"
                || (first == "-" && !(value.dropFirst().first?.isNumber ?? false))
            if risky { value = "'" + value }
        }
        let needsQuoting = value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")
        guard needsQuoting else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    // MARK: HTML

    public static func htmlString(for document: ReportDocument) -> String {
        func esc(_ value: String) -> String {
            value
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
                .replacingOccurrences(of: "'", with: "&#39;")
        }
        func bytes(_ value: Int64) -> String { ByteFormatter.string(value) }
        func speed(_ value: Double) -> String {
            if value < 1024 { return "0 B/sn" }
            return ByteFormatter.string(Int64(value)) + "/sn"
        }
        func kvRow(_ key: String, _ value: String) -> String {
            "<tr><th>\(esc(key))</th><td>\(esc(value))</td></tr>"
        }
        func table(headers: [String], rows: [[String]], emptyText: String = "Kayıt yok.") -> String {
            guard !rows.isEmpty else { return "<p class=\"muted\">\(esc(emptyText))</p>" }
            var html = "<table><thead><tr>"
            for header in headers { html += "<th>\(esc(header))</th>" }
            html += "</tr></thead><tbody>"
            for row in rows {
                html += "<tr>"
                for cell in row { html += "<td>\(esc(cell))</td>" }
                html += "</tr>"
            }
            html += "</tbody></table>"
            return html
        }
        func formatDate(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "tr_TR")
            formatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
            return formatter.string(from: date)
        }

        let dateText = formatDate(document.generatedAt)
        var html = """
        <!DOCTYPE html>
        <html lang="tr">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>MacSuite Sistem Raporu — \(esc(dateText))</title>
        <style>
        :root { color-scheme: light dark; --bg: #f5f6f8; --card: #ffffff; --text: #1d1f23; --muted: #667085; --border: #e4e7ec; --accent: #0e9384; --warn: #b54708; --bad: #b42318; --good: #067647; }
        @media (prefers-color-scheme: dark) { :root { --bg: #111318; --card: #1a1d24; --text: #e7e9ee; --muted: #98a2b3; --border: #2a2f3a; --accent: #2dd4bf; --warn: #fdb022; --bad: #f97066; --good: #47cd89; } }
        * { box-sizing: border-box; }
        body { margin: 0; background: var(--bg); color: var(--text); font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", sans-serif; font-size: 14px; line-height: 1.5; }
        .wrap { max-width: 1040px; margin: 0 auto; padding: 28px 20px 48px; }
        header { display: flex; flex-wrap: wrap; gap: 12px; justify-content: space-between; align-items: flex-end; margin-bottom: 20px; }
        header h1 { margin: 0; font-size: 26px; letter-spacing: -0.02em; }
        .brand { color: var(--accent); font-weight: 700; font-size: 13px; text-transform: uppercase; letter-spacing: .06em; margin-bottom: 4px; }
        .muted { color: var(--muted); }
        .cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); gap: 12px; margin-bottom: 18px; }
        .card { background: var(--card); border: 1px solid var(--border); border-radius: 14px; padding: 14px 16px; }
        .card .label { color: var(--muted); font-size: 12px; }
        .card .value { font-size: 22px; font-weight: 700; margin-top: 2px; font-variant-numeric: tabular-nums; }
        section { background: var(--card); border: 1px solid var(--border); border-radius: 14px; padding: 18px 18px 14px; margin-bottom: 16px; page-break-inside: avoid; }
        section h2 { margin: 0 0 12px; font-size: 17px; }
        table { width: 100%; border-collapse: collapse; }
        th, td { text-align: left; padding: 7px 10px; border-bottom: 1px solid var(--border); vertical-align: top; }
        thead th { font-size: 12px; color: var(--muted); font-weight: 600; }
        tbody tr:last-child td, tbody tr:last-child th { border-bottom: none; }
        table.kv th { width: 34%; color: var(--muted); font-weight: 500; }
        .badge { display: inline-block; padding: 1px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; background: color-mix(in srgb, currentColor 14%, transparent); }
        .good { color: var(--good); } .warn { color: var(--warn); } .bad { color: var(--bad); } .neutral { color: var(--muted); }
        .score { display: flex; align-items: center; gap: 16px; }
        .score .num { font-size: 38px; font-weight: 800; font-variant-numeric: tabular-nums; }
        ul.clean { margin: 8px 0 0; padding-left: 18px; }
        footer { color: var(--muted); font-size: 12px; text-align: center; margin-top: 22px; }
        @media print { body { background: #fff; } .wrap { max-width: none; padding: 0; } section, .card { break-inside: avoid; } }
        </style>
        </head>
        <body>
        <div class="wrap">
        <header>
          <div>
            <div class="brand">MacSuite · Sistem Raporu</div>
            <h1>\(esc(document.system.hardwareModel)) · macOS \(esc(document.system.macOSVersion))</h1>
          </div>
          <div class="muted">Sürüm \(esc(document.app.version)) · \(esc(dateText))</div>
        </header>
        """

        // Sağlık
        if let health = document.health {
            let tint = health.score >= 90 ? "good" : (health.score >= 75 ? "good" : (health.score >= 55 ? "warn" : "bad"))
            html += "<section><h2>Sistem Sağlığı</h2><div class=\"score\"><div class=\"num \(tint)\">\(health.score)<span class=\"muted\" style=\"font-size:14px;font-weight:500\"> / 100</span></div><div><strong>\(esc(health.grade))</strong>"
            if health.factors.isEmpty {
                html += "<div class=\"muted\">Kritik bir sorun yok.</div>"
            } else {
                html += "<ul class=\"clean\">"
                for factor in health.factors {
                    html += "<li><strong>\(esc(factor.title))</strong> (−\(factor.penalty)) — <span class=\"muted\">\(esc(factor.detail))</span></li>"
                }
                html += "</ul>"
            }
            html += "</div></div></section>"
        }

        // Sistem
        html += "<section><h2>Sistem</h2><table class=\"kv\">"
        html += kvRow("Model", document.system.hardwareModel)
        html += kvRow("macOS", "\(document.system.macOSVersion) (\(document.system.buildNumber))")
        html += kvRow("Mimari", document.system.architecture)
        html += kvRow("CPU", document.system.cpuModel)
        html += kvRow("Çekirdek", "\(document.system.physicalCores) fiziksel · \(document.system.logicalCores) mantıksal")
        html += kvRow("Bellek", bytes(document.system.totalMemoryBytes))
        html += kvRow("Çalışma süresi", uptimeText(document.system.uptimeSeconds))
        html += kvRow("Yük ortalaması", document.system.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))
        html += "</table></section>"

        // Anlık metrikler
        if let metrics = document.metrics {
            html += "<section><h2>Anlık Metrikler</h2><div class=\"cards\">"
            html += "<div class=\"card\"><div class=\"label\">CPU</div><div class=\"value\">\(String(format: "%.0f%%", metrics.cpuTotalPercent))</div></div>"
            html += "<div class=\"card\"><div class=\"label\">Bellek</div><div class=\"value\">\(esc(bytes(metrics.memoryUsedBytes)))</div><div class=\"muted\">/ \(esc(bytes(metrics.memoryTotalBytes))) · \(esc(metrics.memoryPressure))</div></div>"
            html += "<div class=\"card\"><div class=\"label\">Disk (boş)</div><div class=\"value\">\(esc(bytes(metrics.diskFreeBytes)))</div><div class=\"muted\">/ \(esc(bytes(metrics.diskTotalBytes)))</div></div>"
            html += "<div class=\"card\"><div class=\"label\">Ağ</div><div class=\"value\" style=\"font-size:16px\">↓ \(esc(speed(metrics.networkDownloadBytesPerSecond))) · ↑ \(esc(speed(metrics.networkUploadBytesPerSecond)))</div></div>"
            html += "</div><table class=\"kv\">"
            html += kvRow("CPU çekirdekler", metrics.cpuPerCorePercent.map { String(format: "%.0f%%", $0) }.joined(separator: " · "))
            html += kvRow("Bellek ayrıntısı", "Sıkıştırılmış: \(bytes(metrics.memoryCompressedBytes)) · Wired: \(bytes(metrics.memoryWiredBytes)) · Önbellek: \(bytes(metrics.memoryCachedBytes))")
            html += kvRow("Swap", "\(bytes(metrics.swapUsedBytes)) / \(bytes(metrics.swapTotalBytes))")
            html += kvRow("Disk G/Ç", "Okuma: \(speed(metrics.diskReadBytesPerSecond)) · Yazma: \(speed(metrics.diskWriteBytesPerSecond))")
            html += kvRow("Ağ toplam", "Alınan: \(bytes(metrics.networkTotalReceivedBytes)) · Gönderilen: \(bytes(metrics.networkTotalSentBytes))")
            html += kvRow("GPU", "\(metrics.gpuName ?? "—") · kullanım desteklenmiyor")
            html += "</table></section>"
        }

        // Donanım
        if let hardware = document.hardware {
            let displayText = hardware.displays.map { "\($0.name) · \($0.resolution)\($0.isMain ? " (ana)" : "")" }.joined(separator: " | ")
            html += "<section><h2>Donanım</h2><table class=\"kv\">"
            html += kvRow("GPU", "\(hardware.gpuName ?? "—") · VRAM: \(hardware.gpuVRAM ?? "—") · Metal: \(hardware.gpuMetal ?? "—")")
            html += kvRow("Ekranlar", displayText.isEmpty ? "—" : displayText)
            html += kvRow("Disk", "\(hardware.disk.deviceIdentifier ?? "—") · \(hardware.disk.model ?? "—") · \(hardware.disk.totalBytes.map(bytes) ?? "—")")
            html += kvRow("Disk sağlığı", "SMART: \(hardware.disk.smartStatus ?? "—") · \(hardware.disk.isSolidState.map { $0 ? "SSD" : "HDD" } ?? "—") · \(hardware.disk.busProtocol ?? "—") · Dahili: \(hardware.disk.isInternal.map { $0 ? "Evet" : "Hayır" } ?? "—")")
            if let battery = hardware.battery {
                html += kvRow("Pil", "Şarj: %\(battery.currentCapacityPercent.map { String(format: "%.0f", $0) } ?? "—") · Sağlık: %\(battery.healthPercent.map { String(format: "%.0f", $0) } ?? "—") · Döngü: \(battery.cycleCount.map { "\($0)" } ?? "—")")
            } else {
                html += kvRow("Pil", "Algılanmadı (masaüstü Mac · AC güç)")
            }
            html += "</table>"
            var sensorRows: [[String]] = []
            for sensor in hardware.sensors {
                sensorRows.append([sensor.title, sensor.isAvailable ? sensor.value : "Desteklenmiyor", sensor.note])
            }
            html += "<div style=\"height:10px\"></div>" + table(headers: ["Sensör", "Değer", "Not"], rows: sensorRows)
            html += "</section>"
        }

        // Güvenlik
        if !document.security.isEmpty {
            var rows: [[String]] = []
            for check in document.security {
                let note = [check.detail, check.recommendation].compactMap { $0 }.joined(separator: " — ")
                rows.append([check.title, check.statusTitle, note])
            }
            html += "<section><h2>Güvenlik</h2>" + table(headers: ["Kontrol", "Durum", "Ayrıntı"], rows: rows) + "</section>"
        }

        // Depolama
        if let storage = document.storage {
            html += "<section><h2>Depolama</h2><table class=\"kv\">"
            html += kvRow("Disk alanı", "\(bytes(storage.volumeUsedBytes)) kullanılan · \(bytes(storage.volumeFreeBytes)) boş · \(bytes(storage.volumeTotalBytes)) toplam")
            html += "</table>"
            var categoryRows: [[String]] = []
            for category in storage.categories {
                categoryRows.append([category.title, bytes(category.bytes), [category.displayPath, category.note].compactMap { $0 }.joined(separator: " — ")])
            }
            html += "<div style=\"height:10px\"></div>" + table(headers: ["Kategori", "Boyut", "Ayrıntı"], rows: categoryRows)
            if !storage.largeFiles.isEmpty {
                var fileRows: [[String]] = []
                for file in storage.largeFiles {
                    fileRows.append([file.name, bytes(file.bytes), file.path])
                }
                html += "<h3 style=\"font-size:14px;margin:14px 0 8px\">Büyük Dosyalar (≥ 500 MB)</h3>" + table(headers: ["Dosya", "Boyut", "Yol"], rows: fileRows)
            }
            html += "</section>"
        }

        // Başlangıç
        if let startup = document.startup {
            var rows: [[String]] = []
            for item in startup {
                rows.append([
                    item.name,
                    item.kind,
                    item.isEnabled ? "Etkin" : "Devre dışı",
                    item.risk,
                    item.publisher ?? "—",
                    item.program ?? "—"
                ])
            }
            html += "<section><h2>Başlangıç Öğeleri</h2>" + table(headers: ["Öğe", "Tür", "Durum", "Risk", "Yayıncı", "Program"], rows: rows) + "</section>"
        }

        // Süreçler
        if !document.topProcesses.isEmpty {
            var rows: [[String]] = []
            for process in document.topProcesses {
                rows.append([
                    "\(process.name) (PID \(process.pid))",
                    String(format: "%.1f%%", process.cpuPercent),
                    bytes(process.memoryBytes),
                    "\(process.threads)",
                    process.user
                ])
            }
            html += "<section><h2>En Yoğun İşlemler (CPU)</h2>" + table(headers: ["İşlem", "CPU", "Bellek", "İş Parçacığı", "Kullanıcı"], rows: rows) + "</section>"
        }

        // Geliştirici ortamı
        if let developer = document.developer {
            html += "<section><h2>Geliştirici Ortamı</h2>"
            var toolRows: [[String]] = []
            for tool in developer.toolchain {
                toolRows.append([tool.name, tool.available ? tool.version : "yüklü değil"])
            }
            html += table(headers: ["Araç", "Sürüm"], rows: toolRows, emptyText: "Toolchain bilgisi yok.")
            html += "<h3 style=\"font-size:14px;margin:14px 0 8px\">Geliştirici Önbellekleri · Toplam \(esc(bytes(developer.totalCacheBytes)))</h3>"
            var cacheRows: [[String]] = []
            for cache in developer.caches {
                cacheRows.append([cache.name, bytes(cache.bytes), cache.path])
            }
            html += table(headers: ["Önbellek", "Boyut", "Yol"], rows: cacheRows)
            var portRows: [[String]] = []
            for port in developer.listeningPorts {
                portRows.append([":\(port.port)", "\(port.processName) (PID \(port.pid))", port.address, port.isProtected ? "korumalı" : "—"])
            }
            html += "<h3 style=\"font-size:14px;margin:14px 0 8px\">Dinleyen Portlar</h3>"
            html += table(headers: ["Port", "Süreç", "Adres", "Koruma"], rows: portRows, emptyText: "Dinleyen TCP portu yok.")
            let categoryText = developer.quarantine.categories.keys.sorted()
                .map { "\($0): \(developer.quarantine.categories[$0] ?? 0)" }
                .joined(separator: " · ")
            html += "<p class=\"muted\">Karantina: \(developer.quarantine.itemCount) öğe · \(esc(bytes(developer.quarantine.totalBytes)))\(categoryText.isEmpty ? "" : " · " + esc(categoryText))</p>"
            html += "</section>"
        }

        // Temizlik geçmişi
        if !document.cleanupHistory.isEmpty {
            var rows: [[String]] = []
            for entry in document.cleanupHistory {
                rows.append([formatDate(entry.date), entry.name, entry.status, bytes(entry.byteSize), entry.message])
            }
            html += "<section><h2>Temizlik Geçmişi</h2>" + table(headers: ["Tarih", "Öğe", "Durum", "Boyut", "Mesaj"], rows: rows) + "</section>"
        }

        // Denetim kaydı
        if !document.auditLog.isEmpty {
            var rows: [[String]] = []
            for entry in document.auditLog {
                rows.append([formatDate(entry.date), entry.operation, entry.success ? "Başarılı" : "Başarısız", entry.detail, entry.bytes.map(bytes) ?? "—"])
            }
            html += "<section><h2>Denetim Kaydı</h2>" + table(headers: ["Tarih", "İşlem", "Sonuç", "Ayrıntı", "Boyut"], rows: rows) + "</section>"
        }

        html += "<footer>Bu rapor MacSuite tarafından yerel olarak üretildi; hiçbir veri ağa gönderilmedi. Rapor kişisel sistem bilgileri içerebilir.</footer></div></body></html>"
        return html
    }

    private static func uptimeText(_ seconds: Double) -> String {
        let total = Int(max(0, seconds))
        let days = total / 86_400
        let hours = (total % 86_400) / 3600
        let minutes = (total % 3600) / 60
        if days > 0 { return "\(days) gün \(hours) sa \(minutes) dk" }
        if hours > 0 { return "\(hours) sa \(minutes) dk" }
        return "\(minutes) dk"
    }
}

// MARK: - Bug report summary (Markdown)

/// Builds a compact Markdown summary intended to be pasted into a GitHub issue. It intentionally excludes
/// user names, file paths, cleanup/audit details and other data that is not needed to triage a problem.
public enum BugReportFormatter {
    public static func markdown(for document: ReportDocument) -> String {
        func bytes(_ value: Int64) -> String { ByteFormatter.string(value) }
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]

        var lines: [String] = []
        lines.append("## MacSuite bug report")
        lines.append("")
        lines.append("- **App:** \(document.app.name) \(document.app.version)")
        lines.append("- **Generated:** \(dateFormatter.string(from: document.generatedAt))")
        let system = document.system
        lines.append("- **System:** \(system.hardwareModel) · macOS \(system.macOSVersion) (\(system.buildNumber)) · \(system.architecture)")
        lines.append("- **CPU:** \(system.cpuModel) (\(system.physicalCores) physical / \(system.logicalCores) logical) · \(bytes(system.totalMemoryBytes)) RAM")
        if let health = document.health {
            lines.append("- **Health:** \(health.score) / 100 (\(health.grade))")
        }

        if let developer = document.developer {
            lines.append("")
            lines.append("### Developer environment")
            lines.append("")
            lines.append("| Tool | Version |")
            lines.append("|---|---|")
            for tool in developer.toolchain {
                lines.append("| \(tableCell(tool.name)) | \(tableCell(tool.available ? tool.version : "not installed")) |")
            }
            let caches = developer.caches.sorted { $0.bytes > $1.bytes }
                .map { "\($0.name) \(bytes($0.bytes))" }
                .joined(separator: ", ")
            lines.append("")
            lines.append("**Developer caches:** \(bytes(developer.totalCacheBytes)) total\(caches.isEmpty ? "" : " — " + caches)")
            if developer.listeningPorts.isEmpty {
                lines.append("**Listening ports:** none")
            } else {
                let ports = developer.listeningPorts
                    .map { ":\($0.port) \($0.processName) (PID \($0.pid))\($0.isProtected ? " [protected]" : "")" }
                    .joined(separator: " · ")
                lines.append("**Listening ports:** \(ports)")
            }
            let categories = developer.quarantine.categories.keys.sorted()
                .map { "\($0): \(developer.quarantine.categories[$0] ?? 0)" }
                .joined(separator: ", ")
            lines.append("**Quarantine:** \(developer.quarantine.itemCount) item(s) · \(bytes(developer.quarantine.totalBytes))\(categories.isEmpty ? "" : " — " + categories)")
        }

        if !document.topProcesses.isEmpty {
            lines.append("")
            lines.append("### Top processes")
            lines.append("")
            lines.append("| Process | CPU | Memory |")
            lines.append("|---|---|---|")
            for process in document.topProcesses.prefix(5) {
                lines.append("| \(tableCell(process.name)) (PID \(process.pid)) | \(String(format: "%.1f%%", process.cpuPercent)) | \(bytes(process.memoryBytes)) |")
            }
        }

        let warnings = document.security.filter { $0.status != SecurityCheckStatus.ok.rawValue }
        if !warnings.isEmpty {
            lines.append("")
            lines.append("### Security warnings")
            lines.append("")
            for check in warnings {
                lines.append("- \(check.title): \(check.statusTitle)")
            }
        }

        lines.append("")
        lines.append("_Generated locally by MacSuite. No network data was sent._")
        return lines.joined(separator: "\n") + "\n"
    }

    private static func tableCell(_ value: String) -> String {
        value.replacingOccurrences(of: "|", with: "\\|").replacingOccurrences(of: "\n", with: " ")
    }
}
