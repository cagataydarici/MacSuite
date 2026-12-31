# MacSuite — macOS Ultimate System Suite

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: macOS 13+](https://img.shields.io/badge/Platform-macOS%2013%2B-black.svg)](#)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange.svg)](Package.swift)
[![CI](https://github.com/cagataydarici/MacSuite/actions/workflows/ci.yml/badge.svg)](https://github.com/cagataydarici/MacSuite/actions/workflows/ci.yml)
[![Zero Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen.svg)](Package.swift)

Temizlik, disk analizi, işlem yönetimi, donanım izleme, güvenlik denetimi ve uygulama kaldırmayı tek bir yerel, native macOS uygulamasında birleştiren **açık kaynaklı, ücretsiz** sistem yönetim paketi. Sıfır dış bağımlılık, çevrimdışı çalışma, telemetri yok.

> **English:** MacSuite is an open-source, free alternative to CleanMyMac-style utilities for macOS. It combines safe cleaning (with recoverable Quarantine), Smart Scan, duplicate/similar photo detection, storage Treemap, app uninstaller, startup manager, system monitor, maintenance checks and local reports — built with Swift, SwiftUI, Charts and AppKit with **zero third-party dependencies**, **no telemetry** and **no network access**. Safety first: no silent deletion, no privilege escalation, no TCC/SIP bypass. See [SECURITY.md](SECURITY.md) for the exact scope.

Sürüm: **0.14.2 (Yüksek CPU düzeltmesi + vurgu rengi + Akıllı Taraç Sonuç Ekranı + Liquid Glass + 5 tema)** · Swift 6.2.4 / SwiftUI / Charts / AppKit · macOS 13+ (test: macOS 15.7.5, Intel iMac20,2)

Arayüz dili: **“Liquid Glass — Noir & Champagne” (iOS 26 esintili, asil)** — gece/grafit zemin + füme cam + şampanya altını vurgu; düşük doygunluklu mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz). Dört sakin ışıltılı aurora, cam paneller (speküler + gradyan kenarlık + çift gölge), radyal gloss’lu metalik ikon karoları, yaylı gradyan/cam butonlar, `matchedGeometryEffect` ile kayan şampanya-altını seçim pill’i, sayfa geçiş animasyonları. Açık tema sıcak inci tonlarında; tema Ayarlar’dan seçilir; “Hareketi Azalt” tüm animasyonları durdurur.

## Hızlı Başlangıç

```bash
./scripts/make-app.sh      # Release derle + dist/MacSuite.app paketle (ad-hoc imza)
open dist/MacSuite.app

swift test                 # 60 birim testi
./scripts/make-dmg.sh      # dist/MacSuite-<sürüm>.dmg üret (ad-hoc imzalı)
./scripts/qa-smoke.sh      # testler + CLI + 5 sekmede açılış duman testi
# Developer ID ile: MACSUITE_SIGN_IDENTITY="Developer ID Application: …" ./scripts/make-dmg.sh
# Notarization:     MACSUITE_SIGN_IDENTITY=… MACSUITE_NOTARY_PROFILE=… ./scripts/notarize.sh
swift run temizmac scan    # Temizlik CLI'ı (temizmac)
```

QA/otomasyon için açılış sekmesi: `MACSUITE_SECTION=storage .build/debug/MacSuiteApp` (`overview`, `processes`, `startup`, `storage`, `hardware`, `security`, `dashboard`, `cache`, `logs`, `developer`, `trash`, `quarantine`, `uninstaller`, `duplicates`, `reports`, `history`, `settings`). Ek QA değişkenleri: `MACSUITE_HISTORY_TAB=system`, `MACSUITE_DUPLICATES_ROOT=<klasör>`, `MACSUITE_EXPORT_REPORT=<dosya>`, `MACSUITE_THEME_PROFILE=graphite|noir`.

Renk profili Ayarlar › Görünüm › **Renk Profili**’nden seçilir (5 profil): **Noir & Champagne**, **Pure Graphite**, **Midnight Sapphire**, **Rose Titanium**, **Emerald Slate**. Her profil kendi vurgu rengi, gradyanları, ikon tonları ve menü çubuğu görünümüyle gelir; seçim anında uygulanır ve `UserDefaults`’ta saklanır.

## Özellikler (v0.5.0)

| Sayfa | Ne yapar | Durum |
|---|---|---|
| **Genel Bakış** | **Akıllı komuta merkezi:** Hızlı Aksiyonlar (Akıllı Taraç birincil / Yinelenenler / Karantina / Sistem Geçmişi); 72 tikli `HealthOrb` + ceza rozetli etkenler + sparkline/ilerleme çipli 2×2 canlı istatistik; **Akıllı Öneriler** (gerçek veriden etki rozetli, tıklanınca ilgili sayfaya gider) + **Son Aktiviteler** (geçmiş + denetim); cam segmentli, ortalama/tepe rozetli grafikler + canlı Ağ/Disk G/Ç/İşlem/Çalışma şeridi; etiketli çekirdek barlı CPU, 3’lü cam metrik çipli bellek/disk, sparkline’lı ağ, dürüst GPU ve güvenlik çipli sistem kartları; hover’lı ilk 6 işlem | ✅ |
| **Akıllı Taraç** | 7 gerçek aşama (Hazırlanıyor → Önbellek → Log → Geliştirici → Çöp → Büyük dosyalar ≥500 MB → Sonuçlar), canlı öğe/bayt/yüzde, aşama adımları, **İptal**, yapay gecikme yok, süre; tamamlanınca özet şeridi; `RecommendationEngine` önerileri aynı veriden üretir; QA `MACSUITE_SMART_SCAN=1` | ✅ |
| **Sistem İzleyici** | **Süreçler / Bellek / Bakım** sekmeleri: 700+ süreç (CPU, bellek, thread, kullanıcı, yol; arama/sıralama; onaylı SIGTERM/SIGKILL; kritik/root koruması) + bellek paneli (baskı, swap, 2 dk canlı grafik, Wired/Sıkıştırılmış/Önbellek/Boş, en çok bellek kullanan 6 işlem, sahte RAM temizliği yok); **Bakım** sekmesi: Spotlight durumu, yerel APFS anlık görüntüleri, DNS/disk için dürüst “yönetici gerekir” kartları + komut ipuçları (salt okunur) | ✅ |
| **Menü Çubuğu** | Liquid Glass panel: menü çubuğunda canlı `CPU % · RAM %` (seçime göre Ağ/Disk/GPU); cam istatistik kartı, gradyan metrik çipleri, sağlık rozeti, 1/2/5 sn yenileme, "MacSuite'ı Aç"/"Çıkış"; Ayarlar’dan **yalnızca menü çubuğunda çalış** (Dock simgesini gizle) | ✅ |
| **Başlangıç** | Kullanıcı LaunchAgents (etkin + devre dışı), `/Library` ajanları/daemon'ları, Apple sistem öğeleri (opsiyonel), `sfltool dumpbtm` Giriş/Arka Plan öğeleri; yayıncı/imza analizi; kullanıcı ajanlarını güvenli ve geri alınabilir açma/kapama (onaylı, `DisabledLaunchAgents` yedeği + `launchctl`); **Başlangıç Yükü** halka göstergesi + gerekçeler (gerçek açılış süresi ölçülemez); BTM satırlarında **Sistem Ayarları** yönlendirmesi | ✅ |
| **Depolama** | Disk alanı; 19 kategori; ≥500 MB büyük dosyalar; **aşamalı ilerleme + İptal**; **Canvas Treemap (Alan Haritası)**; her kategoride **İncele** → doğrudan alt dosya/klasörler, gerçek boyutlar, Finder’da Göster, dürüst erişim durumu | ✅ |
| **Donanım** | Sistem/CPU/GPU (VRAM, Metal)/RAM/disk (SMART, SSD, veri yolu)/pil/ekranlar; sensörler dürüstçe "desteklenmiyor" | ✅ |
| **Güvenlik** | FileVault, Firewall, Gatekeeper, SIP — salt okunur denetim + öneri | ✅ |
| **Temizlik** (eski TemizMac) | **Akıllı Taraç kartı** (aşama adımları, canlı ilerleme, İptal) + **Temizlik Özeti** kahramanı (büyük boyut, disk doluluk halkası, kategori kırılımı, Akıllı Tara / Tümünü Seç / Hızlı Tara), 4’lü kategori karosu, kategori sayfalarına hero; Önbellek / Log / **Geliştirici** / Çöp Kutusu; güvenlik politikası (whitelist, symlink reddi), onaylı temizlik → **Karantina** (geri yüklenebilir), özet, geçmiş | ✅ |
| **Karantina** | Geri yüklenebilir silme arşivi (`~/Library/Application Support/MacSuite/Quarantine/<uuid>/` + `.meta.json`); özet kartları, arşiv listesi (kategori ikonu, özgün yol, tarih/kaynak, boyut), tek tıkla **Geri Yükle**, onaylı **kalıcı sil** / **Tümünü Kalıcı Sil**, symlink reddi, audit log; CLI `clean --quarantine` | ✅ |
| **Yinelenenler** | **Çoklu klasör** (çipler + çoklu seçim + hızlı klasörler); birebir kopyalar (boyut → ilk 64 KB → tam SHA-256) + **benzer fotoğraflar (64 bit dHash, ≤ 10 bit)**; hard link farkındalığı, symlink/paket reddi, 100 KB/1 MB/10 MB eşiği, iptal + ilerleme, "Önerilen: sakla", onaylı Çöp Kutusu'na taşıma veya Ayarlar’dan **Karantina’ya taşıma**, audit log | ✅ |
| **Uygulamalar** | Yüklü uygulamalar + gerçek boyutlar; **Boyut/İsim/Tarih sıralaması**, arama, sistem filtresi; **İncele** → detay sayfası (simge, sürüm, bundle ID, yol, boyut, tarih, kaldırılacak kapsam listesi); onaylı kaldırma → Çöp Kutusu (veya Ayarlar’dan **Karantina’ya taşıma**); sistem/Apple koruması | ✅ |
| **Ayarlar** | **Genel** (Başlangıçta aç — SMAppService, dürüst durum), **Görünüm** (Tema, **Renk Profili** (Noir & Champagne / Pure Graphite), görünüm modu (Basit/Gelişmiş), dil (Türkçe / English beta), canlı izleme aralığı (1/2/5 sn), yalnızca menü çubuğunda çalışma (Dock gizleme), Karantina tercihleri), **Temizlik Tercihleri** (özet tercihi + Hariç Klasörler), **Gelişmiş & Tanılama** (gerçek kayıt sayıları, tanılamayı kopyala, Loglar/Veri klasörü, izin ilkesi), Hakkında; tümü yerel `UserDefaults` | ✅ |
| **Raporlar** | Sistem, sağlık, metrikler, donanım, güvenlik, depolama, başlangıç, işlemler, temizlik geçmişi ve denetim kaydını tek raporda birleştirir; JSON / CSV / HTML dışa aktarma (`NSSavePanel`), bölüm önizlemesi (Hazır/Atlanır), `report.export` denetim kaydı | ✅ |
| **Gizlilik** | **Sınırlı ve dürüst:** yalnızca 6 bilinen tarayıcının `~/Library/Caches` önbellekleri ölçülür; çerez/geçmiş/parola/token’a erişilmez; erişilebilir önbellek onayla Karantina’ya taşınır (`privacy.quarantine`), erişilemeyenler dürüstçe “erişim yok” | ✅ |
| **Geçmiş** | İki sekme: **Temizlik** (geçmiş kayıtları) ve **Sistem Geçmişi** (ilk örnek + 2 dakikalık aralıklarla sağlık/CPU/bellek/disk/donanım anlık görüntüleri, 7 gün; Charts grafikleri + donanım bağlam çipleri + son 40 kayıt) | ✅ |

Planlananlar (Faz 2/3): İngilizce içerik çevirisinin tamamlanması, MaintenanceEngine, Automation/Notifications, Security Auditor genişletmeleri, SMC sensör adaptörü, Apple Silicon adaptörü, Raporlara karantina/sistem geçmişi bölümleri, Sunburst/klasör ağacı. Ayrıntı: [ROADMAP.md](ROADMAP.md), [FEATURES.md](FEATURES.md).

## Güvenlik İlkeleri (özet)

- Varsayılan silme yok: analiz → önizleme → onay → **Karantina'ya taşıma** (UI) / Çöp Kutusu (CLI); kalıcı silme yalnızca açık onayla. Karantinadaki öğeler tek tıkla geri yüklenebilir.
- Temizlik yalnızca `~/Library/Caches`, `~/Library/Logs` (kendi log klasörü hariç), `~/.Trash` ve 7 geliştirici önbellek kökünün doğrudan altındaki öğeler için; symlink/kök/dış yollar reddedilir. Karantina yalnızca normal dosya/klasör kabul eder, symlink reddeder.
- Kritik süreçler (kernel_task, launchd, WindowServer, loginwindow, root süreçler, kendi süreci) sonlandırılamaz.
- Sistem uygulamaları (`/System/`, `com.apple.*`) kaldırılamaz; varsayılan olarak gizlidir.
- Başlangıç öğelerinde yalnızca kullanıcı LaunchAgent'ları açılıp kapatılabilir; devre dışı bırakma plist'i silmez, `DisabledLaunchAgents` klasörüne taşır. `/Library` ve Apple öğeleri salt okunurdur.
- TCC/SIP/Gatekeeper aşılmaz; ayarlar değiştirilmez; root daemon yok; kabuk komutu kullanılmaz. Ayarlar’daki Karantina tercihleri yalnızca hedefi (Çöp Kutusu ↔ Karantina) değiştirir; onay ve denetim kaydı korunur.
- “Yalnızca menü çubuğunda çalış” sadece Dock simgesini gizler (`NSApp.setActivationPolicy(.accessory)`); yetki yükseltmez.
- Tüm işlemler `~/Library/Logs/MacSuite/history.jsonl` ve `audit.jsonl`'a yazılır.
- Ayrıntı: [SECURITY.md](SECURITY.md)

## Mimari (kısa)

```text
Sources/
  MacSuiteCore/    SystemMonitor, HealthScore, ProcessManager, StartupManager, StartupLoadAnalyzer,
                   HardwareDiagnostics, StorageAnalyzer, TreemapLayout, DiskUsage, AppUninstaller,
                   SecurityAuditor, DuplicateFinder + PerceptualHash, AuditLog, MetricsHistory,
                   SystemHistoryStore, MenuBarSummary, ReportBuilder/ReportExporter, QuarantineStore
                   + temizlik (Scanner, SafetyPolicy, Cleaner, Models)
  MacSuiteApp/     SwiftUI: AppSettings, MenuBarModel/MenuBarPanel (MenuBarExtra), OverviewView,
                   ProcessesView, StartupView, StorageView (Treemap), HardwareView, SecurityView,
                   UninstallerView, DuplicatesView, ReportsView, QuarantineView, SettingsView,
                   DashboardView (Temizlik), HistoryView
  temizmac/        CLI (scan / clean / history)
Tests/MacSuiteCoreTests/   51 test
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

## Katkıda Bulunma

Katkılar memnuniyetle karşılanır! Lütfen [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) ve [SECURITY.md](SECURITY.md) dosyalarını okuyun. Hata bildirimleri ve özellik önerileri için GitHub issue şablonlarını kullanabilirsiniz.

## Lisans

Bu proje **MIT Lisansı** altında açık kaynak olarak yayınlanmıştır — ayrıntılar için [LICENSE](LICENSE) dosyasına bakın. Ticari kullanım, değiştirme ve dağıtım serbesttir; lütfen telif hakkı ve lisans bildirimini koruyun.

## Dokümanlar

[PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) · [ARCHITECTURE.md](ARCHITECTURE.md) · [FEATURES.md](FEATURES.md) · [ROADMAP.md](ROADMAP.md) · [TASKS.md](TASKS.md) · [SECURITY.md](SECURITY.md) · [TESTING.md](TESTING.md) · [CHANGELOG.md](CHANGELOG.md) · [API_COMPATIBILITY.md](API_COMPATIBILITY.md)
