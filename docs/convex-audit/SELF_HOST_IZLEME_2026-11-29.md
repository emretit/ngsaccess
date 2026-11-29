**Çalışıyor mu?** Evet. 157.90.114.86'da `ngs-monitor` her 5 dakikada 12 kontrol yapıyor (sunucu geneli + NGS). Sorun olursa **emretit@gmail.com**'a Resend ile e-posta gidiyor.
**Test:** Bilerek bir KRİTİK alarm üretildi; mail gitti (Resend id `01a226c8-f67b-7418-8605-4ea1d6db880f`). Alarm kaldırılınca "DÜZELDİ" maili gitti (id `01a226c9-47b8-773a-a49e-49b4c05f3a95`).
**Emre:** Gelen kutunda (gerekirse spam'de) bu iki maili kontrol et. Konular:
- "[Pafta izleme] KRİTİK: 1 sorun" (ilk test, sunucu adı sonra düzeltildi)
- "[Hetzner 157.90.114.86 (NGS + Pafta) izleme] DÜZELDİ: 1 kontrol"

Gelmediyse bana yaz.
**Kaynak etkisi:** bir koşu <1 sn duvar saati, ~0,7 sn CPU (10:15 UTC ilk zamanlı koşu: başarılı, alarm 0), 5 dakikada bir.
**Pafta CEO için:** kendi kontrollerini `/etc/ngs-monitor.d/<ad>.sh` olarak ekler. Sözleşme: çıkış 0/1/2 + tek satır mesaj. README: `/etc/ngs-monitor.d/README.md`.

# Sunucu izleme (e-posta alarmı) — 29 Kasım 2026

Plan: [SELF_HOST_GECIS_PLANI_2026-11-28.md](SELF_HOST_GECIS_PLANI_2026-11-28.md) A5. Emre onayı (2026-11-29): "Ortak: sunucu geneli + NGS ben kurayım, Pafta servis kontrollerini Pafta CEO eklesin". Alarm kanalı **yalnız e-posta**.
- Pafta servislerine, Convex çıkış kuralına, Cloud'a, cihazlara, DNS'e, web'e ve mobile dokunulmadı; commit yok.
- Cloud'dan yalnız iki değer **okundu**: `RESEND_API_KEY`, `MAIL_FROM_EMAIL`.

## 1. Kurulanlar

| Öğe | Yer | Kopya (secret'sız) |
|---|---|---|
| Script | `/usr/local/sbin/ngs-monitor.sh` (`--dry-run`: mail/durum yazmadan sonuçları listeler) | [ngs-monitor.sh](../../infra/convex-selfhost/monitor/ngs-monitor.sh) |
| Unit + timer | `ngs-monitor.service` (oneshot, Nice=10) + `ngs-monitor.timer` (`*:0/5`, enabled) | [service](../../infra/convex-selfhost/monitor/ngs-monitor.service), [timer](../../infra/convex-selfhost/monitor/ngs-monitor.timer) |
| Ayar | `/etc/ngs-monitor.env` (0600): `RESEND_API_KEY`, `MAIL_FROM`, `MAIL_TO`, `HC_PING_URL` (boş), `REPEAT_SEC=3600`, `MONITOR_NAME` | [ngs-monitor.env.example](../../infra/convex-selfhost/monitor/ngs-monitor.env.example) |
| Drop-in dizini | `/etc/ngs-monitor.d/` + `README.md` | [README.md](../../infra/convex-selfhost/monitor/README.md) |
| Durum | `/var/lib/ngs-monitor/` (`alert.<id>`: seviye + son mail zamanı; `restart.<konteyner>`) | — |

**Anahtarın aktarımı:** `RESEND_API_KEY` ve `MAIL_FROM_EMAIL` Cloud'dan (`dev:notable-tern-4`) `convex env get` ile okundu. Değerler pipe ile doğrudan sunucudaki `cat > /etc/ngs-monitor.env` komutuna gitti; ekrana, dosyaya ya da rapora yazılmadı. Doğrulamada yalnız uzunluk görüldü (anahtar 36 karakter, gönderen adresi `***@ngsplus.app`). Cloud okuma dizini sonra silindi.

## 2. Kontroller

| id | Ne | Uyarı / Kritik | İlk koşu |
|---|---|---|---|
| `disk` | `/` doluluk | ≥%70 / ≥%85 | %36 |
| `mem` | MemAvailable | <1536 MB / <768 MB | 8.729 MB |
| `oom` | `journalctl -k` son 60 dk OOM satırı | — / >0 | yok |
| `load` | 15 dk load average (8 çekirdek) | >8 / >16 | 0,31 |
| `failed_units` | `systemctl --failed` (yedek job'ları dahil) | >0 / — | 0 |
| `certs` | `nginx -T` içindeki **tüm** `ssl_certificate` dosyaları (Pafta, openclaw, relay, api, site) | <14 gün / <7 gün | 5 sertifika ≥14 gün |
| `convex_containers` | 4 ngs-convex konteyneri running/healthy; restart sayısı artışı | restart / durmuş-unhealthy | 4 çalışıyor |
| `api_version` | `https://api.ngsplus.app/version` | — / ≠200 | 200 |
| `site_card_reader` | `https://site.ngsplus.app/card-reader` | — / ≠200 | 200 |
| `backup_hourly` | journal'daki son "OK:" satırı (gecelik de sayılır) | — / >2 sa | 54 dk |
| `backup_nightly` | son gecelik "OK:" | — / >26 sa | 9 sa |
| `bridge` | ngs-hik-event-bridge aktif; son 10 dk `post_pending`/`drop`/`queue_error` | olay var / aktif değil | aktif |
| `bridge_queue` | `/var/lib/ngs-hik-event-bridge/queue` dosya sayısı / en eski | — / >100 ya da >5 dk | **dizin yok, atlanıyor** (A2 köprü yükseltmesinden sonra otomatik devreye girer) |
| `dropin.<ad>` | `/etc/ngs-monitor.d/*.sh` | çıkış 1 / çıkış 2 | şu an drop-in yok |

**Gürültü kuralı:**
- Aynı kontrol için en fazla **saatte bir** mail (`REPEAT_SEC`). Seviye yükselirse (UYARI → KRİTİK) hemen gider.
- Kontrol düzelince ya da drop-in silinince **"DÜZELDİ"** maili gelir.
- Bir koşudaki tüm alarmlar **tek mailde** toplanır.

Her gönderim Resend id'siyle journal'a yazılır (`journalctl -u ngs-monitor`).

## 3. Test alarmı (2026-11-29 ~10:10 UTC)

1. Geçici drop-in `/etc/ngs-monitor.d/zz-test-alarm.sh` (çıkış 2) → `systemctl start ngs-monitor` → "mail gönderildi: … KRİTİK: 1 sorun → resend `01a226c8-f67b-7418-8605-4ea1d6db880f`".
2. Drop-in silindi. İlk koşu "düzeldi" üretmedi, çünkü kaldırılan kontrol sonuçlarda görünmüyordu. **Hata düzeltildi:** artık raporlanmayan eski alarm da "düzeldi" sayılıyor. Ayrıca sunucu adı "Pafta" yerine `MONITOR_NAME` oldu.
3. Düzeltilmiş sürüm → "mail gönderildi: … DÜZELDİ: 1 kontrol → resend `01a226c9-47b8-773a-a49e-49b4c05f3a95`". Durum dizininde açık alarm kalmadı.

Resend iki isteği de kabul edip id döndü. **Teslimatı Emre'nin gelen kutusunda doğrulaması gerekiyor.**

## 4. Kaynak etkisi

`time ngs-monitor.sh --dry-run`: **1,78 sn** gerçek süre, 0,41 sn user + 0,46 sn sys CPU. Ağır kısım `docker inspect` ×4, `nginx -T` ve 2 HTTPS isteği. 5 dakikada bir koşuyor, yani ortalama CPU yükü ~%0,03. Bellek ihmal edilebilir. Diğer servislere yazma yok; `nginx -T` yalnız okur.

## 5. Pafta CEO için — drop-in nasıl eklenir

1. `/etc/ngs-monitor.d/pafta-<ad>.sh` oluştur, `chmod 0755` yap. **Yalnız okuma** yapsın.
2. **Çıkış kodu = seviye:** `0` OK, `1` UYARI, `2` KRİTİK.
3. **stdout ilk satır = mesaj:** tek satır, secret içermez. Süre en fazla 30 sn.
4. Dene: `ngs-monitor.sh --dry-run` (mail atmaz, `dropin.pafta-<ad>` satırını gösterir).

Örnek ve ayrıntı: sunucuda `/etc/ngs-monitor.d/README.md` ([kopya](../../infra/convex-selfhost/monitor/README.md)). Disk, RAM, sertifika (Pafta'nınkiler dahil), OOM ve failed unit zaten ortak kontrollerde; Pafta yalnız kendi servis sağlığını eklemeli (pafta-api, seo-worker, gotenberg vb.).

## 6. Healthchecks.io (sunucu tamamen düşerse) — Emre için 4 adım

Monitor her koşuda `HC_PING_URL`'ye ping atacak şekilde hazır; şu an boş, atlanıyor.

1. **Hesap aç:** https://healthchecks.io → "Sign Up", ücretsiz plan, e-posta: emretit@gmail.com.
2. **Check oluştur:** "Add Check" → ad `hetzner-157-monitor` → Schedule **Period 5 dakika, Grace 10 dakika**.
3. **Bildirim:** "Integrations" bölümünde e-posta varsayılan açıktır; bu check için işaretli olduğunu kontrol et.
4. **Ping URL'sini ilet:** check sayfasındaki `https://hc-ping.com/<uuid>` adresi.
   - Bu adres yalnız "ben yaşıyorum" sinyali gönderebilir. Hesaba erişim vermez, veri okutmaz.
   - En kötü ihtimalle biri sahte ping atıp "sunucu düştü" alarmını bastırabilir. Bu yüzden **düşük riskli**.
   - **Öneri:** Orca sohbetine yapıştırman yeterli. Ben sunucuda `/etc/ngs-monitor.env` içindeki `HC_PING_URL=` satırına yazarım, sonra bir koşuyla Healthchecks'te "up" göründüğünü doğrularım (~2 dk).
   - Yine de saklı kalsın istersen URL'yi `ssh` ile kendin ekleyebilirsin: `sudo sed -i 's|^HC_PING_URL=.*|HC_PING_URL=https://hc-ping.com/<uuid>|' /etc/ngs-monitor.env`.

## 7. Geri alma

```sh
systemctl disable --now ngs-monitor.timer
rm /etc/systemd/system/ngs-monitor.{service,timer} /usr/local/sbin/ngs-monitor.sh && systemctl daemon-reload
rm -rf /var/lib/ngs-monitor /etc/ngs-monitor.env      # env: Resend anahtarı kopyası
# /etc/ngs-monitor.d/ içinde Pafta drop-in'leri varsa önce onlara haber ver
```

Kurulum hiçbir servisi yeniden başlatmadı ve config değiştirmedi; geri alma da etkilemez.

## 8. Açık kalanlar

- Emre: iki test mailinin geldiğini doğrula (§3).
- Emre: Healthchecks hesabı + ping URL (§6).
- Pafta CEO: Pafta servis drop-in'leri (§5).
- A2 köprü yükseltmesinden sonra `bridge_queue` kontrolü kendiliğinden devreye girer; ilk koşuda `--dry-run` ile bakılmalı.
- Not: Monitor, Cloud'un kullandığı Resend anahtarını kullanıyor. İleride yalnız gönderim yetkili ayrı bir anahtar (plan A5) daha iyi olur; Resend panelinde 2 dk'lık iş.
