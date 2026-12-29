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
                if let result = model.storageResult {
                    volumeCard(result)
                    categoriesCard(result)
                    largeFilesCard(result)
                } else if model.isScanningStorage {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("Depolama taranıyor… (salt okunur)")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                    .glassCard()
                } else {
                    Text("Henüz taranmadı.")
                        .foregroundStyle(.secondary)
                }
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
        .task { model.scanStorage() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Depolama")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Salt okunur analiz — hiçbir dosya silinmez.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                model.scanStorage(force: true)
            } label: {
                if model.isScanningStorage {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Taranıyor…")
                    }
                } else {
                    Label("Yeniden Tara", systemImage: "arrow.clockwise")
                }
            }
            .controlSize(.large)
            .disabled(model.isScanningStorage)
        }
    }

    private func volumeCard(_ result: StorageScanResult) -> some View {
        let fraction = result.volumeTotalBytes > 0
            ? Double(result.volumeUsedBytes) / Double(result.volumeTotalBytes)
            : 0
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Disk Alanı", systemImage: "internaldrive")
                    .font(.headline)
                Spacer()
                Text("\(ByteFormatter.string(result.volumeUsedBytes)) / \(ByteFormatter.string(result.volumeTotalBytes))")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
            }
            ProgressView(value: min(1, max(0, fraction)))
                .tint(fraction > 0.9 ? .red : .accentColor)
                .scaleEffect(y: 1.5)
            HStack {
                Text("Kullanılan: \(ByteFormatter.string(result.volumeUsedBytes))")
                Spacer()
                Text("Boş: \(ByteFormatter.string(result.volumeFreeBytes))")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private func categoriesCard(_ result: StorageScanResult) -> some View {
        let maxBytes = max(result.categories.map(\.bytes).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 0) {
            Label("Kategoriler", systemImage: "square.grid.2x2")
                .font(.headline)
                .padding(.bottom, 6)

            ForEach(Array(result.categories.enumerated()), id: \.offset) { _, category in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 10) {
                        Image(systemName: category.systemImage)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.teal)
                            .frame(width: 30, height: 30)
                            .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(alignment: .leading, spacing: 1) {
                            Text(category.title)
                                .font(.subheadline.weight(.semibold))
                            Text(category.displayPath)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 1) {
                            Text(ByteFormatter.string(category.bytes))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                            Text(category.isAccessible ? "erişilebilir" : "Erişim yok")
                                .font(.caption2)
                                .foregroundStyle(category.isAccessible ? Color.secondary : Color.orange)
                        }
                    }

                    ProgressView(value: min(1, Double(category.bytes) / Double(maxBytes)))
                        .tint(.teal)
                        .scaleEffect(y: 0.8)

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
            Label("Büyük Dosyalar (≥ 500 MB)", systemImage: "doc.badge.plus")
                .font(.headline)
            Text("İndirilenler, Masaüstü, Belgeler, Filmler, Müzik ve Resimler taranır. Yalnızca bilgi amaçlı listelenir; silme işlemi yapılmaz.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if result.largeFiles.isEmpty {
                Text("Eşik üzerinde dosya bulunamadı.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                ForEach(result.largeFiles) { file in
                    HStack(spacing: 10) {
                        Image(systemName: "doc.fill")
                            .foregroundStyle(.orange)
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
