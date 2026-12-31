import Foundation
import SwiftUI
import MacSuiteCore

/// Menü çubuğu için hafif, bağımsız örnekleme modeli.
/// Yalnızca `SystemMonitor.sample()` (süreç listesi yok) seçilen aralıkla çalışır; seçimler UserDefaults'ta saklanır.
@MainActor
final class MenuBarModel: ObservableObject {
    static let intervalOptions = [1, 2, 5]

    @Published var snapshot: SystemSnapshot?
    @Published var metrics: [MenuBarMetric] {
        didSet {
            UserDefaults.standard.set(metrics.map(\.rawValue), forKey: Self.metricsKey)
        }
    }
    @Published var refreshInterval: Int {
        didSet {
            UserDefaults.standard.set(refreshInterval, forKey: Self.intervalKey)
            startSampling()
        }
    }

    private static let metricsKey = "menuBar.metrics"
    private static let intervalKey = "menuBar.interval"
    private var task: Task<Void, Never>?

    init() {
        let defaults = UserDefaults.standard
        let savedMetrics = defaults.stringArray(forKey: Self.metricsKey)
            ?? [MenuBarMetric.cpu.rawValue, MenuBarMetric.memory.rawValue]
        self.metrics = MenuBarMetric.allCases.filter { savedMetrics.contains($0.rawValue) }
        let savedInterval = defaults.integer(forKey: Self.intervalKey)
        self.refreshInterval = Self.intervalOptions.contains(savedInterval) ? savedInterval : 5
        startSampling()
    }

    var labelText: String {
        guard let snapshot else { return "" }
        return MenuBarSummary.label(snapshot: snapshot, metrics: metrics)
    }

    func setMetric(_ metric: MenuBarMetric, enabled: Bool) {
        if enabled {
            guard !metrics.contains(metric) else { return }
            metrics = MenuBarMetric.allCases.filter { metrics.contains($0) || $0 == metric }
        } else {
            metrics = metrics.filter { $0 != metric }
        }
    }

    func startSampling() {
        task?.cancel()
        let interval = refreshInterval
        task = Task.detached(priority: .utility) { [weak self] in
            let monitor = SystemMonitor()
            while !Task.isCancelled {
                let sample = monitor.sample()
                await MainActor.run { [weak self] in
                    self?.snapshot = sample
                }
                try? await Task.sleep(nanoseconds: UInt64(max(1, interval)) * 1_000_000_000)
            }
        }
    }
}
