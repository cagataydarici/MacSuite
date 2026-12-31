import SwiftUI
import MacSuiteCore

struct DashboardView: View {
    @EnvironmentObject private var model: AppModel
    let section: SidebarSection

    private var items: [ScanItem] { model.sectionItems }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if section == .dashboard {
                        if model.isSmartScanning {
                            SmartScanProgressCard(progress: model.smartScanProgress) {
                                model.cancelSmartScan()
                            }
                        } else {
                            dashboardHero
                            if let outcome = model.smartScanOutcome {
                                SmartScanResultStrip(outcome: outcome) { model.showSmartScanResults = true }
                            }
                        }
                        categoryTiles
                    } else {
                        categoryHero
                        if section == .developer {
                            DeveloperHubPanel()
                        }
                    }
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
        .sheet(isPresented: $model.showSmartScanResults) {
            SmartScanResultsView()
                .environmentObject(model)
                .environmentObject(AppSettings.shared)
        }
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
                        Text(L("Taranıyor…", "Scanning…"))
                    }
                } else {
                    Label(L("Yeniden Tara", "Rescan"), systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(GradientButtonStyle())
            .disabled(model.isScanning)
            .opacity(model.isScanning ? 0.6 : 1)
            .help(L("Sistemi yeniden tara (⌘R)", "Rescan the system (⌘R)"))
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

    // MARK: - Temizlik kahramanı

    private var dashboardHero: some View {
        let categories = CleanCategory.allCases
        let total = model.report.totalBytes
        let reclaimableItems = model.report.items.filter { $0.category != .trash }.count
        let diskFraction = model.diskUsedFraction
        return HStack(alignment: .center, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Text(L("TEMİZLİK ÖZETİ", "CLEANUP SUMMARY"))
                        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(Palette.accent)
                    Badge(text: L("Güvenli", "Safe"), systemImage: "checkmark.shield.fill", tint: Palette.success)
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(ByteFormatter.string(total))
                        .font(.system(size: 42, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(Palette.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .shadow(color: Palette.accent.opacity(0.25), radius: 10, x: 0, y: 4)
                    Text(L("temizlenebilir", "reclaimable"))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                Text(L(
                    "\(reclaimableItems) öğe Karantina'ya taşınmaya hazır. Çöp Kutusu öğeleri yalnızca açık onayla kalıcı silinir.",
                    "\(reclaimableItems) item(s) ready to move to Quarantine. Trash items are only deleted permanently with explicit confirmation."
                ))
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button {
                        model.startSmartScan()
                    } label: {
                        Label(model.isSmartScanning ? L("Taranıyor…", "Scanning…") : L("Akıllı Tara", "Smart Scan"), systemImage: "sparkles")
                    }
                    .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
                    .disabled(model.isSmartScanning || model.isScanning)
                    .opacity(model.isSmartScanning || model.isScanning ? 0.55 : 1)
                    .help(L("Aşamalı, iptal edilebilir kapsamlı tarama", "Staged, cancellable comprehensive scan"))

                    Button {
                        model.selectAllVisible()
                    } label: {
                        Label(L("Tümünü Seç", "Select All"), systemImage: "checkmark.circle")
                    }
                    .buttonStyle(GlassButtonStyle())
                    .disabled(items.isEmpty || model.isScanning || model.isSmartScanning)
                    .opacity(items.isEmpty ? 0.45 : 1)

                    Button {
                        model.scan()
                    } label: {
                        Label(L("Hızlı Tara", "Quick Scan"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(GlassButtonStyle())
                    .disabled(model.isScanning || model.isSmartScanning)
                    .opacity(model.isScanning ? 0.55 : 1)
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Disk doluluk halkası
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 11)
                Circle()
                    .trim(from: 0, to: CGFloat(diskFraction))
                    .stroke(
                        AngularGradient(
                            colors: diskFraction > 0.9
                                ? [BrandPalette.garnet, Palette.danger, BrandPalette.champagne, BrandPalette.garnet]
                                : [BrandPalette.champagne, BrandPalette.bronze],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 11, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: (diskFraction > 0.9 ? Palette.danger : Palette.accent).opacity(0.45), radius: 8)
                VStack(spacing: -1) {
                    Text("%\(Int((diskFraction * 100).rounded()))")
                        .font(.system(size: 24, weight: .heavy, design: .rounded).monospacedDigit())
                    Text(L("dolu", "used"))
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 104, height: 104)
            .padding(.horizontal, 6)

            // Kategori kısa kırılımı
            VStack(spacing: 7) {
                ForEach(categories, id: \.self) { category in
                    let count = model.report.items(in: category).count
                    HStack(spacing: 8) {
                        IconTile(systemName: category.systemImage, colors: category.gradient, size: 24)
                        Text(category.title)
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(ByteFormatter.string(model.report.totalBytes(for: category)))
                            .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.primary.opacity(0.9))
                        Text("· \(count)")
                            .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6)
                    )
                }
            }
            .frame(width: 228)
        }
        .padding(18)
        .glassCard(cornerRadius: 24, tint: BrandPalette.champagne)
    }

    private var categoryHero: some View {
        let category = section.category
        let tint = category?.tint ?? Palette.accent
        return HStack(spacing: 14) {
            IconTile(systemName: section.systemImage, colors: category?.gradient ?? BrandPalette.cool, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 7) {
                    Text(section.title)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                    if let category {
                        Badge(text: category.safety.title, systemImage: category.safety.systemImage, tint: category.safety.tint)
                    }
                }
                Text(sectionSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 10)
            VStack(alignment: .trailing, spacing: 1) {
                Text(ByteFormatter.string(model.sectionTotalBytes))
                    .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(L("\(items.count) öğe", "\(items.count) item(s)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 22, tint: tint)
    }

    private var categoryTiles: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
        ) {
            ForEach(CleanCategory.allCases, id: \.self) { category in
                let bytes = model.report.totalBytes(for: category)
                let count = model.report.items(in: category).count
                Button {
                    switch category {
                    case .cache: model.section = .cache
                    case .log: model.section = .logs
                    case .developer: model.section = .developer
                    case .trash: model.section = .trash
                    }
                } label: {
                    HStack(spacing: 9) {
                        IconTile(systemName: category.systemImage, colors: category.gradient, size: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(category.title)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .lineLimit(1)
                            Text(ByteFormatter.string(bytes))
                                .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.secondary.opacity(0.6))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .glassCard(cornerRadius: 17, tint: category.tint)
                }
                .buttonStyle(.plain)
                .help(L("\(category.title): \(count) öğe", "\(category.title): \(count) item(s)"))
            }
        }
    }

    // MARK: - İstatistik kartları

    private var stats: some View {
        HStack(spacing: 14) {
            StatCard(
                title: section == .dashboard ? L("Toplam Taranabilir", "Total Reclaimable") : L("Bu Kategoride", "In This Category"),
                value: ByteFormatter.string(model.sectionTotalBytes),
                subtitle: L("\(items.count) öğe", "\(items.count) item(s)"),
                systemImage: "sparkles",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Seçili", "Selected"),
                value: ByteFormatter.string(model.selectedBytes),
                subtitle: L("\(model.selectedItems.count) öğe seçildi", "\(model.selectedItems.count) item(s) selected"),
                systemImage: "checkmark.circle.fill",
                tint: BrandPalette.blue
            )
            StatCard(
                title: L("Boş Disk Alanı", "Free Disk Space"),
                value: ByteFormatter.string(model.diskFreeBytes),
                subtitle: L("Toplam \(ByteFormatter.string(model.diskTotalBytes))", "Total \(ByteFormatter.string(model.diskTotalBytes))"),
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
                Text(L("Disk Kullanımı", "Disk Usage"))
                    .font(.headline)
                Spacer()
                Badge(
                    text: L("%\(Int((model.diskUsedFraction * 100).rounded())) dolu", "\(Int((model.diskUsedFraction * 100).rounded()))% used"),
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
                Text(L("Kullanılan: \(ByteFormatter.string(model.diskUsedBytes))", "Used: \(ByteFormatter.string(model.diskUsedBytes))"))
                Spacer()
                Text(L("Boş: \(ByteFormatter.string(model.diskFreeBytes))", "Free: \(ByteFormatter.string(model.diskFreeBytes))"))
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if model.diskUsedFraction > 0.9 {
                Label(
                    L("Diskin neredeyse dolu. Önbellekleri temizleyip Çöp Kutusu'nu boşaltmak iyi bir başlangıç.", "Your disk is almost full. Cleaning caches and emptying the Trash is a good start."),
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
                Text(L("Öğeler", "Items"))
                    .font(.headline)
                Spacer()
                if !items.isEmpty {
                    Button(model.allVisibleSelected ? L("Seçimi Temizle", "Clear Selection") : L("Tümünü Seç", "Select All")) {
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
        if model.isScanning { return L("Taranıyor…", "Scanning…") }
        if !model.hasScanned { return L("Henüz taranmadı.", "Not scanned yet.") }
        return L("Bu kategoride temizlenecek öğe yok.", "Nothing to clean in this category.")
    }

    private var emptyMessage: String {
        if model.isScanning {
            return L("Önbellekler, loglar, geliştirici önbellekleri ve Çöp Kutusu hesaplanıyor.", "Measuring caches, logs, developer caches and Trash.")
        }
        return L("Yeniden taramak için sağ üstteki Yeniden Tara düğmesini kullan.", "Use the Rescan button in the top right to scan again.")
    }

    // MARK: - Alt çubuk

    private var bottomBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                if model.selectedItems.isEmpty {
                    Text(L("Temizlemek için öğe seçin.", "Select items to clean."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(L("\(model.selectedItems.count) öğe seçildi · \(ByteFormatter.string(model.selectedBytes))", "\(model.selectedItems.count) item(s) selected · \(ByteFormatter.string(model.selectedBytes))"))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    if model.selectedContainsTrash {
                        Text(L("Çöp Kutusu öğeleri KALICI olarak silinecek.", "Trash items will be deleted PERMANENTLY."))
                            .font(.caption)
                            .foregroundStyle(Palette.danger)
                    } else {
                        Text(L("Karantina'ya taşınır; daha sonra geri yüklenebilir.", "Moved to Quarantine; can be restored later."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if model.isCleaning {
                ProgressView()
                    .controlSize(.small)
                Text(L("Temizleniyor…", "Cleaning…"))
                    .foregroundStyle(.secondary)
            }

            Button {
                model.requestClean()
            } label: {
                Label(
                    model.selectedContainsTrash ? L("Temizle", "Clean") : L("Karantinaya Taşı", "Move to Quarantine"),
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
                    .foregroundStyle(selected ? Palette.accent : Color.secondary.opacity(0.7))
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
        if selected { return Palette.accent.opacity(0.11) }
        if isHovering { return Color.primary.opacity(0.04) }
        return .clear
    }
}
