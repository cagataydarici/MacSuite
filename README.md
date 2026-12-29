# MacSuite — macOS Ultimate System Suite

Temizlik, disk analizi, işlem yönetimi, donanım izleme, güvenlik denetimi ve uygulama kaldırmayı tek bir yerel, native macOS uygulamasında birleştiren kişisel sistem yönetim paketi. Sıfır dış bağımlılık, çevrimdışı çalışma, telemetri yok.

Sürüm: **0.4.2 (Cosmic Glass arayüz + Karantina + Geliştirici Temizliği + Faz 1 modülleri)** · Swift 6.2.4 / SwiftUI / Charts / AppKit · macOS 13+ (test: macOS 15.7.5, Intel iMac20,2)

Arayüz dili: **CleanMyMac seviyesinde “Cosmic Glass”** — derin kozmik gradyan zemin ve aurora ışıltıları, cam paneller, parlayan gradyan ikon karoları, animasyonlu sağlık orbu, gradyan grafikler/butonlar. Açık/koyu tema dinamik token’larla desteklenir.

## Hızlı Başlangıç

```bash
./scripts/make-app.sh      # Release derle + dist/MacSuite.app paketle (ad-hoc imza)
open dist/MacSuite.app

swift test                 # 41 birim testi
swift run temizmac scan    # Temizlik CLI'ı (temizmac)
```

QA/otomasyon için açılış sekmesi: `MACSUITE_SECTION=storage .build/debug/MacSuiteApp` (`overview`, `processes`, `startup`, `storage`, `hardware`, `security`, `dashboard`, `cache`, `logs`, `developer`, `trash`, `quarantine`, `uninstaller`, `duplicates`, `reports`, `history`).

## Özellikler (v0.4.2)

| Sayfa | Ne yapar | Durum |
|---|---|---|
| **Genel Bakış** | Canlı CPU (çekirdek barları), RAM/swap/baskı, disk + G/Ç hızı, ağ hızı, GPU adı; Charts ile 1dk/5dk/1sa/24sa/7g geçmiş; şeffaf sağlık skoru; en yoğun işlemler | ✅ |
| **İşlemler** | 700+ süreç: CPU %, fiziksel bellek, thread, kullanıcı, durum, yol; arama/sıralama; SIGTERM/SIGKILL (onaylı); kritik/root/kendi süreç koruması | ✅ |
| **Menü Çubuğu** | Menü çubuğunda canlı `CPU % · RAM %` (seçime göre Ağ/Disk/GPU); tıklanınca canlı panel: CPU/bellek/disk/ağ/GPU, sağlık skoru, gösterge seçimleri, 1/2/5 sn yenileme, "MacSuite'ı Aç"/"Çıkış"; ana pencere kapansa da çalışır | ✅ |
| **Başlangıç** | Kullanıcı LaunchAgents (etkin + devre dışı), `/Library` ajanları/daemon'ları, Apple sistem öğeleri (opsiyonel), `sfltool dumpbtm` Giriş/Arka Plan öğeleri; yayıncı/imza analizi; kullanıcı ajanlarını güvenli ve geri alınabilir açma/kapama (onaylı, `DisabledLaunchAgents` yedeği + `launchctl`) | ✅ |
| **Depolama** | Disk alanı; 19 kategori (Android SDK, Simülatör, Gradle/npm/pub/CocoaPods, Xcode DerivedData, iOS yedekleri, tarayıcı, İndirilenler/Belgeler/…, Çöp Kutusu, Homebrew); ≥500 MB büyük dosyalar | ✅ |
| **Donanım** | Sistem/CPU/GPU (VRAM, Metal)/RAM/disk (SMART, SSD, veri yolu)/pil/ekranlar; sensörler dürüstçe "desteklenmiyor" | ✅ |
| **Güvenlik** | FileVault, Firewall, Gatekeeper, SIP — salt okunur denetim + öneri | ✅ |
| **Temizlik** (eski TemizMac) | Önbellek / Log / **Geliştirici** (Xcode DerivedData, npm, Gradle, Maven, pub, Cargo, Bun) / Çöp Kutusu taraması; güvenlik politikası (whitelist, symlink reddi), onaylı temizlik → **Karantina** (geri yüklenebilir), özet, geçmiş | ✅ |
| **Karantina** | Geri yüklenebilir silme arşivi (`~/Library/Application Support/MacSuite/Quarantine/<uuid>/` + `.meta.json`); özet kartları, arşiv listesi (kategori ikonu, özgün yol, tarih/kaynak, boyut), tek tıkla **Geri Yükle**, onaylı **kalıcı sil** / **Tümünü Kalıcı Sil**, symlink reddi, audit log; CLI `clean --quarantine` | ✅ |
| **Yinelenenler** | Seçilen klasörde boyut → ilk 64 KB → tam SHA-256 ile birebir aynı dosyalar; hard link farkındalığı (ek alan sayılmaz, silinemez), symlink/paket reddi, 100 KB/1 MB/10 MB eşiği, iptal + ilerleme, "Önerilen: sakla", kullanıcı seçimiyle onaylı Çöp Kutusu'na taşıma, audit log | ✅ |
| **Uygulamalar** | Yüklü uygulamalar + gerçek boyutlar; bundle ID/isim ile artık planı; onaylı kaldırma → Çöp Kutusu; sistem/Apple koruması | ✅ |
| **Raporlar** | Sistem, sağlık, metrikler, donanım, güvenlik, depolama, başlangıç, işlemler, temizlik geçmişi ve denetim kaydını tek raporda birleştirir; JSON / CSV / HTML dışa aktarma (`NSSavePanel`), bölüm önizlemesi (Hazır/Atlanır), `report.export` denetim kaydı | ✅ |
| **Geçmiş** | Temizlik geçmişi (denetim kaydı) | ✅ |

Planlananlar (Faz 2/3): Depolama Treemap/ilerleme-iptal, Duplicate Finder görsel benzerlik (perceptual hash) + çoklu klasör, Karantina'nın Duplicate Finder/Uninstaller entegrasyonu, MaintenanceEngine, Automation/Notifications, geçmiş arşivi (donanım/performans), TR/EN, SMC sensör adaptörü, Apple Silicon adaptörü, yalnızca menü çubuğunda çalışma modu. Ayrıntı: [ROADMAP.md](ROADMAP.md), [FEATURES.md](FEATURES.md).

## Güvenlik İlkeleri (özet)

- Varsayılan silme yok: analiz → önizleme → onay → **Karantina'ya taşıma** (UI) / Çöp Kutusu (CLI); kalıcı silme yalnızca açık onayla. Karantinadaki öğeler tek tıkla geri yüklenebilir.
- Temizlik yalnızca `~/Library/Caches`, `~/Library/Logs` (kendi log klasörü hariç), `~/.Trash` ve 7 geliştirici önbellek kökünün doğrudan altındaki öğeler için; symlink/kök/dış yollar reddedilir. Karantina yalnızca normal dosya/klasör kabul eder, symlink reddeder.
- Kritik süreçler (kernel_task, launchd, WindowServer, loginwindow, root süreçler, kendi süreci) sonlandırılamaz.
- Sistem uygulamaları (`/System/`, `com.apple.*`) kaldırılamaz; varsayılan olarak gizlidir.
- Başlangıç öğelerinde yalnızca kullanıcı LaunchAgent'ları açılıp kapatılabilir; devre dışı bırakma plist'i silmez, `DisabledLaunchAgents` klasörüne taşır. `/Library` ve Apple öğeleri salt okunurdur.
- TCC/SIP/Gatekeeper aşılmaz; ayarlar değiştirilmez; root daemon yok; kabuk komutu kullanılmaz.
- Tüm işlemler `~/Library/Logs/MacSuite/history.jsonl` ve `audit.jsonl`'a yazılır.
- Ayrıntı: [SECURITY.md](SECURITY.md)

## Mimari (kısa)

```text
Sources/
  MacSuiteCore/    SystemMonitor, HealthScore, ProcessManager, StartupManager, HardwareDiagnostics,
                   StorageAnalyzer, DiskUsage, AppUninstaller, SecurityAuditor, DuplicateFinder,
                   AuditLog, MetricsHistory, MenuBarSummary, ReportBuilder/ReportExporter, QuarantineStore
                   + temizlik (Scanner, SafetyPolicy, Cleaner, Models)
  MacSuiteApp/     SwiftUI: MenuBarModel/MenuBarPanel (MenuBarExtra), OverviewView, ProcessesView,
                   StartupView, StorageView, HardwareView, SecurityView, UninstallerView,
                   DuplicatesView, ReportsView, QuarantineView, DashboardView (Temizlik), HistoryView
  temizmac/        CLI (scan / clean / history)
Tests/MacSuiteCoreTests/   41 test
Support/           Info.plist, AppIcon.icns
scripts/           make-app.sh, make-icon.swift
```

Ayrıntı: [ARCHITECTURE.md](ARCHITECTURE.md)

## CLI (temizmac)

```bash
swift run temizmac scan
swift run temizmac clean --category cache --min-size 100 --dry-run
swift run temizmac clean --category cache --yes
swift run temizmac clean --category developer --quarantine --dry-run
swift run temizmac clean --category trash --permanent --yes
swift run temizmac history --limit 10
```

Seçenekler: `--category cache|log|developer|trash`, `--min-size <MB>`, `--older-than <gün>`, `--match <metin>`, `--dry-run`, `--yes`, `--permanent`, `--quarantine`, `--json`, `--limit <n>`.

## Dokümanlar

[PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) · [ARCHITECTURE.md](ARCHITECTURE.md) · [FEATURES.md](FEATURES.md) · [ROADMAP.md](ROADMAP.md) · [TASKS.md](TASKS.md) · [SECURITY.md](SECURITY.md) · [TESTING.md](TESTING.md) · [CHANGELOG.md](CHANGELOG.md) · [API_COMPATIBILITY.md](API_COMPATIBILITY.md)
