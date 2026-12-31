# MacSuite — Özellik Matrisi (v0.11.0)

Durum: ✅ Gerçek ve test edilmiş · 🟡 Kısmi / temel seviye · ⬜ Planlanan

## 3. Ana Dashboard — 🟡/✅
| Özellik | Durum | Not |
|---|---|---|
| CPU anlık % + çekirdek yükleri | ✅ | `host_processor_info`, 1 sn |
| RAM toplam/kullanılan/boş/sıkıştırılmış, swap, memory pressure | ✅ | `host_statistics64`, `vm.swapusage`, `kern.memorystatus_vm_pressure_level` |
| Disk doluluk + okuma/yazma hızı | ✅ | IOKit `IOBlockStorageDriver` sayaçları |
| Ağ indirme/yükleme hızı + toplam | ✅ | Sistem geneli; uygulama bazlı değil |
| GPU adı | ✅ | Metal + system_profiler |
| GPU kullanımı | ⬜ | Genel API yok (Intel/AMD); "desteklenmiyor" gösterilir |
| Sıcaklık / fan | ⬜ | SMC özel anahtarları; "desteklenmiyor" gösterilir |
| Pil durumu/sağlığı | ✅ (dizüstü) | IOKit AppleSmartBattery; bu masaüstü iMac'te "pil yok" |
| Çalışma süresi, macOS sürümü, donanım bilgileri | ✅ | sysctl / ProcessInfo |
| Canlı grafikler + 1 dk / 5 dk / 1 sa | ✅ | Bellekte 1 sn'lik 3600 örnek |
| 24 sa / 7 gün geçmiş | 🟡 | Dakikalık özetler kalıcı; pencere zamanla dolar |
| Sağlık skoru | ✅ | Şeffaf, gerekçeli (HealthCalculator) |
| En yoğun uygulamalar | ✅ | En yoğun 5 işlem |
| Kritik uyarılar / temizlik önerileri | 🟡 | Sağlık faktörleri + temizlik sekmesi |

## 4. İşlem Yönetimi — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| PID, PPID, ad, yol, kullanıcı, thread, CPU %, RAM, durum, başlangıç | ✅ | libproc rusage v2 + taskinfo + bsdinfo |
| CPU / RAM / ada göre sıralama, arama | ✅ | |
| Normal sonlandırma (SIGTERM), zorla (SIGKILL), onay | ✅ | Audit loglu |
| Kritik süreç koruması | ✅ | kernel_task, launchd, WindowServer, loginwindow, root süreçler, kendi süreci |
| Uygulama bazında gruplama, alt işlem ağacı | ⬜ | PPID mevcut, görsel gruplama yok |
| Açık dosya tanıtıcıları, enerji etkisi, işlem geçmişi | ⬜ | |
| Uygulamayı yeniden başlatma | ⬜ | |

## 5. Depolama Analizi — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Disk alanı, kategoriler (19), büyük dosyalar (≥500 MB) | ✅ | Salt okunur |
| Klasör türü dağılımı / boyut sıralı liste | ✅ | Kategoriler + büyük dosyalar |
| Eski dosya, erişim/değiştirme filtresi, gizli dosyalar | ⬜ | |
| Yinelenen dosyalar (SHA-256, perceptual hash) | ⬜ | Faz 2 |
| Kategori içi dosya/klasör inceleme | ✅ | `StorageAnalyzer.detail(for:)`: doğrudan alt öğeler, gerçek boyut, symlink atlama, erişim yok / öğe yok durumları; `StorageCategoryDetailSheet` ile Finder’da Göster |
| Treemap / Sunburst / klasör ağacı | ✅ | `TreemapLayout.squarify` (saf geometri) + `StorageTreemapCard` Canvas gradyan karolar, etiketler, hover vurgusu ve lejant; Sunburst/klasör ağacı ⬜ |
| Tarama ilerlemesi + iptal | ✅ | 4’lü kategori grupları + büyük dosya aşaması; aşama metni, ilerleme çubuğu ve İptal; iptalde mevcut sonuç korunur |
| APFS volume bilgileri, harici diskler | 🟡 | Tek volume özeti; çoklu disk/APFS detayı yok |
| node_modules / proje taraması | ⬜ | |

## 6. Smart Cleaner — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Önbellek, Log, Çöp Kutusu taraması; boyut/güvenlik/ipucu | ✅ | `SystemScanner` |
| Önizleme, seçim, onay, Karantina'ya taşıma, geçmiş | ✅ | UI temizliği karantinaya taşır (Geri Yükle / kalıcı sil); CLI varsayılanı Çöp Kutusu (`--quarantine` ile arşiv); Çöp Kutusu öğeleri yalnızca açık onayla kalıcı silinir |
| Güvenlik politikası: whitelist, symlink/kök reddi | ✅ | `SafetyPolicy` |
| Geliştirici temizliği | ✅ | Xcode DerivedData, `~/.npm/_cacache`, `~/.gradle/caches`, `~/.m2/repository`, `~/.pub-cache`, `~/.cargo/registry/cache`, `~/.bun/install/cache` — yalnızca bu köklerin alt öğeleri; kökler ve komşu klasörler reddedilir; `du -sk` hızlı boyut; CLI `--category developer` |
| node_modules / proje içi temizlik | ⬜ | Beyaz liste dışı — planlanan |
| Karantina (geri alınabilir silme) | ✅ | `QuarantineStore` (`~/Library/Application Support/MacSuite/Quarantine/<uuid>/` + `.meta.json`); Karantina sayfası: özet kartları, öğe listesi (kategori ikonu, özgün yol, tarih/kaynak, boyut), tek tıkla **Geri Yükle**, onaylı **kalıcı sil** ve **Tümünü Kalıcı Sil**; symlink reddi; hedef çakışmasında geri yükleme reddi; audit log (`quarantine.restore/purge/purgeAll`); CLI `clean --quarantine` |
| Tarayıcı cache (Chrome/Ollama vb. `~/Library/Caches` altında) | ✅ | Çerez/şifre/oturuma dokunulmaz |

## 7. Duplicate Finder — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Boyut ön elemesi | ✅ | Aynı boyutlu ≥2 dosya aday |
| SHA-256 içerik karşılaştırması | ✅ | İlk 64 KB kısmi hash → tam hash (CryptoKit, 256 KB parçalar) |
| Aynı isimli farklı / farklı isimli aynı içerik | ✅ | İçerik hash'i esas; ad önemsiz |
| Büyük dosyalara öncelik | ✅ | Boyut grupları potansiyel kazanca göre sıralanır |
| Hard link farkındalığı | ✅ | `lstat` inode; ek bağlantılar işaretlenir, kazanılabilir alana yazılmaz, silinemez |
| Symlink / paket / gizli dosyalar | ✅ | Symlink'ler taranmaz/reddedilir; paketlere girilmez; gizli dosyalar varsayılan atlanır |
| Kullanıcı seçimiyle Çöp Kutusu'na taşıma | ✅ | Varsayılan hiçbir şey seçili değil; "Önerilenleri Seç" en eskiyi korur; onay + audit log; tüm kopyalar seçilirse uyarı |
| İptal + ilerleme | ✅ | Aşama + dosya sayısı; İptal |
| APFS klon farkındalığı | 🟡 | Hard link ek alan sayılmaz; APFS klonlarında kazanım "üst sınır" olarak sunulur (public API'de paylaşılan blok bilgisi yok) |
| Görsel benzerlik / perceptual hash | ✅ | 64 bit dHash (CoreGraphics/ImageIO, 9×8 gri küçük resim); kesin kopyalara girmeyen görseller ≤ 10 bit farkla gruplanır; eşik ve 64 KB alt sınır ayarlanabilir; yanlış pozitif uyarısı gösterilir |
| Çoklu klasör | ✅ | `duplicateRoots` listesi: çoklu seçimli `NSOpenPanel`, çipler, hızlı klasör aç/kapat; tüm kökler tek taramada |
| Karantinaya taşıma (isteğe bağlı) | ✅ | Ayarlar › “Yinelenenleri Karantina’ya taşı” açıksa `DuplicateTrasher.moveToQuarantine`; varsayılan Çöp Kutusu; audit log `duplicates.quarantine` |
## 8. App Uninstaller — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Kurulu uygulamalar, boyut, bundle ID, sürüm | ✅ | `/Applications`, `~/Applications`, `/System/Applications`; **sıralama** (Boyut/İsim/Tarih), arama, sistem filtresi; **detay sayfası** (`UninstallDetailSheet`: simge, sürüm, boyut, tarih, artık kapsam listesi, kaldırılacak toplam, Çöp/Karantina açıklaması) |
| Artık dosyalar (App Support, Prefs, Caches, Logs, Saved State, Containers, Group Containers, Launch Agents, Scripts, HTTPStorages, WebKit) | ✅ | Bundle ID + isim eşleşmesi |
| Kaldırma ön izlemesi (onay metni), Çöp Kutusu'na taşıma, audit log | ✅ | Ayarlar › “Kaldırılan uygulamaları Karantina’ya taşı” açıksa `uninstallToQuarantine` (geri yüklenebilir) |
| Sistem/Apple uygulama koruması | ✅ | "Sistem uygulamalarını göster" varsayılan kapalı; Başlangıç satırlarında gerçek uygulama simgesi (`NSWorkspace.icon(forFile:)`) |
| Toplu kaldırma, kaldırma geçmişi ekranı, Launch Daemons/Login Items | ⬜ | |
| Son kullanım tarihi | ⬜ | Güvenilir API yok |

## 9. Startup & Background Manager — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Kullanıcı LaunchAgents listesi (etkin + devre dışı) | ✅ | `~/Library/LaunchAgents` + `DisabledLaunchAgents` |
| `/Library/LaunchAgents`, `/Library/LaunchDaemons` | ✅ | Salt okunur (yönetici izni gerekir) |
| Apple sistem ajan/daemon'ları | ✅ | Opsiyonel "Apple sistem öğelerini göster" |
| Giriş / Arka Plan Öğeleri (BTM) | ✅ | `sfltool dumpbtm`, salt okunur; satırdaki **Sistem Ayarları** düğmesi Giriş/Arka Plan bölümünü açar |
| İsim, yol, program, yayıncı, imza, RunAtLoad/KeepAlive, yüklenme durumu | ✅ | `codesign` + `launchctl list` |
| Güvenlik değerlendirmesi (imzasız / program eksik / yayıncı bilinmiyor) | ✅ | Satır rozetleri + özet uyarı sayısı |
| Kullanıcı ajanlarını açma/kapama (geri alınabilir) | ✅ | Onaylı; `launchctl bootout/bootstrap` + plist taşıma; audit log |
| Login Items (klasik) yönetimi | 🟡 | BTM üzerinden görüntülenir; değiştirme Sistem Ayarları'nda |
| Başlangıç performansı analizi, son çalıştırılma zamanı | 🟡 | `StartupLoadAnalyzer`: etkin ajan/BTM sayısı, RunAtLoad/KeepAlive, imza uyarılarından 0–100 yük puanı + gerekçeler; gerçek açılış süresi public API ile ölçülemez (dürüstçe belirtilir); son çalıştırılma zamanı yok |

## 10. Memory Optimizer — 🟡
Bellek kullanımı, baskı, sıkıştırma, swap, süreç bazlı kullanım ✅ (Dashboard + İşlemler). Sahte RAM temizliği yok. Sızıntı şüphesi / bellek geçmişi ⬜.

## 11. Network Monitor — 🟡
Sistem geneli indirme/yükleme hızı, toplam trafik, arayüzler ✅. Uygulama bazlı trafik, aktif bağlantılar/uzak IP/port, DNS, geçmiş ⬜ (kısmen yetki gerektirir).

## 11b. Sistem İzleyici & Gizlilik (v0.9.0)
| Özellik | Durum | Not |
|---|---|---|
| Sistem İzleyici hub’ı (Süreçler / Bellek) | ✅ | Cam segment; bellek grafiği (Charts), baskı/swap, Wired/Sıkıştırılmış/Önbellek/Boş, en çok bellek kullanan 6 işlem; sahte RAM temizliği yok |
| Başlangıç uygulama simgeleri | ✅ | `.app` paketindeki program için gerçek uygulama ikonu; değilse renkli karo |
| Gizlilik merkezi (sınırlı) | ✅ | Yalnızca 6 bilinen tarayıcının `~/Library/Caches` önbellekleri; çerez/geçmiş/parola/oturum token’ı okunmaz/silinmez; Karantinaya Taşı onaylı + audit; TCC/Safari erişim yoksa dürüst mesaj |
| Çerez / geçmiş / parola temizliği | ⬜ | Güvenlik ilkesi gereği desteklenmez |

## 11c. Bakım (v0.11.0)
| Özellik | Durum | Not |
|---|---|---|
| Spotlight durumu (okuma) | ✅ | `mdutil -s /` çıktısı ayrıştırılır; belirsizse “okunamadı” |
| Yerel APFS anlık görüntüleri (listeleme) | ✅ | `tmutil listlocalsnapshots /`; MacSuite silmez, Time Machine/Disk İzgesi'ne bırakır |
| DNS flush / disk doğrulama | 🟡 | Yönetici yetkisi gerekir; MacSuite çalıştırmaz, dürüst açıklama + komut/araç ipucu verir |
| DMG paketi | ✅ | `scripts/make-dmg.sh` → `dist/MacSuite-<sürüm>.dmg`; ad-hoc imza (notarization yok) |

## 12. Hardware Diagnostics — ✅/🟡
CPU model/çekirdek/kullanım ✅ · GPU model/VRAM/Metal ✅ (kullanım yok) · RAM toplam ✅ (tip/frekans API kısıtı) · Disk model/aygıt/kapasite/SMART/SSD/veri yolu ✅ · Pil (varsa) ✅ · Ekranlar ✅ · Sıcaklık/fan ⬜ (SMC).

## 13. Security & Privacy Auditor — 🟡
FileVault ✅ · Firewall ✅ · Gatekeeper ✅ · SIP ✅ (custom yapılandırma dürüstçe "Bilinmiyor") · macOS güncelleme durumu, imzasız uygulamalar, TCC izin listesi (kamera/mikrofon/Accessibility/Full Disk Access), şüpheli başlangıç öğeleri ⬜. Ayarlar değiştirilmez.

## 14. Maintenance Engine — ⬜ (Faz 2)
## 15. Automation Engine — ⬜ (Faz 3)
## 16. Menü Çubuğu — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Menü çubuğunda canlı göstergeler (CPU, RAM) | ✅ | Varsayılan: `CPU % · RAM %`; `MenuBarExtra` + `MenuBarModel` (2 sn) |
| Seçilebilir göstergeler: Ağ, Disk, GPU | ✅ | Panelden onay kutularıyla; seçimler `UserDefaults`'ta kalıcı |
| GPU göstergesi | 🟡 | Kullanım API'si olmadığından seçilirse "GPU —" gösterilir (sahte değer yok) |
| Tıklanınca küçük canlı panel | ✅ | CPU/bellek/disk/ağ/GPU, sağlık skoru, ayarlar, "MacSuite'ı Aç", "Çıkış" |
| Yenileme aralığı | ✅ | 1 / 2 / 5 sn; hafif örnekleme (süreç listesi taranmaz) |
| Ana pencere kapalıyken çalışmaya devam | ✅ | Menü çubuğu öğesi uygulamayı ayakta tutar; Dock ikonu kalır |
| Yalnızca menü çubuğunda çalışma (Dock ikonu gizleme) | ✅ | Ayarlar › “Yalnızca menü çubuğunda çalış”: `NSApp.setActivationPolicy(.accessory/.regular)`; menü çubuğu öğesi uygulamayı ayakta tutar, ana pencere menüden açılır |

## 17. Raporlama & Geçmiş — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Temizlik geçmişi (`history.jsonl`) | ✅ | Temizlik sayfası "Geçmiş" ekranı |
| Denetim kaydı (`audit.jsonl`) | ✅ | Kaldırma, süreç sonlandırma, başlangıç, yinelenen taşıma, karantina geri yükleme/kalıcı silme, rapor dışa aktarma |
| JSON dışa aktarma | ✅ | `ReportDocument` (schemaVersion 1.0, ISO8601) |
| CSV dışa aktarma | ✅ | `Bölüm,Öğe,Değer,Ayrıntı` uzun formatı; RFC 4180 kaçışı |
| HTML sistem raporu | ✅ | Tek dosya, gömülü CSS, açık/koyu tema, yazdırma dostu, kaçışlı içerik |
| Raporlar sayfası (bölüm önizlemesi + dışa aktarma) | ✅ | Hazır/Atlanır rozetleri; NSSavePanel; sonuç bildirimi |
| Önceki sistem durumu anlık görüntüleri / donanım & performans geçmişi | ✅ | `SystemHistoryStore` (`system-history.jsonl`): ilk örnek + 2 dakikalık aralıklarla sağlık/CPU/bellek/disk/swap/işlem/donanım özeti; 7 gün saklanır; Geçmiş sayfasında Charts (CPU + bellek), donanım bağlam çipleri ve anlık görüntü listesi |
| Otomasyon geçmişi | ⬜ | AutomationEngine henüz yok |

## 18. UI/UX — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| “Liquid Glass — Noir & Champagne” tasarım (iOS 26 esintili) | ✅ | Gece/grafit zemin + füme cam + şampanya altını vurgu; düşük doygunluklu mücevher tonları (safir, erik, adaçayı, yeşim, gül, lal, bronz); 4 sakin ışıltılı aurora (reduce-motion uyumlu), cam paneller (speküler + gradyan kenarlık + çift gölge), radyal gloss’lu ikon karoları, cam kapsül rozetler, yaylı gradyan/cam butonlar, hover’da yükselen kartlar |
| Sidebar & sayfa başlıkları | ✅ | Cam zemin + sakin ışıltılar, `matchedGeometryEffect` ile kayan **şampanya altını** seçim pill’i, grafit/çelik + şampanya ikonlar, şampanya→bronz ⌘ logosu, alt bilgide Ayarlar dişlisi; 16 bölüm 740 pt’ye sığar; `PageHeader` 56 pt ikon + ışıklı etiket + ağır yuvarlatılmış başlık; sayfa geçiş animasyonu |
| Koyu / açık tema | ✅ | Dinamik token’lar + Ayarlar’dan Sistem/Açık/Koyu tema seçimi (`.preferredColorScheme`) |
| Native SwiftUI, Charts, akıcı geçişler | ✅ | Yay animasyonları, geçişler, `matchedGeometryEffect`, Canvas Treemap |
| Türkçe | ✅ | |
| İngilizce dil desteği | 🟡 | Beta: gezinme, Ayarlar, menü çubuğu, sayfa başlıkları ve bazı aksiyonlar; içerik metinleri ağırlıklı Türkçe |
| Basit / gelişmiş görünüm seçeneği | ✅ | Ayarlar › Görünüm Modu; Basit mod İşlemler, Başlangıç, Depolama, Donanım, Güvenlik’i kenar çubuğundan gizler |
| Tema seçici (koyu/açık/sistem) | ✅ | Ayarlar › Tema |
| Başlangıçta aç | ✅ | `SMAppService.mainApp.register/unregister`; `requiresApproval/notFound` için dürüst mesaj; yalnızca paketlenmiş uygulamada etkin |
| Hariç klasörler | ✅ | Ayarlar › Temizlik Tercihleri: NSOpenPanel ile ekleme/kaldırma, `UserDefaults` kalıcı; normal tarama ve Akıllı Taraç sonuçlarından filtrelenir, dosyalara dokunulmaz |
| Tanılama & izin durumu | ✅ | Gerçek sürüm/macOS/mimari, kayıt sayıları, veri yolları; panoya tanılama kopyalama; Loglar/Veri klasörlerini açma; FDA/Accessibility istenmediği açıkça belirtilir |
| Renk profili | ✅ | Ayarlar › **Renk Profili** (5): Noir & Champagne, Pure Graphite, **Midnight Sapphire**, **Rose Titanium**, **Emerald Slate**; her biri kendi `ThemeToneSpec` seti + profile-aware `Palette.accent` + gradyan/ikon/menü çubuğu tonlarıyla canlı geçer; `UserDefaults` kalıcı |
| Komuta merkezi (Genel Bakış) | ✅ | Hızlı Aksiyonlar şeridi (**Akıllı Taraç** birincil altın karo / Yinelenenler / Karantina / Sistem Geçmişi), 72 tikli `HealthOrb` (yay ucu ışıklı, cam iç disk), ceza rozetli etken satırları, sparkline/ilerleme çipli 2×2 canlı istatistik, **Akıllı Öneriler** (gerçek veriden etki rozetli, tıklanınca ilgili sayfaya gider) + **Son Aktiviteler** (geçmiş + denetim kaydı), ortalama/tepe rozetli grafikler + canlı Ağ/Disk G/Ç/İşlem/Çalışma şeridi, etiketli çekirdek barları, 3’lü cam metrik çipleri, hover’lı ilk 6 işlem tablosu |
| Akıllı Taraç Sonuç Ekranı | ✅ | Tarama bitince otomatik açılan `SmartScanResultsView`: özet kartları, genişletilebilir kategori kartları (kategori seç/kaldır, dosya adı/yol/ipucu/boyut), büyük dosyalar salt okunur listesi (Finder + Depolama'da Aç), Tümünü Seç, seçim özeti, Çöp Kutusu uyarısı, Seçilenleri İncele ve Temizle |
| Akıllı Taraç | ✅ | `SmartScanCoordinator`: 7 gerçek aşama (Hazırlanıyor → Önbellek → Log → Geliştirici → Çöp → Büyük dosyalar ≥500 MB → Sonuçlar), canlı öğe/bayt/yüzde, aşama adımları, İptal, yapay gecikme yok, süre ölçümü; `RecommendationEngine` önerileri gerçek `ScanReport`/büyük dosya/yinelenen/karantina verisinden üretir; sonuç şeridi; `MACSUITE_SMART_SCAN=1` |
| Temizlik deneyimi | ✅ | Temizlik Özeti kahramanı (büyük boyut, disk doluluk halkası, kategori kırılımı, Yeni Tarama / Tümünü Seç), 4’lü kategori karosu, kategori sayfalarına hero, şampanya seçim vurguları, alt aksiyon çubuğu |
| Yeni UI bileşenleri | ✅ | `SparklineView` (dolgulu mini grafik), `GlassSegmentedControl` (kayan seçim pill’i; Genel Bakış penceresi + Geçmiş sekmeleri), canlı CPU/RAM mini barlı kenar çubuğu alt bilgisi |

## 20. Test — ✅/🟡
51 birim testi ✅ (tarama, boyut, güvenlik, geliştirici temizliği whitelist/temizleme, karantina taşıma/meta/geri yükleme/çakışma/purge/symlink reddi/CLI Cleaner entegrasyonu/Çöp Kutusu ayrımı + DuplicateTrasher/AppUninstaller karantina, Treemap oran/kenar, depolama ilerleme/iptal, dHash benzer fotoğraf, çoklu kök, başlangıç yük skoru, sistem geçmişi round-trip/filtre/limit, temizleme, işlem, başlangıç öğeleri/imza/BTM, menü çubuğu biçimlendirme, yinelenen dosya/hard link/iptal/çöp kutusu, rapor derleme/JSON/CSV/HTML kaçışı, depolama, kaldırma, güvenlik denetimi, geçmiş, audit). UI otomasyon testi, Apple Silicon ve harici disk testleri ⬜.
