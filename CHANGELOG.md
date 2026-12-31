# Değişiklik Günlüğü

## [0.14.2] — 2026-12-31 — "Yüksek CPU düzeltmesi (izleme & yenileme)"
### Düzeltildi
- **Varsayılan canlı izleme aralığı 2 sn → 5 sn** (ana uygulama + menü çubuğu; Ayarlar'dan 1/2/5 seçilebilir). Süreç listesi her 2 turda bir (10 sn) örneklenir/yayınlanır; anlık CPU/bellek/disk/ağ 5 sn'de kalır.
- **Pencere kapanınca izleme duraklar:** `ContentView.onDisappear → AppModel.pauseMonitoring()`; pencere yeniden açılınca `resumeMonitoring()`. Menü çubuğu kendi hafif modeliyle çalışmaya devam eder.
- **Kalan sürekli animasyon kaldırıldı:** `LivePulseDot` artık statik (repeatForever yok); tüm arayüzde sürekli animasyon döngüsü bulunmuyor.
- **Başlangıç taraması düşük önceliğe alındı** (`Task.detached(priority: .utility)`), açılışta UI/CPU rekabeti azaltıldı.
- Ölçüm (release, Genel Bakış): `ps` kümülatif ortalaması ~%1,6; `top` örnekleri çoğunlukla tek hane, süreç örnekleme turunda kısa süreli tepe. Önceki sürümde kararlı ~%25–34 (eski instance 45%) idi.
- 60/60 test; sürüm 0.14.2 (build 30).

## [0.14.1] — 2026-12-30 — "Vurgu rengi seçici"
### Eklendi
- **Vurgu Rengi** (Ayarlar › Görünüm): Profil Vurgusu (varsayılan) / Şampanya / Safir / Gül / Zümrüt. `AccentChoice` + `settings.customAccent`; seçim anında `Palette.accent` (noktalar, seçimler, vurgu çizgileri, odak/aksiyon vurguları) değişir; `ContentView` kimliği vurgu rengini içerir, `UserDefaults`'ta kalıcı. Profilin gradyanları ve yüzeyleri korunur.
- 60/60 test; sürüm 0.14.1 (build 29).

## [0.14.0] — 2026-12-30 — "Akıllı Taraç Sonuç Ekranı"
### Eklendi
- **Akıllı Taraç Sonuçları (`SmartScanResultsView`):** tarama bitince otomatik açılan 760×640 cam sonuç ekranı; "Sonuçları İncele" düğmesiyle sonradan da açılabilir.
  - Özet kartları: Kazanılabilir alan, Çöp Kutusu, Büyük dosyalar (sayı + boyut), Seçili (öğe + boyut)
  - **Kategori kartları** (Önbellek / Log / Geliştirici / Çöp Kutusu): kategori seç/kaldır onay kutusu, güvenlik rozeti, öğe/seçili sayısı, toplam boyut, açılır-kapanır detay (genişleyen dosya satırları: ad, yol, ipucu, boyut, seçim)
  - **Büyük dosyalar** (≥500 MB) salt okunur liste + Finder'da Göster + "Depolama'da Aç" (max 12 satır + kalan sayısı)
  - **Tümünü Seç / Seçimi Temizle**, alt çubukta seçim özeti, Çöp Kutusu kalıcı silme uyarısı, Karantina açıklaması ve **"Seçilenleri İncele ve Temizle"** (mevcut onay → Karantina akışını başlatır)
  - Sonuç yoksa ortak `StateView`.
- 60/60 test; sürüm 0.14.0 (build 28).

## [0.13.1] — 2026-12-30 — "Liquid Glass arayüz keskinleştirmesi (iOS/macOS 26 dili)"
### Değişti
- **PageHeader** artık her sayfada yüzen bir **cam araç çubuğu** (floating glass toolbar): 22 pt köşe, ince ışıklı gradyan kenarlık, 14/12 pt iç boşluk; tüm sayfalarda başlık, ikon ve aksiyonlar tek cam şeritte toplanır.
- **Cam paneller (`glassCard`):** üst/alt kenarlık parlaklığı artırıldı (üç duraklı speküler rim) — daha keskin, daha premium Liquid Glass görünümü.
- **Kenar çubuğu seçim pill’i:** üstte ince beyaz speküler çizgi + şampanya tonlu ikincil glow; seçili satır cam yüzey gibi okunur.
- **Rozetler (Badge):** 9/4 pt kapsül boşluklarıyla daha rafine.
- 60/60 test; sürüm 0.13.1 (build 27).

## [0.13.0] — 2026-12-30 — "iOS temalı yeni profiller + keskin bar görünümü"
### Eklendi
- **3 yeni renk profili** (Ayarlar › Görünüm › Renk Profili, menü seçici):
  - **Midnight Sapphire:** gece çeliği + buz mavisi safir vurgu (soğuk, keskin iOS görünümü)
  - **Rose Titanium:** titanyum grisi + gül altını vurgu
  - **Emerald Slate:** arduvaz + zümrüt/adaçayı vurgu
- Her profil kendi `ThemeToneSpec` setine, gradyanlarına, sidebar ikon tonlarına, grafik/treemap renklerine ve `Palette.accent` vurgusuna sahip; tema değişimi anında tüm arayüz + menü çubuğu paneline yansır.
- `GradientProgressBar` keskinleştirildi: dolgu ucunda parlak bitiş çizgisi (specular edge), üst gloss ve ince ray çerçevesi — tüm temalarda bar görünümü daha premium.
- 60/60 test; sürüm 0.13.0 (build 26).

## [0.12.2] — 2026-12-30 — "Örnekleme yükü azaltma"
### Değişti
- **ProcessManager `pathCache`:** 700+ PID için her örnekte `proc_pidpath` çağrısı yapılmıyor; yol PID başına önbelleğe alınır (1000 üzerinde bayat kayıt temizlenir).
- **AppModel izleme döngüsü:** süreç listesi her 2. turda örneklenir (varsayılan 2 sn Aralık'ta 4 sn); arada `processes` yayınlanmaz, UI gereksiz yenilenmez. Sistem anlık görüntüsü (CPU/bellek/disk/ağ) 2 sn'de kalır.
- 60/60 test; sürüm 0.12.2 (build 25).

## [0.12.1] — 2026-12-30 — "Idle CPU optimizasyonu (tamamen statik zemin)"
### Değişti
- `AppBackdrop` artık **tamamen statik**: kalan tek opaklık animasyonu da kaldırıldı; cam panellerin (`ultraThinMaterial`) her karede yeniden kompozitlenmesi önlendi.
- `HealthOrb` kesikli dış çemberinin sürekli 28 sn'lik rotasyonu kaldırıldı (statik kesikli halka). Yay/geçiş animasyonları yalnızca kullanıcı etkileşiminde çalışır.
- Release ölçümü: başlangıç taraması bittikten sonra `top` anlık CPU örneği **%0,0** (aktif tarama sırasında geçici yükselme normal; taramalar arka planda). Süreç örneklemesi 2 sn'de bir, bellek ~100 MB.
- 60/60 test; sürüm 0.12.1 (build 24).

## [0.12.0] — 2026-12-30 — "Performans & akıcılık optimizasyonu + İngilizce 1. dilim"
### Performans
- **Tema bellek/CPU optimizasyonu:** `ThemeProfile.toneSpec` her `BrandPalette` erişiminde ~30 yeni `Color` üretiyordu; `ThemeToneSpecs` ile profil başına bir kez oluşturulan önbelleğe alındı. `BrandPalette` erişimleri artık yalnızca switch + önbellek döndürür (SwiftUI gövde değerlendirmelerinde büyük azalma).
- **AppBackdrop:** 4 büyük gradyan katmanının sürekli offset/scale/opacity animasyonları kaldırıldı; statik ışıltılar + yalnızca tek katmanda 12 sn'lik hafif opaklık “nefes”i (reduce-motion uyumlu). Tam ekran yeniden çizim yükü azaldı.
- **Canlı nokta:** Genel Bakış'taki 30 fps `TimelineView` yerine tek katmanlı, `withAnimation` tabanlı `LivePulseDot` (reduce-motion uyumlu). Sürekli gövde yeniden değerlendirmesi kaldırıldı.
- **ProcessManager:** 700+ süreçte her PID için 16 KB `pathBuffer` yeniden ayrılıyordu; tampon döngü dışına alındı (tekrar kullanım).
- **SystemMonitor:** `MTLCreateSystemDefaultDevice()` her örnekte çağrılıyordu; GPU adı `lazy` önbelleğe alındı.
- **HealthOrb:** tik halkası Canvas'ı `rendersAsynchronously: true` ile çizilir.
- **StorageTreemap:** hover sırasında `squarify` yerleşimi her fare hareketinde yeniden hesaplanıyordu; bir kez hesaplanan `tiles` kullanılır.
### İngilizce kapsam (1. dilim)
- Temizlik (Dashboard) ve Temizlik Özeti (`CleanSummaryView`) metinleri `L()` ile çift dilli.
- Sürüm 0.12.0 (build 23); 60/60 test; QA smoke 5/5.

## [0.11.2] — 2026-12-30 — "İngilizce kapsam genişletme (1. dilim)"
### Değişti
- Temizlik (Dashboard) sayfası ve Temizlik Özeti (`CleanSummaryView`) metinleri `L()` ile çift dilli hale getirildi: istatistik kartları, disk kullanımı, öğe listesi başlıkları, boş/taranıyor durumları, alt aksiyon çubuğu, özet başlığı/satırları ve kapat düğmesi.
- Sürüm 0.11.2 (build 22); 60/60 test. Tam İngilizce kapsam için diğer sayfalar sonraki dilimlerde.

## [0.11.1] — 2026-12-30 — "Dağıtım hattı + QA duman testi"
### Eklendi
- `scripts/make-app.sh`: `MACSUITE_SIGN_IDENTITY` ile **Developer ID** imzası desteği (hardened runtime + timestamp + `Support/MacSuite.entitlements` boş entitlement seti + `codesign --verify --deep --strict`); varsayılan hâlâ yerel ad-hoc imza.
- `scripts/notarize.sh`: ön koşulları (Developer ID + `notarytool` keychain profili) doğrular, DMG üretir, `xcrun notarytool submit --wait` → `stapler staple/validate` → `spctl` değerlendirmesi yapar. Sertifika/kimlik bilgisi olmadan çalışmaz ve açık hata verir.
- `scripts/qa-smoke.sh`: `swift test` + `temizmac scan --category developer` salt-okunur CLI kontrolü + debug uygulamasını 5 kritik sekmede (overview, settings, privacy, processes, storage) başlatıp süreç canlılığını doğrular; logları `$TMPDIR/macsuite-qa` altına yazar.
- Sürüm 0.11.1 (build 21); 60/60 test; DMG yeniden üretildi.

## [0.11.0] — 2026-12-30 — "Faz 6: Bakım Denetimleri + DMG paketi"
### Eklendi
- **Core `MaintenanceEngine`:** salt okunur bakım raporu — Spotlight durumu (`mdutil -s /`), yerel APFS anlık görüntüleri (`tmutil listlocalsnapshots /`), DNS önbelleği ve disk doğrulaması için dürüst “yönetici/araç gerekir” kartları + komut/araç ipucu. Kabuk kullanılmaz, yetki yükseltilmez, hiçbir şey silinmez; parser’lar test edilebilir, komut çalıştırıcı enjekte edilebilir.
- **Sistem İzleyici › Bakım sekmesi:** Süreçler / Bellek / Bakım cam segmenti; durum rozetleri (Uygun / Dikkat / Otomatik değil), sabit renkli ikonlar, komut ipuçları (panoya seçilebilir), `StateView` yükleme durumu ve “Yeniden Denetle”.
- **DMG paketleme:** `scripts/make-dmg.sh` — uygulamayı derler, `dist/MacSuite-<sürüm>.dmg` (Applications kısayollu, UDZO) üretir. Ad-hoc imzalıdır; **Developer ID imzalama/notarization** bu ortamda Apple Developer sertifikası olmadığı için yapılmamıştır (dürüstçe belgelenir).
- **2 yeni test** (`MaintenanceTests`: Spotlight/anlık görüntü parser’ları; enjekte runner ile 4 gerçek denetim ve yalnızca `mdutil`/`tmutil` çağrıldığı) → toplam **60 test**.
- Sürüm 0.11.0 (build 20).

## [0.10.0] — 2026-12-30 — "Faz 5: Ayarlar 2.0 + Hariç Klasörler + Tanılama"
### Eklendi
- **Ayarlar 2.0 — Genel:** **Başlangıçta aç** (`SMAppService.mainApp.register/unregister`); durum `requiresApproval/notFound` için dürüst mesaj (paketlenmemiş debug çalışmasında “yalnızca paketlenmiş uygulamada çalışır” uyarısı görünür).
- **Temizlik Tercihleri:** “Temizlik sonrası özeti göster” (kapalıysa özet ekranı yerine kısa bilgi bildirimi; onay diyalogları her zaman zorunlu) ve **Hariç Klasörler** (`settings.excludedFolders`): `NSOpenPanel` ile klasör ekleme, kaldırma, tilde ile gösterim. Hariç klasörlerin altındaki öğeler `AppModel.filteringExcluded` ile hem normal taramadan hem Akıllı Taraç sonuçlarından çıkarılır; dosyalara dokunulmaz.
- **Gelişmiş & Tanılama:** gerçek sürüm/build, macOS sürümü + mimari, temizlik/denetim/karantina/hariç klasör sayıları, veri yolları; **Tanılamayı Kopyala** (panoya gerçek metin, “Kopyalandı” geri bildirimi), **Loglar Klasörü** ve **Veri Klasörü** düğmeleri (`NSWorkspace.open`); Full Disk Access/Accessibility/yönetici yetkisi istenmediğine dair açıklama.
- Ayarlar sayfası Genel → Görünüm → İzleme & Menü Çubuğu → Güvenlik & Temizlik → Temizlik Tercihleri → Gelişmiş & Tanılama → Hakkında sırasına getirildi.
- Ayarlar ekran görüntüsüyle doğrulandı (Genel kartı, başlangıçta aç uyarısı, Görünüm ve İzleme kartları); 58/58 test; sürüm 0.10.0 (build 19).

## [0.9.0] — 2026-12-30 — "Faz 4: Sistem İzleyici + Başlangıç cilası + sınırlı Gizlilik"
### Eklendi
- **Sistem İzleyici hub'ı:** Kenar çubuğunda “İşlemler” → **Sistem İzleyici** (`waveform.path.ecg`). Sayfa başlığındaki cam segment kontrol ile **Süreçler / Bellek** sekmeleri. Bellek sekmesi: Kullanılan/Baskı/Swap kartları, son 2 dakikanın canlı bellek grafiği (Charts, GB), Wired/Sıkıştırılmış/Önbellek/Boş çipleri, en çok bellek kullanan 6 işlem ve “sahte RAM temizliği yapılmaz” dürüst notu.
- **Başlangıç cilası:** `StartupRow` artık çalıştırılabilir dosya `.app` paketi içindeyse uygulamanın gerçek simgesini (`NSWorkspace.icon(forFile:)`) gösteriyor; yoksa asil renkli ikon karosuna düşüyor.
- **Sınırlı Gizlilik merkezi (`PrivacyView` + `PrivacyScanner`):** Yalnızca bilinen tarayıcıların (`Chrome, Edge, Brave, Arc, Firefox, Safari`) `~/Library/Caches` altındaki önbellek klasörlerini ölçer; **çerez, geçmiş, parola, oturum token'ı ve profil verilerine erişmez**. Özet kartları (taranabilir önbellek, erişilebilir tarayıcı, dokunulmaz veri), “Korunan sınır” açıklaması, tarayıcı satırları (erişilebilir / yüklü değil / erişim yok / boş), isteğe bağlı **Karantinaya Taşı** (onaylı; `SafetyPolicy` doğrulaması + `QuarantineStore`, audit `privacy.quarantine`) ve dürüst TCC/Safari notu.
- Kenar çubuğuna **GİZLİLİK** grubu eklendi; 17 satır 740 pt'ye sığacak şekilde satır yüksekliği/boşluklar sıkıştırıldı.
- **1 yeni test** (`PrivacyScannerTests`: yalnızca bilinen önbellek ölçümü, eksik tarayıcı dürüst durumu) → toplam **58 test**.
- Gizlilik ve Sistem İzleyici ekran görüntüleriyle doğrulandı (Chrome 745 MB, 2/6 erişilebilir; Kenar çubuğu 17 satır + footer sığdı); sürüm 0.9.0 (build 18).

## [0.8.0] — 2026-12-30 — "Faz 3: Depolama 2.0 + Uygulama Yöneticisi 2.0"
### Eklendi
- **Depolama kategori içi inceleme:** `StorageAnalyzer.detail(for:maxEntries:maxChildren:)` bir kategorinin doğrudan altındaki dosya/klasörleri gerçek boyutlarıyla (`du -sk` / allocated size) listeler; symlink’leri atlar, ilk 48 öğeyi inceler, erişim yoksa dürüstçe “Erişim yok” mesajı döner. Depolama sayfasındaki her kategori satırında **İncele** düğmesi ile `StorageCategoryDetailSheet` açılır: klasör/dosya satırları, boyut, değiştirilme tarihi, **Finder’da Göster** ve salt-okunur açıklama. Yükleniyor / erişim yok / öğe yok durumları `StateView` ile.
- **Uygulama Yöneticisi 2.0:** uygulama listesi artık **sıralanabilir** (Boyut / İsim / Tarih — `AppSortOrder`, cam segment kontrol) ve arama + sistem filtresi korunur; yükleme/boş sonuç durumları `StateView` ile. Her satırda **İncele** düğmesi.
- **Uygulama Detay sayfası (`UninstallDetailSheet`):** büyük uygulama simgesi, sürüm/bundle ID/yol, uygulama boyutu, değiştirilme tarihi, artık dosya sayısı + toplam; **kaldırılacak kapsam** listesi (tür, yol, boyut) arka planda `AppUninstaller.plan(for:)` ile hesaplanır; Çöp Kutusu / Karantina tercihine göre açıklama; sistem uygulamalarında koruma rozeti; “Kaldır…” onay akışını başlatır.
- **2 yeni test** (`StorageDetailTests`: gerçek çocuklar + boyut sıralaması + symlink atlama; `maxEntries/maxChildren` sınırı + olmayan klasör erişilemez) → toplam **57 test**.
- Uygulamalar sayfası cam sıralama kontrolü ve `StateView` ile ekran görüntüsünde doğrulandı; sürüm 0.8.0 (build 17).

## [0.7.0] — 2026-12-30 — "Akıllı Komuta Merkezi" (Faz 0–2)
### Eklendi
- **Core — `RecommendationEngine`:** gerçek tarama verisinden (`ScanReport`, büyük dosyalar, yinelenen tarama sonucu, karantina) öncelikli temizlik önerileri üretir; her öneride başlık, açıklama, gerçek depolama etkisi, öğe sayısı, hedef ve ikon vardır. Bayat öğe notu (7 gün+) gerçek `modifiedAt` verisinden gelir; boş kategoriler için öneri üretilmez.
- **Core — `SmartScanCoordinator`:** aşamalı, iptal edilebilir Akıllı Taraç — Hazırlanıyor → Uygulama önbellekleri → Log dosyaları → Geliştirici önbellekleri → Çöp Kutusu → Büyük dosyalar (≥500 MB) → Sonuçlar derleniyor. Aşama, ilerleme oranı, bulunan öğe/bayt, süre raporlanır; yapay gecikme yoktur.
- **Genel Bakış — Akıllı Öneriler + Son Aktiviteler:** gerçek veriden 4’e kadar öneri satırı (ikon, başlık, açıklama, etki rozeti, incele aksiyonu) ve geçmiş + denetim kaydından birleşik son aktivite akışı (temizlik, Akıllı Taraç, rapor, karantina, kaldırma…); tıklayınca ilgili sayfaya gider.
- **Akıllı Taraç UI:** Temizlik sayfasında aşama adımları (tamamlandı/aktif/bekliyor), ilerleme çubuğu, canlı “öğe · boyut”, yüzde ve **İptal** düğmesi; tamamlanınca özet şeridi (süre, kazanılabilir alan, büyük dosyalar, öğe sayısı). `MACSUITE_SMART_SCAN=1` QA kancası.
- **Genel Bakış hızlı aksiyonu:** “Akıllı Taraç” altın çerçeveli birincil karo olarak öne çıkar; Temizlik sayfası hero’sunda **Akıllı Tara / Tümünü Seç / Hızlı Tara** aksiyonları.
- **Faz 0 temeli:** yeni `Components.swift` (`StateView` ortak boş/hata durumu, `SmartScanProgressCard`, `SmartScanResultStrip`, `recommendationColors`); tipografi sadeleştirildi — `PageHeader` 48 pt ikon + 27 pt SF Pro bold başlık, `StatCard` 21 pt semibold, butonlar 12–12.5 pt semibold.
- **4 yeni test** (`SmartScanTests`: öneri sıralaması/gerçek veri, boş sistem + karantina önerisi, aşamalı tarama gerçek öğeler + ilerleme, iptal) → toplam **55 test**.
- Genel Bakış (öneriler + aktivite), Temizlik (Akıllı Taraç kartı + hero) ekran görüntüleriyle doğrulandı; sürüm 0.7.0 (build 16).

## [0.6.0] — 2026-12-30 — "Command Center" (derinlikli Genel Bakış + Temizlik deneyimi)
### Değişti
- **Genel Bakış** baştan tasarlandı — artık bir komuta merkezi:
  - **Hızlı Aksiyonlar şeridi:** Temizle (temizlenebilir boyut), Yinelenenler (aday sayısı), Karantina (öğe/boyut), Sistem Geçmişi (kayıt sayısı) — hover’da yükselen cam karolar.
  - **Hero:** 72 tikli skor halkası + dönen kesikli çember + yay ucunda ışıklı nokta + cam iç disk içeren yeni `HealthOrb`; etkenler artık ceza rozetli cam satırlar; sağda sparkline’lı / ilerleme çubuklu 2×2 canlı çipler (CPU sparkline, bellek doluluk, disk doluluk, ağ sparkline).
  - **Grafikler:** özel `GlassSegmentedControl` (kayan şampanya pill), ortalama/tepe rozetleri, kesikli ortalama çizgisi, 5 kademeli Y ekseni, koyu cam plot alanı; altta Ağ Giriş / Disk G/Ç / İşlem / Çalışma süresi canlı şeridi.
  - **Metrik kartları:** 8 çekirdekli etiketli bar ızgarası + 3 yük ortalaması çipi; bellek/disk için 3’lü cam metrik çipleri (sıkıştırılmış, swap, boş; okuma, yazma, SMART); ağ kartında canlı indirme sparkline’ı; GPU’da VRAM/Metal rozetleri + dürüst “ölçülemiyor” çipleri; sistem kartında güvenlik çipi.
  - **En Yoğun İşlemler:** sütun başlıkları, sıra renkleri (şampanya/gümüş/çelik/grafit), hover satır vurgusu, ayrı bellek ve CPU bar+değer sütunları; ilk 6 işlem.
- **Temizlik / kategori sayfaları:**
  - Temizlik sayfasına **Temizlik Özeti** kahramanı: büyük temizlenebilir boyut, güvenli rozeti, disk doluluk halkası (%98), kategori kırılımı (Önbellek/Log/Geliştirici/Çöp Kutusu), “Yeni Tarama” ve “Tümünü Seç” butonları.
  - Kategoriye özel sayfalara (Önbellek, Loglar, Geliştirici, Çöp Kutusu) ikonlu **kategori kahramanı** (güvenlik rozeti, boyut, öğe sayısı).
  - Temizlik sayfasında 4’lü **kategori karosu** ızgarası (tıklayınca ilgili sayfaya gider).
  - Seçim onay kutuları ve satır vurguları sistem mavisinden şampanya vurgusuna çevrildi.
- **Kenar çubuğu:** marka başlığında sürüm kapsülü; bölüm başlıklarında ince gradyan çizgi; alt bilgi artık **canlı CPU/RAM mini barları** + Ayarlar dişlisi (sürüm tooltip’te). 16 bölüm 740 pt’de kalıyor.
- **Yeni bileşenler (`Theme.swift`):** `SparklineView` (dolgulu mini çizgi grafik), `GlassSegmentedControl` (kayan seçim pill’i); Geçmiş sekmeleri de bu kontrole geçti.
- Genel Bakış (Noir & Champagne + Pure Graphite) ve Temizlik sayfaları ekran görüntüleriyle doğrulandı; 51/51 test; sürüm 0.6.0 (build 15).

## [0.5.2] — 2026-12-30 — "Pure Graphite" renk profili
### Eklendi
- **Renk Profili** seçimi (Ayarlar › Görünüm): **Noir & Champagne** (varsayılan; füme + düşük doygunluklu mücevher tonları) ve **Pure Graphite** (yalnızca grafit/çelik/gümüş + tek şampanya vurgusu; yan renkler tamamen nötr).
- `ThemeProfile` + `AppSettings.themeProfile` (`settings.themeProfile` anahtarı, `UserDefaults`): `ThemeToneSpec` ile tüm `BrandPalette` tonları/gradyanları profile göre hesaplanır; seçim anında tüm arayüz yeniden çizilir (`.id(language-profile)`), yeniden başlatma gerekmez.
- **Pure Graphite** görünümü: ⌘ logosu, seçili satır pill’i, sağlık halkası, ana aksiyon butonları, Özet/Depolama/Temizlik/Önbellek/Yinelenenler ikonları ve Ayarlar başlığı şampanya; diğer tüm ikonlar, gradyanlar, grafikler ve arka plan ışıltıları grafit/çelik/gümüş. Durum renkleri semantik olarak kalır (adaçayı/şampanya/lal).
- QA: `MACSUITE_THEME_PROFILE=graphite|noir` ortam değişkeni açılış profilini zorlar (kalıcı yazmaz).
- Genel Bakış (her iki profil) ve Ayarlar (profil seçici) ekran görüntüleriyle doğrulandı; 51/51 test; sürüm 0.5.2 (build 14).

## [0.5.1] — 2026-12-30 — "Noir & Champagne" (asil renk paleti)
### Değişti
- Rengârenk palet geride bırakıldı: **gece/grafit zemin + füme cam + şampanya altını vurgu** ve düşük doygunluklu mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz). Yeni `BrandPalette` tonları (`silver`, `steel`, `slate`, `sapphire`, `plum`, `rose`, `sage`, `jade`, `champagne`, `bronze`, `garnet`, `graphite`) ve metalik gradyanlar (`quartz`, `obsidian`, `sunset = şampanya→bronz`, `cool = çelik→arduvaz`…).
- **Arka plan:** 6 renkli aurora yerine 4 sakin ışıltı — füme çelik (sol üst), şampanya (sağ üst), füme erik (sağ alt), gece safiri (sol alt); düşük opaklık, üstte ince cam parıltısı, altta vinyet. Açık tema sıcak inci/ivory tonlarına çevrildi.
- **Vurgu:** seçili kenar çubuğu satırı artık bölüm rengine göre değil, tek bir **şampanya altını** cam pill ile vurgulanıyor; ⌘ logosu şampanya→bronz; ikon karolarının glow yoğunluğu ve cam kartların renk tonu azaltıldı (daha az doygun, daha asil).
- **Kenar çubuğu ikonları** iki aileye indirildi: çoğunlukla grafit/çelik ve şampanya/bronz; yalnızca Güvenlik (adaçayı), Karantina (füme teal), Çöp Kutusu (lal/gül) düşük doygun aksanlar. Donanım, Raporlar, Temizlik, Başlangıç, Güvenlik, Özet ekranlarındaki sistem renkleri bu palete taşındı.
- **Semantik renkler:** başarı adaçayı, uyarı şampanya, tehlike füme lal, bilgi füme mavi. Menü çubuğu paneli de aynı gece/şampanya zeminine geçirildi; ana buton şampanya gradyanı.
- Sürüm 0.5.1 (build 13); 51/51 test; Genel Bakış, Ayarlar, Donanım ekran görüntüleriyle doğrulandı.

## [0.5.0] — 2026-12-30 — "Liquid Glass + Tüm Faz 2 Görevleri"
### Tasarım — iOS 26 esintili “Liquid Glass”
- `Theme.swift` yeniden yazıldı: iOS sistem renkleri dengesinde canlı palet (mint, camgöbeği, mavi, indigo, menekşe, pembe, amber, mercan), 6 katmanlı kozmik aurora zemini (yavaş opaklık + ölçek/konum sürüklenmesi; “Hareketi Azalt”ta tamamen statik), üstten cam parıltısı ve alt vinyet.
- Cam paneller: `ultraThinMaterial` + renkli iç ışık (`tint`) + üst speküler parıltı + üç duraklı gradyan kenarlık + çift gölge (`glassCard(cornerRadius:tint:)`). `IconTile` radyal gloss, çift kenarlık ve renkli glow; `Badge` cam kapsül; `GradientProgressBar` cam parıltılı dolgu + yay animasyonu; `PageHeader` 56 pt ikon + ışıklı mikro etiket; `GradientButtonStyle` gloss + yaylı basma animasyonu; yeni ikincil `GlassButtonStyle` (`.glass`). `StatCard` hover’da yükseliyor.
- **Kenar çubuğu:** cam zemin + mor/mavi aurora + gradyan kenar çizgisi; seçili satır `matchedGeometryEffect` ile kayan, bölüm rengine göre tonlanan cam pill; marka logosu radyal parıltılı; alt bilgide dişli simgesiyle **Ayarlar** kısayolu. 16 bölüm 740 pt’ye sığar.
- **Sayfa geçişleri:** `ContentView`’de opaklık + hafif ölçek geçişi (0,28 sn), dil değişiminde içerik yenileme; tema seçimi `.preferredColorScheme` ile anında uygulanır.
- **Menü çubuğu paneli** Liquid Glass diline taşındı: koyu aurora zemin, cam istatistik kartı, gradyan ikon çipleri, gradyan metrik çipleri, cam/gradyan butonlar; TR/EN.
- Diğer tüm sayfalar (Genel Bakış, Temizlik, Depolama, Yinelenenler, Başlangıç, Karantina, Geçmiş, Raporlar, Ayarlar) yeni bileşenlerle ekran görüntüleriyle doğrulandı.

### Yeni Özellikler
- **Ayarlar sayfası** (`SettingsView` + `AppSettings`): tema (Sistem/Açık/Koyu), görünüm modu (Basit/Gelişmiş — Basit mod İşlemler, Başlangıç, Depolama, Donanım, Güvenlik sayfalarını gizler), dil (Türkçe / English beta: gezinme, Ayarlar, menü çubuğu ve sayfa başlıkları), canlı izleme aralığı (1/2/5 sn; ana izleyici her döngüde okur), **yalnızca menü çubuğunda çalış** (`NSApp.setActivationPolicy(.accessory/.regular)`), yinelenen ve uygulama kaldırma için **Karantina’ya taşı** tercihleri, hakkında/veri yolları. Tümü `UserDefaults` (`settings.*`) altında kalıcı.
- **Depolama — ilerleme, iptal, Treemap:** `TreemapLayout.squarify` (saf geometri, test edilebilir) + `StorageAnalyzer.scan(options:progress:isCancelled:)` (4’lü kategori grupları, büyük dosya aşaması, iptalde `nil`); `AppModel` `storageProgress` / `cancelStorageScan`; `StorageView` aşama + ilerleme çubuğu + **İptal** kartı; `StorageTreemapCard` Canvas ile orantılı gradyan karolar, etiketler, hover vurgusu ve renk lejantı (+ toplam 35 GB kategorik alan).
- **Duplicate Finder — benzer fotoğraflar + çoklu klasör:** `PerceptualHash.dHash` (CoreGraphics/ImageIO, 9×8 gri, 64 bit), `DuplicateGroupKind.similar`, `similarityBits`, `DuplicateScanResult.similarGroups` / `totalSimilarReclaimableBytes` / `similarFileCount`; `DuplicateScanOptions.detectSimilarImages`, `similarityThreshold` (varsayılan 10 bit), `similarImageMinimumSize` (64 KB). UI: çoklu kök listesi (`duplicateRoots`, ekle/kaldır/temizle/hızlı klasör çipleri, çoklu seçimli `NSOpenPanel`), 4 özet kartı, “Birebir Aynı (SHA-256)” ve “Benzer Fotoğraflar (dHash)” bölümleri; seçim/öneri her iki grupta çalışır.
- **Karantina entegrasyonu:** Ayarlar’daki tercihe göre Yinelenenler `DuplicateTrasher.moveToQuarantine` ile, Uygulamalar `AppUninstaller.uninstallToQuarantine(plan:)` ile Çöp Kutusu yerine geri yüklenebilir Karantina’ya taşır; onay metinleri, özet ekranları (“Karantinayı Aç”), audit log (`duplicates.quarantine`, `app.uninstall … → Karantina`) ve Karantina sayfası güncellenir. Varsayılan kapalıdır (Çöp Kutusu).
- **Başlangıç:** `StartupLoadAnalyzer` / `StartupLoadSummary` — etkin kullanıcı ajanları, Giriş/Arka Plan öğeleri, RunAtLoad/KeepAlive, eksik program, imzasız ve yayıncısı bilinmeyen öğelerden 0–100 yük puanı + seviye + gerekçeler; gerçek açılış süresinin public API ile ölçülemediği açıkça belirtilir. `StartupLoadCard` halka göstergesi. BTM (Giriş/Arka Plan) satırlarına **Sistem Ayarları** düğmesi (`x-apple.systempreferences:com.apple.LoginItems-Settings.extension`). `StartupManager.runProcessText` dış komutlara zaman aşımı kazandırdı (`sfltool dumpbtm` 8 sn, `codesign` 5 sn, `launchctl` 4–6 sn); yanıt gelmezse BTM bölümü atlanır, sayfa kilitlenmez.
- **Sistem geçmişi arşivi:** `SystemSnapshotRecord` + `SystemHistoryStore` (`~/Library/Application Support/MacSuite/system-history.jsonl`): sağlık, CPU, bellek, disk, swap, işlem sayısı, en yoğun işlem, donanım/macOS/SMART/pil özeti. `AppModel` ilk örnekte ve 2 dakikada bir kaydeder, 7 gün yükler. `HistoryView` sekmeleri: **Temizlik** (eski kayıtlar) ve **Sistem Geçmişi** (3 özet kartı, CPU + bellek Charts grafikleri, donanım bağlam çipleri, en yeni 40 anlık görüntü). QA: `MACSUITE_HISTORY_TAB=system`.
- **Testler:** `V05CoreTests` (10 test: Treemap oran/kenar, depolama ilerleme + iptal, dHash benzer/ayrık fotoğraf, çoklu kök, DuplicateTrasher karantina + hard link reddi, Uninstaller karantina + sistem koruması, başlangıç yük skoru, sistem geçmişi round-trip/filtre/limit) → toplam **51 test**.
- Sürüm 0.5.0 (build 12).

## [0.4.2] — 2026-12-30 — "Karantina (Geri Yüklenebilir Silme Arşivi)"
### Eklendi
- **Karantina** (`Quarantine.swift`): geri yüklenebilir silme arşivi. Öğeler `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` altında orijinal yolu, boyutu, kategorisi ve kaynağıyla `.meta.json` eşliğinde saklanır. `QuarantineStore`: `loadEntries`, `totalBytes`, `quarantine`, `restore`, `purge`, `purgeAll`. Yalnızca normal dosya ve klasörler kabul edilir; sembolik bağlantılar `lstat` ile reddedilir; taşıma sırasında hata olursa öğe geri konur.
- `CleanStatus.quarantined` + `CleanOptions.useQuarantine`: `Cleaner` Çöp Kutusu dışındaki öğeleri (önbellek/log/geliştirici) geri yüklenebilir karantinaya taşıyabilir. Çöp Kutusu kategorisi bu seçeneği yok sayar; kalıcı silme yine yalnızca `allowPermanentTrash` / açık onayla yapılır.
- **Karantina** sayfası (`QuarantineView`): toplam boyut/öğe/en eski kayıt kartları, arşivlenen öğe listesi (kategori ikonu, özgün yol, tarih/kaynak, boyut), tek tıkla **Geri Yükle**, çöp simgesiyle **kalıcı sil** ve başlıkta **Tümünü Kalıcı Sil**; boş durum; tüm kalıcı silmeler onay alert'i ister; kenar çubuğunda “Karantina” rozeti.
- Onay penceresi + denetim kaydı (`quarantine.restore`, `quarantine.purge`, `quarantine.purgeAll`).
- Temizlik akışı (UI) artık Çöp Kutusu dışındaki seçimleri **Karantina'ya taşır** (buton “Karantinaya Taşı”); Çöp Kutusu öğeleri seçiliyse kalıcı silme uyarısı korunur. Onay metni ve Temizlik Özeti karantina bilgisini gösterir; özetten “Karantinayı Aç” kısayolu.
- CLI: `temizmac clean --quarantine` (dry-run önizlemesi ve sonuç çıktısı karantinayı belirtir); Geçmiş sayfasında `archivebox` ikonu.
- Kenar çubuğu 16 satıra sığacak şekilde sıkıştırıldı (24 pt ikon, 30 pt satır) — 740 pt yükseklikte tüm bölümler ve alt bilgi görünür.
- **6 yeni test** (`QuarantineTests`: meta veri + taşıma, klasör kabulü/symlink reddi, geri yükleme + hedef çakışması, `purge`/`purgeAll`, `Cleaner` karantina + geçmiş, Çöp Kutusu’nun karantina seçeneğini yok sayması) → toplam **41 test**.
- Sürüm 0.4.2 (build 11).

## [0.4.1] — 2026-12-29 — "Geliştirici Temizliği"
### Eklendi
- **Geliştirici** temizlik kategorisi (`CleanCategory.developer`): yalnızca beyaz listedeki önbellek köklerinin doğrudan alt öğelerini tarar — Xcode `DerivedData`, `~/.npm/_cacache`, `~/.gradle/caches`, `~/.m2/repository`, `~/.pub-cache`, `~/.cargo/registry/cache`, `~/.bun/install/cache`.
- `SafetyPolicy.developerCacheRoots(home:)`: bu 7 kök whitelist'e eklenir; köklerin kendisi ve komşu klasörler (`~/.gradle/wrapper`, `~/.npm/_logs` vb.) reddedilir.
- Kenar çubuğunda “Geliştirici” sayfası (mor çekiç ikonu, cam kartlar, öğe ipuçları: “Gradle önbelleği — yeniden indirilebilir” vb.) ve rozet; CLI `--category developer` (diğer adlar: `dev`, `gelistirici`).
- Tarayıcıda büyük önbellekler için `du -sk` hızlı yol (`preferFastDiskUsage`) — npm/Gradle gibi binlerce dosyalı dizinlerde belirgin hızlanma.
- **2 yeni test** (`DeveloperCleanupTests`: whitelist taraması + komşu klasör reddi; enjekte Çöp Kutusu ile temizleme ve geçmiş kaydı) → toplam **35 test**.
- Gerçek tarama: bu Mac'te **7.6 GB / 20 öğe** (npm `content-v2` 3.0 GB, Gradle `9.3.1` 2.5 GB, pub `hosted` 1.2 GB, Gradle `modules-2` 892 MB…).
- Sürüm 0.4.1 (build 10).

## [0.4.0] — 2026-12-29 — "Cosmic Glass" (CleanMyMac seviyesi tasarım)
### Değişti
- Arayüz nihai premium tasarım diline taşındı: **derin kozmik gradyan zemin + aurora ışıltıları** (mint/camgöbeği sol üst, menekşe/mavi sağ üst, pembe/menekşe sağ alt; yalnızca opaklık animasyonu, “Hareketi Azalt”a saygılı), **cam paneller** (`ultraThinMaterial` + iç ışık + gradyan kenarlık + yumuşak gölge), **parlayan gradyan squircle ikon karoları** ve **gradyan dolgulu premium butonlar**.
- **Genel Bakış** yeniden tasarlandı: animasyonlu gradyan halkalı + dönen kesikli çemberli **Sağlık Orbu** (`HealthOrb`, 65/100), yanında durum başlığı + etken listesi, sağda 2×2 **hızlı istatistik çipleri** (CPU, Bellek, Disk, Ağ); gradyan çizgi/alan dolgulu iki grafik bloğu; gradyan ikonlu metrik kartları (yuvarlatılmış kalın sayılar, gradyan veri çubukları, ikonlu alt metrikler); sıra rozetleri gradyanlı “En Yoğun İşlemler”.
- **Kenar çubuğu:** kozmik arka plan üzerinde cam zemin, gradyan ⌘ marka karosu, her bölüm için özel gradyan ikon karosu (aqua, cool, royal, sunset, pinkViolet, green…), seçili satırda cam pill + parlayan ikon.
- Tüm sayfalarda `PageHeader` (54 pt gradyan ikon + ağır yuvarlatılmış başlık), `IconTile`, `Badge`, `StatCard`, `GradientProgressBar` ve cam kartlar yeni dile uyarlandı; Dashboard, Donanım, Raporlar, Depolama, İşlemler vb. ekran görüntüleriyle doğrulandı.
- Monokrom/teknik v0.3.5 denemesi geride bırakıldı (geçmiş changelog’da korunur). Açık/koyu tema dinamik token’larla desteklenir.
- Sürüm 0.4.0 (build 9); 33/33 test.

## [0.3.5] — 2026-12-29 — "Ciddi / Keskin Arayüz"
### Değişti
- Renkli aurora/gradyan denemesi terk edildi; **monokrom + tek sinyal vurgusu** tasarım dili: obsidyen grafit zemin, çok ince teknik ızgara arka plan, 1 px saç teli çerçeveli keskin paneller (12 pt köşe), düz yüzeyler.
- Açık/koyu tema için dinamik renk token'ları (`NSColor` dynamic provider): `Palette.canvas / sidebar / panel / tile / hairline / accent / success / warning / danger / info`. Tek vurgu sinyal mint; diğer renkler yalnızca semantik durumlarda.
- **Kenar çubuğu** yeniden tasarlandı: minimal ⌘ marka bloğu, tek renk ikonlar, seçili satırda ince aksan çubuğu + hairline çerçeve, sade monospaced rozetler, alt bilgi çizgisi.
- **Genel Bakış** yeniden tasarlandı: 48 tikli hassas ölçüm kadranı, keskin metrik kartları (monospaced sayılar, ince veri çubukları, hairline ayraçlar), sade çizgi grafikleri (CPU vurgu / bellek nötr), tablo düzeninde “En Yoğun İşlemler”.
- Tüm sayfalarda ortak `PageHeader` (aksant çizgi + mikro etiket + keskin başlık) ve `IconTile` (nötr karo + tek vurgu ikon); birincil butonlar tek renk (açık zemin/koyu metin). Dashboard (Temizlik), Depolama, Raporlar, İşlemler, Başlangıç ve diğer sayfalar yeni tasarım diline uyarlandı.
- Sürüm 0.3.5 (build 8).

## [0.3.4] — 2026-12-29 — "Raporlar"
### Eklendi
- **ReportBuilder / ReportDocument (MacSuiteCore):** Sistem, sağlık skoru + faktörler, anlık metrikler, donanım, güvenlik kontrolleri, depolama (kategoriler + büyük dosyalar), başlangıç öğeleri, en yoğun 15 işlem, temizlik geçmişi ve denetim kaydını tek bir sürümlü (`schemaVersion: "1.0"`) Codable rapora dönüştürür.
- **ReportExporter:** JSON (ISO8601, prettyPrinted + sortedKeys), CSV (tek dosyada `Bölüm,Öğe,Değer,Ayrıntı` uzun formatı; RFC 4180 kaçışı) ve kendi kendine yeterli HTML (gömülü CSS, açık/koyu tema, yazdırmaya uygun; tüm dinamik metinler HTML-kaçışlı).
- **Raporlar sayfası:** Rapora dahil edilecek bölümlerin canlı önizlemesi (Hazır / Atlanır rozetleri; taranmamış Depolama/Başlangıç bölümleri atlanır) ve JSON / CSV / HTML dışa aktarma düğmeleri (`NSSavePanel`, varsayılan dosya adı `MacSuite-Rapor-YYYYMMDD-HHmm.<uzantı>`).
- Dışa aktarma akışı: eksik donanım/güvenlik verileri arka planda tazelenir, rapor atomik yazılır, `audit.jsonl`'a `report.export` kaydı düşülür ve sonuç bilgi penceresiyle bildirilir.
- QA ortam değişkeni: `MACSUITE_EXPORT_REPORT=<dosya.html|json|csv>` açılışta raporu dışa aktarır.
- **3 yeni test** (toplam **33 test**).

## [0.3.3] — 2026-12-29 — "Duplicate Finder"
### Eklendi
- **DuplicateFinder (MacSuiteCore):** Boyut ön elemesi → ilk 64 KB SHA-256 → tam SHA-256 (CryptoKit) üç aşamalı yinelenen dosya tespiti. Büyük dosyalar öncelikli işlenir; paket klasörlerin (.app vb.) içine girilmez, sembolik bağlantılar ve (varsayılan) gizli dosyalar taranmaz.
- **Hard link farkındalığı:** `lstat` ile inode (`st_dev:st_ino`) karşılaştırması; aynı inode'un ek bağlantıları `isHardLinkCopy` olarak işaretlenir, fazla kopya sayılmaz ve kazanılabilir alana eklenmez. Yalnızca hard linklerden oluşan gruplar listelenmez.
- **`DuplicateTrasher`:** Yalnızca normal dosyaları (S_IFREG) Çöp Kutusu'na taşır; sembolik bağlantı ve hard link kopyalarını reddeder; hataları raporlar.
- **İptal edilebilir tarama + ilerleme** (`DuplicateScanProgress`: aşama, işlenen dosya sayısı).
- **Yinelenenler sayfası:** Klasör seçici (`NSOpenPanel`), hızlı klasörler (İndirilenler/Belgeler/Masaüstü/Resimler), en az boyut eşiği (100 KB / 1 MB / 10 MB), tarama ilerlemesi + İptal, özet kartları (grup, fazla kopya, kazanılabilir üst sınır), grup kartları (SHA-256 öneki, "Önerilen: sakla", hard link rozeti), önerilenleri seç / seçimi temizle, onaylı Çöp Kutusu'na taşıma, özet sheet'i ve audit log (`duplicates.trash`).
- Güvenlik uyarıları: bir gruptaki tüm kopyalar seçilirse onay penceresinde açık uyarı; APFS klonlarında kazanımın üst sınır olduğu bilgisi.
- QA ortam değişkeni: `MACSUITE_DUPLICATES_ROOT=<klasör>` açılışta taramayı başlatır.
- **5 yeni test** (toplam **30 test**).

### Sınırlar / dürüst notlar
- Benzer fotoğraf tespiti (perceptual hash) henüz yok; yalnızca birebir aynı içerik (SHA-256).
- APFS klonları paylaşılan bloklar nedeniyle gerçek kazanımı üst sınırdan düşük gösterebilir (public API'de dosya bazlı paylaşılan blok bilgisi yok).

## [0.3.2] — 2026-12-29 — "Menü Çubuğu"
### Eklendi
- **MenuBarExtra entegrasyonu:** Uygulama çalışırken menü çubuğunda canlı gösterge (`CPU % · RAM %` varsayılan; Ağ, Disk, GPU seçilebilir). Ana pencere kapansa da menü çubuğu öğesi uygulamayı ayakta tutar.
- **`MenuBarModel`:** Menü çubuğu için bağımsız, hafif örnekleme döngüsü (`SystemMonitor.sample()` yalnızca; süreç listesi taranmaz). Varsayılan 2 sn; 1 / 2 / 5 sn seçilebilir. Seçimler ve aralık `UserDefaults`'ta saklanır (`menuBar.metrics`, `menuBar.interval`).
- **`MenuBarPanel` (tıklanınca açılan canlı panel):** CPU, bellek/baskı, disk boş alan, ağ hızları, GPU adı (kullanım desteklenmiyor) + sağlık skoru; göstergeler için onay kutuları (CPU, Bellek, Ağ, Disk, GPU), yenileme aralığı seçici, "MacSuite'ı Aç" ve "Çıkış" düğmeleri.
- **`MenuBarSummary` (MacSuiteCore):** Menü çubuğu etiketi için kompakt biçimlendirme (CPU %, RAM %, ↓/↑ hız, disk boş alan, GPU —); birim testleriyle doğrulandı.
- **3 yeni test** (toplam **25 test**).
- `WindowGroup(id: "main")` + `openWindow(id: "main")` ile kapalı ana pencereyi menü çubuğundan yeniden açma.

### Değişti
- Uygulama sürümü 0.3.2 (build 5).
- `ARCHITECTURE`, `FEATURES`, `ROADMAP`, `TASKS`, `TESTING`, `SECURITY`, `API_COMPATIBILITY`, `PROJECT_OVERVIEW`, `README` güncellendi.

## [0.3.1] — 2026-12-29 — "StartupManager"
### Eklendi
- **StartupManager (MacSuiteCore):** Kullanıcı LaunchAgents (`~/Library/LaunchAgents`), devre dışı bırakılmış kopyalar (`~/Library/Application Support/MacSuite/DisabledLaunchAgents`), `/Library/LaunchAgents`, `/Library/LaunchDaemons`, Apple sistem öğeleri (opsiyonel) ve `sfltool dumpbtm` ile Giriş/Arka Plan Öğeleri taraması.
- Yayıncı/imza analizi (`codesign -dv`; kabuk betikleri `#!` hızlı yolu; `/System`, `/usr`, `/bin`, `/sbin` için Apple kısayolu) ve risk değerlendirmesi (imzasız, program eksik, yayıncı bilinmiyor, Apple).
- Güvenli ve geri alınabilir açma/kapama (yalnızca kullanıcı ajanları): devre dışı bırakma `launchctl bootout` + plist'i `DisabledLaunchAgents` klasörüne taşıma; etkinleştirme geri taşıma + `launchctl bootstrap`. Tüm işlemler onaylı ve audit loglu.
- `/Library` öğeleri (yönetici izni gerekir), Apple sistem öğeleri (korunur) ve BTM Giriş/Arka Plan öğeleri (Sistem Ayarları'ndan yönetilir) salt okunur.
- **Başlangıç** sayfası: özet kartları (etkin/toplam kullanıcı ajanı, yönetilebilir, uyarı), kategori filtresi (Tümü / Kullanıcı Ajanları / Sistem / Giriş-Arka Plan), arama, Apple sistem öğelerini gösterme anahtarı, satır başına açma/kapama anahtarı ve onay penceresi; kenar çubuğunda "Başlangıç" rozeti.
- `launchctl list` ve `sfltool dumpbtm` ayrıştırıcıları için birim testleri dahil **5 yeni test** (toplam **22 test**).
- İmza kontrolleri 6 eşzamanlılıkla paralel önceden hesaplanır (tarama süresi kısalır).

### Değişti
- Uygulama sürümü 0.3.1 (build 4).
- `sfltool`/`launchctl`/`codesign` API uyumluluk tablosuna eklendi.

## [0.3.0] — 2026-12-29 — "MacSuite — Faz 1"
### Eklendi
- Proje **MacSuite** adıyla yeniden yapılandırıldı: `MacSuiteCore`, `MacSuiteApp`, `temizmac`, `MacSuiteCoreTests`; paket `dist/MacSuite.app` (bundle `com.cagatay.macsuite`, ikon, 1120×740).
- **SystemMonitor:** CPU (toplam + çekirdek), RAM/swap/bellek baskısı, disk G/Ç hızı (IOKit), ağ hızı (getifaddrs), GPU (Metal), sistem bilgisi.
- **HealthCalculator:** ölçülebilir kriterlerden şeffaf sistem sağlığı skoru + gerekçeler.
- **ProcessManager:** libproc ile gerçek zamanlı süreç listesi; CPU (rusage v2), fiziksel bellek, thread, durum, başlangıç, yol; kritik/root/kendi süreç koruması; SIGTERM/SIGKILL.
- **StorageAnalyzer + DiskUsage:** `du -sk` tabanlı eşzamanlı kategori ölçümü (19 kategori), büyük dosya taraması, disk kartı.
- **HardwareDiagnostics:** CPU/GPU/VRAM/Metal/RAM/disk SMART/pil/ekranlar + sensör destek durumu.
- **SecurityAuditor:** FileVault, Firewall, Gatekeeper, SIP denetimi (salt okunur, önerili).
- **AppUninstaller:** uygulama listesi (eşzamanlı boyut hesabı), bundle ID/isim artık planı, onaylı Çöp Kutusu'na kaldırma, sistem/Apple koruması.
- **AuditLog** (`~/Library/Logs/MacSuite/audit.jsonl`) ve **MetricsHistoryStore** (`~/Library/Application Support/MacSuite/metrics.jsonl`) + ChartWindow (1dk/5dk/1sa/24sa/7g).
- SwiftUI sayfaları: **Genel Bakış** (Charts + sağlık), **İşlemler**, **Depolama**, **Donanım**, **Güvenlik**, **Uygulamalar**; yeni sidebar grupları (Sistem / Temizlik / Kayıtlar) ve rozetler.
- QA için `MACSUITE_SECTION` ortam değişkeniyle açılış sekmesi seçimi.
- 9 yeni birim testi (toplam 17) ve 9 proje dokümanı.

### Düzeltildi
- Temizlik tarayıcısı kendi `Logs/MacSuite` klasörünü artık hedef almıyor.
- SIP denetimi yalnızca ilk satırdaki genel durumu değerlendiriyor; "unknown (Custom Configuration)" alt satırlardaki "disabled" ifadeleriyle yanlışlıkla "SIP devre dışı" sayılmıyor.
- CLI (`temizmac`) ile uygulama binary adı çakışması giderildi (ürün adı `MacSuiteApp`).
- Büyük dizinlerde (Xcode.app, Android SDK) yavaş olan Swift enumerator tabanlı boyut hesabı yerine eşzamanlı `du -sk` kullanılıyor.

### Değişti
- Geçmiş dosyası konumu `~/Library/Logs/TemizMac` → `~/Library/Logs/MacSuite`.
- Uygulama adı/başlığı `TemizMac` → `MacSuite`; temizlik sayfası başlığı "Temizlik".

## [0.2.0] — 2026-12-29 — "TemizMac SwiftUI"
- SwiftUI arayüzü: kenar çubuğu, disk kartı, öğe seçimi, onay, temizlik özeti, geçmiş, ikon, `dist/TemizMac.app`.
- Temizlik geçmişi `history.jsonl`; güvenlik politikası ve Cleaner.

## [0.1.0] — 2026-12-29 — "TemizCore + CLI"
- `TemizCore`: SystemScanner, SafetyPolicy, Cleaner, HistoryStore.
- `temizmac` CLI: `scan`, `clean`, `history`, filtreler, `--dry-run`, `--yes`, `--permanent`, `--json`.
- 8 birim testi.
