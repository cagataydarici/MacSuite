# MacSuite — Test ve Kalite Güvencesi

## 1. Otomatik Testler

Komut: `swift test` · Son çalıştırma: 30.12.2026 · **41 test, 0 hata** (~5 sn, x86_64 macOS 15.7.5)

### Temizlik motoru (`TemizCoreTests` → `MacSuiteCoreTests`, 8 test)
| Test | Doğruladığı |
|---|---|
| `testByteFormatter` | İnsan okunur boyut biçimlendirme |
| `testScannerFindsCachesLogsAndTrash` | Caches/Logs/Trash taraması; kendi `Logs/MacSuite` klasörünü hariç tutma; boyut sıralaması |
| `testScanOptionsFilterBySizeNameCategoryAndAge` | Boyut, ad, kategori, yaş filtreleri |
| `testSafetyPolicyAllowsOnlyInsideAllowedRoots` | Whitelist; kök klasörlerin kendisi, ana dizin, `/`, olmayan öğe reddi |
| `testSafetyPolicyRejectsSymbolicLinks` | Sembolik bağlantı reddi |
| `testCleanerMovesToTrashWithInjectedMover` | Çöp Kutusu'na taşıma + geçmiş kaydı (enjekte taşıyıcı) |
| `testCleanerTrashRequiresPermanentFlag` | Çöp Kutusu'nun `--permanent` olmadan silinmemesi |
| `testCleanerRejectsForgedItemOutsideAllowedRoots` | Sahte `ScanItem` ile whitelist dışı silme denemesinin reddi |

### Yeni modüller (`SuiteCoreTests`, 9 test)
| Test | Doğruladığı |
|---|---|
| `testSystemMonitorProducesRealMetrics` | Gerçek CPU/RAM/disk/ağ örnekleri; per-core sayısı = mantıksal çekirdek; GPU kullanımı nil |
| `testHardwareDiagnosticsReport` | Donanım raporu; 4 sensör kaydı ve hepsi dürüstçe desteklenmiyor; SMART dolu |
| `testHealthScorePerfectAndWorstCase` | Sağlık skoru: sağlıklı sistemde 100; kötü senaryoda 15 ve 6 gerekçe (disk, baskı, swap, junk, SMART, pil) |
| `testProcessManagerFindsOwnProcessAndProtections` | Kendi sürecini bulma, bellek > 0, koruma kuralları, korumalı sonlandırma reddi |
| `testStorageAnalyzerCategoriesAndLargeFiles` | Kategori boyutları, erişilebilirlik, büyük dosya bulma, Applications opsiyonu |
| `testAppUninstallerPlanAndUninstallWithInjectedTrash` | Uygulama listesi, bundle ID/isim artık planı, enjekte taşıyıcı ile kaldırma, sistem uygulaması reddi |
| `testSecurityAuditorReturnsChecks` | 4 güvenlik kontrolü (FileVault, Firewall, Gatekeeper, SIP) |
| `testMetricsHistoryStoreAndChartWindow` | JSONL kalıcılığı, 1 saat filtresi, 1 dk / 24 sa pencere seçimi |
| `testAuditLogAppendAndLoad` | Audit log ekleme/okuma |

### StartupManager (`StartupManagerTests`, 5 test)
| Test | Doğruladığı |
|---|---|
| `testScanFindsUserAgentsAndDisabledCopies` | Etkin + devre dışı kullanıcı ajanlarının taranması; RunAtLoad/KeepAlive; eksik program riski; Apple ikilisi `/bin/sleep` için yayıncı |
| `testSetEnabledMovesPlistAndCallsLaunchctl` | Devre dışı bırakma (bootout + `DisabledLaunchAgents`'a taşıma), yeniden etkinleştirme (bootstrap + geri taşıma), yönetilemeyen öğede hata |
| `testScanDetectsUnsignedBinary` | `#!` betik hızlı yoluyla imzasız tespiti |
| `testLaunchctlListParser` | `launchctl list` çıktısından etiket kümesi |
| `testBTMParserFiltersLegacyAndDeveloperRecords` | `sfltool dumpbtm` ayrıştırma; legacy/developer kayıtlarını eleme; app kaydını Giriş/Arka Plan öğesi olarak alma |

### Menü Çubuğu Özeti (`MenuBarSummaryTests`, 3 test)
| Test | Doğruladığı |
|---|---|
| `testLabelFormatsCpuAndMemory` | `CPU 42% · RAM 50%` biçimi |
| `testLabelFormatsNetworkDiskAndGPU` | `↓ 1.5M/s ↑ 512K/s · Disk 10G · GPU —` biçimi (GPU'da sahte değer yok) |
| `testLabelEmptyAndCompactFormatters` | Boş seçim → boş etiket; kompakt K/M/G birim yuvarlamaları |

### Duplicate Finder (`DuplicateFinderTests`, 5 test)
| Test | Doğruladığı |
|---|---|
| `testFindsExactDuplicatesDifferentNamesAndSkipsSizeMismatch` | Farklı adlı aynı içerik eşleşmesi; aynı boyut farklı içerik eşleşmemesi; eşik altı ve symlink atlama |
| `testDetectsHardLinksAndDoesNotCountThemAsReclaimableCopies` | Aynı inode'un hard link kopyası işaretlenmesi; kazanılabilir alana yazılmaması; `DuplicateTrasher`'ın hard link kopyasını reddetmesi |
| `testHardLinkOnlyGroupIsNotListed` | Yalnızca hard linklerden oluşan grubun listelenmemesi |
| `testCancellationReturnsEmptyCancelledResult` | İptalde `isCancelled = true`, boş gruplar |
| `testTrasherRejectsSymlinkAndMissingFiles` | Symlink ve olmayan dosyanın reddi; taşınan bayt 0 |

### Raporlar (`ReportTests`, 3 test)
| Test | Doğruladığı |
|---|---|
| `testReportBuilderAndJSONRoundTrip` | Rapor derleme (sağlık, metrikler, donanım, güvenlik, depolama, başlangıç, süreç sıralaması, geçmiş, denetim) + JSON encode/decode bütünlüğü |
| `testCSVExportSectionsAndEscaping` | CSV başlığı ve bölüm satırları; virgül/tırnak içeren alanların RFC 4180 kaçışı |
| `testHTMLExportEscapesUntrustedText` | Tek dosya HTML bölümleri; `<script>` gibi dinamik metinlerin kaçırılması; footer gizlilik notu |

### Geliştirici Temizliği (`DeveloperCleanupTests`, 2 test)
| Test | Doğruladığı |
|---|---|
| `testDeveloperScanUsesWhitelistedCacheRootsOnly` | Yalnızca 7 beyaz liste kökünün alt öğeleri taranır (`.gradle/caches/modules-2`, `App-abc`, `content-v2`, `com`); komşu klasörler (`wrapper`, `_logs`) taranmaz; politika alt öğeye izin verir, kökü ve komşuyu reddeder |
| `testCleanerMovesDeveloperCacheToInjectedTrashAndLogs` | Enjekte Çöp Kutusu ile geliştirici öğesi taşınır; `CleanResult.category == .developer`; geçmiş kaydı `developer` kategorisiyle yazılır |

### Karantina (`QuarantineTests`, 6 test)
| Test | Doğruladığı |
|---|---|
| `testQuarantineMovesItemAndWritesMetadata` | Dosya arşive taşınır, özgün yolu boşalır; `.meta.json` (özgün yol, ad, boyut, kategori, kaynak) ve `totalBytes` doğru |
| `testQuarantineAcceptsDirectoriesAndRejectsSymlinks` | Klasör kabul edilir (içeriğiyle taşınır); sembolik bağlantı reddedilir ve yerinde kalır |
| `testRestoreReturnsItemAndRejectsExistingDestination` | Geri yükleme öğeyi özgün yoluna içeriğiyle döndürür; hedefte çakışma varsa `destinationExists` ile reddedilir, iki dosya da korunur; olmayan kayıt `entryNotFound` |
| `testPurgeAndPurgeAllRemoveArchiveEntries` | Tek öğe kalıcı silme arşiv klasörünü ve kaydı kaldırır; `purgeAll` kalan öğeleri siler, bayt toplamını döndürür; olmayan kayıt `entryNotFound` |
| `testCleanerWithQuarantineOptionMovesAndRecordsHistory` | `CleanOptions(useQuarantine: true)` ile `Cleaner` öğeyi karantinaya taşır (`status == .quarantined`, `source == "cleaner"`), geçmişe `.quarantined` kaydı yazar; `QuarantineStore.restore` öğeyi geri getirir |
| `testTrashCategoryIgnoresQuarantineOption` | Çöp Kutusu öğesi `useQuarantine: true` olsa bile izinsiz atlanır, `allowPermanentTrash: true` ile kalıcı silinir ve karantinaya alınmaz |

Testler gerçek kullanıcı Çöp Kutusu'na dokunmaz (enjekte `fakeTrash` taşıyıcıları kullanılır), gerçek `launchctl` çağrısı yapmaz (enjekte runner), gerçek karantina klasörüne yazmaz (geçici `home` ile `QuarantineStore(home:)`) ve geçici dizinlerde çalışır.

## 2. Manuel QA (gerçek çalışan uygulama, ekran görüntüleriyle doğrulandı)

| Sayfa | Doğrulanan |
|---|---|
| Genel Bakış | Canlı veriler (CPU %, 8 çekirdek barı, 31–36 GB bellek, 5,8 GB swap, disk 213/223 GB, ağ hızları, AMD Radeon RX 480), Charts grafikleri (CPU %, bellek GB), sağlık skoru 65 "Dikkat" + 2 gerekçe, en yoğun işlemler |
| İşlemler | 731 gerçek süreç; CPU'ya göre sıralama (node %95,8, MacSuiteApp %59 korumalı), arama/sıralama kontrolleri, Sonlandır/Zorla düğmeleri, korumalı süreçlerde kalkan simgesi |
| Geliştirici | `MACSUITE_SECTION=developer` ile gerçek tarama: **7.6 GB / 20 öğe** (npm `content-v2` 3.0 GB, Gradle `9.3.1` 2.5 GB, pub `hosted` 1.2 GB, Gradle `modules-2` 892 MB, `index-v5` 29 MB…); CLI `.build/debug/temizmac scan --category developer` aynı sonucu doğruladı; ekran görüntüsü alındı (kenar çubuğunda “Geliştirici 7.6 GB” rozeti, 15 satır 740 pt'ye sığdı) |
| Karantina (v0.4.2) | Boş durum ekranı (arşiv simgesi + açıklama) doğrulandı. CLI `clean --category cache --match MacSuiteQA --quarantine --yes` ile 2 sahte önbellek öğesi (MacSuiteQA-Demo 2.9 MB, MacSuiteQA-Demo2 1.7 MB) gerçek karantinaya taşındı; dolu sayfa ekran görüntüsü: 3 özet kartı (4.6 MB / 2 öğe / en eski kayıt), arşiv listesi (kategori rozeti, özgün yol, tarih · Temizlik, boyut), “Geri Yükle” ve çöp simgesi, “Tümünü Kalıcı Sil”; kenar çubuğunda “Karantina 4.6 MB” rozeti ve 16 bölümün tamamı 740 pt'ye sığdı. QA öğeleri ve geçmiş kayıtları sonrasında temizlendi |
| Arayüz (v0.4.0–v0.4.2) | Genel Bakış (animasyonlu sağlık orbu, 2×2 hızlı çipler, gradyan grafikler, gradyan metrik kartlar), Temizlik (başlık gradyanı, “Karantinaya Taşı” butonu, güncellenmiş alt bilgi), Karantina, İşlemler, Donanım, Raporlar, Depolama, Başlangıç sayfaları ekran görüntüleriyle doğrulandı: kozmik gradyan zemin + aurora ışıltıları, cam paneller, parlayan gradyan ikon karoları, gradyan butonlar, bölüm başına gradyan ikonlu cam sidebar; paketlenmiş `dist/MacSuite.app` v0.4.2 (build 11) |
| Raporlar | Raporlar sayfası: 10 bölüm önizlemesi (Sistem, Anlık Metrikler, Sistem Sağlığı, Donanım, Güvenlik, Depolama, Başlangıç, En Yoğun İşlemler, Temizlik Geçmişi, Denetim Kaydı) ve Hazır/Atlanır rozetleri doğrulandı. `MACSUITE_EXPORT_REPORT=qa-report.html` ile uçtan uca dışa aktarma: 5.733 baytlık geçerli HTML (`<!DOCTYPE html>`, başlık, gömülü CSS) üretildi; `audit.jsonl`'da `report.export` kaydı `success: true`, `bytes: 5733` |
| Yinelenenler | QA klasörüyle (`MACSUITE_SECTION=duplicates MACSUITE_DUPLICATES_ROOT=…`): 9 dosya tarandı, 2 grup; `rapor-hardlink.bin` grubu 4 dosya (2 normal kopya + 1 hard link, 2 fazla kopya, 4.0 MB), `foto.jpg` 2 dosya (1 fazla kopya, 1.2 MB); toplam 3 fazla kopya · 5.2 MB üst sınır; hard link rozeti, "Önerilen: sakla", seçim çubuğu ve özet kartları doğrulandı |
| Menü çubuğu | `MenuBarExtra` etiketi gerçek uygulamada doğrulandı: `CPU 70% · RAM 59%` (release) ve `CPU 72% · RAM 75%` (debug); tıklanınca panel açıldı (başlık "MacSuite", "Sağlık 65"); 1/2/5 sn aralık ve gösterge seçimleri `UserDefaults`'a yazılır; etiket ilk örnekten sonra canlı güncellenir |
| Başlangıç | 14/14 kullanıcı ajanı, 14 yönetilebilir, 10 uyarı; GitHub Actions runner betikleri (imzasız), Hermes gateway, Google Updater (Developer ID: Google LLC) satırları; kategori filtresi, arama, Apple sistem anahtarı, switch'ler; `launchctl bootout/bootstrap` + plist taşıma mantığı birim testlerinde doğrulandı |
| Depolama | Disk 213/223 GB, 19 kategori (Android SDK 14 GB, Simülatör 7,8 GB, Gradle 3,3 GB, npm 3,0 GB, Chrome 1,8 GB, İndirilenler 1,5 GB…), büyük dosya kartı |
| Donanım | iMac20,2, macOS 15.7.5 (24G624), i7-7700 4/8, 48 GB RAM, Radeon RX 480 8 GB Metal 2, disk1 SMART Verified/SSD/SATA, pil yok, 2× QG271 ekran, sensörler desteklenmiyor |
| Güvenlik | FileVault kapalı (Dikkat), Firewall kapalı (Dikkat), Gatekeeper açık (Uygun), SIP özel yapılandırma (Bilinmiyor) — 2 uyarı |
| Uygulamalar | 70 uygulama, gerçek boyutlar (Android Studio 3,3 GB, DataGrip 2,5 GB, Chrome 1,5 GB, VS Code 1,4 GB…), Kaldır… düğmeleri, sistem uygulamaları gizli |
| Temizlik (önceki sürümden) | Önbellek/Log/Çöp Kutusu listeleri, seçim, temizleme özeti, geçmiş |

## 3. Henüz Otomatik Test Edilmeyenler / Bilinen Boşluklar
- UI tıklama akışları (onay alert'leri, sheet'ler, kaldırma sonrası liste güncelleme) için XCUITest yok; çekirdek mantıklar birim testleriyle kapsanmıştır.
- Apple Silicon, harici disk, APFS snapshot, TCC reddi senaryoları test edilmedi.
- Yüksek sistem yükünde (load avg > 50) Depolama/Uygulamalar taraması 10–25 sn sürebilir; performans testi otomatik değildir.
- Arayüz testleri yalnızca Türkçe ve koyu temada yapıldı; açık tema görsel doğrulaması yapılmadı.

## 4. Testleri Çalıştırma
```bash
swift test
swift test --filter SuiteCoreTests
swift test --filter MacSuiteCoreTests
```
