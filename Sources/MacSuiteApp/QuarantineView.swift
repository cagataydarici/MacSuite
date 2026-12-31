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
                            Text(L("İşleniyor…", "Working…"))
                        }
                    } else {
                        Label(L("Tümünü Kalıcı Sil", "Delete All Permanently"), systemImage: "trash")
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
                title: L("Arşivde", "Archived"),
                value: ByteFormatter.string(model.quarantineTotalBytes),
                subtitle: L("\(entries.count) öğe saklanıyor", "\(entries.count) item(s) stored"),
                systemImage: "archivebox.fill",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Geri Yüklenebilir", "Recoverable"),
                value: "\(entries.count)",
                subtitle: L("öğe orijinal yerine dönebilir", "item(s) can return to their original location"),
                systemImage: "arrow.uturn.backward.circle.fill",
                tint: BrandPalette.violet
            )
            StatCard(
                title: L("En Eski Kayıt", "Oldest Entry"),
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
        guard let oldest = entries.last else { return L("kayıt yok", "no records") }
        return oldest.name
    }

    // MARK: - Liste

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "archivebox.fill", colors: [BrandPalette.teal, BrandPalette.violet], size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Arşivlenen Öğeler", "Archived Items"))
                        .font(.headline)
                    Text(L("Geri yüklemek için Geri Yükle'yi, diskten kaldırmak için çöp kutusu simgesini kullan.", "Use Restore to put an item back; use the trash icon to remove it from disk."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(L("\(entries.count) öğe · \(ByteFormatter.string(model.quarantineTotalBytes))", "\(entries.count) item(s) · \(ByteFormatter.string(model.quarantineTotalBytes))"))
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
                L("Geri yüklenen öğeler orijinal konumlarına taşınır. Kalıcı silinen öğeler diskten kaldırılır ve geri getirilemez.", "Restored items return to their original locations. Permanently deleted items are removed from disk and cannot be recovered."),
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
                Label(L("Geri Yükle", "Restore"), systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.aqua))
            .disabled(model.isQuarantineBusy)
            .opacity(model.isQuarantineBusy ? 0.55 : 1)
            .help(L("Öğeyi orijinal konumuna geri yükle (\(entry.displayOriginalPath))", "Restore the item to its original location (\(entry.displayOriginalPath))"))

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
            .help(L("Kalıcı olarak sil", "Delete permanently"))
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
            Text(L("Karantina boş.", "Quarantine is empty."))
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text(L("Temizlikte seçtiğin önbellek, log ve geliştirici öğeleri kalıcı olarak silinmeden önce burada saklanır. Buradan tek tıkla geri yükleyebilir veya kalıcı olarak silebilirsin.", "Caches, logs and developer items you clean are kept here before permanent deletion. From here you can restore them with one click or delete them permanently."))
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
