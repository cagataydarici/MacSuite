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
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
            }
        }
    }
}

struct MenuBarPanel: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var menuBar: MenuBarModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            stats
            Divider()
            settings
            Divider()
            buttons
        }
        .padding(14)
        .frame(width: 336)
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "gauge")
                .foregroundStyle(Palette.accent)
            Text("MacSuite")
                .font(.headline)
            Spacer()
            if let health = appModel.healthScore {
                Text("Sağlık \(health.score)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(healthTint(health.score))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(healthTint(health.score).opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
        }
    }

    // MARK: - Canlı istatistikler

    @ViewBuilder
    private var stats: some View {
        if let snapshot = menuBar.snapshot {
            VStack(spacing: 7) {
                statRow("CPU", icon: "cpu", tint: Palette.accent, value: String(format: "%.0f%%", snapshot.cpu.total))
                statRow(
                    "Bellek", icon: "memorychip", tint: Palette.info,
                    value: "\(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes)) · \(snapshot.memory.pressure.rawValue)"
                )
                statRow(
                    "Disk", icon: "internaldrive", tint: Palette.accent,
                    value: "\(ByteFormatter.string(snapshot.disk.freeBytes)) boş · \(ByteFormatter.string(snapshot.disk.totalBytes))"
                )
                statRow(
                    "Ağ", icon: "network", tint: Palette.info,
                    value: "↓ \(formatSpeed(snapshot.network.downloadBytesPerSecond)) · ↑ \(formatSpeed(snapshot.network.uploadBytesPerSecond))"
                )
                statRow("GPU", icon: "display", tint: Palette.info, value: gpuText(snapshot))
            }
        } else {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Sistem ölçümleri toplanıyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func statRow(_ title: String, icon: String, tint: Color, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(tint)
                .frame(width: 18, alignment: .center)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .leading)
            Text(value)
                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
    }

    private func gpuText(_ snapshot: SystemSnapshot) -> String {
        let name = snapshot.gpu.name ?? "Algılanmadı"
        return "\(name) · kullanım desteklenmiyor"
    }

    // MARK: - Menü çubuğu ayarları

    private var settings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MENÜ ÇUBUĞUNDA GÖSTER")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                metricToggle(.cpu)
                metricToggle(.memory)
                metricToggle(.network)
            }
            HStack(spacing: 16) {
                metricToggle(.disk)
                metricToggle(.gpu)
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Text("Yenileme")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("Yenileme", selection: $menuBar.refreshInterval) {
                    ForEach(MenuBarModel.intervalOptions, id: \.self) { seconds in
                        Text("\(seconds) sn").tag(seconds)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 170)
                Spacer(minLength: 0)
            }

            Text("GPU kullanım yüzdesi Intel/AMD genel API'siyle ölçülemez; seçilirse “GPU —” gösterilir. Menü çubuğu örneklemesi süreç listesini taramaz.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metricToggle(_ metric: MenuBarMetric) -> some View {
        Toggle(metric.title, isOn: Binding(
            get: { menuBar.metrics.contains(metric) },
            set: { menuBar.setMetric(metric, enabled: $0) }
        ))
        .toggleStyle(.checkbox)
        .font(.caption)
    }

    // MARK: - Alt düğmeler

    private var buttons: some View {
        HStack(spacing: 10) {
            Button {
                openMainWindow()
            } label: {
                Label("MacSuite'ı Aç", systemImage: "macwindow")
            }
            Spacer()
            Button(role: .destructive) {
                NSApp.terminate(nil)
            } label: {
                Label("Çıkış", systemImage: "power")
            }
        }
        .controlSize(.small)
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
