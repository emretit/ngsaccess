# ngs-monitor — sunucu izleme (157.90.114.86)

Her 5 dakikada (`ngs-monitor.timer`) `/usr/local/sbin/ngs-monitor.sh` çalışır. Sorun olursa Resend ile **e-posta** gönderir (`MAIL_TO`, `/etc/ngs-monitor.env`).

- Aynı kontrol için en fazla **saatte bir** mail gider. Seviye yükselirse (UYARI → KRİTİK) hemen gider.
- Kontrol düzelince **"DÜZELDİ"** maili gelir.
- Healthchecks ping'i: `HC_PING_URL` doluysa her koşuda atılır.

## Yerleşik kontroller

| id | Ne | Uyarı / Kritik |
|---|---|---|
| `disk` | `/` doluluk | ≥%70 / ≥%85 |
| `mem` | MemAvailable | <1536 MB / <768 MB |
| `oom` | `journalctl -k` son 60 dk OOM | — / >0 |
| `load` | 15 dk load average | >çekirdek / >2×çekirdek |
| `failed_units` | `systemctl --failed` | >0 / — |
| `certs` | `nginx -T` içindeki tüm `ssl_certificate` dosyaları (Pafta dahil) | <14 gün / <7 gün |
| `convex_containers` | 4 ngs-convex konteyneri running/healthy, restart sayısı artışı | restart / durmuş-unhealthy |
| `api_version`, `site_card_reader` | `https://api.ngsplus.app/version`, `https://site.ngsplus.app/card-reader` | — / ≠200 |
| `backup_hourly`, `backup_nightly` | son "OK:" satırı (journal) | — / >2 sa, >26 sa |
| `bridge`, `bridge_queue` | ngs-hik-event-bridge aktif; son 10 dk `post_pending/drop/queue_error`; kuyruk (`/var/lib/ngs-hik-event-bridge/queue`, varsa) | olay var / aktif değil, >100 dosya ya da en eski >5 dk |

## Kendi kontrolünü eklemek (drop-in) — örn. Pafta servisleri

1. `/etc/ngs-monitor.d/<ad>.sh` oluştur, `chmod 0755` yap. Root çalıştırır; **yalnız okuma** yapsın.
2. Sözleşme:
   - **Çıkış kodu = seviye:** `0` OK, `1` UYARI, `2` KRİTİK. Başka bir kod UYARI sayılır.
   - **stdout ilk satır = mesaj:** tek satır, kısa, secret içermez.
   - En fazla **30 sn**; aşarsa UYARI ("zaman aşımı").
   - Kontrol id'si `dropin.<dosya adı>` olur. Tekrar/düzeldi mantığı otomatiktir.
3. Dene: `ngs-monitor.sh --dry-run` → mail atmaz, durum yazmaz, tüm sonuçları listeler.

Örnek (`/etc/ngs-monitor.d/pafta-api.sh`):

```bash
#!/usr/bin/env bash
# port/yol örnektir; Pafta kendi gerçek sağlık uç noktasını yazar
systemctl is-active --quiet pafta-api || { echo "pafta-api aktif değil"; exit 2; }
code=$(curl -s -o /dev/null -m 10 -w '%{http_code}' http://127.0.0.1:8790/health)
[ "$code" = 200 ] || { echo "pafta-api /health $code"; exit 1; }
echo "pafta-api OK"; exit 0
```

## İşletim

- Son koşular: `journalctl -u ngs-monitor -n 50`. Gönderilen her mail Resend id'siyle log'lanır.
- Durum dosyaları: `/var/lib/ngs-monitor/alert.<id>` (seviye + son mail zamanı).
- Durdur: `systemctl disable --now ngs-monitor.timer`.
