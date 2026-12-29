import CoreGraphics
import Foundation

public struct TreemapItem: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let value: Double

    public init(id: String, title: String, value: Double) {
        self.id = id
        self.title = title
        self.value = value
    }
}

public struct TreemapTile: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let value: Double
    public let rect: CGRect

    public init(id: String, title: String, value: Double, rect: CGRect) {
        self.id = id
        self.title = title
        self.value = value
        self.rect = rect
    }
}

/// Squarified treemap yerleşimi (Bruls, Huizing, van Wijk).
/// Saf geometri: UI'dan bağımsız, test edilebilir; dikdörtgenler verilen alanı boşluksuz doldurur.
public enum TreemapLayout {
    public static func squarify(items: [TreemapItem], in bounds: CGRect) -> [TreemapTile] {
        let positive = items
            .filter { $0.value > 0 && $0.value.isFinite }
            .sorted { $0.value > $1.value }
        let total = positive.reduce(0) { $0 + $1.value }
        guard total > 0, bounds.width > 0, bounds.height > 0 else { return [] }

        let scale = Double(bounds.width * bounds.height) / total
        var remaining = bounds
        var index = 0
        var tiles: [TreemapTile] = []
        tiles.reserveCapacity(positive.count)

        while index < positive.count {
            let remainingValues = positive[index...].map { $0.value * scale }
            var rowCount = 1
            var row = [remainingValues[0]]
            var best = worstAspect(row, side: min(remaining.width, remaining.height))
            while index + rowCount < positive.count {
                let candidate = row + [remainingValues[rowCount]]
                let worst = worstAspect(candidate, side: min(remaining.width, remaining.height))
                if worst > best { break }
                row = candidate
                best = worst
                rowCount += 1
            }

            let rowItems = Array(positive[index..<(index + rowCount)])
            let rowSum = row.reduce(0, +)
            guard rowSum > 0 else { break }

            if remaining.width >= remaining.height {
                let stripWidth = CGFloat(rowSum / Double(remaining.height))
                var y = remaining.minY
                for (offset, item) in rowItems.enumerated() {
                    let height = remaining.height * CGFloat(row[offset] / rowSum)
                    tiles.append(TreemapTile(
                        id: item.id,
                        title: item.title,
                        value: item.value,
                        rect: CGRect(x: remaining.minX, y: y, width: stripWidth, height: height)
                    ))
                    y += height
                }
                remaining = CGRect(
                    x: remaining.minX + stripWidth,
                    y: remaining.minY,
                    width: max(0, remaining.width - stripWidth),
                    height: remaining.height
                )
            } else {
                let stripHeight = CGFloat(rowSum / Double(remaining.width))
                var x = remaining.minX
                for (offset, item) in rowItems.enumerated() {
                    let width = remaining.width * CGFloat(row[offset] / rowSum)
                    tiles.append(TreemapTile(
                        id: item.id,
                        title: item.title,
                        value: item.value,
                        rect: CGRect(x: x, y: remaining.minY, width: width, height: stripHeight)
                    ))
                    x += width
                }
                remaining = CGRect(
                    x: remaining.minX,
                    y: remaining.minY + stripHeight,
                    width: remaining.width,
                    height: max(0, remaining.height - stripHeight)
                )
            }
            index += rowCount
        }
        return tiles
    }

    private static func worstAspect(_ areas: [Double], side: CGFloat) -> Double {
        guard let maxArea = areas.max(), let minArea = areas.min(), side > 0, minArea > 0 else {
            return .infinity
        }
        let sum = areas.reduce(0, +)
        guard sum > 0 else { return .infinity }
        let sideSquared = Double(side * side)
        let sumSquared = sum * sum
        return max((sideSquared * maxArea) / sumSquared, sumSquared / (sideSquared * minArea))
    }
}
