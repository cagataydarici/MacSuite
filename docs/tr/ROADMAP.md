# MacSuite — Yol Haritası

## Faz 0 — Temel (tamamlandı, v0.1–0.2)
- [x] Temizlik motoru: tarama, güvenlik politikası, Çöp Kutusu'na taşıma, geçmiş
- [x] CLI (`temizmac`) ve SwiftUI temizlik uygulaması (TemizMac → MacSuite)
- [x] İkon, `.app` paketleme, ad-hoc imza

## Faz 1 — İlk Çalışan Sistem Paketi (tamamlandı, v0.3.0)
- [x] `MacSuiteCore` modüler kütüphane + birim testleri (v0.3.3 itibarıyla 30 test)
- [x] **Genel Bakış:** canlı CPU/RAM/disk/ağ/GPU + Charts geçmiş (1dk–7g) + şeffaf sağlık skoru
- [x] **İşlemler:** gerçek zamanlı süreç listesi, arama/sıralama, SIGTERM/SIGKILL + korumalar
- [x] **Depolama:** kategoriler (du tabanlı, eşzamanlı), büyük dosyalar, disk kartı
- [x] **Donanım:** CPU/GPU/RAM/disk SMART/pil/ekranlar + sensör destek durumu
- [x] **Güvenlik:** FileVault, Firewall, Gatekeeper, SIP denetimi
- [x] **Uygulamalar:** uygulama listesi, artık planı, onaylı kaldırma, sistem koruması
- [x] **Temizlik:** çekirdek motor UI'a bağlandı (Önbellek/Log/Çöp Kutusu/Geçmiş)
- [x] Audit log + metrik geçmişi + QA için `MACSUITE_SECTION`
- [x] Dokümantasyon seti (9 doküman)

## Faz 2 — Derinleştirme (devam ediyor)
- [x] **StartupManager (v0.3.1):** LaunchAgents / `/Library` ajanları ve daemon'ları / BTM Giriş-Arka Plan öğeleri listeleme; imza-yayıncı analizi; kullanıcı ajanlarını güvenli ve geri alınabilir açma/kapama; audit log
- [x] **Menü çubuğu (v0.3.2):** MenuBarExtra ile CPU/RAM/Ağ/Disk/GPU göstergeleri (seçilebilir, `UserDefaults` kalıcı), 1/2/5 sn hafif örnekleme, tıklanınca canlı panel (sağlık skoru + ayarlar + "MacSuite'ı Aç"/"Çıkış")
- [x] **Duplicate Finder (v0.3.3):** boyut ön elemesi + kısmi/tam SHA-256, hard link farkındalığı (inode), symlink/paket reddi, iptal + ilerleme, onaylı Çöp Kutusu'na taşıma, audit log
- [x] **Duplicate Finder — görsel benzerlik (v0.5.0):** 64 bit dHash ile benzer fotoğraf grupları (≤ 10 bit, 64 KB üstü), çoklu klasör kökleri (çipler + çoklu seçim), SHA-256 ve dHash bölümleri, seçim/öneri tüm gruplarda
- [ ] **Duplicate Finder — küçük resim önizlemesi:** benzer fotoğraf gruplarında görsel thumbnail ve kullanıcı ayarlı eşik
- [x] **Geliştirici temizliği (v0.4.1):** Xcode DerivedData, npm, Gradle, Maven, pub, Cargo, Bun önbellekleri için ayrı “Geliştirici” kategorisi (yalnızca 7 beyaz liste kökünün alt öğeleri; komşu klasörler reddedilir); `du -sk` hızlı boyut; CLI `--category developer`
- [ ] **Geliştirici temizliği — ek hedefler:** node_modules taraması, SPM/CocoaPods ayrı kategorileri, eski build çıktıları
- [x] **Karantina (v0.4.2):** geri yüklenebilir silme arşivi (`~/Library/Application Support/MacSuite/Quarantine/<uuid>/` + `.meta.json`); Geri Yükle / kalıcı sil / tümünü boşalt (onaylı); UI temizliği karantinaya taşır; CLI `--quarantine`; audit log
- [x] **Karantina entegrasyonu (v0.5.0):** DuplicateTrasher.moveToQuarantine + AppUninstaller.uninstallToQuarantine; Ayarlar’dan isteğe bağlı (varsayılan Çöp Kutusu); onay/özet metinleri + “Karantinayı Aç”
- [ ] **Karantina — otomatik politika:** yaş bazlı otomatik temizleme veya boyut sınırı
- [x] **Depolama görselleştirme (v0.5.0):** `TreemapLayout.squarify` + `StorageTreemapCard` Canvas Treemap (gradyan karolar, hover, lejant); aşamalı ilerleme + İptal (`StorageAnalyzer.scan(options:progress:isCancelled:)`)
- [ ] **Depolama ek:** klasör ağacı, yaş/erişim filtreleri, APFS/harici disk detayları
- [x] **Raporlama (v0.3.4):** JSON/CSV/HTML dışa aktarma + Raporlar sayfası (sistem, sağlık, metrikler, donanım, güvenlik, depolama, başlangıç, süreçler, temizlik geçmişi, denetim kaydı)
- [x] **Sistem geçmişi arşivi (v0.5.0):** `SystemHistoryStore` + Geçmiş sayfasında Sistem Geçmişi sekmesi (Charts, donanım bağlamı, anlık görüntüler)
- [ ] **Raporlama — geçmiş arşivi:** raporlara karantina + sistem geçmişi bölümleri, otomasyon geçmişi
- [ ] **MaintenanceEngine:** DNS cache temizliği (uygun komut), Spotlight durumu, APFS snapshot listesi, disk doğrulama (onaylı)
- [x] **Başlangıç yükü + BTM yönlendirmesi (v0.5.0):** `StartupLoadAnalyzer` 0–100 yük puanı + gerekçeler; BTM satırlarında Sistem Ayarları düğmesi
- [ ] **Security Auditor genişletme:** güncelleme durumu, imzasız uygulamalar, TCC izin özeti (kamera/mikrofon/Accessibility/Full Disk Access)
- [ ] **İşlemler:** uygulama bazında gruplama, alt süreç ağacı, yeniden başlatma
- [x] **Ayarlar (v0.5.0):** tema, basit/gelişmiş görünüm, TR/EN (beta), izleme aralığı, menü çubuğu modu, karantina tercihleri
- [ ] **İngilizce (tam):** içerik metinleri, ipuçları ve onayların çevirisi
- [ ] **UI testleri:** XCUITest benzeri otomasyon (veya durum tabanlı snapshot testleri)

## Faz 3 — İleri Seviye
- [ ] **SMC sensör adaptörü (Intel):** AppleSMC anahtarlarıyla CPU/GPU sıcaklığı, fan RPM (desteklenen modellerde)
- [ ] **Apple Silicon adaptörü:** `powermetrics`/IOKit uyumlu alternatifler, birleşik bellek raporlaması
- [ ] **Uygulama bazlı ağ:** Network Extension / Endpoint Security yetkileri gerektirir; uygun yetki yoksa "desteklenmiyor" kalır
- [ ] **MemoryAnalyzer:** sürekli büyüyen bellek tespiti, uygulama bazlı bellek geçmişi
- [ ] **AutomationEngine + NotificationEngine:** koşullu bildirimler (disk >%85, baskı yüksek, yeni büyük dosyalar, haftalık rapor) — onaysız silme yok
- [ ] **Güvenli yetki mekanizması:** yalnızca gerekli işlemler için `SMAppService`/helper; sürekli root yok
- [ ] **Dağıtım:** Developer ID imzalama, notarization, DMG, güncelleme kanalı

## Sürüm Hedefleri
- **v0.10.0** — Faz 5: Ayarlar 2.0 (başlangıçta aç, hariç klasörler, özet tercihi, tanılama/izin durumu) (tamamlandı)
- **v0.11.1** — Dağıtım hattı (Developer ID/notarization scriptleri) + QA smoke (tamamlandı)
- **v0.11.0** — Faz 6: Bakım Denetimleri + DMG (tamamlandı)
- **v1.0.0 (gelecek)** — Tam İngilizce içerik çevirisi + Developer ID imzalama/notarization + XCUITest
- **v0.9.0** — Faz 4: Sistem İzleyici hub’ı + Başlangıç cilası + sınırlı Gizlilik merkezi (tamamlandı)
- **v0.8.0** — Faz 3: Depolama 2.0 (kategori içi inceleme) + Uygulama Yöneticisi 2.0 (sıralama, detay sayfası, kapsam listesi) (tamamlandı)
- **v0.7.0** — Akıllı Komuta Merkezi (Faz 0–2): RecommendationEngine, SmartScanCoordinator, Akıllı Öneriler + Son Aktiviteler, aşamalı Akıllı Taraç UI (tamamlandı)
- **v0.6.0** — “Command Center” arayüz derinleştirmesi (Genel Bakış, Temizlik hero, kenar çubuğu canlı metrikleri, Sparkline/GlassSegmentedControl) (tamamlandı)
- **v0.5.2** — “Pure Graphite” renk profili (Ayarlar’dan Noir & Champagne ↔ Pure Graphite) (tamamlandı)
- **v0.5.1** — “Noir & Champagne” asil renk paleti (gece/grafit + füme cam + şampanya altını) (tamamlandı)
- **v0.5.0** — Liquid Glass tasarım + Ayarlar + Depolama Treemap/ilerleme-iptal + Duplicate Finder görsel benzerlik/çoklu klasör + Karantina entegrasyonu + Başlangıç yükü/BTM yönlendirmesi + menü çubuğu modu + sistem geçmişi arşivi (tamamlandı)
- **v0.4.2** — Karantina / geri yüklenebilir silme arşivi (tamamlandı)
- **v0.4.1** — Geliştirici Temizliği kategorisi (tamamlandı)
- **v0.4.0** — Cosmic Glass arayüz (CleanMyMac seviyesi tasarım) (tamamlandı)
- **v0.3.4** — Raporlar: JSON/CSV/HTML dışa aktarma (tamamlandı)
- **v0.3.3** — Duplicate Finder (tamamlandı)
- **v0.3.2** — Menü çubuğu göstergeleri + panel (tamamlandı)
- **v0.3.1** — StartupManager (tamamlandı)
- **v0.3.0** — Faz 1
- **v1.0.0** — Faz 2 tamamı + imzalama/notarization
