import Foundation

public struct HealthFactor: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let penalty: Int

    public init(id: String, title: String, detail: String, penalty: Int) {
        self.id = id
        self.title = title
        self.detail = detail
        self.penalty = penalty
    }
}

public struct HealthScore: Sendable {
    public let score: Int
    public let grade: String
    public let factors: [HealthFactor]

    public init(score: Int, grade: String, factors: [HealthFactor]) {
        self.score = score
        self.grade = grade
        self.factors = factors
    }
}

/// Şeffaf sağlık skoru: yalnızca ölçülebilir kriterlerden hesaplanır, her kesinti gerekçesiyle listelenir.
public enum HealthCalculator {
    public static func evaluate(
        snapshot: SystemSnapshot,
        reclaimableBytes: Int64,
        smartStatus: String?,
        batteryHealthPercent: Double?
    ) -> HealthScore {
        var score = 100
        var factors: [HealthFactor] = []

        func deduct(_ id: String, _ title: String, _ detail: String, _ penalty: Int) {
            score -= penalty
            factors.append(HealthFactor(id: id, title: title, detail: detail, penalty: penalty))
        }

        // 1) Disk doluluğu
        let total = snapshot.disk.totalBytes
        if total > 0 {
            let usedFraction = Double(snapshot.disk.usedBytes) / Double(total)
            let percent = Int((usedFraction * 100).rounded())
            if usedFraction >= 0.95 {
                deduct("disk", "Disk neredeyse tamamen dolu", "Disk kullanımı %\(percent).", 30)
            } else if usedFraction >= 0.90 {
                deduct("disk", "Disk çok dolu", "Disk kullanımı %\(percent).", 20)
            } else if usedFraction >= 0.80 {
                deduct("disk", "Disk doluluğu yükseliyor", "Disk kullanımı %\(percent).", 10)
            }
        }

        // 2) Bellek baskısı
        switch snapshot.memory.pressure {
        case .warning:
            deduct("memory-pressure", "Bellek baskısı uyarı seviyesinde", "Sistem belleği sıkışıyor.", 10)
        case .critical:
            deduct("memory-pressure", "Bellek baskısı kritik", "Sistem belleği ciddi biçimde sıkışmış.", 20)
        case .normal, .unknown:
            break
        }

        // 3) Swap kullanımı (1 GB üzeri)
        let swapUsed = snapshot.memory.swapUsedBytes
        if swapUsed >= 1_073_741_824 {
            deduct("swap", "Swap kullanımı yüksek", "Swap: \(ByteFormatter.string(swapUsed)).", 5)
        }

        // 4) Temizlenebilir birikim
        if reclaimableBytes >= 5 * 1_073_741_824 {
            deduct("junk", "Temizlenebilir önbellek birikmiş", "Yaklaşık \(ByteFormatter.string(reclaimableBytes)) temizlenebilir alan var.", 5)
        } else if reclaimableBytes >= 1 * 1_073_741_824 {
            deduct("junk", "Temizlenebilir alan mevcut", "Yaklaşık \(ByteFormatter.string(reclaimableBytes)) temizlenebilir alan var.", 2)
        }

        // 5) Disk SMART durumu
        if let smartStatus, !smartStatus.isEmpty, smartStatus.lowercased() != "verified" {
            deduct("smart", "Disk SMART durumu doğrulanamadı", "SMART: \(smartStatus).", 15)
        }

        // 6) Pil sağlığı (varsa)
        if let batteryHealthPercent, batteryHealthPercent < 80 {
            deduct("battery", "Pil sağlığı düşük", "Pil sağlığı: %\(Int(batteryHealthPercent.rounded())).", 10)
        }

        score = max(0, min(100, score))
        let grade: String
        switch score {
        case 90...100: grade = "Mükemmel"
        case 75..<90: grade = "İyi"
        case 55..<75: grade = "Dikkat"
        default: grade = "Kritik"
        }
        return HealthScore(score: score, grade: grade, factors: factors)
    }
}
