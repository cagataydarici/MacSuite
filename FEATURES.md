# MacSuite — Özellik Matrisi (v0.4.2)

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
| Treemap / Sunburst / klasör ağacı | ⬜ | Faz 2 (Charts/Canvas) |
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
| Görsel benzerlik / perceptual hash | ⬜ | Planlanan (benzer fotoğrafları gruplama) |
| Çoklu klasör / karantina | ⬜ | Şu an tek klasör + Çöp Kutusu |
## 8. App Uninstaller — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Kurulu uygulamalar, boyut, bundle ID, sürüm | ✅ | `/Applications`, `~/Applications`, `/System/Applications` |
| Artık dosyalar (App Support, Prefs, Caches, Logs, Saved State, Containers, Group Containers, Launch Agents, Scripts, HTTPStorages, WebKit) | ✅ | Bundle ID + isim eşleşmesi |
| Kaldırma ön izlemesi (onay metni), Çöp Kutusu'na taşıma, audit log | ✅ | |
| Sistem/Apple uygulama koruması | ✅ | "Sistem uygulamalarını göster" varsayılan kapalı |
| Toplu kaldırma, kaldırma geçmişi ekranı, Launch Daemons/Login Items | ⬜ | |
| Son kullanım tarihi | ⬜ | Güvenilir API yok |

## 9. Startup & Background Manager — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Kullanıcı LaunchAgents listesi (etkin + devre dışı) | ✅ | `~/Library/LaunchAgents` + `DisabledLaunchAgents` |
| `/Library/LaunchAgents`, `/Library/LaunchDaemons` | ✅ | Salt okunur (yönetici izni gerekir) |
| Apple sistem ajan/daemon'ları | ✅ | Opsiyonel "Apple sistem öğelerini göster" |
| Giriş / Arka Plan Öğeleri (BTM) | ✅ | `sfltool dumpbtm`, salt okunur; Sistem Ayarları'ndan yönetilir |
| İsim, yol, program, yayıncı, imza, RunAtLoad/KeepAlive, yüklenme durumu | ✅ | `codesign` + `launchctl list` |
| Güvenlik değerlendirmesi (imzasız / program eksik / yayıncı bilinmiyor) | ✅ | Satır rozetleri + özet uyarı sayısı |
| Kullanıcı ajanlarını açma/kapama (geri alınabilir) | ✅ | Onaylı; `launchctl bootout/bootstrap` + plist taşıma; audit log |
| Login Items (klasik) yönetimi | 🟡 | BTM üzerinden görüntülenir; değiştirme Sistem Ayarları'nda |
| Başlangıç performansı analizi, son çalıştırılma zamanı | ⬜ | |

## 10. Memory Optimizer — 🟡
Bellek kullanımı, baskı, sıkıştırma, swap, süreç bazlı kullanım ✅ (Dashboard + İşlemler). Sahte RAM temizliği yok. Sızıntı şüphesi / bellek geçmişi ⬜.

## 11. Network Monitor — 🟡
Sistem geneli indirme/yükleme hızı, toplam trafik, arayüzler ✅. Uygulama bazlı trafik, aktif bağlantılar/uzak IP/port, DNS, geçmiş ⬜ (kısmen yetki gerektirir).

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
| Yalnızca menü çubuğunda çalışma (LSUIElement / Dock ikonu gizleme) | ⬜ | Planlanan |

## 17. Raporlama & Geçmiş — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| Temizlik geçmişi (`history.jsonl`) | ✅ | Temizlik sayfası "Geçmiş" ekranı |
| Denetim kaydı (`audit.jsonl`) | ✅ | Kaldırma, süreç sonlandırma, başlangıç, yinelenen taşıma, karantina geri yükleme/kalıcı silme, rapor dışa aktarma |
| JSON dışa aktarma | ✅ | `ReportDocument` (schemaVersion 1.0, ISO8601) |
| CSV dışa aktarma | ✅ | `Bölüm,Öğe,Değer,Ayrıntı` uzun formatı; RFC 4180 kaçışı |
| HTML sistem raporu | ✅ | Tek dosya, gömülü CSS, açık/koyu tema, yazdırma dostu, kaçışlı içerik |
| Raporlar sayfası (bölüm önizlemesi + dışa aktarma) | ✅ | Hazır/Atlanır rozetleri; NSSavePanel; sonuç bildirimi |
| Önceki sistem durumu anlık görüntüleri / donanım & performans geçmişi | 🟡 | Anlık metrikler 24 sa/7 güne kadar saklanır; tam "geçmiş sistem durumu" arşivi yok |
| Otomasyon geçmişi | ⬜ | AutomationEngine henüz yok |

## 18. UI/UX — ✅/🟡
| Özellik | Durum | Not |
|---|---|---|
| CleanMyMac seviyesi “Cosmic Glass” tasarım | ✅ | Derin kozmik gradyan + aurora ışıltıları (yavaş opaklık animasyonu, reduce-motion uyumlu), cam paneller (gloss + gradyan kenarlık + gölge), parlayan gradyan ikon karoları, gradyan butonlar, animasyonlu `HealthOrb`, gradyan grafikler |
| Sidebar & sayfa başlıkları | ✅ | Gradyan ⌘ logosu, bölüm başına gradyan ikon, cam seçili satır; 16 bölüm 740 pt yüksekliğe sığar (24 pt ikon, 30 pt satır); `PageHeader` 54 pt gradyan ikon + ağır yuvarlatılmış başlık |
| Koyu / açık tema | ✅ | Dinamik renk token'ları (`NSColor` dynamic provider) |
| Native SwiftUI, Charts, akıcı geçişler | ✅ | |
| Türkçe | ✅ | |
| İngilizce dil desteği | ⬜ | |
| Basit / gelişmiş görünüm seçeneği | ⬜ | |
| Tema seçici (koyu/açık/sistem) | ⬜ | Şu an sistem görünümünü izler |

## 20. Test — ✅/🟡
41 birim testi ✅ (tarama, boyut, güvenlik, geliştirici temizliği whitelist/temizleme, karantina taşıma/meta/geri yükleme/çakışma/purge/symlink reddi/CLI Cleaner entegrasyonu/Çöp Kutusu ayrımı, temizleme, işlem, başlangıç öğeleri/imza/BTM, menü çubuğu biçimlendirme, yinelenen dosya/hard link/iptal/çöp kutusu, rapor derleme/JSON/CSV/HTML kaçışı, depolama, kaldırma, güvenlik denetimi, geçmiş, audit). UI otomasyon testi, Apple Silicon ve harici disk testleri ⬜.
