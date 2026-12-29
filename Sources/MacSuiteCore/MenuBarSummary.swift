import Foundation

public enum MenuBarMetric: String, CaseIterable, Identifiable, Sendable {
    case cpu
    case memory
    case network
    case disk
    case gpu

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpu: return "CPU"
        case .memory: return "Bellek"
        case .network: return "Ağ"
        case .disk: return "Disk"
        case .gpu: return "GPU"
        }
    }
}

/// Menü çubuğu etiketi için kompakt, gerçek verilere dayalı özet üretir.
public enum MenuBarSummary {
    public static func label(snapshot: SystemSnapshot, metrics: [MenuBarMetric]) -> String {
        var parts: [String] = []
        for metric in metrics {
            switch metric {
            case .cpu:
                parts.append("CPU \(Int(snapshot.cpu.total.rounded()))%")
            case .memory:
                let total = snapshot.memory.totalBytes
                let percent = total > 0 ? Double(snapshot.memory.usedBytes) / Double(total) * 100 : 0
                parts.append("RAM \(Int(percent.rounded()))%")
            case .network:
                parts.append("↓ \(compactRate(snapshot.network.downloadBytesPerSecond)) ↑ \(compactRate(snapshot.network.uploadBytesPerSecond))")
            case .disk:
                parts.append("Disk \(compactBytes(snapshot.disk.freeBytes))")
            case .gpu:
                // GPU kullanım yüzdesi Intel/AMD'de genel API ile ölçülemez; sahte değer üretilmez.
                parts.append("GPU —")
            }
        }
        return parts.joined(separator: " · ")
    }

    public static func compactBytes(_ bytes: Int64) -> String {
        let value = Double(max(0, bytes))
        if value < 1024 { return "\(Int(value))B" }
        let kilobytes = value / 1024
        if kilobytes < 1024 { return formatValue(kilobytes, unit: "K") }
        let megabytes = kilobytes / 1024
        if megabytes < 1024 { return formatValue(megabytes, unit: "M") }
        let gigabytes = megabytes / 1024
        if gigabytes < 1024 { return formatValue(gigabytes, unit: "G") }
        return formatValue(gigabytes / 1024, unit: "T")
    }

    private static func formatValue(_ value: Double, unit: String) -> String {
        if value < 10 {
            let rounded = (value * 10).rounded() / 10
            if rounded == rounded.rounded() {
                return String(format: "%.0f%@", rounded, unit)
            }
            return String(format: "%.1f%@", rounded, unit)
        }
        return String(format: "%.0f%@", value, unit)
    }

    public static func compactRate(_ bytesPerSecond: Double) -> String {
        compactBytes(Int64(max(0, bytesPerSecond))) + "/s"
    }
}
