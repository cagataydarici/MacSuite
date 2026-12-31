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
                        Text(L("Güvenlik denetimi çalışıyor…", "Running security audit…"))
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
                        L("MacSuite güvenlik ayarlarını değiştirmez; yalnızca okur ve öneri sunar. SIP veya Gatekeeper'ı kapatman önerilmez.", "MacSuite does not change security settings; it only reads and suggests. Disabling SIP or Gatekeeper is not recommended."),
                        systemImage: "info.circle"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear {
            if model.securityChecks.isEmpty { model.refreshSecurity() }
        }
    }

    private var header: some View {
        PageHeader(
            title: L("Güvenlik", "Security"),
            subtitle: L("Yerel güvenlik durumu · salt okunur denetim", "Local security posture · read-only audit"),
            systemImage: "lock.shield.fill",
            colors: BrandPalette.cool
        ) {
            Button {
                model.refreshSecurity()
            } label: {
                Label(L("Yeniden Denetle", "Recheck"), systemImage: "arrow.clockwise")
            }
            .buttonStyle(GradientButtonStyle())
        }
    }
}

struct SecurityRow: View {
    let check: SecurityCheck

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconTile(systemName: icon, colors: [tint, tint.opacity(0.55)], size: 32)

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
                        .foregroundStyle(Palette.warning)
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
        case .ok: return Palette.success
        case .warning: return Palette.warning
        case .unknown: return .secondary
        }
    }
}
