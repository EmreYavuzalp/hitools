# AGENTS.md

Bu depo, Hikvision **HiTools Delivery 2.2.1** Windows uygulamasını Linux'ta **Wine** ile çalıştırmak için gereken ayarları, başlatma betiğini ve bilinen sorunların çözümlerini içerir. Uygulamanın kendisi depoda tutulmaz.

## Ortam

| Bileşen | Sürüm / Değer |
|---|---|
| Dağıtım | Linux Mint 22.3 (Ubuntu 24.04 "noble" tabanlı) |
| Wine | WineHQ `winehq-stable` **11.0** (Ubuntu deposundaki 9.0 **çalışmaz**) |
| Wine prefix | `~/.wine`, 64 bit, Windows 10 |
| Uygulama | HiTools Delivery 2.2.1, Electron 43.3.0 / Chromium 150 |
| Kurulum yeri | `~/.wine/drive_c/Program Files/HiToolsDelivery/` |

### Önemli dizinler (prefix içinde)

- `Program Files/HiToolsDelivery/client/`: `HiToolsDelivery.exe`, `resources/app.asar`, gömülü `redis/` ve `nginx/`
- `Program Files/HiToolsDelivery/userData/`: veritabanı (`dbSqlite/`), loglar (`log/`), çalışan nginx kopyası (`plugins/base/nginx/`)
- `users/<kullanıcı>/AppData/Roaming/hitoolsdelivery/`: Electron profil verisi
- `Program Files (x86)/Web Plugins/`, `Program Files (x86)/LocalServiceComponents/`: 32 bit web video eklentileri (uygulama ilk açılışta kurar)

## Kurulum

1. Ubuntu'nun Wine paketlerini kaldırıp WineHQ'dan Wine 11 kurun:
   ```bash
   sudo apt remove wine wine64 wine32:i386 libwine libwine:i386 fonts-wine
   sudo dpkg --add-architecture i386
   sudo mkdir -pm755 /etc/apt/keyrings
   wget -O - https://dl.winehq.org/wine-builds/winehq.key | sudo gpg --dearmor -o /etc/apt/keyrings/winehq-archive.key -
   sudo wget -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources
   sudo apt update
   sudo apt install --install-recommends winehq-stable
   ```
2. Kurulum dosyasını çalıştırın: `wine HiToolsDeliverySetup_EN.exe`
3. Redis düzeltmesini uygulayın (aşağıdaki 2. soruna bakın):
   ```bash
   wine reg add 'HKCU\Software\Wine\AppDefaults\redis-server.exe' /v Version /t REG_SZ /d win7 /f
   ```
4. Uygulamayı **her zaman** başlatma betiğiyle açın:
   ```bash
   ./hitools-baslat.sh
   ```

## Bilinen sorunlar ve çözümleri

### 1. Wine 9.0'da pencere açılırken uygulama kapanıyor (çıkış kodu 3)
- **Belirti:** Loglar `renderer preload mark ... preload bundle end` satırında bitiyor ve `before-quit` kaydı yok.
- **Sebep:** Ana süreçte bir Chromium CHECK hatası tetikleniyor (`EXCEPTION_BREAKPOINT 0x80000003`). Chromium 150, Wine 9.0'da olmayan API'lere ihtiyaç duyuyor. `--no-sandbox`, `--disable-gpu` ve `--force-device-scale-factor=1` bayrakları sorunu çözmüyor.
- **Çözüm:** WineHQ'dan Wine 11 kurmak.

### 2. Redis başlamıyor: `Redis exited before becoming ready`
- **Belirti:** Uygulama logunda `Task_Init_Listen ... Redis exited before becoming ready` görülüyor. `client/redis/server_log.txt` içinde şu satırlar var:
  ```
  FDAPI: std exception
  Could not create server TCP listening socket ...: listen: Geçersiz blok.
  ```
- **Sebep:** Gömülü `redis-server.exe` (Windows için Redis 5.0.14.1), Windows 8 ve sonrasında `SIO_LOOPBACK_FAST_PATH` (`_WSAIOW(IOC_VENDOR,16)`) çağrısını yapıyor. Wine 11 bu çağrıyı desteklemiyor.
- **Çözüm:** Wine'da yalnızca `redis-server.exe` için Windows 7 sürümünü bildirmek (Kurulum 3. adım). Uygulamanın geri kalanı Windows 10 modunda kalır.
- **Doğrulama:** Elle test etmek için:
  ```bash
  cd "$HOME/.wine/drive_c/Program Files/HiToolsDelivery/client"
  wine 'C:\Program Files\HiToolsDelivery\client\redis\redis-server.exe' \
       'C:\Program Files\HiToolsDelivery\client\redis\redis.windows-service.conf' \
       --port 30123 --bind 127.0.0.1 --requirepass test
  # server_log.txt içinde "Ready to accept connections" görülmeli
  ```
  Çalışma dizini `client/` olmalıdır, çünkü yapılandırmada `dir ../userData` yazıyor.

### 3. nginx hiç başlamıyor (9090 portu kapalı)
- **Belirti:** `userData/plugins/base/nginx/logs/error.log` içinde `CreateFile() ".../logs/nginx.pid" failed (2: File not found)` hatası görülüyor. Uygulama konsolunda `nginx exit: 1` yazıyor.
- **Sebep:** Uygulamada bir mantık hatası var. `initNginx` içinde `fixConfPort` sonucu `needsRestart=false` dönünce `nginx -s reload` gönderiliyor. Ancak nginx hiç başlatılmadığı için yeniden yükleme başarısız oluyor. Uygulama kapanırken nginx'i durdurduğu için sorun her açılışta tekrarlanıyor.
- **Çözüm:** `hitools-baslat.sh`, uygulamayı açmadan önce nginx'i başlatır. Böylece uygulamanın gönderdiği `reload` çalışan bir sürece ulaşır.
- **Doğrulama:** `curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:9090/` komutu `200` döndürmeli.

### 4. `sso-init failed (non-blocking) Error: spawn EFTYPE`
- Yalnızca ilk açılışta, web eklentileri kurulurken görüldü. Sonraki açılışlarda tekrarlanmadı ve `sso-init done ... err=none` yazıldı. 32 bit programlar Wine 11'de sorunsuz çalışıyor.

### Açık konu
- `WebPluginService.exe` (32 bit web video eklentisi) başlatılıyor ama kısa süre sonra kapanıyor. Cihaz web sayfalarında canlı görüntüyü etkileyebilir. Henüz incelenmedi.

### Zararsız log satırları (göz ardı edilebilir)
- `GetFileInformationByName` / `FlsGetValue2 not found in kernelbase.dll`: isteğe bağlı API yoklaması, eksik DLL değil.
- `WSALookupServiceBegin failed`, `SIO_ADDRESS_LIST_SORT failed`, `DCompositionCreateDevice3 failed`, `ole:ensure_mta Failed`
- `taskkill /im WebPluginService.exe /f` hataları: Uygulama başlamadan önce eski süreçleri kapatmaya çalışıyor, kapatacak süreç olmayınca bu hata çıkıyor.

## Hata ayıklama ipuçları

- **Tek örnek kilidi:** Uygulama zaten açıksa ikinci kopya hemen `exit 0` ile kapanır. Test etmeden önce açık kopyayı kapatın: `wine taskkill /F /IM HiToolsDelivery.exe`
- **Loglar:**
  - `userData/log/electron-log/electron-log-YYYY-MM-DD.log`: ana süreç. Hataları görmek için `grep "\[error\]"` kullanın.
  - `userData/log/unifyx/`: veritabanı ve SDK.
  - `userData/log/addon/`: yerel eklentiler.
- **Wine izleme:** `WINEDEBUG=-all,+process` (süreç başlatmaları), `+seh` (istisnalar), `+winsock` (ağ). `-all` ifadesi **başta** olmalı, aksi halde sonraki ayarları da kapatır.
- **`app.asar` incelemesi:** Sistemde node yoksa Python ile okuyun. Başlık yapısı: 16 bayt önek, `<I` başlık boyutu (12. bayt konumunda), ardından JSON dosya ağacı. Ana süreç kodu `dist-electron/main/` altında. Redis `businessWorker-*.js` içinde, nginx/SSO `workerBridge-*.js` içinde başlatılıyor.
- **Sırlar:** Uygulama Redis'i her açılışta rastgele bir `--requirepass` ile başlatıyor. Bu değeri loglara, issue'lara veya commit'lere koymayın.

## Depo kuralları

- Kurulum dosyalarını (`HiToolsDeliverySetup_EN.exe` / `.zip`, yaklaşık 144 MB) commit etmeyin. GitHub 100 MB'tan büyük dosyaları reddeder; bu dosyalar `.gitignore` içinde.
- Wine prefix'inden (`~/.wine`) hiçbir dosya depoya girmemeli.
- Betiklerde kullanıcıya özel mutlak yollar yerine `$HOME` kullanın.
