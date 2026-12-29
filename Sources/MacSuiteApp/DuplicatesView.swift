import AppKit
import SwiftUI
import MacSuiteCore

struct DuplicatesView: View {
    @EnvironmentObject private var model: AppModel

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
                    if !result.groups.isEmpty {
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
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
        .alert("Yinelenen dosyalar Çöp Kutusu'na taşınsın mı?", isPresented: $model.showDuplicateConfirmation) {
            Button("Vazgeç", role: .cancel) {}
            Button("Çöp Kutusu'na Taşı", role: .destructive) {
                model.performDuplicateRemoval()
            }
        } message: {
            Text(model.duplicateConfirmationMessage)
        }
        .sheet(isPresented: $model.showDuplicateSummary) {
            DuplicateSummaryView()
                .environmentObject(model)
        }
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Yinelenenler")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("SHA-256 içerik karşılaştırması — silmeden önce her dosyayı sen onaylarsın.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if model.isScanningDuplicates {
                Button("İptal") {
                    model.cancelDuplicateScan()
                }
                .controlSize(.large)
            } else {
                Button {
                    model.startDuplicateScan()
                } label: {
                    Label("Tara", systemImage: "magnifyingglass")
                }
                .controlSize(.large)
                .disabled(model.duplicateRoot == nil)
            }
        }
    }

    // MARK: - Klasör & seçenekler

    private var presetFolders: [(title: String, id: String, url: URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            ("İndirilenler", "downloads", home.appendingPathComponent("Downloads", isDirectory: true)),
            ("Belgeler", "documents", home.appendingPathComponent("Documents", isDirectory: true)),
            ("Masaüstü", "desktop", home.appendingPathComponent("Desktop", isDirectory: true)),
            ("Resimler", "pictures", home.appendingPathComponent("Pictures", isDirectory: true))
        ]
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("Klasör", systemImage: "folder")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(displayPath(model.duplicateRoot))
                    .font(.caption)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                Spacer()
                Button("Klasör Seç…") { chooseFolder() }
                    .controlSize(.small)
            }

            HStack(spacing: 8) {
                Text("Hızlı:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(presetFolders, id: \.id) { preset in
                    Button(preset.title) {
                        model.startDuplicateScan(root: preset.url)
                    }
                    .controlSize(.small)
                    .disabled(!FileManager.default.fileExists(atPath: preset.url.path) || model.isScanningDuplicates)
                }
                Spacer()
                Picker("En az boyut", selection: $model.duplicateMinimumSize) {
                    Text("100 KB").tag(Int64(100 * 1024))
                    Text("1 MB").tag(Int64(1_048_576))
                    Text("10 MB").tag(Int64(10 * 1024 * 1024))
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 210)
                .help("Bu boyutun altındaki dosyalar taranmaz")
                .disabled(model.isScanningDuplicates)
            }
        }
        .padding(14)
        .glassCard()
    }

    private var scanningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(model.duplicateProgress?.phase ?? "Taranıyor…")
                    .font(.headline)
                Spacer()
                if let progress = model.duplicateProgress, progress.total > 0 {
                    Text("\(progress.processed) / \(progress.total) dosya")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            if let progress = model.duplicateProgress, progress.total > 0 {
                ProgressView(value: min(1, max(0, Double(progress.processed) / Double(progress.total))))
                    .tint(.accentColor)
            }
            Text("Önce dosya boyutu, sonra ilk 64 KB ve tam SHA-256 karşılaştırılır; büyük dosyalar önceliklidir. Paketler (.app vb.), sembolik bağlantılar ve gizli dosyalar taranmaz.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .glassCard()
    }

    private func summary(_ result: DuplicateScanResult) -> some View {
        HStack(spacing: 14) {
            StatCard(
                title: "Gruplar",
                value: "\(result.groups.count)",
                subtitle: "\(result.filesScanned) dosya tarandı",
                systemImage: "doc.on.doc.fill",
                tint: .teal
            )
            StatCard(
                title: "Fazla Kopya",
                value: "\(result.duplicateFileCount)",
                subtitle: "silinebilir kopya (hard link hariç)",
                systemImage: "square.on.square",
                tint: .orange
            )
            StatCard(
                title: "Kazanılabilir Alan",
                value: ByteFormatter.string(result.totalReclaimableBytes),
                subtitle: "üst sınır — APFS klonlarında daha az olabilir",
                systemImage: "internaldrive.fill",
                tint: .blue
            )
        }
    }

    private var selectionBar: some View {
        HStack(spacing: 10) {
            Button("Önerilenleri Seç") {
                model.selectRecommendedDuplicates()
            }
            .controlSize(.small)
            Button("Seçimi Temizle") {
                model.clearDuplicateSelection()
            }
            .controlSize(.small)
            .disabled(model.duplicateSelectedPaths.isEmpty)

            Spacer()

            if !model.duplicateSelectedFiles.isEmpty {
                Text("\(model.duplicateSelectedFiles.count) dosya seçildi · \(ByteFormatter.string(model.duplicateSelectedBytes))")
                    .font(.caption.weight(.semibold).monospacedDigit())
            }

            Button {
                model.requestDuplicateRemoval()
            } label: {
                Label("Seçilenleri Çöp Kutusu'na Taşı", systemImage: "trash")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(model.duplicateSelectedFiles.isEmpty)
        }
    }

    private func groupsList(_ result: DuplicateScanResult) -> some View {
        VStack(spacing: 12) {
            ForEach(result.groups) { group in
                DuplicateGroupCard(group: group)
            }
        }
    }

    private func emptyCard(_ result: DuplicateScanResult) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 3) {
                Text("Yinelenen dosya bulunamadı.")
                    .font(.headline)
                Text("\(result.filesScanned) dosya tarandı; seçili boyut eşiğinin üzerinde aynı içerikli kopya yok.")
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
            Text("Başlamak için bir klasör seç")
                .font(.headline)
            Text("Yukarıdan \"Klasör Seç…\" ile herhangi bir klasörü veya hızlı klasörlerden birini seç. Tarama salt okunurdur; hiçbir dosya otomatik silinmez. Aynı içerikli dosyalar gruplanır ve her grupta en eski kopya \"Önerilen: sakla\" olarak işaretlenir.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard()
    }

    private var notesCard: some View {
        Label(
            "Yalnızca birebir aynı içerik (SHA-256) eşleşmeleri listelenir; benzer fotoğraf tespiti (perceptual hash) henüz yok. Sabit bağlantılar (hard link) ek kopya sayılmaz ve silinemez. APFS klonları paylaşılan bloklar nedeniyle gerçek kazanım üst sınırdan düşük olabilir.",
            systemImage: "info.circle"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    // MARK: - Yardımcılar

    private func displayPath(_ url: URL?) -> String {
        guard let url else { return "Henüz klasör seçilmedi" }
        return (url.path as NSString).abbreviatingWithTildeInPath
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        panel.prompt = "Tara"
        panel.message = "Yinelenen dosyaları taramak için bir klasör seç"
        if panel.runModal() == .OK, let url = panel.url {
            model.startDuplicateScan(root: url)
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
                Image(systemName: "doc.on.doc.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.orange)
                    .frame(width: 30, height: 30)
                    .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    Text(group.displayName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("\(group.files.count) dosya · her biri \(ByteFormatter.string(group.bytesPerFile)) · SHA-256 \(group.sha256.prefix(12))…")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(group.duplicateCount) fazla kopya")
                        .font(.caption.weight(.semibold))
                    Text("kazanılabilir \(ByteFormatter.string(group.reclaimableBytes))")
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
                    Divider().padding(.leading, 42)
                }
            }
        }
        .glassCard()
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
                    .help("Sabit bağlantı (hard link) — aynı veriye işaret eder, ek disk alanı kaplamaz")
            } else {
                Button {
                    model.toggleDuplicateSelection(file)
                } label: {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(selected ? Color.accentColor : Color.secondary.opacity(0.7))
                }
                .buttonStyle(.plain)
                .frame(width: 20)
                .help(selected ? "Seçimi kaldır" : "Silmek üzere seç")
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(file.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if keepSuggested {
                        Badge(text: "Önerilen: sakla", systemImage: "star.fill", tint: .green)
                    }
                    if file.isHardLinkCopy {
                        Badge(text: "Hard link — ek alan kaplamaz", systemImage: "link", tint: .secondary)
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
        .background(selected ? Color.accentColor.opacity(0.08) : Color.clear)
        .opacity(file.isHardLinkCopy ? 0.75 : 1)
    }
}

struct DuplicateSummaryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: result?.succeeded == true ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.title)
                    .foregroundStyle(result?.succeeded == true ? .green : .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Yinelenenler Taşındı")
                        .font(.title3.weight(.bold))
                    if let result {
                        Text("\(result.movedPaths.count) dosya Çöp Kutusu'na taşındı (üst sınır \(ByteFormatter.string(result.movedBytes)))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if let result = model.lastDuplicateRemoval {
                if !result.failures.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Taşınamayanlar")
                            .font(.caption.weight(.semibold))
                        ForEach(result.failures, id: \.self) { failure in
                            Text("\(failure.path): \(failure.message)")
                                .font(.caption2)
                                .foregroundStyle(.red)
                                .lineLimit(2)
                        }
                    }
                }
                Text("Dosyalar Çöp Kutusu'na taşındı; alanın açılması için Çöp Kutusu boşaltılmalıdır. Her grupta en az bir kopya bırakman önerilir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Kapat") { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 540)
    }

    private var result: DuplicateRemovalOutcome? { model.lastDuplicateRemoval }
}
