import AppKit
import SwiftUI
import MacSuiteCore

struct UninstallerView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                controls
                listCard
            }
            .padding(24)
        }
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
        .task { model.loadApps() }
        .alert("Uygulama kaldırılsın mı?", isPresented: $model.showUninstallConfirmation, presenting: model.uninstallPlan) { _ in
            Button("Vazgeç", role: .cancel) {
                model.uninstallPlan = nil
            }
            Button("Kaldır", role: .destructive) {
                model.performUninstall()
            }
        } message: { _ in
            Text(model.uninstallConfirmationMessage)
        }
        .sheet(isPresented: $model.showUninstallSummary) {
            UninstallSummaryView()
                .environmentObject(model)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Uygulamalar")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("\(model.installedApps.count) uygulama · sistem uygulamaları korunur · artıklar Çöp Kutusu'na taşınır")
                    .foregroundStyle(.secondary)
            }
            Spacer()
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
            .controlSize(.large)
            .disabled(model.isLoadingApps)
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
                Button("Kaldır…") {
                    model.requestUninstall(app)
                }
                .controlSize(.small)
                .frame(width: 84, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }
}

struct UninstallSummaryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: result?.succeeded == true ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.title)
                    .foregroundStyle(result?.succeeded == true ? .green : .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Kaldırma Tamamlandı")
                        .font(.title3.weight(.bold))
                    if let result {
                        Text("\(result.appName) · \(result.movedPaths.count) öğe Çöp Kutusu'na taşındı (\(ByteFormatter.string(result.movedBytes)))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if let result = model.lastUninstallResult {
                if !result.failures.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Başarısız işlemler")
                            .font(.caption.weight(.semibold))
                        ForEach(result.failures, id: \.self) { failure in
                            Text("\(failure.path): \(failure.message)")
                                .font(.caption2)
                                .foregroundStyle(.red)
                                .lineLimit(2)
                        }
                    }
                }
                Text("Öğeler Çöp Kutusu'na taşındı; alanın açılması için Çöp Kutusu'nu boşaltabilirsin.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Kapat") { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 520)
    }

    private var result: UninstallResult? { model.lastUninstallResult }
}
