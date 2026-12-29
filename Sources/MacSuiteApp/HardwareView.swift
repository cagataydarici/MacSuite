import SwiftUI
import MacSuiteCore

struct HardwareView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if let report = model.hardwareReport {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 14),
                            GridItem(.flexible(), spacing: 14)
                        ],
                        spacing: 14
                    ) {
                        InfoCard(
                            title: "Sistem",
                            icon: "desktopcomputer",
                            tint: .indigo,
                            rows: [
                                ("Model", report.system.hardwareModel),
                                ("macOS", "\(report.system.macOSVersion) (\(report.system.buildNumber))"),
                                ("Mimari", report.system.architecture),
                                ("Çalışma süresi", formatUptime(report.system.uptime)),
                                ("Yük ortalaması", report.system.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))
                            ]
                        )

                        InfoCard(
                            title: "CPU",
                            icon: "cpu",
                            tint: .teal,
                            rows: [
                                ("Model", report.system.cpuModel),
                                ("Çekirdek", "\(report.system.physicalCores) fiziksel · \(report.system.logicalCores) mantıksal"),
                                ("Anlık kullanım", model.snapshot.map { String(format: "%.0f%%", $0.cpu.total) } ?? "—")
                            ]
                        )

                        InfoCard(
                            title: "Bellek",
                            icon: "memorychip",
                            tint: .blue,
                            rows: [
                                ("Toplam", ByteFormatter.string(report.system.totalMemoryBytes)),
                                ("Kullanılan", model.snapshot.map { ByteFormatter.string($0.memory.usedBytes) } ?? "—"),
                                ("Boş", model.snapshot.map { ByteFormatter.string($0.memory.freeBytes) } ?? "—"),
                                ("Bellek tipi / frekans", "sysctl ile erişilemiyor (API kısıtı)")
                            ]
                        )

                        InfoCard(
                            title: "GPU",
                            icon: "display",
                            tint: .pink,
                            rows: [
                                ("Model", report.gpuName ?? "Algılanmadı"),
                                ("VRAM", report.gpuVRAM ?? "—"),
                                ("Metal desteği", report.gpuMetal ?? "—"),
                                ("Kullanım", "Desteklenmiyor (Intel/AMD genel API kısıtı)")
                            ]
                        )

                        InfoCard(
                            title: "Disk",
                            icon: "internaldrive",
                            tint: .orange,
                            rows: [
                                ("Aygıt", report.disk.deviceIdentifier ?? "—"),
                                ("Model", report.disk.model ?? "—"),
                                ("Kapasite", report.disk.totalBytes.map { ByteFormatter.string($0) } ?? "—"),
                                ("SMART", report.disk.smartStatus ?? "Bilinmiyor"),
                                ("SSD", report.disk.isSolidState.map { $0 ? "Evet" : "Hayır" } ?? "—"),
                                ("Veri yolu", report.disk.busProtocol ?? "—"),
                                ("Dahili", report.disk.isInternal.map { $0 ? "Evet" : "Hayır" } ?? "—")
                            ]
                        )

                        InfoCard(
                            title: "Pil & Ekranlar",
                            icon: "battery.75percent",
                            tint: .green,
                            rows: batteryRows(report) + displayRows(report)
                        )
                    }

                    sensorsCard(report)
                } else {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("Donanım bilgileri toplanıyor…")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                    .glassCard()
                }
            }
            .padding(24)
        }
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
        .onAppear { model.loadHardware() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Donanım")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                if let report = model.hardwareReport {
                    Text("\(report.system.hardwareModel) · macOS \(report.system.macOSVersion) (\(report.system.buildNumber))")
                        .foregroundStyle(.secondary)
                } else {
                    Text("Donanım bilgileri yükleniyor…")
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }

    private func batteryRows(_ report: HardwareReport) -> [(String, String)] {
        guard let battery = report.battery else {
            return [("Pil", "Algılanmadı (masaüstü Mac · AC güç)")]
        }
        var rows: [(String, String)] = [
            ("Şarj", "\(battery.currentCapacityPercent.map { "%" + String(format: "%.0f", $0) } ?? "—")\(battery.isCharging ? " · şarj oluyor" : "")"),
            ("Sağlık", battery.healthPercent.map { "%" + String(format: "%.0f", $0) } ?? "—"),
            ("Döngü", battery.cycleCount.map { "\($0)" } ?? "—")
        ]
        rows.append(("Güç", battery.isPluggedIn ? "Fişe takılı" : "Pil ile çalışıyor"))
        return rows
    }

    private func displayRows(_ report: HardwareReport) -> [(String, String)] {
        guard !report.displays.isEmpty else { return [("Ekran", "Algılanmadı")] }
        return report.displays.enumerated().map { index, display in
            ("Ekran \(index + 1)", "\(display.name) · \(display.resolution)\(display.isMain ? " · ana ekran" : "")")
        }
    }

    private func sensorsCard(_ report: HardwareReport) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("Sensörler", systemImage: "thermometer.medium")
                .font(.headline)
                .padding(.bottom, 8)

            ForEach(report.sensors) { sensor in
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sensor.title)
                            .font(.subheadline.weight(.semibold))
                        Text(sensor.note)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Badge(
                        text: sensor.isAvailable ? sensor.value : "Desteklenmiyor",
                        systemImage: sensor.isAvailable ? "checkmark.circle.fill" : "xmark.circle.fill",
                        tint: sensor.isAvailable ? .green : .secondary
                    )
                }
                .padding(.vertical, 7)

                if sensor.id != report.sensors.last?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}

struct InfoCard: View {
    let title: String
    let icon: String
    let tint: Color
    let rows: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(tint)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 10) {
                    Text(row.0)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 130, alignment: .leading)
                    Text(row.1)
                        .font(.caption.weight(.medium))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
