import AppKit
import SwiftUI
import MacSuiteCore

// MARK: - Palet — “Noir & Champagne” (asil, düşük doygunluklu Liquid Glass)

struct ThemeToneSpec {
    let silver: Color
    let steel: Color
    let slate: Color
    let sapphire: Color
    let plum: Color
    let rose: Color
    let sage: Color
    let jade: Color
    let champagne: Color
    let bronze: Color
    let garnet: Color
    let graphite: Color
    let cyan: Color
    let teal: Color
    let indigo: Color
    let neutralSuccess: Color
    let brand: [Color]
    let cool: [Color]
    let aqua: [Color]
    let violetBlue: [Color]
    let royal: [Color]
    let sunset: [Color]
    let pinkViolet: [Color]
    let green: [Color]
    let iris: [Color]
    let lagoon: [Color]
    let quartz: [Color]
    let obsidian: [Color]
}

/// Profil başına bir kez oluşturulan renk spesifikasyonları (her `BrandPalette` erişiminde
/// yeni `Color` nesneleri üretmemek için önbelleklenir — performans optimizasyonu).
enum ThemeToneSpecs {
    static let noirChampagne: ThemeToneSpec = {
        let silver = Color(red: 0.82, green: 0.83, blue: 0.86)
        let steel = Color(red: 0.50, green: 0.56, blue: 0.64)
        let slate = Color(red: 0.34, green: 0.38, blue: 0.46)
        let sapphire = Color(red: 0.40, green: 0.52, blue: 0.68)
        let plum = Color(red: 0.53, green: 0.45, blue: 0.60)
        let rose = Color(red: 0.68, green: 0.53, blue: 0.57)
        let sage = Color(red: 0.53, green: 0.68, blue: 0.62)
        let jade = Color(red: 0.40, green: 0.60, blue: 0.53)
        let champagne = Color(red: 0.84, green: 0.71, blue: 0.47)
        let bronze = Color(red: 0.60, green: 0.47, blue: 0.32)
        let garnet = Color(red: 0.68, green: 0.43, blue: 0.42)
        let graphite = Color(red: 0.20, green: 0.22, blue: 0.26)
        let teal = Color(red: 0.46, green: 0.60, blue: 0.64)
        return ThemeToneSpec(
            silver: silver, steel: steel, slate: slate, sapphire: sapphire,
            plum: plum, rose: rose, sage: sage, jade: jade,
            champagne: champagne, bronze: bronze, garnet: garnet, graphite: graphite,
            cyan: Color(red: 0.55, green: 0.65, blue: 0.75),
            teal: teal,
            indigo: Color(red: 0.44, green: 0.47, blue: 0.62),
            neutralSuccess: Color(red: 0.50, green: 0.69, blue: 0.57),
            brand: [champagne, bronze], cool: [steel, slate], aqua: [sage, steel],
            violetBlue: [plum, sapphire], royal: [slate, plum], sunset: [champagne, bronze],
            pinkViolet: [rose, plum], green: [sage, jade], iris: [plum, rose],
            lagoon: [Color(red: 0.46, green: 0.60, blue: 0.64), slate], quartz: [silver, steel],
            obsidian: [Color(red: 0.30, green: 0.33, blue: 0.39), Color(red: 0.16, green: 0.18, blue: 0.22)]
        )
    }()

    static let pureGraphite: ThemeToneSpec = {
        let silver = Color(red: 0.84, green: 0.85, blue: 0.86)
        let steel = Color(red: 0.56, green: 0.58, blue: 0.61)
        let slate = Color(red: 0.37, green: 0.39, blue: 0.42)
        let sand = Color(red: 0.48, green: 0.47, blue: 0.45)
        let charcoal = Color(red: 0.20, green: 0.21, blue: 0.23)
        let graphite = Color(red: 0.29, green: 0.30, blue: 0.32)
        let champagne = Color(red: 0.84, green: 0.73, blue: 0.52)
        let bronze = Color(red: 0.58, green: 0.48, blue: 0.34)
        return ThemeToneSpec(
            silver: silver, steel: steel, slate: slate, sapphire: graphite,
            plum: slate, rose: sand, sage: Color(red: 0.58, green: 0.60, blue: 0.59),
            jade: Color(red: 0.44, green: 0.46, blue: 0.45), champagne: champagne, bronze: bronze,
            garnet: Color(red: 0.66, green: 0.58, blue: 0.54), graphite: charcoal,
            cyan: Color(red: 0.74, green: 0.76, blue: 0.78),
            teal: Color(red: 0.50, green: 0.52, blue: 0.54),
            indigo: Color(red: 0.42, green: 0.44, blue: 0.47),
            neutralSuccess: Color(red: 0.58, green: 0.62, blue: 0.60),
            brand: [champagne, bronze],
            cool: [Color(red: 0.64, green: 0.66, blue: 0.69), slate],
            aqua: [Color(red: 0.72, green: 0.74, blue: 0.76), steel],
            violetBlue: [slate, charcoal], royal: [steel, charcoal],
            sunset: [champagne, bronze],
            pinkViolet: [Color(red: 0.68, green: 0.68, blue: 0.67), slate],
            green: [Color(red: 0.62, green: 0.65, blue: 0.63), steel],
            iris: [slate, charcoal], lagoon: [steel, charcoal],
            quartz: [silver, steel], obsidian: [graphite, charcoal]
        )
    }()

    static let midnightSapphire: ThemeToneSpec = {
        let silver = Color(red: 0.84, green: 0.86, blue: 0.92)
        let steel = Color(red: 0.46, green: 0.55, blue: 0.72)
        let slate = Color(red: 0.24, green: 0.32, blue: 0.50)
        let sapphire = Color(red: 0.30, green: 0.52, blue: 0.90)
        let plum = Color(red: 0.40, green: 0.44, blue: 0.68)
        let rose = Color(red: 0.56, green: 0.62, blue: 0.80)
        let sage = Color(red: 0.46, green: 0.66, blue: 0.78)
        let jade = Color(red: 0.32, green: 0.54, blue: 0.70)
        let ice = Color(red: 0.62, green: 0.82, blue: 1.00)
        let deepBlue = Color(red: 0.26, green: 0.46, blue: 0.84)
        return ThemeToneSpec(
            silver: silver, steel: steel, slate: slate, sapphire: sapphire,
            plum: plum, rose: rose, sage: sage, jade: jade,
            champagne: ice, bronze: deepBlue, garnet: Color(red: 0.64, green: 0.50, blue: 0.56),
            graphite: Color(red: 0.13, green: 0.16, blue: 0.24),
            cyan: Color(red: 0.58, green: 0.78, blue: 0.96),
            teal: Color(red: 0.40, green: 0.62, blue: 0.78),
            indigo: Color(red: 0.38, green: 0.42, blue: 0.66),
            neutralSuccess: Color(red: 0.50, green: 0.72, blue: 0.72),
            brand: [ice, deepBlue], cool: [steel, slate], aqua: [sage, steel],
            violetBlue: [plum, sapphire], royal: [slate, plum], sunset: [ice, deepBlue],
            pinkViolet: [rose, plum], green: [sage, jade], iris: [plum, rose],
            lagoon: [Color(red: 0.46, green: 0.60, blue: 0.64), slate], quartz: [silver, steel],
            obsidian: [Color(red: 0.24, green: 0.28, blue: 0.38), Color(red: 0.10, green: 0.13, blue: 0.20)]
        )
    }()

    static let roseTitanium: ThemeToneSpec = {
        let silver = Color(red: 0.88, green: 0.86, blue: 0.87)
        let steel = Color(red: 0.60, green: 0.57, blue: 0.61)
        let slate = Color(red: 0.40, green: 0.36, blue: 0.42)
        let sapphire = Color(red: 0.58, green: 0.48, blue: 0.60)
        let plum = Color(red: 0.55, green: 0.44, blue: 0.54)
        let rose = Color(red: 0.84, green: 0.58, blue: 0.62)
        let sage = Color(red: 0.68, green: 0.60, blue: 0.64)
        let jade = Color(red: 0.52, green: 0.56, blue: 0.58)
            let roseGold = Color(red: 0.90, green: 0.64, blue: 0.66)
        let copper = Color(red: 0.62, green: 0.40, blue: 0.44)
        return ThemeToneSpec(
            silver: silver, steel: steel, slate: slate, sapphire: sapphire,
            plum: plum, rose: rose, sage: sage, jade: jade,
            champagne: roseGold, bronze: copper, garnet: Color(red: 0.72, green: 0.42, blue: 0.46),
            graphite: Color(red: 0.16, green: 0.15, blue: 0.17),
            cyan: Color(red: 0.72, green: 0.66, blue: 0.72),
            teal: Color(red: 0.56, green: 0.54, blue: 0.60),
            indigo: Color(red: 0.48, green: 0.42, blue: 0.54),
            neutralSuccess: Color(red: 0.64, green: 0.68, blue: 0.62),
            brand: [roseGold, copper], cool: [steel, slate], aqua: [rose, steel],
            violetBlue: [plum, sapphire], royal: [slate, plum], sunset: [roseGold, copper],
            pinkViolet: [rose, plum], green: [sage, jade], iris: [plum, rose],
            lagoon: [Color(red: 0.46, green: 0.60, blue: 0.64), slate], quartz: [silver, steel],
            obsidian: [Color(red: 0.32, green: 0.29, blue: 0.33), Color(red: 0.15, green: 0.13, blue: 0.16)]
        )
    }()

    static let emeraldSlate: ThemeToneSpec = {
        let silver = Color(red: 0.84, green: 0.86, blue: 0.84)
        let steel = Color(red: 0.48, green: 0.56, blue: 0.54)
        let slate = Color(red: 0.25, green: 0.33, blue: 0.32)
        let sapphire = Color(red: 0.36, green: 0.54, blue: 0.50)
        let plum = Color(red: 0.42, green: 0.46, blue: 0.46)
        let rose = Color(red: 0.56, green: 0.64, blue: 0.58)
        let sage = Color(red: 0.50, green: 0.70, blue: 0.60)
        let jade = Color(red: 0.30, green: 0.56, blue: 0.46)
        let emerald = Color(red: 0.48, green: 0.86, blue: 0.68)
        let deepGreen = Color(red: 0.18, green: 0.48, blue: 0.38)
        return ThemeToneSpec(
            silver: silver, steel: steel, slate: slate, sapphire: sapphire,
            plum: plum, rose: rose, sage: sage, jade: jade,
            champagne: emerald, bronze: deepGreen, garnet: Color(red: 0.62, green: 0.50, blue: 0.44),
            graphite: Color(red: 0.13, green: 0.17, blue: 0.16),
            cyan: Color(red: 0.56, green: 0.74, blue: 0.70),
            teal: Color(red: 0.40, green: 0.62, blue: 0.56),
            indigo: Color(red: 0.38, green: 0.46, blue: 0.48),
            neutralSuccess: Color(red: 0.52, green: 0.74, blue: 0.62),
            brand: [emerald, deepGreen], cool: [steel, slate], aqua: [sage, steel],
            violetBlue: [jade, sapphire], royal: [slate, steel], sunset: [emerald, deepGreen],
            pinkViolet: [rose, plum], green: [sage, jade], iris: [plum, rose],
            lagoon: [Color(red: 0.46, green: 0.60, blue: 0.64), slate], quartz: [silver, steel],
            obsidian: [Color(red: 0.24, green: 0.31, blue: 0.28), Color(red: 0.11, green: 0.15, blue: 0.14)]
        )
    }()
}

extension ThemeProfile {
    var toneSpec: ThemeToneSpec {
        switch self {
        case .noirChampagne: return ThemeToneSpecs.noirChampagne
        case .pureGraphite: return ThemeToneSpecs.pureGraphite
        case .midnightSapphire: return ThemeToneSpecs.midnightSapphire
        case .roseTitanium: return ThemeToneSpecs.roseTitanium
        case .emeraldSlate: return ThemeToneSpecs.emeraldSlate
        }
    }
}

/// Renk dili: gece/grafit zemin, füme cam, şampanya-altını vurgu ve düşük doygunluklu
/// mücevher tonları. `AppSettings.themeProfile` ile “Pure Graphite” (tek vurgu, nötr yan renkler) seçilebilir.
enum BrandPalette {
    private static var tones: ThemeToneSpec {
        switch AppSettings.shared.themeProfile {
        case .noirChampagne: return ThemeToneSpecs.noirChampagne
        case .pureGraphite: return ThemeToneSpecs.pureGraphite
        case .midnightSapphire: return ThemeToneSpecs.midnightSapphire
        case .roseTitanium: return ThemeToneSpecs.roseTitanium
        case .emeraldSlate: return ThemeToneSpecs.emeraldSlate
        }
    }

    static var silver: Color { tones.silver }
    static var steel: Color { tones.steel }
    static var slate: Color { tones.slate }
    static var sapphire: Color { tones.sapphire }
    static var plum: Color { tones.plum }
    static var rose: Color { tones.rose }
    static var sage: Color { tones.sage }
    static var jade: Color { tones.jade }
    static var champagne: Color { tones.champagne }
    static var bronze: Color { tones.bronze }
    static var garnet: Color { tones.garnet }
    static var graphite: Color { tones.graphite }

    // Geriye dönük uyumlu isimler (profil tonlarına bağlanır)
    static var mint: Color { tones.sage }
    static var teal: Color { tones.teal }
    static var cyan: Color { tones.cyan }
    static var blue: Color { tones.sapphire }
    static var indigo: Color { tones.indigo }
    static var violet: Color { tones.plum }
    static var pink: Color { tones.rose }
    static var amber: Color { tones.champagne }
    static var coral: Color { tones.garnet }
    static var success: Color { tones.neutralSuccess }

    // Metalik / füme gradyan çiftleri
    static var brand: [Color] { tones.brand }
    static var cool: [Color] { tones.cool }
    static var aqua: [Color] { tones.aqua }
    static var violetBlue: [Color] { tones.violetBlue }
    static var royal: [Color] { tones.royal }
    static var sunset: [Color] { tones.sunset }
    static var pinkViolet: [Color] { tones.pinkViolet }
    static var green: [Color] { tones.green }
    static var iris: [Color] { tones.iris }
    static var lagoon: [Color] { tones.lagoon }
    static var quartz: [Color] { tones.quartz }
    static var obsidian: [Color] { tones.obsidian }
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

    // Zemin — gece/grafit ve sıcak inci (açık tema)
    static let canvas = dynamic(dark: rgb(0.037, 0.040, 0.050), light: rgb(0.953, 0.949, 0.937))
    static let canvasTop = dynamic(dark: rgb(0.033, 0.037, 0.048), light: rgb(0.957, 0.953, 0.941))
    static let canvasBottom = dynamic(dark: rgb(0.064, 0.067, 0.080), light: rgb(0.916, 0.921, 0.929))
    static let sidebar = dynamic(dark: rgb(0.043, 0.045, 0.056), light: rgb(0.934, 0.929, 0.918))
    static let panel = dynamic(dark: rgb(0.095, 0.099, 0.114), light: rgb(1, 1, 1))
    static let tile = dynamic(dark: rgb(0.14, 0.15, 0.18), light: rgb(0.93, 0.93, 0.92))

    // Çizgiler ve etkileşim
    static let hairline = dynamic(dark: white(1, 0.10), light: white(0.10, 0.10))
    static let hairlineStrong = dynamic(dark: white(1, 0.22), light: white(0.10, 0.22))
    static let grid = dynamic(dark: white(1, 0.020), light: white(0.1, 0.03))
    static let selection = dynamic(dark: white(1, 0.09), light: white(0.1, 0.05))
    static let hover = dynamic(dark: white(1, 0.055), light: white(0.1, 0.045))

    // Vurgu — şampanya altını; semantik renkler düşük doygunluklu
    static let accent = Color(nsColor: NSColor(name: nil) { appearance in
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        if let custom = AppSettings.shared.customAccent.nsColor(dark: dark) { return custom }
        switch AppSettings.shared.themeProfile {
        case .noirChampagne, .pureGraphite:
            return dark ? rgb(0.86, 0.73, 0.49) : rgb(0.56, 0.42, 0.20)
        case .midnightSapphire:
            return dark ? rgb(0.58, 0.80, 1.00) : rgb(0.10, 0.36, 0.66)
        case .roseTitanium:
            return dark ? rgb(0.90, 0.66, 0.68) : rgb(0.64, 0.26, 0.32)
        case .emeraldSlate:
            return dark ? rgb(0.50, 0.86, 0.68) : rgb(0.08, 0.44, 0.30)
        }
    })
    static let success = dynamic(dark: rgb(0.56, 0.78, 0.65), light: rgb(0.17, 0.45, 0.31))
    static let warning = dynamic(dark: rgb(0.85, 0.72, 0.48), light: rgb(0.56, 0.41, 0.13))
    static let danger = dynamic(dark: rgb(0.88, 0.58, 0.52), light: rgb(0.60, 0.23, 0.20))
    static let info = dynamic(dark: rgb(0.60, 0.68, 0.82), light: rgb(0.24, 0.34, 0.52))

    // Birincil buton
    static let primaryButtonBackground = dynamic(dark: rgb(0.92, 0.92, 0.93), light: rgb(0.09, 0.10, 0.13))
    static let primaryButtonForeground = dynamic(dark: rgb(0.05, 0.06, 0.08), light: rgb(0.96, 0.96, 0.95))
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

// MARK: - Arka plan — Liquid Glass aurora zemini

struct AppBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let boost: Double = colorScheme == .dark ? 1.0 : 0.42
        ZStack {
            LinearGradient(
                colors: [Palette.canvasTop, Palette.canvasBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            // Statik füme çelik ışıltısı — sol üst
            blob(colors: [BrandPalette.cyan.opacity(0.17 * boost), BrandPalette.blue.opacity(0.07 * boost), .clear], center: .topLeading, radius: 760)
            // Füme erik — sağ alt
            blob(colors: [BrandPalette.plum.opacity(0.12 * boost), BrandPalette.indigo.opacity(0.06 * boost), .clear], center: UnitPoint(x: 0.93, y: 0.95), radius: 680)
            // Gece safiri — sol alt
            blob(colors: [BrandPalette.sapphire.opacity(0.12 * boost), .clear], center: UnitPoint(x: 0.08, y: 0.98), radius: 620)
            // Şampanya — sağ üst (statik: cam panellerin her karede yeniden kompozitlenmesini önler)
            blob(colors: [BrandPalette.champagne.opacity(0.14 * boost), BrandPalette.bronze.opacity(0.06 * boost), .clear], center: UnitPoint(x: 0.93, y: 0.10), radius: 720)

            // Üstten ince cam parıltısı
            LinearGradient(
                colors: [Color.white.opacity(colorScheme == .dark ? 0.06 : 0.24), .clear],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.42)
            )
            // Alt vinyet
            LinearGradient(
                colors: [.clear, Color.black.opacity(colorScheme == .dark ? 0.34 : 0.045)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func blob(colors: [Color], center: UnitPoint, radius: CGFloat) -> some View {
        Rectangle()
            .fill(RadialGradient(colors: colors, center: center, startRadius: 10, endRadius: radius))
            .allowsHitTesting(false)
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
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .foregroundStyle(tint)
        .background(
            ZStack {
                Capsule().fill(tint.opacity(0.15))
                Capsule().fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.20), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        )
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [tint.opacity(0.55), tint.opacity(0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.8
            )
        )
        .shadow(color: tint.opacity(0.22), radius: 4, x: 0, y: 2)
    }
}

/// Parlayan gradyan ikon karosu — cam gloss, üst ışık, renkli glow.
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
        let radius = size * 0.31
        let glow = palette.last ?? palette.first ?? .blue

        Image(systemName: systemName)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: Color.black.opacity(0.22), radius: 1.5, x: 0, y: 1)
            .frame(width: size, height: size)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [Color.white.opacity(0.42), .clear],
                                center: .topLeading,
                                startRadius: 1,
                                endRadius: size * 0.85
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.30), .clear, Color.black.opacity(0.18)],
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
                            colors: [Color.white.opacity(0.70), Color.white.opacity(0.12), Color.white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: glow.opacity(0.34), radius: size * 0.24, x: 0, y: size * 0.11)
            .shadow(color: Color.black.opacity(0.24), radius: 2, x: 0, y: 1)
    }
}

/// Derinlikli Liquid Glass paneli: ultraThinMaterial + renkli iç ışık + üst speküler parıltı + gradyan kenarlık + çift gölge.
struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    var tint: Color? = nil

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    if let tint {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [tint.opacity(colorScheme == .dark ? 0.12 : 0.07), tint.opacity(0.02)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.15 : 0.52),
                                    Color.white.opacity(colorScheme == .dark ? 0.035 : 0.14),
                                    Color.white.opacity(0.01)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    // Üst kenarda cam parıltısı
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(colorScheme == .dark ? 0.16 : 0.40), .clear],
                                startPoint: .top,
                                endPoint: UnitPoint(x: 0.5, y: 0.28)
                            )
                        )
                        .allowsHitTesting(false)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.62 : 0.92),
                                Color.white.opacity(colorScheme == .dark ? 0.08 : 0.22),
                                Color.white.opacity(colorScheme == .dark ? 0.22 : 0.40)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
            )
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.44 : 0.12), radius: 26, x: 0, y: 15)
            .shadow(color: (tint ?? .clear).opacity(colorScheme == .dark ? 0.09 : 0.05), radius: 18, x: 0, y: 8)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 22, tint: Color? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, tint: tint))
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    let tint: Color

    @State private var hovering = false

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemName: systemImage, colors: [tint, tint.opacity(0.58)], size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 21, weight: .semibold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 20, tint: tint)
        .scaleEffect(hovering ? 1.012 : 1)
        .shadow(color: tint.opacity(hovering ? 0.24 : 0), radius: 16, x: 0, y: 8)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: hovering)
        .onHover { hovering = $0 }
    }
}

/// Gradyan dolgulu, cam parıltılı veri çubuğu; değer değişiminde yay animasyonuyla güncellenir.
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
                    .overlay(
                        Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5)
                    )
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.64), tint, tint.opacity(0.92)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .overlay(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.55), Color.white.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                            )
                            .padding(.horizontal, 1)
                    )
                    .overlay(alignment: .trailing) {
                        Capsule()
                            .fill(Color.white.opacity(0.55))
                            .frame(width: max(1.5, height * 0.32))
                            .padding(.vertical, 1.2)
                            .blur(radius: 0.4)
                    }
                    .frame(width: clamped > 0 ? max(height, geometry.size.width * clamped) : 0)
                    .shadow(color: tint.opacity(0.55), radius: 6, x: 0, y: 1)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.55, dampingFraction: 0.85), value: value)
    }
}

/// Premium sayfa başlığı: 56 pt gradyan ikon + cam mikro etiket + ağır yuvarlatılmış başlık + sağ aksiyonlar.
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
        HStack(alignment: .center, spacing: 15) {
            IconTile(systemName: systemImage, colors: colors, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Circle()
                        .fill((colors.last ?? Palette.accent))
                        .frame(width: 5, height: 5)
                        .shadow(color: (colors.last ?? Palette.accent).opacity(0.8), radius: 3)
                    Text(eyebrow.uppercased())
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(Palette.accent)
                }
                Text(title)
                    .font(.system(size: 27, weight: .bold))
                    .tracking(-0.3)
                    .lineLimit(1)
                    .shadow(color: Color.black.opacity(0.18), radius: 4, x: 0, y: 2)
                Text(subtitle)
                    .font(.system(size: 12.5, weight: .regular))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            trailing()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .glassCard(cornerRadius: 22)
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

/// Grayson dolgulu, cam gloss'lu, yay animasyonlu premium birincil buton.
struct GradientButtonStyle: ButtonStyle {
    var colors: [Color] = BrandPalette.cool

    func makeBody(configuration: Configuration) -> some View {
        let palette = colors.isEmpty ? BrandPalette.cool : colors
        configuration.label
            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: Color.black.opacity(0.20), radius: 1.5, x: 0, y: 1)
            .padding(.horizontal, 15)
            .padding(.vertical, 8.5)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.36), Color.white.opacity(0.02), Color.clear],
                                startPoint: .top,
                                endPoint: UnitPoint(x: 0.5, y: 0.55)
                            )
                        )
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.clear, Color.black.opacity(0.14)],
                                startPoint: .center,
                                endPoint: .bottom
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.54), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            )
            .shadow(color: (palette.last ?? .black).opacity(configuration.isPressed ? 0.22 : 0.38), radius: configuration.isPressed ? 6 : 12, x: 0, y: configuration.isPressed ? 2 : 6)
            .scaleEffect(configuration.isPressed ? 0.955 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.68), value: configuration.isPressed)
    }
}

/// İkincil aksiyonlar için cam buton (materyal + speküler kenarlık).
struct GlassButtonStyle: ButtonStyle {
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(tint ?? Color.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.20), Color.white.opacity(0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.48), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: Color.black.opacity(0.18), radius: 7, x: 0, y: 3)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == GradientButtonStyle {
    static var gradient: GradientButtonStyle { GradientButtonStyle() }
}

extension ButtonStyle where Self == GlassButtonStyle {
    static var glass: GlassButtonStyle { GlassButtonStyle() }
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

// MARK: - Sparkline & cam segment kontrolü

/// Mini çizgi grafik: canlı serilerden sade, dolgulu sparkline çizer.
struct SparklineView: View {
    let values: [Double]
    var tint: Color = Palette.accent
    var lineWidth: CGFloat = 1.6
    var showFill: Bool = true

    var body: some View {
        GeometryReader { geometry in
            let points = normalizedPoints(in: geometry.size)
            ZStack {
                if showFill, points.count > 1 {
                    Path { path in
                        path.move(to: CGPoint(x: points[0].x, y: geometry.size.height))
                        for point in points { path.addLine(to: point) }
                        path.addLine(to: CGPoint(x: points[points.count - 1].x, y: geometry.size.height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.30), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                if points.count > 1 {
                    Path { path in
                        path.move(to: points[0])
                        for point in points.dropFirst() { path.addLine(to: point) }
                    }
                    .stroke(
                        LinearGradient(
                            colors: [tint.opacity(0.55), tint],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                    )
                    if let last = points.last {
                        Circle()
                            .fill(tint)
                            .frame(width: lineWidth * 2.2, height: lineWidth * 2.2)
                            .position(last)
                            .shadow(color: tint.opacity(0.7), radius: 3)
                    }
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        guard values.count > 1, size.width > 0, size.height > 0 else { return [] }
        let maxValue = values.max() ?? 1
        let minValue = values.min() ?? 0
        let span = maxValue - minValue
        let step = size.width / CGFloat(values.count - 1)
        return values.enumerated().map { index, value in
            let ratio: CGFloat
            if span < 0.0001 {
                ratio = 0.5
            } else {
                ratio = CGFloat((value - minValue) / span)
            }
            let y = size.height - ratio * max(1, size.height - 4) - 2
            return CGPoint(x: CGFloat(index) * step, y: y)
        }
    }
}

/// Cam zemin üzerinde kayan seçim pill'i olan segment kontrolü (sistem segmentinden daha premium).
struct GlassSegmentedControl<Value: Hashable>: View {
    let options: [(title: String, value: Value)]
    @Binding var selection: Value
    var tint: [Color] = BrandPalette.sunset
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        selection = option.value
                    }
                } label: {
                    Text(option.title)
                        .font(.system(size: 10.5, weight: isSelected ? .bold : .medium, design: .rounded))
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: tint,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .overlay(
                                        Capsule().fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.30), .clear],
                                                startPoint: .top,
                                                endPoint: .center
                                            )
                                        )
                                    )
                                    .overlay(
                                        Capsule().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.6)
                                    )
                                    .shadow(color: (tint.last ?? .black).opacity(0.38), radius: 4, x: 0, y: 2)
                                    .matchedGeometryEffect(id: "glass-segment", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.36), Color.white.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.8
            )
        )
    }
}
