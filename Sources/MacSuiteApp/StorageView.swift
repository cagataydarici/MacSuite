import SwiftUI
import MacSuiteCore

struct StorageView: View {
    @EnvironmentObject private var model: AppModel

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if model.isScanningStorage {
                    scanningCard
                }
                if let result = model.storageResult {
                    volumeCard(result)
                    StorageTreemapCard(result: result)
                    categoriesCard(result)
                    largeFilesCard(result)
                } else if !model.isScanningStorage {
                    placeholderCard
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .task { model.scanStorage() }
    }

    private var header: some View {
        PageHeader(
            title: L("Depolama", "Storage"),
            subtitle: L("Salt okunur analiz — hiçbir dosya silinmez.", "Read-only analysis — nothing is deleted."),
            systemImage: "internaldrive",
            colors: BrandPalette.sunset
        ) {
            Button {
                model.scanStorage(force: true)
            } label: {
                Label(model.isScanningStorage ? L("Taranıyor…", "Scanning…") : L("Yeniden Tara", "Rescan"), systemImage: "arrow.clockwise")
            }
            .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
            .disabled(model.isScanningStorage)
            .opacity(model.isScanningStorage ? 0.55 : 1)
        }
    }

    private var scanningCard: some View {
        let progress = model.storageProgress
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(BrandPalette.amber.opacity(0.20))
                        .frame(width: 32, height: 32)
                    ProgressView()
                        .controlSize(.small)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Depolama taranıyor…", "Scanning storage…"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(progress?.phase ?? L("Hazırlanıyor", "Preparing"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if let progress, progress.total > 0 {
                    Text("\(progress.completed) / \(progress.total)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Button {
                    model.cancelStorageScan()
                } label: {
                    Label(L("İptal", "Cancel"), systemImage: "xmark")
                }
                .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
                .help(L("Taramayı iptal et", "Cancel scan"))
            }
            GradientProgressBar(
                value: progress?.fraction ?? 0,
                tint: BrandPalette.amber,
                height: 7
            )
            Text(L("Kategoriler 4'lü gruplar halinde ölçülür, ardından büyük dosyalar taranır. Tarama salt okunurdur; iptal edersen mevcut sonuç korunur.", "Categories are measured in groups of four, then large files are scanned. The scan is read-only; cancelling keeps the current result."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard(tint: BrandPalette.amber)
    }

    private var placeholderCard: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(L("Depolama taranıyor… (salt okunur)", "Scanning storage… (read-only)"))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 70)
        .glassCard()
    }

    private func volumeCard(_ result: StorageScanResult) -> some View {
        let fraction = result.volumeTotalBytes > 0
            ? Double(result.volumeUsedBytes) / Double(result.volumeTotalBytes)
            : 0
        let critical = fraction > 0.9
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "internaldrive.fill", colors: critical ? BrandPalette.sunset : BrandPalette.aqua, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Disk Alanı", "Disk Space"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("Birim toplamı ve boş alan", "Volume total and free space"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Badge(
                    text: L("%\(Int((fraction * 100).rounded())) dolu", "\(Int((fraction * 100).rounded()))% used"),
                    systemImage: critical ? "exclamationmark.triangle.fill" : "chart.pie.fill",
                    tint: critical ? BrandPalette.coral : BrandPalette.mint
                )
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(ByteFormatter.string(result.volumeFreeBytes))
                    .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(critical ? BrandPalette.coral : BrandPalette.mint)
                Text(L("boş", "free"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(ByteFormatter.string(result.volumeUsedBytes)) / \(ByteFormatter.string(result.volumeTotalBytes))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GradientProgressBar(
                value: fraction,
                tint: critical ? BrandPalette.coral : BrandPalette.amber,
                height: 8
            )
        }
        .padding(16)
        .glassCard(tint: critical ? BrandPalette.coral : BrandPalette.amber)
    }

    private func categoriesCard(_ result: StorageScanResult) -> some View {
        let maxBytes = max(result.categories.map(\.bytes).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "square.grid.2x2.fill", colors: BrandPalette.aqua, size: 28)
                Text(L("Kategoriler", "Categories"))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                Text("\(result.categories.count) \(L("kategori", "categories"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 8)

            ForEach(Array(result.categories.enumerated()), id: \.offset) { _, category in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 10) {
                        IconTile(systemName: category.systemImage, colors: storageCategoryColors(category.id), size: 30)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(category.title)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                            Text(category.displayPath)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 1) {
                            Text(ByteFormatter.string(category.bytes))
                                .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                            Text(category.isAccessible ? L("erişilebilir", "accessible") : L("Erişim yok", "No access"))
                                .font(.caption2)
                                .foregroundStyle(category.isAccessible ? Color.secondary : Palette.warning)
                        }
                    }

                    GradientProgressBar(
                        value: min(1, Double(category.bytes) / Double(maxBytes)),
                        tint: storageCategoryColors(category.id).last ?? BrandPalette.teal,
                        height: 5
                    )

                    if let note = category.note {
                        Text(note)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 7)

                if category.id != result.categories.last?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private func largeFilesCard(_ result: StorageScanResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                IconTile(systemName: "doc.badge.plus", colors: BrandPalette.violetBlue, size: 28)
                Text(L("Büyük Dosyalar (≥ 500 MB)", "Large Files (≥ 500 MB)"))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
            }
            Text(L("İndirilenler, Masaüstü, Belgeler, Filmler, Müzik ve Resimler taranır. Yalnızca bilgi amaçlı listelenir; silme işlemi yapılmaz.", "Downloads, Desktop, Documents, Movies, Music and Pictures are scanned. Listed for information only; nothing is deleted."))
                .font(.caption)
                .foregroundStyle(.secondary)

            if result.largeFiles.isEmpty {
                Text(L("Eşik üzerinde dosya bulunamadı.", "No files above the threshold."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                ForEach(result.largeFiles) { file in
                    HStack(spacing: 10) {
                        Image(systemName: "doc.fill")
                            .foregroundStyle(BrandPalette.amber)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(file.name)
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(file.displayPath)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(ByteFormatter.string(file.bytes))
                                .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            if let date = file.modifiedAt {
                                Text(Self.dateFormatter.string(from: date))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}
