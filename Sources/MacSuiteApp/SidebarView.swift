import SwiftUI
import MacSuiteCore

struct SidebarView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    sidebarSection("Sistem", items: [.overview, .processes, .startup, .storage, .hardware, .security])
                    sidebarSection("Temizlik", items: [.dashboard, .cache, .logs, .trash, .uninstaller, .duplicates])
                    sidebarSection("Kayıtlar", items: [.history, .reports])
                }
                .padding(.horizontal, 8)
                .padding(.top, 10)
                .padding(.bottom, 14)
            }
            footer
        }
        .background(Palette.sidebar.ignoresSafeArea())
        .navigationSplitViewColumnWidth(min: 222, ideal: 238, max: 280)
    }

    // MARK: - Marka

    private var brandHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Palette.tile)
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Palette.hairlineStrong, lineWidth: 1)
                Image(systemName: "command")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.accent)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 1.5) {
                Text("MacSuite")
                    .font(.system(size: 14.5, weight: .semibold))
                    .tracking(-0.2)
                Text("SYSTEM SUITE")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Palette.hairline)
                .frame(height: 1)
        }
    }

    // MARK: - Bölümler

    private func sidebarSection(_ title: String, items: [SidebarSection]) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(.secondary.opacity(0.72))
                .padding(.horizontal, 10)
                .padding(.bottom, 5)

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
            return model.securityWarningCount > 0 ? "\(model.securityWarningCount)!" : "OK"
        case .dashboard:
            return ByteFormatter.string(model.report.totalBytes)
        case .cache:
            return ByteFormatter.string(model.report.totalBytes(for: .cache))
        case .logs:
            return ByteFormatter.string(model.report.totalBytes(for: .log))
        case .trash:
            return ByteFormatter.string(model.report.totalBytes(for: .trash))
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
            .padding(.vertical, 9)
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
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Palette.accent : Color.secondary)
                    .frame(width: 20)

                Text(section.title)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.82))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge {
                    Text(badge)
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(isSelected ? Palette.accent : Color.secondary.opacity(0.85))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack(alignment: .leading) {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Palette.selection)
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Palette.hairline, lineWidth: 1)
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(Palette.accent)
                            .frame(width: 2.5, height: 14)
                            .padding(.leading, 0)
                    } else if isHovering {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Palette.hover)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}
