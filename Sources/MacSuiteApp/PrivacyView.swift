import SwiftUI
import MacSuiteCore

struct PrivacyView: View {
    @EnvironmentObject private var model: AppModel

    private var accessibleCount: Int {
        model.privacyEntries.filter { $0.accessible }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                scopeBanner
                stats
                listCard
                footnote
            }
            .padding(24)
        }
        .background { AppBackdrop() }
        .task { model.scanPrivacy() }
    }

    private var header: some View {
        PageHeader(
            eyebrow: L("MACSUITE · GİZLİLİK", "MACSUITE · PRIVACY"),
            title: L("Gizlilik", "Privacy"),
            subtitle: L(
                "Yalnızca güvenli tarayıcı önbellekleri — çerez, geçmiş, parola ve oturum verilerine asla dokunulmaz.",
                "Safe browser caches only — cookies, history, passwords and session data are never touched."
            ),
            systemImage: "hand.raised",
            colors: BrandPalette.lagoon
        ) {
            Button {
                model.scanPrivacy()
            } label: {
                if model.isScanningPrivacy {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text(L("Taranıyor…", "Scanning…"))
                    }
                } else {
                    Label(L("Yeniden Tara", "Rescan"), systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(GlassButtonStyle(tint: Palette.accent))
            .disabled(model.isScanningPrivacy)
            .opacity(model.isScanningPrivacy ? 0.55 : 1)
        }
    }

    private var scopeBanner: some View {
        HStack(alignment: .top, spacing: 11) {
            IconTile(systemName: "lock.shield.fill", colors: BrandPalette.green, size: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(L("Korunan sınır", "Protected boundary"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Text(L(
                    "Bu sayfa yalnızca bilinen tarayıcıların ~/Library/Caches altındaki önbellek klasörlerini ölçer ve isteğe bağlı olarak Karantina'ya taşır. Çerezler, gezinme geçmişi, indirme geçmişi, parolalar, oturum token'ları ve profil verileri okunmaz, listelenmez ve silinmez.",
                    "This page only measures known browser cache folders under ~/Library/Caches and optionally moves them to Quarantine. Cookies, browsing history, download history, passwords, session tokens and profile data are never read, listed or deleted."
                ))
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .glassCard(tint: BrandPalette.success)
    }

    private var stats: some View {
        HStack(spacing: 14) {
            StatCard(
                title: L("Taranabilir Önbellek", "Reclaimable Cache"),
                value: ByteFormatter.string(model.privacyReclaimableBytes),
                subtitle: L("erişilebilir tarayıcı önbelleği", "accessible browser cache"),
                systemImage: "shippingbox.fill",
                tint: BrandPalette.teal
            )
            StatCard(
                title: L("Erişilebilir Tarayıcı", "Accessible Browsers"),
                value: "\(accessibleCount) / \(max(model.privacyEntries.count, 6))",
                subtitle: L("diğerleri yüklü değil veya erişim yok", "others missing or no access"),
                systemImage: "globe",
                tint: BrandPalette.steel
            )
            StatCard(
                title: L("Korunan Veri", "Protected Data"),
                value: L("Dokunulmaz", "Untouched"),
                subtitle: L("çerez · geçmiş · parola · oturum", "cookies · history · passwords · sessions"),
                systemImage: "lock.shield.fill",
                tint: BrandPalette.champagne
            )
        }
    }

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                IconTile(systemName: "macwindow.on.rectangle", colors: BrandPalette.lagoon, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Tarayıcı Önbellekleri", "Browser Caches"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(L("Yalnızca ~/Library/Caches altındaki önbellek klasörleri", "Only cache folders under ~/Library/Caches"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            if model.privacyEntries.isEmpty {
                if model.isScanningPrivacy {
                    StateView(
                        icon: "hand.raised",
                        title: L("Tarayıcı önbellekleri taranıyor…", "Scanning browser caches…"),
                        message: L("Bilinen tarayıcıların önbellek klasörleri ölçülüyor.", "Measuring cache folders of known browsers."),
                        tint: BrandPalette.steel
                    )
                } else {
                    StateView(
                        icon: "hand.raised",
                        title: L("Henüz taranmadı", "Not scanned yet"),
                        message: L("Yeniden Tara ile tarayıcı önbelleklerini ölç.", "Use Rescan to measure browser caches."),
                        tint: BrandPalette.steel,
                        actionTitle: L("Tara", "Scan"),
                        action: { model.scanPrivacy() }
                    )
                }
            } else {
                ForEach(Array(model.privacyEntries.enumerated()), id: \.element.id) { index, entry in
                    entryRow(entry)
                    if index < model.privacyEntries.count - 1 {
                        Divider().padding(.leading, 60)
                    }
                }
            }
        }
        .glassCard()
    }

    private func entryRow(_ entry: BrowserCacheEntry) -> some View {
        HStack(spacing: 11) {
            IconTile(
                systemName: entry.accessible ? "globe" : (entry.exists ? "lock.fill" : "minus.circle"),
                colors: entry.accessible ? BrandPalette.lagoon : BrandPalette.obsidian,
                size: 34
            )
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 7) {
                    Text(entry.browserName)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                    statusBadge(entry)
                }
                Text(entry.displayPath)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let message = entry.message {
                    Text(message)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            Text(entry.accessible && entry.bytes > 0 ? ByteFormatter.string(entry.bytes) : "—")
                .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(entry.accessible && entry.bytes > 0 ? Color.primary : Color.secondary)
            Button {
                model.requestPrivacyQuarantine(entry)
            } label: {
                Label(L("Karantinaya Taşı", "Move to Quarantine"), systemImage: "archivebox")
            }
            .buttonStyle(GlassButtonStyle(tint: Palette.accent))
            .disabled(!entry.accessible || entry.bytes == 0)
            .opacity(!entry.accessible || entry.bytes == 0 ? 0.4 : 1)
            .help(L("Yalnızca bu tarayıcının önbellek klasörünü Karantina'ya taşı", "Move only this browser's cache folder to Quarantine"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    @ViewBuilder
    private func statusBadge(_ entry: BrowserCacheEntry) -> some View {
        if !entry.exists {
            Badge(text: L("Yüklü değil", "Not installed"), systemImage: "minus.circle", tint: .secondary)
        } else if entry.accessible {
            if entry.bytes > 0 {
                Badge(text: L("Erişilebilir", "Accessible"), systemImage: "checkmark.circle.fill", tint: BrandPalette.success)
            } else {
                Badge(text: L("Boş önbellek", "Empty cache"), systemImage: "checkmark.seal.fill", tint: BrandPalette.steel)
            }
        } else {
            Badge(text: L("Erişim yok", "No access"), systemImage: "lock.fill", tint: Palette.warning)
        }
    }

    private var footnote: some View {
        Label(
            L(
                "Karantina'ya taşınan önbellekler geri yüklenebilir ve disk alanı ancak kalıcı silinince boşalır. Safari önbelleği macOS TCC koruması nedeniyle erişilemez görünebilir; bu durumda hiçbir işlem yapılmaz.",
                "Caches moved to Quarantine are recoverable and space is reclaimed only after permanent deletion. Safari cache may appear inaccessible due to macOS TCC protection; nothing is done in that case."
            ),
            systemImage: "info.circle"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}
