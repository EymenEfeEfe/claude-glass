# Claude Glass

Claude Code için cam arayüz: Rönesans tablolarının üstünde yüzen Liquid Glass parçaları. Linux'ta [Quickshell](https://quickshell.org) ile, Windows'ta Python ve Qt ile çalışır.

*A Liquid Glass desktop interface for Claude Code on Linux and Windows, floating over Renaissance paintings. The UI is in Turkish.*

![Açılış ekranı](ekran/acilis.jpg)

| Sohbet | İzin isteği |
|---|---|
| ![Sohbet](ekran/sohbet.jpg) | ![İzin](ekran/izin.jpg) |

## Neler var
- Kendi Claude Code girişinle çalışır, ayrı API anahtarı gerekmez
- Eski sohbetlerini listeler ve kaldığı yerden devam eder
- Claude dosya yazmadan ya da komut çalıştırmadan önce ne yapacağını gösterip sorar; geri alınamayabilecek komutlarda uyarır
- Model ve izin seçimi, `/` komutları, resim ve dosya ekleme
- 5 saatlik ve haftalık limit göstergesi
- Dört tablo: Atina Okulu, Kana'da Düğün, Babil Kulesi, Karda Avcılar

## Windows'ta kurulum
Gerekenler: Windows 10 ya da 11, [Python 3.10+](https://www.python.org/downloads/) (`winget install Python.Python.3.13`) ve giriş yapılmış [Claude Code](https://claude.com/claude-code).

1. Bu sayfadan **Code > Download ZIP** ile indir ve kalıcı bir klasöre çıkar.
2. `windows\kur.bat` dosyasına çift tıkla.
3. Başlat menüsünden **Claude Glass** aç.

Klasörü taşırsan `kur.bat`'ı bir daha çalıştır. Kaldırmak için: `windows\kur.bat -Kaldir`

## Linux'ta kurulum
Gerekenler: `quickshell` (git sürümü), Qt 6, Python 3 ve giriş yapılmış [Claude Code](https://claude.com/claude-code).
Yazı tipleri: Inter, Material Symbols Rounded, JetBrainsMono Nerd Font.
İsteğe bağlı: `zenity` (dosya seçme), `wl-clipboard` (resim yapıştırma), `libnotify` (bildirim).

```bash
git clone https://github.com/EymenEfeEfe/claude-glass
cd claude-glass
bin/claude-glass        # açar
bin/claude-glass kur    # uygulama menüsüne ekler
```

## Kısayollar
| Tuş | İş |
|---|---|
| `Enter` / `Shift+Enter` | Gönder / alt satır |
| `Ctrl+N` | Yeni sohbet |
| `Ctrl+K` | Sohbetlerde ara |
| `Ctrl+B` | Kenar çubuğu |
| `Ctrl+G` | Sıradaki tablo |
| `Esc` | Durdur |

## Bilinmesi gerekenler
- Linux'ta Arch, Hyprland ve NVIDIA üzerinde denendi. Windows sürümü GitHub'ın Windows makinesinde otomatik denenir, gerçek bir bilgisayarda henüz denenmedi.
- Resmî bir Anthropic ürünü değildir. Claude, Anthropic'in markasıdır.
- Tablolar kamu malıdır, görseller Wikimedia Commons'tan.
- Claude ile birlikte yazıldı.
