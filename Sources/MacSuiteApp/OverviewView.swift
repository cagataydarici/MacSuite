import Charts
import SwiftUI
import MacSuiteCore

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeader(
                    title: L("Genel Bakış", "Overview"),
                    subtitle: L("Canlı sistem durumu · ayarlanan aralıkla güncellenir", "Live system health · refreshes at the selected interval"),
                    systemImage: "gauge",
                    colors: BrandPalette.brand
                ) {
                    liveBadge
                }

                if let snapshot = model.snapshot {
                    heroCard(snapshot)
                    chartsCard(snapshot)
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

    private var liveBadge: some View {
        HStack(spacing: 7) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                let phase = (sin(context.date.timeIntervalSinceReferenceDate * 2.2) + 1) / 2
                ZStack {
                    Circle()
                        .fill(Palette.accent.opacity(0.35 * (1 - phase)))
                        .frame(width: 6 + 8 * phase, height: 6 + 8 * phase)
                    Circle()
                        .fill(Palette.accent)
                        .frame(width: 6, height: 6)
                }
            }
            .frame(width: 14, height: 14)
            Text(L("CANLI", "LIVE"))
                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(Palette.accent)
            Text("\(AppSettings.shared.sampleInterval) \(L("sn", "s"))")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8))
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

    // MARK: - Hero (sağlık orbu + hızlı istatistikler)

    private func heroCard(_ snapshot: SystemSnapshot) -> some View {
        HStack(alignment: .center, spacing: 22) {
            if let health = model.healthScore {
                HealthOrb(score: health.score, grade: health.grade)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("SİSTEM SAĞLIĞI")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.4)
                            .foregroundStyle(.secondary)
                        Badge(text: health.grade, systemImage: "sparkles", tint: healthTint(health.score))
                    }
                    Text(healthHeadline(health))
                        .font(.system(size: 25, weight: .heavy, design: .rounded))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(healthSummary(health))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !health.factors.isEmpty {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(health.factors.prefix(3)) { factor in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(factor.penalty >= 15 ? Palette.danger : Palette.warning)
                                        .padding(.top, 2)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(factor.title)
                                            .font(.system(size: 12, weight: .semibold))
                                        Text("\(factor.detail) (−\(factor.penalty))")
                                            .font(.system(size: 10.5))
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
                        .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            quickStats(snapshot)
                .frame(width: 318)
        }
        .padding(20)
        .glassCard(cornerRadius: 24)
    }

    private func healthHeadline(_ health: HealthScore) -> String {
        switch health.score {
        case 90...100: return "Sistemin mükemmel durumda"
        case 75..<90: return "Sistemin iyi durumda"
        case 55..<75: return "Biraz bakımla daha iyi olur"
        default: return "Acil bakım gerekiyor"
        }
    }

    private func healthSummary(_ health: HealthScore) -> String {
        if health.factors.isEmpty {
            return "Kritik bir sorun yok. Ölçülebilir kriterlerin tamamı sağlıklı görünüyor."
        }
        return "\(health.factors.count) etken değerlendirildi. Ölçülebilir kriterlerden hesaplanır; aşağıdaki adımlar puanı yükseltir."
    }

    private func quickStats(_ snapshot: SystemSnapshot) -> some View {
        let diskTotal = snapshot.disk.totalBytes
        let diskFraction = diskTotal > 0 ? Double(snapshot.disk.usedBytes) / Double(diskTotal) : 0
        let diskDanger = diskFraction > 0.9
        return LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
            spacing: 10
        ) {
            HeroStatChip(
                title: "CPU",
                value: String(format: "%.0f%%", snapshot.cpu.total),
                detail: "\(snapshot.info.logicalCores) iş parçacığı",
                systemImage: "cpu",
                colors: BrandPalette.aqua
            )
            HeroStatChip(
                title: "Bellek",
                value: "\(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes))",
                detail: snapshot.memory.pressure.rawValue,
                systemImage: "memorychip",
                colors: BrandPalette.violetBlue
            )
            HeroStatChip(
                title: "Disk Boş",
                value: ByteFormatter.string(snapshot.disk.freeBytes),
                detail: diskDanger ? "kritik doluluk" : "%\(Int((diskFraction * 100).rounded())) dolu",
                systemImage: "internaldrive",
                colors: diskDanger ? [BrandPalette.coral, BrandPalette.amber] : BrandPalette.sunset,
                valueTint: diskDanger ? Palette.danger : .primary
            )
            HeroStatChip(
                title: "Ağ",
                value: "↓ \(formatSpeed(snapshot.network.downloadBytesPerSecond))",
                detail: "↑ \(formatSpeed(snapshot.network.uploadBytesPerSecond))",
                systemImage: "network",
                colors: BrandPalette.cool
            )
        }
    }

    // MARK: - Grafikler

    private func chartsCard(_ snapshot: SystemSnapshot) -> some View {
        let points = model.chartWindow.points(
            live: model.liveHistory,
            persisted: model.persistedHistory,
            now: snapshot.timestamp
        )
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "chart.xyaxis.line", colors: BrandPalette.violetBlue, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Performans Geçmişi")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text("CPU ve bellek · \(model.chartWindow.title) penceresi")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Picker("Pencere", selection: $model.chartWindow) {
                    ForEach(ChartWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 250)
            }

            if points.count < 2 {
                VStack(spacing: 8) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(Palette.accent.opacity(0.65))
                    Text(model.chartWindow.usesPersistedMinuteSamples
                         ? "Bu pencere için dakikalık kayıtlar biriktikçe grafik dolacak."
                         : "Grafik için birkaç saniyelik ölçüm bekleniyor…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 170)
            } else {
                HStack(spacing: 14) {
                    chartBlock(
                        title: "CPU kullanımı",
                        value: String(format: "%.0f%%", snapshot.cpu.total),
                        tint: BrandPalette.mint
                    ) {
                        cpuChart(points)
                    }
                    chartBlock(
                        title: "Bellek kullanımı",
                        value: ByteFormatter.string(snapshot.memory.usedBytes),
                        tint: BrandPalette.violet
                    ) {
                        memoryChart(points)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .glassCard()
    }

    private func chartBlock<Content: View>(
        title: String,
        value: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(tint)
            }
            content()
        }
        .frame(maxWidth: .infinity)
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
                    colors: [BrandPalette.mint.opacity(0.30), BrandPalette.cyan.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            LineMark(
                x: .value("Zaman", point.timestamp),
                y: .value("CPU", point.cpuPercent)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [BrandPalette.mint, BrandPalette.cyan],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        .chartYScale(domain: 0...100)
        .chartYAxis { AxisMarks(position: .leading, values: [0, 50, 100]) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartPlotStyle { plotArea in
            plotArea
                .background(Color.white.opacity(0.035))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(height: 122)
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
                    colors: [BrandPalette.violet.opacity(0.30), BrandPalette.violet.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            LineMark(
                x: .value("Zaman", point.timestamp),
                y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [BrandPalette.pink, BrandPalette.violet],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartPlotStyle { plotArea in
            plotArea
                .background(Color.white.opacity(0.035))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(height: 122)
    }

    // MARK: - Metrik kartları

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
        subtitle: String,
        icon: String,
        colors: [Color],
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(systemName: icon, colors: colors, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            content()
            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 172, alignment: .topLeading)
        .glassCard(cornerRadius: 20)
    }

    private func bigValue(_ text: String, unit: String? = nil, tint: Color = .primary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(text)
                .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.66)
            if let unit {
                Text(unit)
                    .font(.system(size: 11, weight: .medium))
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
                .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(1)
        }
    }

    private func cpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("CPU", subtitle: "\(snapshot.info.logicalCores) iş parçacığı", icon: "cpu", colors: BrandPalette.aqua) {
            bigValue(String(format: "%.0f%%", snapshot.cpu.total), tint: BrandPalette.mint)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(snapshot.cpu.perCore.enumerated()), id: \.offset) { _, value in
                    let ratio = min(1, max(0, value / 100))
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: ratio >= 0.85 ? BrandPalette.sunset : BrandPalette.aqua,
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 7, height: max(4, 30 * ratio))
                        .shadow(color: BrandPalette.cyan.opacity(0.35), radius: 2.5, x: 0, y: 1)
                }
            }
            .frame(height: 30, alignment: .bottom)
            Text("Yük: " + snapshot.info.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func memoryCard(_ snapshot: SystemSnapshot) -> some View {
        let memory = snapshot.memory
        let fraction = memory.totalBytes > 0 ? Double(memory.usedBytes) / Double(memory.totalBytes) : 0
        return metricCard("Bellek", subtitle: "Baskı: \(memory.pressure.rawValue)", icon: "memorychip", colors: BrandPalette.violetBlue) {
            bigValue(ByteFormatter.string(memory.usedBytes), unit: "/ \(ByteFormatter.string(memory.totalBytes))")
            GradientProgressBar(value: fraction, tint: memoryPressureTint(memory.pressure), height: 5)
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
        return metricCard("Disk", subtitle: "%\(Int((fraction * 100).rounded())) dolu", icon: "internaldrive", colors: BrandPalette.sunset) {
            bigValue(
                ByteFormatter.string(disk.freeBytes),
                unit: "boş",
                tint: danger ? Palette.danger : .primary
            )
            GradientProgressBar(value: fraction, tint: danger ? Palette.danger : BrandPalette.amber, height: 5)
            HStack(spacing: 0) {
                statPair("Okuma", formatSpeed(disk.readBytesPerSecond))
                Spacer(minLength: 6)
                statPair("Yazma", formatSpeed(disk.writeBytesPerSecond))
            }
        }
    }

    private func networkCard(_ snapshot: SystemSnapshot) -> some View {
        let network = snapshot.network
        return metricCard("Ağ", subtitle: "Tüm arayüzler", icon: "network", colors: BrandPalette.cool) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("İNDİRME")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↓ \(formatSpeed(network.downloadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(BrandPalette.mint)
                        .lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("YÜKLEME")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↑ \(formatSpeed(network.uploadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(BrandPalette.cyan)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 0) {
                statPair("Alınan", ByteFormatter.string(network.totalReceivedBytes))
                Spacer(minLength: 6)
                statPair("Gönderilen", ByteFormatter.string(network.totalSentBytes))
            }
        }
    }

    private func gpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("GPU", subtitle: "Kullanım API'si yok", icon: "display", colors: BrandPalette.pinkViolet) {
            Text(snapshot.gpu.name ?? "Algılanmadı")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: 6) {
                if let vram = model.hardwareReport?.gpuVRAM {
                    Badge(text: "VRAM \(vram)", systemImage: "memorychip", tint: BrandPalette.pink)
                }
                if let metal = model.hardwareReport?.gpuMetal {
                    Badge(text: metal, systemImage: "checkmark.seal.fill", tint: BrandPalette.violet)
                }
            }
            Text("Kullanım yüzdesi Intel/AMD genel API'siyle ölçülemez")
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func systemCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("Sistem", subtitle: snapshot.info.architecture, icon: "desktopcomputer", colors: BrandPalette.green) {
            Text("macOS \(snapshot.info.macOSVersion)")
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .lineLimit(1)
            Text(snapshot.info.hardwareModel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            statPair("Çalışma süresi", formatUptime(snapshot.info.uptime))
        }
    }

    // MARK: - En yoğun işlemler

    private var topProcessesCard: some View {
        let top = Array(model.processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5))
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(systemName: "list.number", colors: BrandPalette.cool, size: 32)
                Text("En Yoğun İşlemler")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                Button("Tümünü Gör →") {
                    model.section = .processes
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Palette.accent)
            }

            if top.isEmpty {
                Text("İşlem verisi bekleniyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(top.enumerated()), id: \.element.id) { index, process in
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(
                                LinearGradient(colors: rankGradient(index), startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                            )
                            .shadow(color: rankGradient(index).last?.opacity(0.45) ?? .clear, radius: 4, x: 0, y: 2)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(process.name)
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                            Text("PID \(process.pid)")
                                .font(.system(size: 10).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        GradientProgressBar(value: min(1, process.cpuPercent / 100), tint: BrandPalette.cyan, height: 4)
                            .frame(width: 60)
                        Text(String(format: "%.1f%%", process.cpuPercent))
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundStyle(process.cpuPercent >= 50 ? Palette.warning : BrandPalette.mint)
                            .frame(width: 58, alignment: .trailing)
                        Text(ByteFormatter.string(process.memoryBytes))
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 64, alignment: .trailing)
                    }
                    .padding(.vertical, 4)
                    if index < top.count - 1 {
                        Rectangle()
                            .fill(Palette.hairline)
                            .frame(height: 1)
                            .opacity(0.6)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private func rankGradient(_ index: Int) -> [Color] {
        switch index {
        case 0: return BrandPalette.sunset
        case 1: return BrandPalette.cool
        case 2: return BrandPalette.violetBlue
        case 3: return BrandPalette.pinkViolet
        default: return BrandPalette.aqua
        }
    }
}

// MARK: - Sağlık orbu

struct HealthOrb: View {
    let score: Int
    let grade: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotate = false

    private var tint: Color { healthTint(score) }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [tint.opacity(0.30), .clear],
                        center: .center,
                        startRadius: 12,
                        endRadius: 108
                    )
                )
                .frame(width: 224, height: 224)

            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 14)
                .frame(width: 166, height: 166)

            Circle()
                .trim(from: 0, to: CGFloat(score) / 100)
                .stroke(
                    AngularGradient(
                        colors: [tint.opacity(0.55), tint, Color.white.opacity(0.95), tint],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 166, height: 166)
                .shadow(color: tint.opacity(0.65), radius: 12, x: 0, y: 0)
                .animation(.easeOut(duration: 0.8), value: score)

            Circle()
                .stroke(Color.white.opacity(0.18), style: StrokeStyle(lineWidth: 1.2, dash: [2, 7]))
                .frame(width: 192, height: 192)
                .rotationEffect(.degrees(rotate ? 360 : 0))

            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.11), Color.white.opacity(0.02)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 128, height: 128)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))

            VStack(spacing: -2) {
                Text("\(score)")
                    .font(.system(size: 48, weight: .heavy, design: .rounded).monospacedDigit())
                Text("/ 100")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .tracking(0.6)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 204, height: 204)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 26).repeatForever(autoreverses: false)) {
                rotate = true
            }
        }
    }
}

// MARK: - Hero istatistik çipi

struct HeroStatChip: View {
    let title: String
    let value: String
    let detail: String
    let systemImage: String
    let colors: [Color]
    var valueTint: Color = .primary

    var body: some View {
        HStack(spacing: 9) {
            IconTile(systemName: systemImage, colors: colors, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(title.uppercased())
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(valueTint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
        )
    }
}
