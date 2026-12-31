import Charts
import SwiftUI
import MacSuiteCore

private enum MonitorTab: String, Hashable {
    case processes
    case memory
    case maintenance
}

private enum ProcessDisplayMode: String, Hashable {
    case list
    case groups
    case tree
}

struct ProcessesView: View {
    @EnvironmentObject private var model: AppModel
    @State private var tab: MonitorTab = .processes
    @State private var displayMode: ProcessDisplayMode = .list
    @State private var collapsedFamilies: Set<String> = []
    @State private var collapsedPIDs: Set<Int32> = []
    @State private var selectedProcessPID: Int32?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if tab == .processes {
                    controls
                    if let selectedPID = selectedProcessPID,
                       let selectedProcess = model.processes.first(where: { $0.pid == selectedPID }) {
                        ProcessDetailPanel(process: selectedProcess) {
                            selectedProcessPID = nil
                        }
                    }
                    listCard
                } else if tab == .memory {
                    MemoryMonitorPanel {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                            tab = .processes
                        }
                    }
                } else {
                    MaintenancePanel()
                }
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .alert(L("İşlem sonlandırılsın mı?", "Terminate process?"), isPresented: $model.showKillConfirmation, presenting: model.processToKill) { process in
            Button(L("Vazgeç", "Cancel"), role: .cancel) {
                model.processToKill = nil
            }
            Button(model.killForce ? L("Zorla Sonlandır", "Force Kill") : L("Sonlandır", "Terminate"), role: .destructive) {
                model.confirmKill()
            }
        } message: { process in
            Text(model.killForce
                 ? LF("%@ (PID %@) SIGKILL ile zorla sonlandırılacak. Kaydedilmemiş veriler kaybolabilir.", "%@ (PID %@) will be force-terminated with SIGKILL. Unsaved data may be lost.", [String(describing: process.name), String(describing: process.pid)])
                 : LF("%@ (PID %@) SIGTERM ile normal şekilde sonlandırılacak.", "%@ (PID %@) will be terminated gracefully with SIGTERM.", [String(describing: process.name), String(describing: process.pid)]))
        }
    }

    private var header: some View {
        PageHeader(
            title: L("Sistem İzleyici", "System Monitor"),
            subtitle: L("Canlı süreçler ve bellek — tüm veriler gerçek sistem API'lerinden gelir", "Live processes and memory — all data comes from real system APIs"),
            systemImage: "waveform.path.ecg",
            colors: BrandPalette.cool
        ) {
            GlassSegmentedControl(
                options: [
                    (L("Süreçler", "Processes"), MonitorTab.processes),
                    (L("Bellek", "Memory"), MonitorTab.memory),
                    (L("Bakım", "Maintenance"), MonitorTab.maintenance)
                ],
                selection: $tab,
                tint: BrandPalette.sunset
            )
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(L("İşlem, PID veya kullanıcı ara…", "Search process, PID or user…"), text: $model.processSearchText)
                    .textFieldStyle(.plain)
                if !model.processSearchText.isEmpty {
                    Button {
                        model.processSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            GlassSegmentedControl(
                options: [
                    (L("Liste", "List"), ProcessDisplayMode.list),
                    (L("Gruplar", "Groups"), ProcessDisplayMode.groups),
                    (L("Ağaç", "Tree"), ProcessDisplayMode.tree)
                ],
                selection: $displayMode,
                tint: BrandPalette.cool
            )
            .help(L("Liste, komut ailesine göre gruplar veya ebeveyn/alt süreç ağacı", "List, grouped by command family, or parent/child process tree"))

            Picker(L("Sırala", "Sort"), selection: $model.processSort) {
                ForEach(ProcessSortOrder.allCases) { order in
                    Text(order.title).tag(order)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 210)
        }
    }

    private var listCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(L("İşlem", "Process")).frame(maxWidth: .infinity, alignment: .leading)
                Text(L("Kullanıcı", "User")).frame(width: 70, alignment: .leading)
                Text(L("İş Parçacığı", "Threads")).frame(width: 54, alignment: .trailing)
                Text("CPU").frame(width: 64, alignment: .trailing)
                Text(L("Bellek", "Memory")).frame(width: 76, alignment: .trailing)
                Text(L("İşlem", "Action")).frame(width: 128, alignment: .trailing)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            if model.filteredProcesses.isEmpty {
                Text(model.processes.isEmpty ? L("İşlemler yükleniyor…", "Loading processes…") : L("Aramanla eşleşen işlem yok.", "No processes match your search."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                switch displayMode {
                case .list:
                    LazyVStack(spacing: 0) {
                        ForEach(model.filteredProcesses) { process in
                            ProcessRow(
                                process: process,
                                isSelected: selectedProcessPID == process.pid,
                                onSelect: { selectedProcessPID = process.pid }
                            )
                            Divider().padding(.leading, 16)
                        }
                    }
                case .groups:
                    let groups = ProcessGrouper.groups(from: model.filteredProcesses)
                    LazyVStack(spacing: 0) {
                        ForEach(groups) { group in
                            groupHeader(group)
                            if !collapsedFamilies.contains(group.id) {
                                ForEach(group.processes) { process in
                                    ProcessRow(
                                        process: process,
                                        indent: 16,
                                        isSelected: selectedProcessPID == process.pid,
                                        onSelect: { selectedProcessPID = process.pid }
                                    )
                                    Divider().padding(.leading, 32)
                                }
                            }
                            Divider().padding(.leading, 16)
                        }
                    }
                case .tree:
                    let items = ProcessTree.visibleItems(
                        ProcessTree.flatten(model.filteredProcesses),
                        collapsed: collapsedPIDs
                    )
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            ProcessRow(
                                process: item.process,
                                indent: CGFloat(item.depth) * 16,
                                childCount: item.childCount,
                                isCollapsed: collapsedPIDs.contains(item.process.pid),
                                onToggleCollapse: item.childCount > 0 ? { togglePID(item.process.pid) } : nil,
                                isSelected: selectedProcessPID == item.process.pid,
                                onSelect: { selectedProcessPID = item.process.pid }
                            )
                            Divider().padding(.leading, 16)
                        }
                    }
                }
            }
        }
        .glassCard()
    }

    private func togglePID(_ pid: Int32) {
        withAnimation(.easeInOut(duration: 0.16)) {
            if collapsedPIDs.contains(pid) {
                collapsedPIDs.remove(pid)
            } else {
                collapsedPIDs.insert(pid)
            }
        }
    }

    private func groupHeader(_ group: ProcessGroup) -> some View {
        let isCollapsed = collapsedFamilies.contains(group.id)
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                if isCollapsed {
                    collapsedFamilies.remove(group.id)
                } else {
                    collapsedFamilies.insert(group.id)
                }
            }
        } label: {
            HStack(spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 14)
                    Image(systemName: group.family.systemImage)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 18)
                    Text(group.family.title)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    Text("\(group.count)")
                        .font(.system(size: 9.5, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.08), in: Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(LF("%@ süreç", "%@ procs", [String(describing: group.count)]))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 70, alignment: .leading)

                Text("—")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 54, alignment: .trailing)

                Text(String(format: "%.1f%%", group.totalCPU))
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(group.totalCPU >= 50 ? Palette.warning : Color.primary)
                    .frame(width: 64, alignment: .trailing)

                Text(ByteFormatter.string(group.totalMemoryBytes))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 76, alignment: .trailing)

                Color.clear.frame(width: 128, height: 1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
            .background(Palette.accent.opacity(0.055))
        }
        .buttonStyle(.plain)
        .help(isCollapsed ? L("Grubu aç", "Expand group") : L("Grubu kapat", "Collapse group"))
    }
}

struct ProcessRow: View {
    @EnvironmentObject private var model: AppModel
    let process: RunningProcess
    var indent: CGFloat = 0
    var childCount: Int = 0
    var isCollapsed: Bool = false
    var onToggleCollapse: (() -> Void)? = nil
    var isSelected: Bool = false
    var onSelect: (() -> Void)? = nil
    @State private var isHovering = false

    private var processInfo: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(process.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                if process.isProtected {
                    Image(systemName: "lock.shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .help(process.protectionReason ?? L("Korumalı işlem", "Protected process"))
                }
            }
            Text("PID \(process.pid) · \(process.state)\(childCount > 0 ? " · " + LF("%@ alt süreç", "%@ children", [String(describing: childCount)]) : "")\(process.path.isEmpty ? "" : " · " + process.path)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            if indent > 0 {
                Color.clear.frame(width: indent, height: 1)
            }
            if childCount > 0, let onToggleCollapse {
                Button(action: onToggleCollapse) {
                    Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 16, height: 16)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(isCollapsed ? L("Alt süreçleri göster", "Show child processes") : L("Alt süreçleri gizle", "Hide child processes"))
            } else if indent > 0 {
                Color.clear.frame(width: 16, height: 1)
            }
            Group {
                if let onSelect {
                    Button(action: onSelect) { processInfo }
                        .buttonStyle(.plain)
                        .help(L("Süreç ayrıntılarını, portları ve açık dosyaları göster", "Show process details, ports and open files"))
                } else {
                    processInfo
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(process.user)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 70, alignment: .leading)

            Text("\(process.threads)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)

            Text(String(format: "%.1f%%", process.cpuPercent))
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(process.cpuPercent >= 50 ? Palette.warning : Color.primary)
                .frame(width: 64, alignment: .trailing)

            Text(ByteFormatter.string(process.memoryBytes))
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 76, alignment: .trailing)

            Group {
                if process.isProtected {
                    Image(systemName: "shield.fill")
                        .foregroundStyle(.secondary)
                        .help(process.protectionReason ?? L("Korumalı işlem", "Protected process"))
                } else {
                    HStack(spacing: 4) {
                        Button(L("Sonlandır", "Terminate")) {
                            model.requestKill(process, force: false)
                        }
                        .controlSize(.small)
                        .help(L("SIGTERM ile normal sonlandır", "Terminate gracefully with SIGTERM"))

                        Button {
                            model.requestKill(process, force: true)
                        } label: {
                            Image(systemName: "bolt.fill")
                        }
                        .controlSize(.small)
                        .help(L("SIGKILL ile zorla sonlandır", "Force terminate with SIGKILL"))
                    }
                }
            }
            .frame(width: 128, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isSelected ? Palette.accent.opacity(0.10) : (isHovering ? Color.primary.opacity(0.035) : Color.clear))
        .overlay(alignment: .leading) {
            if isSelected {
                Rectangle()
                    .fill(Palette.accent)
                    .frame(width: 2)
            }
        }
        .onHover { isHovering = $0 }
    }
}


// MARK: - Seçili süreç ayrıntısı (geçmiş, portlar, açık dosyalar)

struct ProcessHistoryChart: View {
    let points: [ProcessMetricPoint]
    let tint: Color
    let isCPU: Bool

    private var samples: [(timestamp: Date, value: Double)] {
        points.map { point in
            (timestamp: point.timestamp, value: isCPU ? point.cpuPercent : Double(point.memoryBytes) / 1_048_576)
        }
    }

    var body: some View {
        if points.count >= 2 {
            Chart {
                ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                    AreaMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Value", sample.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [tint.opacity(0.32), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    LineMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Value", sample.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(tint)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
            .frame(height: 84)
        } else {
            Text(L("Örnekler toplanıyor…", "Collecting samples…"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 84, alignment: .center)
        }
    }
}

struct ProcessDetailPanel: View {
    @EnvironmentObject private var model: AppModel
    let process: RunningProcess
    let onClose: () -> Void
    @State private var ports: [PortBinding] = []
    @State private var openFiles: [OpenFileEntry] = []
    @State private var isLoadingDetails = true

    private var history: [ProcessMetricPoint] {
        model.processHistories[process.pid] ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            header
            HStack(alignment: .top, spacing: 11) {
                chartCard(
                    title: L("CPU Geçmişi", "CPU History"),
                    value: String(format: "%.1f%%", process.cpuPercent),
                    tint: BrandPalette.teal,
                    isCPU: true
                )
                chartCard(
                    title: L("Bellek Geçmişi", "Memory History"),
                    value: ByteFormatter.string(process.memoryBytes),
                    tint: BrandPalette.violet,
                    isCPU: false
                )
            }
            HStack(alignment: .top, spacing: 11) {
                portsCard
                openFilesCard
            }
        }
        .padding(14)
        .glassCard(tint: BrandPalette.steel)
        .task(id: process.pid) { loadDetails() }
    }

    private var header: some View {
        HStack(spacing: 9) {
            IconTile(systemName: "waveform.path.ecg.rectangle.fill", colors: BrandPalette.obsidian, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(process.name)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .lineLimit(1)
                    Text("PID \(process.pid)")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    if process.isProtected {
                        Badge(text: L("Korumalı", "Protected"), systemImage: "lock.shield.fill", tint: .secondary)
                    }
                }
                Text("\(process.user) · \(process.state)\(process.path.isEmpty ? "" : " · " + process.path)")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 8)
            Button {
                loadDetails()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(GlassButtonStyle())
            .disabled(isLoadingDetails)
            .help(L("Portları ve açık dosyaları yenile", "Refresh ports and open files"))
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(L("Ayrıntıyı kapat", "Close details"))
        }
    }

    private func chartCard(title: String, value: String, tint: Color, isCPU: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                Spacer()
                Text(value)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(tint)
            }
            ProcessHistoryChart(points: history, tint: tint, isCPU: isCPU)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
    }

    private var portsCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(L("Dinleyen Portlar", "Listening Ports"), systemImage: "network")
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
            if ports.isEmpty {
                Text(isLoadingDetails ? L("Okunuyor…", "Loading…") : L("Bu süreç TCP portu dinlemiyor.", "This process is not listening on a TCP port."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(ports) { binding in
                    HStack(spacing: 6) {
                        Text(":\(binding.port)")
                            .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Palette.accent)
                        Text(binding.address)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
    }

    private var openFilesCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(L("Açık Dosyalar (salt okunur)", "Open Files (read-only)"), systemImage: "doc.text")
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
            if openFiles.isEmpty {
                Text(isLoadingDetails ? L("Okunuyor…", "Loading…") : L("Açık dosya bulunamadı veya erişim yok.", "No open files found or access denied."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(openFiles) { file in
                    Text(file.displayPath)
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(file.path)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
    }

    private func loadDetails() {
        isLoadingDetails = true
        ports = []
        openFiles = []
        let pid = process.pid
        Task {
            let result = await Task.detached(priority: .utility) { () -> ([PortBinding], [OpenFileEntry]) in
                (PortScanner().scan(pid: pid), OpenFileScanner.scan(pid: pid, limit: 12))
            }.value
            ports = result.0
            openFiles = result.1
            isLoadingDetails = false
        }
    }
}

// MARK: - Bellek sekmesi

struct MemoryMonitorPanel: View {
    @EnvironmentObject private var model: AppModel
    let onShowProcesses: () -> Void

    var body: some View {
        if let snapshot = model.snapshot {
            let memory = snapshot.memory
            let fraction = memory.totalBytes > 0 ? Double(memory.usedBytes) / Double(memory.totalBytes) : 0
            let points = Array(model.liveHistory.suffix(120))
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    StatCard(
                        title: L("Kullanılan Bellek", "Memory Used"),
                        value: "\(ByteFormatter.string(memory.usedBytes)) / \(ByteFormatter.string(memory.totalBytes))",
                        subtitle: LF("%%%@ dolu", "%@%% used", [String(describing: Int((fraction * 100).rounded()))]),
                        systemImage: "memorychip",
                        tint: memoryPressureTint(memory.pressure)
                    )
                    StatCard(
                        title: L("Bellek Baskısı", "Memory Pressure"),
                        value: memory.pressure.rawValue,
                        subtitle: L("Çekirdek baskı seviyesi", "Kernel pressure level"),
                        systemImage: "gauge.with.dots.needle.67percent",
                        tint: memoryPressureTint(memory.pressure)
                    )
                    StatCard(
                        title: "Swap",
                        value: ByteFormatter.string(memory.swapUsedBytes),
                        subtitle: LF("Toplam %@", "Total %@", [String(describing: ByteFormatter.string(memory.swapTotalBytes))]),
                        systemImage: "internaldrive",
                        tint: BrandPalette.steel
                    )
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        IconTile(systemName: "chart.xyaxis.line", colors: BrandPalette.violetBlue, size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L("Bellek Kullanımı", "Memory Usage"))
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Text(L("Son 2 dakika · saniyelik örnekler", "Last 2 minutes · per-second samples"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Badge(text: memory.pressure.rawValue, systemImage: "gauge", tint: memoryPressureTint(memory.pressure))
                        Text(String(format: "%.1f GB", Double(memory.usedBytes) / 1_073_741_824))
                            .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(memoryPressureTint(memory.pressure))
                    }

                    GradientProgressBar(value: fraction, tint: memoryPressureTint(memory.pressure), height: 8)

                    if points.count >= 2 {
                        Chart(points) { point in
                            AreaMark(
                                x: .value("Zaman", point.timestamp),
                                y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [BrandPalette.violet.opacity(0.32), BrandPalette.violet.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            LineMark(
                                x: .value("Zaman", point.timestamp),
                                y: .value("Bellek", Double(point.memoryUsedBytes) / 1_073_741_824)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(LinearGradient(colors: [BrandPalette.pink, BrandPalette.violet], startPoint: .leading, endPoint: .trailing))
                            .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        }
                        .chartYScale(domain: 0...max(Double(memory.totalBytes) / 1_073_741_824, 1))
                        .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) }
                        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                        .chartPlotStyle { plotArea in
                            plotArea
                                .background(Color.black.opacity(0.10))
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .frame(height: 170)
                    } else {
                        StateView(
                            icon: "waveform.path.ecg",
                            title: L("Grafik için örnek bekleniyor…", "Waiting for samples…"),
                            message: L("Birkaç saniyelik canlı ölçümden sonra bellek eğrisi çizilir.", "The memory curve appears after a few seconds of live samples."),
                            tint: BrandPalette.violet,
                            compact: true
                        )
                    }

                    HStack(spacing: 6) {
                        memoryTile(L("Wired", "Wired"), ByteFormatter.string(memory.wiredBytes))
                        memoryTile(L("Sıkıştırılmış", "Compressed"), ByteFormatter.string(memory.compressedBytes))
                        memoryTile(L("Önbellek", "Cached"), ByteFormatter.string(memory.cachedBytes))
                        memoryTile(L("Boş", "Free"), ByteFormatter.string(memory.freeBytes))
                    }
                }
                .padding(16)
                .glassCard(tint: BrandPalette.violet)

                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 9) {
                            IconTile(systemName: "list.number", colors: BrandPalette.obsidian, size: 28)
                            Text(L("En Çok Bellek Kullanan İşlemler", "Top Memory Processes"))
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                            Spacer()
                        }
                        let top = Array(model.processes.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(6))
                        if top.isEmpty {
                            Text(L("İşlem verisi bekleniyor…", "Waiting for process data…"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(Array(top.enumerated()), id: \.element.id) { index, process in
                                HStack(spacing: 9) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 9.5, weight: .heavy, design: .rounded).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .frame(width: 18)
                                    Text(process.name)
                                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                        .lineLimit(1)
                                    Spacer()
                                    GradientProgressBar(
                                        value: memory.totalBytes > 0 ? Double(process.memoryBytes) / Double(memory.totalBytes) : 0,
                                        tint: BrandPalette.violet,
                                        height: 4
                                    )
                                    .frame(width: 70)
                                    Text(ByteFormatter.string(process.memoryBytes))
                                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .frame(width: 66, alignment: .trailing)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 9) {
                            IconTile(systemName: "info.circle.fill", colors: BrandPalette.obsidian, size: 28)
                            Text(L("Bellek Yönetimi", "Memory Management"))
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                            Spacer()
                        }
                        Text(L(
                            "macOS bellek yönetimi baskı altında otomatik olarak önbellekleri serbest bırakır. MacSuite sahte RAM temizliği yapmaz; yalnızca gerçek swap, sıkıştırma ve baskı verilerini gösterir.",
                            "macOS memory management frees caches automatically under pressure. MacSuite does not perform fake RAM cleaning; it only shows real swap, compression and pressure data."
                        ))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button {
                            onShowProcesses()
                        } label: {
                            Label(L("Süreçleri Yönet", "Manage Processes"), systemImage: "list.bullet")
                        }
                        .buttonStyle(GlassButtonStyle())
                        .help(L("Süreçler sekmesine dön", "Return to Processes tab"))
                    }
                    .padding(14)
                    .frame(width: 270, alignment: .leading)
                    .glassCard(tint: BrandPalette.steel)
                }
            }
        } else {
            StateView(
                icon: "memorychip",
                title: L("Bellek verileri toplanıyor…", "Collecting memory data…"),
                message: L("İlk sistem örneği bekleniyor.", "Waiting for the first system sample."),
                tint: BrandPalette.violet
            )
            .glassCard()
        }
    }

    private func memoryTile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(.secondary.opacity(0.8))
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
    }
}


// MARK: - Bakım sekmesi (salt okunur denetimler)

struct MaintenancePanel: View {
    @State private var report: MaintenanceReport?
    @State private var isLoading = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: "wrench.and.screwdriver.fill", colors: BrandPalette.obsidian, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Bakım Denetimleri", "Maintenance Checks"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("Salt okunur kontroller · yetki yükseltilmez · hiçbir şey silinmez", "Read-only checks · no privilege escalation · nothing is deleted"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    load()
                } label: {
                    Label(isLoading ? L("Denetleniyor…", "Checking…") : L("Yeniden Denetle", "Recheck"), systemImage: "arrow.clockwise")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.accent))
                .disabled(isLoading)
            }

            if isLoading && report == nil {
                StateView(
                    icon: "wrench.and.screwdriver",
                    title: L("Bakım durumu denetleniyor…", "Checking maintenance status…"),
                    message: L("Spotlight ve yerel APFS anlık görüntüleri okunuyor.", "Reading Spotlight and local APFS snapshots."),
                    tint: BrandPalette.steel
                )
                .glassCard()
            } else if let report {
                VStack(spacing: 10) {
                    ForEach(report.checks) { check in
                        checkCard(check)
                    }
                }
                Label(
                    L(
                        "MacSuite DNS önbelleği temizliği veya disk doğrulaması gibi yönetici yetkisi isteyen işlemleri kendiliğinden çalıştırmaz; yalnızca durumu raporlar ve istersen komut/araç ipucu verir. `mdutil` ve `tmutil` sabit yollarla, kabuk kullanılmadan salt okunur çağrılır.",
                        "MacSuite never runs admin-required actions such as DNS cache flushing or disk verification on its own; it only reports status and offers a command/tool hint. `mdutil` and `tmutil` are invoked read-only with fixed paths and no shell."
                    ),
                    systemImage: "lock.shield"
                )
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .task { if report == nil { load() } }
    }

    private func load() {
        isLoading = true
        Task {
            let result = await Task.detached(priority: .utility) {
                MaintenanceEngine().report()
            }.value
            report = result
            isLoading = false
        }
    }

    private func tint(_ status: MaintenanceStatus) -> Color {
        switch status {
        case .ok: return BrandPalette.success
        case .notice: return Palette.warning
        case .unavailable: return BrandPalette.steel
        }
    }

    private func statusTitle(_ status: MaintenanceStatus) -> String {
        switch status {
        case .ok: return L("Uygun", "OK")
        case .notice: return L("Dikkat", "Notice")
        case .unavailable: return L("Otomatik değil", "Manual")
        }
    }

    private func statusIcon(_ status: MaintenanceStatus) -> String {
        switch status {
        case .ok: return "checkmark.circle.fill"
        case .notice: return "exclamationmark.triangle.fill"
        case .unavailable: return "hand.raised.fill"
        }
    }

    private func checkCard(_ check: MaintenanceCheck) -> some View {
        HStack(alignment: .top, spacing: 11) {
            IconTile(systemName: check.systemImage, colors: [tint(check.status), BrandPalette.graphite], size: 32)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(check.title)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                    Badge(text: statusTitle(check.status), systemImage: statusIcon(check.status), tint: tint(check.status))
                }
                Text(check.detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let hint = check.commandHint {
                    Text(hint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.primary.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .textSelection(.enabled)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .glassCard(cornerRadius: 16, tint: tint(check.status))
    }
}
