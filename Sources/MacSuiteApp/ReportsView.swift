import AppKit
import SwiftUI
import MacSuiteCore

struct ReportsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                sectionsCard
                exportCard
                privacyNote
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear {
            model.loadHardware()
            model.refreshSecurity()
            model.refreshAuditLog()
            model.refreshHistory()
        }
    }

    // MARK: - Başlık

    private var header: some View {
        PageHeader(
            title: L("Raporlar", "Reports"),
            subtitle: L("Sistem durumu, donanım, güvenlik, depolama, başlangıç, temizlik ve denetim kayıtlarını tek dosyada dışa aktar.", "Export system health, hardware, security, storage, startup, cleanup and audit records in one file."),
            systemImage: "square.and.arrow.up",
            colors: BrandPalette.violetBlue
        )
    }

    // MARK: - Bölüm özeti

    private var sectionsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(L("Rapora Dahil Edilecekler", "Included in Report"), systemImage: "doc.text")
                .font(.headline)
                .padding(.bottom, 8)

            sectionRow(
                icon: "desktopcomputer", tint: BrandPalette.indigo,
                title: L("Sistem", "System"),
                detail: "\(model.snapshot?.info.hardwareModel ?? "—") · macOS \(model.snapshot?.info.macOSVersion ?? "—") · \(model.snapshot?.info.architecture ?? "—")",
                ready: true
            )
            Divider()
            sectionRow(
                icon: "cpu", tint: BrandPalette.teal,
                title: L("Anlık Metrikler", "Live Metrics"),
                detail: model.snapshot.map { snapshot in
                    L("CPU \(String(format: "%.0f%%", snapshot.cpu.total)) · Bellek \(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes)) · Disk boş \(ByteFormatter.string(snapshot.disk.freeBytes))", "CPU \(String(format: "%.0f%%", snapshot.cpu.total)) · Memory \(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes)) · Disk free \(ByteFormatter.string(snapshot.disk.freeBytes))")
                } ?? L("Henüz ölçüm yok", "No measurements yet"),
                ready: model.snapshot != nil
            )
            Divider()
            sectionRow(
                icon: "heart.text.square", tint: BrandPalette.success,
                title: L("Sistem Sağlığı", "System Health"),
                detail: model.healthScore.map { L("\($0.score) / 100 · \($0.grade) · \($0.factors.count) etken", "\($0.score) / 100 · \($0.grade) · \($0.factors.count) factor(s)") } ?? L("Hesaplanıyor", "Calculating"),
                ready: model.healthScore != nil
            )
            Divider()
            sectionRow(
                icon: "display", tint: BrandPalette.pink,
                title: L("Donanım", "Hardware"),
                detail: model.hardwareReport.map { report in
                    L("GPU \(report.gpuName ?? "—") · Disk SMART \(report.disk.smartStatus ?? "—") · \(report.displays.count) ekran · \(report.sensors.count) sensör durumu", "GPU \(report.gpuName ?? "—") · Disk SMART \(report.disk.smartStatus ?? "—") · \(report.displays.count) display(s) · \(report.sensors.count) sensor reading(s)")
                } ?? L("Yükleniyor…", "Loading…"),
                ready: model.hardwareReport != nil
            )
            Divider()
            sectionRow(
                icon: "lock.shield", tint: BrandPalette.blue,
                title: L("Güvenlik", "Security"),
                detail: model.securityChecks.isEmpty
                    ? L("Denetim bekleniyor…", "Audit pending…")
                    : L("\(model.securityChecks.count) kontrol · \(model.securityWarningCount) uyarı", "\(model.securityChecks.count) check(s) · \(model.securityWarningCount) warning(s)"),
                ready: !model.securityChecks.isEmpty
            )
            Divider()
            sectionRow(
                icon: "internaldrive", tint: BrandPalette.amber,
                title: L("Depolama", "Storage"),
                detail: model.storageResult.map { result in
                    L("\(ByteFormatter.string(result.volumeFreeBytes)) boş · \(result.categories.count) kategori · \(result.largeFiles.count) büyük dosya", "\(ByteFormatter.string(result.volumeFreeBytes)) free · \(result.categories.count) categor(y/ies) · \(result.largeFiles.count) large file(s)")
                } ?? L("Henüz taranmadı — Depolama sayfasında tararsan rapora eklenir", "Not scanned yet — scan on the Storage page to include it"),
                ready: model.storageResult != nil
            )
            Divider()
            sectionRow(
                icon: "power", tint: BrandPalette.violet,
                title: L("Başlangıç Öğeleri", "Startup Items"),
                detail: model.startupResult.map { result in
                    L("\(result.items.count) öğe · \(result.enabledUserAgentCount) etkin kullanıcı ajanı · \(result.warningCount) uyarı", "\(result.items.count) item(s) · \(result.enabledUserAgentCount) enabled user agent(s) · \(result.warningCount) warning(s)")
                } ?? L("Henüz taranmadı — Başlangıç sayfasında tararsan rapora eklenir", "Not scanned yet — scan on the Startup page to include it"),
                ready: model.startupResult != nil
            )
            Divider()
            sectionRow(
                icon: "list.number", tint: BrandPalette.teal,
                title: L("En Yoğun İşlemler", "Top Processes"),
                detail: L("\(min(15, model.processes.count)) işlem (CPU'ya göre ilk 15)", "\(min(15, model.processes.count)) process(es) (top 15 by CPU)"),
                ready: !model.processes.isEmpty
            )
            Divider()
            sectionRow(
                icon: "hammer.fill", tint: BrandPalette.amber,
                title: L("Geliştirici Ortamı", "Developer Environment"),
                detail: L(
                    "Toolchain sürümleri, dinleyen portlar, geliştirici önbellekleri ve karantina özeti — dışa aktarırken toplanır",
                    "Toolchain versions, listening ports, developer caches and quarantine summary — collected at export"
                ),
                ready: true
            )
            Divider()
            sectionRow(
                icon: "clock.arrow.circlepath", tint: BrandPalette.success,
                title: L("Temizlik Geçmişi", "Cleanup History"),
                detail: L("\(model.history.count) kayıt", "\(model.history.count) record(s)"),
                ready: true
            )
            Divider()
            sectionRow(
                icon: "list.bullet.rectangle", tint: BrandPalette.indigo,
                title: L("Denetim Kaydı", "Audit Log"),
                detail: L("\(model.auditLogRecords.count) kayıt (kaldırma, sonlandırma, başlangıç, rapor vb.)", "\(model.auditLogRecords.count) record(s) (removal, termination, startup, reports, etc.)"),
                ready: true
            )
        }
        .padding(16)
        .glassCard()
    }

    private func sectionRow(icon: String, tint: Color, title: String, detail: String, ready: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            IconTile(systemName: icon, colors: [tint, tint.opacity(0.55)], size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Badge(
                text: ready ? L("Hazır", "Ready") : L("Atlanır", "Skipped"),
                systemImage: ready ? "checkmark.circle.fill" : "minus.circle.fill",
                tint: ready ? BrandPalette.success : .secondary
            )
        }
        .padding(.vertical, 8)
    }

    // MARK: - Dışa aktarma

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L("Dışa Aktar", "Export"), systemImage: "square.and.arrow.up")
                .font(.headline)
            Text(L("Rapor seçtiğin konuma tek dosya olarak kaydedilir. JSON diğer araçlarla işlenebilir, CSV tablolarda açılabilir, HTML tarayıcıda okunabilir.", "The report is saved as a single file where you choose. JSON can be processed by other tools, CSV opened in spreadsheets, HTML read in a browser."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                exportButton(L("JSON Dışa Aktar", "Export JSON"), format: .json, icon: "curlybraces", prominent: false)
                exportButton(L("CSV Dışa Aktar", "Export CSV"), format: .csv, icon: "tablecells", prominent: false)
                exportButton(L("HTML Raporu Dışa Aktar", "Export HTML Report"), format: .html, icon: "globe", prominent: true)
                Button {
                    model.copyBugReport()
                } label: {
                    Label(L("Hata Raporu Kopyala", "Copy Bug Report"), systemImage: "doc.on.clipboard")
                }
                .controlSize(.large)
                .buttonStyle(.bordered)
                .help(L("GitHub issue'ya yapıştırılacak kısa Markdown özeti panoya kopyalar (kullanıcı adı ve dosya yolları hariç)", "Copies a short Markdown summary to paste into a GitHub issue (no usernames or file paths)"))
                Spacer()
                if model.isExportingReport {
                    ProgressView()
                        .controlSize(.small)
                    Text(L("Hazırlanıyor…", "Preparing…"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    @ViewBuilder
    private func exportButton(_ title: String, format: ReportFormat, icon: String, prominent: Bool) -> some View {
        if prominent {
            Button {
                save(format)
            } label: {
                Label(title, systemImage: icon)
            }
            .buttonStyle(GradientButtonStyle())
            .disabled(model.isExportingReport)
            .opacity(model.isExportingReport ? 0.6 : 1)
        } else {
            Button {
                save(format)
            } label: {
                Label(title, systemImage: icon)
            }
            .controlSize(.large)
            .buttonStyle(.bordered)
            .disabled(model.isExportingReport)
        }
    }

    private func save(_ format: ReportFormat) {
        let panel = NSSavePanel()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        panel.nameFieldStringValue = "MacSuite-Rapor-\(formatter.string(from: Date())).\(format.fileExtension)"
        panel.canCreateDirectories = true
        panel.title = L("Raporu Kaydet", "Save Report")
        panel.prompt = L("Kaydet", "Save")
        if panel.runModal() == .OK, let url = panel.url {
            model.exportReport(format: format, to: url)
        }
    }

    private var privacyNote: some View {
        Label(
            L("Rapor tamamen yerel olarak üretilir; hiçbir veri ağa gönderilmez. Dosya kullanıcı adı, dosya yolları, çalışan işlem adları ve donanım bilgileri içerebilir; paylaşırken dikkat et.", "The report is generated entirely locally; no data is sent over the network. The file may contain user names, file paths, running process names and hardware information; share it with care."),
            systemImage: "lock.shield"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}
