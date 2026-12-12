# i915 165Hz flicker fix (GNOME / Wayland)

[Türkçe](#türkçe) · [English](#english)

---

## Türkçe

Intel iGPU (i915) tarafından sürülen yüksek yenileme hızlı (165Hz) dizüstü ekranlarında, **ekran bir süre boşta kaldıktan sonra** (fareyi oynatınca, bir tuşa basınca) oluşan **anlık kararma / göz kırpma** sorununa geçici çözüm.

### Belirtiler

- Sadece yüksek yenileme hızında (ör. 165Hz) olur, 60Hz'de olmaz.
- Ekran ~1 saniye hareketsiz kaldıktan sonra ilk hareketle birlikte ekran bir an kararır.
- Ekranda sürekli hareket varken (ör. video oynarken) hiç olmaz.
- Windows'ta olmaz, sadece Linux'ta.

### Neden

Sorun Linux Intel ekran sürücüsünde (i915). 165Hz'de ekran boşta kalıp yeniden çizime başladığında panel bir an kararıyor. Kök neden henüz bulunamadı. Aşağıdakiler denendi ve **hiçbiri işe yaramadı**:

| Denenen | Sonuç |
|---|---|
| VRR kapatma | ❌ |
| HDR kapatma | ❌ |
| `i915.enable_psr=0` | ❌ (panel PSR'yi zaten desteklemiyor) |
| `i915.enable_sagv=0` | ❌ |
| `i915.enable_dc=0` | ❌ |
| `i915.enable_fbc=0` | ❌ |
| DRRS kapatma (`i915_drrs_ctl`) | ❌ |
| Yazılım imleci (`MUTTER_DEBUG_DISABLE_HW_CURSORS=1`) | ❌ |

### Çözüm

1. **Keep Redraw** (GNOME Shell uzantısı): Ekranın sol üst köşesindeki 1 piksellik, görünmez bir noktayı her karede çok az değiştirir. Böylece ekran hiç boşta kalmaz ve kararma oluşmaz.
2. **refresh-by-power** (isteğe bağlı systemd kullanıcı servisi):
   - **Prizde:** En yüksek yenileme hızına geçer ve uzantıyı açar.
   - **Pilde:** ~60Hz'e geçer ve uzantıyı kapatır. 60Hz'de titreme olmadığı için pil korunur.
   - Harici ekran bağlıyken hiçbir şey yapmaz.

**Bedeli:** İşlemci kullanımında ~%0,5 artış (pratikte hissedilmez). Intel GPU daha az uyuduğu için güç tüketimi bir miktar artar.

### Kurulum

```bash
git clone https://github.com/bludyy/i915-165hz-flicker-fix.git
cd i915-165hz-flicker-fix
./install.sh                     # uzantı + pil/priz servisi
# ./install.sh --no-power-service  # sadece uzantı
```

Ardından **oturumu kapatıp açın**.

Otomatik seçilen modları görmek için:

```bash
~/.local/bin/refresh-by-power.sh --dry-run
```

Modları elle belirlemek isterseniz `~/.config/refresh-by-power.conf` dosyasını oluşturun:

```bash
HIGH_MODE=3072x1920@165.002
LOW_MODE=3072x1920@60.001
```

### Giriş ekranı (isteğe bağlı)

Giriş ekranı (GDM) varsayılan olarak 60Hz'de açılır. Giriş ekranının da sizin ekran ayarınızla (ör. 165Hz) açılmasını ve Keep Redraw'ın orada da çalışmasını isterseniz şunu çalıştırın. Bu betik yalnızca Debian/Ubuntu'daki GDM için çalışır.

```bash
sudo ./install-login-screen.sh
```

Etkili olması için bilgisayarı yeniden başlatın. Kaldırmak için:

```bash
sudo ./install-login-screen.sh --uninstall
```

### Kaldırma

```bash
./uninstall.sh
```

### Test edilen sistem

- Lenovo Yoga Pro 9 16IRP8 (83BU), Intel Raptor Lake Iris Xe + NVIDIA RTX 4070 Laptop
- Panel: CSO 0x1418, 3072x1920, 165Hz, eDP + DSC
- Ubuntu, kernel 7.3, GNOME 51 (Wayland)

Benzer bir sorunu olan aynı ailedeki başka bir model (Slim Pro 9 14IRP8): [Fedora Discussion](https://discussion.fedoraproject.org/t/lenovo-slim-yoga-pro-9i-video-and-speaker-issues/101858)

Başka bir cihazda denediyseniz sonucu bir issue olarak paylaşın.

---

## English

A workaround for the **brief black flash / blink** on high-refresh (165Hz) laptop panels driven by the Intel iGPU (i915). The flash happens **on the first update after the screen has been idle** (moving the mouse, pressing a key).

### Symptoms

- Happens only at high refresh rates (e.g. 165Hz), never at 60Hz.
- After ~1 second without screen updates, the first movement makes the screen go black for an instant.
- Never happens while something is constantly animating (e.g. a playing video).
- Happens only on Linux, not on Windows.

### Cause

The bug is in the Linux Intel display driver (i915). At 165Hz the panel blanks for an instant when the screen resumes drawing after being idle. The root cause is not yet known. The following were tried and **none of them helped**:

| Tried | Result |
|---|---|
| Disabling VRR | ❌ |
| Disabling HDR | ❌ |
| `i915.enable_psr=0` | ❌ (the panel does not support PSR anyway) |
| `i915.enable_sagv=0` | ❌ |
| `i915.enable_dc=0` | ❌ |
| `i915.enable_fbc=0` | ❌ |
| Disabling DRRS (`i915_drrs_ctl`) | ❌ |
| Software cursor (`MUTTER_DEBUG_DISABLE_HW_CURSORS=1`) | ❌ |

### Fix

1. **Keep Redraw** (GNOME Shell extension): slightly changes an invisible 1-pixel dot in the top-left corner on every frame. The screen never goes idle, so the blink never occurs.
2. **refresh-by-power** (optional systemd user service):
   - **On AC:** switches to the highest refresh rate and enables the extension.
   - **On battery:** switches to ~60Hz and disables the extension. There is no flicker at 60Hz, so battery is saved.
   - Does nothing while an external monitor is connected.

**Cost:** about 0.5% more CPU use (not noticeable in practice). Power use goes up somewhat because the Intel GPU sleeps less.

### Install

```bash
git clone https://github.com/bludyy/i915-165hz-flicker-fix.git
cd i915-165hz-flicker-fix
./install.sh                     # extension + power service
# ./install.sh --no-power-service  # extension only
```

Then **log out and back in**.

To see the automatically chosen modes:

```bash
~/.local/bin/refresh-by-power.sh --dry-run
```

To set the modes yourself, create `~/.config/refresh-by-power.conf`:

```bash
HIGH_MODE=3072x1920@165.002
LOW_MODE=3072x1920@60.001
```

### Login screen (optional)

The login screen (GDM) starts at 60Hz by default. To make it use your display settings (e.g. 165Hz) and run Keep Redraw there too, run the script below. It works only with GDM on Debian/Ubuntu.

```bash
sudo ./install-login-screen.sh
```

Reboot for it to take effect. To remove:

```bash
sudo ./install-login-screen.sh --uninstall
```

### Uninstall

```bash
./uninstall.sh
```

### Tested on

- Lenovo Yoga Pro 9 16IRP8 (83BU), Intel Raptor Lake Iris Xe + NVIDIA RTX 4070 Laptop
- Panel: CSO 0x1418, 3072x1920, 165Hz, eDP + DSC
- Ubuntu, kernel 7.3, GNOME 51 (Wayland)

A similar report on another model in the same family (Slim Pro 9 14IRP8): [Fedora Discussion](https://discussion.fedoraproject.org/t/lenovo-slim-yoga-pro-9i-video-and-speaker-issues/101858)

If you try it on another device, please share the result as an issue.
