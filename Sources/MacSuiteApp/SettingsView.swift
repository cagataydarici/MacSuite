import AppKit
import SwiftUI
import MacSuiteCore

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    @State private var copiedDiagnostics = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeader(
                    title: L("Ayarlar", "Settings"),
                    subtitle: L("Görünüm, izleme, menü çubuğu ve güvenlik tercihleri — hepsi bu cihazda saklanır.", "Appearance, monitoring, menu bar and safety preferences — all stored on this Mac."),
                    systemImage: "gearshape.fill",
                    colors: BrandPalette.sunset
                )

                generalCard
                appearanceCard
                monitoringCard
                safetyCard
                cleanupCard
                advancedCard
                aboutCard
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .onAppear { settings.refreshLaunchAtLogin() }
    }

    // MARK: - Genel

    private var generalCard: some View {
        settingsCard(
            title: L("Genel", "General"),
            systemImage: "power",
            colors: BrandPalette.cool
        ) {
            settingRow(
                icon: "power.circle.fill",
                colors: BrandPalette.green,
                title: L("Başlangıçta aç", "Launch at login"),
                caption: settings.launchAtLoginError ?? L(
                    "MacSuite oturum açtığınızda otomatik başlar (macOS SMAppService).",
                    "MacSuite starts automatically when you log in (macOS SMAppService)."
                )
            ) {
                Toggle("", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
            }
            if let error = settings.launchAtLoginError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(Palette.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Görünüm

    private var appearanceCard: some View {
        settingsCard(
            title: L("Görünüm", "Appearance"),
            systemImage: "paintbrush.fill",
            colors: BrandPalette.pinkViolet
        ) {
            settingRow(
                icon: "circle.lefthalf.filled",
                colors: BrandPalette.purpleBlueFallback,
                title: L("Tema", "Theme"),
                caption: L("Sistem görünümünü izle veya açık/koyu temayı sabitle.", "Follow the system or pin light/dark.")
            ) {
                Picker(L("Tema", "Theme"), selection: $settings.appearance) {
                    ForEach(AppAppearance.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 230)
            }
            divider
            settingRow(
                icon: "paintpalette.fill",
                colors: BrandPalette.cool,
                title: L("Vurgu Rengi", "Accent Color"),
                caption: L(
                    "Profilin kendi vurgusunu kullan veya tüm temalarda sabit bir aksan rengi seç (noktalar, seçimler, ana aksanlar).",
                    "Use the profile's own accent or pin a fixed accent across themes (dots, selections, primary accents)."
                )
            ) {
                Picker(L("Vurgu Rengi", "Accent Color"), selection: $settings.customAccent) {
                    ForEach(AccentChoice.allCases) { choice in
                        Text(choice.title).tag(choice)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 190)
            }
            divider
            settingRow(
                icon: "swatchpalette.fill",
                colors: [BrandPalette.steel, BrandPalette.graphite],
                title: L("Renk Profili", "Color Profile"),
                caption: settings.themeProfile.detail
            ) {
                Picker(L("Renk Profili", "Color Profile"), selection: $settings.themeProfile) {
                    ForEach(ThemeProfile.allCases) { profile in
                        Text(profile.title).tag(profile)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 190)
            }
            divider
            settingRow(
                icon: "rectangle.3.group.fill",
                colors: BrandPalette.cool,
                title: L("Görünüm Modu", "View Mode"),
                caption: L("Basit mod; İşlemler, Başlangıç, Depolama, Donanım ve Güvenlik sayfalarını kenar çubuğundan gizler.", "Simple mode hides Processes, Startup, Storage, Hardware and Security from the sidebar.")
            ) {
                Picker(L("Görünüm Modu", "View Mode"), selection: $settings.viewMode) {
                    ForEach(AppViewMode.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 230)
            }
            divider
            settingRow(
                icon: "globe",
                colors: BrandPalette.aqua,
                title: L("Dil", "Language"),
                caption: L("English (beta): gezinme, Ayarlar, menü çubuğu ve ana sayfa başlıkları çevrilir; içerik metinleri ağırlıklı Türkçe kalır.", "English (beta): navigation, Settings, menu bar and main page headers are translated; content text stays mostly Turkish.")
            ) {
                Picker(L("Dil", "Language"), selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 230)
            }
        }
    }

    // MARK: - İzleme

    private var monitoringCard: some View {
        settingsCard(
            title: L("İzleme & Menü Çubuğu", "Monitoring & Menu Bar"),
            systemImage: "waveform.path.ecg",
            colors: BrandPalette.aqua
        ) {
            settingRow(
                icon: "timer",
                colors: BrandPalette.violetBlue,
                title: L("Canlı izleme aralığı", "Live sampling interval"),
                caption: L("Genel Bakış ve arka plan izleyicisi bu aralıkla örnek alır. Menü çubuğu kendi aralığını panelden yönetir.", "Overview and the background monitor sample at this interval. The menu bar keeps its own interval in its panel.")
            ) {
                Picker(L("Aralık", "Interval"), selection: $settings.sampleInterval) {
                    ForEach(AppSettings.intervalOptions, id: \.self) { seconds in
                        Text(L("\(seconds) sn", "\(seconds) s")).tag(seconds)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
            }
            divider
            settingRow(
                icon: "menubar.rectangle",
                colors: BrandPalette.royal,
                title: L("Yalnızca menü çubuğunda çalış", "Run in menu bar only"),
                caption: L("Dock simgesini gizler; uygulama menü çubuğu simgesiyle açık kalır ve ana pencere menüden açılır.", "Hides the Dock icon; the app stays alive via the menu bar item and the main window opens from there.")
            ) {
                Toggle("", isOn: $settings.menuBarOnly)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Güvenlik

    private var safetyCard: some View {
        settingsCard(
            title: L("Güvenlik & Temizlik", "Safety & Cleaning"),
            systemImage: "checkmark.shield.fill",
            colors: BrandPalette.green
        ) {
            settingRow(
                icon: "archivebox.fill",
                colors: [BrandPalette.teal, BrandPalette.violet],
                title: L("Yinelenenleri Karantina'ya taşı", "Move duplicates to Quarantine"),
                caption: L("Açıksa Yinelenenler sayfası seçilen dosyaları Çöp Kutusu yerine geri yüklenebilir MacSuite Karantinası'na taşır.", "When on, the Duplicates page moves selected files to recoverable MacSuite Quarantine instead of the Trash.")
            ) {
                Toggle("", isOn: $settings.quarantineDuplicates)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            divider
            settingRow(
                icon: "square.stack.3d.up.fill",
                colors: BrandPalette.violetBlue,
                title: L("Kaldırılan uygulamaları Karantina'ya taşı", "Move uninstalled apps to Quarantine"),
                caption: L("Açıksa Uygulamalar sayfası uygulama paketini ve artıklarını Çöp Kutusu yerine Karantina'ya taşır.", "When on, the Apps page moves the app bundle and leftovers to Quarantine instead of the Trash.")
            ) {
                Toggle("", isOn: $settings.quarantineUninstalls)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Hakkında

    private var aboutCard: some View {
        settingsCard(
            title: L("Hakkında", "About"),
            systemImage: "info.circle.fill",
            colors: BrandPalette.cool
        ) {
            HStack(spacing: 12) {
                IconTile(systemName: "command", colors: BrandPalette.brand, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("MacSuite \(model.appVersion)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(L("Yerel, çevrimdışı, sıfır dış bağımlılık — telemetri ve abonelik yok.", "Local, offline, zero third-party dependencies — no telemetry or subscriptions."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Badge(text: L("Yerel", "Local"), systemImage: "lock.shield.fill", tint: Palette.success)
            }
            divider
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "folder.fill")
                    .foregroundStyle(Palette.accent)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L("Veri konumları", "Data locations"))
                        .font(.system(size: 12.5, weight: .semibold))
                    Text("~/Library/Logs/MacSuite · ~/Library/Application Support/MacSuite")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                    Text(L("Temizlik geçmişi, denetim kaydı, karantina arşivi, metrikler ve sistem geçmişi yalnızca bu klasörlerde tutulur.", "Cleanup history, audit log, quarantine archive, metrics and system history live only in these folders."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Temizlik tercihleri

    private var cleanupCard: some View {
        settingsCard(
            title: L("Temizlik Tercihleri", "Cleanup Preferences"),
            systemImage: "slider.horizontal.3",
            colors: BrandPalette.aqua
        ) {
            settingRow(
                icon: "doc.text.fill",
                colors: BrandPalette.violetBlue,
                title: L("Temizlik sonrası özeti göster", "Show summary after cleanup"),
                caption: L(
                    "Kapalıysa işlem sonrası ayrı özet ekranı yerine kısa bir bilgi bildirimi gösterilir; onay diyalogları her zaman zorunludur.",
                    "When off, a short info notice is shown instead of the detailed summary screen; confirmation dialogs are always required."
                )
            ) {
                Toggle("", isOn: $settings.cleanupSummaryEnabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            divider
            HStack(alignment: .top, spacing: 12) {
                IconTile(systemName: "folder.badge.minus", colors: BrandPalette.sunset, size: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L("Hariç Klasörler", "Excluded Folders"))
                        .font(.system(size: 13, weight: .semibold))
                    Text(L(
                        "Bu klasörlerin altındaki öğeler tarama ve temizlik listelerinden çıkarılır; dosyalara dokunulmaz. Örn. ~/Library/Caches/SomeApp.",
                        "Items under these folders are removed from scan and cleanup lists; files are untouched. E.g. ~/Library/Caches/SomeApp."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button {
                    chooseExcludedFolder()
                } label: {
                    Label(L("Klasör Ekle…", "Add Folder…"), systemImage: "plus")
                }
                .buttonStyle(GlassButtonStyle(tint: Palette.accent))
            }
            if settings.excludedFolders.isEmpty {
                Text(L("Henüz hariç klasör yok.", "No excluded folders yet."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 44)
            } else {
                VStack(spacing: 5) {
                    ForEach(settings.excludedFolders, id: \.self) { folder in
                        HStack(spacing: 8) {
                            Image(systemName: "folder.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(BrandPalette.champagne)
                            Text((folder as NSString).abbreviatingWithTildeInPath)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .textSelection(.enabled)
                            Spacer(minLength: 6)
                            Button {
                                settings.removeExcludedFolder(folder)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help(L("Hariç listeden çıkar", "Remove from exclusions"))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
                    }
                }
                .padding(.leading, 44)
            }
        }
    }

    // MARK: - Gelişmiş / Tanılama

    private var advancedCard: some View {
        settingsCard(
            title: L("Gelişmiş & Tanılama", "Advanced & Diagnostics"),
            systemImage: "stethoscope",
            colors: BrandPalette.obsidian
        ) {
            VStack(alignment: .leading, spacing: 6) {
                diagnosticLine(L("Sürüm", "Version"), "MacSuite \(model.appVersion) · build \((Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "—")")
                diagnosticLine(L("Sistem", "System"), "\(diagnosticOS) · \((model.snapshot?.info.architecture ?? ProcessInfo.processInfo.machineHardwareName))")
                diagnosticLine(L("Veri", "Data"), L(
                    "\(model.history.count) temizlik · \(model.auditLogRecords.count) denetim · \(model.quarantineEntries.count) karantina · \(settings.excludedFolders.count) hariç klasör",
                    "\(model.history.count) cleanup · \(model.auditLogRecords.count) audit · \(model.quarantineEntries.count) quarantine · \(settings.excludedFolders.count) excluded"
                ))
                diagnosticLine(L("Yollar", "Paths"), "~/Library/Logs/MacSuite · ~/Library/Application Support/MacSuite")
            }
            HStack(spacing: 8) {
                Button {
                    copyDiagnostics()
                } label: {
                    Label(copiedDiagnostics ? L("Kopyalandı", "Copied") : L("Tanılamayı Kopyala", "Copy Diagnostics"), systemImage: copiedDiagnostics ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(GlassButtonStyle(tint: copiedDiagnostics ? BrandPalette.success : Palette.accent))
                Button {
                    openFolder(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/MacSuite", isDirectory: true))
                } label: {
                    Label(L("Loglar Klasörü", "Logs Folder"), systemImage: "folder")
                }
                .buttonStyle(GlassButtonStyle())
                Button {
                    openFolder(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MacSuite", isDirectory: true))
                } label: {
                    Label(L("Veri Klasörü", "Data Folder"), systemImage: "folder")
                }
                .buttonStyle(GlassButtonStyle())
                Spacer(minLength: 0)
            }
            Label(
                L(
                    "Full Disk Access, Accessibility veya yönetici yetkisi istenmez. Erişilemeyen klasörler “Erişim yok” olarak raporlanır. Başlangıçta aç özelliği SMAppService kullanır; paketlenmiş uygulamada (dist/MacSuite.app veya /Applications) çalışır.",
                    "Full Disk Access, Accessibility or admin privileges are never requested. Inaccessible folders are reported as “No access”. Launch at login uses SMAppService and works in the bundled app (dist/MacSuite.app or /Applications)."
                ),
                systemImage: "lock.shield"
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func diagnosticLine(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.9)
                .foregroundStyle(.secondary)
                .frame(width: 58, alignment: .leading)
            Text(value)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.primary.opacity(0.9))
                .lineLimit(2)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }

    private var diagnosticOS: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    private func chooseExcludedFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Caches", isDirectory: true)
        panel.prompt = L("Hariç Tut", "Exclude")
        panel.message = L("Temizlik listelerinden hariç tutulacak klasörü seç", "Choose a folder to exclude from cleanup lists")
        if panel.runModal() == .OK, let url = panel.url {
            settings.addExcludedFolder(url.path)
        }
    }

    private func copyDiagnostics() {
        let text = [
            "MacSuite \(model.appVersion) · build \((Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "—")",
            diagnosticOS,
            model.snapshot.map { "\($0.info.hardwareModel) · \($0.info.architecture)" } ?? "hardware: —",
            "history=\(model.history.count) audit=\(model.auditLogRecords.count) quarantine=\(model.quarantineEntries.count) excluded=\(settings.excludedFolders.count)",
            "data=~/Library/Logs/MacSuite; ~/Library/Application Support/MacSuite"
        ].joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedDiagnostics = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedDiagnostics = false
        }
    }

    private func openFolder(_ url: URL) {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

    // MARK: - Bileşenler

    private var divider: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.white.opacity(0.02), Color.white.opacity(0.14), Color.white.opacity(0.02)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
            .padding(.vertical, 2)
    }

    private func settingsCard<Content: View>(
        title: String,
        systemImage: String,
        colors: [Color],
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(systemName: systemImage, colors: colors, size: 32)
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(tint: colors.last)
    }

    private func settingRow<Control: View>(
        icon: String,
        colors: [Color],
        title: String,
        caption: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            IconTile(systemName: icon, colors: colors, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            control()
        }
    }
}

extension BrandPalette {
    /// Tema kartı için mor-mavi geçiş.
    static var purpleBlueFallback: [Color] { [violet, blue] }
}


private extension ProcessInfo {
    var machineHardwareName: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce(into: "") { result, element in
            guard let value = element.value as? Int8, value != 0 else { return }
            result.append(String(UnicodeScalar(UInt8(value))))
        }
        return identifier.isEmpty ? "—" : identifier
    }
}
