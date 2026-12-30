# MacSuite — API ve Donanım Uyumluluk Matrisi

Test ortamı: iMac20,2 · Intel Core i7-7700 · macOS 15.7.5 (24G624) · AMD Radeon RX 480 (Metal 2) · 48 GB RAM · SATA SSD · pil yok · SIP custom configuration.
Apple Silicon ve diğer macOS sürümleri bu sürümde test edilmemiştir.

## Desteklenen ve Kullanılan API'ler

| Amaç | API / Araç | Durum | Not |
|---|---|---|---|
| CPU toplam + çekirdek kullanımı | `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` | ✅ | Tick farkı; ilk örnek 0 |
| Bellek istatistikleri | `host_statistics64(HOST_VM_INFO64)` + `host_page_size` | ✅ | Kullanılan ≈ app + wired + compressed |
| Toplam RAM | `sysctlbyname("hw.memsize")` | ✅ | |
| Swap | `sysctlbyname("vm.swapusage")` | ✅ | xsw_usage |
| Bellek baskısı | `sysctlbyname("kern.memorystatus_vm_pressure_level")` | ✅ | 1 normal / 2 uyarı / 4 kritik; okunamazsa "Bilinmiyor" |
| Disk kapasitesi / boş alan | `URLResourceValues.volumeTotalCapacity` / `volumeAvailableCapacityForImportantUsage` | ✅ | APFS purgeable dahil |
| Disk okuma/yazma hızı | IOKit `IOBlockStorageDriver` "Statistics" (`Bytes (Read)`, `Bytes (Write)`) | ✅ | Fiziksel sürücü sayaçları |
| Ağ hızı / toplam trafik | `getifaddrs` + `if_data.ifi_ibytes/ifi_obytes` | ✅ | Sistem geneli, loopback hariç |
| GPU adı | Metal `MTLCreateSystemDefaultDevice()` + `system_profiler SPDisplaysDataType` | ✅ | |
| GPU kullanım % | — | ❌ | Intel/AMD için genel API yok; "desteklenmiyor" |
| VRAM / Metal / ekranlar | `system_profiler SPDisplaysDataType` | ✅ | ~1 sn sürebilir; arka planda çağrılır |
| Sistem bilgisi | `ProcessInfo`, `sysctl` (`hw.model`, `machdep.cpu.brand_string`, `kern.osversion`, `hw.physicalcpu`, `hw.logicalcpu`), `getloadavg` | ✅ | |
| Süreç listesi | `proc_listallpids`, `proc_pidinfo(PROC_PIDTBSDINFO/TASKINFO)`, `proc_pidpath` | ✅ | libproc |
| Süreç CPU / fiziksel bellek | `proc_pid_rusage(RUSAGE_INFO_V2)` | ✅ | `ri_user_time`/`ri_system_time` (ns), `ri_phys_footprint` |
| Süreç sonlandırma | `kill(2)` (SIGTERM / SIGKILL) | ✅ | Root süreçler için yetki gerekir; korumalı süreçler reddedilir |
| Başlangıç öğeleri (LaunchAgents / Daemons) | Plist ayrıştırma (`PropertyListSerialization`) + `FileManager` | ✅ | `~/Library/LaunchAgents`, `DisabledLaunchAgents`, `/Library/LaunchAgents`, `/Library/LaunchDaemons`, opsiyonel `/System/Library/...` |
| Başlangıç öğesi yüklenme durumu | `/bin/launchctl list` | ✅ | Kullanıcı ajanları için anlamlı; system daemon'larında `isLoaded = nil` (bilinmiyor) |
| Başlangıç öğesi açma/kapama | `/bin/launchctl bootout` / `bootstrap` + plist taşıma | ✅ | Yalnızca kullanıcı ajanları; geri alınabilir; onaylı ve audit loglu |
| Giriş / Arka Plan Öğeleri (BTM) | `/usr/bin/sfltool dumpbtm` | ✅ | Salt okunur; legacy/developer kayıtları elenir; değiştirme Sistem Ayarları'nda |
| Yayıncı / imza analizi | `/usr/bin/codesign -dv --verbose=2` | ✅ | Apple sistem yolları ve `#!` betikler için kısayol; 6 eşzamanlılıkla paralel |
| Geliştirici önbellek taraması | `FileManager.contentsOfDirectory` + `/usr/bin/du -sk` hızlı boyut yolu | ✅ | 7 beyaz liste kökü: Xcode DerivedData, `~/.npm/_cacache`, `~/.gradle/caches`, `~/.m2/repository`, `~/.pub-cache`, `~/.cargo/registry/cache`, `~/.bun/install/cache`; yalnızca doğrudan alt öğeler |
| Yinelenen dosya içerik hash'i | CryptoKit `SHA256` (parçalı okuma, 256 KB) | ✅ | Önce ilk 64 KB kısmi hash, sonra tam hash |
| Hard link tespiti | `lstat` (`st_dev`, `st_ino`) | ✅ | Aynı inode'un ek bağlantıları ayrı kopya sayılmaz |
| Yinelenen dosya taşıma | `FileManager.trashItem` + `lstat` `S_IFREG`/symlink kontrolü | ✅ | Yalnızca normal dosyalar; onaylı |
| APFS klon tespiti (paylaşılan bloklar) | — | 🟡 | Public API'de dosya bazlı paylaşılan blok bilgisi yok; kazanılabilir alan üst sınır olarak sunulur |
| Benzer fotoğraf (perceptual hash) | ImageIO + CoreGraphics dHash | ✅ | 64 bit dHash; ≤ 10 bit fark; yanlış pozitif olabilir, kullanıcı onayı zorunlu |
| Disk model/SMART/SSD | `diskutil info -plist /` | ✅ | Bazı SATA SSD'lerde `DeviceModel` boş dönebilir |
| Pil bilgisi | IOKit `AppleSmartBattery` | ✅ (dizüstü) | Masaüstünde servis yok → "Pil algılanmadı" |
| Sıcaklık / fan devri | AppleSMC (özel anahtarlar) | ❌ | Bu sürümde uygulanmadı; sensörler "Desteklenmiyor" listelenir |
| Dosya boyutu (hızlı) | `/usr/bin/du -sk` | ✅ | C `fts(3)`; eşzamanlı 4–6 process |
| Dosya silme / kaldırma | `FileManager.trashItem` | ✅ | Varsayılan CLI davranışı; kalıcı silme yalnızca Çöp Kutusu'nda açık onayla |
| Karantina (geri yüklenebilir arşiv) | `FileManager.moveItem` + `lstat` (symlink reddi) + JSON meta (`~/Library/Application Support/MacSuite/Quarantine/<uuid>/.meta.json`) | ✅ | UI temizliğinde Çöp Kutusu dışı öğeler buraya taşınır; Geri Yükle / kalıcı sil / tümünü boşalt onaylı; CLI `--quarantine` |
| Temizlik geçmişi | `~/Library/Logs/MacSuite/history.jsonl` | ✅ | |
| Audit log | `~/Library/Logs/MacSuite/audit.jsonl` | ✅ | kaldırma, süreç sonlandırma, başlangıç, yinelenen taşıma, karantina geri yükleme/kalıcı silme, rapor dışa aktarma |
| Metrik geçmişi | `~/Library/Application Support/MacSuite/metrics.jsonl` | ✅ | Dakikalık özetler |
| Güvenlik: FileVault | `/usr/bin/fdesetup status` | ✅ | Salt okunur |
| Güvenlik: Firewall | `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate` | ✅ | Salt okunur |
| Güvenlik: Gatekeeper | `/usr/sbin/spctl --status` | ✅ | Salt okunur |
| Güvenlik: SIP | `/usr/bin/csrutil status` | ✅ | İlk satırdaki genel durum; "custom" → Bilinmiyor |
| GPU / grafik | Metal, SwiftUI, Charts | ✅ | macOS 13+ |
| Menü çubuğu göstergeleri | SwiftUI `MenuBarExtra` (`.window` stili; NSStatusItem tabanlı) + `openWindow(id:)` | ✅ | Dinamik etiket; 1/2/5 sn hafif örnekleme; seçimler `UserDefaults`'ta |
| Rapor dışa aktarma | `JSONEncoder` (ISO8601), `NSSavePanel`, `Data.write(options: .atomic)` | ✅ | JSON/CSV/HTML; HTML kaçışı + CSV formül enjeksiyonu önlemi |
| Tasarım sistemi | SwiftUI `RadialGradient`/`AngularGradient` (sakin aurora zemini, sağlık orbu, halkalar), `ultraThinMaterial` cam paneller, `NSColor(name:dynamicProvider:)` token'lar, `matchedGeometryEffect`, `Canvas` (Treemap), `Charts` | ✅ | Liquid Glass “Noir & Champagne” (asil, düşük doygunluklu palet); animasyonlar `accessibilityReduceMotion` açıkken statik |
| Benzer fotoğraf hash'i (dHash) | CoreGraphics `CGContext` + ImageIO `CGImageSourceCreateThumbnailAtIndex` (9×8 gri, 64 bit) | ✅ | Görsel uzantıları (jpg/jpeg/png/heic/heif/tiff/bmp/gif/webp), ≥ 64 KB; Hamming ≤ 10 bit |
| Treemap yerleşimi | Saf Swift/`CoreGraphics` (`TreemapLayout.squarify`) | ✅ | UI’dan bağımsız; oranlı, boşluksuz |
| Yalnızca menü çubuğunda çalışma | `NSApplication.setActivationPolicy(.accessory/.regular)` | ✅ | Dock simgesini gizler; yetki yükseltmez, daemon yok |
| Ayar kalıcılığı | `UserDefaults` (`settings.*`) | ✅ | Tema, dil, görünüm modu, aralık, menü çubuğu modu, karantina tercihleri |
| Sistem geçmişi arşivi | `JSONEncoder`/`JSONDecoder` + `FileHandle` (`~/Library/Application Support/MacSuite/system-history.jsonl`) | ✅ | İlk örnek + 2 dk aralık, 7 gün, en fazla 600 kayıt bellekte |
| Sistem Ayarları yönlendirmesi | `NSWorkspace.open` + `x-apple.systempreferences:com.apple.LoginItems-Settings.extension` | ✅ | BTM (Giriş/Arka Plan) satırlarından; yalnızca açar, ayar değiştirmez |
| GPU menü çubuğu göstergesi | — | 🟡 | Kullanım API'si olmadığından "GPU —" gösterilir |
| Yalnızca menü çubuğunda çalışma (Dock ikonu gizleme) | `LSUIElement` / `NSApp.setActivationPolicy(.accessory)` | ⬜ | Planlanan; şu an Dock ikonu kalır |

## Desteklenmeyen / Kısıtlı Alanlar ve Nedenleri

| Alan | Neden | Yol Haritası |
|---|---|---|
| GPU kullanım yüzdesi (Intel/AMD) | Apple'ın genel (public) GPU utilization API'si yok; `powermetrics` root ister, IOAccelerator istatistikleri özel API | Faz 3 (güvenli/izinli yöntem araştırması) |
| CPU/GPU sıcaklık, fan RPM | AppleSMC özel anahtarları; Intel'de SMC anahtar protokolü, Apple Silicon'da farklı sensör mimarisi | Faz 3: Intel SMC adaptörü + Apple Silicon adaptörü |
| Uygulama bazlı ağ trafiği | Network Extension / Endpoint Security yetkileri ve sistem uzantısı gerektirir | Faz 3 (uygun yetkiyle); yoksa sistem geneli kalır |
| Aktif bağlantılar (uzak IP/port) | Kısmen `nettop`/`lsof` ile mümkün; root olmadan sınırlı | Faz 2/3 |
| Bellek tipi / frekansı | `hw.memsize` dışında güvenilir public sysctl yok (Intel iMac'te SMBIOS/SPMemoryDataType gerekir) | Faz 2 (system_profiler SPMemoryDataType) |
| Pil döngü/sağlık | IOKit AppleSmartBattery (yalnızca dizüstü) | Bu cihazda uygulanamaz (pil yok) |
| SIP / Gatekeeper değiştirme | Güvenlik ilkesi gereği desteklenmez | — |
| TCC izin listeleri (kamera/mikrofon/Accessibility/FDA) | Tam liste için TCC veritabanı erişimi (Full Disk Access) gerekir | Faz 2 (kısmi, System Settings yönlendirmeli) |
| Özel yapılandırılmış SIP | `csrutil status` "unknown (Custom Configuration)" döndürüyor; alt korumalar kapalı olabilir | Raporlanır; değiştirilmez |

## Platform Notları
- **Intel (x86_64):** Test edildi (bu cihaz). CPU/RAM/disk/ağ/GPU adı/disk SMART/pil yok senaryosu doğrulandı.
- **Apple Silicon (arm64):** `arch` etiketi ve genel API'ler hazır; ancak derleme/çalıştırma testi yapılmadı. SMC sensörleri ve GPU mimarisi farklı olduğundan ayrı adaptör gerekir.
- **Harici diskler:** `StorageAnalyzer` şu an kullanıcı ana diskinin bilinen kategorilerini tarar; harici volume seçimi/analizi Faz 2'dir.
- **macOS sürümü:** Hedef macOS 13+; test macOS 15.7.5'te yapıldı.
