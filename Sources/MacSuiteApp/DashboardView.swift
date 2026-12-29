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
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(section.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text(sectionSubtitle)
                    .foregroundStyle(.secondary)
            }
            Spacer()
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
            .controlSize(.large)
            .disabled(model.isScanning)
            .help("Sistemi yeniden tara (⌘R)")
            .keyboardShortcut("r", modifiers: .command)
        }
    }

    private var sectionSubtitle: String {
        switch section {
        case .dashboard:
            return "Mac'in için güvenli temizlik — tamamen kendi kontrolünde."
        case .cache:
            return "Uygulama önbellekleri. Silinirse yeniden oluşturulur veya indirilir."
        case .logs:
            return "Uygulama ve sistem logları. Güvenle silinebilir."
        case .trash:
            return "Çöp Kutusu içeriği. Boşaltmak kalıcıdır; dikkatle kullanılmalıdır."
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
                tint: .teal
            )
            StatCard(
                title: "Seçili",
                value: ByteFormatter.string(model.selectedBytes),
                subtitle: "\(model.selectedItems.count) öğe seçildi",
                systemImage: "checkmark.circle.fill",
                tint: .blue
            )
            StatCard(
                title: "Boş Disk Alanı",
                value: ByteFormatter.string(model.diskFreeBytes),
                subtitle: "Toplam \(ByteFormatter.string(model.diskTotalBytes))",
                systemImage: "internaldrive.fill",
                tint: model.diskUsedFraction > 0.9 ? .red : .green
            )
        }
    }

    // MARK: - Disk kartı

    private var diskCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Disk Kullanımı", systemImage: "internaldrive")
                    .font(.headline)
                Spacer()
                Text("%\(Int((model.diskUsedFraction * 100).rounded())) dolu")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(model.diskUsedFraction > 0.9 ? .red : .secondary)
            }

            ProgressView(value: model.diskUsedFraction)
                .tint(model.diskUsedFraction > 0.9 ? .red : .accentColor)
                .scaleEffect(y: 1.6)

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
                .foregroundStyle(.red)
            }
        }
        .padding(16)
        .glassCard()
    }

    // MARK: - Öğe listesi

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("Öğeler", systemImage: "list.bullet")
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
                    .buttonStyle(.link)
                    .font(.subheadline)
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
                .foregroundStyle(model.isScanning ? Color.secondary : Color.green)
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
            return "Önbellekler, loglar ve Çöp Kutusu hesaplanıyor."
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
                            .foregroundStyle(.red)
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
                Label("Seçilenleri Temizle", systemImage: "trash")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(model.selectedContainsTrash ? .red : .accentColor)
            .disabled(model.selectedItems.isEmpty || model.isCleaning || model.isScanning)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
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

                Image(systemName: item.category.systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.category.tint)
                    .frame(width: 32, height: 32)
                    .background(
                        item.category.tint.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous)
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
