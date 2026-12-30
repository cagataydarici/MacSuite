import AppKit
import SwiftUI
import MacSuiteCore

struct UninstallerView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    private var destinationTitle: String {
        settings.quarantineUninstalls ? L("Karantina", "Quarantine") : L("Çöp Kutusu", "Trash")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                controls
                listCard
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .task { model.loadApps() }
        .alert(L("Uygulama kaldırılsın mı?", "Uninstall application?"), isPresented: $model.showUninstallConfirmation, presenting: model.uninstallPlan) { _ in
            Button(L("Vazgeç", "Cancel"), role: .cancel) {
                model.uninstallPlan = nil
            }
            Button(L("Kaldır", "Uninstall"), role: settings.quarantineUninstalls ? nil : .destructive) {
                model.performUninstall()
            }
        } message: { _ in
            Text(model.uninstallConfirmationMessage)
        }
        .sheet(isPresented: $model.showUninstallSummary) {
            UninstallSummaryView()
                .environmentObject(model)
                .environmentObject(settings)
        }
    }

    private var header: some View {
        PageHeader(
            title: L("Uygulamalar", "Apps"),
            subtitle: L("\(model.installedApps.count) uygulama · sistem uygulamaları korunur · artıklar \(destinationTitle)'na taşınır", "\(model.installedApps.count) apps · system apps protected · leftovers move to \(destinationTitle)"),
            systemImage: "square.stack.3d.up.fill",
            colors: BrandPalette.violetBlue
        ) {
            Button {
                model.loadApps(force: true)
            } label: {
                if model.isLoadingApps {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Taranıyor…")
                    }
                } else {
                    Label("Yeniden Tara", systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.violetBlue))
            .disabled(model.isLoadingApps)
            .opacity(model.isLoadingApps ? 0.6 : 1)
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Uygulama veya bundle ID ara…", text: $model.appSearchText)
                    .textFieldStyle(.plain)
                if !model.appSearchText.isEmpty {
                    Button {
                        model.appSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            Toggle("Sistem uygulamalarını göster", isOn: $model.showSystemApps)
                .toggleStyle(.checkbox)
                .font(.caption)
        }
    }

    private var listCard: some View {
        VStack(spacing: 0) {
            if model.isLoadingApps && model.installedApps.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Uygulamalar ve boyutları hesaplanıyor…")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 50)
            } else if model.filteredApps.isEmpty {
                Text(model.installedApps.isEmpty ? "Uygulama bulunamadı." : "Aramanla eşleşen uygulama yok.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                ForEach(model.filteredApps) { app in
                    AppRow(app: app)
                    if app.id != model.filteredApps.last?.id {
                        Divider().padding(.leading, 62)
                    }
                }
            }
        }
        .glassCard()
    }
}

struct AppRow: View {
    @EnvironmentObject private var model: AppModel
    let app: InstalledApp

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                .resizable()
                .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(app.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    if let version = app.version {
                        Text("v\(version)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if app.isSystem {
                        Badge(text: "Sistem", systemImage: "lock.fill", tint: .secondary)
                    }
                }
                Text("\(app.bundleID ?? "bundle ID yok") · \(app.displayPath)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Text(ByteFormatter.string(app.bytes))
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(.secondary)

            if app.isSystem {
                Image(systemName: "shield.fill")
                    .foregroundStyle(.secondary)
                    .help("Sistem uygulamaları kaldırılamaz")
                    .frame(width: 84, alignment: .trailing)
            } else {
                Button(L("Kaldır…", "Uninstall…")) {
                    model.requestUninstall(app)
                }
                .buttonStyle(.glass)
                .frame(width: 96, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }
}

struct UninstallSummaryView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var usedQuarantine: Bool { settings.quarantineUninstalls }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(
                    systemName: result?.succeeded == true ? (usedQuarantine ? "archivebox.fill" : "checkmark.seal.fill") : "exclamationmark.triangle.fill",
                    colors: result?.succeeded == true ? (usedQuarantine ? [BrandPalette.teal, BrandPalette.violet] : BrandPalette.green) : BrandPalette.sunset,
                    size: 44
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Kaldırma Tamamlandı", "Uninstall Complete"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    if let result {
                        Text(usedQuarantine
                             ? L("\(result.appName) · \(result.movedPaths.count) öğe Karantina'ya taşındı (\(ByteFormatter.string(result.movedBytes)))", "\(result.appName) · \(result.movedPaths.count) item(s) moved to Quarantine (\(ByteFormatter.string(result.movedBytes)))")
                             : L("\(result.appName) · \(result.movedPaths.count) öğe Çöp Kutusu'na taşındı (\(ByteFormatter.string(result.movedBytes)))", "\(result.appName) · \(result.movedPaths.count) item(s) moved to Trash (\(ByteFormatter.string(result.movedBytes)))"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if let result = model.lastUninstallResult {
                if !result.failures.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Başarısız işlemler", "Failed items"))
                            .font(.caption.weight(.semibold))
                        ForEach(result.failures, id: \.self) { failure in
                            Text("\(failure.path): \(failure.message)")
                                .font(.caption2)
                                .foregroundStyle(Palette.danger)
                                .lineLimit(2)
                        }
                    }
                }
                Text(usedQuarantine
                     ? L("Öğeler geri yüklenebilir Karantina arşivine taşındı; kalıcı silinene kadar diskte yer kaplar. Karantina sayfasından geri yükleyebilir veya kalıcı silebilirsin.", "Items moved to the recoverable Quarantine archive; they still use disk space until permanently deleted. Restore or permanently delete them from the Quarantine page.")
                     : L("Öğeler Çöp Kutusu'na taşındı; alanın açılması için Çöp Kutusu'nu boşaltabilirsin.", "Items moved to the Trash; empty the Trash to reclaim space."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                if usedQuarantine {
                    Button {
                        dismiss()
                        model.section = .quarantine
                    } label: {
                        Label(L("Karantinayı Aç", "Open Quarantine"), systemImage: "archivebox")
                    }
                    .buttonStyle(GlassButtonStyle(tint: BrandPalette.teal))
                }
                Spacer()
                Button(L("Kapat", "Close")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(GradientButtonStyle())
            }
        }
        .padding(24)
        .frame(width: 560)
        .background { AppBackdrop() }
    }

    private var result: UninstallResult? { model.lastUninstallResult }
}
