# MacSuite — Görev Durumu (31.12.2026, v0.14.2)

## ✅ Tamamlananlar (v0.14.2 — CPU düzeltmesi)
- [x] Varsayılan izleme aralığı 5 sn (ana uygulama + menü çubuğu); süreç taraması 10 sn'de bir
- [x] Pencere kapanınca izleme duraklar (pause/resumeMonitoring); LivePulseDot statik; başlangıç taraması .utility
- [x] Release ölçümü: ps ortalaması ~%1,6; top tek hane + kısa tepe; 60/60 test; sürüm 0.14.2 (build 30)


## ✅ Tamamlananlar (v0.14.1 — Vurgu rengi seçici)
- [x] AccentChoice (Profil Vurgusu / Şampanya / Safir / Gül / Zümrüt), `customAccent` kalıcı ayar
- [x] `Palette.accent` özel vurgu rengini profile göre çözer; canlı yenileme; Ayarlar › Görünüm'de menü seçici
- [x] 60/60 test; sürüm 0.14.1 (build 29); paket + dokümanlar + commit


## ✅ Tamamlananlar (v0.14.0 — Akıllı Taraç Sonuç Ekranı)
- [x] SmartScanResultsView: özet kartları, genişletilebilir kategori kartları (seç/kaldır + dosya detayları), büyük dosyalar salt okunur listesi, seçim özeti, Seçilenleri İncele ve Temizle
- [x] Tarama bitince otomatik açılış (`showSmartScanResults`) + sonuç şeridinde "Sonuçları İncele"
- [x] 60/60 test; sürüm 0.14.0 (build 28); dokümanlar; git commit


## ✅ Tamamlananlar (v0.13.1 — Liquid Glass arayüz keskinleştirmesi)
- [x] PageHeader → yüzen cam araç çubuğu (tüm sayfalar)
- [x] glassCard speküler kenarlık parlaklığı; seçim pill'inde üst speküler çizgi + şampanya glow; Badge boşluk rafinasyonu
- [x] 60/60 test; sürüm 0.13.1 (build 27); paket + dokümanlar + commit


## ✅ Tamamlananlar (v0.13.0 — Yeni temalar + bar görünümü)
- [x] Midnight Sapphire, Rose Titanium, Emerald Slate profilleri (ThemeToneSpecs + ThemeProfile + Palette.accent profile-aware)
- [x] Ayarlar › Renk Profili menü seçici (5 profil) + açıklama
- [x] GradientProgressBar specular uç/gloss/ray keskinleştirmesi
- [x] 60/60 test; sürüm 0.13.0 (build 26); dokümanlar; git commit


## ✅ Tamamlananlar (v0.12.2 — Örnekleme yükü)
- [x] ProcessManager pathCache (proc_pidpath tekrarı kaldırıldı, bayat PID temizliği)
- [x] Süreç örneklemesi her 2. turda; arada processes yayınlanmaz; anlık görüntü 2 sn'de kalır
- [x] 60/60 test; sürüm 0.12.2 (build 25)


## ✅ Tamamlananlar (v0.12.1 — Idle CPU)
- [x] AppBackdrop tamamen statik; HealthOrb dönen kesikli çember kaldırıldı
- [x] Release idle ölçümü: top anlık %0,0 CPU, ~100 MB RSS; 60/60 test; sürüm 0.12.1 (build 24)


## ✅ Tamamlananlar (v0.12.0 — Performans optimizasyonu)
- [x] Tema `ThemeToneSpecs` önbelleği: BrandPalette erişimlerinde tekrar tekrar Color üretimi kaldırıldı
- [x] AppBackdrop: ağır offset/scale/opacity konum animasyonları → statik ışıltılar + tek katman opaklık nefesi (reduce-motion uyumlu)
- [x] 30 fps TimelineView canlı nokta → hafif `LivePulseDot`
- [x] ProcessManager pathBuffer tekrar kullanımı; SystemMonitor GPU adı lazy önbellek; HealthOrb Canvas async; Treemap hover yerleşimi tekrarı kaldırıldı
- [x] İngilizce 1. dilim: Temizlik + Temizlik Özeti çift dilli (kalan dilimler açık)
- [x] 60/60 test; QA smoke 5/5; sürüm 0.12.0 (build 23)


## 🔄 Devam Eden (v0.11.2 — İngilizce kapsam)
- [x] 1. dilim: Temizlik (Dashboard) + Temizlik Özeti metinleri çift dilli
- [ ] 2. dilim: Sistem İzleyici/Bakım + Gizlilik + Karantina + Yinelenenler + Uygulamalar
- [ ] 3. dilim: Başlangıç + Depolama + Donanım + Güvenlik + Raporlar + Geçmiş + çekirdek model etiketleri

## ✅ Tamamlananlar (v0.11.1 — Dağıtım hattı + QA smoke)
- [x] make-app.sh: opsiyonel Developer ID imzası (hardened runtime, timestamp, boş entitlements, doğrulama); varsayılan ad-hoc
- [x] notarize.sh: ön koşul doğrulama + DMG + notarytool submit/stapler/spctl hattı (sertifika olmadan açık hata)
- [x] qa-smoke.sh: birim testleri + CLI taraması + 5 sekmede canlılık duman testi
- [x] 60/60 test; DMG 0.11.1; dokümanlar; git commit
- [ ] **Bilinçli açık:** tam İngilizce içerik çevirisi; Apple Developer sertifikası olmadığı için gerçek Developer ID imza + notarization çalıştırılmadı

## ✅ Tamamlananlar (v0.11.0 — Faz 6: Bakım Denetimleri + DMG)
- [x] `MaintenanceEngine` (salt okunur): Spotlight (`mdutil -s /`), yerel APFS anlık görüntüleri (`tmutil`), DNS/disk için yetki gerektiren dürüst “otomatik değil” kartları + komut ipucu; parser’lar public, runner enjekte edilebilir
- [x] Sistem İzleyici'ye **Bakım** sekmesi (3 sekmeli cam segment); durum rozetleri, komut ipuçları, `StateView`, Yeniden Denetle
- [x] `scripts/make-dmg.sh` + `dist/MacSuite-0.11.0.dmg` (Applications kısayolu, UDZO); ad-hoc imza — Developer ID/notarization sertifika gerektirir, yapılmadı
- [x] `MaintenanceTests` (2) → **60/60 test**; sürüm 0.11.0 (build 20); dokümanlar; git commit
- [ ] **Bilinçli olarak açık:** tam İngilizce içerik çevirisi (beta), Developer ID imzalama/notarization, XCUITest

## ✅ Tamamlananlar (v0.10.0 — Faz 5: Ayarlar 2.0 + Hariç Klasörler + Tanılama)
- [x] `AppSettings`: `launchAtLogin` + `setLaunchAtLogin` (`SMAppService.mainApp`), dürüst durum/uyarı metinleri; `excludedFolders` (`UserDefaults`), `isExcluded/add/remove`; `cleanupSummaryEnabled`
- [x] Ayarlar › Genel: Başlangıçta aç toggle + durum/uyarı; Ayarlar › Temizlik Tercihleri: özet tercihi + Hariç Klasörler listesi + NSOpenPanel ile ekleme/kaldırma
- [x] `AppModel`: normal tarama ve Akıllı Taraç sonuçlarına `filteringExcluded`; `performClean` özet tercihine saygılı (kapalıysa bilgi bildirimi)
- [x] Ayarlar › Gelişmiş & Tanılama: sürüm/macOS/mimari, gerçek kayıt sayıları, veri yolları, Tanılamayı Kopyala (NSPasteboard), Loglar/Veri klasörü açma, izin ilkesi notu
- [x] Ayarlar kart sırası: Genel → Görünüm → İzleme → Güvenlik → Temizlik Tercihleri → Gelişmiş → Hakkında; ekran görüntüsüyle doğrulandı
- [x] 58/58 test; sürüm 0.10.0 (build 19); dokümanlar; git commit
- [ ] **İsteğe bağlı gelecek:** İngilizce içerik çevirisinin tamamlanması, MaintenanceEngine, Developer ID imzalama/notarization, XCUITest

## ✅ Tamamlananlar (v0.9.0 — Faz 4: Sistem İzleyici + Başlangıç cilası + sınırlı Gizlilik)
- [x] Sistem İzleyici hub: kenar çubuğu “Sistem İzleyici”, başlıkta Süreçler / Bellek cam segmenti
- [x] Bellek sekmesi: Kullanılan / Baskı / Swap kartları, 2 dakikalık canlı bellek grafiği, Wired/Sıkıştırılmış/Önbellek/Boş çipleri, en çok bellek kullanan 6 işlem, sahte RAM temizliği yapılmadığına dair dürüst not
- [x] Başlangıç: `.app` paketlerinde gerçek uygulama simgesi (`NSWorkspace.icon(forFile:)`)
- [x] Gizlilik merkezi (`PrivacyScanner` + `PrivacyView`): yalnızca 6 bilinen tarayıcının `~/Library/Caches` önbellekleri; çerez/geçmiş/parola/token'a erişim yok; Karantinaya Taşı onay + `SafetyPolicy` + `QuarantineStore` + audit; TCC/Safari notu
- [x] Kenar çubuğu GİZLİLİK grubu; 17 satır + footer 740 pt'ye sığdı
- [x] `PrivacyScannerTests` → **58/58 test**; ekran görüntüleriyle doğrulandı; sürüm 0.9.0 (build 18); dokümanlar; git commit
- [ ] **Son faz:** Faz 5 — Ayarlar 2.0 (başlangıçta aç, hariç klasörler, onay tercihleri, tanılama/izin durumu), ortak durum ekranları, erişilebilirlik, final cila

## ✅ Tamamlananlar (v0.8.0 — Faz 3: Depolama 2.0 + Uygulama Yöneticisi 2.0)
- [x] `StorageDetail.swift`: kategori doğrudan alt öğeleri (dosya/klasör), gerçek `du -sk`/tahsis boyutu, symlink atlama, `maxEntries/maxChildren`, dürüst erişim mesajı
- [x] Depolama: her kategori satırında **İncele** → `StorageCategoryDetailSheet` (boyut, tarih, Finder’da Göster, StateView durumları, salt-okunur not)
- [x] Uygulamalar: `AppSortOrder` (Boyut / İsim / Tarih) + `GlassSegmentedControl`; `StateView` yükleme/boş durumları; satırlarda **İncele**
- [x] `UninstallDetailSheet`: simge, sürüm/bundle ID/yol, boyut, tarih, artık özeti, kaldırılacak kapsam listesi, Çöp/Karantina tercihine göre açıklama, sistem koruması, “Kaldır…” onayı
- [x] `StorageDetailTests` (2 test) → **57/57 test**; Uygulamalar sayfası ekran görüntüsüyle doğrulandı; sürüm 0.8.0 (build 17); dokümanlar; git commit
- [ ] **Sıradaki:** Faz 4 (Sistem İzleyici hub’ı, Başlangıç cilası, sınırlı Gizlilik merkezi) + Faz 5 (Ayarlar 2.0, durumlar, erişilebilirlik, final cila)

## ✅ Tamamlananlar (v0.7.0 — Akıllı Komuta Merkezi, Faz 0–2)
- [x] **Faz 0:** `Components.swift` (ortak `StateView`, Akıllı Taraç kartları, öneri renkleri); tipografi sadeleştirildi (48 pt başlık ikonu, 27 pt SF Pro bold başlık, 21 pt semibold metrikler, 12–12.5 pt butonlar)
- [x] **Core:** `RecommendationEngine` (gerçek tarama/büyük dosya/yinelenen/karantina verisinden öncelikli öneriler) + `SmartScanCoordinator` (7 aşamalı, iptal edilebilir, yapay gecikmesiz tarama)
- [x] **Faz 1:** Genel Bakış’ta **Akıllı Öneriler** paneli (etki rozetli, tıklanınca ilgili sayfaya gider) + **Son Aktiviteler** paneli (geçmiş + denetim kaydı birleşik akış); Akıllı Taraç birincil hızlı aksiyon
- [x] **Faz 2:** Temizlik sayfasında `SmartScanProgressCard` (aşama adımları, canlı öğe/boyut, yüzde, İptal) + `SmartScanResultStrip`; hero’da Akıllı Tara / Tümünü Seç / Hızlı Tara; `MACSUITE_SMART_SCAN=1`
- [x] `SmartScanTests` (4 test) → **55/55 test**; ekran görüntüleriyle doğrulandı (Genel Bakış önerileri: Geliştirici 7.6 GB, Önbellek 1022 MB, Log 672 KB; Akıllı Taraç %68 anında 3 aşama tamamlanmış); sürüm 0.7.0 (build 16); dokümanlar; git commit
- [ ] **Sonraki fazlar:** Faz 3 (Depolama 2.0 + Uygulama Yöneticisi 2.0), Faz 4 (Sistem İzleyici + Başlangıç + sınırlı Gizlilik), Faz 5 (Ayarlar 2.0 + durumlar + cila)

## ✅ Tamamlananlar (v0.6.0 — “Command Center” arayüz derinleştirmesi)
- [x] Genel Bakış yeniden tasarlandı: Hızlı Aksiyonlar şeridi; 72 tikli yeni `HealthOrb` (yay ucu ışıklı nokta, cam iç disk), ceza rozetli etken satırları, sparkline/ilerleme çipli 2×2 canlı istatistikler
- [x] Grafik kartı: `GlassSegmentedControl`, ortalama/tepe rozetleri, kesikli ortalama çizgisi, koyu cam plot, 5 kademeli eksen, altta Ağ Giriş / Disk G/Ç / İşlem / Çalışma süresi canlı şeridi
- [x] Metrik kartları zenginleştirildi: etiketli 8 çekirdek barı + yük çipleri; bellek/disk 3’lü cam metrik çipleri; ağ sparkline’ı; GPU VRAM/Metal + dürüst “ölçülemiyor” çipleri; güvenlik çipi
- [x] En Yoğun İşlemler: sütun başlıkları, şampanya/gümüş/çelik/grafit sıra rozetleri, hover vurgusu, bellek + CPU bar/değer sütunları, ilk 6 işlem
- [x] Temizlik: hero özet (büyük boyut, disk doluluk halkası, kategori kırılımı, Yeni Tarama/Tümünü Seç), 4’lü kategori karosu, kategori sayfalarına hero; seçim vurguları şampanya
- [x] Kenar çubuğu: sürüm kapsülü, gradyan bölüm çizgileri, canlı CPU/RAM mini barlı alt bilgi
- [x] `SparklineView` + `GlassSegmentedControl` (Theme.swift); Geçmiş sekmeleri cam segment kontrole geçti
- [x] Genel Bakış (iki renk profili) + Temizlik ekran görüntüleriyle doğrulandı; 51/51 test; sürüm 0.6.0 (build 15); dokümanlar; git commit

## ✅ Tamamlananlar (v0.5.2 — “Pure Graphite” renk profili)
- [x] `ThemeProfile` (`noirChampagne`, `pureGraphite`) + `AppSettings.themeProfile` (`UserDefaults`, canlı geçiş)
- [x] `ThemeToneSpec` tabanlı dinamik `BrandPalette`: tüm tonlar/gradyanlar profile göre hesaplanır; Pure Graphite’ta yalnızca grafit/çelik/gümüş + tek şampanya vurgusu
- [x] Ayarlar › Görünüm’de **Renk Profili** segmenti (Noir & Champagne / Pure Graphite) + açıklama; seçim anında tüm arayüz yenilenir
- [x] QA: `MACSUITE_THEME_PROFILE=graphite|noir`; Genel Bakış (iki profil) ve Ayarlar ekran görüntüleriyle doğrulandı
- [x] 51/51 test; sürüm 0.5.2 (build 14); dokümanlar güncellendi; git commit

## ✅ Tamamlananlar (v0.5.1 — “Noir & Champagne” asil renk paleti)
- [x] Rengârenk palet kaldırıldı; gece/grafit + füme cam + şampanya altını vurgu + düşük doygunluklu mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz)
- [x] `BrandPalette` yeni asil tonlar + metalik gradyanlar (`quartz`, `obsidian`, `sunset`, `cool`…); `Palette` açık tema sıcak inci, koyu tema gece/grafit; vurgu şampanya
- [x] `AppBackdrop`: 6 renkli aurora → 4 sakin ışıltı (füme çelik, şampanya, füme erik, gece safiri) + ince cam parıltısı + vinyet
- [x] Kenar çubuğu: tek şampanya altını seçim pill’i; ikonlar grafit/çelik + şampanya ağırlıklı; glow ve ton yoğunlukları azaltıldı; logo şampanya→bronz
- [x] Donanım, Raporlar, Dashboard, Başlangıç, Güvenlik, CleanSummary, Duplicates, Uninstaller sekmelerindeki sistem renkleri palete taşındı; menü çubuğu paneli gece/şampanya zemin + şampanya CTA
- [x] Genel Bakış, Ayarlar, Donanım ekran görüntüleriyle doğrulandı; 51/51 test; sürüm 0.5.1 (build 13); dokümanlar güncellendi; git commit

## ✅ Tamamlananlar (v0.5.0 — Liquid Glass + Tüm Faz 2 Görevleri)
- [x] **Liquid Glass tasarım sistemi:** iOS renk dengesi, 6 katmanlı aurora zemini (reduce-motion uyumlu), renkli cam kartlar (speküler + gradyan kenarlık + çift gölge), gloss’lu ikonlar, yaylı butonlar, `GlassButtonStyle`, hover’da yükselen kartlar; `matchedGeometryEffect` ile kayan kenar çubuğu seçimi; sayfa geçiş animasyonları; Liquid Glass menü çubuğu paneli
- [x] **Ayarlar:** tema (Sistem/Açık/Koyu), görünüm modu (Basit/Gelişmiş), dil (TR/EN beta), izleme aralığı (1/2/5 sn), yalnızca menü çubuğunda çalışma (Dock gizleme), yinelenen/kaldırma için Karantina tercihleri, hakkında; `AppSettings` + `UserDefaults`
- [x] **Depolama:** `StorageAnalyzer` ilerleme + iptal, AppModel `storageProgress`/`cancelStorageScan`, aşama + ilerleme çubuğu + İptal kartı; `TreemapLayout.squarify` + `StorageTreemapCard` (Canvas gradyan karolar, hover, lejant)
- [x] **Duplicate Finder:** dHash benzer fotoğraf grupları (`PerceptualHash`, `DuplicateGroupKind.similar`, `similarGroups`, eşik/64 KB ayarları), çoklu klasör kökleri (çipler + çoklu `NSOpenPanel`), 4 özet kartı, SHA-256 ve dHash bölümleri, seçim/öneri tüm gruplarda
- [x] **Karantina entegrasyonu:** `DuplicateTrasher.moveToQuarantine`, `AppUninstaller.uninstallToQuarantine`; Ayarlar tercihiyle Çöp Kutusu yerine Karantina; onay/özet metinleri + “Karantinayı Aç”; audit log
- [x] **Başlangıç:** `StartupLoadAnalyzer` yük puanı/seviye/gerekçeler + `StartupLoadCard` halka göstergesi (gerçek açılış süresi ölçülemez notu); BTM satırlarında Sistem Ayarları yönlendirmesi; `sfltool dumpbtm` (8 sn), `codesign` (5 sn), `launchctl` (4–6 sn) zaman aşımları — yavaş/yanıtsız komut sayfayı kilitlemez
- [x] **Sistem geçmişi arşivi:** `SystemSnapshotRecord` + `SystemHistoryStore` (`system-history.jsonl`), 2 dakikalık kayıt + 7 gün yükleme; Geçmiş sayfasında Temizlik / Sistem Geçmişi sekmeleri, Charts grafikleri, donanım bağlamı, anlık görüntü listesi; QA `MACSUITE_HISTORY_TAB=system`
- [x] **Testler:** `V05CoreTests` (10 test) → **51/51 test**; ekran görüntüleri: Genel Bakış, Ayarlar, Geçmiş (Sistem), Depolama (ilerleme + Treemap), Yinelenenler, Başlangıç, Karantina
- [x] Sürüm 0.5.0 (build 12); dokümanlar güncellendi; git commit

## ✅ Tamamlananlar (v0.4.2 — Karantina / Geri Yüklenebilir Silme Arşivi)
- [x] `QuarantineStore` (`Quarantine.swift`): `~/Library/Application Support/MacSuite/Quarantine/<uuid>/<öğe>` + `.meta.json`; `loadEntries`, `quarantine`, `restore`, `purge`, `purgeAll`; yalnızca normal dosya/klasör, symlink reddi, hata halinde geri koyma
- [x] `CleanStatus.quarantined` + `CleanOptions.useQuarantine=false` (Çöp Kutusu kategorisi yok sayar; kalıcı silme yalnızca `allowPermanentTrash`)
- [x] UI temizlik akışı: Çöp Kutusu dışındaki seçimler Karantina'ya taşınır; onay metni + Temizlik Özeti karantina bilgisi + “Karantinayı Aç”; Dashboard butonu “Karantinaya Taşı”
- [x] **Karantina** sayfası (`QuarantineView`): 3 özet kartı, öğe listesi (kategori ikonu, özgün yol, tarih/kaynak, boyut), **Geri Yükle**, kalıcı sil (çöp simgesi), **Tümünü Kalıcı Sil**, onay alert'leri, boş durum; kenar çubuğu rozeti; audit log (`quarantine.restore/purge/purgeAll`)
- [x] CLI `--quarantine` (dry-run önizlemesi + sonuç çıktısı); Geçmiş sayfasında `archivebox` ikonu; kenar çubuğu 16 satıra sığacak şekilde sıkıştırıldı
- [x] `QuarantineTests` (6 test) → **41/41 test**; QA: CLI ile 2 sahte önbellek öğesi (4.6 MB) karantinaya taşındı, boş + dolu Karantina ekran görüntüleri doğrulandı, QA kayıtları temizlendi
- [x] Sürüm 0.4.2 (build 11); dokümanlar güncellendi; git commit

## ✅ Tamamlananlar (v0.4.1 — Geliştirici Temizliği)
- [x] `CleanCategory.developer` + `SafetyPolicy.developerCacheRoots`: 7 beyaz liste kökü (Xcode DerivedData, npm _cacache, Gradle caches, Maven repository, pub-cache, Cargo registry/cache, Bun install/cache); yalnızca köklerin doğrudan alt öğeleri; kökler ve komşu klasörler reddedilir
- [x] `SystemScanner` geliştirici taraması + `du -sk` hızlı boyut yolu; öğe ipuçları (“Gradle önbelleği — yeniden indirilebilir”)
- [x] UI: kenar çubuğunda “Geliştirici” (mor çekiç ikonu, rozet), Dashboard başlığı/renkleri, CLI `--category developer|dev|gelistirici`
- [x] `DeveloperCleanupTests` (2 test) → **35/35 test**; bu Mac'te gerçek tarama **7.6 GB / 20 öğe** (npm 3.0 GB, Gradle 2.5+0.9 GB, pub 1.2 GB…); ekran görüntüsüyle doğrulandı
- [x] Sürüm 0.4.1 (build 10); dokümanlar güncellendi; git commit

## ✅ Tamamlananlar (v0.4.0 — Cosmic Glass / CleanMyMac seviyesi tasarım)
- [x] Yeni tasarım sistemi: derin kozmik gradyan zemin + 4 katman aurora ışıltısı (yalnızca opaklık animasyonu; reduce-motion desteği), cam paneller (ultraThinMaterial + gloss + gradyan kenarlık + gölge), parlayan gradyan squircle ikon karoları, gradyan butonlar
- [x] `HealthOrb`: animasyonlu gradyan halka + glow + dönen kesikli çember, 65/100 göstergesi; `HeroStatChip` 2×2 hızlı istatistik çipleri (CPU, Bellek, Disk, Ağ)
- [x] Genel Bakış: hero (orb + durum + etkenler + çipler), gradyan çizgi/alan grafik blokları, gradyan ikonlu metrik kartları, gradyan sıra rozetli işlem listesi
- [x] Sidebar: gradyan ⌘ logosu, bölüm başına özel gradyan ikon karosu, seçili satırda cam pill + parlayan ikon; cam sidebar zemini
- [x] Tüm sayfalar `PageHeader` (54 pt gradyan ikon + ağır yuvarlatılmış başlık) ve yeni cam/ikon/buton/çubuk bileşenleriyle uyumlandı; Dashboard, Donanım, Raporlar, Depolama, İşlemler, Başlangıç ekran görüntüleriyle doğrulandı
- [x] 33/33 test; `dist/MacSuite.app` v0.4.0 (build 9); dokümanlar güncellendi; git commit

> **Geliştirme akışı:** Her tamamlanan özellik/iyileştirme sonrası git commit atılır. Commit mesajı önekleri: `feat:` yeni özellik, `fix:` hata düzeltme, `docs:` doküman, `test:` test, `chore:` yapılandırma/paketleme. `.build/` ve `dist/` sürüm kontrolüne dahil edilmez.

## ✅ Tamamlananlar (v0.3.5 — Ciddi / Keskin Arayüz)
- [x] Renkli aurora/gradyan denemesi kaldırıldı; monokrom + tek sinyal vurgulu (mint) “precision instrument” tasarım sistemi (`Palette` dinamik renk token'ları, açık/koyu tema uyumlu)
- [x] `AppBackdrop`: düz grafit zemin + ince teknik ızgara (Canvas) + hafif vinyet; animasyon yok
- [x] `GlassCardModifier`: 12 pt köşe, 1 px saç teli çerçeve, düz panel yüzeyi, hafif gölge (renkli gradyan/parlama yok)
- [x] `IconTile` nötr karo + tek vurgu ikon; `Badge` keskin köşeli; `GradientProgressBar` ince düz veri çubuğu; `GradientButtonStyle` tek renk (açık zemin/koyu metin)
- [x] `SidebarView`: ⌘ marka bloğu, tek renk ikonlar, seçili satırda aksan çubuğu + hairline çerçeve, sade monospaced rozetler, v0.3.5 alt bilgisi
- [x] **Genel Bakış**: 48 tikli ölçüm kadranı, keskin metrik kartları (mono sayılar, hairline ayraçlar), sade çizgi grafikleri, tablo düzeninde en yoğun işlemler
- [x] Tüm sayfalarda `PageHeader` + yeni tasarım dili; Raporlar, Depolama, Dashboard, İşlemler, Bağlantı/buton stilleri güncellendi
- [x] 33/33 test; `dist/MacSuite.app` v0.3.5 (build 8) yeniden derlendi; ekran görüntüleriyle doğrulandı

## ✅ Tamamlananlar (v0.3.4 — Raporlar)
- [x] `ReportBuilder` + `ReportDocument` (schemaVersion 1.0): sistem, sağlık, anlık metrikler, donanım, güvenlik, depolama, başlangıç, en yoğun 15 işlem, temizlik geçmişi, denetim kaydı
- [x] `ReportExporter`: JSON (ISO8601, prettyPrinted+sortedKeys), CSV (`Bölüm,Öğe,Değer,Ayrıntı`, RFC 4180 kaçışı), tek dosya HTML (gömülü CSS, açık/koyu tema, tüm dinamik metinler HTML-kaçışlı)
- [x] **Raporlar** sayfası: bölüm önizlemesi (Hazır/Atlanır), JSON/CSV/HTML dışa aktarma (`NSSavePanel`), işlem sırasında ilerleme durumu
- [x] Dışa aktarma akışı: eksik donanım/güvenlik verileri arka planda tazelenir, atomik yazma, `audit.jsonl`'a `report.export`, sonuç bildirimi
- [x] QA: `MACSUITE_EXPORT_REPORT=<dosya>` ile uçtan uca HTML dışa aktarma doğrulandı (5.733 baytlık rapor, audit kaydı `success: true`); Raporlar sayfası ekran görüntüsüyle doğrulandı
- [x] **3 yeni test** (toplam **33/33**); sürüm 0.3.4 (build 7) paketi ve doküman güncellemeleri

## ✅ Tamamlananlar (v0.3.3 — Duplicate Finder)
- [x] `DuplicateFinder` (MacSuiteCore): boyut ön elemesi → ilk 64 KB kısmi SHA-256 → tam SHA-256 (CryptoKit); büyük dosya grupları öncelikli; paket (.app vb.) içlerine girilmez; symlink/gizli dosyalar atlanır
- [x] Hard link farkındalığı: `lstat` inode (`st_dev:st_ino`); ek bağlantılar `isHardLinkCopy`, kazanılabilir alana yazılmaz; yalnızca hard linklerden oluşan gruplar listelenmez
- [x] `DuplicateTrasher`: yalnızca normal dosyalar (S_IFREG); symlink ve hard link kopyaları reddedilir; Çöp Kutusu'na taşıma + hata raporu
- [x] İptal edilebilir tarama + ilerleme (`DuplicateScanProgress`)
- [x] **Yinelenenler** sayfası: klasör seçici, hızlı klasörler, eşik (100 KB/1 MB/10 MB), ilerleme + İptal, özet kartları, grup kartları (SHA-256 öneki, "Önerilen: sakla", hard link rozeti), "Önerilenleri Seç"/"Seçimi Temizle", onaylı Çöp Kutusu'na taşıma, özet sheet'i, audit log (`duplicates.trash`), tüm kopyalar seçilirse uyarı
- [x] QA ortam değişkeni `MACSUITE_DUPLICATES_ROOT`; QA klasörüyle gerçek uygulamada doğrulandı (2 grup, 3 fazla kopya, 5.2 MB üst sınır, hard link rozeti)
- [x] **5 yeni test** (toplam **30/30**); sürüm 0.3.3 (build 6) paketi ve doküman güncellemeleri

## ✅ Tamamlananlar (v0.3.2 — Menü Çubuğu)
- [x] `MenuBarExtra` scene (`.menuBarExtraStyle(.window)`) + dinamik etiket (`MenuBarLabel`) — canlı `CPU % · RAM %` (seçime göre Ağ/Disk/GPU eklenir)
- [x] `MenuBarModel`: bağımsız hafif örnekleme (yalnızca `SystemMonitor.sample()`, süreç taraması yok), 1/2/5 sn aralık, `UserDefaults` kalıcılığı
- [x] `MenuBarPanel`: canlı istatistik satırları + sağlık skoru + gösterge onay kutuları + yenileme seçici + "MacSuite'ı Aç" / "Çıkış"
- [x] `MenuBarSummary` (MacSuiteCore): kompakt etiket biçimlendirme + 3 birim testi (toplam **25/25**)
- [x] `WindowGroup(id: "main")` + `openWindow(id: "main")`: kapalı ana pencereyi menü çubuğundan açma
- [x] Gerçek uygulamada menü çubuğu etiketi doğrulandı (`CPU 70% · RAM 59%`), panel açıldı (MacSuite + Sağlık 65)
- [x] Sürüm 0.3.2 (build 5) paketi ve doküman güncellemeleri

## ✅ Tamamlananlar (v0.3.1 — StartupManager)
- [x] `StartupManager`: kullanıcı LaunchAgents + devre dışı kopyalar, `/Library` ajanları/daemon'ları, Apple sistem öğeleri (opsiyonel), BTM Giriş/Arka Plan öğeleri (`sfltool dumpbtm`)
- [x] Yayıncı/imza analizi (`codesign -dv`, `#!` betik hızlı yolu, Apple sistem yolu kısayolu; paralel ön hesaplama) + risk değerlendirmesi
- [x] Güvenli açma/kapama: `launchctl bootout`/`bootstrap` + plist taşıma (`DisabledLaunchAgents`), onay penceresi, audit log; sistem/root öğeleri salt okunur
- [x] `StartupView` sayfası: özet kartları, kategori filtresi, arama, Apple sistem anahtarı, satır başına switch, bilgi notu; sidebar "Başlangıç" rozeti (etkin kullanıcı ajanı sayısı)
- [x] 5 yeni test (toplam **22/22**); gerçek uygulamada ekran görüntüsü doğrulaması (14/14 kullanıcı ajanı, 10 uyarı, Google/Logi imzalı, GitHub runner betikleri imzasız)
- [x] Sürüm 0.3.1 (build 4) paketi ve doküman güncellemeleri

## ✅ Tamamlananlar (v0.3.0)
- [x] Ortam analizi: iMac20,2, macOS 15.7.5, Swift 6.2.4/Xcode 26.3, API kısıtları
- [x] Paket yeniden yapılandırma: `MacSuiteCore`, `MacSuiteApp`, `temizmac`, `MacSuiteCoreTests`
- [x] `SystemMonitor`: CPU çekirdek/toplam, RAM/swap/baskı, disk G/Ç, ağ, GPU, sistem bilgisi
- [x] `HealthCalculator`: şeffaf skor + gerekçe listesi
- [x] `ProcessManager`: libproc örnekleme, arama/sıralama, koruma kuralları, SIGTERM/SIGKILL
- [x] `StorageAnalyzer` + `DiskUsage`: 19 kategori, eşzamanlı `du -sk`, büyük dosya taraması
- [x] `HardwareDiagnostics`: sysctl, Metal, system_profiler, diskutil -plist, IOKit pil, sensör durumu
- [x] `SecurityAuditor`: FileVault/Firewall/Gatekeeper/SIP (SIP ilk satır ayrıştırma düzeltmesi)
- [x] `AppUninstaller`: uygulama listesi (eşzamanlı boyut), artık planı, onaylı kaldırma, sistem koruması
- [x] `AuditLog`, `MetricsHistoryStore` + `ChartWindow` (1dk/5dk/1sa/24sa/7g)
- [x] SwiftUI sayfaları: Overview (Charts + sağlık), Processes, Storage, Hardware, Security, Uninstaller + mevcut Cleaner/History
- [x] Sidebar grupları + rozetler + güvenlik notu; QA için `MACSUITE_SECTION` ortam değişkeni
- [x] Release paket: `dist/MacSuite.app` (ad-hoc imza, ikon, 1120×740 pencere)
- [x] Testler: **17/17 geçti** (8 temizlik + 9 yeni modül testi)
- [x] Dokümanlar: PROJECT_OVERVIEW, ARCHITECTURE, ROADMAP, FEATURES, TASKS, SECURITY, TESTING, CHANGELOG, API_COMPATIBILITY

## 🔄 Devam Eden / Bilinen Sorunlar
- [ ] **Rapor bölümleri taranmamışsa atlanır:** Depolama ve Başlangıç bölümleri yalnızca o sayfalar daha önce taranmışsa rapora girer (Raporlar sayfasında "Atlanır" olarak görünür).
- [ ] **Rapor üretimi yük altında yavaşlayabilir:** Donanım/güvenlik verileri tazelenirken `system_profiler`/güvenlik komutları çalışır (yüksek yük altında birkaç saniye).
- [ ] **Karantina diskte yer kaplar:** Karantinadaki öğeler kalıcı silinene kadar yer tutar; otomatik yaş bazlı temizleme yoktur. Geri yükleme, özgün konumda aynı adlı dosya varsa güvenlik gereği reddedilir (`destinationExists`). Duplicate Finder ve Uygulama Kaldırıcı henüz Çöp Kutusu'na taşır (karantina entegrasyonu sıradaki görevlerde).
- [ ] **Geçmiş arşivi sınırlı:** Temizlik/denetim kayıtları son 100 kayıtla, metrikler 7 günle sınırlı; tam "önceki sistem durumu" anlık görüntü arşivi yok.
- [ ] **Duplicate Finder benzer fotoğraf tespiti yok:** yalnızca birebir aynı içerik (SHA-256); perceptual hash Faz 2 kapsamında.
- [ ] **APFS klonları:** paylaşılan bloklar nedeniyle kazanılabilir alan üst sınırdır; public API'de dosya bazlı paylaşılan blok bilgisi yok.
- [ ] **Duplicate Finder tek klasör tarar:** çoklu kök ve paket içi tarama opsiyonu yok; paketler (.app, .photoslibrary) atlanır.
- [ ] **Başlangıç taraması birkaç saniye sürebilir:** `codesign` kontrolleri 6 eşzamanlılıkla paralel yapılır; sistem yükü yüksekken 5–10 sn. İlk yüklemede "Taranıyor…" gösterilir.
- [ ] **Başlangıç BTM kayıtları salt okunur:** Giriş/Arka Plan öğeleri `sfltool dumpbtm` ile listelenir; açma/kapama yalnızca kullanıcı LaunchAgent'ları için MacSuite'ten yapılabilir (BTM için Sistem Ayarları'na yönlendirilir).
- [ ] **Depolama taraması büyük dizinlerde yavaş:** `du -sk` + eşzamanlılıkla hızlandırıldı; yine de sistem yükü yüksekken (load avg > 50) 10–25 sn sürebiliyor. Tarama arka planda; ilerleme yüzdesi/iptal yok.
- [ ] **24 sa / 7 gün grafikleri başlangıçta boş:** dakikalık örnekler biriktikçe dolar (tasarım gereği); uygulama arka planda sürekli açık değilse sadece açık olduğu süreler kaydedilir.
- [ ] **Sistem uygulamaları varsayılan gizli:** Apple imzalı `/Applications` uygulamaları (Xcode, Safari) `isSystem` sayılır; "Sistem uygulamalarını göster" ile görünür.
- [ ] **Disk modeli boş görünebiliyor:** `diskutil -plist` bazı SATA SSD'lerde `DeviceModel` döndürmüyor; IOKit `IOBlockStorageDevice` fallback'i Faz 2.
- [ ] **Bellek "Boş" değeri:** total − used − cached; Activity Monitor'ün "Boş" tanımıyla küçük farklar olabilir.
- [ ] **GPU kullanımı / sıcaklık / fan:** API/SMC kısıtı; dürüstçe "desteklenmiyor" gösteriliyor. Menü çubuğunda GPU seçilirse "GPU —" görünür.
- [ ] **Menü çubuğu etiketi sık güncelleniyor:** Varsayılan 2 sn; 1 sn seçilirse CPU tüketimi hafif artar (yalnızca `SystemMonitor.sample()`, süreç taraması yok).
- [ ] **Uygulama içi UI otomasyon testi yok:** sayfalar gerçek çalışan uygulamada ekran görüntüleriyle doğrulandı; otomatik UI testi Faz 2.
- [ ] **Yalnızca Intel iMac'te test edildi:** Apple Silicon ve harici disk senaryoları test edilmedi.

## 🎯 Sıradaki Öncelikli Görevler
1. İngilizce çeviriyi tamamla (içerik metinleri, ipuçları, onaylar) — şu an beta: gezinme, Ayarlar, menü çubuğu, sayfa başlıkları
2. MaintenanceEngine: DNS cache temizliği (uygun komut), Spotlight durumu, APFS snapshot listesi, disk doğrulama (onaylı)
3. Security Auditor genişletme: güncelleme durumu, imzasız uygulamalar, TCC izin özeti (kamera/mikrofon/Accessibility/Full Disk Access)
4. İşlemler: uygulama bazında gruplama, alt süreç ağacı, yeniden başlatma
5. Duplicate Finder: perceptual hash ince ayarı (kullanıcı eşiği), benzer fotoğraflar için küçük resim önizlemesi
6. Raporlara karantina + sistem geçmişi bölümleri ekleme
7. UI otomasyon testleri (XCUITest benzeri veya durum tabanlı snapshot testleri)
