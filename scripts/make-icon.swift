import AppKit

guard CommandLine.arguments.count > 1 else {
    fputs("Kullanım: swift make-icon.swift <çıktı.png>\n", stderr)
    exit(1)
}

let side = 1024
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: side,
    pixelsHigh: side,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Bitmap oluşturulamadı\n", stderr)
    exit(1)
}
rep.size = NSSize(width: side, height: side)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let size = CGFloat(side)

// Arka plan: yuvarlatılmış kare + gradyan
let inset: CGFloat = 72
let rect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let path = NSBezierPath(roundedRect: rect, xRadius: 200, yRadius: 200)
if let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.16, green: 0.80, blue: 0.62, alpha: 1),
    NSColor(calibratedRed: 0.07, green: 0.38, blue: 0.86, alpha: 1)
]) {
    gradient.draw(in: path, angle: -55)
}

// Hafif iç ışık
let glow = NSBezierPath(ovalIn: NSRect(x: 120, y: 560, width: 620, height: 420))
NSColor.white.withAlphaComponent(0.10).setFill()
glow.fill()

// Sparkles simgesi
if let base = NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil) {
    let config = NSImage.SymbolConfiguration(pointSize: 400, weight: .semibold)
        .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
    if let symbol = base.withSymbolConfiguration(config) {
        let width: CGFloat = 520
        let height = width * symbol.size.height / symbol.size.width
        let destination = NSRect(
            x: (size - width) / 2,
            y: (size - height) / 2,
            width: width,
            height: height
        )
        symbol.draw(in: destination, from: .zero, operation: .sourceOver, fraction: 1.0)
    }
}

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else {
    fputs("PNG oluşturulamadı\n", stderr)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
