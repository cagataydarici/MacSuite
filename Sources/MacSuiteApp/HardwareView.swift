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
                            title: L("Sistem", "System"),
                            icon: "desktopcomputer",
                            tint: BrandPalette.indigo,
                            rows: [
                                ("Model", report.system.hardwareModel),
                                ("macOS", "\(report.system.macOSVersion) (\(report.system.buildNumber))"),
                                (L("Mimari", "Architecture"), report.system.architecture),
                                (L("Çalışma süresi", "Uptime"), formatUptime(report.system.uptime)),
                                (L("Yük ortalaması", "Load average"), report.system.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: " · "))
                            ]
                        )

                        InfoCard(
                            title: "CPU",
                            icon: "cpu",
                            tint: BrandPalette.teal,
                            rows: [
                                ("Model", report.system.cpuModel),
                                (L("Çekirdek", "Cores"), LF("%@ fiziksel · %@ mantıksal", "%@ physical · %@ logical", [String(describing: report.system.physicalCores), String(describing: report.system.logicalCores)])),
                                (L("Anlık kullanım", "Current usage"), model.snapshot.map { String(format: "%.0f%%", $0.cpu.total) } ?? "—")
                            ]
                        )

                        InfoCard(
                            title: L("Bellek", "Memory"),
                            icon: "memorychip",
                            tint: BrandPalette.blue,
                            rows: [
                                (L("Toplam", "Total"), ByteFormatter.string(report.system.totalMemoryBytes)),
                                (L("Kullanılan", "Used"), model.snapshot.map { ByteFormatter.string($0.memory.usedBytes) } ?? "—"),
                                (L("Boş", "Free"), model.snapshot.map { ByteFormatter.string($0.memory.freeBytes) } ?? "—"),
                                (L("Bellek tipi / frekans", "Memory type / frequency"), L("sysctl ile erişilemiyor (API kısıtı)", "not accessible via sysctl (API limitation)"))
                            ]
                        )

                        InfoCard(
                            title: "GPU",
                            icon: "display",
                            tint: BrandPalette.pink,
                            rows: [
                                ("Model", report.gpuName ?? L("Algılanmadı", "Not detected")),
                                ("VRAM", report.gpuVRAM ?? "—"),
                                (L("Metal desteği", "Metal support"), report.gpuMetal ?? "—"),
                                (L("Kullanım", "Usage"), L("Desteklenmiyor (Intel/AMD genel API kısıtı)", "Unsupported (Intel/AMD public API limitation)"))
                            ]
                        )

                        InfoCard(
                            title: L("Disk", "Disk"),
                            icon: "internaldrive",
                            tint: BrandPalette.amber,
                            rows: [
                                (L("Aygıt", "Device"), report.disk.deviceIdentifier ?? "—"),
                                ("Model", report.disk.model ?? "—"),
                                (L("Kapasite", "Capacity"), report.disk.totalBytes.map { ByteFormatter.string($0) } ?? "—"),
                                ("SMART", report.disk.smartStatus ?? L("Bilinmiyor", "Unknown")),
                                ("SSD", report.disk.isSolidState.map { $0 ? L("Evet", "Yes") : L("Hayır", "No") } ?? "—"),
                                (L("Veri yolu", "Bus"), report.disk.busProtocol ?? "—"),
                                (L("Dahili", "Internal"), report.disk.isInternal.map { $0 ? L("Evet", "Yes") : L("Hayır", "No") } ?? "—")
                            ]
                        )

                        InfoCard(
                            title: L("Pil & Ekranlar", "Battery & Displays"),
                            icon: "battery.75percent",
                            tint: BrandPalette.success,
                            rows: batteryRows(report) + displayRows(report)
                        )
                    }

                    sensorsCard(report)
                } else {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text(L("Donanım bilgileri toplanıyor…", "Collecting hardware information…"))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                    .glassCard()
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear { model.loadHardware() }
    }

    private var header: some View {
        PageHeader(
            title: L("Donanım", "Hardware"),
            subtitle: model.hardwareReport.map {
                "\($0.system.hardwareModel) · macOS \($0.system.macOSVersion) (\($0.system.buildNumber))"
            } ?? L("Donanım bilgileri yükleniyor…", "Loading hardware information…"),
            systemImage: "desktopcomputer",
            colors: BrandPalette.pinkViolet
        )
    }

    private func batteryRows(_ report: HardwareReport) -> [(String, String)] {
        guard let battery = report.battery else {
            return [(L("Pil", "Battery"), L("Algılanmadı (masaüstü Mac · AC güç)", "Not detected (desktop Mac · AC power)"))]
        }
        var rows: [(String, String)] = [
            (L("Şarj", "Charge"), "\(battery.currentCapacityPercent.map { "%" + String(format: "%.0f", $0) } ?? "—")\(battery.isCharging ? L(" · şarj oluyor", " · charging") : "")"),
            (L("Sağlık", "Health"), battery.healthPercent.map { "%" + String(format: "%.0f", $0) } ?? "—"),
            (L("Döngü", "Cycles"), battery.cycleCount.map { "\($0)" } ?? "—")
        ]
        rows.append((L("Güç", "Power"), battery.isPluggedIn ? L("Fişe takılı", "Plugged in") : L("Pil ile çalışıyor", "Running on battery")))
        return rows
    }

    private func displayRows(_ report: HardwareReport) -> [(String, String)] {
        guard !report.displays.isEmpty else { return [(L("Ekran", "Display"), L("Algılanmadı", "Not detected"))] }
        return report.displays.enumerated().map { index, display in
            (LF("Ekran %@", "Display %@", [String(describing: index + 1)]), "\(display.name) · \(display.resolution)\(display.isMain ? L(" · ana ekran", " · main display") : "")")
        }
    }

    private func sensorsCard(_ report: HardwareReport) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(L("Sensörler", "Sensors"), systemImage: "thermometer.medium")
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
                        text: sensor.isAvailable ? sensor.value : L("Desteklenmiyor", "Unsupported"),
                        systemImage: sensor.isAvailable ? "checkmark.circle.fill" : "xmark.circle.fill",
                        tint: sensor.isAvailable ? BrandPalette.success : .secondary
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
            HStack(spacing: 9) {
                IconTile(systemName: icon, colors: [tint, tint.opacity(0.55)], size: 28)
                Text(title)
                    .font(.headline)
            }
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
