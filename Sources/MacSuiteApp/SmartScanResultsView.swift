import AppKit
import SwiftUI
import MacSuiteCore

/// Akıllı Taraç sonuç ekranı: kategori kartları, genişletilebilir dosya detayları,
/// seçim özeti ve Karantina/Karantinaya taşıma öncesi kapsam önizlemesi.
struct SmartScanResultsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @State private var expandedCategories: Set<CleanCategory> = [.cache]

    private var outcome: SmartScanOutcome? { model.smartScanOutcome }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let outcome {
                header(outcome)
                summary(outcome)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        categoriesSection(outcome)
                        largeFilesSection(outcome)
                    }
                }
                bottomBar
            } else {
                StateView(
                    icon: "sparkles",
                    title: L("Akıllı Taraç sonucu yok", "No Smart Scan result"),
                    message: L("Temizlik sayfasından Akıllı Taraç başlat.", "Start Smart Scan from the Cleanup page."),
                    tint: BrandPalette.steel,
                    actionTitle: L("Kapat", "Close"),
                    action: { dismiss() }
                )
                .glassCard()
            }
        }
        .padding(22)
        .frame(width: 760, height: 640)
        .background { AppBackdrop() }
        .onAppear {
            // İlk açılışta önbellek dışındaki kategoriler kapalı; varsa ilk dolu kategori açılır.
            if expandedCategories.isEmpty { expandedCategories = [.cache] }
        }
    }

    // MARK: - Başlık

    private func header(_ outcome: SmartScanOutcome) -> some View {
        HStack(spacing: 12) {
            IconTile(systemName: "sparkles", colors: BrandPalette.sunset, size: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("Akıllı Taraç Sonuçları", "Smart Scan Results"))
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                Text(L(
                    "\(outcome.totalItemCount) öğe incelendi · \(String(format: "%.1f", outcome.duration)) sn · \(outcome.report.items.count) temizlenebilir öğe",
                    "\(outcome.totalItemCount) items reviewed · \(String(format: "%.1f", outcome.duration)) s · \(outcome.report.items.count) cleanable items"
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Button(L("Kapat", "Close")) { dismiss() }
                .buttonStyle(GlassButtonStyle())
                .keyboardShortcut(.cancelAction)
        }
    }

    private func summary(_ outcome: SmartScanOutcome) -> some View {
        HStack(spacing: 10) {
            summaryTile(
                icon: "internaldrive.fill",
                tint: BrandPalette.champagne,
                title: L("Kazanılabilir", "Reclaimable"),
                value: ByteFormatter.string(outcome.totalReclaimableBytes)
            )
            summaryTile(
                icon: "trash.fill",
                tint: BrandPalette.garnet,
                title: L("Çöp Kutusu", "Trash"),
                value: ByteFormatter.string(outcome.report.totalBytes(for: .trash))
            )
            summaryTile(
                icon: "doc.badge.plus",
                tint: BrandPalette.steel,
                title: L("Büyük Dosyalar", "Large Files"),
                value: "\(outcome.largeFiles.count) · \(ByteFormatter.string(outcome.largeFileBytes))"
            )
            summaryTile(
                icon: "checkmark.circle.fill",
                tint: BrandPalette.success,
                title: L("Seçili", "Selected"),
                value: "\(model.selectedItems.count) · \(ByteFormatter.string(model.selectedBytes))"
            )
        }
    }

    private func summaryTile(icon: String, tint: Color, title: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(title.uppercased())
                    .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 13)
    }

    // MARK: - Kategoriler

    @ViewBuilder
    private func categoriesSection(_ outcome: SmartScanOutcome) -> some View {
        let categories = CleanCategory.allCases.filter { !outcome.report.items(in: $0).isEmpty }
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(L("Kategoriler", "Categories"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Spacer()
                Button(model.allVisibleSelected ? L("Seçimi Temizle", "Clear Selection") : L("Tümünü Seç", "Select All")) {
                    if model.allVisibleSelected { model.clearSelection() } else { model.selectAllVisible() }
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(outcome.report.items.isEmpty)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            if categories.isEmpty {
                StateView(
                    icon: "checkmark.seal",
                    title: L("Temizlenecek öğe bulunamadı", "Nothing to clean"),
                    message: L("Önbellek, log, geliştirici ve Çöp Kutusu kategorileri temiz görünüyor.", "Cache, log, developer and Trash categories look clean."),
                    tint: BrandPalette.success,
                    compact: true
                )
            } else {
                ForEach(Array(categories.enumerated()), id: \.element) { index, category in
                    categoryCard(category, items: outcome.report.items(in: category))
                    if index < categories.count - 1 {
                        Divider().padding(.leading, 14)
                    }
                }
            }
        }
        .glassCard()
    }

    private func categoryCard(_ category: CleanCategory, items: [ScanItem]) -> some View {
        let expanded = expandedCategories.contains(category)
        let selectedCount = items.filter { model.selectedIDs.contains($0.id) }.count
        let bytes = items.reduce(Int64(0)) { $0 + $1.byteSize }
        return VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    toggleCategory(category, items: items)
                } label: {
                    Image(systemName: selectedCount == items.count ? "checkmark.square.fill" : (selectedCount > 0 ? "minus.square.fill" : "square"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(selectedCount > 0 ? Palette.accent : Color.secondary)
                }
                .buttonStyle(.plain)
                .help(L("Kategoriyi seç / kaldır", "Select / deselect category"))

                IconTile(systemName: category.systemImage, colors: category.gradient, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(category.title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        Badge(text: category.safety.title, systemImage: category.safety.systemImage, tint: category.safety.tint)
                    }
                    Text(L("\(items.count) öğe · \(selectedCount) seçili", "\(items.count) item(s) · \(selectedCount) selected"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(ByteFormatter.string(bytes))
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(selectedCount > 0 ? Palette.accent : Color.primary)
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        if expanded { expandedCategories.remove(category) } else { expandedCategories.insert(category) }
                    }
                } label: {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 22)
                        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .help(expanded ? L("Detayları kapat", "Collapse details") : L("Dosyaları göster", "Show files"))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)

            if expanded {
                Divider().padding(.leading, 50)
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        itemRow(item)
                    }
                }
                .padding(.bottom, 4)
            }
        }
    }

    private func itemRow(_ item: ScanItem) -> some View {
        let selected = model.selectedIDs.contains(item.id)
        return Button {
            model.toggle(item)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(selected ? Palette.accent : Color.secondary.opacity(0.7))
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(item.displayPath)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if let note = item.note {
                        Text(note)
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                Text(ByteFormatter.string(item.byteSize))
                    .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.leading, 38)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .background(selected ? Palette.accent.opacity(0.08) : Color.clear)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Büyük dosyalar (salt okunur)

    @ViewBuilder
    private func largeFilesSection(_ outcome: SmartScanOutcome) -> some View {
        if !outcome.largeFiles.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    IconTile(systemName: "doc.badge.plus", colors: BrandPalette.cool, size: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L("Büyük Dosyalar (≥ 500 MB)", "Large Files (≥ 500 MB)"))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        Text(L("Salt okunur liste — buradan silinmez; Depolama sayfasında inceleyebilirsin.", "Read-only list — not removed here; inspect in Storage."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            model.section = .storage
                        }
                    } label: {
                        Label(L("Depolama'da Aç", "Open in Storage"), systemImage: "arrow.up.right")
                    }
                    .buttonStyle(GlassButtonStyle())
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider()

                ForEach(Array(outcome.largeFiles.prefix(12).enumerated()), id: \.element.id) { index, file in
                    HStack(spacing: 9) {
                        Image(systemName: "doc.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(BrandPalette.steel)
                            .frame(width: 24, height: 22)
                            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(file.name)
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(file.displayPath)
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Spacer(minLength: 8)
                        Text(ByteFormatter.string(file.bytes))
                            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.secondary)
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: file.path)])
                        } label: {
                            Image(systemName: "folder")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help(L("Finder'da göster", "Reveal in Finder"))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    if index < min(outcome.largeFiles.count, 12) - 1 {
                        Divider().padding(.leading, 47)
                    }
                }
                if outcome.largeFiles.count > 12 {
                    Text(L("+\(outcome.largeFiles.count - 12) büyük dosya daha", "+\(outcome.largeFiles.count - 12) more large files"))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 8)
                }
            }
            .glassCard()
        }
    }

    // MARK: - Alt çubuk

    private var bottomBar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                if model.selectedItems.isEmpty {
                    Text(L("Temizlemek için kategori veya öğe seç.", "Select a category or item to clean."))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                } else {
                    Text(L(
                        "\(model.selectedItems.count) öğe seçildi · \(ByteFormatter.string(model.selectedBytes))",
                        "\(model.selectedItems.count) item(s) selected · \(ByteFormatter.string(model.selectedBytes))"
                    ))
                    .font(.system(size: 12.5, weight: .bold, design: .rounded).monospacedDigit())
                    if model.selectedContainsTrash {
                        Text(L("Çöp Kutusu öğeleri KALICI olarak silinecek.", "Trash items will be deleted PERMANENTLY."))
                            .font(.caption)
                            .foregroundStyle(Palette.danger)
                    } else {
                        Text(L("Seçilenler onay sonrası MacSuite Karantinası'na taşınır (geri yüklenebilir).", "Selected items move to recoverable MacSuite Quarantine after confirmation."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    model.requestClean()
                }
            } label: {
                Label(L("Seçilenleri İncele ve Temizle", "Review & Clean Selected"), systemImage: "checkmark.shield")
            }
            .buttonStyle(GradientButtonStyle(colors: model.selectedContainsTrash ? BrandPalette.sunset : BrandPalette.aqua))
            .disabled(model.selectedItems.isEmpty || model.isCleaning)
            .opacity(model.selectedItems.isEmpty ? 0.45 : 1)
        }
    }

    private func toggleCategory(_ category: CleanCategory, items: [ScanItem]) {
        let ids = items.map(\.id)
        if ids.allSatisfy({ model.selectedIDs.contains($0) }) {
            model.selectedIDs.subtract(ids)
        } else {
            model.selectedIDs.formUnion(ids)
        }
    }
}
