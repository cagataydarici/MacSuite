# MacSuite — Test ve Kalite Güvencesi

## 1. Otomatik Testler

Komut: `swift test` · Son çalıştırma: 30.12.2026 · **60 test, 0 hata** (~6 sn, x86_64 macOS 15.7.5)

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

### v0.5.0 modülleri (`V05CoreTests`, 10 test)
| Test | Doğruladığı |
|---|---|
| `testTreemapLayoutIsProportionalAndContained` | 4 öğeli squarified treemap: sınırlar içinde kalma, boşluksuz toplam alan, her karonun alan oranı = değer oranı, ilk karo en büyük öğe sol üstte |
| `testTreemapLayoutHandlesDegenerateInput` | Boş liste, sıfır dikdörtgen ve negatif değer → boş sonuç |
| `testStorageScanReportsProgressAndCompletes` | Geçici home’da `Library/Caches` 8192 bayt ölçülür; ilerleme “Hazırlanıyor” ile başlar, “Büyük dosyalar taranıyor” içerir, “Tamamlandı” ile `completed == total` biter |
| `testStorageScanHonorsCancellation` | `isCancelled = true` → tarama `nil` döner |
| `testPerceptualHashGroupsSimilarPhotosAndSkipsDistinct` | Yatay gradyan + hafif gürültülü kopyası dHash’te ≤ 10 bit; dama desenli görsel > 10 bit; tarama `similarGroups` 1 grup (2 dosya, `kind == .similar`), ayrık görsel dışarıda; SHA-256 grubu boş |
| `testDuplicateScanAcrossMultipleRoots` | İki kökte aynı içerikli dosyalar tek grupta; `roots.count == 2`; kazanılabilir alan tahsis edilen blokla uyumlu |
| `testDuplicateTrasherMovesToQuarantineAndRejectsHardLinks` | Hard link kopyası reddedilir; normal dosya `QuarantineStore`’a taşınır (`category == "Yinelenen Dosya"`, `source == "duplicates"`); bayt ve kayıt doğru |
| `testUninstallerQuarantineMovesAppAndLeftovers` | `.app` + artık dosya karantinaya taşınır (`category == "Uygulama"`), `restore` uygulamayı geri getirir; `isSystem` uygulama `protectedSystemApp` ile reddedilir |
| `testStartupLoadAnalyzerScoresCleanAndHeavyConfigurations` | Temiz yapılandırma 100/Düşük/etkensiz; 14 etkin ajan + 5 BTM + RunAtLoad/KeepAlive + imza uyarıları → tam 35/Yüksek, ceza toplamı 65, devre dışı ajanlar hesaba katılmaz |
| `testSystemHistoryStoreRoundTripFilterAndLimit` | 3 anlık görüntü JSONL round-trip, sıralama, `since` filtresi, `limit`, `latest`, bellek/disk oranları |

### Akıllı Taraç & Öneriler (`SmartScanTests`, 4 test)
| Test | Doğruladığı |
|---|---|
| `testRecommendationsComeFromRealScanDataAndAreSortedByImpact` | Öneriler gerçek `ScanReport` + büyük dosyadan üretilir; azalan depolama etkisine göre sıralanır; 7 günden eski öğe notu; boş Çöp Kutusu için öneri yok |
| `testRecommendationsEmptyForCleanSystemAndIncludeQuarantine` | Boş rapor → öneri yok; karantina kaydı varsa `quarantine` hedefli öneri bayt/öğe sayısıyla döner |
| `testSmartScanRunsStagesAndCollectsRealItems` | Geçici home’da önbellek/log/geliştirici gerçekten taranır; aşamalar `preparing → … → finalizing`, kesirler 0…1 ve 1.0 içerir; toplam bayt öğe toplamına eşit |
| `testSmartScanHonorsCancellation` | `isCancelled = true` → `isCancelled` sonuç, boş öğe, 0 kazanılabilir bayt |

### Depolama kategori detayı (`StorageDetailTests`, 2 test)
| Test | Doğruladığı |
|---|---|
| `testCategoryDetailListsRealChildrenSortedBySize` | Geçici klasörde iki alt klasör gerçek `du -sk` boyutuyla büyükten küçüğe listelenir; symlink atlanır; mesaj yok |
| `testCategoryDetailRespectsMaxEntriesAndReportsMissingFolder` | `maxEntries/maxChildren` sınırı uygulanır ve kısaltma notu döner; olmayan klasör `accessible == false` + mesaj |

### Gizlilik (`PrivacyScannerTests`, 1 test)
| Test | Doğruladığı |
|---|---|
| `testPrivacyScannerMeasuresOnlyKnownBrowserCaches` | Geçici home’da Chrome önbelleği 8192+ bayt ölçülür, `accessible == true`; 6 hedefli listede Safari `exists == false`, `accessible == false`, mesaj dolu |

Testler gerçek kullanıcı Çöp Kutusu'na dokunmaz (enjekte `fakeTrash` taşıyıcıları kullanılır), gerçek `launchctl` çağrısı yapmaz (enjekte runner), gerçek karantina klasörüne yazmaz (geçici `home` ile `QuarantineStore(home:)`) ve geçici dizinlerde çalışır. `V05CoreTests` görselleri geçici dizinde CoreGraphics/ImageIO ile üretir.

## 2. Manuel QA (gerçek çalışan uygulama, ekran görüntüleriyle doğrulandı)

| Sayfa | Doğrulanan |
|---|---|
| Genel Bakış | Canlı veriler (CPU %, 8 çekirdek barı, 31–36 GB bellek, 5,8 GB swap, disk 213/223 GB, ağ hızları, AMD Radeon RX 480), Charts grafikleri (CPU %, bellek GB), sağlık skoru 65 "Dikkat" + 2 gerekçe, en yoğun işlemler |
| İşlemler | 731 gerçek süreç; CPU'ya göre sıralama (node %95,8, MacSuiteApp %59 korumalı), arama/sıralama kontrolleri, Sonlandır/Zorla düğmeleri, korumalı süreçlerde kalkan simgesi |
| Geliştirici | `MACSUITE_SECTION=developer` ile gerçek tarama: **7.6 GB / 20 öğe** (npm `content-v2` 3.0 GB, Gradle `9.3.1` 2.5 GB, pub `hosted` 1.2 GB, Gradle `modules-2` 892 MB, `index-v5` 29 MB…); CLI `.build/debug/temizmac scan --category developer` aynı sonucu doğruladı; ekran görüntüsü alındı (kenar çubuğunda “Geliştirici 7.6 GB” rozeti, 15 satır 740 pt'ye sığdı) |
| Karantina (v0.4.2) | Boş durum ekranı (arşiv simgesi + açıklama) doğrulandı. CLI `clean --category cache --match MacSuiteQA --quarantine --yes` ile 2 sahte önbellek öğesi (MacSuiteQA-Demo 2.9 MB, MacSuiteQA-Demo2 1.7 MB) gerçek karantinaya taşındı; dolu sayfa ekran görüntüsü: 3 özet kartı (4.6 MB / 2 öğe / en eski kayıt), arşiv listesi (kategori rozeti, özgün yol, tarih · Temizlik, boyut), “Geri Yükle” ve çöp simgesi, “Tümünü Kalıcı Sil”; kenar çubuğunda “Karantina 4.6 MB” rozeti ve 16 bölümün tamamı 740 pt'ye sığdı. QA öğeleri ve geçmiş kayıtları sonrasında temizlendi |
| Idle CPU (v0.12.1) | Release paket `top` anlık örnek: başlangıç taraması sonrası **%0,0 CPU**, ~100 MB RSS; statik AppBackdrop + statik HealthOrb halkası; `ps` kümülatif ortalamasının başlangıç taraması nedeniyle yüksek göründüğü, tarama bitince düştüğü doğrulandı |
| Performans (v0.12.0) | Kod incelemesi + derleme + QA smoke: ThemeToneSpecs önbelleği, hafifletilmiş AppBackdrop, LivePulseDot, ProcessManager tampon tekrar kullanımı, GPU lazy önbelleği, async Canvas, Treemap hover optimizasyonu; açılış/etkileşim canlılığı 5 sekmede doğrulandı. Ayrıntılı Instruments profili bu ortamda çalıştırılmadı |
| Dağıtım & QA smoke (v0.11.1) | `scripts/qa-smoke.sh`: `swift test` (60/60), `temizmac scan --category developer` salt-okunur CLI, debug uygulamasının overview/settings/privacy/processes/storage sekmelerinde açılış canlılığı doğrulandı; `scripts/notarize.sh` ön koşul kontrolü (profil yokken açık hata) |
| Bakım & DMG (v0.11.0) | `MaintenanceEngine` parser’ları ve enjekte runner ile 4 denetim testi; Bakım sekmesi derlendi; `scripts/make-dmg.sh` ile `dist/MacSuite-0.11.0.dmg` üretildi (hdiutil doğrulandı; ad-hoc imza) |
| Ayarlar 2.0 (v0.10.0) | Ayarlar ekran görüntüsüyle doğrulandı: Genel kartı (Başlangıçta aç + paketlenmemiş debug uyarısı), Görünüm (Tema / Noir & Champagne–Pure Graphite / Görünüm Modu / Dil), İzleme & Menü Çubuğu; Temizlik Tercihleri, Hariç Klasörler ve Gelişmiş & Tanılama kartları derlendi. Hariç klasör filtresi `AppModel.filteringExcluded` ile normal tarama + Akıllı Taraç sonuçlarına uygulanır |
| Sistem İzleyici & Gizlilik (v0.9.0) | Gizlilik sayfası: Chrome 745 MB erişilebilir, 2/6 erişilebilir, diğerleri “Yüklü değil”, “Korunan sınır” açıklaması; kenar çubuğunda GİZLİLİK grubu ve 17 satır + footer 740 pt’ye sığdı. Sistem İzleyici: başlıkta Süreçler/Bellek cam segmenti, süreç tablosu; bellek sekmesi core verileriyle derlendi |
| Uygulama Yöneticisi 2.0 (v0.8.0) | Uygulamalar sayfası ekran görüntüsüyle doğrulandı: cam sıralama kontrolü (Boyut seçili / İsim / Tarih), arama, sistem anahtarı, `StateView` yükleme durumu (“Uygulamalar taranıyor…”); detay sayfası mantığı `AppUninstaller.plan` + `StateView` ile kod düzeyinde, kategori içi detay core testleriyle doğrulandı |
| Akıllı Komuta Merkezi (v0.7.0) | Genel Bakış: Akıllı Taraç birincil karo, Akıllı Öneriler paneli gerçek verilerle (Geliştirici 7.6 GB, Önbellek 1022 MB, Log 672 KB — etki rozetleri ve tıklanabilir satırlar), Son Aktiviteler paneli (rapor dışa aktarma kayıtları). Temizlik: `MACSUITE_SMART_SCAN=1` ile Akıllı Taraç kartı — %68, “Geliştirici önbellekleri taranıyor…”, 27 öğe · 1022 MB, 3 aşama tamamlandı işaretli, İptal düğmesi; hero’da Akıllı Tara / Tümünü Seç / Hızlı Tara; başlık/ikon tipografisi sadeleşmiş (27 pt SF Pro bold, 48 pt ikon) |
| Genel Bakış “Command Center” (v0.6.0) | Ekran görüntüleriyle doğrulandı (Noir & Champagne + Pure Graphite): Hızlı Aksiyonlar şeridi, 72 tikli `HealthOrb` + yay ucu ışıklı nokta + cam disk, ceza rozetli etken satırları, sparkline/ilerleme çipli 2×2 çipler, cam segmentli grafikler (Ort/Tepe rozetleri, kesikli ortalama çizgisi), canlı Ağ/Disk/İşlem/Çalışma şeridi, etiketli 8 çekirdek barı, 3’lü cam metrik çipleri; canlı CPU/RAM mini barlı kenar çubuğu alt bilgisi + sürüm kapsülü; 16 bölüm 740 pt’ye sığdı |
| Temizlik & kategori sayfaları (v0.6.0) | Temizlik: Temizlik Özeti hero (boyut, güvenlik rozeti, disk doluluk halkası %98, kategori kırılımı, Yeni Tarama / Tümünü Seç), 4’lü kategori karosu, istatistik kartları, disk kullanımı ve öğe listesi; tarama sırasında “Taranıyor…” durumu; seçim vurguları şampanya |
| Renk profili (v0.5.2 — Pure Graphite) | `MACSUITE_THEME_PROFILE=graphite` ile Genel Bakış: ⌘ logosu, sağlık halkası, seçim pill’i, Özet/Depolama/Temizlik/Önbellek/Yinelenenler ikonları ve ana butonlar şampanya; diğer tüm ikonlar, gradyanlar, grafikler ve arka plan ışıltıları grafit/çelik/gümüş; Ayarlar › Renk Profili segmenti “Pure Graphite” seçili ve açıklaması görünür. `MACSUITE_THEME_PROFILE=noir` (varsayılan) ile Noir & Champagne görünümü değişmeden doğrulandı |
| Arayüz (v0.5.1 — Noir & Champagne) | Renk paleti asilleştirildi: Genel Bakış, Ayarlar, Donanım ekran görüntüleriyle doğrulandı — gece/grafit zemin, füme cam kartlar, şampanya altını vurgu ve ⌘ logosu, şampanya seçim pill’i, grafit/çelik + şampanya ağırlıklı ikon karoları, mute adaçayı/erik/çelik grafikler; rengârenk aurora kaldırıldı |
| Arayüz (v0.5.0 — Liquid Glass) | Ekran görüntüleriyle doğrulandı: **Genel Bakış** (renkli cam hero, HealthOrb, cam grafik kartı, parlak ikonlar, ışıklı “CANLI” rozeti), **Ayarlar** (Görünüm / İzleme & Menü Çubuğu / Güvenlik kartları, segment kontrolleri, dişli ile açılan sayfa), **Geçmiş** (Temizlik + Sistem Geçmişi sekmeleri), **Depolama** (ilerleme + İptal kartı; tamamlanınca Disk Alanı + Alan Haritası Treemap: 17 kategori, 35 GB kategorik alan, hover/lejant), **Yinelenenler** (çoklu klasör kartı, hızlı klasör çipleri, 100 KB/1 MB/10 MB), **Karantina**; cam kenar çubuğunda `matchedGeometryEffect` pill, 16 bölüm + alt bilgi dişlisi 740 pt’ye sığdı |
| Sistem Geçmişi (v0.5.0) | `MACSUITE_SECTION=history MACSUITE_HISTORY_TAB=system` + 14 QA anlık görüntüsüyle: 3 özet kartı (14 anlık görüntü · 1 sa 57 dk aralık, son sağlık 68/100, son CPU %55 en yoğun WindowServer), CPU + bellek Charts grafikleri, donanım bağlam çipleri (iMac20,2 · macOS 15.7.5 · SMART Verified · Pil yok), anlık görüntü listesi; QA kayıtları sonrasında temizlendi |
| Depolama ilerleme/iptal (v0.5.0) | `MACSUITE_SECTION=storage`: tarama sırasında “Kategoriler ölçülüyor · Tarayıcı Verileri 12/18” + ilerleme çubuğu + İptal düğmesi; tamamlandığında Disk Alanı (%97 dolu, 7.4 GB boş), 17 kategorili Treemap ve kategori listesi |
| Başlangıç (v0.5.0) | `sfltool dumpbtm` bu oturumda >2 dk yanıt vermediği için 8 sn zaman aşımı eklendi; sonrasında sayfa ~15 sn’de yüklendi: 14/14 kullanıcı ajanı, 14 yönetilebilir, 10 uyarı; **Başlangıç Yükü 23/100 “Yüksek”** halkası ve gerekçeler (−25 etkin ajan, −15 imzasız, −12 eksik program, +3 etken); filtre sekmeleri, arama, switch’ler. BTM bölümü zaman aşımında boş kalır (dürüstçe gizlenir) |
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
- Arayüz testleri yalnızca Türkçe ve koyu temada yapıldı; açık tema ve İngilizce (beta) görsel doğrulaması yapılmadı.
- Dış komut zaman aşımları birim testleriyle ayrıca kapsanmadı; gerçek `sfltool dumpbtm` gecikmesiyle manuel QA’da doğrulandı (8 sn sonra sayfa yüklendi).

## 4. Testleri Çalıştırma
```bash
swift test
swift test --filter SuiteCoreTests
swift test --filter MacSuiteCoreTests
```
