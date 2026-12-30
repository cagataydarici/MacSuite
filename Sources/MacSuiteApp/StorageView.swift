import AppKit
import SwiftUI
import MacSuiteCore

struct StorageView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selectedDetail: StorageCategoryDetail?
    @State private var loadingCategoryID: String?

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
        .sheet(isPresented: Binding(
            get: { selectedDetail != nil },
            set: { if !$0 { selectedDetail = nil } }
        )) {
            if let detail = selectedDetail {
                StorageCategoryDetailSheet(detail: detail)
            }
        }
    }

    private func loadDetail(for category: StorageCategoryResult) {
        loadingCategoryID = category.id
        Task {
            let detail = await Task.detached(priority: .userInitiated) {
                StorageAnalyzer().detail(for: category)
            }.value
            selectedDetail = detail
            loadingCategoryID = nil
        }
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

                        Button {
                            loadDetail(for: category)
                        } label: {
                            if loadingCategoryID == category.id {
                                ProgressView().controlSize(.mini).frame(width: 58, height: 22)
                            } else {
                                HStack(spacing: 4) {
                                    Text(L("İncele", "Inspect"))
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 7.5, weight: .bold))
                                }
                                .foregroundStyle(Palette.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Palette.accent.opacity(0.10), in: Capsule())
                                .overlay(Capsule().strokeBorder(Palette.accent.opacity(0.28), lineWidth: 0.7))
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(loadingCategoryID != nil)
                        .help(L("Kategori içeriğini dosya ve klasörleriyle incele", "Inspect category contents as files and folders"))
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


// MARK: - Kategori içerik detayı (dosya/klasör kırılımı)

struct StorageCategoryDetailSheet: View {
    let detail: StorageCategoryDetail
    @Environment(\.dismiss) private var dismiss

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(systemName: "folder.fill", colors: storageCategoryColors(detail.categoryID), size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(detail.title)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        Badge(
                            text: detail.accessible ? L("Erişilebilir", "Accessible") : L("Erişim yok", "No access"),
                            systemImage: detail.accessible ? "checkmark.circle.fill" : "lock.fill",
                            tint: detail.accessible ? BrandPalette.success : Palette.warning
                        )
                    }
                    Text(detail.rootDisplayPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
                Spacer()
                Button(L("Kapat", "Close")) { dismiss() }
                    .buttonStyle(GlassButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }

            if let message = detail.message {
                Label(message, systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !detail.accessible {
                StateView(
                    icon: "lock.shield",
                    title: L("Bu klasör okunamadı", "This folder could not be read"),
                    message: detail.message ?? L("macOS izinleri bu konuma erişimi kısıtlıyor. Sistem Ayarları'ndan ilgili izni verebilirsin.", "macOS permissions restrict access to this location. You can grant access in System Settings."),
                    tint: BrandPalette.steel
                )
                .glassCard()
            } else if detail.entries.isEmpty {
                StateView(
                    icon: "checkmark.seal",
                    title: L("Öğe bulunamadı", "No items found"),
                    message: L("Bu kategori klasöründe ölçülebilir dosya veya alt klasör yok.", "No measurable files or subfolders in this category folder."),
                    tint: BrandPalette.success
                )
                .glassCard()
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Text(L("ÖĞE", "ITEM"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(L("BOYUT", "SIZE"))
                            .frame(width: 86, alignment: .trailing)
                        Color.clear.frame(width: 64)
                    }
                    .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                    .tracking(0.9)
                    .foregroundStyle(.secondary.opacity(0.8))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)

                    Divider()

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(detail.entries.enumerated()), id: \.element.id) { index, entry in
                                entryRow(entry)
                                if index < detail.entries.count - 1 {
                                    Divider().padding(.leading, 52)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 330)
                }
                .glassCard()
            }

            Text(L(
                "Yalnızca ilk doğrudan alt öğeler listelenir; işlem salt okunurdur. Silme/temizleme için ilgili kategori sayfasını veya Depolama dışındaki temizlik akışını kullan.",
                "Only direct children are listed; this view is read-only. For cleanup, use the related category page or cleanup flow."
            ))
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
        }
        .padding(22)
        .frame(width: 620, height: 540)
        .background { AppBackdrop() }
    }

    private func entryRow(_ entry: StorageDetailEntry) -> some View {
        HStack(spacing: 10) {
            IconTile(
                systemName: entry.isDirectory ? "folder.fill" : "doc.fill",
                colors: entry.isDirectory ? BrandPalette.sunset : BrandPalette.cool,
                size: 28
            )
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.name)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(entry.modifiedAt.map { Self.dateFormatter.string(from: $0) } ?? entry.displayPath)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 8)
            Text(ByteFormatter.string(entry.bytes))
                .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 86, alignment: .trailing)
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: entry.path)])
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 24)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .frame(width: 64)
            .help(L("Finder'da göster", "Reveal in Finder"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }
}
