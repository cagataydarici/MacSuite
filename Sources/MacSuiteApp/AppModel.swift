import AppKit
import Foundation
import SwiftUI
import MacSuiteCore

enum SidebarSection: String, CaseIterable, Identifiable, Hashable {
    case overview
    case processes
    case startup
    case storage
    case hardware
    case security
    case dashboard
    case cache
    case logs
    case developer
    case trash
    case quarantine
    case uninstaller
    case duplicates
    case history
    case reports
    case privacy
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return L("Genel Bakış", "Overview")
        case .processes: return L("Sistem İzleyici", "System Monitor")
        case .startup: return L("Başlangıç", "Startup")
        case .storage: return L("Depolama", "Storage")
        case .hardware: return L("Donanım", "Hardware")
        case .security: return L("Güvenlik", "Security")
        case .dashboard: return L("Temizlik", "Cleanup")
        case .cache: return L("Önbellek", "Caches")
        case .logs: return L("Loglar", "Logs")
        case .developer: return L("Geliştirici", "Developer")
        case .trash: return L("Çöp Kutusu", "Trash")
        case .quarantine: return L("Karantina", "Quarantine")
        case .uninstaller: return L("Uygulamalar", "Apps")
        case .duplicates: return L("Yinelenenler", "Duplicates")
        case .history: return L("Geçmiş", "History")
        case .reports: return L("Raporlar", "Reports")
        case .privacy: return L("Gizlilik", "Privacy")
        case .settings: return L("Ayarlar", "Settings")
        }
    }

    var systemImage: String {
        switch self {
        case .overview: return "gauge"
        case .processes: return "waveform.path.ecg"
        case .startup: return "power"
        case .storage: return "internaldrive"
        case .hardware: return "desktopcomputer"
        case .security: return "lock.shield"
        case .dashboard: return "sparkles"
        case .cache: return "shippingbox"
        case .logs: return "doc.text"
        case .developer: return "hammer"
        case .trash: return "trash"
        case .quarantine: return "archivebox"
        case .uninstaller: return "square.stack.3d.up"
        case .duplicates: return "doc.on.doc"
        case .history: return "clock.arrow.circlepath"
        case .reports: return "square.and.arrow.up"
        case .privacy: return "hand.raised"
        case .settings: return "gearshape"
        }
    }

    var category: CleanCategory? {
        switch self {
        case .cache: return .cache
        case .logs: return .log
        case .developer: return .developer
        case .trash: return .trash
        default: return nil
        }
    }
}

enum AppSortOrder: String, CaseIterable, Identifiable {
    case size
    case name
    case modified

    var id: String { rawValue }
    var title: String {
        switch self {
        case .size: return L("Boyut", "Size")
        case .name: return L("İsim", "Name")
        case .modified: return L("Tarih", "Date")
        }
    }
}

struct StartupToggleRequest: Identifiable, Equatable {
    let id: String
    let item: StartupItem
    let enable: Bool
}

@MainActor
final class AppModel: ObservableObject {
    // MARK: - Temizlik durumu

    @Published var report = ScanReport(items: [])
    @Published var selectedIDs: Set<String> = []
    @Published var section: SidebarSection? = .overview
    @Published var isScanning = false
    @Published var hasScanned = false
    @Published var isCleaning = false
    @Published var history: [HistoryEntry] = []
    @Published var diskTotalBytes: Int64 = 0
    @Published var diskFreeBytes: Int64 = 0
    @Published var showCleanConfirmation = false
    @Published var showCleanSummary = false
    @Published var lastCleanResults: [CleanResult] = []

    // MARK: - Akıllı Taraç (aşamalı tarama)

    @Published var isSmartScanning = false
    @Published var smartScanProgress: SmartScanProgress?
    @Published var smartScanOutcome: SmartScanOutcome?
    @Published var showSmartScanResults = false
    private var smartScanTask: Task<Void, Never>?

    // MARK: - Canlı izleme

    @Published var snapshot: SystemSnapshot?
    @Published var liveHistory: [MetricPoint] = []
    @Published var persistedHistory: [MetricPoint] = []
    @Published var chartWindow: ChartWindow = .minute1
    @Published var processes: [RunningProcess] = []
    @Published var processHistories: [Int32: [ProcessMetricPoint]] = [:]
    @Published var processSearchText = ""
    @Published var processSort: ProcessSortOrder = .cpu
    @Published var processToKill: RunningProcess?
    @Published var killForce = false
    @Published var showKillConfirmation = false

    // MARK: - Başlangıç öğeleri

    @Published var startupResult: StartupScanResult?
    @Published var isLoadingStartup = false
    @Published var startupIncludeSystem = false
    @Published var startupToggleRequest: StartupToggleRequest?
    @Published var showStartupConfirmation = false

    // MARK: - Donanım / güvenlik

    @Published var hardwareReport: HardwareReport?
    @Published var securityChecks: [SecurityCheck] = []

    // MARK: - Depolama

    @Published var storageResult: StorageScanResult?
    @Published var isScanningStorage = false
    @Published var storageProgress: StorageScanProgress?
    private var storageTask: Task<Void, Never>?

    // MARK: - Uygulama kaldırıcı

    @Published var installedApps: [InstalledApp] = []
    @Published var isLoadingApps = false
    @Published var appSearchText = ""
    @Published var appSort: AppSortOrder = .size
    @Published var showSystemApps = false
    @Published var uninstallDetailApp: InstalledApp?
    @Published var uninstallDetailPlan: AppUninstallPlan?
    @Published var isLoadingUninstallDetail = false
    @Published var uninstallPlan: AppUninstallPlan?
    @Published var showUninstallConfirmation = false
    @Published var showUninstallSummary = false
    @Published var lastUninstallResult: UninstallResult?

    // MARK: - Yinelenen dosyalar

    @Published var duplicateRoot: URL?
    @Published var duplicateRoots: [URL] = []
    @Published var duplicateMinimumSize: Int64 = 1_048_576
    @Published var duplicateSimilarityThreshold: Int = 10
    @Published var duplicateResult: DuplicateScanResult?
    @Published var isScanningDuplicates = false
    @Published var duplicateProgress: DuplicateScanProgress?
    @Published var duplicateSelectedPaths: Set<String> = []
    @Published var showDuplicateConfirmation = false
    @Published var showDuplicateSummary = false
    @Published var lastDuplicateRemoval: DuplicateRemovalOutcome?
    @Published var lastDuplicateUsedQuarantine = false

    // MARK: - Gizlilik (sınırlı tarayıcı önbelleği)

    @Published var privacyEntries: [BrowserCacheEntry] = []
    @Published var isScanningPrivacy = false
    @Published var privacyEntryToQuarantine: BrowserCacheEntry?
    @Published var showPrivacyConfirmation = false

    // MARK: - Sistem geçmişi arşivi

    @Published var systemHistory: [SystemSnapshotRecord] = []
    private var lastSystemHistoryDate: Date?
    private var historyWriteQueue = DispatchQueue(label: "macsuite.system-history", qos: .utility)

    // MARK: - Karantina (geri yüklenebilir arşiv)

    @Published var quarantineEntries: [QuarantineEntry] = []
    @Published var isQuarantineBusy = false
    @Published var quarantineEntryToPurge: QuarantineEntry?
    @Published var showQuarantinePurgeConfirmation = false
    @Published var showQuarantinePurgeAllConfirmation = false

    // MARK: - Gizlilik eylemleri

    var privacyReclaimableBytes: Int64 {
        privacyEntries.filter(\.accessible).reduce(0) { $0 + $1.bytes }
    }

    var privacyConfirmationMessage: String {
        guard let entry = privacyEntryToQuarantine else { return "" }
        return L(
            "\(entry.browserName) önbelleği (\(ByteFormatter.string(entry.bytes))) MacSuite Karantinası'na taşınacak. Önbellek yeniden oluşturulabilir; çerez, geçmiş, parola ve oturum verileri etkilenmez.",
            "\(entry.browserName) cache (\(ByteFormatter.string(entry.bytes))) will move to MacSuite Quarantine. Cache is recreatable; cookies, history, passwords and sessions are unaffected."
        )
    }

    func scanPrivacy() {
        guard !isScanningPrivacy else { return }
        isScanningPrivacy = true
        Task.detached(priority: .utility) { [weak self] in
            let entries = PrivacyScanner().scan()
            await MainActor.run { [weak self] in
                self?.privacyEntries = entries
                self?.isScanningPrivacy = false
            }
        }
    }

    func requestPrivacyQuarantine(_ entry: BrowserCacheEntry) {
        guard entry.accessible, entry.bytes > 0 else { return }
        privacyEntryToQuarantine = entry
        showPrivacyConfirmation = true
    }

    func performPrivacyQuarantine() {
        guard let entry = privacyEntryToQuarantine else { return }
        privacyEntryToQuarantine = nil
        showPrivacyConfirmation = false
        Task.detached(priority: .userInitiated) { [weak self] in
            let url = URL(fileURLWithPath: entry.path)
            let policy = SafetyPolicy()
            var message: String
            var success = false
            if let error = policy.validate(url) {
                message = error.localizedDescription
            } else {
                let outcome = QuarantineStore().quarantine(
                    [QuarantineRequest(url: url, byteSize: entry.bytes, category: "Gizlilik")],
                    source: "privacy"
                )
                if outcome.moved.count == 1 {
                    success = true
                    message = L("\(entry.browserName) önbelleği Karantina'ya taşındı.", "\(entry.browserName) cache moved to Quarantine.")
                } else {
                    message = outcome.failures.first?.message ?? L("Taşınamadı.", "Could not move.")
                }
            }
            AuditLog().append(AuditRecord(
                operation: "privacy.quarantine",
                detail: entry.browserName,
                success: success,
                bytes: success ? entry.bytes : nil
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.refreshQuarantine()
                self.scanPrivacy()
                self.operationMessage = message
                self.showOperationMessage = true
            }
        }
    }

    // MARK: - Raporlar

    @Published var auditLogRecords: [AuditRecord] = []
    @Published var isExportingReport = false

    // MARK: - Genel

    @Published var operationMessage: String?
    @Published var showOperationMessage = false

    private var monitorTask: Task<Void, Never>?
    private var processHistory = ProcessHistory(maxPoints: 24)
    private var duplicateTask: Task<Void, Never>?
    private var didStart = false
    private let auditLog = AuditLog()

    init() {
        // QA / otomasyon: MACSUITE_SECTION=storage gibi bir ortam değişkeniyle açılış sekmesi seçilebilir.
        if let raw = ProcessInfo.processInfo.environment["MACSUITE_SECTION"],
           let value = SidebarSection(rawValue: raw) {
            section = value
        }
    }

    // Dakikalık özet tamponu
    private var minuteCPU: [Double] = []
    private var minuteDownload: [Double] = []
    private var minuteUpload: [Double] = []
    private var minuteMemorySum: Double = 0

    // MARK: - Türetilmiş değerler (temizlik)

    var activeSection: SidebarSection { section ?? .overview }

    var sectionItems: [ScanItem] {
        switch activeSection {
        case .dashboard, .history, .reports, .overview, .processes, .startup, .storage, .hardware, .security, .uninstaller, .duplicates, .quarantine, .privacy, .settings:
            return report.items
        case .cache:
            return report.items(in: .cache)
        case .logs:
            return report.items(in: .log)
        case .developer:
            return report.items(in: .developer)
        case .trash:
            return report.items(in: .trash)
        }
    }

    var sectionTotalBytes: Int64 {
        sectionItems.reduce(0) { $0 + $1.byteSize }
    }

    var selectedItems: [ScanItem] {
        report.items.filter { selectedIDs.contains($0.id) }
    }

    var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.byteSize }
    }

    var selectedContainsTrash: Bool {
        selectedItems.contains { $0.category == .trash }
    }

    var allVisibleSelected: Bool {
        let ids = sectionItems.map(\.id)
        return !ids.isEmpty && ids.allSatisfy { selectedIDs.contains($0) }
    }

    var diskUsedBytes: Int64 {
        snapshot?.disk.usedBytes ?? max(0, diskTotalBytes - diskFreeBytes)
    }

    var diskUsedFraction: Double {
        let total = snapshot?.disk.totalBytes ?? diskTotalBytes
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(diskUsedBytes) / Double(total)))
    }

    var cleanConfirmationMessage: String {
        let items = selectedItems
        let trashItems = items.filter { $0.category == .trash }
        let movableItems = items.filter { $0.category != .trash }
        var lines: [String] = []

        if !movableItems.isEmpty {
            let bytes = movableItems.reduce(Int64(0)) { $0 + $1.byteSize }
            lines.append(L("\(movableItems.count) öğe MacSuite Karantinası'na taşınacak (\(ByteFormatter.string(bytes))).", "\(movableItems.count) item(s) will move to MacSuite Quarantine (\(ByteFormatter.string(bytes)))."))
        }
        if !trashItems.isEmpty {
            let bytes = trashItems.reduce(Int64(0)) { $0 + $1.byteSize }
            lines.append(L("DİKKAT: Çöp Kutusu'ndaki \(trashItems.count) öğe KALICI olarak silinecek (\(ByteFormatter.string(bytes))).", "WARNING: \(trashItems.count) item(s) in the Trash will be PERMANENTLY deleted (\(ByteFormatter.string(bytes)))."))
        }
        lines.append(L("Karantina'ya taşınan öğeler geri yüklenebilir; kalıcı silinene kadar diskte yer kaplamaya devam eder.", "Items moved to Quarantine are recoverable; they keep using disk space until permanently deleted."))
        return lines.joined(separator: "\n")
    }

    // MARK: - Türetilmiş değerler (yeni modüller)

    var healthScore: HealthScore? {
        guard let snapshot else { return nil }
        return HealthCalculator.evaluate(
            snapshot: snapshot,
            reclaimableBytes: report.totalBytes,
            smartStatus: hardwareReport?.disk.smartStatus,
            batteryHealthPercent: hardwareReport?.battery?.healthPercent
        )
    }

    var filteredProcesses: [RunningProcess] {
        let query = processSearchText.trimmingCharacters(in: .whitespaces).lowercased()
        let filtered = query.isEmpty ? processes : processes.filter { process in
            process.name.lowercased().contains(query)
                || process.path.lowercased().contains(query)
                || process.user.lowercased().contains(query)
                || "\(process.pid)".contains(query)
        }
        switch processSort {
        case .cpu:
            return filtered.sorted { $0.cpuPercent > $1.cpuPercent }
        case .memory:
            return filtered.sorted { $0.memoryBytes > $1.memoryBytes }
        case .name:
            return filtered.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }

    var filteredApps: [InstalledApp] {
        let query = appSearchText.trimmingCharacters(in: .whitespaces).lowercased()
        let filtered = installedApps.filter { app in
            if !showSystemApps && app.isSystem { return false }
            if query.isEmpty { return true }
            return app.name.lowercased().contains(query)
                || (app.bundleID ?? "").lowercased().contains(query)
                || app.path.lowercased().contains(query)
        }
        switch appSort {
        case .size:
            return filtered.sorted { lhs, rhs in
                if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
                if lhs.bytes != rhs.bytes { return lhs.bytes > rhs.bytes }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        case .name:
            return filtered.sorted { lhs, rhs in
                if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        case .modified:
            return filtered.sorted { lhs, rhs in
                if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
                let left = lhs.modifiedAt ?? .distantPast
                let right = rhs.modifiedAt ?? .distantPast
                if left != right { return left > right }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    var securityWarningCount: Int {
        securityChecks.filter { $0.status == .warning }.count
    }

    var uninstallConfirmationMessage: String {
        guard let plan = uninstallPlan else { return "" }
        let leftoverBytes = plan.leftovers.reduce(Int64(0)) { $0 + $1.bytes }
        let quarantine = AppSettings.shared.quarantineUninstalls
        var lines: [String] = []
        if quarantine {
            lines.append(L("\(plan.app.name) (\(plan.app.displayPath), \(ByteFormatter.string(plan.app.bytes))) ve \(plan.leftovers.count) ilişkili artık dosya (\(ByteFormatter.string(leftoverBytes))) MacSuite Karantinası'na taşınacak (geri yüklenebilir).", "\(plan.app.name) (\(plan.app.displayPath), \(ByteFormatter.string(plan.app.bytes))) and \(plan.leftovers.count) related leftover file(s) (\(ByteFormatter.string(leftoverBytes))) will move to MacSuite Quarantine (recoverable)."))
        } else {
            lines.append(L("\(plan.app.name) (\(plan.app.displayPath), \(ByteFormatter.string(plan.app.bytes))) ve \(plan.leftovers.count) ilişkili artık dosya (\(ByteFormatter.string(leftoverBytes))) Çöp Kutusu'na taşınacak.", "\(plan.app.name) (\(plan.app.displayPath), \(ByteFormatter.string(plan.app.bytes))) and \(plan.leftovers.count) related leftover file(s) (\(ByteFormatter.string(leftoverBytes))) will move to the Trash."))
        }
        if !plan.leftovers.isEmpty {
            let kinds = plan.leftovers.prefix(5).map { "\($0.kind)" }.joined(separator: ", ")
            lines.append(L("Artıklar: \(kinds)\(plan.leftovers.count > 5 ? "…" : "")", "Leftovers: \(kinds)\(plan.leftovers.count > 5 ? "…" : "")"))
        }
        lines.append(L("Toplam geri kazanım: \(ByteFormatter.string(plan.totalBytes)).", "Total reclaim: \(ByteFormatter.string(plan.totalBytes))."))
        if quarantine {
            lines.append(L("Karantinadaki öğeler kalıcı silinene kadar diskte yer kaplar; Karantina sayfasından geri yüklenebilir.", "Quarantined items keep using disk space until permanently deleted; restore them from the Quarantine page."))
        }
        if plan.app.bundleID == nil {
            lines.append(L("Not: Uygulamanın bundle ID'si okunamadı; yalnızca uygulama paketi ve isim eşleşmeli artıklar bulunabildi.", "Note: the app's bundle ID could not be read; only leftovers matching the app bundle and name could be found."))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Yaşam döngüsü

    func start() {
        guard !didStart else { return }
        didStart = true
        persistedHistory = MetricsHistoryStore().load(since: Date().addingTimeInterval(-7 * 86_400))
        startMonitoring()
        loadHardware()
        refreshSecurity()
        refreshAuditLog()
        refreshQuarantine()
        systemHistory = SystemHistoryStore().load(since: Date().addingTimeInterval(-7 * 86_400))
        lastSystemHistoryDate = systemHistory.last?.timestamp
        scan()
        // QA / otomasyon: MACSUITE_DUPLICATES_ROOT=<klasör> ile açılışta yinelenen taraması başlatılır.
        if let duplicatePath = ProcessInfo.processInfo.environment["MACSUITE_DUPLICATES_ROOT"], !duplicatePath.isEmpty {
            let url = URL(fileURLWithPath: duplicatePath, isDirectory: true).standardizedFileURL
            duplicateRoot = url
            duplicateRoots = [url]
            startDuplicateScan()
        }
        // QA / otomasyon: MACSUITE_EXPORT_REPORT=<dosya.html|json|csv> açılışta raporu dışa aktarır.
        if let exportPath = ProcessInfo.processInfo.environment["MACSUITE_EXPORT_REPORT"], !exportPath.isEmpty {
            let url = URL(fileURLWithPath: exportPath)
            let format = ReportFormat(rawValue: url.pathExtension.lowercased()) ?? .html
            exportReport(format: format, to: url)
        }
        // QA / otomasyon: MACSUITE_SMART_SCAN=1 açılışta Akıllı Taraç'ı başlatır.
        if ProcessInfo.processInfo.environment["MACSUITE_SMART_SCAN"] == "1" {
            startSmartScan()
        }
    }

    func pauseMonitoring() {
        monitorTask?.cancel()
        monitorTask = nil
    }

    func resumeMonitoring() {
        guard monitorTask == nil else { return }
        startMonitoring()
    }

    private func startMonitoring() {
        guard monitorTask == nil else { return }
        monitorTask = Task.detached(priority: .utility) { [weak self] in
            let monitor = SystemMonitor()
            let processManager = ProcessManager()
            let store = MetricsHistoryStore()
            var cycle = 0
            var lastProcesses: [RunningProcess] = []
            while !Task.isCancelled {
                let now = Date()
                let snapshot = monitor.sample(now: now)
                // Süreç listesi 700+ PID'de pahalıdır; her 2. turda (varsayılan 2 sn'de 4 sn) örneklenir.
                let processesUpdated = cycle % 2 == 0 || lastProcesses.isEmpty
                if processesUpdated {
                    lastProcesses = processManager.sample(now: now)
                }
                cycle += 1
                await MainActor.run { [weak self] in
                    self?.ingest(snapshot: snapshot, processes: lastProcesses, processesUpdated: processesUpdated, now: now, store: store)
                }
                let saved = UserDefaults.standard.integer(forKey: AppSettings.Keys.sampleInterval)
                let interval = AppSettings.intervalOptions.contains(saved) ? saved : 5
                try? await Task.sleep(nanoseconds: UInt64(max(1, interval)) * 1_000_000_000)
            }
        }
    }

    private func ingest(snapshot: SystemSnapshot, processes: [RunningProcess], processesUpdated: Bool, now: Date, store: MetricsHistoryStore) {
        self.snapshot = snapshot
        if processesUpdated {
            self.processes = processes
            processHistory.record(processes: processes, at: now)
            self.processHistories = processHistory.snapshot
        }
        self.diskTotalBytes = snapshot.disk.totalBytes
        self.diskFreeBytes = snapshot.disk.freeBytes

        let point = MetricPoint(
            timestamp: now,
            cpuPercent: snapshot.cpu.total,
            memoryUsedBytes: snapshot.memory.usedBytes,
            downloadBytesPerSecond: snapshot.network.downloadBytesPerSecond,
            uploadBytesPerSecond: snapshot.network.uploadBytesPerSecond
        )
        liveHistory.append(point)
        if liveHistory.count > 3600 {
            liveHistory.removeFirst(liveHistory.count - 3600)
        }

        minuteCPU.append(point.cpuPercent)
        minuteDownload.append(point.downloadBytesPerSecond)
        minuteUpload.append(point.uploadBytesPerSecond)
        minuteMemorySum += Double(point.memoryUsedBytes)

        if minuteCPU.count >= 60 {
            let count = Double(minuteCPU.count)
            let average = MetricPoint(
                timestamp: now,
                cpuPercent: minuteCPU.reduce(0, +) / count,
                memoryUsedBytes: Int64(minuteMemorySum / count),
                downloadBytesPerSecond: minuteDownload.reduce(0, +) / count,
                uploadBytesPerSecond: minuteUpload.reduce(0, +) / count
            )
            persistedHistory.append(average)
            let cutoff = now.addingTimeInterval(-7 * 86_400)
            persistedHistory.removeAll { $0.timestamp < cutoff }
            let historyStore = store
            DispatchQueue.global(qos: .utility).async {
                historyStore.appendMinuteSample(average)
            }
            minuteCPU.removeAll()
            minuteDownload.removeAll()
            minuteUpload.removeAll()
            minuteMemorySum = 0
        }

        // Sistem durumu anlık görüntüsü arşivi: ilk örnekte ve sonrasında 2 dakikada bir.
        if lastSystemHistoryDate == nil || now.timeIntervalSince(lastSystemHistoryDate ?? .distantPast) >= 120 {
            lastSystemHistoryDate = now
            let record = makeSystemSnapshotRecord(snapshot: snapshot, processes: processes, now: now)
            systemHistory.append(record)
            if systemHistory.count > 600 {
                systemHistory.removeFirst(systemHistory.count - 600)
            }
            let historyStore = SystemHistoryStore()
            historyWriteQueue.async {
                historyStore.append(record)
            }
        }
    }

    private func makeSystemSnapshotRecord(snapshot: SystemSnapshot, processes: [RunningProcess], now: Date) -> SystemSnapshotRecord {
        let score = healthScore?.score ?? HealthCalculator.evaluate(
            snapshot: snapshot,
            reclaimableBytes: report.totalBytes,
            smartStatus: hardwareReport?.disk.smartStatus,
            batteryHealthPercent: hardwareReport?.battery?.healthPercent
        ).score
        let top = processes.max { $0.cpuPercent < $1.cpuPercent }
        return SystemSnapshotRecord(
            timestamp: now,
            healthScore: score,
            cpuPercent: snapshot.cpu.total,
            memoryUsedBytes: snapshot.memory.usedBytes,
            memoryTotalBytes: snapshot.memory.totalBytes,
            diskFreeBytes: snapshot.disk.freeBytes,
            diskTotalBytes: snapshot.disk.totalBytes,
            swapUsedBytes: snapshot.memory.swapUsedBytes,
            processCount: processes.count,
            topProcessName: top?.name,
            topProcessCPU: top?.cpuPercent,
            hardwareModel: snapshot.info.hardwareModel,
            macOSVersion: snapshot.info.macOSVersion,
            smartStatus: hardwareReport?.disk.smartStatus,
            batteryHealthPercent: hardwareReport?.battery?.healthPercent
        )
    }

    func loadHardware() {
        guard hardwareReport == nil else { return }
        Task.detached(priority: .utility) { [weak self] in
            let report = HardwareDiagnostics().report()
            await MainActor.run { [weak self] in
                self?.hardwareReport = report
            }
        }
    }

    func refreshSecurity() {
        Task.detached(priority: .utility) { [weak self] in
            let checks = SecurityAuditor().run()
            await MainActor.run { [weak self] in
                self?.securityChecks = checks
            }
        }
    }

    // MARK: - Temizlik eylemleri

    func scan() {
        guard !isScanning else { return }
        isScanning = true
        let home = FileManager.default.homeDirectoryForCurrentUser

        Task.detached(priority: .utility) { [weak self] in
            let newReport = SystemScanner(home: home).scan()
            await MainActor.run { [weak self] in
                guard let self else { return }
                let filteredReport = self.filteringExcluded(newReport)
                let validIDs = Set(filteredReport.items.map(\.id))
                self.report = filteredReport
                self.selectedIDs = self.selectedIDs.intersection(validIDs)
                self.isScanning = false
                self.hasScanned = true
                self.refreshHistory()
            }
        }
    }

    private func filteringExcluded(_ report: ScanReport) -> ScanReport {
        guard !AppSettings.shared.excludedFolders.isEmpty else { return report }
        return ScanReport(
            generatedAt: report.generatedAt,
            items: report.items.filter { !AppSettings.shared.isExcluded($0.path) }
        )
    }

    func refreshHistory() {
        history = HistoryStore().load(limit: 100)
    }

    // MARK: - Akıllı Taraç & öneriler

    /// Gerçek tarama verisinden türetilen öncelikli temizlik önerileri.
    var recommendations: [CleanupRecommendation] {
        RecommendationEngine.recommendations(
            report: report,
            storage: storageResult,
            smartScanLargeFiles: smartScanOutcome?.largeFiles ?? [],
            duplicates: duplicateResult,
            quarantine: quarantineEntries
        )
    }

    func startSmartScan() {
        guard !isSmartScanning else { return }
        isSmartScanning = true
        smartScanProgress = SmartScanProgress(
            stage: .preparing,
            stageIndex: 0,
            stageCount: SmartScanStage.allCases.count,
            fraction: 0,
            message: L("Hazırlanıyor…", "Preparing…"),
            foundBytes: 0,
            foundItems: 0
        )

        let progressHandler: @Sendable (SmartScanProgress) -> Void = { [weak self] progress in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isSmartScanning else { return }
                self.smartScanProgress = progress
            }
        }
        smartScanTask = Task.detached(priority: .userInitiated) { [weak self] in
            let outcome = SmartScanCoordinator().scan(
                progress: progressHandler,
                isCancelled: { Task.isCancelled }
            )
            if !outcome.isCancelled {
                AuditLog().append(AuditRecord(
                    operation: "smartscan.complete",
                    detail: "\(outcome.totalItemCount) öğe · \(ByteFormatter.string(outcome.totalReclaimableBytes))",
                    success: true,
                    bytes: outcome.totalReclaimableBytes
                ))
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isSmartScanning = false
                self.smartScanProgress = nil
                self.smartScanTask = nil
                if outcome.isCancelled {
                    self.operationMessage = L("Akıllı Taraç iptal edildi.", "Smart Scan cancelled.")
                    self.showOperationMessage = true
                } else {
                    self.smartScanOutcome = outcome
                    self.showSmartScanResults = true
                    let filteredReport = self.filteringExcluded(outcome.report)
                    self.report = filteredReport
                    let validIDs = Set(filteredReport.items.map(\.id))
                    self.selectedIDs = self.selectedIDs.intersection(validIDs)
                    self.hasScanned = true
                    self.refreshHistory()
                    self.refreshAuditLog()
                }
            }
        }
    }

    func cancelSmartScan() {
        guard isSmartScanning else { return }
        smartScanTask?.cancel()
        if let current = smartScanProgress {
            smartScanProgress = SmartScanProgress(
                stage: current.stage,
                stageIndex: current.stageIndex,
                stageCount: current.stageCount,
                fraction: current.fraction,
                message: L("İptal ediliyor…", "Cancelling…"),
                foundBytes: current.foundBytes,
                foundItems: current.foundItems
            )
        }
    }

    func requestClean() {
        guard !selectedItems.isEmpty, !isCleaning else { return }
        showCleanConfirmation = true
    }

    func performClean() {
        let items = selectedItems
        guard !items.isEmpty, !isCleaning else { return }
        isCleaning = true
        // Çöp Kutusu dışındaki öğeler geri yüklenebilir MacSuite Karantinası'na taşınır;
        // Çöp Kutusu öğeleri yalnızca açık onayla (allowPermanentTrash) kalıcı silinir.
        let options = CleanOptions(
            allowPermanentTrash: items.contains { $0.category == .trash },
            useQuarantine: true
        )

        Task.detached(priority: .userInitiated) { [weak self] in
            let results = Cleaner().clean(items: items, options: options)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isCleaning = false
                self.lastCleanResults = results
                self.selectedIDs.subtract(Set(items.map(\.id)))
                if AppSettings.shared.cleanupSummaryEnabled {
                    self.showCleanSummary = true
                } else {
                    let processed = results.filter { $0.status != .failed }.count
                    self.operationMessage = L("\(processed) öğe işlendi.", "\(processed) item(s) processed.")
                    self.showOperationMessage = true
                }
                self.refreshHistory()
                self.refreshQuarantine()
                self.scan()
            }
        }
    }

    func toggle(_ item: ScanItem) {
        if selectedIDs.contains(item.id) {
            selectedIDs.remove(item.id)
        } else {
            selectedIDs.insert(item.id)
        }
    }

    func isSelected(_ item: ScanItem) -> Bool {
        selectedIDs.contains(item.id)
    }

    func selectAllVisible() {
        selectedIDs.formUnion(sectionItems.map(\.id))
    }

    func clearSelection() {
        selectedIDs.removeAll()
    }

    // MARK: - Karantina eylemleri

    var quarantineTotalBytes: Int64 {
        quarantineEntries.reduce(0) { $0 + $1.byteSize }
    }

    var quarantinePurgeMessage: String {
        guard let entry = quarantineEntryToPurge else { return "" }
        return L("\(entry.name) (\(ByteFormatter.string(entry.byteSize))) karantinadan KALICI olarak silinecek. Bu işlem geri alınamaz ve öğe orijinal konumuna döndürülemez.\n\nOrijinal konum: \(entry.originalPath)", "\(entry.name) (\(ByteFormatter.string(entry.byteSize))) will be PERMANENTLY deleted from Quarantine. This cannot be undone and the item cannot be returned to its original location.\n\nOriginal location: \(entry.originalPath)")
    }

    var quarantinePurgeAllMessage: String {
        guard !quarantineEntries.isEmpty else { return "" }
        return L("Karantinadaki \(quarantineEntries.count) öğe (\(ByteFormatter.string(quarantineTotalBytes))) KALICI olarak silinecek. Bu işlem geri alınamaz.", "\(quarantineEntries.count) item(s) in Quarantine (\(ByteFormatter.string(quarantineTotalBytes))) will be PERMANENTLY deleted. This cannot be undone.")
    }

    func refreshQuarantine() {
        quarantineEntries = QuarantineStore().loadEntries()
    }

    func restoreQuarantineEntry(_ entry: QuarantineEntry) {
        guard !isQuarantineBusy else { return }
        isQuarantineBusy = true

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome: Result<QuarantineEntry, Error>
            do {
                outcome = .success(try QuarantineStore().restore(entryID: entry.id))
            } catch {
                outcome = .failure(error)
            }
            switch outcome {
            case .success(let restored):
                AuditLog().append(AuditRecord(
                    operation: "quarantine.restore",
                    detail: "\(restored.name) → \(restored.originalPath)",
                    success: true,
                    bytes: restored.byteSize
                ))
            case .failure(let error):
                AuditLog().append(AuditRecord(
                    operation: "quarantine.restore",
                    detail: "\(entry.name): \(error.localizedDescription)",
                    success: false
                ))
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isQuarantineBusy = false
                self.refreshQuarantine()
                switch outcome {
                case .success(let restored):
                    self.operationMessage = L("Geri yüklendi: \(restored.displayOriginalPath)", "Restored: \(restored.displayOriginalPath)")
                    self.scan()
                case .failure(let error):
                    self.operationMessage = error.localizedDescription
                }
                self.showOperationMessage = true
            }
        }
    }

    func requestQuarantinePurge(_ entry: QuarantineEntry) {
        quarantineEntryToPurge = entry
        showQuarantinePurgeConfirmation = true
    }

    func performQuarantinePurge() {
        guard let entry = quarantineEntryToPurge, !isQuarantineBusy else { return }
        quarantineEntryToPurge = nil
        showQuarantinePurgeConfirmation = false
        isQuarantineBusy = true

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome: Result<Int64, Error>
            do {
                outcome = .success(try QuarantineStore().purge(entryID: entry.id))
            } catch {
                outcome = .failure(error)
            }
            switch outcome {
            case .success(let freed):
                AuditLog().append(AuditRecord(
                    operation: "quarantine.purge",
                    detail: entry.name,
                    success: true,
                    bytes: freed
                ))
            case .failure(let error):
                AuditLog().append(AuditRecord(
                    operation: "quarantine.purge",
                    detail: "\(entry.name): \(error.localizedDescription)",
                    success: false
                ))
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isQuarantineBusy = false
                self.refreshQuarantine()
                switch outcome {
                case .success(let freed):
                    self.operationMessage = L("Kalıcı olarak silindi: \(entry.name) (\(ByteFormatter.string(freed)))", "Permanently deleted: \(entry.name) (\(ByteFormatter.string(freed)))")
                case .failure(let error):
                    self.operationMessage = error.localizedDescription
                }
                self.showOperationMessage = true
            }
        }
    }

    func requestQuarantinePurgeAll() {
        guard !quarantineEntries.isEmpty, !isQuarantineBusy else { return }
        showQuarantinePurgeAllConfirmation = true
    }

    func performQuarantinePurgeAll() {
        guard !quarantineEntries.isEmpty, !isQuarantineBusy else { return }
        showQuarantinePurgeAllConfirmation = false
        isQuarantineBusy = true

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome = QuarantineStore().purgeAll()
            AuditLog().append(AuditRecord(
                operation: "quarantine.purgeAll",
                detail: "\(outcome.removedCount) öğe kalıcı silindi",
                success: true,
                bytes: outcome.freedBytes
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isQuarantineBusy = false
                self.refreshQuarantine()
                self.operationMessage = L("\(outcome.removedCount) öğe kalıcı silindi (\(ByteFormatter.string(outcome.freedBytes)) boşaltıldı).", "\(outcome.removedCount) item(s) permanently deleted (\(ByteFormatter.string(outcome.freedBytes)) freed).")
                self.showOperationMessage = true
            }
        }
    }

    // MARK: - İşlem eylemleri

    func requestKill(_ process: RunningProcess, force: Bool) {
        guard !process.isProtected else { return }
        processToKill = process
        killForce = force
        showKillConfirmation = true
    }

    func confirmKill() {
        guard let process = processToKill else { return }
        let force = killForce
        showKillConfirmation = false
        processToKill = nil

        Task.detached(priority: .userInitiated) { [weak self] in
            let error = ProcessManager.terminate(process, force: force)
            AuditLog().append(AuditRecord(
                operation: "process.terminate",
                detail: "pid=\(process.pid) name=\(process.name) force=\(force)",
                success: error == nil
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                if let error {
                    self.operationMessage = error.localizedDescription
                    self.showOperationMessage = true
                }
            }
        }
    }

    // MARK: - Depolama

    func scanStorage(force: Bool = false) {
        guard !isScanningStorage else { return }
        if storageResult != nil && !force { return }
        isScanningStorage = true
        storageProgress = StorageScanProgress(phase: L("Hazırlanıyor", "Preparing"), completed: 0, total: 0)
        storageTask?.cancel()

        let progressHandler: @Sendable (StorageScanProgress) -> Void = { [weak self] progress in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isScanningStorage else { return }
                self.storageProgress = progress
            }
        }
        storageTask = Task.detached(priority: .userInitiated) { [weak self] in
            let result = StorageAnalyzer().scan(
                options: StorageScanOptions(),
                progress: progressHandler,
                isCancelled: { Task.isCancelled }
            )
            let wasCancelled = Task.isCancelled
            await MainActor.run { [weak self] in
                guard let self else { return }
                if self.storageTask != nil || self.isScanningStorage {
                    self.isScanningStorage = false
                    self.storageProgress = nil
                    self.storageTask = nil
                    if let result {
                        self.storageResult = result
                    } else if wasCancelled {
                        self.operationMessage = L("Depolama taraması iptal edildi.", "Storage scan cancelled.")
                        self.showOperationMessage = true
                    }
                }
            }
        }
    }

    func cancelStorageScan() {
        guard isScanningStorage else { return }
        storageTask?.cancel()
        if let current = storageProgress {
            storageProgress = StorageScanProgress(
                phase: L("İptal ediliyor…", "Cancelling…"),
                completed: current.completed,
                total: current.total
            )
        }
    }

    // MARK: - Başlangıç öğeleri

    func loadStartup(force: Bool = false) {
        guard !isLoadingStartup else { return }
        if startupResult != nil && !force { return }
        isLoadingStartup = true
        let includeSystem = startupIncludeSystem

        Task.detached(priority: .userInitiated) { [weak self] in
            let result = StartupManager().scan(includeSystem: includeSystem)
            await MainActor.run { [weak self] in
                self?.startupResult = result
                self?.isLoadingStartup = false
            }
        }
    }

    func setStartupIncludeSystem(_ value: Bool) {
        guard startupIncludeSystem != value else { return }
        startupIncludeSystem = value
        loadStartup(force: true)
    }

    func requestStartupToggle(_ item: StartupItem, enable: Bool) {
        guard item.control == .userToggleable else { return }
        startupToggleRequest = StartupToggleRequest(id: item.id, item: item, enable: enable)
        showStartupConfirmation = true
    }

    func startupToggleMessage(for request: StartupToggleRequest) -> String {
        if request.enable {
            return L("\(request.item.name) yeniden etkinleştirilecek: plist dosyası ~/Library/LaunchAgents klasörüne geri taşınır ve launchctl bootstrap çalıştırılır.", "\(request.item.name) will be re-enabled: its plist moves back to ~/Library/LaunchAgents and launchctl bootstrap runs.")
        }
        return L("\(request.item.name) devre dışı bırakılacak: launchctl bootout ile durdurulur ve plist dosyası ~/Library/Application Support/MacSuite/DisabledLaunchAgents klasörüne taşınır. Bu işlem geri alınabilir.", "\(request.item.name) will be disabled: launchctl bootout stops it and its plist moves to ~/Library/Application Support/MacSuite/DisabledLaunchAgents. This is reversible.")
    }

    func confirmStartupToggle() {
        guard let request = startupToggleRequest else { return }
        showStartupConfirmation = false
        startupToggleRequest = nil
        let includeSystem = startupIncludeSystem

        Task.detached(priority: .userInitiated) { [weak self] in
            let manager = StartupManager()
            let actionError: String?
            do {
                try manager.setEnabled(request.item, enabled: request.enable)
                actionError = nil
            } catch {
                actionError = error.localizedDescription
            }
            AuditLog().append(AuditRecord(
                operation: request.enable ? "startup.enable" : "startup.disable",
                detail: "\(request.item.name) (\(request.item.label))",
                success: actionError == nil
            ))
            let result = manager.scan(includeSystem: includeSystem)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.startupResult = result
                if let actionError {
                    self.operationMessage = actionError
                    self.showOperationMessage = true
                }
            }
        }
    }

    // MARK: - Raporlar

    var appVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "0.18.0"
    }

    func refreshAuditLog() {
        auditLogRecords = AuditLog().load(limit: 100)
    }

    private func makeReportInput() -> ReportInput {
        let info = snapshot?.info ?? SystemInfoProvider.current()
        return ReportInput(
            appVersion: appVersion,
            system: info,
            snapshot: snapshot,
            health: healthScore,
            hardware: hardwareReport,
            securityChecks: securityChecks,
            storage: storageResult,
            startupItems: startupResult?.items,
            processes: processes,
            cleanupHistory: HistoryStore().load(limit: 100),
            auditLog: AuditLog().load(limit: 100)
        )
    }

    func exportReport(format: ReportFormat, to url: URL) {
        guard !isExportingReport else { return }
        isExportingReport = true
        let baseInput = makeReportInput()

        Task.detached(priority: .userInitiated) { [weak self] in
            var input = baseInput
            if input.hardware == nil { input.hardware = HardwareDiagnostics().report() }
            if input.securityChecks.isEmpty { input.securityChecks = SecurityAuditor().run() }
            if input.developerEnvironment == nil { input.developerEnvironment = DeveloperEnvironment.collect() }
            let document = ReportBuilder.build(input, now: Date())
            let outcome: (error: String?, bytes: Int)
            if let data = ReportExporter.data(for: document, format: format) {
                do {
                    try data.write(to: url, options: .atomic)
                    outcome = (nil, data.count)
                } catch {
                    outcome = (L("Rapor yazılamadı: \(error.localizedDescription)", "Could not write the report: \(error.localizedDescription)"), 0)
                }
            } else {
                outcome = (L("Rapor oluşturulamadı.", "Could not create the report."), 0)
            }
            AuditLog().append(AuditRecord(
                operation: "report.export",
                detail: "\(format.rawValue.uppercased()) · \(url.lastPathComponent)",
                success: outcome.error == nil,
                bytes: outcome.error == nil ? Int64(outcome.bytes) : nil
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isExportingReport = false
                self.refreshAuditLog()
                if let errorMessage = outcome.error {
                    self.operationMessage = errorMessage
                } else {
                    self.operationMessage = L("Rapor kaydedildi: \(url.path) (\(ByteFormatter.string(Int64(outcome.bytes))))", "Report saved: \(url.path) (\(ByteFormatter.string(Int64(outcome.bytes))))")
                }
                self.showOperationMessage = true
            }
        }
    }

    /// Builds a compact Markdown bug report (with static, port and cache data) and copies it to the clipboard.
    func copyBugReport() {
        let baseInput = makeReportInput()
        Task.detached(priority: .userInitiated) { [weak self] in
            var input = baseInput
            if input.hardware == nil { input.hardware = HardwareDiagnostics().report() }
            if input.securityChecks.isEmpty { input.securityChecks = SecurityAuditor().run() }
            if input.developerEnvironment == nil { input.developerEnvironment = DeveloperEnvironment.collect() }
            let document = ReportBuilder.build(input, now: Date())
            let markdown = BugReportFormatter.markdown(for: document)
            AuditLog().append(AuditRecord(
                operation: "report.copy_bug_report",
                detail: "Markdown bug report summary copied to clipboard",
                success: true,
                bytes: Int64(markdown.utf8.count)
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(markdown, forType: .string)
                self.refreshAuditLog()
                self.operationMessage = L("Hata raporu özeti panoya kopyalandı (\(ByteFormatter.string(Int64(markdown.utf8.count)))).", "Bug report summary copied to the clipboard (\(ByteFormatter.string(Int64(markdown.utf8.count)))).")
                self.showOperationMessage = true
            }
        }
    }

    // MARK: - Yinelenen dosyalar

    var duplicateSelectedFiles: [DuplicateFile] {
        guard let result = duplicateResult else { return [] }
        return result.allGroups.flatMap(\.files).filter {
            duplicateSelectedPaths.contains($0.path) && !$0.isHardLinkCopy
        }
    }

    var duplicateSelectedBytes: Int64 {
        duplicateSelectedFiles.reduce(Int64(0)) { $0 + max($1.allocatedBytes, 0) }
    }

    var duplicateGroupsFullySelectedCount: Int {
        guard let result = duplicateResult else { return 0 }
        return result.allGroups.filter { group in
            let selectable = group.files.filter { !$0.isHardLinkCopy }
            return !selectable.isEmpty && selectable.allSatisfy { duplicateSelectedPaths.contains($0.path) }
        }.count
    }

    var duplicateConfirmationMessage: String {
        let files = duplicateSelectedFiles
        let useQuarantine = AppSettings.shared.quarantineDuplicates
        let destination = useQuarantine
            ? L("MacSuite Karantinası", "MacSuite Quarantine")
            : L("Çöp Kutusu", "Trash")
        var lines: [String] = []
        lines.append(L(
            "\(files.count) dosya \(destination)'na taşınacak (üst sınır \(ByteFormatter.string(duplicateSelectedBytes))).",
            "\(files.count) file(s) will be moved to \(destination) (upper bound \(ByteFormatter.string(duplicateSelectedBytes)))."
        ))
        if duplicateGroupsFullySelectedCount > 0 {
            lines.append(L(
                "DİKKAT: \(duplicateGroupsFullySelectedCount) grupta tüm kopyalar seçildi; o içerikten hiç kopya kalmayacak.",
                "WARNING: all copies are selected in \(duplicateGroupsFullySelectedCount) group(s); no copy of that content will remain."
            ))
        }
        if useQuarantine {
            lines.append(L(
                "Dosyalar geri yüklenebilir Karantina'ya taşınır; kalıcı silinene kadar diskte yer kaplarlar. APFS klonlarında gerçek kazanım üst sınırdan düşük olabilir.",
                "Files move to recoverable Quarantine and still use disk space until permanently deleted. APFS clones may reduce actual reclaim below the upper bound."
            ))
        } else {
            lines.append(L(
                "Öğeler Çöp Kutusu'na taşınır; alanın açılması için Çöp Kutusu boşaltılmalıdır. APFS klonlarında gerçek kazanım üst sınırdan düşük olabilir.",
                "Files move to the Trash; empty it to reclaim space. APFS clones may reduce actual reclaim below the upper bound."
            ))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Yinelenen tarama kökleri

    func addDuplicateRoot(_ url: URL) {
        let standardized = url.standardizedFileURL
        if !duplicateRoots.contains(where: { $0.standardizedFileURL.path == standardized.path }) {
            duplicateRoots.append(standardized)
        }
        if duplicateRoot == nil { duplicateRoot = standardized }
    }

    func removeDuplicateRoot(_ url: URL) {
        let target = url.standardizedFileURL.path
        duplicateRoots.removeAll { $0.standardizedFileURL.path == target }
        if duplicateRoot?.standardizedFileURL.path == target {
            duplicateRoot = duplicateRoots.first
        }
    }

    func clearDuplicateRoots() {
        duplicateRoots.removeAll()
        duplicateRoot = nil
    }

    func toggleDuplicateRoot(_ url: URL) {
        let target = url.standardizedFileURL.path
        if duplicateRoots.contains(where: { $0.standardizedFileURL.path == target }) {
            removeDuplicateRoot(url)
        } else {
            addDuplicateRoot(url)
        }
    }

    func isDuplicateRootSelected(_ url: URL) -> Bool {
        let target = url.standardizedFileURL.path
        return duplicateRoots.contains { $0.standardizedFileURL.path == target }
    }

    func startDuplicateScan(root: URL? = nil) {
        if let root {
            let standardized = root.standardizedFileURL
            duplicateRoot = standardized
            duplicateRoots = [standardized]
        } else if duplicateRoots.isEmpty, let fallback = duplicateRoot {
            duplicateRoots = [fallback]
        }
        let targets = duplicateRoots
        guard !targets.isEmpty else {
            operationMessage = L("Önce taranacak en az bir klasör seç.", "Choose at least one folder to scan first.")
            showOperationMessage = true
            return
        }
        duplicateTask?.cancel()
        isScanningDuplicates = true
        duplicateProgress = DuplicateScanProgress(phase: L("Hazırlanıyor", "Preparing"), processed: 0, total: 0)
        duplicateSelectedPaths = []

        let options = DuplicateScanOptions(minimumFileSize: duplicateMinimumSize, similarityThreshold: duplicateSimilarityThreshold)
        let finder = DuplicateFinder()
        let progressHandler: @Sendable (DuplicateScanProgress) -> Void = { [weak self] progress in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isScanningDuplicates else { return }
                self.duplicateProgress = progress
            }
        }
        duplicateTask = Task.detached(priority: .userInitiated) { [weak self] in
            let result = finder.scan(
                roots: targets,
                options: options,
                progress: progressHandler,
                isCancelled: { Task.isCancelled }
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isScanningDuplicates = false
                self.duplicateProgress = nil
                if !result.isCancelled {
                    self.duplicateResult = result
                    self.duplicateSelectedPaths = []
                }
                self.duplicateTask = nil
            }
        }
    }

    func cancelDuplicateScan() {
        guard isScanningDuplicates else { return }
        duplicateTask?.cancel()
        if let progress = duplicateProgress {
            duplicateProgress = DuplicateScanProgress(phase: L("İptal ediliyor…", "Cancelling…"), processed: progress.processed, total: progress.total)
        }
    }

    func isDuplicateSelected(_ file: DuplicateFile) -> Bool {
        duplicateSelectedPaths.contains(file.path)
    }

    func toggleDuplicateSelection(_ file: DuplicateFile) {
        guard !file.isHardLinkCopy else { return }
        if duplicateSelectedPaths.contains(file.path) {
            duplicateSelectedPaths.remove(file.path)
        } else {
            duplicateSelectedPaths.insert(file.path)
        }
    }

    func selectRecommendedDuplicates() {
        guard let result = duplicateResult else { return }
        var selected = Set<String>()
        for group in result.allGroups {
            let copies = group.files.filter { !$0.isHardLinkCopy }
            for file in copies.dropFirst() {
                selected.insert(file.path)
            }
        }
        duplicateSelectedPaths = selected
    }

    func clearDuplicateSelection() {
        duplicateSelectedPaths.removeAll()
    }

    func requestDuplicateRemoval() {
        guard !duplicateSelectedFiles.isEmpty else { return }
        showDuplicateConfirmation = true
    }

    func performDuplicateRemoval() {
        let files = duplicateSelectedFiles
        guard !files.isEmpty else { return }
        showDuplicateConfirmation = false
        let useQuarantine = AppSettings.shared.quarantineDuplicates

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome: DuplicateRemovalOutcome
            if useQuarantine {
                outcome = DuplicateTrasher().moveToQuarantine(files)
            } else {
                outcome = DuplicateTrasher().moveToTrash(files)
            }
            AuditLog().append(AuditRecord(
                operation: useQuarantine ? "duplicates.quarantine" : "duplicates.trash",
                detail: useQuarantine
                    ? "\(outcome.movedPaths.count) dosya Karantina'ya taşındı"
                    : "\(outcome.movedPaths.count) dosya Çöp Kutusu'na taşındı",
                success: outcome.failures.isEmpty,
                bytes: outcome.movedBytes
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.lastDuplicateRemoval = outcome
                self.lastDuplicateUsedQuarantine = useQuarantine
                self.showDuplicateSummary = true
                if useQuarantine { self.refreshQuarantine() }
                if !outcome.failures.isEmpty {
                    self.operationMessage = outcome.failures
                        .map { "\(($0.path as NSString).lastPathComponent): \($0.message)" }
                        .joined(separator: "\n")
                    self.showOperationMessage = true
                }
                if let old = self.duplicateResult {
                    let moved = Set(outcome.movedPaths)
                    let remainingGroups: [DuplicateGroup] = old.allGroups.compactMap { group in
                        let remaining = group.files.filter { !moved.contains($0.path) }
                        let normalCount = remaining.filter { !$0.isHardLinkCopy }.count
                        guard normalCount >= 2 else { return nil }
                        return DuplicateGroup(
                            id: group.id,
                            sha256: group.sha256,
                            files: remaining,
                            kind: group.kind,
                            similarityBits: group.similarityBits
                        )
                    }
                    self.duplicateResult = DuplicateScanResult(
                        generatedAt: Date(),
                        roots: old.roots,
                        filesScanned: old.filesScanned,
                        candidateFiles: old.candidateFiles,
                        bytesHashed: old.bytesHashed,
                        groups: remainingGroups.filter { !$0.isSimilar },
                        isCancelled: false,
                        similarGroups: remainingGroups.filter(\.isSimilar)
                    )
                    self.duplicateSelectedPaths = self.duplicateSelectedPaths.subtracting(moved)
                }
            }
        }
    }

    // MARK: - Uygulama kaldırıcı

    func loadApps(force: Bool = false) {
        guard !isLoadingApps else { return }
        if !installedApps.isEmpty && !force { return }
        isLoadingApps = true

        Task.detached(priority: .userInitiated) { [weak self] in
            let apps = AppUninstaller().installedApps()
            await MainActor.run { [weak self] in
                self?.installedApps = apps
                self?.isLoadingApps = false
            }
        }
    }

    func loadUninstallDetails(for app: InstalledApp) {
        guard uninstallDetailApp?.id != app.id || uninstallDetailPlan == nil else { return }
        uninstallDetailApp = app
        uninstallDetailPlan = nil
        isLoadingUninstallDetail = true
        Task.detached(priority: .userInitiated) { [weak self] in
            let plan = AppUninstaller().plan(for: app)
            await MainActor.run { [weak self] in
                guard let self, self.uninstallDetailApp?.id == app.id else { return }
                self.uninstallDetailPlan = plan
                self.isLoadingUninstallDetail = false
            }
        }
    }

    func clearUninstallDetail() {
        uninstallDetailApp = nil
        uninstallDetailPlan = nil
        isLoadingUninstallDetail = false
    }

    func requestUninstall(_ app: InstalledApp) {
        guard !app.isSystem else {
            operationMessage = L("Sistem uygulamaları kaldırılamaz: \(app.name)", "System applications cannot be uninstalled: \(app.name)")
            showOperationMessage = true
            return
        }
        uninstallPlan = AppUninstaller().plan(for: app)
        showUninstallConfirmation = true
    }

    func performUninstall() {
        guard let plan = uninstallPlan else { return }
        showUninstallConfirmation = false
        let useQuarantine = AppSettings.shared.quarantineUninstalls

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome: Result<UninstallResult, Error>
            do {
                let uninstaller = AppUninstaller()
                if useQuarantine {
                    outcome = .success(try uninstaller.uninstallToQuarantine(plan: plan))
                } else {
                    outcome = .success(try uninstaller.uninstall(plan: plan))
                }
            } catch {
                outcome = .failure(error)
            }

            switch outcome {
            case .success(let value):
                AuditLog().append(AuditRecord(
                    operation: "app.uninstall",
                    detail: "\(plan.app.name) (\(plan.app.bundleID ?? "-"))\(useQuarantine ? " → Karantina" : "")",
                    success: value.succeeded,
                    bytes: value.movedBytes
                ))
            case .failure(let error):
                AuditLog().append(AuditRecord(
                    operation: "app.uninstall",
                    detail: "\(plan.app.name): \(error.localizedDescription)",
                    success: false
                ))
            }

            await MainActor.run { [weak self] in
                guard let self else { return }
                switch outcome {
                case .success(let value):
                    self.lastUninstallResult = value
                    self.showUninstallSummary = true
                    self.installedApps.removeAll { $0.id == plan.app.id }
                    self.uninstallPlan = nil
                    if useQuarantine { self.refreshQuarantine() }
                case .failure(let error):
                    self.operationMessage = error.localizedDescription
                    self.showOperationMessage = true
                    self.uninstallPlan = nil
                }
            }
        }
    }
}
