import Charts
import SwiftUI
import MacSuiteCore

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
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
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
        .onAppear { model.loadHardware() }
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Genel Bakış")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Canlı sistem durumu · her saniye güncellenir")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                Text("Canlı")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.regularMaterial, in: Capsule())
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text("Sistem ölçümleri toplanıyor…")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
        .glassCard()
    }

    // MARK: - Sağlık + grafikler

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Sistem Sağlığı", systemImage: "heart.text.square.fill")
                .font(.headline)
            if let health = model.healthScore {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(Color.primary.opacity(0.08), lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: CGFloat(health.score) / 100)
                            .stroke(healthTint(health.score), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(health.score)")
                                .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                            Text("/ 100")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 86, height: 86)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(health.grade)
                            .font(.title3.weight(.semibold))
                        Text(health.factors.isEmpty ? "Kritik bir sorun yok." : "\(health.factors.count) etken değerlendirildi.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if !health.factors.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(health.factors) { factor in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(.orange)
                                    .font(.caption)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(factor.title)
                                        .font(.caption.weight(.semibold))
                                    Text("\(factor.detail) (−\(factor.penalty))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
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
        .frame(width: 250, alignment: .leading)
        .glassCard()
    }

    private func chartsCard(_ snapshot: SystemSnapshot) -> some View {
        let points = model.chartWindow.points(
            live: model.liveHistory,
            persisted: model.persistedHistory,
            now: snapshot.timestamp
        )
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Geçmiş", systemImage: "chart.xyaxis.line")
                    .font(.headline)
                Spacer()
                Picker("Pencere", selection: $model.chartWindow) {
                    ForEach(ChartWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 270)
            }

            if points.count < 2 {
                Text(model.chartWindow.usesPersistedMinuteSamples
                     ? "Bu pencere için dakikalık kayıtlar biriktikçe grafik dolacak."
                     : "Grafik için birkaç saniyelik ölçüm bekleniyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
            } else {
                Text("CPU kullanımı (%)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Chart(points) { point in
                    AreaMark(
                        x: .value("Zaman", point.timestamp),
                        y: .value("CPU", point.cpuPercent)
                    )
                    .foregroundStyle(.teal.opacity(0.18))
                    .interpolationMethod(.catmullRom)
                    LineMark(
                        x: .value("Zaman", point.timestamp),
                        y: .value("CPU", point.cpuPercent)
                    )
                    .foregroundStyle(.teal)
                    .interpolationMethod(.catmullRom)
                }
                .chartYScale(domain: 0...100)
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                .frame(height: 105)

                Text("Bellek kullanımı (GB)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Chart(points) { point in
                    LineMark(
                        x: .value("Zaman", point.timestamp),
                        y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
                    )
                    .foregroundStyle(.blue)
                    .interpolationMethod(.catmullRom)
                    AreaMark(
                        x: .value("Zaman", point.timestamp),
                        y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
                    )
                    .foregroundStyle(.blue.opacity(0.15))
                    .interpolationMethod(.catmullRom)
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                .frame(height: 90)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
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
        icon: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func cpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("CPU", icon: "cpu", tint: .teal) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(String(format: "%.0f%%", snapshot.cpu.total))
                    .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                Text("\(snapshot.info.logicalCores) iş parçacığı")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(snapshot.cpu.perCore.enumerated()), id: \.offset) { _, value in
                    Capsule()
                        .fill(Color.teal.opacity(0.85))
                        .frame(width: 14, height: max(3, 38 * value / 100))
                }
            }
            .frame(height: 38, alignment: .bottom)
            Text("Yük ortalaması: \(snapshot.info.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func memoryCard(_ snapshot: SystemSnapshot) -> some View {
        let memory = snapshot.memory
        let fraction = memory.totalBytes > 0 ? Double(memory.usedBytes) / Double(memory.totalBytes) : 0
        return metricCard("Bellek", icon: "memorychip", tint: .blue) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(ByteFormatter.string(memory.usedBytes))
                    .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                Text("/ \(ByteFormatter.string(memory.totalBytes))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(1, max(0, fraction)))
                .tint(memoryPressureTint(memory.pressure))
            Text("Baskı: \(memory.pressure.rawValue) · Sıkıştırılmış: \(ByteFormatter.string(memory.compressedBytes))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("Swap: \(ByteFormatter.string(memory.swapUsedBytes)) / \(ByteFormatter.string(memory.swapTotalBytes))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func diskCard(_ snapshot: SystemSnapshot) -> some View {
        let disk = snapshot.disk
        let fraction = disk.totalBytes > 0 ? Double(disk.usedBytes) / Double(disk.totalBytes) : 0
        return metricCard("Disk", icon: "internaldrive", tint: .orange) {
            Text("\(ByteFormatter.string(disk.freeBytes)) boş")
                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
            ProgressView(value: min(1, max(0, fraction)))
                .tint(fraction > 0.9 ? .red : .orange)
            Text("Okuma: \(formatSpeed(disk.readBytesPerSecond)) · Yazma: \(formatSpeed(disk.writeBytesPerSecond))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("Kullanılan: \(ByteFormatter.string(disk.usedBytes)) / \(ByteFormatter.string(disk.totalBytes))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func networkCard(_ snapshot: SystemSnapshot) -> some View {
        let network = snapshot.network
        return metricCard("Ağ", icon: "network", tint: .purple) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("↓ \(formatSpeed(network.downloadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.green)
                    Text("İndirme")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("↑ \(formatSpeed(network.uploadBytesPerSecond))")
                        .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.blue)
                    Text("Yükleme")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Text("Toplam ↓ \(ByteFormatter.string(network.totalReceivedBytes)) · ↑ \(ByteFormatter.string(network.totalSentBytes))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("Tüm arayüzlerin toplamı; uygulama bazlı ölçüm desteklenmiyor.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func gpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("GPU", icon: "display", tint: .pink) {
            Text(snapshot.gpu.name ?? "Algılanmadı")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .lineLimit(1)
            if let vram = model.hardwareReport?.gpuVRAM {
                Text("VRAM: \(vram)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text("Kullanım: desteklenmiyor (Intel/AMD genel API kısıtı)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func systemCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard("Sistem", icon: "desktopcomputer", tint: .indigo) {
            Text("macOS \(snapshot.info.macOSVersion)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
            Text("\(snapshot.info.hardwareModel) · \(snapshot.info.architecture)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("Çalışma süresi: \(formatUptime(snapshot.info.uptime))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - En yoğun işlemler

    private var topProcessesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("En Yoğun İşlemler", systemImage: "list.number")
                    .font(.headline)
                Spacer()
                Button("Tümünü Gör") { model.section = .processes }
                    .buttonStyle(.link)
                    .font(.subheadline)
            }
            let top = Array(model.processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5))
            if top.isEmpty {
                Text("İşlem verisi bekleniyor…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(top) { process in
                    HStack(spacing: 10) {
                        Text(process.name)
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("PID \(process.pid)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 70, alignment: .trailing)
                        Text(String(format: "%.1f%% CPU", process.cpuPercent))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.teal)
                            .frame(width: 88, alignment: .trailing)
                        Text(ByteFormatter.string(process.memoryBytes))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 72, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}
