import SwiftUI
import MacSuiteCore

extension CleanCategory {
    var systemImage: String {
        switch self {
        case .cache: return "shippingbox.fill"
        case .log: return "doc.text.fill"
        case .trash: return "trash.fill"
        }
    }

    var tint: Color {
        switch self {
        case .cache: return .orange
        case .log: return .blue
        case .trash: return .red
        }
    }
}

extension SafetyLevel {
    var tint: Color {
        switch self {
        case .safe: return .green
        case .caution: return .orange
        }
    }

    var systemImage: String {
        switch self {
        case .safe: return "checkmark.shield.fill"
        case .caution: return "exclamationmark.triangle.fill"
        }
    }
}

struct Badge: View {
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .foregroundStyle(tint)
            .background(tint.opacity(0.14), in: Capsule())
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06))
        )
    }
}

struct GlassCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06))
            )
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassCardModifier())
    }
}

// MARK: - Paylaşılan biçimlendiriciler

func formatSpeed(_ bytesPerSecond: Double) -> String {
    let value = max(0, bytesPerSecond)
    if value < 1024 { return "0 B/sn" }
    return ByteFormatter.string(Int64(value)) + "/sn"
}

func formatUptime(_ interval: TimeInterval) -> String {
    let total = Int(max(0, interval))
    let days = total / 86_400
    let hours = (total % 86_400) / 3600
    let minutes = (total % 3600) / 60
    if days > 0 { return "\(days) gün \(hours) sa" }
    if hours > 0 { return "\(hours) sa \(minutes) dk" }
    return "\(minutes) dk"
}

func memoryPressureTint(_ pressure: MemoryPressureLevel) -> Color {
    switch pressure {
    case .normal: return .green
    case .warning: return .orange
    case .critical: return .red
    case .unknown: return .secondary
    }
}

func healthTint(_ score: Int) -> Color {
    switch score {
    case 90...100: return .green
    case 75..<90: return .teal
    case 55..<75: return .orange
    default: return .red
    }
}
