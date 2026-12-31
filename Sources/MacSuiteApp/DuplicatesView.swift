import AppKit
import ImageIO
import SwiftUI
import MacSuiteCore

struct DuplicatesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    private var folderButtonTitle: String {
        settings.quarantineDuplicates ? L("Seçilenleri Karantina'ya Taşı", "Move Selected to Quarantine") : L("Seçilenleri Çöp Kutusu'na Taşı", "Move Selected to Trash")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                controlsCard
                if model.isScanningDuplicates {
                    scanningCard
                }
                if let result = model.duplicateResult {
                    summary(result)
                    if !result.allGroups.isEmpty {
                        selectionBar
                        groupsList(result)
                    } else if !model.isScanningDuplicates {
                        emptyCard(result)
                    }
                } else if !model.isScanningDuplicates {
                    placeholderCard
                }
                notesCard
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .alert(
            settings.quarantineDuplicates ? L("Dosyalar Karantina'ya taşınsın mı?", "Move files to Quarantine?") : L("Dosyalar Çöp Kutusu'na taşınsın mı?", "Move files to the Trash?"),
            isPresented: $model.showDuplicateConfirmation
        ) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(settings.quarantineDuplicates ? L("Karantinaya Taşı", "Move to Quarantine") : L("Çöp Kutusu'na Taşı", "Move to Trash"), role: settings.quarantineDuplicates ? nil : .destructive) {
                model.performDuplicateRemoval()
            }
        } message: {
            Text(model.duplicateConfirmationMessage)
        }
        .sheet(isPresented: $model.showDuplicateSummary) {
            DuplicateSummaryView()
                .environmentObject(model)
                .environmentObject(settings)
        }
    }

    // MARK: - Başlık

    private var header: some View {
        PageHeader(
            title: L("Yinelenenler", "Duplicates"),
            subtitle: L("SHA-256 birebir kopyalar + dHash benzer fotoğraflar — silmeden önce her dosyayı sen onaylarsın.", "SHA-256 exact copies + dHash similar photos — you approve every file before removal."),
            systemImage: "doc.on.doc.fill",
            colors: BrandPalette.sunset
        ) {
            if model.isScanningDuplicates {
                Button(L("İptal", "Cancel")) {
                    model.cancelDuplicateScan()
                }
                .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
            } else {
                Button {
                    model.startDuplicateScan()
                } label: {
                    Label(L("Tara", "Scan"), systemImage: "magnifyingglass")
                }
                .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
                .disabled(model.duplicateRoots.isEmpty)
                .opacity(model.duplicateRoots.isEmpty ? 0.5 : 1)
            }
        }
    }

    // MARK: - Klasörler & seçenekler

    private var presetFolders: [(title: String, id: String, url: URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            (L("İndirilenler", "Downloads"), "downloads", home.appendingPathComponent("Downloads", isDirectory: true)),
            (L("Belgeler", "Documents"), "documents", home.appendingPathComponent("Documents", isDirectory: true)),
            (L("Masaüstü", "Desktop"), "desktop", home.appendingPathComponent("Desktop", isDirectory: true)),
            (L("Resimler", "Pictures"), "pictures", home.appendingPathComponent("Pictures", isDirectory: true))
        ]
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "folder.fill", colors: BrandPalette.sunset, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Taranacak Klasörler", "Folders to Scan"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(model.duplicateRoots.isEmpty
                         ? L("Henüz klasör seçilmedi — birden fazla klasör ekleyebilirsin.", "No folders selected yet — you can add multiple folders.")
                         : L("\(model.duplicateRoots.count) klasör birlikte taranacak", "\(model.duplicateRoots.count) folder(s) will be scanned together"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if !model.duplicateRoots.isEmpty && !model.isScanningDuplicates {
                    Button(L("Temizle", "Clear")) {
                        model.clearDuplicateRoots()
                    }
                    .buttonStyle(GlassButtonStyle())
                }
                Button {
                    chooseFolders()
                } label: {
                    Label(L("Klasör Ekle…", "Add Folder…"), systemImage: "plus")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(model.isScanningDuplicates)
            }

            if !model.duplicateRoots.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(model.duplicateRoots, id: \.self) { url in
                            HStack(spacing: 6) {
                                Image(systemName: "folder.fill")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(BrandPalette.amber)
                                Text((url.path as NSString).abbreviatingWithTildeInPath)
                                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                if !model.isScanningDuplicates {
                                    Button {
                                        model.removeDuplicateRoot(url)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .help(L("Klasörü listeden çıkar", "Remove folder from list"))
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Capsule()
                            )
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 0.8))
                        }
                    }
                    .padding(.vertical, 1)
                }
            }

            HStack(spacing: 8) {
                Text(L("Hızlı:", "Quick:"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(presetFolders, id: \.id) { preset in
                    let exists = FileManager.default.fileExists(atPath: preset.url.path)
                    let selected = model.isDuplicateRootSelected(preset.url)
                    Button {
                        model.toggleDuplicateRoot(preset.url)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 10))
                            Text(preset.title)
                        }
                    }
                    .buttonStyle(GlassButtonStyle(tint: selected ? BrandPalette.amber : nil))
                    .disabled(!exists || model.isScanningDuplicates)
                    .opacity(exists ? 1 : 0.4)
                }
                Spacer(minLength: 4)
                Picker(L("En az boyut", "Min size"), selection: $model.duplicateMinimumSize) {
                    Text("100 KB").tag(Int64(100 * 1024))
                    Text("1 MB").tag(Int64(1_048_576))
                    Text("10 MB").tag(Int64(10 * 1024 * 1024))
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 196)
                .help(L("Bu boyutun altındaki dosyalar birebir kopya taramasına girmez (benzer fotoğraflar 64 KB üzeri)", "Files below this size are skipped for exact matching (similar photos above 64 KB)"))
                .disabled(model.isScanningDuplicates)
            }

            HStack(spacing: 8) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(L("Fotoğraf benzerliği", "Photo similarity"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker(L("Fotoğraf benzerliği", "Photo similarity"), selection: $model.duplicateSimilarityThreshold) {
                    Text(L("Katı · 4 bit", "Strict · 4 bits")).tag(4)
                    Text(L("Dengeli · 8 bit", "Balanced · 8 bits")).tag(8)
                    Text(L("Varsayılan · 10 bit", "Default · 10 bits")).tag(10)
                    Text(L("Gevşek · 14 bit", "Loose · 14 bits")).tag(14)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 420)
                .help(L("İki fotoğrafın dHash'leri arasında izin verilen en fazla farklı bit; düşük değer daha katıdır. Değişiklik bir sonraki taramada geçerli olur.", "Maximum differing dHash bits allowed between two photos; lower is stricter. Applies to the next scan."))
                .disabled(model.isScanningDuplicates)
                Spacer(minLength: 4)
                if let result = model.duplicateResult, !model.isScanningDuplicates {
                    Text(result.similarGroups.isEmpty
                         ? L("Son taramada benzer fotoğraf yok", "No similar photos in the last scan")
                         : L("Son tarama: \(result.similarGroups.count) benzer fotoğraf grubu", "Last scan: \(result.similarGroups.count) similar photo group(s)"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .glassCard(tint: BrandPalette.amber)
    }

    private var scanningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(model.duplicateProgress?.phase ?? L("Taranıyor…", "Scanning…"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Spacer()
                if let progress = model.duplicateProgress, progress.total > 0 {
                    Text("\(progress.processed) / \(progress.total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            if let progress = model.duplicateProgress, progress.total > 0 {
                GradientProgressBar(
                    value: Double(progress.processed) / Double(progress.total),
                    tint: BrandPalette.amber,
                    height: 7
                )
            }
            Text(L("Önce dosya boyutu, sonra ilk 64 KB ve tam SHA-256 karşılaştırılır; ardından görseller dHash ile benzerlik için taranır. Paketler (.app vb.), sembolik bağlantılar ve gizli dosyalar taranmaz.", "Size first, then 64 KB head and full SHA-256; images are then compared by dHash for similarity. Packages (.app etc.), symlinks and hidden files are skipped."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .glassCard(tint: BrandPalette.amber)
    }

    private func summary(_ result: DuplicateScanResult) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
            spacing: 14
        ) {
            StatCard(
                title: L("Birebir Gruplar", "Exact Groups"),
                value: "\(result.groups.count)",
                subtitle: L("\(result.filesScanned) dosya tarandı", "\(result.filesScanned) files scanned"),
                systemImage: "doc.on.doc.fill",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Fazla Kopya", "Extra Copies"),
                value: "\(result.duplicateFileCount)",
                subtitle: L("hard link hariç", "excluding hard links"),
                systemImage: "square.on.square",
                tint: BrandPalette.amber
            )
            StatCard(
                title: L("Benzer Fotoğraflar", "Similar Photos"),
                value: "\(result.similarGroups.count)",
                subtitle: L("\(result.similarFileCount) fazla kopya (dHash)", "\(result.similarFileCount) extra copy(s) (dHash)"),
                systemImage: "photo.on.rectangle.angled",
                tint: BrandPalette.pink
            )
            StatCard(
                title: L("Kazanılabilir Alan", "Reclaimable"),
                value: ByteFormatter.string(result.totalReclaimableBytes + result.totalSimilarReclaimableBytes),
                subtitle: L("üst sınır — APFS klonlarında daha az", "upper bound — less on APFS clones"),
                systemImage: "internaldrive.fill",
                tint: BrandPalette.blue
            )
        }
    }

    private var selectionBar: some View {
        HStack(spacing: 10) {
            Button(L("Önerilenleri Seç", "Select Recommended")) {
                model.selectRecommendedDuplicates()
            }
            .buttonStyle(GlassButtonStyle())
            Button(L("Seçimi Temizle", "Clear Selection")) {
                model.clearDuplicateSelection()
            }
            .buttonStyle(GlassButtonStyle())
            .disabled(model.duplicateSelectedPaths.isEmpty)

            Spacer()

            if !model.duplicateSelectedFiles.isEmpty {
                Text(L("\(model.duplicateSelectedFiles.count) dosya · \(ByteFormatter.string(model.duplicateSelectedBytes))", "\(model.duplicateSelectedFiles.count) file(s) · \(ByteFormatter.string(model.duplicateSelectedBytes))"))
                    .font(.caption.weight(.semibold).monospacedDigit())
            }

            Button {
                model.requestDuplicateRemoval()
            } label: {
                Label(folderButtonTitle, systemImage: settings.quarantineDuplicates ? "archivebox" : "trash")
            }
            .buttonStyle(GradientButtonStyle(colors: settings.quarantineDuplicates ? BrandPalette.aqua : BrandPalette.cool))
            .disabled(model.duplicateSelectedFiles.isEmpty)
            .opacity(model.duplicateSelectedFiles.isEmpty ? 0.45 : 1)
        }
    }

    private func groupsList(_ result: DuplicateScanResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if !result.groups.isEmpty {
                sectionHeader(
                    title: L("Birebir Aynı Dosyalar (SHA-256)", "Exact Duplicates (SHA-256)"),
                    subtitle: L("İçerikleri bit bit aynı; her grupta en eski kopya korunmak üzere önerilir.", "Byte-for-byte identical; the oldest copy in each group is suggested to keep."),
                    systemImage: "checkmark.seal.fill",
                    colors: BrandPalette.aqua
                )
                ForEach(result.groups) { group in
                    DuplicateGroupCard(group: group)
                }
            }
            if !result.similarGroups.isEmpty {
                sectionHeader(
                    title: L("Benzer Fotoğraflar (dHash)", "Similar Photos (dHash)"),
                    subtitle: L("Birebir aynı değil; yakın görsel içerik. Silmeden önce gözle kontrol etmen önerilir.", "Not exact copies; visually close. Review before removing."),
                    systemImage: "photo.on.rectangle.angled",
                    colors: BrandPalette.pinkViolet
                )
                ForEach(result.similarGroups) { group in
                    DuplicateGroupCard(group: group)
                }
            }
        }
    }

    private func sectionHeader(title: String, subtitle: String, systemImage: String, colors: [Color]) -> some View {
        HStack(spacing: 10) {
            IconTile(systemName: systemImage, colors: colors, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private func emptyCard(_ result: DuplicateScanResult) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(BrandPalette.success)
            VStack(alignment: .leading, spacing: 3) {
                Text(L("Yinelenen dosya veya benzer fotoğraf bulunamadı.", "No duplicates or similar photos found."))
                    .font(.headline)
                Text(L("\(result.filesScanned) dosya tarandı; seçili eşiklerin üzerinde aynı veya benzer içerikli kopya yok.", "\(result.filesScanned) files scanned; no identical or similar copies above the selected thresholds."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .glassCard()
    }

    private var placeholderCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("Başlamak için bir veya birkaç klasör seç", "Select one or more folders to start"))
                .font(.headline)
            Text(L("Yukarıdan \"Klasör Ekle…\" ile birden fazla klasör seçebilir veya hızlı klasörleri işaretleyebilirsin. Tarama salt okunurdur; hiçbir dosya otomatik silinmez. Birebir kopyalar SHA-256 ile, benzer fotoğraflar dHash ile gruplanır; her grupta en eski kopya \"Önerilen: sakla\" olarak işaretlenir.", "Use \"Add Folder…\" to pick multiple folders or tick the quick folders. Scanning is read-only; nothing is removed automatically. Exact copies are grouped by SHA-256 and similar photos by dHash; the oldest copy is marked \"Suggested: keep\"."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard()
    }

    private var notesCard: some View {
        Label(
            L("Yalnızca birebir aynı içerik (SHA-256) ve görsel olarak yakın fotoğraflar (64 bit dHash, ≤ \(model.duplicateSimilarityThreshold) bit fark) listelenir; benzerlik yanlış pozitif üretebilir. Eşiği düşürmek daha katı, yükseltmek daha gevşek sonuç verir. Sabit bağlantılar (hard link) ek kopya sayılmaz ve taşınamaz. APFS klonları paylaşılan bloklar nedeniyle gerçek kazanımı üst sınırdan düşük gösterebilir. Karantina tercihi Ayarlar'dan değiştirilebilir.", "Only byte-identical content (SHA-256) and visually close photos (64-bit dHash, ≤ \(model.duplicateSimilarityThreshold) bits apart) are listed; similarity can produce false positives. A lower threshold is stricter, a higher one looser. Hard links are not counted or moved. APFS clones may reduce actual reclaim below the upper bound. The Quarantine preference can be changed in Settings."),
            systemImage: "info.circle"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    // MARK: - Yardımcılar

    private func chooseFolders() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        panel.prompt = L("Ekle", "Add")
        panel.message = L("Yinelenen taraması için bir veya birden fazla klasör seç", "Select one or more folders to scan for duplicates")
        if panel.runModal() == .OK {
            for url in panel.urls {
                model.addDuplicateRoot(url)
            }
            if !panel.urls.isEmpty {
                model.startDuplicateScan()
            }
        }
    }
}

// MARK: - Yerel görsel küçük resimleri (Quick Look benzeri, salt okunur)

enum DuplicateThumbnailLoader {
    private static let cache = NSCache<NSString, NSImage>()

    static func isImage(_ path: String) -> Bool {
        PerceptualHash.imageExtensions.contains((path as NSString).pathExtension.lowercased())
    }

    static func cached(path: String) -> NSImage? {
        cache.object(forKey: path as NSString)
    }

    /// Downsampled image data (JPEG/PNG) produced off the main thread; nil for non-images or unreadable files.
    static func loadData(path: String, maxPixel: Int = 96) -> Data? {
        guard isImage(path),
              let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data as CFMutableData, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, cgImage, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    static func store(_ image: NSImage, for path: String) {
        cache.setObject(image, forKey: path as NSString)
    }
}

struct DuplicateThumbnailView: View {
    let path: String
    var size: CGFloat = 36
    @State private var image: NSImage?

    private var isImage: Bool { DuplicateThumbnailLoader.isImage(path) }

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.medium)
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: isImage ? "photo" : "doc.fill")
                    .font(.system(size: size * 0.36, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
        .task(id: path) {
            guard isImage else { return }
            if let cached = DuplicateThumbnailLoader.cached(path: path) {
                image = cached
                return
            }
            let data = await Task.detached(priority: .utility) {
                DuplicateThumbnailLoader.loadData(path: path)
            }.value
            guard !Task.isCancelled, let data, let loaded = NSImage(data: data) else { return }
            DuplicateThumbnailLoader.store(loaded, for: path)
            image = loaded
        }
    }
}

struct DuplicateGroupCard: View {
    let group: DuplicateGroup

    private var keepSuggestedID: String? {
        group.files.first { !$0.isHardLinkCopy }?.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                IconTile(
                    systemName: group.isSimilar ? "photo.on.rectangle.angled" : "doc.on.doc.fill",
                    colors: group.isSimilar ? BrandPalette.pinkViolet : BrandPalette.aqua,
                    size: 32
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text(group.displayName)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(headerDetail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text(L("\(group.duplicateCount) fazla kopya", "\(group.duplicateCount) extra copy(s)"))
                        .font(.caption.weight(.semibold))
                    Text(L("kazanılabilir \(ByteFormatter.string(group.reclaimableBytes))", "reclaimable \(ByteFormatter.string(group.reclaimableBytes))"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            ForEach(Array(group.files.enumerated()), id: \.element.id) { index, file in
                DuplicateFileRow(file: file, keepSuggested: file.id == keepSuggestedID)
                if index < group.files.count - 1 {
                    Divider().padding(.leading, 86)
                }
            }
        }
        .glassCard(tint: group.isSimilar ? BrandPalette.pink : BrandPalette.cyan)
    }

    private var headerDetail: String {
        if group.isSimilar {
            let bits = group.similarityBits ?? 0
            return L(
                "\(group.files.count) fotoğraf · benzerlik ≤ \(bits) bit · dHash \(group.sha256.prefix(10))…",
                "\(group.files.count) photos · similarity ≤ \(bits) bits · dHash \(group.sha256.prefix(10))…"
            )
        }
        return L(
            "\(group.files.count) dosya · her biri \(ByteFormatter.string(group.bytesPerFile)) · SHA-256 \(group.sha256.prefix(12))…",
            "\(group.files.count) files · \(ByteFormatter.string(group.bytesPerFile)) each · SHA-256 \(group.sha256.prefix(12))…"
        )
    }
}

struct DuplicateFileRow: View {
    @EnvironmentObject private var model: AppModel
    let file: DuplicateFile
    let keepSuggested: Bool

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    private var selected: Bool { model.isDuplicateSelected(file) }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            if file.isHardLinkCopy {
                Image(systemName: "link")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                    .help(L("Sabit bağlantı (hard link) — aynı veriye işaret eder, ek disk alanı kaplamaz", "Hard link — points to the same data, uses no extra space"))
            } else {
                Button {
                    model.toggleDuplicateSelection(file)
                } label: {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(selected ? Palette.accent : Color.secondary.opacity(0.7))
                }
                .buttonStyle(.plain)
                .frame(width: 20)
                .help(selected ? L("Seçimi kaldır", "Deselect") : L("Taşımak üzere seç", "Select to move"))
            }

            DuplicateThumbnailView(path: file.path)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(file.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if keepSuggested {
                        Badge(text: L("Önerilen: sakla", "Suggested: keep"), systemImage: "star.fill", tint: BrandPalette.success)
                    }
                    if file.isHardLinkCopy {
                        Badge(text: L("Hard link — ek alan kaplamaz", "Hard link — no extra space"), systemImage: "link", tint: .secondary)
                    }
                    if let modifiedAt = file.modifiedAt {
                        Text(Self.dateFormatter.string(from: modifiedAt))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(file.displayPath)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            Text(ByteFormatter.string(file.bytes))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(selected ? Palette.accent.opacity(0.10) : Color.clear)
        .opacity(file.isHardLinkCopy ? 0.75 : 1)
    }
}

struct DuplicateSummaryView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var result: DuplicateRemovalOutcome? { model.lastDuplicateRemoval }
    private var usedQuarantine: Bool { model.lastDuplicateUsedQuarantine }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(
                    systemName: result?.succeeded == true ? (usedQuarantine ? "archivebox.fill" : "checkmark.seal.fill") : "exclamationmark.triangle.fill",
                    colors: result?.succeeded == true ? (usedQuarantine ? [BrandPalette.teal, BrandPalette.violet] : BrandPalette.green) : BrandPalette.sunset,
                    size: 44
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(usedQuarantine ? L("Karantinaya Taşındı", "Moved to Quarantine") : L("Yinelenenler Taşındı", "Duplicates Moved"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    if let result {
                        Text(usedQuarantine
                             ? L("\(result.movedPaths.count) dosya Karantina'ya taşındı (üst sınır \(ByteFormatter.string(result.movedBytes)))", "\(result.movedPaths.count) file(s) moved to Quarantine (upper bound \(ByteFormatter.string(result.movedBytes)))")
                             : L("\(result.movedPaths.count) dosya Çöp Kutusu'na taşındı (üst sınır \(ByteFormatter.string(result.movedBytes)))", "\(result.movedPaths.count) file(s) moved to Trash (upper bound \(ByteFormatter.string(result.movedBytes)))"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if let result = result {
                if !result.failures.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Taşınamayanlar", "Could not move"))
                            .font(.caption.weight(.semibold))
                        ForEach(result.failures, id: \.self) { failure in
                            Text("\(failure.path): \(failure.message)")
                                .font(.caption2)
                                .foregroundStyle(Palette.danger)
                                .lineLimit(2)
                        }
                    }
                }
                if usedQuarantine {
                    Text(L("Dosyalar geri yüklenebilir Karantina arşivine taşındı; kalıcı silinene kadar diskte yer kaplar. Karantina sayfasından geri yükleyebilir veya kalıcı silebilirsin. Her grupta en az bir kopya bırakman önerilir.", "Files moved to the recoverable Quarantine archive; they still use disk space until permanently deleted. Restore or permanently delete them from the Quarantine page. Keeping at least one copy per group is recommended."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(L("Dosyalar Çöp Kutusu'na taşındı; alanın açılması için Çöp Kutusu boşaltılmalıdır. Her grupta en az bir kopya bırakman önerilir.", "Files moved to the Trash; empty the Trash to reclaim space. Keeping at least one copy per group is recommended."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                if usedQuarantine {
                    Button {
                        dismiss()
                        model.section = .quarantine
                    } label: {
                        Label(L("Karantinayı Aç", "Open Quarantine"), systemImage: "archivebox")
                    }
                    .buttonStyle(GlassButtonStyle(tint: BrandPalette.teal))
                }
                Spacer()
                Button(L("Kapat", "Close")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(GradientButtonStyle())
            }
        }
        .padding(24)
        .frame(width: 560)
        .background { AppBackdrop() }
    }
}
