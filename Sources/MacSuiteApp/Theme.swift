import AppKit
import SwiftUI
import MacSuiteCore

// MARK: - Palet (monokrom + tek sinyal vurgusu)

/// Ciddi, keskin “precision instrument” paleti.
/// Koyu tema: obsidyen grafit zemin + saç teli çizgiler + tek mint vurgu.
/// Açık tema: kâğıt beyazı zemin + grafit metin + aynı vurgunun koyu tonu.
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

    // Yüzeyler
    static let canvas = dynamic(dark: rgb(0.039, 0.043, 0.051), light: rgb(0.945, 0.949, 0.957))
    static let sidebar = dynamic(dark: rgb(0.055, 0.061, 0.071), light: rgb(0.918, 0.925, 0.937))
    static let panel = dynamic(dark: rgb(0.078, 0.086, 0.101), light: rgb(1, 1, 1))
    static let tile = dynamic(dark: rgb(0.118, 0.130, 0.150), light: rgb(0.925, 0.935, 0.950))

    // Çizgiler
    static let hairline = dynamic(dark: white(1, 0.085), light: white(0, 0.105))
    static let hairlineStrong = dynamic(dark: white(1, 0.19), light: white(0, 0.22))
    static let grid = dynamic(dark: white(1, 0.028), light: white(0, 0.035))
    static let selection = dynamic(dark: white(1, 0.075), light: white(0, 0.065))
    static let hover = dynamic(dark: white(1, 0.038), light: white(0, 0.035))

    // Tek vurgu + semantik durum renkleri
    static let accent = dynamic(dark: rgb(0.36, 0.91, 0.80), light: rgb(0.04, 0.52, 0.46))
    static let success = dynamic(dark: rgb(0.31, 0.84, 0.56), light: rgb(0.07, 0.52, 0.30))
    static let warning = dynamic(dark: rgb(0.94, 0.73, 0.34), light: rgb(0.68, 0.43, 0.05))
    static let danger = dynamic(dark: rgb(0.96, 0.45, 0.41), light: rgb(0.76, 0.19, 0.15))
    static let info = dynamic(dark: rgb(0.58, 0.67, 0.80), light: rgb(0.25, 0.36, 0.53))

    // Birincil buton (açık zemin / koyu metin; açık temada tersi)
    static let primaryButtonBackground = dynamic(dark: rgb(0.94, 0.95, 0.96), light: rgb(0.07, 0.08, 0.10))
    static let primaryButtonForeground = dynamic(dark: rgb(0.05, 0.06, 0.07), light: rgb(0.97, 0.98, 0.99))
}

/// Eski çağrı noktalarıyla uyumluluk için semantik takma adlar (hepsi nötr/tek vurguya eşlenir).
enum BrandPalette {
    static let mint = Palette.accent
    static let teal = Palette.accent
    static let blue = Palette.info
    static let indigo = Palette.info
    static let violet = Palette.info
    static let pink = Palette.info
    static let amber = Palette.warning
    static let coral = Palette.danger
    static let success = Palette.success

    static let brand: [Color] = [Palette.accent]
    static let cool: [Color] = [Palette.accent]
    static let violetBlue: [Color] = [Palette.info]
    static let sunset: [Color] = [Palette.warning, Palette.danger]
    static let pinkViolet: [Color] = [Palette.info]
    static let green: [Color] = [Palette.accent, Palette.success]
}

// MARK: - Kategoriler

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
        case .cache: return Palette.warning
        case .log: return Palette.info
        case .trash: return Palette.danger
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

// MARK: - Arka plan

/// Düz grafit zemin + çok ince teknik ızgara; renkli bulut yok, animasyon yok.
struct AppBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Palette.canvas

            LinearGradient(
                colors: [
                    Color.white.opacity(colorScheme == .dark ? 0.028 : 0.0),
                    Color.clear,
                    Color.black.opacity(colorScheme == .dark ? 0.22 : 0.035)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Canvas { context, size in
                let step: CGFloat = 56
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(path, with: .color(Palette.grid), lineWidth: 0.5)
            }
            .mask(
                LinearGradient(
                    colors: [Color.white.opacity(0.95), Color.white.opacity(0.35), Color.white.opacity(0.70)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Ortak bileşenler

struct Badge: View {
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 8.5, weight: .bold))
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .foregroundStyle(tint)
        .background(tint.opacity(0.11), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(tint.opacity(0.32), lineWidth: 0.7)
        )
    }
}

/// Nötr karo + tek vurgu renkli ikon (gradyan/renkli arka plan yok).
/// `colors` parametresi eski çağrılarla uyumluluk için korunur; görünümde kullanılmaz.
struct IconTile: View {
    let systemName: String
    let colors: [Color]
    var size: CGFloat = 38

    init(systemName: String, colors: [Color] = [], size: CGFloat = 38) {
        self.systemName = systemName
        self.colors = colors
        self.size = size
    }

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(Palette.accent)
            .frame(width: size, height: size)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
    }
}

/// Keskin panel: düz grafit yüzey, 1 px saç teli kenarlık, dar köşe, çok hafif gölge.
struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Palette.panel)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.045), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.26), radius: 14, x: 0, y: 8)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 12) -> some View {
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
            IconTile(systemName: systemImage, colors: [tint], size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 21, weight: .bold).monospacedDigit())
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
        .glassCard(cornerRadius: 12)
    }
}

/// İnce, keskin veri çubuğu (parlama yok).
struct GradientProgressBar: View {
    let value: Double
    var tint: Color = Palette.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            let clamped = min(1, max(0, value))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.hairline)
                Capsule()
                    .fill(tint)
                    .frame(width: clamped > 0 ? max(height * 0.6, geometry.size.width * clamped) : 0)
            }
        }
        .frame(height: height)
    }
}

/// Ciddi sayfa başlığı: aksan çizgisi + mikro etiket + keskin başlık + sağ aksiyonlar.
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
        colors: [Color] = [],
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
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    Rectangle()
                        .fill(Palette.accent)
                        .frame(width: 14, height: 2)
                    Image(systemName: systemImage)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(Palette.accent)
                    Text(eyebrow)
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.7)
                        .foregroundStyle(Palette.accent)
                }
                Text(title)
                    .font(.system(size: 27, weight: .bold))
                    .tracking(-0.4)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 12.5))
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
        colors: [Color] = []
    ) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle, systemImage: systemImage, colors: colors) {
            EmptyView()
        }
    }
}

/// Birincil buton: tek renk (açık zemin/koyu metin), keskin köşe, parlama yok.
/// `colors` parametresi eski çağrılarla uyumluluk için korunur; görünümde kullanılmaz.
struct GradientButtonStyle: ButtonStyle {
    var colors: [Color] = []

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(Palette.primaryButtonForeground)
            .padding(.horizontal, 13)
            .padding(.vertical, 7.5)
            .background(
                Palette.primaryButtonBackground,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6)
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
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
