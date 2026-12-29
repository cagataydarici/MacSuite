import Charts
import SwiftUI
import MacSuiteCore

private enum HistoryTab: String, CaseIterable, Identifiable {
    case cleanup
    case system

    var id: String { rawValue }
    var title: String {
        switch self {
        case .cleanup: return L("Temizlik", "Cleanup")
        case .system: return L("Sistem Geçmişi", "System History")
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var tab: HistoryTab

    init() {
        let raw = ProcessInfo.processInfo.environment["MACSUITE_HISTORY_TAB"] ?? ""
        _tab = State(initialValue: raw == "system" ? .system : .cleanup)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM HH:mm"
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeader(
                    title: L("Geçmiş", "History"),
                    subtitle: L("Temizlik kayıtları ve son 7 günün sistem durumu anlık görüntüleri.", "Cleanup records and system snapshot archive for the last 7 days."),
                    systemImage: "clock.arrow.circlepath",
                    colors: BrandPalette.violetBlue
                ) {
                    Picker("", selection: $tab) {
                        ForEach(HistoryTab.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 240)
                }

                if tab == .cleanup {
                    cleanupContent
                } else {
                    systemContent
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear { model.refreshHistory() }
    }

    // MARK: - Temizlik geçmişi

    @ViewBuilder
    private var cleanupContent: some View {
        if model.history.isEmpty {
            emptyState(
                icon: "clock.arrow.circlepath",
                title: L("Henüz temizlik geçmişi yok.", "No cleanup history yet."),
                message: L("Temizleme yaptığında kayıtlar burada görünür.", "Records appear here after you clean something.")
            )
        } else {
            VStack(spacing: 0) {
                ForEach(Array(model.history.reversed().enumerated()), id: \.offset) { index, entry in
                    cleanupRow(entry)
                    if index < model.history.count - 1 {
                        Divider().padding(.leading, 60)
                    }
                }
            }
            .glassCard()
        }
    }

    private func cleanupRow(_ entry: HistoryEntry) -> some View {
        HStack(spacing: 12) {
            IconTile(
                systemName: statusIcon(entry.status),
                colors: [statusTint(entry.status), statusTint(entry.status).opacity(0.55)],
                size: 32
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(entry.category.title) · \(Self.dateFormatter.string(from: entry.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(ByteFormatter.string(entry.byteSize))
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                Text(entry.status.title)
                    .font(.caption)
                    .foregroundStyle(statusTint(entry.status))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Sistem geçmişi

    @ViewBuilder
    private var systemContent: some View {
        let records = model.systemHistory
        if records.isEmpty {
            emptyState(
                icon: "waveform.path.ecg.rectangle",
                title: L("Sistem geçmişi henüz boş.", "System history is empty."),
                message: L("Uygulama açık kaldıkça ilk ölçümden itibaren her 2 dakikada bir sağlık, CPU, bellek, disk ve donanım özeti kaydedilir. Kayıtlar 7 gün boyunca saklanır.", "While the app runs, a health/CPU/memory/disk/hardware summary is saved every 2 minutes starting from the first sample. Records are kept for 7 days.")
            )
        } else {
            systemSummary(records)
            systemCharts(records)
            hardwareCard(records)
            systemList(records)
        }
    }

    private func systemSummary(_ records: [SystemSnapshotRecord]) -> some View {
        let latest = records.last
        let span = records.count > 1 ? records[records.count - 1].timestamp.timeIntervalSince(records[0].timestamp) : 0
        return HStack(spacing: 14) {
            StatCard(
                title: L("Anlık Görüntü", "Snapshots"),
                value: "\(records.count)",
                subtitle: span > 0 ? L("\(formatSpan(span)) aralığında", "over \(formatSpan(span))") : L("ilk kayıt", "first record"),
                systemImage: "clock.arrow.circlepath",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Son Sağlık", "Latest Health"),
                value: "\(latest?.healthScore ?? 0) / 100",
                subtitle: latest.map { Self.dateFormatter.string(from: $0.timestamp) } ?? "—",
                systemImage: "heart.text.square.fill",
                tint: latest.map { healthTint($0.healthScore) } ?? .secondary
            )
            StatCard(
                title: L("Son CPU", "Latest CPU"),
                value: String(format: "%.0f%%", latest?.cpuPercent ?? 0),
                subtitle: latest?.topProcessName.map { L("en yoğun: \($0)", "top: \($0)") } ?? L("işlem verisi yok", "no process data"),
                systemImage: "cpu",
                tint: BrandPalette.mint
            )
        }
    }

    private func systemCharts(_ records: [SystemSnapshotRecord]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "chart.xyaxis.line", colors: BrandPalette.violetBlue, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Performans Geçmişi", "Performance History"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("Sistem Geçmişi · son 7 gün · 2 dakikalık aralıklar", "System History · last 7 days · 2-minute intervals"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(L("\(records.count) kayıt", "\(records.count) records"))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                chartBlock(title: L("CPU kullanımı", "CPU usage"), value: String(format: "%.0f%%", records.last?.cpuPercent ?? 0), tint: BrandPalette.mint) {
                    Chart(records) { record in
                        AreaMark(
                            x: .value("Zaman", record.timestamp),
                            y: .value("CPU", record.cpuPercent)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(colors: [BrandPalette.mint.opacity(0.32), BrandPalette.mint.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                        )
                        LineMark(
                            x: .value("Zaman", record.timestamp),
                            y: .value("CPU", record.cpuPercent)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(LinearGradient(colors: [BrandPalette.mint, BrandPalette.cyan], startPoint: .leading, endPoint: .trailing))
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    }
                    .chartYScale(domain: 0...100)
                    .chartYAxis { AxisMarks(position: .leading, values: [0, 50, 100]) }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                    .chartPlotStyle { plotArea in
                        plotArea.background(Color.white.opacity(0.035)).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .frame(height: 128)
                }

                chartBlock(title: L("Bellek kullanımı", "Memory usage"), value: ByteFormatter.string(records.last?.memoryUsedBytes ?? 0), tint: BrandPalette.violet) {
                    Chart(records) { record in
                        AreaMark(
                            x: .value("Zaman", record.timestamp),
                            y: .value("Bellek", Double(record.memoryUsedBytes) / 1_073_741_824)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(colors: [BrandPalette.violet.opacity(0.32), BrandPalette.violet.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                        )
                        LineMark(
                            x: .value("Zaman", record.timestamp),
                            y: .value("Bellek", Double(record.memoryUsedBytes) / 1_073_741_824)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(LinearGradient(colors: [BrandPalette.pink, BrandPalette.violet], startPoint: .leading, endPoint: .trailing))
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    }
                    .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                    .chartPlotStyle { plotArea in
                        plotArea.background(Color.white.opacity(0.035)).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .frame(height: 128)
                }
            }
        }
        .padding(16)
        .glassCard(tint: BrandPalette.violet)
    }

    private func chartBlock<Content: View>(title: String, value: String, tint: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(tint)
            }
            content()
        }
        .frame(maxWidth: .infinity)
    }

    private func hardwareCard(_ records: [SystemSnapshotRecord]) -> some View {
        let latest = records.last
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(systemName: "desktopcomputer", colors: BrandPalette.pinkViolet, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Donanım & Sistem Bağlamı", "Hardware & System Context"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("Anlık görüntülerle birlikte saklanan donanım özeti", "Hardware summary saved with each snapshot"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                contextChip(icon: "desktopcomputer", text: latest?.hardwareModel ?? "—", tint: BrandPalette.pink)
                contextChip(icon: "applelogo", text: "macOS \(latest?.macOSVersion ?? "—")", tint: BrandPalette.teal)
                contextChip(icon: "internaldrive", text: "SMART \(latest?.smartStatus ?? "—")", tint: latest?.smartStatus == "Verified" ? BrandPalette.success : BrandPalette.amber)
                if let battery = latest?.batteryHealthPercent {
                    contextChip(icon: "battery.75percent", text: String(format: "%.0f%%", battery), tint: BrandPalette.success)
                } else {
                    contextChip(icon: "battery.0percent", text: L("Pil yok", "No battery"), tint: .secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(16)
        .glassCard(tint: BrandPalette.pink)
    }

    private func contextChip(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.06), in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(0.30), lineWidth: 0.7))
    }

    private func systemList(_ records: [SystemSnapshotRecord]) -> some View {
        let recent = Array(records.suffix(40).reversed())
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "list.bullet.rectangle", colors: BrandPalette.cool, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Anlık Görüntüler", "Snapshots"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("En yeni 40 kayıt · en fazla 7 gün saklanır", "Latest 40 records · kept for up to 7 days"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            ForEach(Array(recent.enumerated()), id: \.element.id) { index, record in
                snapshotRow(record)
                if index < recent.count - 1 {
                    Divider().padding(.leading, 58)
                }
            }
        }
        .glassCard()
    }

    private func snapshotRow(_ record: SystemSnapshotRecord) -> some View {
        HStack(spacing: 11) {
            IconTile(
                systemName: "waveform.path.ecg",
                colors: record.healthScore >= 75 ? BrandPalette.aqua : (record.healthScore >= 55 ? BrandPalette.sunset : [BrandPalette.coral, BrandPalette.pink]),
                size: 30
            )
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 7) {
                    Text(Self.shortDateFormatter.string(from: record.timestamp))
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded).monospacedDigit())
                    Badge(text: L("Sağlık \(record.healthScore)", "Health \(record.healthScore)"), systemImage: "heart.fill", tint: healthTint(record.healthScore))
                    if let top = record.topProcessName {
                        Text(top)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                Text(L(
                    "CPU \(String(format: "%.0f%%", record.cpuPercent)) · Bellek \(ByteFormatter.string(record.memoryUsedBytes)) · Boş disk \(ByteFormatter.string(record.diskFreeBytes)) · \(record.processCount) işlem",
                    "CPU \(String(format: "%.0f%%", record.cpuPercent)) · Memory \(ByteFormatter.string(record.memoryUsedBytes)) · Disk free \(ByteFormatter.string(record.diskFreeBytes)) · \(record.processCount) processes"
                ))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            GradientProgressBar(value: record.memoryFraction, tint: BrandPalette.violet, height: 4)
                .frame(width: 56)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Ortak

    private func emptyState(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(BrandPalette.violet.opacity(0.14))
                    .frame(width: 76, height: 76)
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(BrandPalette.violet)
            }
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 430)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .glassCard()
    }

    private func formatSpan(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours > 0 { return "\(hours) sa \(minutes) dk" }
        return "\(minutes) dk"
    }

    private func statusIcon(_ status: CleanStatus) -> String {
        switch status {
        case .movedToTrash: return "tray.full.fill"
        case .quarantined: return "archivebox.fill"
        case .removedPermanently: return "trash.fill"
        case .skipped: return "forward.fill"
        case .failed: return "xmark.octagon.fill"
        }
    }

    private func statusTint(_ status: CleanStatus) -> Color {
        switch status {
        case .movedToTrash: return BrandPalette.blue
        case .quarantined: return BrandPalette.teal
        case .removedPermanently: return BrandPalette.coral
        case .skipped: return .secondary
        case .failed: return BrandPalette.coral
        }
    }
}
