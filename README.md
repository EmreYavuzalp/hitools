# HiTools Delivery'yi Linux'ta Wine ile çalıştırma

Hikvision **HiTools Delivery 2.2.1** yalnızca Windows için sunuluyor. Bu depo, programın Linux'ta (Linux Mint 22.3 / Ubuntu 24.04) Wine ile çalışması için gereken adımları ve bir başlatma betiğini içeriyor.

> Bu depoda HiTools Delivery'nin kendisi yok. Kurulum dosyasını Hikvision'dan indirmeniz gerekiyor.

## Hızlı kurulum

### 1. Wine 11'i kurun

Ubuntu/Mint deposundaki **Wine 9.0 ile program açılmıyor**: pencere yüklenirken kapanıyor. WineHQ'dan güncel sürümü kurun:

```bash
sudo apt remove wine wine64 wine32:i386 libwine libwine:i386 fonts-wine
sudo dpkg --add-architecture i386
sudo mkdir -pm755 /etc/apt/keyrings
wget -O - https://dl.winehq.org/wine-builds/winehq.key | sudo gpg --dearmor -o /etc/apt/keyrings/winehq-archive.key -
sudo wget -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources
sudo apt update
sudo apt install --install-recommends winehq-stable
wine --version   # wine-11.x olmalı
```

### 2. HiTools Delivery'yi kurun

```bash
wine HiToolsDeliverySetup_EN.exe
```

### 3. Redis düzeltmesini uygulayın

Programla gelen Redis, Wine'da olmayan bir Windows 8 özelliği yüzünden açılmıyor. Wine'ı yalnızca Redis için Windows 7 gibi davranacak şekilde ayarlayın:

```bash
wine reg add 'HKCU\Software\Wine\AppDefaults\redis-server.exe' /v Version /t REG_SZ /d win7 /f
```

### 4. Programı betikle başlatın

```bash
git clone https://github.com/EmreYavuzalp/hitools.git
cd hitools
./hitools-baslat.sh
```

Programı masaüstü kısayolu yerine **bu betikle** açın. Program nginx'i kendisi başlatmıyor, betik önce nginx'i başlatıp sonra programı açıyor.

## Ne düzeltiliyor?

| Sorun | Belirti | Çözüm |
|---|---|---|
| Wine 9.0 çok eski | Program açılırken kapanıyor | Wine 11 |
| Redis açılmıyor | Logda `Redis exited before becoming ready` | Redis için Windows 7 ayarı |
| nginx başlamıyor | Cihaz web/SSO sayfaları açılmıyor, 9090 portu kapalı | `hitools-baslat.sh` |

## Bilinen eksikler

- Web video eklentisi (`WebPluginService.exe`) açılıp kısa süre sonra kapanıyor. Cihaz web sayfalarındaki canlı görüntü çalışmayabilir.
- Cihaz arama, veritabanı ve ana arayüz çalışıyor. Diğer özellikler tek tek test edilmedi.

## Sorun giderme

Programın logları şu klasörde:

```
~/.wine/drive_c/Program Files/HiToolsDelivery/userData/log/
```

Ayrıntılı teknik notlar, sorunların sebepleri ve hata ayıklama ipuçları için [AGENTS.md](AGENTS.md) dosyasına bakın.
