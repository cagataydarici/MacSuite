import AppKit
import SwiftUI
import MacSuiteCore

private enum StartupFilter: String, CaseIterable, Identifiable {
    case all
    case user
    case system
    case background

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return L("Tümü", "All")
        case .user: return L("Kullanıcı Ajanları", "User Agents")
        case .system: return L("Sistem", "System")
        case .background: return L("Giriş / Arka Plan", "Login / Background")
        }
    }
}

struct StartupView: View {
    @EnvironmentObject private var model: AppModel
    @State private var filter: StartupFilter = .all
    @State private var searchText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let result = model.startupResult {
                    summary(result)
                    StartupLoadCard(summary: StartupLoadAnalyzer.analyze(result))
                    controls
                    listCard(result)
                    Label(
                        L("Kullanıcı ajanları güvenli ve geri alınabilir biçimde açılıp kapatılabilir: devre dışı bırakılan plist `~/Library/Application Support/MacSuite/DisabledLaunchAgents` klasörüne taşınır. /Library ve Apple öğeleri salt okunurdur; Apple sistem öğeleri korunur.", "User agents can be toggled safely and reversibly: a disabled plist moves to `~/Library/Application Support/MacSuite/DisabledLaunchAgents`. /Library and Apple items are read-only; Apple system items are protected."),
                        systemImage: "info.circle"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                } else if model.isLoadingStartup {
                    loadingCard
                } else {
                    Text(L("Henüz taranmadı.", "Not scanned yet.")).foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .task { model.loadStartup() }
        .alert(
            model.startupToggleRequest?.enable == true ? L("Başlangıç öğesi etkinleştirilsin mi?", "Enable startup item?") : L("Başlangıç öğesi devre dışı bırakılsın mı?", "Disable startup item?"),
            isPresented: $model.showStartupConfirmation,
            presenting: model.startupToggleRequest
        ) { request in
            Button(L("Vazgeç", "Cancel"), role: .cancel) {
                model.startupToggleRequest = nil
            }
            Button(request.enable ? L("Etkinleştir", "Enable") : L("Devre Dışı Bırak", "Disable"), role: request.enable ? nil : .destructive) {
                model.confirmStartupToggle()
            }
        } message: { request in
            Text(model.startupToggleMessage(for: request))
        }
    }

    private var header: some View {
        PageHeader(
            title: L("Başlangıç", "Startup"),
            subtitle: L("Girişte otomatik başlayan ajanlar, daemon'lar ve arka plan öğeleri", "Agents, daemons and background items launched at login"),
            systemImage: "power",
            colors: BrandPalette.royal
        ) {
            Button {
                model.loadStartup(force: true)
            } label: {
                if model.isLoadingStartup {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text(L("Taranıyor…", "Scanning…"))
                    }
                } else {
                    Label(L("Yeniden Tara", "Rescan"), systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.violetBlue))
            .disabled(model.isLoadingStartup)
            .opacity(model.isLoadingStartup ? 0.6 : 1)
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(L("Başlangıç öğeleri, imzalar ve yükleme durumu taranıyor…", "Scanning startup items, signatures and load state…"))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
        .glassCard()
    }

    private func summary(_ result: StartupScanResult) -> some View {
        HStack(spacing: 14) {
            StatCard(
                title: L("Kullanıcı Ajanları", "User Agents"),
                value: "\(result.enabledUserAgentCount) / \(result.userAgentItems.count)",
                subtitle: L("etkin / toplam", "enabled / total"),
                systemImage: "person.fill",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Yönetilebilir", "Manageable"),
                value: "\(result.userManagedCount)",
                subtitle: L("MacSuite ile açılıp kapatılabilir", "can be toggled with MacSuite"),
                systemImage: "slider.horizontal.3",
                tint: BrandPalette.blue
            )
            StatCard(
                title: L("Uyarı", "Warning"),
                value: "\(result.warningCount)",
                subtitle: L("imzasız / eksik / yayıncı bilinmiyor", "unsigned / incomplete / unknown publisher"),
                systemImage: "exclamationmark.triangle.fill",
                tint: result.warningCount > 0 ? BrandPalette.amber : BrandPalette.success
            )
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Picker(L("Kategori", "Category"), selection: $filter) {
                ForEach(StartupFilter.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 430)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(L("Ad, etiket veya program ara…", "Search name, label or program…"), text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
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

            Toggle(L("Apple sistem öğelerini göster", "Show Apple system items"), isOn: Binding(
                get: { model.startupIncludeSystem },
                set: { model.setStartupIncludeSystem($0) }
            ))
            .toggleStyle(.checkbox)
            .font(.caption)
            .fixedSize()
        }
    }

    private func filteredItems(_ result: StartupScanResult) -> [StartupItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return result.items.filter { item in
            let kindOK: Bool
            switch filter {
            case .all:
                kindOK = true
            case .user:
                kindOK = item.kind == .userAgent
            case .system:
                kindOK = item.kind == .globalAgent || item.kind == .globalDaemon || item.kind == .systemAgent || item.kind == .systemDaemon
            case .background:
                kindOK = item.kind == .backgroundItem
            }
            guard kindOK else { return false }
            guard !query.isEmpty else { return true }
            return item.name.lowercased().contains(query)
                || item.label.lowercased().contains(query)
                || (item.program ?? "").lowercased().contains(query)
                || (item.publisher ?? "").lowercased().contains(query)
        }
    }

    private func listCard(_ result: StartupScanResult) -> some View {
        let items = filteredItems(result)
        return VStack(spacing: 0) {
            if items.isEmpty {
                Text(result.items.isEmpty ? L("Başlangıç öğesi bulunamadı.", "No startup items found.") : L("Bu filtreye uyan öğe yok.", "No items match this filter."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    StartupRow(item: item)
                    if index < items.count - 1 {
                        Divider().padding(.leading, 60)
                    }
                }
            }
        }
        .glassCard()
    }
}

struct StartupRow: View {
    @EnvironmentObject private var model: AppModel
    let item: StartupItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let appIcon {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 32, height: 32)
            } else {
                IconTile(systemName: icon, colors: [tint, tint.opacity(0.55)], size: 32)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(item.kind.shortTitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                    if item.isEnabled {
                        Badge(text: item.isLoaded == true ? L("Etkin · Yüklü", "Enabled · Loaded") : L("Etkin", "Enabled"), systemImage: "checkmark.circle.fill", tint: Palette.success)
                    } else {
                        Badge(text: L("Devre dışı", "Disabled"), systemImage: "pause.circle.fill", tint: .secondary)
                    }
                    if item.risk.isWarning {
                        Badge(text: item.risk.title, systemImage: "exclamationmark.triangle.fill", tint: Palette.warning)
                    }
                }

                Text(locationText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                HStack(spacing: 10) {
                    if let publisher = item.publisher {
                        Label(publisher, systemImage: "checkmark.seal")
                            .lineLimit(1)
                    } else if item.risk != .system {
                        Label(L("Yayıncı bilinmiyor", "Unknown publisher"), systemImage: "questionmark.circle")
                    }
                    if item.runAtLoad {
                        Text("RunAtLoad")
                    }
                    if item.keepAlive {
                        Text("KeepAlive")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)

                if let detail = item.detail {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 8)

            if item.control == .userToggleable {
                Toggle("", isOn: Binding(
                    get: { item.isEnabled },
                    set: { newValue in model.requestStartupToggle(item, enable: newValue) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(model.isLoadingStartup)
                .help(item.isEnabled ? L("Devre dışı bırak", "Disable") : L("Etkinleştir", "Enable"))
            } else if item.kind == .backgroundItem {
                Button {
                    openLoginItemsSettings()
                } label: {
                    Label(L("Sistem Ayarları", "System Settings"), systemImage: "gearshape")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.32), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .help(L("Giriş / Arka Plan öğelerini Sistem Ayarları'nda yönet", "Manage Login & Background items in System Settings"))
            } else {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .help(item.control.title)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    private func openLoginItemsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    private var appIcon: NSImage? {
        let path = item.program ?? item.path ?? ""
        guard !path.isEmpty else { return nil }
        if let range = path.range(of: ".app/") {
            let appPath = String(path[..<range.lowerBound]) + ".app"
            if FileManager.default.fileExists(atPath: appPath) {
                return NSWorkspace.shared.icon(forFile: appPath)
            }
        }
        if path.hasSuffix(".app"), FileManager.default.fileExists(atPath: path) {
            return NSWorkspace.shared.icon(forFile: path)
        }
        return nil
    }

    private var locationText: String {
        let raw = item.program ?? item.path ?? item.label
        if raw.hasPrefix("/Users/") {
            return (raw as NSString).abbreviatingWithTildeInPath
        }
        return raw
    }

    private var icon: String {
        switch item.kind {
        case .userAgent: return "person.fill"
        case .backgroundItem: return "square.stack.3d.up.fill"
        case .globalAgent: return "building.2.fill"
        case .globalDaemon: return "gearshape.fill"
        case .systemAgent, .systemDaemon: return "applelogo"
        }
    }

    private var tint: Color {
        switch item.kind {
        case .userAgent: return BrandPalette.teal
        case .backgroundItem: return BrandPalette.violet
        case .globalAgent: return BrandPalette.amber
        case .globalDaemon: return BrandPalette.indigo
        case .systemAgent, .systemDaemon: return .secondary
        }
    }
}

// MARK: - Başlangıç yükü kartı

struct StartupLoadCard: View {
    let summary: StartupLoadSummary

    private var tint: Color {
        switch summary.level {
        case .low: return Palette.success
        case .medium: return Palette.warning
        case .high: return Palette.danger
        }
    }

    private var levelTitle: String {
        switch summary.level {
        case .low: return L("Düşük", "Low")
        case .medium: return L("Orta", "Medium")
        case .high: return L("Yüksek", "High")
        }
    }

    private var levelIcon: String {
        switch summary.level {
        case .low: return "checkmark.shield.fill"
        case .medium: return "exclamationmark.triangle.fill"
        case .high: return "exclamationmark.octagon.fill"
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 10)
                    .frame(width: 84, height: 84)
                Circle()
                    .trim(from: 0, to: CGFloat(summary.score) / 100)
                    .stroke(
                        AngularGradient(
                            colors: [tint.opacity(0.50), tint, Color.white.opacity(0.95), tint],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 84, height: 84)
                    .shadow(color: tint.opacity(0.55), radius: 9)
                VStack(spacing: -2) {
                    Text("\(summary.score)")
                        .font(.system(size: 26, weight: .heavy, design: .rounded).monospacedDigit())
                    Text("/ 100")
                        .font(.system(size: 8.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(L("Başlangıç Yükü", "Startup Load"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Badge(text: levelTitle, systemImage: levelIcon, tint: tint)
                }
                Text(summary.explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            if summary.factors.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(Palette.success)
                    Text(L("Etkin yük yok", "No active load"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 118)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(summary.factors.prefix(3)) { factor in
                        HStack(alignment: .top, spacing: 6) {
                            Text("−\(factor.penalty)")
                                .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(tint)
                                .frame(width: 26, alignment: .trailing)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(factor.title)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .lineLimit(1)
                                Text(factor.detail)
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .help(factor.detail)
                    }
                    if summary.factors.count > 3 {
                        Text(L("+\(summary.factors.count - 3) etken daha", "+\(summary.factors.count - 3) more factor(s)"))
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 32)
                    }
                }
                .frame(width: 245, alignment: .leading)
            }
        }
        .padding(16)
        .glassCard(tint: tint)
    }
}
