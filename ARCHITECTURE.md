# MacSuite — Mimari

## 1. Paket Yapısı (SwiftPM, sıfır dış bağımlılık)

```text
Package.swift (MacSuite, swift-tools-version 5.9, macOS 13+)
├── MacSuiteCore (kütüphane)          Tüm iş mantığı, UI'dan bağımsız, test edilebilir
├── temizmac (executable CLI)         Mevcut temizlik motorunun komut satırı arayüzü
├── MacSuiteApp (executable, SwiftUI) Native macOS uygulaması (WindowGroup + NSHostingView)
└── MacSuiteCoreTests (test hedefi)   30 test
```

```text
Sources/
  MacSuiteCore/
    Models.swift            CleanCategory, SafetyLevel, ScanItem, ScanReport, ByteFormatter
    Scanner.swift           SystemScanner: Caches/Logs/Trash + Geliştirici önbellekleri taraması, allocated size (du -sk hızlı yolu), ipuçları
    SafetyPolicy.swift      Whitelist (Caches/Logs/Trash + 7 geliştirici önbellek kökü), symlink/kök reddi
    Cleaner.swift           Çöp Kutusu'na taşıma / kalıcı silme + HistoryStore (~/Library/Logs/MacSuite/history.jsonl)
    SystemMonitor.swift     CPU (host_processor_info), RAM (host_statistics64), swap, baskı,
                            disk G/Ç (IOBlockStorageDriver), ağ (getifaddrs), GPU (Metal), SystemInfo
    HealthScore.swift       HealthCalculator: ölçülebilir kriterlerden şeffaf skor
    ProcessManager.swift    libproc (proc_listallpids/pidinfo/pid_rusage/pidpath), koruma, SIGTERM/SIGKILL
    StartupManager.swift    LaunchAgents/Daemons/BTM taraması, codesign imza analizi, güvenli aç/kapa (launchctl + plist taşıma)
    HardwareDiagnostics.swift sysctl, Metal, system_profiler (GPU/ekran), diskutil -plist (SMART), IOKit pil, sensör durumu
    StorageAnalyzer.swift   Kategoriler (du -sk, eşzamanlı), büyük dosya taraması, volumeInfo
    DiskUsage.swift         /usr/bin/du -sk sarmalayıcısı (hızlı dizin boyutu)
    AppUninstaller.swift    Uygulama listesi, artık planı, Çöp Kutusu'na kaldırma, sistem koruması
    DuplicateFinder.swift   DuplicateFinder: boyut → kısmi/tam SHA-256 (CryptoKit), hard link inode analizi,
                            iptal/ilerleme; DuplicateTrasher: güvenli Çöp Kutusu'na taşıma (S_IFREG)
    SecurityAuditor.swift   FileVault/Firewall/Gatekeeper/SIP salt-okunur denetim
    AuditLog.swift          ~/Library/Logs/MacSuite/audit.jsonl
    MetricsHistory.swift    MetricPoint, MetricsHistoryStore, ChartWindow (1dk…7g)
    MenuBarSummary.swift    MenuBarMetric + MenuBarSummary: menü çubuğu etiketi kompakt biçimlendirme
    ReportBuilder.swift     ReportDocument/DTO'lar, ReportBuilder, ReportExporter (JSON/CSV/HTML)
  MacSuiteApp/
    MacSuiteApp.swift       @main App: WindowGroup(id: "main") 1120×740 + MenuBarExtra (.window) sahnesi
    MenuBarModel.swift      Menü çubuğu için hafif örnekleme (SystemMonitor.sample), 1/2/5 sn, UserDefaults kalıcılığı
    MenuBarPanel.swift      MenuBarLabel (dinamik etiket) + MenuBarPanel (canlı panel, gösterge/aralık ayarları, aç/çıkış)
    AppModel.swift          @MainActor ObservableObject: tüm durum + arka plan görevleri + env ile QA sekmesi
    ContentView.swift       NavigationSplitView + global onay/bilgi alert'leri + sheet'ler
    SidebarView.swift       Sistem / Temizlik / Kayıtlar grupları + rozetler + güvenlik notu
    OverviewView.swift      Canlı dashboard + Charts + sağlık kartı + metrik kartları
    ProcessesView.swift     İşlem tablosu, arama, sıralama, sonlandırma onayı
    StartupView.swift       Başlangıç öğeleri: özet, filtre, arama, switch + onay penceresi
    StorageView.swift       Disk kartı, kategori listesi, büyük dosyalar
    HardwareView.swift      InfoCard ızgarası + sensör durumları
    SecurityView.swift      Denetim listesi + öneriler
    UninstallerView.swift   Uygulama listesi + kaldırma onayı + özet sheet'i
    DuplicatesView.swift     Yinelenenler: klasör seçici, ilerleme/iptal, grup kartları, seçim, onay, özet
    ReportsView.swift        Raporlar: bölüm önizlemesi (Hazır/Atlanır) + JSON/CSV/HTML dışa aktarma (NSSavePanel)
    DashboardView.swift     Temizlik sayfası (kartlar, disk çubuğu, öğe listesi, alt eylem çubuğu)
    HistoryView.swift, CleanSummaryView.swift, Theme.swift (stiller, biçimlendiriciler)
  temizmac/main.swift       CLI: scan / clean / history + filtreler + JSON
Support/Info.plist, AppIcon.icns
scripts/make-app.sh, make-icon.swift
Tests/MacSuiteCoreTests/    TemizCoreTests.swift (8) + SuiteCoreTests.swift (9)
```

## 2. Katmanlar ve Veri Akışı

```text
[SwiftUI Views] ──gözlem──> [AppModel @MainActor] ──Task.detached──> [MacSuiteCore motorları]
                                │  @Published durum                │  SystemMonitor.sample()  (1 sn)
                                │  onay/alert/sheet                │  ProcessManager.sample() (1 sn)
                                ▼                                  │  StorageAnalyzer.scan()  (talep)
[Kullanıcı] ──onay──> Cleaner / AppUninstaller / kill              │  HardwareDiagnostics.report()
                                │                                  │  SecurityAuditor.run()
                                ▼                                  ▼
              Çöp Kutusu'na taşıma (FileManager.trashItem)   AuditLog + HistoryStore + MetricsHistoryStore
```

- **İzleme döngüsü:** `AppModel.startMonitoring()` tek bir `Task.detached(.utility)` içinde `SystemMonitor` + `ProcessManager` örneklerini 1 sn aralıkla çalıştırır; sonuçlar `MainActor.run` ile `AppModel.ingest`e aktarılır. UI donmaz; ağır taramalar (depolama, uygulama boyutları, donanım, güvenlik) ayrı detached görevlerdir.
- **CPU ölçümü:** `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` tick farkları; ilk örnek 0'dır, ikinci örnekten itibaren gerçek yüzde.
- **Süreç CPU %:** `proc_pid_rusage(RUSAGE_INFO_V2)` kullanıcı+sistem zamanı farkı / geçen süre × 100 (tek çekirdek yüzdesi; çok iş parçacıklı süreçler 100'ü aşabilir). Bellek: `ri_phys_footprint` (0 ise `pti_resident_size`).
- **Disk G/Ç hızı:** `IOBlockStorageDriver` "Statistics" sözlüğündeki `Bytes (Read)` / `Bytes (Write)` toplamlarının farkı / dt. **Ağ hızı:** `getifaddrs` ile loopback dışı, UP arayüzlerin `ifi_ibytes` / `ifi_obytes` farkı / dt.
- **Bellek:** `host_statistics64(HOST_VM_INFO64)`; kullanılan ≈ (internal − purgeable) + wired + compressed; önbellek = external + purgeable; swap `vm.swapusage`; baskı `kern.memorystatus_vm_pressure_level` (1 normal, 2 uyarı, 4 kritik; okunamazsa "Bilinmiyor").
- **Sağlık skoru:** yalnızca ölçülebilir kesintiler: disk doluluğu (≥%80 −10, ≥%90 −20, ≥%95 −30), bellek baskısı (uyarı −10, kritik −20), swap ≥1 GB (−5), temizlenebilir alan (≥1 GB −2, ≥5 GB −5), SMART ≠ Verified (−15), pil sağlığı <%80 (−10). Her kesinti gerekçesiyle listelenir.
- **Geçmiş:** son 3600 saniyelik örnek bellekte (`liveHistory`); 60 saniyede bir ortalama `MetricPoint` `~/Library/Application Support/MacSuite/metrics.jsonl` dosyasına eklenir, 7 günden eskiler bellekten atılır. 24 sa / 7 gün pencereleri bu dakikalık kayıtlardan beslenir (uygulama ilk açıldığında pencere zamanla dolar).
- **Temizlik:** `SystemScanner` → `SafetyPolicy.validate` → `Cleaner` (varsayılan `trashItem`); Çöp Kutusu yalnızca `allowPermanentTrash` ile kalıcı silinir; geçmiş `HistoryStore`'a yazılır.
- **Uygulama kaldırma:** `AppUninstaller.installedApps` (meta veriler + 4 eşzamanlı `du -sk`), `plan(for:)` bundle ID ve isim eşleşmeli artıklar, `uninstall(plan:)` yalnızca `/Applications` veya `~/Applications` altındaki `.app` + `~/Library` altındaki artıkları `trashItem` ile taşır; sistem/Apple uygulamaları reddedilir.
- **Depolama:** `StorageAnalyzer.scan` kategorileri 6 eşzamanlı `du -sk` ile ölçer (TCC/izin yoksa "Erişim yok"), ardından kullanıcı klasörlerinde ≥ eşik büyük dosyaları paketlere girmeden/symlink takip etmeden listeler.
- **Menü çubuğu:** `MenuBarExtra` sahnesi `MenuBarLabel`'ı gösterir; etiket `MenuBarModel`'in `@Published snapshot` değerinden `MenuBarSummary.label` ile üretilir (varsayılan `CPU % · RAM %`; seçime göre Ağ/Disk/GPU). `MenuBarModel` ana `AppModel` döngüsünden bağımsız, yalnızca `SystemMonitor.sample()` çağıran hafif bir `Task.detached` döngüsü çalıştırır (varsayılan 2 sn; 1/2/5 sn seçilebilir; süreç listesi taranmaz). Tıklanınca `.menuBarExtraStyle(.window)` paneli açılır: canlı satırlar, sağlık skoru, gösterge onay kutuları, yenileme seçici, "MacSuite'ı Aç" (`openWindow(id: "main")` / mevcut pencereyi öne getirme) ve "Çıkış". Seçimler `UserDefaults` (`menuBar.metrics`, `menuBar.interval`) altında saklanır. Ana pencere kapalıyken de menü çubuğu öğesi uygulamayı ayakta tutar.
- **Başlangıç öğeleri:** `StartupManager.scan` plist'leri (`~/Library/LaunchAgents`, `DisabledLaunchAgents`, `/Library/LaunchAgents`, `/Library/LaunchDaemons`, opsiyonel `/System/Library/...`) okur; program yolları için `codesign -dv` imza/yayıncı bilgisi 6 eşzamanlılıkla paralel hesaplanır (Apple sistem yolları ve `#!` betikler kısayolla); `launchctl list` yüklenme durumunu verir; `sfltool dumpbtm` Giriş/Arka Plan Öğeleri'ni sağlar. `setEnabled` yalnızca kullanıcı ajanlarında çalışır: devre dışı bırakmada `launchctl bootout gui/<uid> <plist>` + dosyayı `DisabledLaunchAgents` klasörüne taşıma, etkinleştirmede geri taşıma + `launchctl bootstrap`. Onay penceresi + audit log (`startup.enable` / `startup.disable`).
- **Geliştirici temizliği:** `SystemScanner.scanCategory(.developer)` `SafetyPolicy.developerCacheRoots(home:)` listesindeki 7 kökü gezer ve yalnızca **doğrudan alt öğeleri** `ScanItem(category: .developer)` olarak döner (Componentler: `.npm/_cacache/content-v2`, `.gradle/caches/modules-2` …). `SafetyPolicy` bu kökleri whitelist'e ekler; köklerin kendisi `allowedRootItself`, komşu klasörler (`.gradle/wrapper`, `.npm/_logs`) `outsideAllowedRoots` ile reddedilir. Temizleme diğer önbellekler gibi Çöp Kutusu'na taşımadır; CLI `--category developer|dev|gelistirici`.
- **Yinelenen dosyalar:** `DuplicateFinder.scan` bir klasörü (paketlere girmeden, symlink'leri atlayarak) tarar; aynı boyutlu ≥2 dosyayı ilk 64 KB SHA-256 ile eler, eşleşenlerde tam SHA-256 (256 KB parçalar, `CryptoKit`) hesaplar. Aynı hash grubunda `lstat` inode (`st_dev:st_ino`) ile hard link kopyaları `isHardLinkCopy` işaretlenir; yalnızca hard linklerden oluşan gruplar listelenmez. Sonuç en eski değiştirilme tarihine göre sıralanır (ilk dosya "Önerilen: sakla"). `DuplicateTrasher` yalnızca `S_IFREG` dosyaları `trashItem` ile taşır; symlink/hard link kopyalarını reddeder. UI `NSOpenPanel` ile klasör seçer; ilerleme `DispatchQueue.main` ile aktarılır; `Task.cancel` tarama döngüsünde `Task.isCancelled` ile gözlenir.
- **Raporlar:** `AppModel.exportReport` anlık `@Published` durumdan `ReportInput` kopyalar; arka plan görevinde eksik donanım (`HardwareDiagnostics.report()`) ve güvenlik (`SecurityAuditor.run()`) verileri tazelenir, `ReportBuilder.build` ile `ReportDocument` üretilir ve `ReportExporter.data(for:format:)` çıktısı seçilen URL'ye atomik yazılır. JSON `ISO8601` + sortedKeys; CSV `Bölüm,Öğe,Değer,Ayrıntı` uzun formatı; HTML tek dosya gömülü CSS (açık/koyu tema) ve tüm dinamik metinler `esc()` ile kaçırılır. Sonuç `audit.jsonl`'a `report.export` olarak yazılır. Depolama/Başlangıç bölümleri yalnızca ilgili tarama yapılmışsa rapora girer ("Atlanır" rozeti).
- **Güvenlik:** komutlar sabit yollarla (`/usr/bin/fdesetup`, `/usr/libexec/ApplicationFirewall/socketfilterfw`, `/usr/sbin/spctl`, `/usr/bin/csrutil`) `Process` argüman dizisiyle çalıştırılır; kabuk kullanılmaz.

## 3. Kalıcı Veriler

| Yol | İçerik |
|---|---|
| `~/Library/Logs/MacSuite/history.jsonl` | Temizlik geçmişi (CleanResult kayıtları) |
| `~/Library/Logs/MacSuite/audit.jsonl` | Denetim kaydı: temizlik dışı işlemler (kaldırma, süreç sonlandırma) |
| `~/Library/Application Support/MacSuite/metrics.jsonl` | Dakikalık dashboard özetleri (CPU, bellek, ağ) |
| `~/Library/Application Support/MacSuite/DisabledLaunchAgents/` | MacSuite ile devre dışı bırakılmış kullanıcı LaunchAgent plist'leri (geri alınabilir) |
| `~/Library/Preferences/com.cagatay.macsuite.plist` | Pencere/split görünümü (SwiftUI) + menü çubuğu seçimleri (`menuBar.metrics`, `menuBar.interval`) |

`~/Library/Logs/MacSuite` klasörü temizlik taramasında **hariç tutulur** (kendi kayıtlarımızı silmeyiz).

## 4. Arayüz Navigasyonu

- **Sistem:** Genel Bakış (`overview`), İşlemler (`processes`), Başlangıç (`startup`), Depolama (`storage`), Donanım (`hardware`), Güvenlik (`security`)
- **Temizlik:** Temizlik (`dashboard`), Önbellek (`cache`), Loglar (`logs`), Geliştirici (`developer`), Çöp Kutusu (`trash`), Uygulamalar (`uninstaller`), Yinelenenler (`duplicates`)
- **Kayıtlar:** Geçmiş (`history`), Raporlar (`reports`)

Window: 1120×740 varsayılan, min 940×600 (içerik), koyu/açık tema sistemle uyumlu. QA için `MACSUITE_SECTION=storage` gibi ortam değişkeni açılış sekmesini seçer; `MACSUITE_DUPLICATES_ROOT=<klasör>` açılışta yinelenen taramasını başlatır; `MACSUITE_EXPORT_REPORT=<dosya>` açılışta raporu dışa aktarır (uzantıya göre JSON/CSV/HTML).

## 4b. UI Tasarım Sistemi (v0.4.0 — “Cosmic Glass”)

- **Dil:** CleanMyMac seviyesinde premium kozmik cam — derin lacivert/grafit gradyan zemin üzerinde birbiriyle uyumlu mint/camgöbeği/mavi/menekşe/pembe aurora ışıltıları, cam paneller, parlayan gradyan ikon karoları, gradyan butonlar, animasyonlu sağlık orbu. Semantik renkler (başarı/uyarı/tehlike/bilgi) yalnızca durumlar için.
- **`BrandPalette` / `Palette` (Theme.swift):** `BrandPalette` canlı tonlar + uyumlu gradyan çiftleri (`brand`, `cool`, `aqua`, `violetBlue`, `royal`, `sunset`, `pinkViolet`, `green`); `Palette` `NSColor(name:dynamicProvider:)` tabanlı açık/koyu token'lar (`canvasTop/Bottom`, `sidebar`, `panel`, `tile`, `hairline`, `accent`, `success`, `warning`, `danger`, `info`, `selection`, `hover`, `primaryButton*`).
- **`AppBackdrop`:** 4 katmanlı RadialGradient aurora (mint sol üst, menekşe sağ üst, pembe/menekşe sağ alt, mavi sol alt) + alt vinyet; yalnızca opaklık “breathe” animasyonu (9 sn, `accessibilityReduceMotion` açıkken statik). Blur/Canvas maliyeti yoktur.
- **Bileşenler:** `glassCard()` (20 pt köşe, `ultraThinMaterial` + beyaz gloss gradyanı + gradyan kenarlık + yumuşak gölge), `IconTile` (gradyan squircle + gloss + iç ışık + renkli glow), `Badge` (capsule, tintli zemin/kenarlık), `StatCard`, `GradientProgressBar` (gradyan dolgu + hafif glow + 0,5 sn animasyon), `PageHeader` (54 pt gradyan ikon + mikro etiket + 30 pt ağır yuvarlatılmış başlık + sağ aksiyonlar), `GradientButtonStyle` (gradyan dolgu + gloss + glow + basma animasyonu).
- **Genel Bakış:** `heroCard` — `HealthOrb` (animasyonlu `AngularGradient` halka, glow, dönen kesikli çember, 48 pt skor) + durum başlığı + etkenler + 2×2 `HeroStatChip` (CPU/Bellek/Disk/Ağ); `chartsCard` — yan yana CPU (mint→cyan) ve bellek (pink→violet) gradyan çizgi/alan grafikleri; 3 sütun gradyan ikonlu metrik kartları; gradyan sıra rozetli işlem listesi.
- **Navigasyon:** özel `SidebarView` — cam sidebar zemini, gradyan ⌘ logosu, `SidebarSection.tileGradient` ile bölüm başına gradyan ikon karosu, seçili satırda cam pill (beyaz gradyan + parlak kenarlık + gölge) ve parlayan ikon.

## 5. Planlanan Modüller (henüz yok)

`StartupManager`, `MemoryAnalyzer` (sızıntı şüphesi/geçmiş), `NetworkMonitor` (uygulama bazlı — yetki gerektirir), `MaintenanceEngine` (DNS cache, Spotlight, APFS snapshot, disk doğrulama), `AutomationEngine` + `NotificationEngine`, `SettingsManager` (TR/EN, basit/gelişmiş görünüm), `MenuBarExtra` göstergeleri, DuplicateFinder (SHA-256 + perceptual hash), Rapor dışa aktarma (JSON/CSV/HTML), Karantina (geri alınabilir silme), Developer Cleanup hedefleri (DerivedData, node_modules, SPM/Gradle…), Treemap/Sunburst.

## 6. Bilinçli Tasarım Kararları

- **Shell kullanılmaz:** tüm dış komutlar sabit executable + argüman dizisiyle çalışır (enjeksiyon yüzeyi yok).
- **Sürekli root yok:** uygulama kullanıcı yetkisiyle çalışır; root süreçler "korumalı" işaretlenir, yetki yükseltme denenmez.
- **`du -sk` optimizasyonu:** büyük dizinlerde FileManager enumerator'ı yerine C `fts(3)` tabanlı `du` kullanılır (Xcode.app 5 sn, Android SDK 5 sn; eşzamanlılıkla toplam süre kısalır).
- **Gizlilik:** hiçbir ağ isteği, telemetri veya üçüncü taraf SDK yoktur.
