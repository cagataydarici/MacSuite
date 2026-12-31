# MacSuite — Güvenlik ve Gizlilik

> **Vulnerability reporting (open source):** Please report security issues privately via GitHub's **Report a vulnerability** (Security Advisories) feature on this repository rather than opening a public issue. Include the affected version, reproduction steps and potential impact. Do not include real user data, passwords or tokens in reports. This is a local, offline utility with no network code, so the attack surface is limited to local file handling, command execution with fixed paths, and macOS permission boundaries.


## 1. Temel İlkeler
- Uygulama **kullanıcı yetkisiyle** çalışır; sürekli root/daemon yoktur.
- **TCC, SIP veya Gatekeeper aşılmaya çalışılmaz**; kapatılması önerilmez. Erişilemeyen veri "erişim yok" olarak raporlanır.
- Hiçbir ağ isteği, telemetri, analitik veya üçüncü taraf SDK yoktur; uygulama tamamen çevrimdışıdır.
- Yıkıcı hiçbir işlem kullanıcı onayı olmadan yapılmaz.

## 2. Dosya Silme Güvenliği
- **Temizlik whitelist'i:** yalnızca `~/Library/Caches`, `~/Library/Logs` (MacSuite'in kendi log klasörü hariç), `~/.Trash` ve **7 geliştirici önbellek kökünün** (`~/Library/Developer/Xcode/DerivedData`, `~/.npm/_cacache`, `~/.gradle/caches`, `~/.m2/repository`, `~/.pub-cache`, `~/.cargo/registry/cache`, `~/.bun/install/cache`) **doğrudan altındaki** öğeler.
- **Geliştirici temizliği sınırı:** Yukarıdaki köklerin kendisi silinemez (`allowedRootItself`); komşu klasörler — örn. `~/.gradle/wrapper`, `~/.npm/_logs`, proje kaynakları, Git depoları, `.env` dosyaları — whitelist dışındadır ve reddedilir. `node_modules` veya proje dizinleri taranmaz.
- `SafetyPolicy.validate` her silme öncesi çalışır: kök klasörün kendisi, sembolik bağlantılar (hedef veya üst dizin), whitelist dışındaki yollar reddedilir. `Cleaner` her öğe için politikayı tekrar doğrular.
- Varsayılan işlem **Çöp Kutusu'na taşıma**dır (`FileManager.trashItem`). Çöp Kutusu'ndaki öğeler yalnızca `--permanent` / açık onayla kalıcı silinir.
- **Uygulama kaldırma:** yalnızca `/Applications` veya `~/Applications` altındaki `.app` paketleri ve `~/Library` altındaki artıklar; `/System/`, `com.apple.*` ve `isSystem` işaretli uygulamalar reddedilir; symlink artıklar reddedilir; whitelist dışı artık yolları hata olarak raporlanır.
- Silme işlemleri `~/Library/Logs/MacSuite/history.jsonl` ve `audit.jsonl` dosyalarına yazılır.
- **Karantina (geri yüklenebilir arşiv):** UI temizliğinde Çöp Kutusu dışındaki öğeler `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` altına taşınır; yalnızca normal dosya/klasör kabul edilir (`lstat`), symlink reddedilir; `SafetyPolicy` doğrulaması taşımadan önce çalışır. Geri Yükleme öğeyi özgün yoluna geri taşır (hedefte dosya varsa reddedilir); kalıcı silme yalnızca onay alert'i ile yapılır. Çöp Kutusu kategorisi karantinaya alınmaz; kalıcı silme açık onay gerektirir.

## 3. Süreç Güvenliği
- **Korumalı (sonlandırılamaz):** PID 1 (`launchd`), kritik adlar (`kernel_task`, `WindowServer`, `loginwindow`, `opendirectoryd`, `syslogd`, `powerd`, `configd`, `watchdogd`, `mds`, `mds_stores`, `coreservicesd`), `uid == 0` (root) süreçleri ve MacSuite'in kendi süreci.
- Sonlandırma öncesi onay penceresi; normal (SIGTERM) ve zorla (SIGKILL) seçenekleri açıkça ayrılır; kaydedilmemiş veri uyarısı gösterilir.
- `ProcessManager.terminate` korumayı yeniden doğrular; `kill(2)` dışında yöntem kullanmaz.

## 4. Komut Çalıştırma
- Kabuk (`sh -c`) kullanılmaz. Dış araçlar sabit yollarla ve argüman dizileriyle `Process` üzerinden çalıştırılır:
  - `/usr/sbin/system_profiler SPDisplaysDataType`
  - `/usr/sbin/diskutil info -plist /`
  - `/usr/bin/du -sk <yol>`
  - `/usr/bin/fdesetup status`, `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`, `/usr/sbin/spctl --status`, `/usr/bin/csrutil status`
- Kullanıcı girdisi hiçbir komuta argüman olarak aktarılmaz (arama/sorgu yalnızca bellek içi filtre).
- Dış komutlar zaman aşımına sahiptir (`sfltool dumpbtm` 8 sn, `codesign -dv` 5 sn, `launchctl` 4–6 sn); süre dolarsa süreç SIGTERM/SIGKILL ile sonlandırılır ve çıktı yok sayılır. Amaç, yanıt vermeyen bir sistem servisinin arayüzü kilitlemesini önlemektir.

## 5. İzinler
- Full Disk Access, Accessibility, Kamera/Mikrofon, Endpoint Security veya Network Extension **talep edilmez**.
- Korumalı klasörlere (Desktop, Documents, Downloads, …) erişim macOS TCC tarafından sorulur; kullanıcı reddederse tarama o kategoride "Erişim yok" olarak kalır.
- Yönetici yetkisi gereken işlemler (root süreç sonlandırma, sistem ayarları) yapılmaz; yalnızca raporlanır.

## 6. Güvenlik Denetimi (SecurityAuditor)
- Salt-okunur kontroller: FileVault (`fdesetup status`), Uygulama Güvenlik Duvarı, Gatekeeper (`spctl --status`), SIP (`csrutil status` — yalnızca ilk satırdaki genel durum değerlendirilir).
- Hiçbir ayar değiştirilmez; öneriler yalnızca metin olarak sunulur ve kullanıcıyı Sistem Ayarları'na yönlendirir.
- Özel yapılandırılmış SIP ("unknown / custom") dürüstçe "Bilinmiyor" olarak raporlanır.

## 7. Veri ve Gizlilik
- Tüm veriler yerel olarak `~/Library/Logs/MacSuite`, `~/Library/Application Support/MacSuite` ve SwiftUI tercihlerinde tutulur.
- Metrik geçmişi yalnızca sayısal özetlerdir (CPU %, bellek bayt, ağ hızı); dosya içerikleri veya kişisel veriler kaydedilmez.
- Denetim kayıtları düz metin JSONL'dir; kullanıcı dilediğinde silebilir.

## 8. Başlangıç Öğesi Güvenliği (StartupManager)
- **Açma/kapama yalnızca kullanıcı LaunchAgent'ları için** ve yalnızca `~/Library/LaunchAgents` veya `~/Library/Application Support/MacSuite/DisabledLaunchAgents` klasöründeki `.plist` dosyaları için yapılabilir; diğer tüm yollar reddedilir.
- Devre dışı bırakma **geri alınabilirdir**: `launchctl bootout gui/<uid> <plist>` ile durdurulur, plist `DisabledLaunchAgents` klasörüne taşınır (silinmez). Etkinleştirme plist'i geri taşır ve `launchctl bootstrap` çalıştırır.
- `/Library/LaunchAgents`, `/Library/LaunchDaemons` (yönetici izni gerekir) ve `/System/Library/...` Apple öğeleri **salt okunurdur**; sistem servisleri otomatik devre dışı bırakılmaz.
- Giriş / Arka Plan Öğeleri (`sfltool dumpbtm`) yalnızca görüntülenir; değiştirme Sistem Ayarları'na bırakılır.
- Her açma/kapama öncesi onay penceresi gösterilir ve işlem `audit.jsonl`'a (`startup.enable` / `startup.disable`) yazılır.
- İmza/yayıncı analizi `codesign -dv` ile yapılır; imzasız, programı eksik veya yayıncısı bilinmeyen öğeler uyarı rozetiyle işaretlenir. Bu analiz bilgilendirme amaçlıdır, engelleme amacı taşımaz.
- `sfltool`/`launchctl`/`codesign` sabit yollarla argüman dizisi olarak çalıştırılır; kabuk kullanılmaz.

## 9. Menü Çubuğu Gizliliği
- Menü çubuğu göstergeleri yalnızca aynı yerel metrikleri (`SystemMonitor.sample`) gösterir; ek izin, ağ erişimi veya veri paylaşımı yoktur.
- Gösterge seçimleri ve yenileme aralığı yalnızca yerel `UserDefaults`'ta saklanır.
- Menü çubuğu paneli salt-okunur istatistik sunar; dosya/işlem değiştiren tek düğme "Çıkış"tır.

## 10. Yinelenen Dosya Güvenliği (Duplicate Finder)
- Tarama **salt okunurdur**; hiçbir dosya otomatik silinmez. Sonuçlarda varsayılan olarak hiçbir dosya seçili değildir; "Önerilenleri Seç" her grupta en eski kopyayı korur.
- **Hard link'ler:** `lstat` inode karşılaştırmasıyla ek bağlantılar `isHardLinkCopy` işaretlenir; kazanılabilir alana yazılmaz ve `DuplicateTrasher` tarafından reddedilir. Yalnızca hard linklerden oluşan gruplar listelenmez.
- **Symlink'ler:** Taranmaz (takip edilmez); `DuplicateTrasher` yalnızca `S_IFREG` (normal dosya) kabul eder, `lstat` ile symlink reddedilir.
- **Paketler:** `.app`, `.photoslibrary` gibi paket klasörlerinin içine girilmez; gizli dosyalar varsayılan olarak atlanır.
- **Onay:** Çöp Kutusu'na taşıma öncesi onay penceresi; bir gruptaki tüm kopyalar seçildiyse açık "DİKKAT" uyarısı gösterilir. İşlem `audit.jsonl`'a (`duplicates.trash`) yazılır.
- **Sınırlar:** APFS klonları paylaşılan bloklar nedeniyle gerçek kazanımı üst sınırdan düşük gösterebilir; public API'de dosya bazlı paylaşılan blok bilgisi yoktur. Benzer fotoğraf (perceptual hash) tespiti henüz yoktur.

## 11. Rapor Güvenliği ve Gizliliği
- Raporlar **tamamen yerel** üretilir; hiçbir veri ağa gönderilmez. Dışa aktarma yalnızca kullanıcının `NSSavePanel` ile seçtiği konuma atomik yazma ile yapılır.
- HTML rapordaki tüm dinamik metinler (`&`, `<`, `>`, `"`, `'`) kaçırılır; dosya adları/denetim kayıtları tarayıcıda betik enjeksiyonu oluşturamaz.
- CSV hücrelerinde `=`, `+`, `@` veya sayı olmayan `-` ile başlayan değerlerin başına kesme işareti eklenerek formül enjeksiyonu (Excel/Numbers) engellenir; virgül/tırnak/yeni satırlar RFC 4180 kurallarıyla kaçırılır.
- Rapor kullanıcı adı, dosya yolları, çalışan işlem adları ve donanım bilgileri içerebilir; arayüzde paylaşım uyarısı gösterilir.
- Her dışa aktarma `audit.jsonl`'a `report.export` olarak (format, dosya adı, başarı, bayt) kaydedilir; rapor içeriği denetim kaydına yazılmaz.

## 12. Karantina Güvenliği (QuarantineStore)
- **İsteğe bağlı genişletme:** Ayarlar’daki “Yinelenenleri Karantina’ya taşı” / “Kaldırılan uygulamaları Karantina’ya taşı” tercihleri açıkken `DuplicateTrasher.moveToQuarantine` ve `AppUninstaller.uninstallToQuarantine` aynı `QuarantineStore` kurallarını uygular (normal dosya/klasör, symlink reddi; Uninstaller ayrıca `/Applications` veya `~/Applications` + `~/Library` önek doğrulamasını ve sistem uygulaması korumasını tekrar çalıştırır). Varsayılan kapalıdır; Çöp Kutusu kullanılır.
- **Arşiv yeri:** yalnızca `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` altı; her öğe kendi UUID klasöründe, orijinal yolu/boyutu/kategorisi/kaynağı `.meta.json` dosyasında tutulur.
- **Kabul kuralları:** yalnızca normal dosya (`S_IFREG`) ve klasör (`S_IFDIR`); `lstat` ile sembolik bağlantılar, aygıtlar, FIFO/socket'ler reddedilir. Karantinaya alma `Cleaner` içinde `SafetyPolicy.validate` geçtikten sonra çalışır.
- **Atomiklik:** taşıma başarılı olup meta yazımı başarısız olursa öğe olabildiğince geri taşınır ve boş arşiv klasörü kaldırılır.
- **Geri yükleme:** öğe yalnızca kayıtlı özgün yoluna taşınır; hedefte aynı adda dosya/klasör varsa işlem reddedilir (`destinationExists`) ve iki dosyaya da dokunulmaz.
- **Kalıcı silme:** tek öğe (`purge`) ve tümü (`purgeAll`) yalnızca UI'da onay alert'i sonrası çalışır; işlem `audit.jsonl`'a `quarantine.purge` / `quarantine.purgeAll` olarak yazılır. Geri yükleme de `quarantine.restore` olarak kaydedilir.
- **Çöp Kutusu ayrımı:** `category == .trash` öğeleri `useQuarantine` seçeneğinden bağımsız olarak karantinaya alınmaz; kalıcı silme yine `allowPermanentTrash` / açık onay gerektirir.
- **Sınır:** Karantinadaki öğeler kalıcı silinene kadar diskte yer kaplar; otomatik yaş bazlı temizleme yoktur (bilinçli olarak kullanıcıya bırakılmıştır).

## 13a. Gizlilik Merkezi Sınırı (PrivacyScanner)
- Yalnızca 6 bilinen tarayıcının `~/Library/Caches` altındaki önbellek klasörleri ölçülür ve isteğe bağlı olarak Karantina'ya taşınır.
- **Çerez, gezinme/indirme geçmişi, parolalar, oturum token'ları, Keychain ve profil verileri okunmaz, listelenmez, kopyalanmaz veya silinmez.** Bu kategoriler güvenlik ilkesi gereği desteklenmez.
- Taşıma öncesi `SafetyPolicy.validate` çalışır; işlem onay alert'i ister ve `audit.jsonl`'a `privacy.quarantine` olarak yazılır.
- Erişilemeyen klasörlerde (ör. TCC korumalı Safari önbelleği) hiçbir işlem yapılmaz; arayüz “erişim yok” gösterir.

## 13. Ayarlar, Dil ve Menü Çubuğu Modu
- Tüm tercihler yalnızca yerel `UserDefaults` (`settings.*`) altında saklanır; ağ veya telemetri yoktur.
- **Yalnızca menü çubuğunda çalış:** `NSApp.setActivationPolicy(.accessory)` yalnızca Dock simgesini gizler; yetki yükseltmez, daemon kurmaz, erişilebilirlik/Full Disk Access istemez. Kapatıldığında `.regular` ile Dock simgesi geri gelir.
- **Görünüm modu / tema / dil:** yalnızca arayüz görünürlüğünü ve metinleri değiştirir; güvenlik politikası, whitelist veya silme davranışı üzerinde etkisi yoktur. Karantina tercihleri yalnızca hedefi (Çöp Kutusu ↔ Karantina) değiştirir; onay ve denetim kaydı zorunluluğu her iki durumda da korunur.
- Sistem geçmişi (`system-history.jsonl`) yalnızca sayısal metrikler ve donanım özeti içerir; dosya yolu, dosya adı veya kişisel içerik kaydetmez (en yoğun işlem adı ve CPU yüzdesi hariç — bu da yerel denetim amaçlıdır).
