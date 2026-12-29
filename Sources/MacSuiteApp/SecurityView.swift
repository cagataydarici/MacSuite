import SwiftUI
import MacSuiteCore

struct SecurityView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if model.securityChecks.isEmpty {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("Güvenlik denetimi çalışıyor…")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                    .glassCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(model.securityChecks) { check in
                            SecurityRow(check: check)
                            if check.id != model.securityChecks.last?.id {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                    .glassCard()

                    Label(
                        "MacSuite güvenlik ayarlarını değiştirmez; yalnızca okur ve öneri sunar. SIP veya Gatekeeper'ı kapatman önerilmez.",
                        systemImage: "info.circle"
                    )
                    .font(.caption)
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
        .onAppear {
            if model.securityChecks.isEmpty { model.refreshSecurity() }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Güvenlik")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Yerel güvenlik durumu · salt okunur denetim")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                model.refreshSecurity()
            } label: {
                Label("Yeniden Denetle", systemImage: "arrow.clockwise")
            }
            .controlSize(.large)
        }
    }
}

struct SecurityRow: View {
    let check: SecurityCheck

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(check.title)
                        .font(.subheadline.weight(.semibold))
                    Badge(text: check.status.title, systemImage: "circle.fill", tint: tint)
                }
                Text(check.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let recommendation = check.recommendation {
                    Text(recommendation)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            Spacer()
        }
        .padding(14)
    }

    private var icon: String {
        switch check.status {
        case .ok: return "checkmark.shield.fill"
        case .warning: return "exclamationmark.shield.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }

    private var tint: Color {
        switch check.status {
        case .ok: return .green
        case .warning: return .orange
        case .unknown: return .secondary
        }
    }
}
