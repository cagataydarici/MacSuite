import SwiftUI
import MacSuiteCore

/// Tüm sayfalarda ortak boş / yükleniyor / izin yok / hata durumu.
struct StateView: View {
    let icon: String
    let title: String
    let message: String
    var tint: Color = BrandPalette.steel
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var compact: Bool = false

    var body: some View {
        VStack(spacing: compact ? 6 : 10) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.13))
                    .frame(width: compact ? 38 : 56, height: compact ? 38 : 56)
                Circle()
                    .strokeBorder(tint.opacity(0.28), lineWidth: 0.8)
                    .frame(width: compact ? 38 : 56, height: compact ? 38 : 56)
                Image(systemName: icon)
                    .font(.system(size: compact ? 15 : 22, weight: .semibold))
                    .foregroundStyle(tint)
            }
            if !title.isEmpty {
                Text(title)
                    .font(.system(size: compact ? 12.5 : 15, weight: .semibold))
            }
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: compact ? 10.5 : 11.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(GlassButtonStyle(tint: Palette.accent))
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 10 : 24)
    }
}

/// Akıllı Taraç için aşamalı ilerleme kartı (gerçek aşamalar, iptal düğmesi, bulunan öğeler).
struct SmartScanProgressCard: View {
    let progress: SmartScanProgress?
    let onCancel: () -> Void

    private let stages = SmartScanStage.allCases

    var body: some View {
        let currentIndex = progress?.stageIndex ?? 0
        let fraction = progress?.fraction ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 11) {
                IconTile(systemName: "sparkles", colors: BrandPalette.sunset, size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 7) {
                        Text(L("Akıllı Taraç çalışıyor", "Smart Scan running"))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Badge(text: L("Gerçek zamanlı", "Real-time"), systemImage: "dot.radiowaves.left.and.right", tint: Palette.accent)
                    }
                    Text(progress?.message ?? L("Hazırlanıyor…", "Preparing…"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("%\(Int((fraction * 100).rounded()))")
                        .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                    Text("\(progress?.foundItems ?? 0) \(L("öğe", "items")) · \(ByteFormatter.string(progress?.foundBytes ?? 0))")
                        .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Button {
                    onCancel()
                } label: {
                    Label(L("İptal", "Cancel"), systemImage: "xmark")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.danger))
            }

            GradientProgressBar(value: fraction, tint: BrandPalette.champagne, height: 7)

            HStack(alignment: .top, spacing: 4) {
                ForEach(Array(stages.enumerated()), id: \.offset) { index, stage in
                    stageStep(stage: stage, index: index, currentIndex: currentIndex)
                }
            }

            Text(L(
                "Aşamalar gerçek sistem taramasıdır; sonuçlar hazır olduğunda öğeleri inceleyip Karantina'ya taşıyabilirsin. Yapay gecikme yoktur.",
                "Stages perform real system scans; when results are ready you can review items and move them to Quarantine. No artificial delays."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .glassCard(cornerRadius: 24, tint: BrandPalette.champagne)
    }

    private func stageStep(stage: SmartScanStage, index: Int, currentIndex: Int) -> some View {
        let isDone = index < currentIndex
        let isCurrent = index == currentIndex
        let tint: Color = isDone ? BrandPalette.success : (isCurrent ? Palette.accent : BrandPalette.steel)
        return VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(tint.opacity(isCurrent ? 0.20 : 0.12))
                    .frame(width: 24, height: 24)
                Circle()
                    .strokeBorder(tint.opacity(isCurrent ? 0.55 : 0.22), lineWidth: 0.8)
                    .frame(width: 24, height: 24)
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(tint)
                } else if isCurrent {
                    ProgressView()
                        .controlSize(.mini)
                        .scaleEffect(0.62)
                } else {
                    Image(systemName: stage.systemImage)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary.opacity(0.75))
                }
            }
            Text(stage.title)
                .font(.system(size: 8, weight: isCurrent ? .bold : .medium, design: .rounded))
                .foregroundStyle(isCurrent ? Color.primary : Color.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Akıllı Taraç tamamlandığında gösterilen özet şerit.
struct SmartScanResultStrip: View {
    let outcome: SmartScanOutcome
    var onInspect: () -> Void = {}

    var body: some View {
        HStack(spacing: 11) {
            IconTile(systemName: "checkmark.seal.fill", colors: BrandPalette.green, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(L("Son Akıllı Taraç tamamlandı", "Last Smart Scan completed"))
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                Text(L(
                    "\(ByteFormatter.string(outcome.totalReclaimableBytes)) temizlenebilir · \(outcome.report.items.count) öğe · \(outcome.largeFiles.count) büyük dosya · \(String(format: "%.1f", outcome.duration)) sn",
                    "\(ByteFormatter.string(outcome.totalReclaimableBytes)) reclaimable · \(outcome.report.items.count) items · \(outcome.largeFiles.count) large files · \(String(format: "%.1f", outcome.duration)) s"
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            if outcome.largeFileBytes > 0 {
                Badge(
                    text: "\(L("Büyük dosyalar", "Large files")) \(ByteFormatter.string(outcome.largeFileBytes))",
                    systemImage: "doc.badge.plus",
                    tint: BrandPalette.steel
                )
            }
            Badge(text: L("Tamamlandı", "Completed"), systemImage: "checkmark.circle.fill", tint: BrandPalette.success)
            Button {
                onInspect()
            } label: {
                Label(L("Sonuçları İncele", "Review Results"), systemImage: "list.bullet.rectangle")
            }
            .buttonStyle(GlassButtonStyle(tint: Palette.accent))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .glassCard(cornerRadius: 17, tint: BrandPalette.success)
    }
}

/// Öneri hedefine göre asil palet gradyanı.
func recommendationColors(_ target: RecommendationTarget) -> [Color] {
    switch target {
    case .cache: return BrandPalette.sunset
    case .logs: return BrandPalette.cool
    case .developer: return BrandPalette.obsidian
    case .trash: return [BrandPalette.garnet, BrandPalette.rose]
    case .duplicates: return [BrandPalette.bronze, BrandPalette.champagne]
    case .storage: return BrandPalette.sunset
    case .quarantine: return BrandPalette.lagoon
    }
}
