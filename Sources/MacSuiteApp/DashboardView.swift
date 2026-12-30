import SwiftUI
import MacSuiteCore

struct DashboardView: View {
    @EnvironmentObject private var model: AppModel
    let section: SidebarSection

    private var items: [ScanItem] { model.sectionItems }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    stats
                    if section == .dashboard {
                        diskCard
                    }
                    listCard
                }
                .padding(24)
            }
            Divider()
            bottomBar
        }
        .background { AppBackdrop() }
    }

    // MARK: - Başlık

    private var header: some View {
        PageHeader(
            eyebrow: L("MACSUITE · TEMİZLİK", "MACSUITE · CLEANUP"),
            title: section.title,
            subtitle: sectionSubtitle,
            systemImage: section.systemImage,
            colors: section.category?.gradient ?? BrandPalette.brand
        ) {
            Button {
                model.scan()
            } label: {
                if model.isScanning {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Taranıyor…")
                    }
                } else {
                    Label("Yeniden Tara", systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(GradientButtonStyle())
            .disabled(model.isScanning)
            .opacity(model.isScanning ? 0.6 : 1)
            .help("Sistemi yeniden tara (⌘R)")
            .keyboardShortcut("r", modifiers: .command)
        }
    }

    private var sectionSubtitle: String {
        switch section {
        case .dashboard:
            return L("Mac'in için güvenli temizlik — tamamen kendi kontrolünde.", "Safe cleaning for your Mac — fully under your control.")
        case .cache:
            return L("Uygulama önbellekleri. Silinirse yeniden oluşturulur veya indirilir.", "Application caches. Recreated or downloaded again when removed.")
        case .logs:
            return L("Uygulama ve sistem logları. Güvenle silinebilir.", "Application and system logs. Safe to remove.")
        case .developer:
            return L("Geliştirici araç zinciri önbellekleri. Silinirse yeniden oluşturulur veya indirilir.", "Developer toolchain caches. Recreated or downloaded again when removed.")
        case .trash:
            return L("Çöp Kutusu içeriği. Boşaltmak kalıcıdır; dikkatle kullanılmalıdır.", "Trash contents. Emptying is permanent; use with care.")
        default:
            return ""
        }
    }

    // MARK: - İstatistik kartları

    private var stats: some View {
        HStack(spacing: 14) {
            StatCard(
                title: section == .dashboard ? "Toplam Taranabilir" : "Bu Kategoride",
                value: ByteFormatter.string(model.sectionTotalBytes),
                subtitle: "\(items.count) öğe",
                systemImage: "sparkles",
                tint: BrandPalette.teal
            )
            StatCard(
                title: "Seçili",
                value: ByteFormatter.string(model.selectedBytes),
                subtitle: "\(model.selectedItems.count) öğe seçildi",
                systemImage: "checkmark.circle.fill",
                tint: BrandPalette.blue
            )
            StatCard(
                title: "Boş Disk Alanı",
                value: ByteFormatter.string(model.diskFreeBytes),
                subtitle: "Toplam \(ByteFormatter.string(model.diskTotalBytes))",
                systemImage: "internaldrive.fill",
                tint: model.diskUsedFraction > 0.9 ? Palette.danger : Palette.success
            )
        }
    }

    // MARK: - Disk kartı

    private var diskCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "internaldrive.fill", colors: BrandPalette.sunset, size: 30)
                Text("Disk Kullanımı")
                    .font(.headline)
                Spacer()
                Badge(
                    text: "%\(Int((model.diskUsedFraction * 100).rounded())) dolu",
                    systemImage: "chart.pie.fill",
                    tint: model.diskUsedFraction > 0.9 ? BrandPalette.coral : BrandPalette.amber
                )
            }

            GradientProgressBar(
                value: model.diskUsedFraction,
                tint: model.diskUsedFraction > 0.9 ? BrandPalette.coral : BrandPalette.amber,
                height: 8
            )

            HStack {
                Text("Kullanılan: \(ByteFormatter.string(model.diskUsedBytes))")
                Spacer()
                Text("Boş: \(ByteFormatter.string(model.diskFreeBytes))")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if model.diskUsedFraction > 0.9 {
                Label(
                    "Diskin neredeyse dolu. Önbellekleri temizleyip Çöp Kutusu'nu boşaltmak iyi bir başlangıç.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.caption)
                .foregroundStyle(Palette.danger)
            }
        }
        .padding(16)
        .glassCard()
    }

    // MARK: - Öğe listesi

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "list.bullet", colors: BrandPalette.cool, size: 28)
                Text("Öğeler")
                    .font(.headline)
                Spacer()
                if !items.isEmpty {
                    Button(model.allVisibleSelected ? "Seçimi Temizle" : "Tümünü Seç") {
                        if model.allVisibleSelected {
                            model.clearSelection()
                        } else {
                            model.selectAllVisible()
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            if items.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(items) { item in
                        ItemRow(item: item)
                        if item.id != items.last?.id {
                            Divider().padding(.leading, 58)
                        }
                    }
                }
            }
        }
        .glassCard()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: model.isScanning ? "magnifyingglass" : "checkmark.seal.fill")
                .font(.system(size: 34))
                .foregroundStyle(model.isScanning ? Color.secondary : Palette.success)
            Text(emptyTitle)
                .font(.headline)
            Text(emptyMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }

    private var emptyTitle: String {
        if model.isScanning { return "Taranıyor…" }
        if !model.hasScanned { return "Henüz taranmadı." }
        return "Bu kategoride temizlenecek öğe yok."
    }

    private var emptyMessage: String {
        if model.isScanning {
            return "Önbellekler, loglar, geliştirici önbellekleri ve Çöp Kutusu hesaplanıyor."
        }
        return "Yeniden taramak için sağ üstteki Yeniden Tara düğmesini kullan."
    }

    // MARK: - Alt çubuk

    private var bottomBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                if model.selectedItems.isEmpty {
                    Text("Temizlemek için öğe seçin.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(model.selectedItems.count) öğe seçildi · \(ByteFormatter.string(model.selectedBytes))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    if model.selectedContainsTrash {
                        Text("Çöp Kutusu öğeleri KALICI olarak silinecek.")
                            .font(.caption)
                            .foregroundStyle(Palette.danger)
                    } else {
                        Text("Karantina'ya taşınır; daha sonra geri yüklenebilir.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if model.isCleaning {
                ProgressView()
                    .controlSize(.small)
                Text("Temizleniyor…")
                    .foregroundStyle(.secondary)
            }

            Button {
                model.requestClean()
            } label: {
                Label(
                    model.selectedContainsTrash ? "Temizle" : "Karantinaya Taşı",
                    systemImage: model.selectedContainsTrash ? "trash" : "archivebox"
                )
                .fontWeight(.semibold)
            }
            .buttonStyle(GradientButtonStyle(colors: model.selectedContainsTrash ? BrandPalette.sunset : BrandPalette.cool))
            .disabled(model.selectedItems.isEmpty || model.isCleaning || model.isScanning)
            .opacity(model.selectedItems.isEmpty || model.isCleaning || model.isScanning ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Öğe satırı

struct ItemRow: View {
    @EnvironmentObject private var model: AppModel
    let item: ScanItem

    @State private var isHovering = false

    private var selected: Bool { model.isSelected(item) }

    var body: some View {
        Button {
            model.toggle(item)
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary.opacity(0.7))
                    .frame(width: 26)

                IconTile(
                    systemName: item.category.systemImage,
                    colors: item.category.gradient,
                    size: 32
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(item.name)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Badge(
                            text: item.safety.title,
                            systemImage: item.safety.systemImage,
                            tint: item.safety.tint
                        )
                    }
                    Text(item.displayPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if let note = item.note {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: 12)

                Text(ByteFormatter.string(item.byteSize))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(selected ? Color.primary : Color.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .background(rowBackground)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }

    private var rowBackground: Color {
        if selected { return Color.accentColor.opacity(0.10) }
        if isHovering { return Color.primary.opacity(0.04) }
        return .clear
    }
}
