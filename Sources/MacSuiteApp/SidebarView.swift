import SwiftUI
import MacSuiteCore

extension SidebarSection {
    var tileGradient: [Color] {
        switch self {
        case .overview: return BrandPalette.aqua
        case .processes: return BrandPalette.cool
        case .startup: return BrandPalette.royal
        case .storage: return BrandPalette.sunset
        case .hardware: return BrandPalette.pinkViolet
        case .security: return BrandPalette.green
        case .dashboard: return BrandPalette.brand
        case .cache: return BrandPalette.sunset
        case .logs: return BrandPalette.cool
        case .developer: return BrandPalette.violetBlue
        case .trash: return [BrandPalette.coral, BrandPalette.pink]
        case .quarantine: return [BrandPalette.teal, BrandPalette.violet]
        case .uninstaller: return BrandPalette.violetBlue
        case .duplicates: return [BrandPalette.pink, BrandPalette.violet]
        case .history: return BrandPalette.aqua
        case .reports: return BrandPalette.violetBlue
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {
                    sidebarSection("Sistem", items: [.overview, .processes, .startup, .storage, .hardware, .security])
                    sidebarSection("Temizlik", items: [.dashboard, .cache, .logs, .developer, .trash, .quarantine, .uninstaller, .duplicates])
                    sidebarSection("Kayıtlar", items: [.history, .reports])
                }
                .padding(.horizontal, 10)
                .padding(.top, 4)
                .padding(.bottom, 6)
            }
            footer
        }
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                LinearGradient(
                    colors: [Color.white.opacity(0.05), Color.clear, Color.black.opacity(0.22)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
        )
        .navigationSplitViewColumnWidth(min: 222, ideal: 240, max: 285)
    }

    // MARK: - Marka başlığı

    private var brandHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: BrandPalette.brand,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.38), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )
                Image(systemName: "command")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 36, height: 36)
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.40), lineWidth: 0.8)
            )
            .shadow(color: BrandPalette.teal.opacity(0.55), radius: 10, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 1) {
                Text("MacSuite")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Text("SYSTEM SUITE")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 7)
        .padding(.bottom, 7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Palette.hairline)
                .frame(height: 1)
        }
    }

    // MARK: - Bölümler

    private func sidebarSection(_ title: String, items: [SidebarSection]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(.secondary.opacity(0.72))
                .padding(.horizontal, 10)
                .padding(.bottom, 2)

            ForEach(items) { section in
                SidebarRow(
                    section: section,
                    badge: badge(for: section),
                    isSelected: model.activeSection == section
                ) {
                    model.section = section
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
        case .storage, .hardware, .reports:
            return nil
        case .security:
            if model.securityChecks.isEmpty { return nil }
            return model.securityWarningCount > 0 ? "\(model.securityWarningCount) uyarı" : "OK"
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
            guard let result = model.duplicateResult, result.duplicateFileCount > 0 else { return nil }
            return "\(result.duplicateFileCount)"
        case .history:
            return model.history.isEmpty ? nil : "\(model.history.count)"
        }
    }

    // MARK: - Alt bilgi

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Palette.hairline)
                .frame(height: 1)
            HStack(spacing: 7) {
                Circle()
                    .fill(Palette.accent)
                    .frame(width: 5, height: 5)
                Text("Yerel · çevrimdışı")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("v\(model.appVersion)")
                    .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary.opacity(0.8))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
        }
    }
}

struct SidebarRow: View {
    let section: SidebarSection
    let badge: String?
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(
                        LinearGradient(
                            colors: section.tileGradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(Color.white.opacity(isSelected ? 0.50 : 0.25), lineWidth: 0.7)
                    )
                    .shadow(
                        color: (section.tileGradient.last ?? .blue).opacity(isSelected ? 0.55 : 0.25),
                        radius: isSelected ? 6 : 3,
                        x: 0,
                        y: 2
                    )

                Text(section.title)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.88))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge {
                    Text(badge)
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(isSelected ? Color.white.opacity(0.92) : Color.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            isSelected ? Color.white.opacity(0.16) : Color.white.opacity(0.055),
                            in: Capsule()
                        )
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.16), Color.white.opacity(0.06)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.34), Color.white.opacity(0.06)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: Color.black.opacity(0.28), radius: 8, x: 0, y: 4)
                } else if isHovering {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Palette.hover)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}
