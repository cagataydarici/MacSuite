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
        .sheet(item: $model.uninstallDetailApp) { app in
            UninstallDetailSheet(app: app)
                .environmentObject(model)
                .environmentObject(settings)
        }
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
                        Text(L("Taranıyor…", "Scanning…"))
                    }
                } else {
                    Label(L("Yeniden Tara", "Rescan"), systemImage: "arrow.clockwise")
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
                TextField(L("Uygulama veya bundle ID ara…", "Search application or bundle ID…"), text: $model.appSearchText)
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

            GlassSegmentedControl(
                options: AppSortOrder.allCases.map { ($0.title, $0) },
                selection: $model.appSort,
                tint: BrandPalette.sunset
            )
            .help(L("Uygulamaları sırala", "Sort applications"))

            Toggle(L("Sistem uygulamalarını göster", "Show system applications"), isOn: $model.showSystemApps)
                .toggleStyle(.checkbox)
                .font(.caption)
        }
    }

    private var listCard: some View {
        VStack(spacing: 0) {
            if model.isLoadingApps && model.installedApps.isEmpty {
                StateView(
                    icon: "square.stack.3d.up",
                    title: L("Uygulamalar taranıyor…", "Scanning applications…"),
                    message: L("Uygulama paketleri ve gerçek boyutları hesaplanıyor.", "Measuring app bundles and their real sizes."),
                    tint: BrandPalette.steel
                )
            } else if model.filteredApps.isEmpty {
                StateView(
                    icon: "magnifyingglass",
                    title: model.installedApps.isEmpty ? L("Uygulama bulunamadı.", "No applications found.") : L("Eşleşen uygulama yok.", "No matching application."),
                    message: model.installedApps.isEmpty ? L("Standart uygulama klasörlerinde uygulama yok.", "No apps in the standard application folders.") : L("Arama metnini veya filtreleri değiştirmeyi dene.", "Try changing the search text or filters."),
                    tint: BrandPalette.steel
                )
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
                        Badge(text: L("Sistem", "System"), systemImage: "lock.fill", tint: .secondary)
                    }
                }
                Text("\(app.bundleID ?? L("bundle ID yok", "no bundle ID")) · \(app.displayPath)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Text(ByteFormatter.string(app.bytes))
                .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 68, alignment: .trailing)

            Button(L("İncele", "Inspect")) {
                model.loadUninstallDetails(for: app)
            }
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundStyle(Palette.accent)
            .frame(width: 52, alignment: .trailing)
            .help(L("Uygulama detayı ve artık dosya kapsamını gör", "View app details and leftover scope"))

            if app.isSystem {
                Image(systemName: "shield.fill")
                    .foregroundStyle(.secondary)
                    .help(L("Sistem uygulamaları kaldırılamaz", "System applications cannot be uninstalled"))
                    .frame(width: 84, alignment: .trailing)
            } else {
                Button(L("Kaldır…", "Uninstall…")) {
                    model.requestUninstall(app)
                }
                .buttonStyle(.glass)
                .frame(width: 88, alignment: .trailing)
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


// MARK: - Uygulama detay sayfası (artık kapsamı önizlemesi)

struct UninstallDetailSheet: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    let app: InstalledApp

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    private var plan: AppUninstallPlan? {
        model.uninstallDetailPlan?.app.id == app.id ? model.uninstallDetailPlan : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 13) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                    .resizable()
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(app.name)
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                        if let version = app.version {
                            Badge(text: "v\(version)", systemImage: "tag.fill", tint: BrandPalette.steel)
                        }
                        if app.isSystem {
                            Badge(text: L("Sistem", "System"), systemImage: "lock.fill", tint: .secondary)
                        }
                    }
                    Text(app.bundleID ?? L("bundle ID yok", "no bundle ID"))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Text(app.displayPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
                Spacer()
                Button(L("Kapat", "Close")) { dismiss() }
                    .buttonStyle(GlassButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }

            HStack(spacing: 10) {
                infoTile(L("Uygulama Boyutu", "App Size"), ByteFormatter.string(app.bytes), icon: "shippingbox.fill", tint: BrandPalette.champagne)
                infoTile(
                    L("Değiştirilme", "Modified"),
                    app.modifiedAt.map { Self.dateFormatter.string(from: $0) } ?? "—",
                    icon: "calendar",
                    tint: BrandPalette.steel
                )
                infoTile(
                    L("Artık Dosyalar", "Leftovers"),
                    plan.map { "\($0.leftovers.count) \(L("öğe", "item(s)")) · \(ByteFormatter.string($0.leftovers.reduce(0) { $0 + $1.bytes }))" } ?? L("Hesaplanıyor…", "Calculating…"),
                    icon: "doc.on.doc.fill",
                    tint: BrandPalette.success
                )
            }

            if model.isLoadingUninstallDetail || plan == nil {
                StateView(
                    icon: "magnifyingglass",
                    title: L("Artık dosya kapsamı hesaplanıyor…", "Calculating leftover scope…"),
                    message: L("Application Support, Preferences, Caches, Logs, Containers ve LaunchAgents kontrol ediliyor.", "Checking Application Support, Preferences, Caches, Logs, Containers and LaunchAgents."),
                    tint: BrandPalette.steel,
                    compact: true
                )
                .glassCard()
            } else if let plan {
                if plan.leftovers.isEmpty {
                    StateView(
                        icon: "checkmark.seal",
                        title: L("İlişkili artık dosya bulunamadı", "No associated leftovers found"),
                        message: L("Yalnızca uygulama paketi kaldırılacak; sistem ve ortak bileşenlere dokunulmaz.", "Only the app bundle will be removed; system and shared components are untouched."),
                        tint: BrandPalette.success,
                        compact: true
                    )
                    .glassCard()
                } else {
                    VStack(spacing: 0) {
                        HStack {
                            Text(L("KALDIRILACAK KAPSAM", "REMOVAL SCOPE"))
                                .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                                .tracking(1.0)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(L("Toplam \(ByteFormatter.string(plan.totalBytes))", "Total \(ByteFormatter.string(plan.totalBytes))"))
                                .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Palette.accent)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        Divider()
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(plan.leftovers.enumerated()), id: \.element.id) { index, item in
                                    HStack(spacing: 9) {
                                        Image(systemName: "doc.fill")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(BrandPalette.steel)
                                            .frame(width: 22, height: 22)
                                            .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(item.displayPath)
                                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                            Text(item.kind)
                                                .font(.system(size: 9.5))
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text(ByteFormatter.string(item.bytes))
                                            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    if index < plan.leftovers.count - 1 {
                                        Divider().padding(.leading, 45)
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 220)
                    }
                    .glassCard()
                }

                if !plan.leftovers.isEmpty {
                    Divider()
                }
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.accent)
                    Text(settings.quarantineUninstalls
                         ? L("Uygulama ve artıkları geri yüklenebilir MacSuite Karantinası'na taşınır; onaydan sonra gruplar halinde arşivlenir.", "The app and leftovers move to recoverable MacSuite Quarantine; archived item by item after confirmation.")
                         : L("Uygulama ve artıkları Çöp Kutusu'na taşınır; sistem uygulamaları ve ortak bileşenlere dokunulmaz.", "The app and leftovers move to the Trash; system apps and shared components are untouched."))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    if app.isSystem {
                        Badge(text: L("Sistem korumalı", "System protected"), systemImage: "shield.fill", tint: .secondary)
                    } else {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                model.requestUninstall(app)
                            }
                        } label: {
                            Label(L("Kaldır…", "Uninstall…"), systemImage: "trash")
                        }
                        .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
                    }
                }
            }
        }
        .padding(22)
        .frame(width: 640, height: 540)
        .background { AppBackdrop() }
        .onDisappear {
            if !model.showUninstallConfirmation {
                model.clearUninstallDetail()
            }
        }
    }

    private func infoTile(_ title: String, _ value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title.uppercased())
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 13)
    }
}
