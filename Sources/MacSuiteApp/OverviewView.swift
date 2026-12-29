import Charts
import SwiftUI
import MacSuiteCore

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeader(
                    title: "Genel Bakış",
                    subtitle: "Canlı sistem durumu · her saniye güncellenir",
                    systemImage: "gauge"
                ) {
                    liveBadge
                }

                if let snapshot = model.snapshot {
                    HStack(alignment: .top, spacing: 14) {
                        healthCard
                        chartsCard(snapshot)
                    }
                    metricsGrid(snapshot)
                    topProcessesCard
                } else {
                    loadingCard
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear { model.loadHardware() }
    }

    // MARK: - Yardımcılar

    private func microLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(.secondary)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Palette.hairline)
            .frame(height: 1)
    }

    private var liveBadge: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(Palette.accent)
                .frame(width: 6, height: 6)
            Text("CANLI")
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(Palette.accent)
            Text("1 sn")
                .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Palette.panel, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 1)
        )
    }

    private var loadingCard: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text("Sistem ölçümleri toplanıyor…")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 90)
        .glassCard()
    }

    // MARK: - Sağlık kartı

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 8) {
                microLabel("SİSTEM SAĞLIĞI")
                Spacer()
                if let health = model.healthScore {
                    Badge(text: health.grade, systemImage: "sparkles", tint: healthTint(health.score))
                }
            }

            if let health = model.healthScore {
                HStack(alignment: .center, spacing: 16) {
                    gauge(score: health.score)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(health.factors.isEmpty ? "Her şey yolunda" : "İyileştirme fırsatı var")
                            .font(.system(size: 14, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(health.factors.isEmpty ? "Kritik bir sorun yok." : "\(health.factors.count) etken değerlendirildi.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text("Ölçülebilir kriterlerle")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary.opacity(0.75))
                    }
                    Spacer(minLength: 0)
                }

                if !health.factors.isEmpty {
                    hairline
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(health.factors.prefix(3)) { factor in
                            HStack(alignment: .top, spacing: 8) {
                                RoundedRectangle(cornerRadius: 1, style: .continuous)
                                    .fill(factor.penalty >= 15 ? Palette.danger : Palette.warning)
                                    .frame(width: 2, height: 25)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(factor.title)
                                        .font(.system(size: 11.5, weight: .semibold))
                                    Text("\(factor.detail) (−\(factor.penalty))")
                                        .font(.system(size: 10))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                            }
                        }
                        if health.factors.count > 3 {
                            Text("+\(health.factors.count - 3) etken daha")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                Text("Hesaplanıyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(width: 306, alignment: .leading)
        .glassCard()
    }

    /// Hassas ölçüm cihazı hissi veren tikli gösterge kadranı (renkli halka/parlama yok).
    private func gauge(score: Int) -> some View {
        let activeCount = Int((Double(score) / 100.0 * 48.0).rounded())
        let tint = healthTint(score)
        return ZStack {
            ForEach(0..<48, id: \.self) { index in
                let isMajor = index % 4 == 0
                Capsule()
                    .fill(index < activeCount ? tint : Palette.hairlineStrong)
                    .frame(width: isMajor ? 2 : 1.2, height: isMajor ? 8 : 5)
                    .offset(y: -50)
                    .rotationEffect(.degrees(Double(index) * 7.5))
            }
            Circle()
                .stroke(Palette.hairline, lineWidth: 1)
                .frame(width: 76, height: 76)
            VStack(spacing: -3) {
                Text("\(score)")
                    .font(.system(size: 34, weight: .bold).monospacedDigit())
                Text("/ 100")
                    .font(.system(size: 9, weight: .semibold).monospacedDigit())
                    .tracking(0.5)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 118, height: 118)
    }

    // MARK: - Grafikler

    private func chartsCard(_ snapshot: SystemSnapshot) -> some View {
        let points = model.chartWindow.points(
            live: model.liveHistory,
            persisted: model.persistedHistory,
            now: snapshot.timestamp
        )
        return VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                microLabel("PERFORMANS GEÇMİŞİ")
                Spacer()
                Picker("Pencere", selection: $model.chartWindow) {
                    ForEach(ChartWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 240)
            }

            if points.count < 2 {
                VStack(spacing: 8) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(.secondary.opacity(0.6))
                    Text(model.chartWindow.usesPersistedMinuteSamples
                         ? "Bu pencere için dakikalık kayıtlar biriktikçe grafik dolacak."
                         : "Grafik için birkaç saniyelik ölçüm bekleniyor…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 186)
            } else {
                chartHeader(title: "CPU kullanımı", value: String(format: "%.0f%%", snapshot.cpu.total), tint: Palette.accent)
                cpuChart(points)
                    .frame(height: 82)
                hairline
                chartHeader(title: "Bellek kullanımı", value: ByteFormatter.string(snapshot.memory.usedBytes), tint: Palette.info)
                memoryChart(points)
                    .frame(height: 66)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .glassCard()
    }

    private func chartHeader(title: String, value: String, tint: Color) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(tint)
        }
    }

    private func cpuChart(_ points: [MetricPoint]) -> some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Zaman", point.timestamp),
                y: .value("CPU", point.cpuPercent)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [Palette.accent.opacity(0.20), Palette.accent.opacity(0.01)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            LineMark(
                x: .value("Zaman", point.timestamp),
                y: .value("CPU", point.cpuPercent)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(Palette.accent)
            .lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        .chartYScale(domain: 0...100)
        .chartYAxis { AxisMarks(position: .leading, values: [0, 50, 100]) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
    }

    private func memoryChart(_ points: [MetricPoint]) -> some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Zaman", point.timestamp),
                y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [Palette.info.opacity(0.18), Palette.info.opacity(0.01)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            LineMark(
                x: .value("Zaman", point.timestamp),
                y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(Palette.info)
            .lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
    }

    // MARK: - Metrik ızgarası

    private func metricsGrid(_ snapshot: SystemSnapshot) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 14),
                GridItem(.flexible(), spacing: 14),
                GridItem(.flexible(), spacing: 14)
            ],
            spacing: 14
        ) {
            cpuCard(snapshot)
            memoryCard(snapshot)
            diskCard(snapshot)
            networkCard(snapshot)
            gpuCard(snapshot)
            systemCard(snapshot)
        }
    }

    private func metricCard<Content: View>(
        _ title: String,
        icon: String,
        trailing: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if let trailing {
                    Text(trailing)
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.accent)
            }
            content()
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .glassCard()
    }

    private func bigValue(_ text: String, unit: String? = nil, tint: Color = .primary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(text)
                .font(.system(size: 26, weight: .bold).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            if let unit {
                Text(unit)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private func statPair(_ key: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(key.uppercased())
                .font(.system(size: 8.5, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(.secondary.opacity(0.75))
            Text(value)
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(.primary.opacity(0.9))
                .lineLimit(1)
        }
    }

    private func cpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("CPU", icon: "cpu", trailing: "\(snapshot.info.logicalCores) İŞ PARÇACIĞI") {
            bigValue(String(format: "%.0f%%", snapshot.cpu.total), tint: Palette.accent)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(snapshot.cpu.perCore.enumerated()), id: \.offset) { _, value in
                    let ratio = min(1, max(0, value / 100))
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(ratio >= 0.85 ? Palette.warning : Palette.accent.opacity(ratio > 0 ? 0.92 : 0.22))
                        .frame(width: 6, height: max(3, 30 * ratio))
                }
            }
            .frame(height: 30, alignment: .bottom)
            hairline
            Text("Yük: " + snapshot.info.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func memoryCard(_ snapshot: SystemSnapshot) -> some View {
        let memory = snapshot.memory
        let fraction = memory.totalBytes > 0 ? Double(memory.usedBytes) / Double(memory.totalBytes) : 0
        return metricCard("Bellek", icon: "memorychip", trailing: memory.pressure.rawValue.uppercased()) {
            bigValue(
                ByteFormatter.string(memory.usedBytes),
                unit: "/ \(ByteFormatter.string(memory.totalBytes))"
            )
            GradientProgressBar(value: fraction, tint: memoryPressureTint(memory.pressure), height: 4)
            hairline
            HStack(spacing: 0) {
                statPair("Sıkıştırılmış", ByteFormatter.string(memory.compressedBytes))
                Spacer(minLength: 6)
                statPair("Swap", ByteFormatter.string(memory.swapUsedBytes))
            }
        }
    }

    private func diskCard(_ snapshot: SystemSnapshot) -> some View {
        let disk = snapshot.disk
        let fraction = disk.totalBytes > 0 ? Double(disk.usedBytes) / Double(disk.totalBytes) : 0
        let danger = fraction > 0.9
        return metricCard("Disk", icon: "internaldrive", trailing: "%\(Int((fraction * 100).rounded())) DOLU") {
            bigValue(
                ByteFormatter.string(disk.freeBytes),
                unit: "boş",
                tint: danger ? Palette.danger : .primary
            )
            GradientProgressBar(value: fraction, tint: danger ? Palette.danger : Palette.accent, height: 4)
            hairline
            HStack(spacing: 0) {
                statPair("Okuma", formatSpeed(disk.readBytesPerSecond))
                Spacer(minLength: 6)
                statPair("Yazma", formatSpeed(disk.writeBytesPerSecond))
            }
        }
    }

    private func networkCard(_ snapshot: SystemSnapshot) -> some View {
        let network = snapshot.network
        return metricCard("Ağ", icon: "network", trailing: "TÜM ARAYÜZLER") {
            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("İNDİRME")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↓ \(formatSpeed(network.downloadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold).monospacedDigit())
                        .foregroundStyle(Palette.accent)
                        .lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("YÜKLEME")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↑ \(formatSpeed(network.uploadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold).monospacedDigit())
                        .foregroundStyle(Palette.info)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            hairline
            HStack(spacing: 0) {
                statPair("Alınan", ByteFormatter.string(network.totalReceivedBytes))
                Spacer(minLength: 6)
                statPair("Gönderilen", ByteFormatter.string(network.totalSentBytes))
            }
        }
    }

    private func gpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("GPU", icon: "display", trailing: "API KISITI") {
            Text(snapshot.gpu.name ?? "Algılanmadı")
                .font(.system(size: 16, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            HStack(spacing: 6) {
                if let vram = model.hardwareReport?.gpuVRAM {
                    Badge(text: "VRAM \(vram)", systemImage: "memorychip", tint: Palette.accent)
                }
                if let metal = model.hardwareReport?.gpuMetal {
                    Badge(text: metal, systemImage: "checkmark.seal.fill", tint: Palette.info)
                }
            }
            hairline
            Text("Kullanım yüzdesi Intel/AMD genel API'siyle ölçülemez")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func systemCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("Sistem", icon: "desktopcomputer", trailing: snapshot.info.architecture.uppercased()) {
            Text("macOS \(snapshot.info.macOSVersion)")
                .font(.system(size: 18, weight: .semibold))
                .lineLimit(1)
            Text(snapshot.info.hardwareModel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            hairline
            statPair("Çalışma süresi", formatUptime(snapshot.info.uptime))
        }
    }

    // MARK: - En yoğun işlemler

    private var topProcessesCard: some View {
        let top = Array(model.processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5))
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                microLabel("EN YOĞUN İŞLEMLER")
                Spacer()
                Button("TÜMÜNÜ GÖR") {
                    model.section = .processes
                }
                .buttonStyle(.plain)
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(Palette.accent)
            }

            HStack(spacing: 10) {
                Text("İŞLEM").frame(maxWidth: .infinity, alignment: .leading)
                Text("PID").frame(width: 50, alignment: .trailing)
                Text("CPU").frame(width: 106, alignment: .trailing)
                Text("BELLEK").frame(width: 64, alignment: .trailing)
            }
            .font(.system(size: 8.5, weight: .bold))
            .tracking(1.1)
            .foregroundStyle(.secondary.opacity(0.75))

            hairline

            if top.isEmpty {
                Text("İşlem verisi bekleniyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(top.enumerated()), id: \.element.id) { index, process in
                    HStack(spacing: 10) {
                        Text(String(format: "%02d", index + 1))
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.secondary.opacity(0.7))
                            .frame(width: 20, alignment: .leading)
                        Text(process.name)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(process.pid)")
                            .font(.system(size: 10.5).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 50, alignment: .trailing)
                        HStack(spacing: 7) {
                            GradientProgressBar(value: min(1, process.cpuPercent / 100), tint: Palette.accent, height: 3)
                                .frame(width: 40)
                            Text(String(format: "%.1f%%", process.cpuPercent))
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(process.cpuPercent >= 50 ? Palette.warning : Color.primary.opacity(0.9))
                                .frame(width: 54, alignment: .trailing)
                        }
                        .frame(width: 106, alignment: .trailing)
                        Text(ByteFormatter.string(process.memoryBytes))
                            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 64, alignment: .trailing)
                    }
                    .padding(.vertical, 4.5)
                    if index < top.count - 1 {
                        hairline.opacity(0.62)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}
