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

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Genel Bakış"
        case .processes: return "İşlemler"
        case .startup: return "Başlangıç"
        case .storage: return "Depolama"
        case .hardware: return "Donanım"
        case .security: return "Güvenlik"
        case .dashboard: return "Temizlik"
        case .cache: return "Önbellek"
        case .logs: return "Loglar"
        case .developer: return "Geliştirici"
        case .trash: return "Çöp Kutusu"
        case .quarantine: return "Karantina"
        case .uninstaller: return "Uygulamalar"
        case .duplicates: return "Yinelenenler"
        case .history: return "Geçmiş"
        case .reports: return "Raporlar"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: return "gauge"
        case .processes: return "cpu"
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

    // MARK: - Canlı izleme

    @Published var snapshot: SystemSnapshot?
    @Published var liveHistory: [MetricPoint] = []
    @Published var persistedHistory: [MetricPoint] = []
    @Published var chartWindow: ChartWindow = .minute1
    @Published var processes: [RunningProcess] = []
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

    // MARK: - Uygulama kaldırıcı

    @Published var installedApps: [InstalledApp] = []
    @Published var isLoadingApps = false
    @Published var appSearchText = ""
    @Published var showSystemApps = false
    @Published var uninstallPlan: AppUninstallPlan?
    @Published var showUninstallConfirmation = false
    @Published var showUninstallSummary = false
    @Published var lastUninstallResult: UninstallResult?

    // MARK: - Yinelenen dosyalar

    @Published var duplicateRoot: URL?
    @Published var duplicateMinimumSize: Int64 = 1_048_576
    @Published var duplicateResult: DuplicateScanResult?
    @Published var isScanningDuplicates = false
    @Published var duplicateProgress: DuplicateScanProgress?
    @Published var duplicateSelectedPaths: Set<String> = []
    @Published var showDuplicateConfirmation = false
    @Published var showDuplicateSummary = false
    @Published var lastDuplicateRemoval: DuplicateRemovalOutcome?

    // MARK: - Karantina (geri yüklenebilir arşiv)

    @Published var quarantineEntries: [QuarantineEntry] = []
    @Published var isQuarantineBusy = false
    @Published var quarantineEntryToPurge: QuarantineEntry?
    @Published var showQuarantinePurgeConfirmation = false
    @Published var showQuarantinePurgeAllConfirmation = false

    // MARK: - Raporlar

    @Published var auditLogRecords: [AuditRecord] = []
    @Published var isExportingReport = false

    // MARK: - Genel

    @Published var operationMessage: String?
    @Published var showOperationMessage = false

    private var monitorTask: Task<Void, Never>?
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
        case .dashboard, .history, .reports, .overview, .processes, .startup, .storage, .hardware, .security, .uninstaller, .duplicates, .quarantine:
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
            lines.append("\(movableItems.count) öğe MacSuite Karantinası'na taşınacak (\(ByteFormatter.string(bytes))).")
        }
        if !trashItems.isEmpty {
            let bytes = trashItems.reduce(Int64(0)) { $0 + $1.byteSize }
            lines.append("DİKKAT: Çöp Kutusu'ndaki \(trashItems.count) öğe KALICI olarak silinecek (\(ByteFormatter.string(bytes))).")
        }
        lines.append("Karantina'ya taşınan öğeler geri yüklenebilir; kalıcı silinene kadar diskte yer kaplamaya devam eder.")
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
        return installedApps.filter { app in
            if !showSystemApps && app.isSystem { return false }
            if query.isEmpty { return true }
            return app.name.lowercased().contains(query)
                || (app.bundleID ?? "").lowercased().contains(query)
                || app.path.lowercased().contains(query)
        }
    }

    var securityWarningCount: Int {
        securityChecks.filter { $0.status == .warning }.count
    }

    var uninstallConfirmationMessage: String {
        guard let plan = uninstallPlan else { return "" }
        let leftoverBytes = plan.leftovers.reduce(Int64(0)) { $0 + $1.bytes }
        var lines: [String] = []
        lines.append("\(plan.app.name) (\(plan.app.displayPath), \(ByteFormatter.string(plan.app.bytes))) ve \(plan.leftovers.count) ilişkili artık dosya (\(ByteFormatter.string(leftoverBytes))) Çöp Kutusu'na taşınacak.")
        if !plan.leftovers.isEmpty {
            let kinds = plan.leftovers.prefix(5).map { "\($0.kind)" }.joined(separator: ", ")
            lines.append("Artıklar: \(kinds)\(plan.leftovers.count > 5 ? "…" : "")")
        }
        lines.append("Toplam geri kazanım: \(ByteFormatter.string(plan.totalBytes)).")
        if plan.app.bundleID == nil {
            lines.append("Not: Uygulamanın bundle ID'si okunamadı; yalnızca uygulama paketi ve isim eşleşmeli artıklar bulunabildi.")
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
        scan()
        // QA / otomasyon: MACSUITE_DUPLICATES_ROOT=<klasör> ile açılışta yinelenen taraması başlatılır.
        if let duplicatePath = ProcessInfo.processInfo.environment["MACSUITE_DUPLICATES_ROOT"], !duplicatePath.isEmpty {
            duplicateRoot = URL(fileURLWithPath: duplicatePath, isDirectory: true)
            startDuplicateScan()
        }
        // QA / otomasyon: MACSUITE_EXPORT_REPORT=<dosya.html|json|csv> açılışta raporu dışa aktarır.
        if let exportPath = ProcessInfo.processInfo.environment["MACSUITE_EXPORT_REPORT"], !exportPath.isEmpty {
            let url = URL(fileURLWithPath: exportPath)
            let format = ReportFormat(rawValue: url.pathExtension.lowercased()) ?? .html
            exportReport(format: format, to: url)
        }
    }

    private func startMonitoring() {
        guard monitorTask == nil else { return }
        monitorTask = Task.detached(priority: .utility) { [weak self] in
            let monitor = SystemMonitor()
            let processManager = ProcessManager()
            let store = MetricsHistoryStore()
            while !Task.isCancelled {
                let now = Date()
                let snapshot = monitor.sample(now: now)
                let procs = processManager.sample(now: now)
                await MainActor.run { [weak self] in
                    self?.ingest(snapshot: snapshot, processes: procs, now: now, store: store)
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    private func ingest(snapshot: SystemSnapshot, processes: [RunningProcess], now: Date, store: MetricsHistoryStore) {
        self.snapshot = snapshot
        self.processes = processes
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
            store.appendMinuteSample(average)
            minuteCPU.removeAll()
            minuteDownload.removeAll()
            minuteUpload.removeAll()
            minuteMemorySum = 0
        }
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

        Task.detached(priority: .userInitiated) { [weak self] in
            let newReport = SystemScanner(home: home).scan()
            await MainActor.run { [weak self] in
                guard let self else { return }
                let validIDs = Set(newReport.items.map(\.id))
                self.report = newReport
                self.selectedIDs = self.selectedIDs.intersection(validIDs)
                self.isScanning = false
                self.hasScanned = true
                self.refreshHistory()
            }
        }
    }

    func refreshHistory() {
        history = HistoryStore().load(limit: 100)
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
                self.showCleanSummary = true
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
        return "\(entry.name) (\(ByteFormatter.string(entry.byteSize))) karantinadan KALICI olarak silinecek. Bu işlem geri alınamaz ve öğe orijinal konumuna döndürülemez.\n\nOrijinal konum: \(entry.originalPath)"
    }

    var quarantinePurgeAllMessage: String {
        guard !quarantineEntries.isEmpty else { return "" }
        return "Karantinadaki \(quarantineEntries.count) öğe (\(ByteFormatter.string(quarantineTotalBytes))) KALICI olarak silinecek. Bu işlem geri alınamaz."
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
                    self.operationMessage = "Geri yüklendi: \(restored.displayOriginalPath)"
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
                    self.operationMessage = "Kalıcı olarak silindi: \(entry.name) (\(ByteFormatter.string(freed)))"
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
                self.operationMessage = "\(outcome.removedCount) öğe kalıcı silindi (\(ByteFormatter.string(outcome.freedBytes)) boşaltıldı)."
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

        Task.detached(priority: .userInitiated) { [weak self] in
            let result = StorageAnalyzer().scan()
            await MainActor.run { [weak self] in
                self?.storageResult = result
                self?.isScanningStorage = false
            }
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
            return "\(request.item.name) yeniden etkinleştirilecek: plist dosyası ~/Library/LaunchAgents klasörüne geri taşınır ve launchctl bootstrap çalıştırılır."
        }
        return "\(request.item.name) devre dışı bırakılacak: launchctl bootout ile durdurulur ve plist dosyası ~/Library/Application Support/MacSuite/DisabledLaunchAgents klasörüne taşınır. Bu işlem geri alınabilir."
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
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "0.4.2"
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
            let document = ReportBuilder.build(input, now: Date())
            let outcome: (error: String?, bytes: Int)
            if let data = ReportExporter.data(for: document, format: format) {
                do {
                    try data.write(to: url, options: .atomic)
                    outcome = (nil, data.count)
                } catch {
                    outcome = ("Rapor yazılamadı: \(error.localizedDescription)", 0)
                }
            } else {
                outcome = ("Rapor oluşturulamadı.", 0)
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
                    self.operationMessage = "Rapor kaydedildi: \(url.path) (\(ByteFormatter.string(Int64(outcome.bytes))))"
                }
                self.showOperationMessage = true
            }
        }
    }

    // MARK: - Yinelenen dosyalar

    var duplicateSelectedFiles: [DuplicateFile] {
        guard let result = duplicateResult else { return [] }
        return result.groups.flatMap(\.files).filter {
            duplicateSelectedPaths.contains($0.path) && !$0.isHardLinkCopy
        }
    }

    var duplicateSelectedBytes: Int64 {
        duplicateSelectedFiles.reduce(Int64(0)) { $0 + max($1.allocatedBytes, 0) }
    }

    var duplicateGroupsFullySelectedCount: Int {
        guard let result = duplicateResult else { return 0 }
        return result.groups.filter { group in
            let selectable = group.files.filter { !$0.isHardLinkCopy }
            return !selectable.isEmpty && selectable.allSatisfy { duplicateSelectedPaths.contains($0.path) }
        }.count
    }

    var duplicateConfirmationMessage: String {
        let files = duplicateSelectedFiles
        var lines: [String] = []
        lines.append("\(files.count) yinelenen dosya Çöp Kutusu'na taşınacak (üst sınır \(ByteFormatter.string(duplicateSelectedBytes))).")
        if duplicateGroupsFullySelectedCount > 0 {
            lines.append("DİKKAT: \(duplicateGroupsFullySelectedCount) grupta tüm kopyalar seçildi; o içerikten hiç kopya kalmayacak.")
        }
        lines.append("Öğeler Çöp Kutusu'na taşınır; alanın açılması için Çöp Kutusu boşaltılmalıdır. APFS klonlarında gerçek kazanım üst sınırdan düşük olabilir.")
        return lines.joined(separator: "\n")
    }

    func startDuplicateScan(root: URL? = nil) {
        if let root { duplicateRoot = root }
        guard let target = duplicateRoot else {
            operationMessage = "Önce taranacak bir klasör seç."
            showOperationMessage = true
            return
        }
        duplicateTask?.cancel()
        isScanningDuplicates = true
        duplicateProgress = DuplicateScanProgress(phase: "Hazırlanıyor", processed: 0, total: 0)
        duplicateSelectedPaths = []

        let options = DuplicateScanOptions(minimumFileSize: duplicateMinimumSize)
        let finder = DuplicateFinder()
        let progressHandler: @Sendable (DuplicateScanProgress) -> Void = { [weak self] progress in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isScanningDuplicates else { return }
                self.duplicateProgress = progress
            }
        }
        duplicateTask = Task.detached(priority: .userInitiated) { [weak self] in
            let result = finder.scan(
                roots: [target],
                options: options,
                progress: progressHandler,
                isCancelled: { Task.isCancelled }
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                if self.duplicateRoot == target {
                    self.isScanningDuplicates = false
                    self.duplicateProgress = nil
                    if !result.isCancelled {
                        self.duplicateResult = result
                        self.duplicateSelectedPaths = []
                    }
                }
                self.duplicateTask = nil
            }
        }
    }

    func cancelDuplicateScan() {
        guard isScanningDuplicates else { return }
        duplicateTask?.cancel()
        if let progress = duplicateProgress {
            duplicateProgress = DuplicateScanProgress(phase: "İptal ediliyor…", processed: progress.processed, total: progress.total)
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
        for group in result.groups {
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

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome = DuplicateTrasher().moveToTrash(files)
            AuditLog().append(AuditRecord(
                operation: "duplicates.trash",
                detail: "\(outcome.movedPaths.count) dosya Çöp Kutusu'na taşındı",
                success: outcome.failures.isEmpty,
                bytes: outcome.movedBytes
            ))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.lastDuplicateRemoval = outcome
                self.showDuplicateSummary = true
                if !outcome.failures.isEmpty {
                    self.operationMessage = outcome.failures
                        .map { "\(($0.path as NSString).lastPathComponent): \($0.message)" }
                        .joined(separator: "\n")
                    self.showOperationMessage = true
                }
                if let old = self.duplicateResult {
                    let moved = Set(outcome.movedPaths)
                    let remainingGroups: [DuplicateGroup] = old.groups.compactMap { group in
                        let remaining = group.files.filter { !moved.contains($0.path) }
                        let normalCount = remaining.filter { !$0.isHardLinkCopy }.count
                        guard normalCount >= 2 else { return nil }
                        return DuplicateGroup(id: group.id, sha256: group.sha256, files: remaining)
                    }
                    self.duplicateResult = DuplicateScanResult(
                        generatedAt: Date(),
                        roots: old.roots,
                        filesScanned: old.filesScanned,
                        candidateFiles: old.candidateFiles,
                        bytesHashed: old.bytesHashed,
                        groups: remainingGroups,
                        isCancelled: false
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

    func requestUninstall(_ app: InstalledApp) {
        guard !app.isSystem else {
            operationMessage = "Sistem uygulamaları kaldırılamaz: \(app.name)"
            showOperationMessage = true
            return
        }
        uninstallPlan = AppUninstaller().plan(for: app)
        showUninstallConfirmation = true
    }

    func performUninstall() {
        guard let plan = uninstallPlan else { return }
        showUninstallConfirmation = false

        Task.detached(priority: .userInitiated) { [weak self] in
            let outcome: Result<UninstallResult, Error>
            do {
                outcome = .success(try AppUninstaller().uninstall(plan: plan))
            } catch {
                outcome = .failure(error)
            }

            switch outcome {
            case .success(let value):
                AuditLog().append(AuditRecord(
                    operation: "app.uninstall",
                    detail: "\(plan.app.name) (\(plan.app.bundleID ?? "-"))",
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
                case .failure(let error):
                    self.operationMessage = error.localizedDescription
                    self.showOperationMessage = true
                    self.uninstallPlan = nil
                }
            }
        }
    }
}
