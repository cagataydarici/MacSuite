import SwiftUI
import MacSuiteCore

struct SidebarView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        List(selection: $model.section) {
            Section("Sistem") {
                row(.overview)
                row(.processes)
                row(.startup)
                row(.storage)
                row(.hardware)
                row(.security)
            }
            Section("Temizlik") {
                row(.dashboard)
                row(.cache)
                row(.logs)
                row(.trash)
                row(.uninstaller)
                row(.duplicates)
            }
            Section("Kayıtlar") {
                row(.history)
                row(.reports)
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 215, ideal: 235, max: 280)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private func row(_ section: SidebarSection) -> some View {
        HStack(spacing: 10) {
            Image(systemName: section.systemImage)
                .foregroundStyle(section.category?.tint ?? .accentColor)
                .frame(width: 20)
            Text(section.title)
            Spacer()
            if let badge = badge(for: section) {
                Text(badge)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .tag(section)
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
        case .storage, .hardware:
            return nil
        case .security:
            if model.securityChecks.isEmpty { return nil }
            return model.securityWarningCount > 0 ? "\(model.securityWarningCount) uyarı" : "Uygun"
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
        case .reports:
            return nil
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.green)
                Text("Yerel ve çevrimdışı çalışır. Temizlik yalnızca Önbellek, Log ve Çöp Kutusu'nda yapılır; kritik süreçler ve sistem uygulamaları korunur.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }
}
