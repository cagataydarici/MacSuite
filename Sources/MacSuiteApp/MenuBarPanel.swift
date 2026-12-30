import AppKit
import SwiftUI
import MacSuiteCore

struct MenuBarLabel: View {
    @ObservedObject var model: MenuBarModel

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "gauge")
            if !model.labelText.isEmpty {
                Text(model.labelText)
                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
            }
        }
    }
}

struct MenuBarPanel: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var menuBar: MenuBarModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.047, green: 0.050, blue: 0.062),
                    Color(red: 0.068, green: 0.064, blue: 0.070)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [BrandPalette.cyan.opacity(0.16), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 280
            )
            RadialGradient(
                colors: [BrandPalette.champagne.opacity(0.16), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 300
            )
            RadialGradient(
                colors: [BrandPalette.plum.opacity(0.10), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 260
            )

            VStack(alignment: .leading, spacing: 11) {
                header
                stats
                settingsSection
                buttons
            }
            .padding(14)
        }
        .frame(width: 344)
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(spacing: 9) {
            IconTile(systemName: "gauge", colors: BrandPalette.brand, size: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text("MacSuite")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                Text(L("LIQUID DASHBOARD", "LIQUID DASHBOARD"))
                    .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let health = appModel.healthScore {
                Badge(
                    text: L("Sağlık \(health.score)", "Health \(health.score)"),
                    systemImage: "heart.fill",
                    tint: healthTint(health.score)
                )
            }
        }
    }

    // MARK: - Canlı istatistikler

    @ViewBuilder
    private var stats: some View {
        if let snapshot = menuBar.snapshot {
            VStack(spacing: 6) {
                statRow(L("CPU", "CPU"), icon: "cpu", colors: BrandPalette.aqua, value: String(format: "%.0f%%", snapshot.cpu.total))
                statRow(
                    L("Bellek", "Memory"), icon: "memorychip", colors: BrandPalette.violetBlue,
                    value: "\(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes)) · \(snapshot.memory.pressure.rawValue)"
                )
                statRow(
                    L("Disk", "Disk"), icon: "internaldrive", colors: BrandPalette.sunset,
                    value: L("\(ByteFormatter.string(snapshot.disk.freeBytes)) boş · \(ByteFormatter.string(snapshot.disk.totalBytes))", "\(ByteFormatter.string(snapshot.disk.freeBytes)) free · \(ByteFormatter.string(snapshot.disk.totalBytes))")
                )
                statRow(
                    L("Ağ", "Network"), icon: "network", colors: BrandPalette.cool,
                    value: "↓ \(formatSpeed(snapshot.network.downloadBytesPerSecond)) · ↑ \(formatSpeed(snapshot.network.uploadBytesPerSecond))"
                )
                statRow(L("GPU", "GPU"), icon: "display", colors: BrandPalette.pinkViolet, value: gpuText(snapshot))
            }
            .padding(9)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.14), Color.white.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: Color.black.opacity(0.25), radius: 12, x: 0, y: 6)
        } else {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(L("Sistem ölçümleri toplanıyor…", "Collecting system metrics…"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
    }

    private func statRow(_ title: String, icon: String, colors: [Color], value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 21, height: 21)
                .background(
                    LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.6)
                )
                .shadow(color: (colors.last ?? .blue).opacity(0.45), radius: 3, x: 0, y: 1.5)
            Text(title)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
    }

    private func gpuText(_ snapshot: SystemSnapshot) -> String {
        let name = snapshot.gpu.name ?? L("Algılanmadı", "Not detected")
        return L("\(name) · kullanım desteklenmiyor", "\(name) · usage unsupported")
    }

    // MARK: - Menü çubuğu ayarları

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("MENÜ ÇUBUĞUNDA GÖSTER", "SHOW IN MENU BAR"))
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                metricChip(.cpu, colors: BrandPalette.aqua)
                metricChip(.memory, colors: BrandPalette.violetBlue)
                metricChip(.network, colors: BrandPalette.cool)
            }
            HStack(spacing: 6) {
                metricChip(.disk, colors: BrandPalette.sunset)
                metricChip(.gpu, colors: BrandPalette.pinkViolet)
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Text(L("Yenileme", "Refresh"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker(L("Yenileme", "Refresh"), selection: $menuBar.refreshInterval) {
                    ForEach(MenuBarModel.intervalOptions, id: \.self) { seconds in
                        Text(L("\(seconds) sn", "\(seconds) s")).tag(seconds)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 168)
                Spacer(minLength: 0)
            }

            Text(L("GPU kullanım yüzdesi Intel/AMD genel API'siyle ölçülemez; seçilirse “GPU —” gösterilir. Menü çubuğu örneklemesi süreç listesini taramaz.", "GPU usage cannot be measured via public Intel/AMD APIs; selecting it shows “GPU —”. Menu bar sampling does not scan processes."))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metricChip(_ metric: MenuBarMetric, colors: [Color]) -> some View {
        let enabled = menuBar.metrics.contains(metric)
        let title: String
        switch metric {
        case .cpu: title = "CPU"
        case .memory: title = L("Bellek", "Memory")
        case .network: title = L("Ağ", "Network")
        case .disk: title = L("Disk", "Disk")
        case .gpu: title = "GPU"
        }
        return Button {
            menuBar.setMetric(metric, enabled: !enabled)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 9.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(enabled ? Color.white : Color.secondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background {
                if enabled {
                    Capsule().fill(
                        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                } else {
                    Capsule().fill(Color.white.opacity(0.06))
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    enabled ? Color.white.opacity(0.42) : Color.white.opacity(0.12),
                    lineWidth: 0.7
                )
            )
            .shadow(color: enabled ? (colors.last ?? .blue).opacity(0.40) : .clear, radius: 5, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Alt düğmeler

    private var buttons: some View {
        HStack(spacing: 10) {
            Button {
                openMainWindow()
            } label: {
                Label(L("MacSuite'ı Aç", "Open MacSuite"), systemImage: "macwindow")
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
            Spacer()
            Button(role: .destructive) {
                NSApp.terminate(nil)
            } label: {
                Label(L("Çıkış", "Quit"), systemImage: "power")
            }
            .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
        }
    }

    private func openMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.styleMask.contains(.titled) && $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }
}
