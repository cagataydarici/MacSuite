import SwiftUI
import MacSuiteCore

struct HistoryView: View {
    @EnvironmentObject private var model: AppModel

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Geçmiş")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("MacSuite ile yapılan işlemlerin denetim kaydı.")
                        .foregroundStyle(.secondary)
                }

                if model.history.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(model.history.reversed().enumerated()), id: \.offset) { index, entry in
                            row(entry)
                            if index < model.history.count - 1 {
                                Divider().padding(.leading, 60)
                            }
                        }
                    }
                    .glassCard()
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
        .onAppear { model.refreshHistory() }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
            Text("Henüz temizlik geçmişi yok.")
                .font(.headline)
            Text("Temizleme yaptığında kayıtlar burada görünür.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .glassCard()
    }

    private func row(_ entry: HistoryEntry) -> some View {
        HStack(spacing: 12) {
            Image(systemName: statusIcon(entry.status))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(statusTint(entry.status))
                .frame(width: 32, height: 32)
                .background(
                    statusTint(entry.status).opacity(0.14),
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(entry.category.title) · \(Self.dateFormatter.string(from: entry.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(ByteFormatter.string(entry.byteSize))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                Text(entry.status.title)
                    .font(.caption)
                    .foregroundStyle(statusTint(entry.status))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func statusIcon(_ status: CleanStatus) -> String {
        switch status {
        case .movedToTrash: return "tray.full.fill"
        case .removedPermanently: return "trash.fill"
        case .skipped: return "forward.fill"
        case .failed: return "xmark.octagon.fill"
        }
    }

    private func statusTint(_ status: CleanStatus) -> Color {
        switch status {
        case .movedToTrash: return .blue
        case .removedPermanently: return .red
        case .skipped: return .secondary
        case .failed: return .red
        }
    }
}
