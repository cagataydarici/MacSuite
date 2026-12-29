import SwiftUI
import MacSuiteCore

struct QuarantineView: View {
    @EnvironmentObject private var model: AppModel

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    private var entries: [QuarantineEntry] { model.quarantineEntries }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                if entries.isEmpty {
                    emptyState
                } else {
                    stats
                    listCard
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear { model.refreshQuarantine() }
    }

    // MARK: - Başlık

    private var header: some View {
        PageHeader(
            eyebrow: L("MACSUITE · TEMİZLİK", "MACSUITE · CLEANUP"),
            title: L("Karantina", "Quarantine"),
            subtitle: L("Geri yüklenebilir silme arşivi — öğeler kalıcı olarak silinene kadar burada saklanır.", "Recoverable removal archive — items stay here until permanently deleted."),
            systemImage: "archivebox",
            colors: [BrandPalette.teal, BrandPalette.violet]
        ) {
            if !entries.isEmpty {
                Button {
                    model.requestQuarantinePurgeAll()
                } label: {
                    if model.isQuarantineBusy {
                        HStack(spacing: 6) {
                            ProgressView()
                                .controlSize(.small)
                            Text("İşleniyor…")
                        }
                    } else {
                        Label("Tümünü Kalıcı Sil", systemImage: "trash")
                    }
                }
                .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
                .disabled(model.isQuarantineBusy)
                .opacity(model.isQuarantineBusy ? 0.6 : 1)
            }
        }
    }

    // MARK: - İstatistikler

    private var stats: some View {
        HStack(spacing: 14) {
            StatCard(
                title: "Arşivde",
                value: ByteFormatter.string(model.quarantineTotalBytes),
                subtitle: "\(entries.count) öğe saklanıyor",
                systemImage: "archivebox.fill",
                tint: BrandPalette.teal
            )
            StatCard(
                title: "Geri Yüklenebilir",
                value: "\(entries.count)",
                subtitle: "öğe orijinal yerine dönebilir",
                systemImage: "arrow.uturn.backward.circle.fill",
                tint: BrandPalette.violet
            )
            StatCard(
                title: "En Eski Kayıt",
                value: oldestText,
                subtitle: oldestSubtitle,
                systemImage: "clock.fill",
                tint: BrandPalette.amber
            )
        }
    }

    private var oldestText: String {
        guard let oldest = entries.last else { return "—" }
        return Self.dateFormatter.string(from: oldest.quarantinedAt)
    }

    private var oldestSubtitle: String {
        guard let oldest = entries.last else { return "kayıt yok" }
        return oldest.name
    }

    // MARK: - Liste

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "archivebox.fill", colors: [BrandPalette.teal, BrandPalette.violet], size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Arşivlenen Öğeler")
                        .font(.headline)
                    Text("Geri yüklemek için Geri Yükle'yi, diskten kaldırmak için çöp kutusu simgesini kullan.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text("\(entries.count) öğe · \(ByteFormatter.string(model.quarantineTotalBytes))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            LazyVStack(spacing: 0) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    row(entry)
                    if index < entries.count - 1 {
                        Divider().padding(.leading, 60)
                    }
                }
            }

            Divider()

            Label(
                "Geri yüklenen öğeler orijinal konumlarına taşınır. Kalıcı silinen öğeler diskten kaldırılır ve geri getirilemez.",
                systemImage: "info.circle"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .glassCard()
    }

    private func row(_ entry: QuarantineEntry) -> some View {
        HStack(spacing: 12) {
            IconTile(systemName: icon(for: entry), colors: gradient(for: entry), size: 34)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 7) {
                    Text(entry.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Badge(text: entry.category, systemImage: "tag.fill", tint: tint(for: entry))
                }
                Text(entry.displayOriginalPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(Self.dateFormatter.string(from: entry.quarantinedAt)) · \(sourceLabel(entry))")
                    .font(.caption2)
                    .foregroundStyle(.secondary.opacity(0.85))
            }

            Spacer(minLength: 10)

            Text(ByteFormatter.string(entry.byteSize))
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(1)

            Button {
                model.restoreQuarantineEntry(entry)
            } label: {
                Label("Geri Yükle", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.aqua))
            .disabled(model.isQuarantineBusy)
            .opacity(model.isQuarantineBusy ? 0.55 : 1)
            .help("Öğeyi orijinal konumuna geri yükle (\(entry.displayOriginalPath))")

            Button {
                model.requestQuarantinePurge(entry)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(BrandPalette.coral)
                    .frame(width: 30, height: 30)
                    .background(BrandPalette.coral.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(BrandPalette.coral.opacity(0.32), lineWidth: 0.8)
                    )
            }
            .buttonStyle(.plain)
            .disabled(model.isQuarantineBusy)
            .opacity(model.isQuarantineBusy ? 0.55 : 1)
            .help("Kalıcı olarak sil")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    // MARK: - Boş durum

    private var emptyState: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(BrandPalette.teal.opacity(0.14))
                    .frame(width: 78, height: 78)
                Image(systemName: "archivebox")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(BrandPalette.teal)
            }
            Text("Karantina boş.")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text("Temizlikte seçtiğin önbellek, log ve geliştirici öğeleri kalıcı olarak silinmeden önce burada saklanır. Buradan tek tıkla geri yükleyebilir veya kalıcı olarak silebilirsin.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 70)
        .glassCard()
    }

    // MARK: - Kategori eşleme

    private func tint(for entry: QuarantineEntry) -> Color {
        switch entry.category {
        case CleanCategory.cache.title: return BrandPalette.amber
        case CleanCategory.log.title: return BrandPalette.cyan
        case CleanCategory.developer.title: return BrandPalette.violet
        case CleanCategory.trash.title: return BrandPalette.coral
        default: return BrandPalette.teal
        }
    }

    private func gradient(for entry: QuarantineEntry) -> [Color] {
        switch entry.category {
        case CleanCategory.cache.title: return BrandPalette.sunset
        case CleanCategory.log.title: return BrandPalette.cool
        case CleanCategory.developer.title: return BrandPalette.violetBlue
        case CleanCategory.trash.title: return [BrandPalette.coral, BrandPalette.pink]
        default: return [BrandPalette.teal, BrandPalette.violet]
        }
    }

    private func icon(for entry: QuarantineEntry) -> String {
        switch entry.category {
        case CleanCategory.cache.title: return CleanCategory.cache.systemImage
        case CleanCategory.log.title: return CleanCategory.log.systemImage
        case CleanCategory.developer.title: return CleanCategory.developer.systemImage
        case CleanCategory.trash.title: return CleanCategory.trash.systemImage
        default: return "archivebox.fill"
        }
    }

    private func sourceLabel(_ entry: QuarantineEntry) -> String {
        entry.source == "cleaner" ? "Temizlik" : entry.source
    }
}
