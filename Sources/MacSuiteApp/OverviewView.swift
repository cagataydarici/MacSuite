import Charts
import SwiftUI
import MacSuiteCore

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if let snapshot = model.snapshot {
                    quickActions(snapshot)
                    heroCard(snapshot)
                    insightsRow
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
        .onAppear {
            model.loadHardware()
            model.refreshHistory()
            model.refreshAuditLog()
            model.refreshQuarantine()
        }
    }

    // MARK: - Başlık

    private var header: some View {
        PageHeader(
            title: L("Genel Bakış", "Overview"),
            subtitle: L(
                "Komuta merkezi · canlı sistem sağlığı, performans ve hızlı aksiyonlar",
                "Command center · live system health, performance and quick actions"
            ),
            systemImage: "gauge",
            colors: BrandPalette.brand
        ) {
            HStack(spacing: 10) {
                liveBadge
                Button {
                    model.section = .reports
                } label: {
                    Label(L("Rapor", "Report"), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.accent))
                .help(L("Raporlar sayfasını aç", "Open Reports"))
            }
        }
    }

    private var liveBadge: some View {
        HStack(spacing: 7) {
            LivePulseDot()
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
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.42), Palette.accent.opacity(0.22), Color.white.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.8
            )
        )
    }

    private var loadingCard: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text(L("Sistem ölçümleri toplanıyor…", "Collecting system metrics…"))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 90)
        .glassCard()
    }

    // MARK: - Hızlı aksiyonlar

    private func quickActions(_ snapshot: SystemSnapshot) -> some View {
        let duplicateCount = (model.duplicateResult?.duplicateFileCount ?? 0) + (model.duplicateResult?.similarFileCount ?? 0)
        return HStack(spacing: 12) {
            QuickActionTile(
                title: L("Akıllı Taraç", "Smart Scan"),
                caption: model.isSmartScanning
                    ? L("Taranıyor…", "Scanning…")
                    : (model.report.totalBytes > 0
                        ? "\(ByteFormatter.string(model.report.totalBytes)) \(L("temizlenebilir", "reclaimable"))"
                        : L("Kapsamlı sistem taraması", "Comprehensive system scan")),
                systemImage: "sparkles",
                colors: BrandPalette.sunset,
                isPrimary: true
            ) {
                model.section = .dashboard
                model.startSmartScan()
            }
            QuickActionTile(
                title: L("Yinelenenler", "Duplicates"),
                caption: duplicateCount > 0
                    ? L("\(duplicateCount) aday dosya", "\(duplicateCount) candidate file(s)")
                    : L("Birebir + benzer fotoğraf", "Exact + similar photos"),
                systemImage: "doc.on.doc",
                colors: BrandPalette.cool
            ) {
                model.section = .duplicates
            }
            QuickActionTile(
                title: L("Karantina", "Quarantine"),
                caption: model.quarantineEntries.isEmpty
                    ? L("Arşiv boş", "Archive empty")
                    : L("\(model.quarantineEntries.count) öğe · \(ByteFormatter.string(model.quarantineTotalBytes))", "\(model.quarantineEntries.count) item(s) · \(ByteFormatter.string(model.quarantineTotalBytes))"),
                systemImage: "archivebox",
                colors: BrandPalette.lagoon
            ) {
                model.section = .quarantine
            }
            QuickActionTile(
                title: L("Sistem Geçmişi", "System History"),
                caption: model.systemHistory.isEmpty
                    ? L("Anlık görüntüler", "Snapshots")
                    : L("\(model.systemHistory.count) kayıt · 7 gün", "\(model.systemHistory.count) record(s) · 7 days"),
                systemImage: "waveform.path.ecg",
                colors: BrandPalette.obsidian
            ) {
                model.section = .history
            }
        }
    }

    // MARK: - Hero (sağlık orbu + etkenler + canlı çipler)

    private func heroCard(_ snapshot: SystemSnapshot) -> some View {
        HStack(alignment: .center, spacing: 16) {
            if let health = model.healthScore {
                HealthOrb(score: health.score, grade: health.grade)

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) {
                        Text(L("SİSTEM SAĞLIĞI", "SYSTEM HEALTH"))
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(Palette.accent)
                            .lineLimit(1)
                        Badge(text: health.grade, systemImage: "sparkles", tint: healthTint(health.score))
                            .fixedSize()
                        Spacer(minLength: 0)
                    }
                    Text(healthHeadline(health))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                    Text(healthSummary(health))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !health.factors.isEmpty {
                        VStack(spacing: 5) {
                            ForEach(health.factors.prefix(3)) { factor in
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(factor.penalty >= 15 ? Palette.danger : Palette.warning)
                                        .frame(width: 22, height: 22)
                                        .background(
                                            (factor.penalty >= 15 ? Palette.danger : Palette.warning).opacity(0.14),
                                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        )
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(shortFactorTitle(factor.title))
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                        Text(factor.detail)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                    }
                                    Spacer(minLength: 6)
                                    Text("−\(factor.penalty)")
                                        .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(factor.penalty >= 15 ? Palette.danger : Palette.warning)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2.5)
                                        .background((factor.penalty >= 15 ? Palette.danger : Palette.warning).opacity(0.12), in: Capsule())
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.7)
                                )
                            }
                            if health.factors.count > 3 {
                                Text(L("+\(health.factors.count - 3) etken daha", "+\(health.factors.count - 3) more factor(s)"))
                                    .font(.system(size: 9.5, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 4)
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            quickStats(snapshot)
                .frame(width: 300)
        }
        .padding(18)
        .glassCard(cornerRadius: 24, tint: Palette.accent)
    }

    private func healthHeadline(_ health: HealthScore) -> String {
        switch health.score {
        case 90...100: return L("Sistemin mükemmel durumda", "Your system is in excellent shape")
        case 75..<90: return L("Sistemin iyi durumda", "Your system is in good shape")
        case 55..<75: return L("Biraz bakımla daha iyi olur", "A little maintenance will help")
        default: return L("Acil bakım gerekiyor", "Immediate maintenance needed")
        }
    }

    private func shortFactorTitle(_ title: String) -> String {
        if title.hasPrefix("Disk neredeyse") { return L("Disk neredeyse dolu", "Disk nearly full") }
        if title.hasPrefix("Temizlenebilir önbellek") { return L("Temizlenebilir önbellek", "Reclaimable cache") }
        return title
    }

    private func healthSummary(_ health: HealthScore) -> String {
        if health.factors.isEmpty {
            return L("Kritik bir sorun yok. Ölçülebilir kriterlerin tamamı sağlıklı görünüyor.", "No critical issues. Every measurable criterion looks healthy.")
        }
        return L(
            "\(health.factors.count) etken değerlendirildi. Puan ölçülebilir kriterlerden hesaplanır; aşağıdaki adımlar puanı yükseltir.",
            "\(health.factors.count) factor(s) evaluated. The score is computed from measurable criteria; the steps below raise it."
        )
    }

    private func quickStats(_ snapshot: SystemSnapshot) -> some View {
        let diskTotal = snapshot.disk.totalBytes
        let diskFraction = diskTotal > 0 ? Double(snapshot.disk.usedBytes) / Double(diskTotal) : 0
        let diskDanger = diskFraction > 0.9
        let cpuSeries = Array(model.liveHistory.suffix(40)).map(\.cpuPercent)
        let netSeries = Array(model.liveHistory.suffix(40)).map(\.downloadBytesPerSecond)
        let memFraction = snapshot.memory.totalBytes > 0 ? Double(snapshot.memory.usedBytes) / Double(snapshot.memory.totalBytes) : 0
        return LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
            spacing: 10
        ) {
            HeroStatChip(
                title: "CPU",
                value: String(format: "%.0f%%", snapshot.cpu.total),
                detail: L("\(snapshot.info.logicalCores) iş parçacığı", "\(snapshot.info.logicalCores) threads"),
                systemImage: "cpu",
                colors: BrandPalette.aqua,
                sparkline: cpuSeries
            )
            HeroStatChip(
                title: L("Bellek", "Memory"),
                value: "\(ByteFormatter.string(snapshot.memory.usedBytes)) / \(ByteFormatter.string(snapshot.memory.totalBytes))",
                detail: "\(L("Baskı", "Pressure")): \(snapshot.memory.pressure.rawValue)",
                systemImage: "memorychip",
                colors: BrandPalette.violetBlue,
                progress: memFraction
            )
            HeroStatChip(
                title: L("Disk Boş", "Disk Free"),
                value: ByteFormatter.string(snapshot.disk.freeBytes),
                detail: diskDanger ? L("kritik doluluk", "critically full") : L("%\(Int((diskFraction * 100).rounded())) dolu", "\(Int((diskFraction * 100).rounded()))% used"),
                systemImage: "internaldrive",
                colors: diskDanger ? [BrandPalette.garnet, BrandPalette.rose] : BrandPalette.sunset,
                valueTint: diskDanger ? Palette.danger : .primary,
                progress: diskFraction
            )
            HeroStatChip(
                title: L("Ağ", "Network"),
                value: "↓ \(formatSpeed(snapshot.network.downloadBytesPerSecond))",
                detail: "↑ \(formatSpeed(snapshot.network.uploadBytesPerSecond))",
                systemImage: "network",
                colors: BrandPalette.cool,
                sparkline: netSeries
            )
        }
    }

    // MARK: - Akıllı Öneriler & Son Aktiviteler

    private var insightsRow: some View {
        HStack(alignment: .top, spacing: 14) {
            recommendationsPanel
            activityPanel
        }
    }

    private var recommendationsPanel: some View {
        let recommendations = Array(model.recommendations.prefix(4))
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 9) {
                IconTile(systemName: "sparkles", colors: BrandPalette.sunset, size: 28)
                VStack(alignment: .leading, spacing: 0) {
                    Text(L("Akıllı Öneriler", "Smart Recommendations"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("Gerçek tarama verisinden öncelikli fırsatlar", "Prioritized opportunities from real scan data"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button {
                    model.section = .dashboard
                    model.startSmartScan()
                } label: {
                    Label(L("Akıllı Tara", "Smart Scan"), systemImage: "sparkles")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.accent))
                .disabled(model.isSmartScanning)
                .opacity(model.isSmartScanning ? 0.55 : 1)
            }
            if recommendations.isEmpty {
                StateView(
                    icon: "checkmark.seal",
                    title: L("Öneri bekleniyor", "No recommendations yet"),
                    message: L(
                        "Akıllı Taraç çalıştırarak gerçek önbellek, log, geliştirici ve büyük dosya fırsatlarını ortaya çıkar.",
                        "Run Smart Scan to surface real cache, log, developer and large-file opportunities."
                    ),
                    tint: BrandPalette.steel,
                    compact: true
                )
            } else {
                VStack(spacing: 5) {
                    ForEach(recommendations) { recommendation in
                        RecommendationRow(recommendation: recommendation) {
                            navigate(to: recommendation.target)
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(tint: BrandPalette.champagne)
    }

    private var activityPanel: some View {
        let activities = recentActivities
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 9) {
                IconTile(systemName: "clock.arrow.circlepath", colors: BrandPalette.obsidian, size: 28)
                VStack(alignment: .leading, spacing: 0) {
                    Text(L("Son Aktiviteler", "Recent Activity"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("Temizlik, tarama ve denetim kayıtları", "Cleanup, scan and audit records"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            if activities.isEmpty {
                StateView(
                    icon: "clock",
                    title: L("Henüz aktivite yok", "No activity yet"),
                    message: L(
                        "Temizlik, tarama veya rapor işlemleri burada görünür.",
                        "Cleanup, scan or report actions appear here."
                    ),
                    tint: BrandPalette.steel,
                    compact: true
                )
            } else {
                VStack(spacing: 6) {
                    ForEach(activities) { item in
                        ActivityRow(item: item)
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 292, alignment: .leading)
        .glassCard()
    }

    private var recentActivities: [OverviewActivity] {
        var items: [OverviewActivity] = []
        for entry in model.history {
            items.append(OverviewActivity(
                date: entry.date,
                title: "\(entry.name) · \(entry.status.title)",
                subtitle: "\(entry.category.title) · \(ByteFormatter.string(entry.byteSize))",
                systemImage: entry.status == .quarantined ? "archivebox.fill" : "sparkles",
                success: entry.status != .failed
            ))
        }
        for record in model.auditLogRecords {
            let title: String
            let icon: String
            switch record.operation {
            case "smartscan.complete":
                title = L("Akıllı Taraç tamamlandı", "Smart Scan completed"); icon = "sparkles"
            case "report.export":
                title = L("Rapor dışa aktarıldı", "Report exported"); icon = "square.and.arrow.up"
            case "privacy.quarantine":
                title = L("Gizlilik önbelleği taşındı", "Privacy cache moved"); icon = "hand.raised.fill"
            case "quarantine.restore":
                title = L("Karantinadan geri yüklendi", "Restored from Quarantine"); icon = "arrow.uturn.backward"
            case "quarantine.purge", "quarantine.purgeAll":
                title = L("Karantinadan kalıcı silindi", "Purged from Quarantine"); icon = "archivebox"
            case "duplicates.trash", "duplicates.quarantine":
                title = L("Yinelenenler taşındı", "Duplicates moved"); icon = "doc.on.doc"
            case "app.uninstall":
                title = L("Uygulama kaldırıldı", "App uninstalled"); icon = "square.stack.3d.up"
            case "process.terminate":
                title = L("İşlem sonlandırıldı", "Process terminated"); icon = "xmark.octagon"
            case "startup.enable", "startup.disable":
                title = L("Başlangıç öğesi güncellendi", "Startup item updated"); icon = "power"
            default:
                title = record.operation; icon = "gearshape"
            }
            items.append(OverviewActivity(
                date: record.date,
                title: title,
                subtitle: record.detail,
                systemImage: icon,
                success: record.success
            ))
        }
        return Array(items.sorted { $0.date > $1.date }.prefix(4))
    }

    private func navigate(to target: RecommendationTarget) {
        switch target {
        case .cache: model.section = .cache
        case .logs: model.section = .logs
        case .developer: model.section = .developer
        case .trash: model.section = .trash
        case .duplicates: model.section = .duplicates
        case .storage: model.section = .storage
        case .quarantine: model.section = .quarantine
        }
    }

    // MARK: - Grafikler

    private func chartsCard(_ snapshot: SystemSnapshot) -> some View {
        let points = model.chartWindow.points(
            live: model.liveHistory,
            persisted: model.persistedHistory,
            now: snapshot.timestamp
        )
        let cpuValues = points.map(\.cpuPercent)
        let memValues = points.map { Double($0.memoryUsedBytes) / 1_073_741_824 }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "chart.xyaxis.line", colors: BrandPalette.quartz, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Performans Geçmişi", "Performance History"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("CPU ve bellek · \(model.chartWindow.title) penceresi", "CPU and memory · \(model.chartWindow.title) window"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                GlassSegmentedControl(
                    options: ChartWindow.allCases.map { ($0.title, $0) },
                    selection: $model.chartWindow,
                    tint: BrandPalette.sunset
                )
            }

            if points.count < 2 {
                VStack(spacing: 8) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(Palette.accent.opacity(0.65))
                    Text(model.chartWindow.usesPersistedMinuteSamples
                         ? L("Bu pencere için dakikalık kayıtlar biriktikçe grafik dolacak.", "This window fills in as minute samples accumulate.")
                         : L("Grafik için birkaç saniyelik ölçüm bekleniyor…", "Waiting a few seconds of samples for the chart…"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 170)
            } else {
                HStack(spacing: 14) {
                    chartBlock(
                        title: L("CPU kullanımı", "CPU usage"),
                        value: String(format: "%.0f%%", snapshot.cpu.total),
                        average: averageText(cpuValues, format: "%.0f%%"),
                        peak: peakText(cpuValues, format: "%.0f%%"),
                        tint: BrandPalette.mint
                    ) {
                        cpuChart(points, average: average(cpuValues))
                    }
                    chartBlock(
                        title: L("Bellek kullanımı", "Memory usage"),
                        value: ByteFormatter.string(snapshot.memory.usedBytes),
                        average: averageText(memValues, format: "%.1f GB"),
                        peak: peakText(memValues, format: "%.1f GB"),
                        tint: BrandPalette.violet
                    ) {
                        memoryChart(points, average: average(memValues), maxGB: max(Double(snapshot.memory.totalBytes) / 1_073_741_824, memValues.max() ?? 1))
                    }
                }
            }

            Divider().opacity(0.5)

            HStack(spacing: 0) {
                liveStrip(icon: "arrow.down.circle.fill", label: L("Ağ Giriş", "Net In"), value: "↓ \(formatSpeed(snapshot.network.downloadBytesPerSecond))", detail: "↑ \(formatSpeed(snapshot.network.uploadBytesPerSecond))", tint: BrandPalette.teal)
                stripDivider
                liveStrip(icon: "internaldrive.fill", label: L("Disk G/Ç", "Disk I/O"), value: "R \(formatSpeed(snapshot.disk.readBytesPerSecond))", detail: "W \(formatSpeed(snapshot.disk.writeBytesPerSecond))", tint: BrandPalette.champagne)
                stripDivider
                liveStrip(icon: "list.number", label: L("İşlem", "Processes"), value: "\(model.processes.count)", detail: L("\(model.healthScore?.score ?? 0)/100 sağlık", "\(model.healthScore?.score ?? 0)/100 health"), tint: BrandPalette.steel)
                stripDivider
                liveStrip(icon: "clock.fill", label: L("Çalışma", "Uptime"), value: formatUptime(snapshot.info.uptime), detail: snapshot.info.architecture, tint: BrandPalette.steel)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .glassCard()
    }

    private var stripDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.10))
            .frame(width: 1, height: 28)
            .padding(.horizontal, 12)
    }

    private func liveStrip(icon: String, label: String, value: String, detail: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(label.uppercased())
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                Text(detail)
                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func average(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    private func averageText(_ values: [Double], format: String) -> String {
        "\(L("Ort", "Avg")) \(String(format: format, average(values)))"
    }

    private func peakText(_ values: [Double], format: String) -> String {
        "\(L("Tepe", "Peak")) \(String(format: format, values.max() ?? 0))"
    }

    private func chartBlock<Content: View>(
        title: String,
        value: String,
        average: String,
        peak: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(tint)
                Spacer()
                Text(average)
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.055), in: Capsule())
                Text(peak)
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.055), in: Capsule())
            }
            content()
        }
        .frame(maxWidth: .infinity)
    }

    private func cpuChart(_ points: [MetricPoint], average: Double) -> some View {
        Chart {
            ForEach(points) { point in
                AreaMark(
                    x: .value("Zaman", point.timestamp),
                    y: .value("CPU", point.cpuPercent)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [BrandPalette.mint.opacity(0.32), BrandPalette.cyan.opacity(0.02)],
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
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
            RuleMark(y: .value("Ort", average))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                .foregroundStyle(Color.white.opacity(0.28))
        }
        .chartYScale(domain: 0...100)
        .chartYAxis { AxisMarks(position: .leading, values: [0, 25, 50, 75, 100]) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartPlotStyle { plotArea in
            plotArea
                .background(Color.black.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .frame(height: 142)
    }

    private func memoryChart(_ points: [MetricPoint], average: Double, maxGB: Double) -> some View {
        Chart {
            ForEach(points) { point in
                AreaMark(
                    x: .value("Zaman", point.timestamp),
                    y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [BrandPalette.violet.opacity(0.32), BrandPalette.violet.opacity(0.02)],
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
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
            RuleMark(y: .value("Ort", average))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                .foregroundStyle(Color.white.opacity(0.28))
        }
        .chartYScale(domain: 0...max(maxGB, 1))
        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) }
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
        .chartPlotStyle { plotArea in
            plotArea
                .background(Color.black.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .frame(height: 142)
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
                        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary.opacity(0.82))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            content()
            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 192, alignment: .topLeading)
        .glassCard(cornerRadius: 20)
    }

    private func bigValue(_ text: String, unit: String? = nil, tint: Color = .primary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(text)
                .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
            if let unit {
                Text(unit)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private func metricTile(label: String, value: String, tint: Color = .secondary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.9)
                .foregroundStyle(.secondary.opacity(0.75))
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6)
        )
    }

    private func cpuCard(_ snapshot: SystemSnapshot) -> some View {
        let peak = snapshot.cpu.perCore.max() ?? 0
        return metricCard(
            "CPU",
            subtitle: "\(snapshot.info.logicalCores) \(L("iş parçacığı", "threads")) · \(L("en yoğun", "peak")) %\(Int(peak.rounded()))",
            icon: "cpu",
            colors: BrandPalette.aqua
        ) {
            bigValue(String(format: "%.0f%%", snapshot.cpu.total), tint: snapshot.cpu.total >= 85 ? Palette.danger : Palette.accent)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(snapshot.cpu.perCore.enumerated()), id: \.offset) { index, value in
                    let ratio = min(1, max(0, value / 100))
                    VStack(spacing: 3) {
                        Capsule()
                            .fill(Color.white.opacity(0.07))
                            .frame(height: 34)
                            .overlay(alignment: .bottom) {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: ratio >= 0.85 ? BrandPalette.sunset : BrandPalette.aqua,
                                            startPoint: .bottom,
                                            endPoint: .top
                                        )
                                    )
                                    .frame(height: max(4, 34 * ratio))
                                    .shadow(color: BrandPalette.champagne.opacity(0.30), radius: 2.5, x: 0, y: 1)
                            }
                        Text("\(index)")
                            .font(.system(size: 7, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.secondary.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 46, alignment: .bottom)
            HStack(spacing: 5) {
                ForEach(Array(snapshot.info.loadAverage.prefix(3).enumerated()), id: \.offset) { index, value in
                    metricTile(
                        label: ["1 dk", "5 dk", "15 dk"][min(index, 2)],
                        value: String(format: "%.2f", value)
                    )
                }
            }
        }
    }

    private func memoryCard(_ snapshot: SystemSnapshot) -> some View {
        let memory = snapshot.memory
        let fraction = memory.totalBytes > 0 ? Double(memory.usedBytes) / Double(memory.totalBytes) : 0
        return metricCard(
            L("Bellek", "Memory"),
            subtitle: "\(L("Baskı", "Pressure")): \(memory.pressure.rawValue)",
            icon: "memorychip",
            colors: BrandPalette.violetBlue
        ) {
            bigValue(ByteFormatter.string(memory.usedBytes), unit: "/ \(ByteFormatter.string(memory.totalBytes))")
            GradientProgressBar(value: fraction, tint: memoryPressureTint(memory.pressure), height: 6)
            HStack(spacing: 5) {
                metricTile(label: L("Sıkıştırılmış", "Compressed"), value: ByteFormatter.string(memory.compressedBytes))
                metricTile(label: "Swap", value: ByteFormatter.string(memory.swapUsedBytes))
                metricTile(label: L("Boş", "Free"), value: ByteFormatter.string(memory.freeBytes))
            }
        }
    }

    private func diskCard(_ snapshot: SystemSnapshot) -> some View {
        let disk = snapshot.disk
        let fraction = disk.totalBytes > 0 ? Double(disk.usedBytes) / Double(disk.totalBytes) : 0
        let danger = fraction > 0.9
        return metricCard(
            L("Disk", "Disk"),
            subtitle: "%\(Int((fraction * 100).rounded())) \(L("dolu", "used"))",
            icon: "internaldrive",
            colors: danger ? [BrandPalette.garnet, BrandPalette.rose] : BrandPalette.sunset
        ) {
            bigValue(
                ByteFormatter.string(disk.freeBytes),
                unit: L("boş", "free"),
                tint: danger ? Palette.danger : .primary
            )
            GradientProgressBar(value: fraction, tint: danger ? Palette.danger : BrandPalette.champagne, height: 6)
            HStack(spacing: 5) {
                metricTile(label: L("Okuma", "Read"), value: formatSpeed(disk.readBytesPerSecond))
                metricTile(label: L("Yazma", "Write"), value: formatSpeed(disk.writeBytesPerSecond))
                metricTile(
                    label: "SMART",
                    value: model.hardwareReport?.disk.smartStatus ?? "—",
                    tint: model.hardwareReport?.disk.smartStatus == "Verified" ? Palette.success : Palette.warning
                )
            }
        }
    }

    private func networkCard(_ snapshot: SystemSnapshot) -> some View {
        let network = snapshot.network
        return metricCard(
            L("Ağ", "Network"),
            subtitle: L("Tüm arayüzler · canlı", "All interfaces · live"),
            icon: "network",
            colors: BrandPalette.cool
        ) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("İNDİRME", "DOWNLOAD"))
                        .font(.system(size: 8, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↓ \(formatSpeed(network.downloadBytesPerSecond))")
                        .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(BrandPalette.mint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("YÜKLEME", "UPLOAD"))
                        .font(.system(size: 8, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(.secondary.opacity(0.75))
                    Text("↑ \(formatSpeed(network.uploadBytesPerSecond))")
                        .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(BrandPalette.cyan)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            SparklineView(
                values: Array(model.liveHistory.suffix(40)).map(\.downloadBytesPerSecond),
                tint: BrandPalette.teal,
                lineWidth: 1.5
            )
            .frame(height: 22)
            HStack(spacing: 5) {
                metricTile(label: L("Alınan", "Received"), value: ByteFormatter.string(network.totalReceivedBytes))
                metricTile(label: L("Gönderilen", "Sent"), value: ByteFormatter.string(network.totalSentBytes))
            }
        }
    }

    private func gpuCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard(
            "GPU",
            subtitle: L("Kullanım API'si yok", "No usage API"),
            icon: "display",
            colors: BrandPalette.pinkViolet
        ) {
            Text(snapshot.gpu.name ?? L("Algılanmadı", "Not detected"))
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            HStack(spacing: 6) {
                if let vram = model.hardwareReport?.gpuVRAM {
                    Badge(text: "VRAM \(vram)", systemImage: "memorychip", tint: BrandPalette.pink)
                }
                if let metal = model.hardwareReport?.gpuMetal {
                    Badge(text: metal, systemImage: "checkmark.seal.fill", tint: BrandPalette.champagne)
                }
            }
            HStack(spacing: 5) {
                metricTile(label: L("Kullanım", "Usage"), value: "—")
                metricTile(label: L("Durum", "Status"), value: L("Ölçülemiyor", "Unsupported"))
            }
            Text(L("Kullanım yüzdesi Intel/AMD genel API'siyle ölçülemez; sahte değer gösterilmez.", "Usage percentage cannot be measured via public Intel/AMD APIs; no fake value is shown."))
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func systemCard(_ snapshot: SystemSnapshot) -> some View {
        metricCard(
            L("Sistem", "System"),
            subtitle: snapshot.info.architecture,
            icon: "desktopcomputer",
            colors: BrandPalette.green
        ) {
            Text("macOS \(snapshot.info.macOSVersion)")
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .lineLimit(1)
            Text(snapshot.info.hardwareModel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            HStack(spacing: 5) {
                metricTile(label: L("Çalışma süresi", "Uptime"), value: formatUptime(snapshot.info.uptime))
                metricTile(label: L("Güvenlik", "Security"), value: model.securityWarningCount > 0 ? L("\(model.securityWarningCount) uyarı", "\(model.securityWarningCount) warn") : L("Uygun", "OK"), tint: model.securityWarningCount > 0 ? Palette.warning : Palette.success)
            }
        }
    }

    // MARK: - En yoğun işlemler

    private var topProcessesCard: some View {
        let top = Array(model.processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(6))
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(systemName: "list.number", colors: BrandPalette.cool, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("En Yoğun İşlemler", "Top Processes"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("CPU kullanımına göre ilk 6 · canlı", "Top 6 by CPU usage · live"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    model.section = .processes
                } label: {
                    Label(L("Tümünü Gör", "View All"), systemImage: "arrow.up.right")
                }
                .buttonStyle(GlassButtonStyle())
            }

            if top.isEmpty {
                Text(L("İşlem verisi bekleniyor…", "Waiting for process data…"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 10) {
                    Text(L("İŞLEM", "PROCESS"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(L("BELLEK", "MEMORY"))
                        .frame(width: 78, alignment: .trailing)
                    Text("CPU")
                        .frame(width: 140, alignment: .trailing)
                }
                .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(.secondary.opacity(0.75))
                .padding(.horizontal, 12)
                .padding(.top, 2)

                VStack(spacing: 4) {
                    ForEach(Array(top.enumerated()), id: \.element.id) { index, process in
                        TopProcessRow(process: process, rank: index + 1)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}

// MARK: - Sağlık orbu (mühendislik hissi veren çok halkalı)

struct HealthOrb: View {
    let score: Int
    let grade: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotate = false

    private var tint: Color { healthTint(score) }
    private let orbSize: CGFloat = 224

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [tint.opacity(0.26), tint.opacity(0.05), .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: orbSize * 0.55
                    )
                )
                .frame(width: orbSize + 28, height: orbSize + 28)

            // Dış tik halkası (72 tik) — skor oranı kadar aktif
            Canvas(opaque: false, colorMode: .nonLinear, rendersAsynchronously: true) { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let activeTicks = Int((Double(score) / 100.0 * 72).rounded())
                for index in 0..<72 {
                    let angle = Double(index) / 72.0 * 360.0
                    let active = index < activeTicks
                    let length: CGFloat = index % 6 == 0 ? 8 : 5
                    let radius = size.width / 2 - length / 2 - 2
                    var path = Path()
                    let radians = (angle - 90) * .pi / 180
                    let inner = CGPoint(x: center.x + cos(radians) * (radius - length / 2), y: center.y + sin(radians) * (radius - length / 2))
                    let outer = CGPoint(x: center.x + cos(radians) * (radius + length / 2), y: center.y + sin(radians) * (radius + length / 2))
                    path.move(to: inner)
                    path.addLine(to: outer)
                    context.stroke(
                        path,
                        with: .color(active ? tint.opacity(0.82) : Color.white.opacity(0.11)),
                        style: StrokeStyle(lineWidth: index % 6 == 0 ? 1.7 : 1.1, lineCap: .round)
                    )
                }
            }
            .frame(width: orbSize, height: orbSize)

            // Dönen kesikli dış çember
            Circle()
                .stroke(Color.white.opacity(0.18), style: StrokeStyle(lineWidth: 1.1, dash: [2, 8]))
                .frame(width: orbSize - 34, height: orbSize - 34)
                .rotationEffect(.degrees(rotate ? 360 : 0))

            // Alt halka
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 12)
                .frame(width: 156, height: 156)

            // Sağlık yayı
            Circle()
                .trim(from: 0, to: CGFloat(score) / 100)
                .stroke(
                    AngularGradient(
                        colors: [tint.opacity(0.48), tint, Color.white.opacity(0.95), tint],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 156, height: 156)
                .shadow(color: tint.opacity(0.60), radius: 11, x: 0, y: 0)
                .animation(.easeOut(duration: 0.8), value: score)

            // Yay ucundaki ışıklı nokta
            Circle()
                .fill(Color.white)
                .frame(width: 7, height: 7)
                .shadow(color: tint.opacity(0.9), radius: 5)
                .offset(y: -78)
                .rotationEffect(.degrees(Double(score) / 100 * 360))
                .opacity(score > 0 ? 1 : 0)
                .animation(.easeOut(duration: 0.8), value: score)

            // İç cam disk
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.13), Color.white.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .frame(width: 122, height: 122)
            .shadow(color: Color.black.opacity(0.25), radius: 12, x: 0, y: 6)

            VStack(spacing: -3) {
                Text("\(score)")
                    .font(.system(size: 47, weight: .heavy, design: .rounded).monospacedDigit())
                    .shadow(color: Color.black.opacity(0.22), radius: 3, x: 0, y: 2)
                Text("/ 100")
                    .font(.system(size: 9.5, weight: .heavy, design: .rounded).monospacedDigit())
                    .tracking(1.0)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: orbSize, height: orbSize)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 28).repeatForever(autoreverses: false)) {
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
    var sparkline: [Double]? = nil
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                IconTile(systemName: systemImage, colors: colors, size: 28)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title.uppercased())
                        .font(.system(size: 8, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(value)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(valueTint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                }
                Spacer(minLength: 0)
            }
            if let sparkline, sparkline.count > 1 {
                SparklineView(values: sparkline, tint: colors.last ?? Palette.accent, lineWidth: 1.4)
                    .frame(height: 16)
            } else if let progress {
                GradientProgressBar(value: progress, tint: (colors.last ?? Palette.accent), height: 4)
            }
            Text(detail)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.8)
        )
    }
}

// MARK: - Hızlı aksiyon karosu

struct QuickActionTile: View {
    let title: String
    let caption: String
    let systemImage: String
    let colors: [Color]
    var isPrimary: Bool = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                IconTile(systemName: systemImage, colors: colors, size: isPrimary ? 36 : 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundStyle(isPrimary ? Palette.accent : Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(caption)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(hovering || isPrimary ? Palette.accent : Color.secondary.opacity(0.6))
                    .offset(x: hovering ? 2 : 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, isPrimary ? 11 : 10)
            .frame(maxWidth: .infinity)
            .glassCard(cornerRadius: 17, tint: isPrimary ? BrandPalette.champagne : nil)
            .overlay {
                if isPrimary {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Palette.accent.opacity(hovering ? 0.85 : 0.55), BrandPalette.bronze.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.9
                        )
                }
            }
            .scaleEffect(hovering ? 1.018 : 1)
            .shadow(color: (colors.last ?? .black).opacity(hovering ? 0.28 : (isPrimary ? 0.14 : 0)), radius: 14, x: 0, y: 7)
            .animation(.spring(response: 0.32, dampingFraction: 0.8), value: hovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct OverviewActivity: Identifiable {
    let date: Date
    let title: String
    let subtitle: String
    let systemImage: String
    let success: Bool
    var id: String { "\(date.timeIntervalSince1970)-\(title)" }
}

struct RecommendationRow: View {
    let recommendation: CleanupRecommendation
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                IconTile(systemName: recommendation.systemImage, colors: recommendationColors(recommendation.target), size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(recommendation.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(ByteFormatter.string(recommendation.bytes))
                            .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Palette.accent)
                    }
                    Text(recommendation.detail)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(hovering ? Palette.accent : Color.secondary.opacity(0.5))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                Color.white.opacity(hovering ? 0.065 : 0.035),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(hovering ? 0.16 : 0.06), lineWidth: 0.6)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct ActivityRow: View {
    let item: OverviewActivity

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: item.systemImage)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(item.success ? Palette.accent : Palette.danger)
                .frame(width: 22, height: 22)
                .background((item.success ? Palette.accent : Palette.danger).opacity(0.13), in: Circle())
                .overlay(Circle().strokeBorder((item.success ? Palette.accent : Palette.danger).opacity(0.25), lineWidth: 0.6))
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Text(item.subtitle)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(Self.relativeFormatter.localizedString(for: item.date, relativeTo: Date()))
                .font(.system(size: 8.5, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary.opacity(0.85))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

// MARK: - Süreç satırı

struct TopProcessRow: View {
    let process: RunningProcess
    let rank: Int

    @State private var hovering = false

    private var rankColors: [Color] {
        switch rank {
        case 1: return BrandPalette.sunset
        case 2: return BrandPalette.quartz
        case 3: return BrandPalette.cool
        default: return BrandPalette.obsidian
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text("\(rank)")
                .font(.system(size: 10.5, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(
                    LinearGradient(colors: rankColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.6)
                )
                .shadow(color: (rankColors.last ?? .black).opacity(0.35), radius: 3, x: 0, y: 1.5)

            VStack(alignment: .leading, spacing: 1) {
                Text(process.name)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                Text("PID \(process.pid) · \(process.user)")
                    .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(ByteFormatter.string(process.memoryBytes))
                .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 78, alignment: .trailing)

            HStack(spacing: 7) {
                GradientProgressBar(
                    value: min(1, process.cpuPercent / 100),
                    tint: process.cpuPercent >= 50 ? BrandPalette.champagne : BrandPalette.steel,
                    height: 4
                )
                .frame(width: 70)
                Text(String(format: "%.1f%%", process.cpuPercent))
                    .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(process.cpuPercent >= 50 ? Palette.warning : Palette.accent)
                    .frame(width: 54, alignment: .trailing)
            }
            .frame(width: 140, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(hovering ? Color.white.opacity(0.055) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(hovering ? Color.white.opacity(0.10) : Color.clear, lineWidth: 0.7)
        )
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
    }
}


/// 30 fps TimelineView yerine tek katmanlı, hafif nabız noktası (reduce-motion uyumlu).
struct LivePulseDot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Palette.accent.opacity(pulse ? 0.16 : 0.36))
                .frame(width: 13, height: 13)
                .scaleEffect(pulse ? 1.25 : 0.82)
            Circle()
                .fill(Palette.accent)
                .frame(width: 5.5, height: 5.5)
        }
        .frame(width: 14, height: 14)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
