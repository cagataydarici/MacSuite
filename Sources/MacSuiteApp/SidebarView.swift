import SwiftUI
import MacSuiteCore

extension SidebarSection {
    var tileGradient: [Color] {
        switch self {
        case .overview: return BrandPalette.sunset
        case .processes: return BrandPalette.cool
        case .startup: return BrandPalette.obsidian
        case .storage: return BrandPalette.sunset
        case .hardware: return BrandPalette.cool
        case .security: return BrandPalette.green
        case .dashboard: return BrandPalette.sunset
        case .cache: return BrandPalette.sunset
        case .logs: return BrandPalette.cool
        case .developer: return BrandPalette.obsidian
        case .trash: return [BrandPalette.garnet, BrandPalette.rose]
        case .quarantine: return BrandPalette.lagoon
        case .uninstaller: return BrandPalette.obsidian
        case .duplicates: return [BrandPalette.bronze, BrandPalette.champagne]
        case .history: return BrandPalette.cool
        case .reports: return BrandPalette.cool
        case .privacy: return BrandPalette.lagoon
        case .settings: return BrandPalette.obsidian
        }
    }

    var isAdvancedOnly: Bool {
        switch self {
        case .processes, .startup, .storage, .hardware, .security: return true
        default: return false
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Namespace private var selectionNamespace

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 5) {
                    sidebarSection("Sistem", items: [.overview, .processes, .startup, .storage, .hardware, .security])
                    sidebarSection("Temizlik", items: [.dashboard, .cache, .logs, .developer, .trash, .quarantine, .uninstaller, .duplicates])
                    sidebarSection("Kayıtlar", items: [.history, .reports])
                    sidebarSection("Gizlilik", items: [.privacy])
                }
                .padding(.horizontal, 10)
                .padding(.top, 3)
                .padding(.bottom, 5)
            }
            footer
        }
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.white.opacity(0.02),
                        Color.black.opacity(0.20)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                LinearGradient(
                    colors: [BrandPalette.champagne.opacity(0.075), .clear, BrandPalette.steel.opacity(0.07)],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                )
            }
            .ignoresSafeArea()
        )
        .overlay(alignment: .trailing) {
            LinearGradient(
                colors: [Color.white.opacity(0.02), Color.white.opacity(0.22), Color.white.opacity(0.04)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 1)
            .ignoresSafeArea()
        }
        .navigationSplitViewColumnWidth(min: 222, ideal: 240, max: 285)
    }

    // MARK: - Marka başlığı

    private var brandHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 11.5, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: BrandPalette.brand,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 11.5, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.55), .clear],
                            center: .topLeading,
                            startRadius: 1,
                            endRadius: 34
                        )
                    )
                Image(systemName: "command")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
            }
            .frame(width: 36, height: 36)
            .overlay(
                RoundedRectangle(cornerRadius: 11.5, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.75), Color.white.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            )
            .shadow(color: BrandPalette.champagne.opacity(0.38), radius: 10, x: 0, y: 4)
            .shadow(color: BrandPalette.bronze.opacity(0.22), radius: 16, x: 0, y: 7)

            VStack(alignment: .leading, spacing: 1) {
                Text("MacSuite")
                    .font(.system(size: 16.5, weight: .heavy, design: .rounded))
                    .shadow(color: Color.black.opacity(0.18), radius: 2, x: 0, y: 1)
                Text("LIQUID SYSTEM SUITE")
                    .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                    .tracking(1.45)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            Text("v\(model.appVersion)")
                .font(.system(size: 8.5, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Palette.accent.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.accent.opacity(0.30), lineWidth: 0.6))
        }
        .padding(.horizontal, 14)
        .padding(.top, 7)
        .padding(.bottom, 7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.04), Color.white.opacity(0.18), Color.white.opacity(0.04)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
    }

    // MARK: - Bölümler

    private func sidebarSection(_ title: String, items: [SidebarSection]) -> some View {
        let visible = items.filter { settings.viewMode == .advanced || !$0.isAdvancedOnly }
        let localizedTitle: String
        switch title {
        case "Sistem": localizedTitle = L("SİSTEM", "SYSTEM")
        case "Temizlik": localizedTitle = L("TEMİZLİK", "CLEANUP")
        case "Gizlilik": localizedTitle = L("GİZLİLİK", "PRIVACY")
        default: localizedTitle = L("KAYITLAR", "RECORDS")
        }
        return Group {
            if !visible.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 7) {
                        Text(localizedTitle)
                            .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(.secondary.opacity(0.78))
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 2)

                    ForEach(visible) { section in
                        SidebarRow(
                            section: section,
                            badge: badge(for: section),
                            isSelected: model.activeSection == section,
                            namespace: selectionNamespace
                        ) {
                            model.section = section
                        }
                    }
                }
            }
        }
    }

    private func badge(for section: SidebarSection) -> String? {
        switch section {
        case .overview:
            return model.healthScore.map { "\($0.score)" }
        case .processes:
            return model.processes.isEmpty ? nil : "\(model.processes.count)"
        case .startup:
            guard let result = model.startupResult else { return nil }
            return "\(result.enabledUserAgentCount)"
        case .storage, .hardware, .reports, .settings:
            return nil
        case .security:
            if model.securityChecks.isEmpty { return nil }
            return model.securityWarningCount > 0 ? L("\(model.securityWarningCount) uyarı", "\(model.securityWarningCount) warn") : "OK"
        case .dashboard:
            return ByteFormatter.string(model.report.totalBytes)
        case .cache:
            return ByteFormatter.string(model.report.totalBytes(for: .cache))
        case .logs:
            return ByteFormatter.string(model.report.totalBytes(for: .log))
        case .developer:
            return ByteFormatter.string(model.report.totalBytes(for: .developer))
        case .trash:
            return ByteFormatter.string(model.report.totalBytes(for: .trash))
        case .quarantine:
            return model.quarantineEntries.isEmpty ? nil : ByteFormatter.string(model.quarantineTotalBytes)
        case .uninstaller:
            return model.installedApps.isEmpty ? nil : "\(model.installedApps.count)"
        case .duplicates:
            let count = (model.duplicateResult?.duplicateFileCount ?? 0) + (model.duplicateResult?.similarFileCount ?? 0)
            return count > 0 ? "\(count)" : nil
        case .history:
            return model.history.isEmpty ? nil : "\(model.history.count)"
        case .privacy:
            return model.privacyReclaimableBytes > 0 ? ByteFormatter.string(model.privacyReclaimableBytes) : nil
        }
    }

    // MARK: - Alt bilgi

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.04), Color.white.opacity(0.16), Color.white.opacity(0.04)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(Palette.accent.opacity(0.28))
                        .frame(width: 10, height: 10)
                    Circle()
                        .fill(Palette.accent)
                        .frame(width: 5, height: 5)
                }
                footerMetric(
                    icon: "cpu",
                    label: "CPU",
                    value: String(format: "%.0f%%", model.snapshot?.cpu.total ?? 0),
                    fraction: (model.snapshot?.cpu.total ?? 0) / 100
                )
                footerMetric(
                    icon: "memorychip",
                    label: "RAM",
                    value: {
                        guard let memory = model.snapshot?.memory, memory.totalBytes > 0 else { return "—" }
                        return "%\(Int((Double(memory.usedBytes) / Double(memory.totalBytes) * 100).rounded()))"
                    }(),
                    fraction: {
                        guard let memory = model.snapshot?.memory, memory.totalBytes > 0 else { return 0 }
                        return Double(memory.usedBytes) / Double(memory.totalBytes)
                    }()
                )
                Spacer(minLength: 2)
                Button {
                    model.section = .settings
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(model.activeSection == .settings ? Palette.accent : Color.secondary)
                        .frame(width: 22, height: 20)
                        .background(
                            (model.activeSection == .settings ? Palette.accent.opacity(0.16) : Color.clear),
                            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .help("\(L("Ayarlar", "Settings")) · v\(model.appVersion)")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
        }
    }

    private func footerMetric(icon: String, label: String, value: String, fraction: Double) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 3) {
                    Text(label)
                        .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                        .tracking(0.5)
                        .foregroundStyle(.secondary.opacity(0.8))
                    Text(value)
                        .font(.system(size: 8.5, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.primary.opacity(0.9))
                }
                Capsule()
                    .fill(Color.white.opacity(0.10))
                    .frame(width: 34, height: 2.5)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Palette.accent.opacity(0.85))
                            .frame(width: max(2, 34 * CGFloat(min(1, max(0, fraction)))), height: 2.5)
                    }
            }
        }
        .lineLimit(1)
    }
}

struct SidebarRow: View {
    let section: SidebarSection
    let badge: String?
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: Color.black.opacity(0.22), radius: 1, x: 0, y: 1)
                    .frame(width: 24, height: 24)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: section.tileGradient,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.42), .clear],
                                        startPoint: .topLeading,
                                        endPoint: .center
                                    )
                                )
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(isSelected ? 0.80 : 0.40), Color.white.opacity(0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.7
                            )
                    )
                    .shadow(
                        color: (section.tileGradient.last ?? .black).opacity(isSelected ? 0.40 : 0.20),
                        radius: isSelected ? 6 : 3,
                        x: 0,
                        y: 2
                    )

                Text(section.title)
                    .font(.system(size: 12.5, weight: isSelected ? .bold : .medium, design: .rounded))
                    .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.88))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge {
                    Text(badge)
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(isSelected ? Color.white.opacity(0.95) : Color.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            isSelected ? Color.white.opacity(0.18) : Color.white.opacity(0.06),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(isSelected ? 0.28 : 0.10), lineWidth: 0.5)
                        )
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 2.5)
            .background {
                if isSelected {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.22), Color.white.opacity(0.07)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        BrandPalette.champagne.opacity(0.22),
                                        BrandPalette.champagne.opacity(0.03)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.28), .clear],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                            )
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.50), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    )
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(LinearGradient(colors: [Color.white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 12)
                    }
                    .shadow(color: Color.black.opacity(0.30), radius: 9, x: 0, y: 4)
                    .shadow(color: BrandPalette.champagne.opacity(0.14), radius: 8, x: 0, y: 2)
                    .matchedGeometryEffect(id: "sidebar-selection", in: namespace)
                } else if isHovering {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6)
                        )
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: isSelected)
    }
}
