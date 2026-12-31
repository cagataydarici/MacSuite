# MacSuite — macOS Ultimate System Suite

**Sürüm:** 0.14.2 (Yüksek CPU düzeltmesi + vurgu rengi + Akıllı Taraç Sonuç Ekranı + Liquid Glass + 5 tema) · **Tarih:** 31.12.2026
**Konum:** `/Users/cagatay/Documents/Varsayılan Proje`

Temizlik, disk analizi, işlem yönetimi, donanım izleme, güvenlik denetimi ve uygulama kaldırmayı tek bir yerel, native macOS uygulamasında birleştiren kişisel sistem yönetim paketi. Abonelik, lisans kilidi, reklam, telemetri veya ücretli API yoktur; tamamı çevrimdışı çalışır.

## 1. Mevcut Mac ve Geliştirme Ortamı Analizi

| Bileşen | Değer |
|---|---|
| Model | iMac20,2 (Quad-Core Intel Core i7, 3.6 GHz — i7-7700) |
| CPU | 4 fiziksel / 8 mantıksal çekirdek |
| Bellek | 48 GB RAM |
| GPU | AMD Radeon RX 480, 8 GB VRAM, Metal 2, PCIe x16 |
| Ekranlar | 2 × QG271, 1920×1080 (1080p FHD) |
| Disk | 239 GB SATA SSD (APFS volume ~223 GiB), SMART: Verified, dahili |
| Pil | Yok (masaüstü iMac, AC güç) |
| macOS | 15.7.5 (24G624), x86_64 |
| Güvenlik durumu | FileVault kapalı · Güvenlik duvarı kapalı · Gatekeeper açık · SIP: unknown (Custom Configuration) |
| Geliştirme ortamı | Swift 6.2.4, Xcode 26.3, macOS SDK 26.2, `swift-tools-version: 5.9`, hedef macOS 13+ |
| Disk doluluğu (analiz anı) | ~213–217 GB kullanılan / 223 GB, ~6–11 GB boş (%95–97) |
| Ağ | Sistem genelinde toplam indirme/yükleme (public API); uygulama bazlı ölçüm desteklenmiyor |

> Not: Analiz sırasında sistem yükü (load average) derleme/yoğun işlemler nedeniyle yüksekti; büyük dizin taramaları bu nedenle yavaş görünebilir. Tüm metrikler gerçek API'lerden okunur, tahmini değer üretilmez.

## 2. Temel Prensipler

1. Önce analiz, sonra işlem; kullanıcı onayı olmadan önemli dosya silinmez.
2. Sistem dosyalarına ve ayarlara zarar verilmez; TCC/SIP aşılmaya çalışılmaz.
3. Mümkün olduğunca Apple'ın resmi API'leri kullanılır (Mach, sysctl, IOKit, libproc, Metal, FileManager, Disk Arbitration/diskutil, SwiftUI/Charts).
4. Üçüncü taraf ücretli servis/API yok; uygulama çevrimdışı çalışır.
5. Sahte/tahmini metrik yok. Erişilemeyen değer "desteklenmiyor" olarak gösterilir.
6. Her önemli işlem öncesi/sonrası audit log tutulur (`~/Library/Logs/MacSuite/audit.jsonl`).
7. Desteklenmeyen donanım/özellikler açıkça belirtilir (API_COMPATIBILITY.md).

## 3. Teslim Edilenler (v0.5.0)

- **Genel Bakış (Canlı Dashboard):** CPU toplam + çekirdek barları, RAM (kullanılan/boş/sıkıştırılmış/swap/baskı), disk (boş alan + okuma/yazma hızı), ağ (indirme/yükleme hızı + toplam), GPU adı/VRAM, sistem bilgisi; **şeffaf sağlık skoru** (gerekçeli); **Charts** ile CPU ve bellek geçmişi (1 dk / 5 dk / 1 sa canlı; 24 sa / 7 gün dakikalık kalıcı örneklerden); en yoğun 5 işlem.
- **İşlemler (Process Manager):** libproc ile gerçek zamanlı 700+ süreç; PID, PPID, ad, yol, kullanıcı, iş parçacığı, CPU %, fiziksel bellek, durum, başlangıç zamanı; arama, sıralama; SIGTERM / SIGKILL (onaylı, audit loglu); kritik süreçler ve root süreçleri korumalı.
- **Başlangıç (StartupManager):** Kullanıcı LaunchAgents (etkin + devre dışı), `/Library` ajanları ve daemon'ları, Apple sistem öğeleri (opsiyonel), `sfltool dumpbtm` ile Giriş/Arka Plan Öğeleri; yayıncı/imza analizi (`codesign`), RunAtLoad/KeepAlive, yüklenme durumu; kullanıcı ajanlarını güvenli ve geri alınabilir açma/kapama (`launchctl bootout/bootstrap` + `DisabledLaunchAgents` klasörüne taşıma); sistem/root öğeleri salt okunur. **Başlangıç Yükü** kartı (`StartupLoadAnalyzer`): 0–100 puan, seviye ve gerekçeler (gerçek açılış süresi public API ile ölçülemez, açıkça belirtilir); BTM satırlarında **Sistem Ayarları** yönlendirmesi (`x-apple.systempreferences:com.apple.LoginItems-Settings.extension`).
- **Depolama (Storage Analyzer):** Disk alanı; 19 kategori (Android SDK, Simülatör, Gradle/npm/CocoaPods/Pub önbellekleri, Xcode DerivedData, iOS yedekleri, tarayıcı verileri, İndirilenler/Belgeler/…, Çöp Kutusu, Homebrew, Geçici, Loglar, Önbellekler); ≥500 MB büyük dosyalar (salt okunur). **Aşamalı ilerleme + İptal** (4’lü kategori grupları, büyük dosya aşaması; iptalde mevcut sonuç korunur) ve **Canvas Treemap (Alan Haritası)**: `TreemapLayout.squarify` ile orantılı gradyan karolar, etiketler, hover vurgusu, renk lejantı.
- **Donanım (Hardware Diagnostics):** Sistem/CPU/GPU (VRAM, Metal)/RAM/Disk (SMART, SSD, veri yolu)/Pil/Ekranlar + sensör destek durumu (SMC sensörleri dürüstçe "desteklenmiyor").
- **Güvenlik (Security Auditor):** FileVault, Güvenlik Duvarı, Gatekeeper, SIP — salt okunur denetim ve öneri; ayar değiştirmez.
- **Uygulamalar (App Uninstaller):** 70+ uygulama, gerçek boyutlar (`du -sk`, eşzamanlı), bundle ID ile artık dosya planı (Application Support, Preferences, Caches, Logs, Saved State, Containers, Group Containers, Launch Agents, HTTPStorages, WebKit, Application Scripts), onaylı kaldırma → Çöp Kutusu (Ayarlar’dan isteğe bağlı **Karantina’ya taşıma**: `uninstallToQuarantine`); sistem/Apple uygulamaları korumalı; kaldırma audit loglu.
- **Temizlik (Smart Cleaner — önceki TemizMac motoru):** Önbellek / Log / Geliştirici / Çöp Kutusu taraması, güvenlik politikası (whitelist, symlink reddi), onaylı temizlik → **Karantina** (geri yüklenebilir), özet, geçmiş. UI'da Çöp Kutusu dışındaki öğeler Karantina'ya taşınır; Çöp Kutusu öğeleri yalnızca açık onayla kalıcı silinir.
- **Menü Çubuğu (MenuBarExtra):** Liquid Glass panel — çalışırken menü çubuğunda canlı `CPU % · RAM %` (seçime göre Ağ/Disk/GPU); tıklanınca koyu aurora zeminli panelde cam istatistik kartı (CPU, bellek/baskı, disk, ağ, GPU), sağlık rozeti, gradyan metrik çipleri, 1/2/5 sn yenileme, "MacSuite'ı Aç" ve "Çıkış". **Yalnızca menü çubuğunda çalış** modu Dock simgesini gizler (`NSApp.setActivationPolicy(.accessory)`). Ana pencere kapansa da uygulama menü çubuğunda çalışmaya devam eder; hafif örnekleme süreç listesini taramaz.
- **Yinelenenler (Duplicate Finder):** **Çoklu klasör** (çipler, çoklu seçimli `NSOpenPanel`, hızlı klasör aç/kapat); birebir aynı dosyalar (boyut → ilk 64 KB → tam SHA-256) + **benzer fotoğraflar** (64 bit dHash, ≤ 10 bit fark, 64 KB üstü görseller); hard link farkındalığı (inode; ek alan sayılmaz, silinemez), symlink/paket reddi, 100 KB/1 MB/10 MB eşiği, iptal + ilerleme, 4 özet kartı, "Önerilen: sakla", kullanıcı seçimiyle onaylı Çöp Kutusu'na taşıma veya Ayarlar’dan **Karantina’ya taşıma**, özet sheet'i ve audit log. APFS klonları üst sınır olarak sunulur.
- **Ayarlar (v0.5.0):** Tema (Sistem/Açık/Koyu), görünüm modu (Basit/Gelişmiş; Basit mod ileri seviye sayfaları kenar çubuğundan gizler), dil (Türkçe / English beta: gezinme, Ayarlar, menü çubuğu, sayfa başlıkları), canlı izleme aralığı (1/2/5 sn), yalnızca menü çubuğunda çalışma, yinelenen/kaldırma için Karantina tercihleri, hakkında + veri yolları. Tümü yerel `UserDefaults` (`settings.*`).
- **Sistem Geçmişi Arşivi (v0.5.0):** `SystemSnapshotRecord` + `SystemHistoryStore` (`~/Library/Application Support/MacSuite/system-history.jsonl`); ilk örnek ve her 2 dakikada bir sağlık, CPU, bellek, disk, swap, işlem sayısı, en yoğun işlem ve donanım özeti (model, macOS, SMART, pil) kaydedilir; 7 gün saklanır. Geçmiş sayfasındaki **Sistem Geçmişi** sekmesinde 3 özet kartı, CPU + bellek Charts grafikleri, donanım bağlam çipleri ve en yeni 40 anlık görüntü listelenir.
- **Raporlar:** Sistem, sağlık, anlık metrikler, donanım, güvenlik, depolama, başlangıç, en yoğun 15 işlem, temizlik geçmişi ve denetim kaydını tek belgede birleştiren `ReportDocument` (schemaVersion 1.0); **JSON**, **CSV** (RFC 4180 kaçışlı) ve kendi kendine yeterli **HTML** (gömülü CSS, açık/koyu tema, kaçışlı içerik) dışa aktarma; Raporlar sayfasında bölüm önizlemesi + `NSSavePanel` ile kaydetme + `report.export` denetim kaydı.
- **Arayüz (v0.5.1 “Liquid Glass · Noir & Champagne”):** iOS 26 esintili premium cam sistemi, asil ve düşük doygunluklu palet — gece/grafit zemin + füme cam + şampanya altını vurgu; düşük doygunluklu mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz). 4 sakin ışıltılı aurora (reduce-motion uyumlu), cam paneller (speküler + gradyan kenarlık + çift gölge), metalik gloss’lu ikon karoları, cam kapsül rozetler, yaylı gradyan/cam butonlar, hover’da yükselen kartlar, `matchedGeometryEffect` ile kayan şampanya-altını kenar çubuğu seçimi, sayfa geçiş animasyonları, gece/şampanya menü çubuğu paneli, 56 pt ikonlu sayfa başlıkları; açık tema sıcak inci, koyu tema gece/grafit; Ayarlar’dan tema seçimi.
- **Geliştirici Temizliği (v0.4.1):** Xcode DerivedData, npm, Gradle, Maven, pub/Flutter, Cargo ve Bun önbellekleri için ayrı “Geliştirici” kategorisi; yalnızca beyaz listedeki 7 kökün doğrudan alt öğeleri taranır/silinir, kökler ve komşu klasörler reddedilir; hızlı `du -sk` boyut hesabı; CLI `--category developer`. Bu Mac'te ilk tarama **7.6 GB / 20 öğe** buldu.
- **Karantina (v0.4.2):** Geri yüklenebilir silme arşivi — `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` + `.meta.json` (özgün yol, boyut, kategori, kaynak, tarih). Karantina sayfasında özet kartları, arşiv listesi, tek tıkla **Geri Yükle**, onaylı **kalıcı sil** ve **Tümünü Kalıcı Sil**; symlink reddi, hedef çakışmasında güvenli ret, audit log (`quarantine.restore/purge/purgeAll`); CLI `clean --quarantine`; Geçmiş/Temizlik Özeti entegrasyonu.
- **Arayüz derinleştirme (v0.6.0 “Command Center”):** Genel Bakış komuta merkezine dönüştü — Hızlı Aksiyonlar şeridi; 72 tikli `HealthOrb`; sparkline/ilerleme çipli 2×2 canlı istatistik; cam segment kontrol, ortalama/tepe rozetli grafikler ve canlı Ağ/Disk/İşlem/Çalışma şeridi; etiketli çekirdek barları ve 3’lü cam metrik çipleri; hover’lı ilk 6 işlem tablosu. Temizlik sayfası hero özet + kategori karoları; kenar çubuğu canlı CPU/RAM mini barları ve sürüm kapsülü; yeni `SparklineView` + `GlassSegmentedControl` bileşenleri.
- **Akıllı Komuta Merkezi (v0.7.0, Faz 0–2):** `RecommendationEngine` gerçek tarama/büyük dosya/yinelenen/karantina verisinden öncelikli öneriler üretir; Genel Bakış’ta **Akıllı Öneriler** ve **Son Aktiviteler** panelleri, birincil **Akıllı Taraç** aksiyonu. `SmartScanCoordinator` 7 gerçek aşamalı, iptal edilebilir, yapay gecikmesiz tarama sunar; Temizlik sayfasında aşama adımları, canlı öğe/boyut/yüzde, İptal ve sonuç şeridi. Ortak `StateView`, sadeleştirilmiş SF Pro tipografi (48 pt başlık ikonu, 27 pt bold başlık), `SmartScanTests` (4) ile toplam **55 test**.
- **Faz 3 (v0.8.0):** Depolama kategorilerinde **İncele** → doğrudan alt dosya/klasörler, gerçek boyutlar, symlink atlama, dürüst erişim durumu, Finder’da Göster. Uygulamalar sayfasında Boyut/İsim/Tarih sıralaması + `UninstallDetailSheet` (simge, sürüm, bundle ID, yol, boyut, tarih, kaldırılacak kapsam listesi, Çöp/Karantina açıklaması).
- **Faz 4 (v0.9.0):** Sistem İzleyici hub’ı (Süreçler / Bellek sekmeleri, canlı bellek grafiği ve dürüst “sahte RAM temizliği yok” notu); Başlangıç satırlarında gerçek uygulama simgeleri; sınırlı Gizlilik merkezi (`PrivacyScanner` yalnızca 6 tarayıcının `~/Library/Caches` önbelleklerini ölçer; çerez/geçmiş/parola/token’a erişmez; onaylı Karantina + audit).
- **Faz 5 (v0.10.0):** Ayarlar 2.0 — Başlangıçta aç (`SMAppService` + dürüst uyarı), Temizlik Tercihleri (özet tercihi, Hariç Klasörler ve tarama/Akıllı Taraç filtrelemesi), Gelişmiş & Tanılama (gerçek sürüm/kayıt sayıları, panoya tanılama, Loglar/Veri klasörlerini açma, izin ilkesi).
- **Faz 6 (v0.11.0):** `MaintenanceEngine` (salt okunur Spotlight + yerel APFS anlık görüntüsü denetimleri; DNS/disk için dürüst yönetici notu + komut ipuçları), Sistem İzleyici › **Bakım** sekmesi, `scripts/make-dmg.sh` ile `dist/MacSuite-0.11.0.dmg` (ad-hoc imzalı).
- **Performans (v0.12.0):** önbelleklenmiş tema ton spesifikasyonları, tamamen statik AppBackdrop, TimelineView yerine `LivePulseDot`, ProcessManager tampon tekrar kullanımı, GPU adı lazy önbelleği, async HealthOrb Canvas, hover'da tekrar yerleşim hesaplamayan Treemap.
- **Altyapı:** `MacSuiteCore` kütüphanesi, `temizmac` CLI, SwiftUI uygulaması, ikon, `dist/MacSuite.app` + DMG, **60 birim testi**.

## 4. Hızlı Başlangıç

```bash
./scripts/make-app.sh        # Release derle + dist/MacSuite.app paketle (ad-hoc imza)
open dist/MacSuite.app

swift test                   # 51 test
swift run temizmac scan      # Temizlik CLI'ı
```

## 5. Doküman Dizini

- [ARCHITECTURE.md](ARCHITECTURE.md) — mimari, modüller, veri akışı, güvenlik katmanı
- [FEATURES.md](FEATURES.md) — özellik matrisi (gerçek / kısmi / planlanan)
- [ROADMAP.md](ROADMAP.md) — fazlar ve sonraki sürümler
- [TASKS.md](TASKS.md) — tamamlanan / devam eden / sıradaki görevler, bilinen sorunlar
- [SECURITY.md](SECURITY.md) — güvenlik ve gizlilik ilkeleri
- [TESTING.md](TESTING.md) — test stratejisi, sonuçlar, manuel QA
- [CHANGELOG.md](CHANGELOG.md) — sürüm geçmişi
- [API_COMPATIBILITY.md](API_COMPATIBILITY.md) — API ve donanım destek matrisi
