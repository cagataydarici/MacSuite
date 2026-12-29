import AppKit
import SwiftUI
import MacSuiteCore

// MARK: - Palet — “Cosmic Glass” (CleanMyMac seviyesi premium)

enum BrandPalette {
    static let mint = Color(red: 0.32, green: 0.92, blue: 0.78)
    static let teal = Color(red: 0.20, green: 0.78, blue: 0.86)
    static let cyan = Color(red: 0.25, green: 0.72, blue: 0.99)
    static let blue = Color(red: 0.38, green: 0.52, blue: 0.99)
    static let indigo = Color(red: 0.48, green: 0.42, blue: 0.98)
    static let violet = Color(red: 0.64, green: 0.42, blue: 0.99)
    static let pink = Color(red: 0.96, green: 0.44, blue: 0.72)
    static let amber = Color(red: 1.00, green: 0.72, blue: 0.26)
    static let coral = Color(red: 1.00, green: 0.45, blue: 0.40)
    static let success = Color(red: 0.32, green: 0.86, blue: 0.58)

    // Uyumlu gradyan çiftleri
    static let brand: [Color] = [mint, cyan, blue]
    static let cool: [Color] = [cyan, blue]
    static let aqua: [Color] = [mint, cyan]
    static let violetBlue: [Color] = [violet, blue]
    static let royal: [Color] = [blue, violet]
    static let sunset: [Color] = [amber, coral]
    static let pinkViolet: [Color] = [pink, violet]
    static let green: [Color] = [mint, success]
}

enum Palette {
    private static func dynamic(dark: NSColor, light: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
        NSColor(calibratedRed: r, green: g, blue: b, alpha: a)
    }

    private static func white(_ value: CGFloat, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(calibratedWhite: value, alpha: alpha)
    }

    // Zemin
    static let canvas = dynamic(dark: rgb(0.027, 0.043, 0.078), light: rgb(0.945, 0.957, 0.984))
    static let canvasTop = dynamic(dark: rgb(0.027, 0.043, 0.078), light: rgb(0.945, 0.957, 0.984))
    static let canvasBottom = dynamic(dark: rgb(0.051, 0.071, 0.125), light: rgb(0.914, 0.933, 0.972))
    static let sidebar = dynamic(dark: rgb(0.039, 0.055, 0.099), light: rgb(0.925, 0.941, 0.972))
    static let panel = dynamic(dark: rgb(0.090, 0.115, 0.180), light: rgb(1, 1, 1))
    static let tile = dynamic(dark: rgb(0.12, 0.15, 0.23), light: rgb(0.93, 0.94, 0.97))

    // Çizgiler ve etkileşim
    static let hairline = dynamic(dark: white(1, 0.10), light: white(0, 0.09))
    static let hairlineStrong = dynamic(dark: white(1, 0.20), light: white(0, 0.20))
    static let grid = dynamic(dark: white(1, 0.020), light: white(0, 0.030))
    static let selection = dynamic(dark: white(1, 0.10), light: white(0, 0.06))
    static let hover = dynamic(dark: white(1, 0.055), light: white(0, 0.04))

    // Vurgu ve semantik renkler
    static let accent = dynamic(dark: rgb(0.42, 0.93, 0.82), light: rgb(0.02, 0.52, 0.52))
    static let success = dynamic(dark: rgb(0.36, 0.88, 0.62), light: rgb(0.06, 0.52, 0.30))
    static let warning = dynamic(dark: rgb(0.99, 0.76, 0.34), light: rgb(0.68, 0.43, 0.05))
    static let danger = dynamic(dark: rgb(0.98, 0.48, 0.46), light: rgb(0.76, 0.19, 0.17))
    static let info = dynamic(dark: rgb(0.52, 0.68, 1.0), light: rgb(0.20, 0.34, 0.72))

    // Birincil buton
    static let primaryButtonBackground = dynamic(dark: rgb(0.94, 0.96, 0.98), light: rgb(0.07, 0.08, 0.11))
    static let primaryButtonForeground = dynamic(dark: rgb(0.04, 0.06, 0.09), light: rgb(0.97, 0.98, 0.99))
}

// MARK: - Kategoriler

extension CleanCategory {
    var systemImage: String {
        switch self {
        case .cache: return "shippingbox.fill"
        case .log: return "doc.text.fill"
        case .developer: return "hammer.fill"
        case .trash: return "trash.fill"
        }
    }

    var tint: Color {
        switch self {
        case .cache: return BrandPalette.amber
        case .log: return BrandPalette.cyan
        case .developer: return BrandPalette.violet
        case .trash: return BrandPalette.coral
        }
    }

    var gradient: [Color] {
        switch self {
        case .cache: return BrandPalette.sunset
        case .log: return BrandPalette.cool
        case .developer: return BrandPalette.violetBlue
        case .trash: return [BrandPalette.coral, BrandPalette.pink]
        }
    }
}

extension SafetyLevel {
    var tint: Color {
        switch self {
        case .safe: return Palette.success
        case .caution: return Palette.warning
        }
    }

    var systemImage: String {
        switch self {
        case .safe: return "checkmark.shield.fill"
        case .caution: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Arka plan — aurora ışıltılı kozmik zemin

struct AppBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        let boost: Double = colorScheme == .dark ? 1.0 : 0.42

        ZStack {
            LinearGradient(
                colors: [Palette.canvasTop, Palette.canvasBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Mint/camgöbeği: sol üst
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [BrandPalette.mint.opacity(0.20 * boost), BrandPalette.cyan.opacity(0.09 * boost), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 680
                    )
                )
                .opacity(drift ? 1.0 : 0.72)

            // Menekşe/mavi: sağ üst
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [BrandPalette.violet.opacity(0.24 * boost), BrandPalette.blue.opacity(0.11 * boost), .clear],
                        center: UnitPoint(x: 0.92, y: 0.16),
                        startRadius: 10,
                        endRadius: 640
                    )
                )
                .opacity(drift ? 0.74 : 1.0)

            // Pembe/menekşe: sağ alt
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [BrandPalette.pink.opacity(0.13 * boost), BrandPalette.violet.opacity(0.11 * boost), .clear],
                        center: UnitPoint(x: 0.90, y: 0.94),
                        startRadius: 10,
                        endRadius: 660
                    )
                )
                .opacity(drift ? 1.0 : 0.70)

            // Derin mavi: sol alt
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [BrandPalette.blue.opacity(0.16 * boost), .clear],
                        center: UnitPoint(x: 0.10, y: 0.96),
                        startRadius: 10,
                        endRadius: 560
                    )
                )

            // Alt vinyet
            LinearGradient(
                colors: [Color.clear, Color.black.opacity(colorScheme == .dark ? 0.28 : 0.035)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

// MARK: - Bileşenler

struct Badge: View {
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 8.5, weight: .bold))
            Text(text)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .foregroundStyle(tint)
        .background(tint.opacity(0.16), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(tint.opacity(0.34), lineWidth: 0.7)
        )
    }
}

/// Parlayan gradyan ikon karosu (CleanMyMac tarzı squircle).
struct IconTile: View {
    let systemName: String
    let colors: [Color]
    var size: CGFloat = 38

    init(systemName: String, colors: [Color] = BrandPalette.cool, size: CGFloat = 38) {
        self.systemName = systemName
        self.colors = colors
        self.size = size
    }

    var body: some View {
        let palette = colors.isEmpty ? BrandPalette.cool : colors
        let radius = size * 0.30
        Image(systemName: systemName)
            .font(.system(size: size * 0.43, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.36), Color.clear, Color.black.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .allowsHitTesting(false)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.55), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            )
            .shadow(color: (palette.last ?? palette.first ?? .blue).opacity(0.48), radius: size * 0.26, x: 0, y: size * 0.12)
    }
}

/// Derinlikli cam panel: ultraThinMaterial + iç ışık + gradyan kenarlık + yumuşak gölge.
struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.12), Color.white.opacity(0.035), Color.white.opacity(0.015)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.32), Color.white.opacity(0.07), Color.white.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.35), radius: 24, x: 0, y: 14)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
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
            IconTile(systemName: systemImage, colors: [tint, tint.opacity(0.60)], size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 23, weight: .bold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 18)
    }
}

/// Gradyan dolgulu, hafif parlayan veri çubuğu; değer değişiminde animasyonlu.
struct GradientProgressBar: View {
    let value: Double
    var tint: Color = Palette.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            let clamped = min(1, max(0, value))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.10))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.68), tint],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: clamped > 0 ? max(height, geometry.size.width * clamped) : 0)
                    .shadow(color: tint.opacity(0.55), radius: 5, x: 0, y: 1)
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.5), value: value)
    }
}

/// Premium sayfa başlığı: gradyan ikon karosu + mikro etiket + yuvarlatılmış kalın başlık + sağ aksiyonlar.
struct PageHeader<Trailing: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let systemImage: String
    let colors: [Color]
    @ViewBuilder var trailing: () -> Trailing

    init(
        eyebrow: String = "MACSUITE",
        title: String,
        subtitle: String,
        systemImage: String,
        colors: [Color] = BrandPalette.cool,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.colors = colors
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            IconTile(systemName: systemImage, colors: colors, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(eyebrow.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Palette.accent)
                Text(title)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .tracking(-0.3)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            trailing()
        }
    }
}

extension PageHeader where Trailing == EmptyView {
    init(
        eyebrow: String = "MACSUITE",
        title: String,
        subtitle: String,
        systemImage: String,
        colors: [Color] = BrandPalette.cool
    ) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle, systemImage: systemImage, colors: colors) {
            EmptyView()
        }
    }
}

/// Gradyan dolgulu, parlayan premium birincil buton.
struct GradientButtonStyle: ButtonStyle {
    var colors: [Color] = BrandPalette.cool

    func makeBody(configuration: Configuration) -> some View {
        let palette = colors.isEmpty ? BrandPalette.cool : colors
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 15)
            .padding(.vertical, 8.5)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.26), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.50), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: (palette.last ?? .blue).opacity(0.50), radius: 12, x: 0, y: 5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == GradientButtonStyle {
    static var gradient: GradientButtonStyle { GradientButtonStyle() }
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
    case .normal: return Palette.success
    case .warning: return Palette.warning
    case .critical: return Palette.danger
    case .unknown: return .secondary
    }
}

func healthTint(_ score: Int) -> Color {
    switch score {
    case 90...100: return Palette.success
    case 75..<90: return Palette.accent
    case 55..<75: return Palette.warning
    default: return Palette.danger
    }
}
