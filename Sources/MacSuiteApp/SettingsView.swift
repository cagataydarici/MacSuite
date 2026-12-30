import SwiftUI
import MacSuiteCore

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeader(
                    title: L("Ayarlar", "Settings"),
                    subtitle: L("Görünüm, izleme, menü çubuğu ve güvenlik tercihleri — hepsi bu cihazda saklanır.", "Appearance, monitoring, menu bar and safety preferences — all stored on this Mac."),
                    systemImage: "gearshape.fill",
                    colors: BrandPalette.sunset
                )

                appearanceCard
                monitoringCard
                safetyCard
                aboutCard
            }
            .padding(24)
        }
        .background { AppBackdrop() }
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
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 230)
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
