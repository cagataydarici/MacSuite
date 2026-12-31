import AppKit
import SwiftUI
import MacSuiteCore

private enum DeveloperTab: String, Hashable {
    case toolchain, ports, projects, logs
}

/// Developer Hub: toolchains, listening ports, safe project cache cleanup and crash logs.
/// Read-only by default; every destructive action requires explicit confirmation.
struct DeveloperHubPanel: View {
    @EnvironmentObject private var model: AppModel
    @State private var tab: DeveloperTab = .toolchain
    @State private var toolchains: [ToolchainEntry] = []
    @State private var ports: [PortBinding] = []
    @State private var projectResults: [ProjectScanResult] = []
    @State private var projectRoots: [URL] = []
    @State private var selectedProjectPaths: Set<String> = []
    @State private var crashLogs: [CrashLogEntry] = []
    @State private var isLoading = false
    @State private var pendingKill: PortBinding?
    @State private var showKillConfirmation = false
    @State private var showProjectConfirmation = false
    @State private var projectMessage: String?
    @State private var showProjectMessage = false
    @State private var pendingCrashCleanup: [CrashLogEntry] = []
    @State private var showCrashCleanupConfirmation = false
    @State private var crashMessage: String?
    @State private var showCrashMessage = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                IconTile(systemName: "hammer.fill", colors: BrandPalette.obsidian, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Geliştirici Merkezi", "Developer Hub"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("Toolchain, portlar, proje önbellekleri ve çökme raporları — tümü yerel", "Toolchains, ports, project caches and crash reports — all local"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                GlassSegmentedControl(
                    options: [
                        (L("Ortam", "Toolchain"), DeveloperTab.toolchain),
                        (L("Portlar", "Ports"), DeveloperTab.ports),
                        (L("Projeler", "Projects"), DeveloperTab.projects),
                        (L("Loglar", "Logs"), DeveloperTab.logs)
                    ],
                    selection: $tab,
                    tint: BrandPalette.sunset
                )
                Button {
                    loadCurrent()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(isLoading)
                .help(L("Yenile", "Refresh"))
            }
            content
        }
        .padding(14)
        .glassCard(tint: BrandPalette.steel)
        .task(id: tab) { loadCurrent() }
        .alert(L("Süreç sonlandırılsın mı?", "Terminate process?"), isPresented: $showKillConfirmation, presenting: pendingKill) { binding in
            Button(L("Vazgeç", "Cancel"), role: .cancel) { pendingKill = nil }
            Button(L("Sonlandır", "Terminate"), role: .destructive) { terminate(binding) }
        } message: { binding in
            Text(L("\(binding.processName) (PID \(binding.pid)) port \(binding.port) üzerinde dinliyor. SIGTERM ile sonlandırılacak.", "\(binding.processName) (PID \(binding.pid)) is listening on port \(binding.port). It will be terminated with SIGTERM."))
        }
        .alert(L("Proje önbellekleri Karantina'ya taşınsın mı?", "Move project caches to Quarantine?"), isPresented: $showProjectConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Karantinaya Taşı", "Move to Quarantine")) { quarantineSelectedProjects() }
        } message: {
            Text(L("Seçilen \(selectedProjectPaths.count) klasör (\(ByteFormatter.string(selectedProjectBytes))) MacSuite Karantinası'na taşınacak. Kaynak dosyalar, .git ve .env dosyalarına dokunulmaz; önbellekler yeniden oluşturulabilir.", "The \(selectedProjectPaths.count) selected folder(s) (\(ByteFormatter.string(selectedProjectBytes))) will move to MacSuite Quarantine. Source files, .git and .env files are untouched; caches are recreatable."))
        }
        .alert(L("Proje Temizliği", "Project Cleanup"), isPresented: $showProjectMessage) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(projectMessage ?? "")
        }
        .alert(L("Eski çökme raporları Karantina'ya taşınsın mı?", "Move old crash reports to Quarantine?"), isPresented: $showCrashCleanupConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) { pendingCrashCleanup = [] }
            Button(L("Karantinaya Taşı", "Move to Quarantine")) { quarantineCrashLogs(pendingCrashCleanup) }
        } message: {
            Text(L("\(pendingCrashCleanup.count) rapor (\(ByteFormatter.string(pendingCrashBytes))) kullanıcı DiagnosticReports klasöründen MacSuite Karantinası'na taşınacak. Sistem raporlarına dokunulmaz.", "\(pendingCrashCleanup.count) report(s) (\(ByteFormatter.string(pendingCrashBytes))) will move from the user DiagnosticReports folder to MacSuite Quarantine. System reports are untouched."))
        }
        .alert(L("Çökme Raporları", "Crash Reports"), isPresented: $showCrashMessage) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(crashMessage ?? "")
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .toolchain:
            if toolchains.isEmpty {
                loadingRow
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 6) {
                    ForEach(toolchains) { tool in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(tool.available ? BrandPalette.success : BrandPalette.steel.opacity(0.4))
                                .frame(width: 6, height: 6)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(tool.name)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                Text(tool.available ? tool.version : L("yüklü değil", "not installed"))
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .help(tool.executable)
                    }
                }
            }
        case .ports:
            if ports.isEmpty && !isLoading {
                StateView(icon: "network", title: L("Dinleyen port yok", "No listening ports"), message: L("lsof salt okunur çalıştırıldı; dinleyen TCP portu bulunamadı.", "lsof ran read-only; no listening TCP ports were found."), tint: BrandPalette.steel, compact: true)
            } else {
                VStack(spacing: 4) {
                    ForEach(ports) { binding in
                        HStack(spacing: 8) {
                            Text(":\(binding.port)")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(Palette.accent)
                                .frame(width: 52, alignment: .leading)
                            VStack(alignment: .leading, spacing: 0) {
                                Text("\(binding.processName) · PID \(binding.pid)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                                Text(binding.address)
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if binding.isProtected {
                                Badge(text: L("Korumalı", "Protected"), systemImage: "lock.fill", tint: .secondary)
                            } else {
                                Button(L("Sonlandır", "Terminate")) {
                                    pendingKill = binding
                                    showKillConfirmation = true
                                }
                                .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
            }
        case .projects:
            projectsContent
        case .logs:
            let scanner = CrashLogScanner()
            let oldLogs = scanner.oldEntries(olderThan: 30, from: crashLogs)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(L("Kullanıcı klasöründeki 30+ gün eski raporlar Karantina'ya taşınabilir; sistem raporları salt okunur listelenir.", "Reports older than 30 days in your user folder can move to Quarantine; system reports are listed read-only."))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Button {
                        pendingCrashCleanup = oldLogs
                        showCrashCleanupConfirmation = true
                    } label: {
                        Label(L("30+ Gün Eskileri Karantinaya Taşı (\(oldLogs.count))", "Move 30+ Day Old to Quarantine (\(oldLogs.count))"), systemImage: "archivebox")
                    }
                    .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
                    .disabled(oldLogs.isEmpty)
                }
                if crashLogs.isEmpty {
                    StateView(icon: "doc.text.magnifyingglass", title: L("Çökme raporu yok", "No crash reports"), message: L("~/Library/Logs/DiagnosticReports ve /Library/Logs/DiagnosticReports içinde rapor bulunamadı.", "No reports found in DiagnosticReports folders."), tint: BrandPalette.steel, compact: true)
                } else {
                    VStack(spacing: 4) {
                        ForEach(crashLogs) { log in
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(Palette.warning)
                                Text(log.name)
                                    .font(.system(size: 11, weight: .medium))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                Text(ByteFormatter.string(log.bytes))
                                    .font(.system(size: 9.5).monospacedDigit())
                                    .foregroundStyle(.secondary)
                                Button(L("Aç", "Open")) {
                                    NSWorkspace.shared.open(URL(fileURLWithPath: log.path))
                                }
                                .buttonStyle(GlassButtonStyle())
                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: log.path)])
                                } label: {
                                    Image(systemName: "folder")
                                }
                                .buttonStyle(GlassButtonStyle())
                                if scanner.isUserReport(log) {
                                    Button {
                                        pendingCrashCleanup = [log]
                                        showCrashCleanupConfirmation = true
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .buttonStyle(GlassButtonStyle(tint: BrandPalette.coral))
                                    .help(L("Bu raporu Karantina'ya taşı", "Move this report to Quarantine"))
                                } else {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(.secondary)
                                        .help(L("Sistem raporu — kaldırmak için yönetici yetkisi gerekir", "System report — removing requires admin privileges"))
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                }
            }
        }
    }

    private var loadingRow: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(L("Okunuyor…", "Loading…"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var projectsContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(L("Yalnızca seçtiğin proje klasörlerinde node_modules, build, dist, .next, .dart_tool, Pods, target gibi güvenli önbellek klasörleri bulunur; kaynak dosyalara dokunulmaz.", "Only safe cache folders like node_modules, build, dist, .next, .dart_tool, Pods and target are found inside the project folders you choose; source files are untouched."))
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button {
                    chooseProjectFolder()
                } label: {
                    Label(L("Proje Klasörü Seç…", "Choose Project Folder…"), systemImage: "folder.badge.plus")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.accent))
            }

            if projectResults.isEmpty {
                StateView(
                    icon: "shippingbox.and.arrow.backward",
                    title: L("Henüz proje taranmadı", "No project scanned yet"),
                    message: L("Bir proje klasörü seç; aday build/cache klasörleri boyutlarıyla listelenir, sen seçmeden hiçbir şey taşınmaz.", "Choose a project folder; candidate build/cache folders are listed with sizes and nothing moves until you select them."),
                    tint: BrandPalette.steel,
                    compact: true
                )
            } else {
                ForEach(projectResults, id: \.rootPath) { result in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 7) {
                            IconTile(systemName: "folder.fill", colors: BrandPalette.sunset, size: 24)
                            Text(result.rootName)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                            Text((result.rootPath as NSString).abbreviatingWithTildeInPath)
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer()
                            if result.isGitRepository {
                                Badge(
                                    text: result.isGitDirty ? L("Git: değişiklik var", "Git: dirty") : L("Git: temiz", "Git: clean"),
                                    systemImage: result.isGitDirty ? "exclamationmark.triangle.fill" : "checkmark.seal.fill",
                                    tint: result.isGitDirty ? BrandPalette.amber : BrandPalette.success
                                )
                            }
                            Button {
                                projectRoots.removeAll { $0.standardizedFileURL.path == result.rootPath }
                                projectResults.removeAll { $0.rootPath == result.rootPath }
                                selectedProjectPaths = selectedProjectPaths.filter { path in result.candidates.contains { $0.path == path } == false }
                            } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help(L("Projeyi listeden çıkar", "Remove project"))
                        }
                        if result.candidates.isEmpty {
                            Text(L("Bu projede seçilebilir cache/build klasörü bulunamadı.", "No selectable cache/build folders found in this project."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 31)
                        } else {
                            ForEach(result.candidates) { candidate in
                                projectCandidateRow(candidate)
                            }
                        }
                    }
                    .padding(9)
                    .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
                }
                HStack(spacing: 8) {
                    Text(L("\(selectedProjectPaths.count) seçili · \(ByteFormatter.string(selectedProjectBytes))", "\(selectedProjectPaths.count) selected · \(ByteFormatter.string(selectedProjectBytes))"))
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    Spacer()
                    Button {
                        showProjectConfirmation = true
                    } label: {
                        Label(L("Seçilenleri Karantinaya Taşı", "Move Selected to Quarantine"), systemImage: "archivebox")
                    }
                    .buttonStyle(GradientButtonStyle(colors: BrandPalette.sunset))
                    .disabled(selectedProjectPaths.isEmpty)
                    .opacity(selectedProjectPaths.isEmpty ? 0.45 : 1)
                }
            }
        }
    }

    private func projectCandidateRow(_ candidate: ProjectCleanupCandidate) -> some View {
        let selected = selectedProjectPaths.contains(candidate.path)
        return Button {
            if selected { selectedProjectPaths.remove(candidate.path) } else { selectedProjectPaths.insert(candidate.path) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: selected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? Palette.accent : Color.secondary)
                Text(candidate.name)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                Text(candidate.displayPath)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                Text(ByteFormatter.string(candidate.bytes))
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .padding(.leading, 23)
            .contentShape(Rectangle())
            .background(selected ? Palette.accent.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Data & actions

    private var selectedProjectCandidates: [ProjectCleanupCandidate] {
        projectResults.flatMap(\.candidates).filter { selectedProjectPaths.contains($0.path) }
    }

    private var selectedProjectBytes: Int64 {
        selectedProjectCandidates.reduce(0) { $0 + $1.bytes }
    }

    private func loadCurrent() {
        isLoading = true
        switch tab {
        case .toolchain:
            Task {
                let result = await Task.detached(priority: .utility) { ToolchainScanner().scan() }.value
                toolchains = result
                isLoading = false
            }
        case .ports:
            Task {
                let result = await Task.detached(priority: .utility) { PortScanner().scan() }.value
                ports = result
                isLoading = false
            }
        case .projects:
            isLoading = false
        case .logs:
            Task {
                let result = await Task.detached(priority: .utility) { CrashLogScanner().scan(limit: 50) }.value
                crashLogs = result
                isLoading = false
            }
        }
    }

    private func terminate(_ binding: PortBinding) {
        pendingKill = nil
        guard !binding.isProtected else { return }
        _ = kill(binding.pid, SIGTERM)
        AuditLog().append(AuditRecord(
            operation: "process.terminate",
            detail: "pid=\(binding.pid) name=\(binding.processName) port=\(binding.port) force=false",
            success: true
        ))
        Task {
            let result = await Task.detached(priority: .utility) { PortScanner().scan() }.value
            ports = result
        }
    }

    private func chooseProjectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.prompt = L("Tara", "Scan")
        panel.message = L("Önbellek/build klasörleri taranacak proje klasörlerini seç", "Choose project folders to scan for cache/build directories")
        if panel.runModal() == .OK {
            for url in panel.urls where !projectRoots.contains(where: { $0.standardizedFileURL.path == url.standardizedFileURL.path }) {
                projectRoots.append(url.standardizedFileURL)
            }
            rescanProjects()
        }
    }

    private func rescanProjects() {
        let roots = projectRoots
        isLoading = true
        Task {
            let results = await Task.detached(priority: .utility) { ProjectCleanupScanner().scan(roots: roots) }.value
            projectResults = results
            selectedProjectPaths = selectedProjectPaths.intersection(Set(results.flatMap(\.candidates).map(\.path)))
            isLoading = false
        }
    }

    private func quarantineSelectedProjects() {
        let candidates = selectedProjectCandidates
        let roots = projectRoots
        guard !candidates.isEmpty else { return }
        Task {
            let outcome = await Task.detached(priority: .userInitiated) {
                ProjectCleanupScanner.moveToQuarantine(candidates: candidates, allowedRoots: roots)
            }.value
            let bytes = outcome.moved.reduce(0) { $0 + $1.bytes }
            if !outcome.moved.isEmpty {
                AuditLog().append(AuditRecord(
                    operation: "project.quarantine",
                    detail: "\(outcome.moved.count) project cache folder(s) moved to Quarantine",
                    success: outcome.failures.isEmpty,
                    bytes: bytes
                ))
            }
            model.refreshQuarantine()
            selectedProjectPaths.subtract(outcome.moved.map(\.path))
            projectMessage = outcome.failures.isEmpty
                ? L("\(outcome.moved.count) klasör Karantina'ya taşındı (\(ByteFormatter.string(bytes))). Kaynak dosyalara dokunulmadı.", "\(outcome.moved.count) folder(s) moved to Quarantine (\(ByteFormatter.string(bytes))). Source files were untouched.")
                : L("\(outcome.moved.count) taşındı, \(outcome.failures.count) hata: \(outcome.failures.prefix(2).joined(separator: " · "))", "\(outcome.moved.count) moved, \(outcome.failures.count) failed: \(outcome.failures.prefix(2).joined(separator: " · "))")
            showProjectMessage = true
            rescanProjects()
        }
    }

    private var pendingCrashBytes: Int64 {
        pendingCrashCleanup.reduce(0) { $0 + $1.bytes }
    }

    private func quarantineCrashLogs(_ entries: [CrashLogEntry]) {
        pendingCrashCleanup = []
        guard !entries.isEmpty else { return }
        Task {
            let outcome = await Task.detached(priority: .userInitiated) {
                CrashLogScanner().quarantine(entries)
            }.value
            if !outcome.moved.isEmpty {
                AuditLog().append(AuditRecord(
                    operation: "crashlog.quarantine",
                    detail: "\(outcome.moved.count) crash report(s) moved to Quarantine",
                    success: outcome.failures.isEmpty,
                    bytes: outcome.movedBytes
                ))
            }
            model.refreshQuarantine()
            crashMessage = outcome.failures.isEmpty
                ? L("\(outcome.moved.count) rapor Karantina'ya taşındı (\(ByteFormatter.string(outcome.movedBytes))).", "\(outcome.moved.count) report(s) moved to Quarantine (\(ByteFormatter.string(outcome.movedBytes))).")
                : L("\(outcome.moved.count) taşındı, \(outcome.failures.count) hata: \(outcome.failures.prefix(2).joined(separator: " · "))", "\(outcome.moved.count) moved, \(outcome.failures.count) failed: \(outcome.failures.prefix(2).joined(separator: " · "))")
            showCrashMessage = true
            let refreshed = await Task.detached(priority: .utility) { CrashLogScanner().scan(limit: 50) }.value
            crashLogs = refreshed
        }
    }
}
