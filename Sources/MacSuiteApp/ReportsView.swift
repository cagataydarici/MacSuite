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
            Label("Rapora Dahil Edilecekler", systemImage: "doc.text")
                .font(.headline)
                .padding(.bottom, 8)

            sectionRow(
                icon: "desktopcomputer", tint: BrandPalette.indigo,
                title: "Sistem",
                detail: "\(model.snapshot?.info.hardwareModel ?? "—") · macOS \(model.snapshot?.info.macOSVersion ?? "—") · \(model.snapshot?.info.architecture ?? "—")",
                ready: true
            )
            Divider()
            sectionRow(
                icon: "cpu", tint: BrandPalette.teal,
                title: "Anlık Metrikler",
                detail: model.snapshot.map { snapshot in
                    "CPU \(String(format: "%.0f%%", snapshot.cpu.total)) · Bellek \(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes)) · Disk boş \(ByteFormatter.string(snapshot.disk.freeBytes))"
                } ?? "Henüz ölçüm yok",
                ready: model.snapshot != nil
            )
            Divider()
            sectionRow(
                icon: "heart.text.square", tint: BrandPalette.success,
                title: "Sistem Sağlığı",
                detail: model.healthScore.map { "\($0.score) / 100 · \($0.grade) · \($0.factors.count) etken" } ?? "Hesaplanıyor",
                ready: model.healthScore != nil
            )
            Divider()
            sectionRow(
                icon: "display", tint: BrandPalette.pink,
                title: "Donanım",
                detail: model.hardwareReport.map { report in
                    "GPU \(report.gpuName ?? "—") · Disk SMART \(report.disk.smartStatus ?? "—") · \(report.displays.count) ekran · \(report.sensors.count) sensör durumu"
                } ?? "Yükleniyor…",
                ready: model.hardwareReport != nil
            )
            Divider()
            sectionRow(
                icon: "lock.shield", tint: BrandPalette.blue,
                title: "Güvenlik",
                detail: model.securityChecks.isEmpty
                    ? "Denetim bekleniyor…"
                    : "\(model.securityChecks.count) kontrol · \(model.securityWarningCount) uyarı",
                ready: !model.securityChecks.isEmpty
            )
            Divider()
            sectionRow(
                icon: "internaldrive", tint: BrandPalette.amber,
                title: "Depolama",
                detail: model.storageResult.map { result in
                    "\(ByteFormatter.string(result.volumeFreeBytes)) boş · \(result.categories.count) kategori · \(result.largeFiles.count) büyük dosya"
                } ?? "Henüz taranmadı — Depolama sayfasında tararsan rapora eklenir",
                ready: model.storageResult != nil
            )
            Divider()
            sectionRow(
                icon: "power", tint: BrandPalette.violet,
                title: "Başlangıç Öğeleri",
                detail: model.startupResult.map { result in
                    "\(result.items.count) öğe · \(result.enabledUserAgentCount) etkin kullanıcı ajanı · \(result.warningCount) uyarı"
                } ?? "Henüz taranmadı — Başlangıç sayfasında tararsan rapora eklenir",
                ready: model.startupResult != nil
            )
            Divider()
            sectionRow(
                icon: "list.number", tint: BrandPalette.teal,
                title: "En Yoğun İşlemler",
                detail: "\(min(15, model.processes.count)) işlem (CPU'ya göre ilk 15)",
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
                title: "Temizlik Geçmişi",
                detail: "\(model.history.count) kayıt",
                ready: true
            )
            Divider()
            sectionRow(
                icon: "list.bullet.rectangle", tint: BrandPalette.indigo,
                title: "Denetim Kaydı",
                detail: "\(model.auditLogRecords.count) kayıt (kaldırma, sonlandırma, başlangıç, rapor vb.)",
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
                text: ready ? "Hazır" : "Atlanır",
                systemImage: ready ? "checkmark.circle.fill" : "minus.circle.fill",
                tint: ready ? BrandPalette.success : .secondary
            )
        }
        .padding(.vertical, 8)
    }

    // MARK: - Dışa aktarma

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Dışa Aktar", systemImage: "square.and.arrow.up")
                .font(.headline)
            Text("Rapor seçtiğin konuma tek dosya olarak kaydedilir. JSON diğer araçlarla işlenebilir, CSV tablolarda açılabilir, HTML tarayıcıda okunabilir.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                exportButton("JSON Dışa Aktar", format: .json, icon: "curlybraces", prominent: false)
                exportButton("CSV Dışa Aktar", format: .csv, icon: "tablecells", prominent: false)
                exportButton("HTML Raporu Dışa Aktar", format: .html, icon: "globe", prominent: true)
                Button {
                    model.copyBugReport()
                } label: {
                    Label("Hata Raporu Kopyala", systemImage: "doc.on.clipboard")
                }
                .controlSize(.large)
                .buttonStyle(.bordered)
                .help("GitHub issue'ya yapıştırılacak kısa Markdown özeti panoya kopyalar (kullanıcı adı ve dosya yolları hariç)")
                Spacer()
                if model.isExportingReport {
                    ProgressView()
                        .controlSize(.small)
                    Text("Hazırlanıyor…")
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
        panel.title = "Raporu Kaydet"
        panel.prompt = "Kaydet"
        if panel.runModal() == .OK, let url = panel.url {
            model.exportReport(format: format, to: url)
        }
    }

    private var privacyNote: some View {
        Label(
            "Rapor tamamen yerel olarak üretilir; hiçbir veri ağa gönderilmez. Dosya kullanıcı adı, dosya yolları, çalışan işlem adları ve donanım bilgileri içerebilir; paylaşırken dikkat et.",
            systemImage: "lock.shield"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}
