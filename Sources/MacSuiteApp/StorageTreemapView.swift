import SwiftUI
import MacSuiteCore

struct StorageTreemapCard: View {
    let result: StorageScanResult
    @State private var hoveredID: String?

    private var items: [TreemapItem] {
        result.categories
            .filter { $0.bytes > 0 }
            .map { TreemapItem(id: $0.id, title: $0.title, value: Double($0.bytes)) }
    }

    private var totalBytes: Int64 {
        result.categories.reduce(0) { $0 + $1.bytes }
    }

    private var hoveredCategory: StorageCategoryResult? {
        guard let hoveredID else { return nil }
        return result.categories.first { $0.id == hoveredID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "square.grid.3x3.fill", colors: BrandPalette.royal, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Alan Haritası", "Space Map"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("Kategorilerin disk alanındaki payı — Treemap", "Category share of disk space — Treemap"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let hovered = hoveredCategory {
                    Badge(
                        text: "\(hovered.title) · \(ByteFormatter.string(hovered.bytes))",
                        systemImage: "cursorarrow.click.2",
                        tint: storageCategoryColors(hovered.id).last ?? BrandPalette.cyan
                    )
                } else {
                    Text(ByteFormatter.string(totalBytes))
                        .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            if items.isEmpty {
                Text(L("Gösterilecek kategori boyutu yok.", "No category sizes to display."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                HStack(alignment: .top, spacing: 14) {
                    treemapCanvas
                    legend
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(tint: BrandPalette.indigo)
    }

    private var treemapCanvas: some View {
        GeometryReader { geometry in
            let rect = CGRect(origin: .zero, size: geometry.size)
            let tiles = TreemapLayout.squarify(items: items, in: rect)
            Canvas { context, _ in
                for tile in tiles {
                    let palette = storageCategoryColors(tile.id)
                    let isHovered = tile.id == hoveredID
                    let insetRect = tile.rect.insetBy(dx: 1.4, dy: 1.4)
                    guard insetRect.width > 1, insetRect.height > 1 else { continue }
                    let path = Path(roundedRect: insetRect, cornerRadius: min(8, insetRect.width * 0.16, insetRect.height * 0.16))
                    let c1 = palette.first ?? BrandPalette.cyan
                    let c2 = palette.last ?? c1
                    context.fill(
                        path,
                        with: .linearGradient(
                            Gradient(colors: [
                                c1.opacity(isHovered ? 0.98 : 0.86),
                                c2.opacity(isHovered ? 0.92 : 0.72)
                            ]),
                            startPoint: CGPoint(x: insetRect.minX, y: insetRect.minY),
                            endPoint: CGPoint(x: insetRect.maxX, y: insetRect.maxY)
                        )
                    )
                    // Üst speküler ışık
                    let sheen = Path(roundedRect: CGRect(x: insetRect.minX + 1, y: insetRect.minY + 1, width: insetRect.width - 2, height: min(insetRect.height * 0.42, 26)), cornerRadius: 6)
                    context.fill(
                        sheen,
                        with: .linearGradient(
                            Gradient(colors: [Color.white.opacity(0.28), .clear]),
                            startPoint: CGPoint(x: insetRect.midX, y: insetRect.minY),
                            endPoint: CGPoint(x: insetRect.midX, y: insetRect.minY + min(insetRect.height * 0.42, 26))
                        )
                    )
                    context.stroke(
                        path,
                        with: .color(Color.white.opacity(isHovered ? 0.85 : 0.26)),
                        lineWidth: isHovered ? 1.6 : 0.8
                    )

                    if insetRect.width > 58, insetRect.height > 28 {
                        var title = context.resolve(Text(tile.title).font(.system(size: 10, weight: .bold, design: .rounded)))
                        title.shading = .color(.white)
                        context.draw(title, at: CGPoint(x: insetRect.minX + 7, y: insetRect.minY + 12), anchor: .leading)
                        var size = context.resolve(Text(ByteFormatter.string(Int64(tile.value))).font(.system(size: 9, weight: .semibold, design: .rounded)))
                        size.shading = .color(Color.white.opacity(0.86))
                        context.draw(size, at: CGPoint(x: insetRect.minX + 7, y: insetRect.minY + 25), anchor: .leading)
                    }
                }
            }
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    let tiles = TreemapLayout.squarify(items: items, in: rect)
                    hoveredID = tiles.first(where: { $0.rect.contains(location) })?.id
                case .ended:
                    hoveredID = nil
                }
            }
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.13))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
        )
    }

    private var legend: some View {
        let top = Array(result.categories.filter { $0.bytes > 0 }.prefix(7))
        return VStack(alignment: .leading, spacing: 7) {
            ForEach(top) { category in
                let palette = storageCategoryColors(category.id)
                let ratio = totalBytes > 0 ? Double(category.bytes) / Double(totalBytes) : 0
                HStack(spacing: 7) {
                    Circle()
                        .fill(
                            LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 9, height: 9)
                        .shadow(color: (palette.last ?? .blue).opacity(0.6), radius: 3)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(category.title)
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                        Text("\(ByteFormatter.string(category.bytes)) · %\(Int((ratio * 100).rounded()))")
                            .font(.system(size: 9, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    (hoveredID == category.id ? (palette.last ?? .blue).opacity(0.18) : Color.clear),
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
            }
            Spacer(minLength: 0)
        }
        .frame(width: 168)
        .frame(maxHeight: 250, alignment: .top)
    }
}

/// Depolama kategorileri için sabit, uyumlu renk eşlemesi.
func storageCategoryColors(_ id: String) -> [Color] {
    let palettes: [[Color]] = [
        BrandPalette.aqua,
        BrandPalette.sunset,
        BrandPalette.violetBlue,
        BrandPalette.pinkViolet,
        BrandPalette.lagoon,
        BrandPalette.royal,
        BrandPalette.green,
        BrandPalette.iris
    ]
    let order = [
        "downloads", "desktop", "documents", "movies", "music", "pictures",
        "caches", "logs", "developer", "simulator", "device-backups", "android",
        "browser", "temporary", "trash", "homebrew", "gradle", "npm", "cocoapods", "pub", "applications"
    ]
    let index = order.firstIndex(of: id) ?? 0
    return palettes[index % palettes.count]
}
