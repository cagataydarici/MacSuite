# MacSuite — Mimari

## 1. Paket Yapısı (SwiftPM, sıfır dış bağımlılık)

```text
Package.swift (MacSuite, swift-tools-version 5.9, macOS 13+)
├── MacSuiteCore (kütüphane)          Tüm iş mantığı, UI'dan bağımsız, test edilebilir
├── temizmac (executable CLI)         Mevcut temizlik motorunun komut satırı arayüzü
├── MacSuiteApp (executable, SwiftUI) Native macOS uygulaması (WindowGroup + NSHostingView)
└── MacSuiteCoreTests (test hedefi)   51 test
```

```text
Sources/
  MacSuiteCore/
    Models.swift            CleanCategory, SafetyLevel, ScanItem, ScanReport, ByteFormatter
    Scanner.swift           SystemScanner: Caches/Logs/Trash + Geliştirici önbellekleri taraması, allocated size (du -sk hızlı yolu), ipuçları
    SafetyPolicy.swift      Whitelist (Caches/Logs/Trash + 7 geliştirici önbellek kökü), symlink/kök reddi
    Cleaner.swift           Çöp Kutusu'na taşıma / kalıcı silme / `useQuarantine` ile Karantina'ya taşıma + HistoryStore (~/Library/Logs/MacSuite/history.jsonl)
    Quarantine.swift        QuarantineStore: ~/Library/Application Support/MacSuite/Quarantine/<uuid>/ + .meta.json; taşıma, geri yükleme, kalıcı silme, tümünü boşaltma; symlink reddi
    Treemap.swift           TreemapLayout.squarify: saf geometri, oranlı squarified treemap (UI'dan bağımsız, test edilebilir)
    StartupAnalysis.swift   StartupLoadAnalyzer: etkin ajan/BTM, RunAtLoad/KeepAlive, imza uyarılarından 0–100 yük puanı + gerekçeler
    SystemHistory.swift     SystemSnapshotRecord + SystemHistoryStore (~/Library/Application Support/MacSuite/system-history.jsonl)
    RecommendationEngine.swift RecommendationEngine: gerçek ScanReport/büyük dosya/yinelenen/karantina verisinden öncelikli CleanupRecommendation listesi
    MaintenanceEngine.swift  Salt okunur Spotlight/APFS snapshot denetimleri + yetki gerektiren işlemler için dürüst kartlar; parser'lar test edilebilir
    PrivacyScanner.swift     PrivacyScanner: yalnızca 6 bilinen tarayıcının ~/Library/Caches önbellekleri; çerez/geçmiş/parola erişimi yok
    SmartScanCoordinator.swift SmartScanStage/Progress/Outcome + SmartScanCoordinator: 7 aşamalı, iptal edilebilir gerçek tarama (SystemScanner + StorageAnalyzer)
    SystemMonitor.swift     CPU (host_processor_info), RAM (host_statistics64), swap, baskı,
                            disk G/Ç (IOBlockStorageDriver), ağ (getifaddrs), GPU (Metal), SystemInfo
    HealthScore.swift       HealthCalculator: ölçülebilir kriterlerden şeffaf skor
    ProcessManager.swift    libproc (proc_listallpids/pidinfo/pid_rusage/pidpath), koruma, SIGTERM/SIGKILL
    StartupManager.swift    LaunchAgents/Daemons/BTM taraması, codesign imza analizi, güvenli aç/kapa (launchctl + plist taşıma)
    HardwareDiagnostics.swift sysctl, Metal, system_profiler (GPU/ekran), diskutil -plist (SMART), IOKit pil, sensör durumu
    StorageAnalyzer.swift   Kategoriler (du -sk, eşzamanlı), büyük dosya taraması, volumeInfo
    DiskUsage.swift         /usr/bin/du -sk sarmalayıcısı (hızlı dizin boyutu)
    AppUninstaller.swift    Uygulama listesi, artık planı, Çöp Kutusu'na kaldırma, sistem koruması
    DuplicateFinder.swift   DuplicateFinder: boyut → kısmi/tam SHA-256 (CryptoKit) + dHash benzer fotoğraflar (PerceptualHash, CoreGraphics/ImageIO),
                            hard link inode analizi, çoklu kök, iptal/ilerleme; DuplicateTrasher: Çöp Kutusu / Karantina (S_IFREG)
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
    AppSettings.swift       ObservableObject tercihler (dil, tema, görünüm modu, aralık, menü çubuğu modu, karantina seçenekleri) + L() yardımcısı
    ContentView.swift       NavigationSplitView + sayfa geçiş animasyonu + global onay/bilgi alert'leri + sheet'ler
    SidebarView.swift       Liquid Glass sidebar: Sistem / Temizlik / Kayıtlar grupları, kayan seçim pill'i, rozetler, alt bilgide Ayarlar dişlisi; Basit mod filtresi
    OverviewView.swift      Canlı dashboard + Charts + sağlık kartı + metrik kartları
    ProcessesView.swift     İşlem tablosu, arama, sıralama, sonlandırma onayı
    StartupView.swift       Başlangıç öğeleri: özet, filtre, arama, switch + onay penceresi
    StorageView.swift       Disk kartı, kategori listesi, büyük dosyalar
    HardwareView.swift      InfoCard ızgarası + sensör durumları
    SecurityView.swift      Denetim listesi + öneriler
    UninstallerView.swift   Uygulama listesi + kaldırma onayı + özet sheet'i
    DuplicatesView.swift     Yinelenenler: klasör seçici, ilerleme/iptal, grup kartları, seçim, onay, özet
    ReportsView.swift        Raporlar: bölüm önizlemesi (Hazır/Atlanır) + JSON/CSV/HTML dışa aktarma (NSSavePanel)
    MaintenancePanel (ProcessesView) Sistem İzleyici › Bakım sekmesi
    PrivacyView.swift        Gizlilik: korunan sınır açıklaması, tarayıcı önbellek listesi, onaylı Karantinaya Taşı
    QuarantineView.swift     Karantina: özet kartları, arşiv listesi, Geri Yükle / kalıcı sil (onaylı), tümünü boşalt
    AppSettings.swift       … + ThemeProfile (Noir & Champagne / Pure Graphite)
    Components.swift        StateView (ortak durum bileşeni), SmartScanProgressCard, SmartScanResultStrip, recommendationColors
    SettingsView.swift       Ayarlar: tema, renk profili, görünüm modu, dil, izleme aralığı, menü çubuğu modu, karantina tercihleri, hakkında
    StorageTreemapView.swift StorageTreemapCard: Canvas squarified treemap, hover vurgusu, gradyan karolar, lejant
    DashboardView.swift     Temizlik sayfası (kartlar, disk çubuğu, öğe listesi, alt eylem çubuğu — “Karantinaya Taşı”)
    HistoryView.swift, CleanSummaryView.swift, Theme.swift (stiller, biçimlendiriciler)
  temizmac/main.swift       CLI: scan / clean / history + filtreler + JSON
Support/Info.plist, AppIcon.icns
scripts/make-app.sh (ad-hoc / MACSUITE_SIGN_IDENTITY), make-dmg.sh, notarize.sh (notarytool+stapler), qa-smoke.sh, make-icon.swift; Support/MacSuite.entitlements
Tests/MacSuiteCoreTests/    MacSuiteCoreTests (8) + SuiteCoreTests (9) + StartupManagerTests (5) + MenuBarSummaryTests (3)
                            + DuplicateFinderTests (5) + ReportTests (3) + DeveloperCleanupTests (2) + QuarantineTests (6)
                            + V05CoreTests (10) = 51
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
- **Temizlik:** `SystemScanner` → `SafetyPolicy.validate` → `Cleaner`. CLI varsayılanı `trashItem`'dır; UI `CleanOptions(useQuarantine: true)` ile Çöp Kutusu dışındaki öğeleri Karantina'ya taşır. Çöp Kutusu kategorisi `useQuarantine` seçeneğini yok sayar; yalnızca `allowPermanentTrash` / açık onayla kalıcı silinir. Geçmiş `HistoryStore`'a yazılır.
- **Karantina:** `QuarantineStore.quarantine` her öğeyi `~/Library/Application Support/MacSuite/Quarantine/<uuid>/<ad>` altına taşır ve `.meta.json` (özgün yol, ad, boyut, tarih, kategori, kaynak) yazar; `lstat` ile yalnızca normal dosya/klasör kabul edilir, symlink reddedilir. `restore` öğeyi özgün yoluna taşır (üst klasörü gerekirse oluşturur; hedefte çakışma varsa `destinationExists`), `purge`/`purgeAll` arşiv klasörünü kaldırır. `AppModel` işlemleri `Task.detached` içinde yürütür, `quarantineEntries`'yi tazeler, `audit.jsonl`'a `quarantine.restore` / `quarantine.purge` / `quarantine.purgeAll` yazar. Kalıcı silme öncesi ContentView alert'leri onay ister.
- **Uygulama kaldırma:** `AppUninstaller.installedApps` (meta veriler + 4 eşzamanlı `du -sk`), `plan(for:)` bundle ID ve isim eşleşmeli artıklar, `uninstall(plan:)` yalnızca `/Applications` veya `~/Applications` altındaki `.app` + `~/Library` altındaki artıkları `trashItem` ile taşır; sistem/Apple uygulamaları reddedilir.
- **Depolama:** `StorageAnalyzer.scan(options:progress:isCancelled:)` kategorileri 4’lü gruplar halinde eşzamanlı `du -sk` ile ölçer (TCC/izin yoksa "Erişim yok"), her grup sonunda `StorageScanProgress` bildirir; ardından kullanıcı klasörlerinde ≥ eşik büyük dosyaları paketlere girmeden/symlink takip etmeden listeler. İptalde (`Task.cancel` → `Task.isCancelled`) `nil` döner; `AppModel` eski sonucu korur. `TreemapLayout.squarify` kategori boyutlarını `StorageTreemapCard` Canvas’ında orantılı dikdörtgenlere dönüştürür.
- **Hariç klasörler & tanılama:** `AppSettings.excludedFolders` `UserDefaults` (`settings.excludedFolders`); `AppModel.filteringExcluded` normal tarama ve Akıllı Taraç sonuç raporlarından bu öneklerin altındaki öğeleri çıkarır (dosyalara dokunulmaz). `cleanupSummaryEnabled` kapalıysa `performClean` özet sayfası yerine bilgi bildirimi gösterir; onay diyalogları değişmez. `launchAtLogin` `SMAppService.mainApp` durumundan okunur, hata/onay mesajları dürüstçe gösterilir. Tanılama kartı `NSPasteboard` + `NSWorkspace.open` kullanır.
- **Ayarlar & monitör:** `AppSettings.shared` `UserDefaults` (`settings.*`) anahtarlarını yönetir. Ana izleme döngüsü her turda `settings.sampleInterval` (1/2/5 sn) okur; `Appearance` `preferredColorScheme` ile uygulanır; `menuBarOnly` `NSApp.setActivationPolicy(.accessory/.regular)` çağırır; `viewMode` yalnızca kenar çubuğu görünürlüğünü etkiler; dil `L(tr, en)` ile gezinme/Ayarlar/menü çubuğu/sayfa başlıklarını değiştirir (`ContentView` dil değişiminde içeriği `.id` ile yeniler).
- **Menü çubuğu:** `MenuBarExtra` sahnesi `MenuBarLabel`'ı gösterir; etiket `MenuBarModel`'in `@Published snapshot` değerinden `MenuBarSummary.label` ile üretilir (varsayılan `CPU % · RAM %`; seçime göre Ağ/Disk/GPU). `MenuBarModel` ana `AppModel` döngüsünden bağımsız, yalnızca `SystemMonitor.sample()` çağıran hafif bir `Task.detached` döngüsü çalıştırır (varsayılan 2 sn; 1/2/5 sn seçilebilir; süreç listesi taranmaz). Tıklanınca `.menuBarExtraStyle(.window)` paneli açılır: canlı satırlar, sağlık skoru, gösterge onay kutuları, yenileme seçici, "MacSuite'ı Aç" (`openWindow(id: "main")` / mevcut pencereyi öne getirme) ve "Çıkış". Seçimler `UserDefaults` (`menuBar.metrics`, `menuBar.interval`) altında saklanır. Ana pencere kapalıyken de menü çubuğu öğesi uygulamayı ayakta tutar.
- **Başlangıç öğeleri:** `StartupManager.scan` plist'leri (`~/Library/LaunchAgents`, `DisabledLaunchAgents`, `/Library/LaunchAgents`, `/Library/LaunchDaemons`, opsiyonel `/System/Library/...`) okur; program yolları için `codesign -dv` imza/yayıncı bilgisi 6 eşzamanlılıkla paralel hesaplanır (Apple sistem yolları ve `#!` betikler kısayolla); `launchctl list` yüklenme durumunu verir; `sfltool dumpbtm` Giriş/Arka Plan Öğeleri'ni sağlar. `setEnabled` yalnızca kullanıcı ajanlarında çalışır: devre dışı bırakmada `launchctl bootout gui/<uid> <plist>` + dosyayı `DisabledLaunchAgents` klasörüne taşıma, etkinleştirmede geri taşıma + `launchctl bootstrap`. Onay penceresi + audit log (`startup.enable` / `startup.disable`).
- **Geliştirici temizliği:** `SystemScanner.scanCategory(.developer)` `SafetyPolicy.developerCacheRoots(home:)` listesindeki 7 kökü gezer ve yalnızca **doğrudan alt öğeleri** `ScanItem(category: .developer)` olarak döner (Componentler: `.npm/_cacache/content-v2`, `.gradle/caches/modules-2` …). `SafetyPolicy` bu kökleri whitelist'e ekler; köklerin kendisi `allowedRootItself`, komşu klasörler (`.gradle/wrapper`, `.npm/_logs`) `outsideAllowedRoots` ile reddedilir. Temizleme diğer önbellekler gibi Çöp Kutusu'na taşımadır; CLI `--category developer|dev|gelistirici`.
- **Yinelenen dosyalar:** `DuplicateFinder.scan` bir veya birden fazla kökü (paketlere girmeden, symlink'leri atlayarak) tarar; aynı boyutlu ≥2 dosyayı ilk 64 KB SHA-256 ile eler, eşleşenlerde tam SHA-256 (256 KB parçalar, `CryptoKit`) hesaplar. Aynı hash grubunda `lstat` inode (`st_dev:st_ino`) ile hard link kopyaları `isHardLinkCopy` işaretlenir; yalnızca hard linklerden oluşan gruplar listelenmez. Sonuç en eski değiştirilme tarihine göre sıralanır (ilk dosya "Önerilen: sakla"). Kesin gruplara girmeyen görseller (jpg/jpeg/png/heic/heif/tiff/bmp/gif/webp, ≥ `similarImageMinimumSize`) için `PerceptualHash.dHash` hesaplanır; en eski görsel temsilci olacak şekilde ≤ `similarityThreshold` (10 bit) farkla kümelenir (`DuplicateGroupKind.similar`, `similarGroups`). `DuplicateTrasher.moveToTrash` `S_IFREG` dosyaları `trashItem` ile, `moveToQuarantine` ise `QuarantineStore` ile taşır; symlink/hard link kopyalarını reddeder. UI `duplicateRoots` çoklu kök listesi (`NSOpenPanel` çoklu seçim, çipler, hızlı klasör aç/kapat) yönetir; ilerleme `DispatchQueue.main` ile aktarılır; `Task.cancel` tarama döngüsünde `Task.isCancelled` ile gözlenir. Ayarlar’daki `quarantineDuplicates` tercihi kullanılan taşıyıcıyı belirler.
- **Raporlar:** `AppModel.exportReport` anlık `@Published` durumdan `ReportInput` kopyalar; arka plan görevinde eksik donanım (`HardwareDiagnostics.report()`) ve güvenlik (`SecurityAuditor.run()`) verileri tazelenir, `ReportBuilder.build` ile `ReportDocument` üretilir ve `ReportExporter.data(for:format:)` çıktısı seçilen URL'ye atomik yazılır. JSON `ISO8601` + sortedKeys; CSV `Bölüm,Öğe,Değer,Ayrıntı` uzun formatı; HTML tek dosya gömülü CSS (açık/koyu tema) ve tüm dinamik metinler `esc()` ile kaçırılır. Sonuç `audit.jsonl`'a `report.export` olarak yazılır. Depolama/Başlangıç bölümleri yalnızca ilgili tarama yapılmışsa rapora girer ("Atlanır" rozeti).
- **Uygulama kaldırma (Karantina):** `AppUninstaller.uninstallToQuarantine(plan:)` `uninstall` ile aynı doğrulamayı (`validatedAppURL`, `/Applications` veya `~/Applications`, sistem koruması, `~/Library` önek + symlink kontrolü) paylaşır; her öğeyi `QuarantineStore.quarantine` ile `category: "Uygulama"`, `source: "uninstaller"` olarak arşivler. Ayarlar’daki `quarantineUninstalls` tercihi belirler; audit kaydı detail’ine “→ Karantina” eklenir.
- **Başlangıç yükü:** `StartupLoadAnalyzer.analyze` yalnızca `StartupScanResult` üzerinden hesaplar: etkin ajan >12 (−25) / >6 (−12), etkin BTM >8 (−15) / >3 (−6), RunAtLoad >8 (−10) / >3 (−4), KeepAlive >3 (−8) / >0 (−3), eksik program, imzasız, yayıncı bilinmeyen kesintileri; puan 0–100, seviye ≥80 düşük / ≥55 orta / altı yüksek. Sonuç kartında gerçek açılış süresinin ölçülemediği açıkça yazılır. BTM satırlarındaki düğme `x-apple.systempreferences:com.apple.LoginItems-Settings.extension` adresini açar. `StartupManager.runProcessText` isteğe bağlı zaman aşımıyla çalışır (`sfltool dumpbtm` 8 sn, `codesign` 5 sn, `launchctl list` 4 sn / değiştirme 6 sn); süre dolarsa süreç önce SIGTERM, gerekirse SIGKILL ile sonlandırılır, çıktı yok sayılır (BTM bölümü boş kalır, diğer öğeler yine listelenir).
- **Sistem geçmişi:** `AppModel.ingest` ilk örnekte ve sonrasında 120 sn aralıkla `SystemSnapshotRecord` üretir (sağlık, CPU, bellek, disk, swap, işlem sayısı, en yoğun işlem, donanım/macOS/SMART/pil); bellekte son 600 kaydı tutar, diske `historyWriteQueue` üzerinden `SystemHistoryStore.append` ile yazar. `start()` son 7 günü yükler. `HistoryView` “Sistem Geçmişi” sekmesi Charts (CPU, bellek GB) + donanım çipleri + en yeni 40 kayıt gösterir.
- **Gizlilik:** `PrivacyScanner.scan` 6 sabit tarayıcı önbellek yolunu (`~/Library/Caches/Google/Chrome`, `Microsoft Edge`, `BraveSoftware`, `Arc`, `Firefox`, `com.apple.Safari`) ölçer; `contentsOfDirectory` başarısızsa erişim yok döner. Karantinaya taşıma `SafetyPolicy.validate` (Caches whitelist) + `QuarantineStore.quarantine(category: "Gizlilik", source: "privacy")` ile onay sonrası çalışır, audit `privacy.quarantine`. Çerez/geçmiş/parola/token dosyalarına hiçbir kod yolu erişmez.
- **Sistem İzleyici:** `ProcessesView` içinde `MonitorTab` (Süreçler / Bellek); `MemoryMonitorPanel` `model.snapshot` + `liveHistory` + `processes` verisini kullanır; sahte RAM temizliği yoktur.
- **Güvenlik:** komutlar sabit yollarla (`/usr/bin/fdesetup`, `/usr/libexec/ApplicationFirewall/socketfilterfw`, `/usr/sbin/spctl`, `/usr/bin/csrutil`) `Process` argüman dizisiyle çalıştırılır; kabuk kullanılmaz.

## 3. Kalıcı Veriler

| Yol | İçerik |
|---|---|
| `~/Library/Logs/MacSuite/history.jsonl` | Temizlik geçmişi (CleanResult kayıtları) |
| `~/Library/Logs/MacSuite/audit.jsonl` | Denetim kaydı: temizlik dışı işlemler (kaldırma, süreç sonlandırma, başlangıç, yinelenen taşıma, karantina geri yükleme/kalıcı silme, rapor dışa aktarma) |
| `~/Library/Application Support/MacSuite/metrics.jsonl` | Dakikalık dashboard özetleri (CPU, bellek, ağ) |
| `~/Library/Application Support/MacSuite/system-history.jsonl` | Sistem durumu anlık görüntüleri (sağlık, CPU, bellek, disk, swap, işlem, donanım özeti); ilk örnek + 2 dakikalık aralıklar, 7 gün |
| `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` | Karantinadaki öğe + `.meta.json` (özgün yol, ad, boyut, tarih, kategori, kaynak); Cleaner (UI), isteğe bağlı Yinelenenler/Uygulamalar; kalıcı silinene kadar diskte yer kaplar |
| `~/Library/Application Support/MacSuite/DisabledLaunchAgents/` | MacSuite ile devre dışı bırakılmış kullanıcı LaunchAgent plist'leri (geri alınabilir) |
| `~/Library/Preferences/com.cagatay.macsuite.plist` | Pencere/split görünümü (SwiftUI) + menü çubuğu seçimleri (`menuBar.metrics`, `menuBar.interval`) |

`~/Library/Logs/MacSuite` klasörü temizlik taramasında **hariç tutulur** (kendi kayıtlarımızı silmeyiz).

## 4. Arayüz Navigasyonu

- **Sistem:** Genel Bakış (`overview`), İşlemler (`processes`), Başlangıç (`startup`), Depolama (`storage`), Donanım (`hardware`), Güvenlik (`security`)
- **Temizlik:** Temizlik (`dashboard`), Önbellek (`cache`), Loglar (`logs`), Geliştirici (`developer`), Çöp Kutusu (`trash`), Karantina (`quarantine`), Uygulamalar (`uninstaller`), Yinelenenler (`duplicates`)
- **Kayıtlar:** Geçmiş (`history` — Temizlik / Sistem Geçmişi sekmeleri), Raporlar (`reports`)
- **Ayarlar (`settings`):** Kenar çubuğunda satır değil; alt bilgideki dişli simgesiyle açılır. `viewMode == .simple` iken İşlemler, Başlangıç, Depolama, Donanım, Güvenlik kenar çubuğundan gizlenir.

Window: 1120×740 varsayılan, min 940×600 (içerik), koyu/açık tema Ayarlar’dan Sistem/Açık/Koyu seçilebilir. QA için `MACSUITE_SECTION=storage` gibi ortam değişkeni açılış sekmesini seçer; `MACSUITE_DUPLICATES_ROOT=<klasör>` açılışta yinelenen taramasını başlatır; `MACSUITE_EXPORT_REPORT=<dosya>` açılışta raporu dışa aktarır (uzantıya göre JSON/CSV/HTML); `MACSUITE_HISTORY_TAB=system` Geçmiş sayfasını Sistem Geçmişi sekmesinde açar.

## 4a. Performans İlkeleri (v0.12.0)
- `ThemeToneSpecs`: profil başına tek `ThemeToneSpec`; `BrandPalette` erişimleri yeni `Color` üretmez.
- `AppBackdrop`: blur/Canvas yok, **tamamen statik** gradyan katmanları (cam panellerin kare başına yeniden kompozitlenmesini önler). `HealthOrb` kesikli çemberi statik; animasyonlar yalnızca etkileşim/`GradientProgressBar` değer değişiminde.
- Canlı göstergeler GPU-dostu: 30 fps `TimelineView` yok; `LivePulseDot` tek `withAnimation`; `HealthOrb` Canvas `rendersAsynchronously`.
- `ProcessManager`: PATH_MAX tamponu döngü dışında tekrar kullanılır; kullanıcı adları `uid` önbelleğinde; `SystemMonitor` GPU adı `lazy` önbellekte.
- `StorageTreemap`: squarify yerleşimi hover sırasında değil, boyut değişiminde hesaplanır (hover yalnızca `contains` testi).
- Ağır işler (tarama, depolama, akıllı tarama, yedek zamanlayıcı) dağınık `Task.detached` / kuyruklarda; ana iş parçacığı yalnızca `@Published` güncellemesi yapar.

## 4b. UI Tasarım Sistemi (v0.5.1 — “Liquid Glass · Noir & Champagne”)

- **Dil:** iOS 26 Liquid Glass estetiğinin macOS SwiftUI karşılığı; **asil, düşük doygunluklu** renk paleti: gece/grafit zemin, füme cam, şampanya altını vurgu ve mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz). Rengârenk değil; semantik renkler (adaçayı başarı, şampanya uyarı, füme lal tehlike, füme mavi bilgi) yalnızca durumlar için.
- **`BrandPalette` / `Palette` (Theme.swift):** `BrandPalette` artık **profil-duyarlı hesaplanan** tonlardır (`ThemeToneSpec`): `AppSettings.shared.themeProfile.toneSpec` üzerinden okunur. **Noir & Champagne**: `silver`, `steel`, `slate`, `sapphire`, `plum`, `rose`, `sage`, `jade`, `champagne`, `bronze`, `garnet`, `graphite` + metalik gradyanlar (`brand`/`sunset` şampanya→bronz, `cool` çelik→arduvaz, `quartz` gümüş→çelik, `obsidian` grafit, `violetBlue` erik→safir, `green` adaçayı→yeşim, `pinkViolet` gül→erik, `iris`, `lagoon`). **Pure Graphite**: aynı isimler grafit/çelik/gümüş tonlarına ve nötr gradyanlara eşlenir; yalnızca `champagne`/`bronze` (vurgu) korunur. `Palette` `NSColor(name:dynamicProvider:)` ile koyu gece/grafit, açık sıcak inci; `accent` = şampanya altını. Profil değişince `ContentView` içeriği `.id("\(language)-\(themeProfile)")` ile yeniden kurulur; Ayarlar›Görünüm’de **Renk Profili** seçilir (`settings.themeProfile`), QA için `MACSUITE_THEME_PROFILE=graphite|noir`.
- **`AppBackdrop`:** 4 sakin RadialGradient ışıltısı (füme çelik sol üst, şampanya sağ üst, füme erik sağ alt, gece safiri sol alt) + üst ince cam parıltısı + alt vinyet; düşük opaklıkta 15 sn’lik “breathe” (`accessibilityReduceMotion` açıkken statik). Blur/Canvas maliyeti yoktur.
- **Bileşenler:** `glassCard(cornerRadius:tint:)` (ultraThinMaterial + renkli iç ışık + beyaz gloss + üst speküler + üç duraklı gradyan kenarlık + siyah/tint çift gölge), `IconTile` (gradyan squircle + radyal gloss + çift kenarlık + renkli glow + gölge), `Badge` (cam kapsül: tint zemin + üst gloss + gradyan kenarlık + hafif glow), `StatCard` (hover’da 1.012 ölçek + tint glow), `GradientProgressBar` (gloss kaplamalı gradyan + glow, yay animasyonu), `PageHeader` (56 pt ikon + ışıklı noktalı mikro etiket + 31 pt ağır yuvarlatılmış başlık), `GradientButtonStyle` (gloss + gradyan kenarlık + glow + yaylı basma), `GlassButtonStyle` (`.glass`: materyal + speküler kenarlık; ikincil aksiyonlar).
- **Navigasyon & geçişler:** `SidebarView` cam zemin + ince şampanya/çelik ışıltısı + dikey gradyan kenar çizgisi; seçili satır `matchedGeometryEffect` ile kayan **şampanya altını** cam pill; ikonlar ağırlıklı grafit/çelik + şampanya, yalnızca Güvenlik (adaçayı), Karantina (füme teal), Çöp Kutusu (lal/gül) düşük doygun aksanlar; 16 bölüm 740 pt’ye sığar (24 pt ikon, 30 pt satır); alt bilgide Ayarlar dişlisi. `ContentView` sayfa değişiminde opaklık + hafif ölçek (0,28 sn) geçişi uygular. `MenuBarPanel` aynı gece/şampanya zemininde cam istatistik kartı ve metalik çipler kullanır.
- **Sayfalar (v0.6.0 — Command Center):** Genel Bakış: `QuickActionTile` şeridi → `HealthOrb` (72 tikli Canvas halkası, yay ucu noktası, cam iç disk) + ceza rozetli etken satırları + `HeroStatChip` (sparkline/ilerleme) → grafik kartı (`GlassSegmentedControl`, ortalama/tepe rozetleri, kesikli ortalama çizgisi, 4’lü canlı şerit) → zengin metrik kartları (etiketli çekirdek barları, 3’lü cam metrik çipleri, ağ sparkline’ı) → sütun başlıklı, hover’lı `TopProcessRow` listesi. Temizlik: Temizlik Özeti kahramanı (büyük boyut, disk doluluk halkası, kategori kırılımı), 4’lü `CleanCategory` karosu, kategori sayfalarında hero. Kenar çubuğu: sürüm kapsülü, gradyan bölüm çizgileri, canlı CPU/RAM mini barlı alt bilgi. Depolama: `StorageTreemapCard` Canvas + ilerleme/İptal kartı; Yinelenenler: 2×2 özet + SHA-256/dHash bölümleri; Geçmiş: `GlassSegmentedControl` sekmeleri; Ayarlar: cam bölüm kartları.
- **Tema bileşenleri:** `SparklineView` (Canvas/Path dolgulu mini çizgi, son nokta ışığı), `GlassSegmentedControl<Value>` (ultraThinMaterial kapsül içinde `matchedGeometryEffect` ile kayan seçim pill’i).

## 5. Planlanan Modüller (henüz yok)

`MemoryAnalyzer` (sızıntı şüphesi/geçmiş), `NetworkMonitor` (uygulama bazlı — yetki gerektirir), `MaintenanceEngine` (DNS cache, Spotlight, APFS snapshot, disk doğrulama), `AutomationEngine` + `NotificationEngine`, İngilizce içerik çevirisinin tamamlanması, Security Auditor genişletmeleri (güncelleme durumu, imzasız uygulamalar, TCC izin özeti), Developer Cleanup ek hedefleri (node_modules, SPM/CocoaPods, eski build çıktıları), Sunburst/klasör ağacı, Duplicate Finder küçük resim önizlemesi, Raporlara karantina/sistem geçmişi bölümleri.

## 6. Bilinçli Tasarım Kararları

- **Shell kullanılmaz:** tüm dış komutlar sabit executable + argüman dizisiyle çalışır (enjeksiyon yüzeyi yok).
- **Sürekli root yok:** uygulama kullanıcı yetkisiyle çalışır; root süreçler "korumalı" işaretlenir, yetki yükseltme denenmez.
- **`du -sk` optimizasyonu:** büyük dizinlerde FileManager enumerator'ı yerine C `fts(3)` tabanlı `du` kullanılır (Xcode.app 5 sn, Android SDK 5 sn; eşzamanlılıkla toplam süre kısalır).
- **Gizlilik:** hiçbir ağ isteği, telemetri veya üçüncü taraf SDK yoktur.
