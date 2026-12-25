# Claude Glass

Claude Code için cam arayüz: Rönesans tablolarının üstünde yüzen Liquid Glass parçaları. Linux ve Wayland için, [Quickshell](https://quickshell.org) ile yazıldı.

*A Liquid Glass desktop interface for Claude Code on Linux, floating over Renaissance paintings. The UI is in Turkish.*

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

## Kurulum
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
- Arch Linux, Hyprland ve NVIDIA üzerinde denendi, başka yerde denenmedi.
- Resmî bir Anthropic ürünü değildir. Claude, Anthropic'in markasıdır.
- Tablolar kamu malıdır, görseller Wikimedia Commons'tan.
- Claude ile birlikte yazıldı.
