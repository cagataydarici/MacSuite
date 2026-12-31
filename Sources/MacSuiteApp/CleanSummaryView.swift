import SwiftUI
import MacSuiteCore

struct CleanSummaryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    private var results: [CleanResult] { model.lastCleanResults }
    private var quarantined: [CleanResult] { results.filter { $0.status == .quarantined } }
    private var trashed: [CleanResult] { results.filter { $0.status == .movedToTrash } }
    private var removed: [CleanResult] { results.filter { $0.status == .removedPermanently } }
    private var failed: [CleanResult] { results.filter { $0.status == .failed } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: failed.isEmpty ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(failed.isEmpty ? Palette.success : Palette.warning)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Temizlik Tamamlandı", "Cleanup Complete"))
                        .font(.title2.weight(.bold))
                    Text(summaryText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if results.isEmpty {
                Text(L("Hiçbir işlem yapılmadı.", "Nothing was processed."))
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(results) { result in
                            HStack(spacing: 10) {
                                Image(systemName: icon(for: result.status))
                                    .foregroundStyle(tint(for: result.status))
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(result.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Text(result.message)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                Spacer()
                                Text(ByteFormatter.string(result.byteSize))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Color.primary.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                        }
                    }
                }
                .frame(maxHeight: 280)
            }

            if !quarantined.isEmpty {
                Label(
                    L("Karantina'ya taşınan öğeler geri yüklenebilir; kalıcı silinene kadar diskte yer kaplamaya devam eder. Karantina sayfasından geri yükleyebilir veya kalıcı olarak silebilirsin.", "Items moved to Quarantine are recoverable; they keep using disk space until permanently deleted. Restore them or delete them permanently from the Quarantine page."),
                    systemImage: "archivebox"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            if !trashed.isEmpty {
                Label(
                    L("Çöp Kutusu'na taşınan öğeler, Çöp Kutusu boşaltılana kadar diskte yer kaplamaya devam eder. Çöp Kutusu sekmesinden kalıcı olarak boşaltabilirsin.", "Items moved to the Trash keep using disk space until the Trash is emptied. You can empty it permanently from the Trash tab."),
                    systemImage: "info.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                if !quarantined.isEmpty {
                    Button {
                        dismiss()
                        model.section = .quarantine
                    } label: {
                        Label(L("Karantinayı Aç", "Open Quarantine"), systemImage: "archivebox")
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                }
                Spacer()
                Button(L("Kapat", "Close")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(GradientButtonStyle())
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    private var summaryText: String {
        let quarantinedBytes = quarantined.reduce(Int64(0)) { $0 + $1.byteSize }
        let trashedBytes = trashed.reduce(Int64(0)) { $0 + $1.byteSize }
        let removedBytes = removed.reduce(Int64(0)) { $0 + $1.byteSize }
        var parts: [String] = []
        if !quarantined.isEmpty {
            parts.append(L("\(quarantined.count) öğe Karantina'ya taşındı (\(ByteFormatter.string(quarantinedBytes)))", "\(quarantined.count) item(s) moved to Quarantine (\(ByteFormatter.string(quarantinedBytes)))"))
        }
        if !trashed.isEmpty {
            parts.append(L("\(trashed.count) öğe Çöp Kutusu'na taşındı (\(ByteFormatter.string(trashedBytes)))", "\(trashed.count) item(s) moved to Trash (\(ByteFormatter.string(trashedBytes)))"))
        }
        if !removed.isEmpty {
            parts.append(L("\(removed.count) öğe kalıcı silindi (\(ByteFormatter.string(removedBytes)))", "\(removed.count) item(s) permanently deleted (\(ByteFormatter.string(removedBytes)))"))
        }
        if !failed.isEmpty {
            parts.append(L("\(failed.count) öğe başarısız", "\(failed.count) item(s) failed"))
        }
        return parts.isEmpty ? L("İşlem yapılmadı.", "Nothing processed.") : parts.joined(separator: " · ")
    }

    private func icon(for status: CleanStatus) -> String {
        switch status {
        case .movedToTrash: return "checkmark.circle.fill"
        case .quarantined: return "archivebox.fill"
        case .removedPermanently: return "trash.fill"
        case .skipped: return "forward.fill"
        case .failed: return "xmark.octagon.fill"
        }
    }

    private func tint(for status: CleanStatus) -> Color {
        switch status {
        case .movedToTrash: return Palette.success
        case .quarantined: return BrandPalette.teal
        case .removedPermanently: return Palette.danger
        case .skipped: return .secondary
        case .failed: return Palette.danger
        }
    }
}
