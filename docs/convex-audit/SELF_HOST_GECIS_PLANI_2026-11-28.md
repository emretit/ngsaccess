# Self-host geçiş günü planı — Convex Cloud → api/site.ngsplus.app

**Özet (Emre kararlarıyla güncellendi, 2026-11-28):**
- **T-0:** Perşembe 3 Aralık 2026, 02:00 TR (Çarşamba'yı Perşembe'ye bağlayan gece). Müşteri açılışı 8–10 Aralık; arada 5 günlük izleme payı var.
- **Yazma kesintisi:** yaklaşık 35–40 dk (02:00–02:40). Duyurudaki bakım penceresi: 02:00–03:30.
- **Kapılar:** Hik cihazları kesinti boyunca yerel yetkiyle kapıyı açar. Kart olayları gecikir ama kaybolmaz (köprünün disk kuyruğu + cihaz tamponu + gateway geri okuma).
- **Kritik yol:**
  1. **Mobil binary mağazaya gönderim:** Pazar 29 Kas akşamına kadar.
  2. **Storage Box:** Pazar 29 Kas sabahı. İlk gecelik yedek Pzt 30 Kas 03:30.
  3. **A2 köprü yükseltmesi:** Pazar 29 Kas 02:00, sessiz saat. Yani **bu gece**.
  4. **A4 geri yükleme provası:** Pzt 30 Kas 14:00. Yedek Salı 1 Ara 14:00. **T-0'dan önce şart.**
- **Mobil onayı yetişmezse:** geçiş yine yapılır, mobil kullanıcılar birkaç gün web'i kullanır (duyuru metinleri §D).
- **Alarm:** yalnız e-posta (Healthchecks.io + sunucu içi monitor, Resend ile).
- **Cloud (`dev:notable-tern-4`):** geçişten sonra **paused** kalır, hiç resume edilmez; 30 gün sonra silinir.

Bu belge plandır; hiçbir adım çalıştırılmadı. Hazırlanırken sunucuda yalnız okuma yapıldı, secret değeri okunmadı ya da yazılmadı. Saatler TR (UTC+3). "Ben" = koordinatör oturumu ya da onun worker'ı. **[ONAY: …]** = Emre'nin ayrı onayı.

---

## Takvim (Cmt 28 Kas → Per 3 Ara 02:00)

**Kritik yol önce.** Bu satırlardan biri kayarsa T-0 kayar. Mobil hariç: o kayarsa geçiş yine yapılır.

| Ne zaman | Adım | Kim | Onay (son saat) |
|---|---|---|---|
| **Cmt 28 Kas, akşam** | **A6a** Mobil imza eksiklerini kapat (Android upload key, Apple Distribution) + 1.0.5 build | Emre | **[ONAY 4: mobil dağıtım]** — Cmt 28 Kas 20:00 |
| **Paz 29 Kas, 02:00** (bu gece) | **A2** Olay köprüsünü disk kuyruklu sürüme yükselt | ben | **[ONAY 1: canlı servis]** — Cmt 28 Kas 23:00 |
| **Paz 29 Kas, 10:00** | **A3a** Storage Box BX11 sipariş (başka lokasyon) + SSH key | Emre | **[ONAY 2: ücretli kaynak]** — Paz 29 Kas 10:00 |
| **Paz 29 Kas, 11:00–13:00** | **A3b** restic + saatlik/gecelik yedek timer'ı | ben | ONAY 2 kapsamında |
| **Paz 29 Kas, akşama kadar** | **A6b** Mobil binary'yi mağazaya gönder, "elle yayınla" | Emre | ONAY 4 kapsamında |
| **Pzt 30 Kas, 03:30** | İlk gecelik yedek (otomatik) | — | — |
| **Pzt 30 Kas, 14:00** | **A4** Geri yükleme provası (başarısızsa Salı 1 Ara 14:00 ikinci deneme) | ben | onay gerekmez (izole, çıkışsız) |

**Diğer hazırlıklar:**

| Ne zaman | Adım | Kim | Onay (son saat) |
|---|---|---|---|
| Cmt 28 Kas, 21:00 | **A1** Yayın commit'i 4fab3b43 kapıları | ben | — (kırmızıysa düzeltme commit'i **[ONAY 8: commit/push, koşullu]**) |
| Paz 29 Kas, 14:00–16:00 | **A5** İzleme/alarm (e-posta) + test alarmı | ben | **[ONAY 3: sunucu değişikliği]** — Paz 29 Kas 14:00 |
| Pzt 30 Kas, 10:00 | **A7** Self-host'a 4fab3b43 + yeni JWT çifti + yan etkisiz env | ben | **[ONAY 5: self-host yayını + secret aktarımı]** — Pzt 30 Kas 10:00 |
| Pzt 30 Kas, 11:00 | **A8** Cihaz httpHosts envanteri (salt okuma) | ben | **[ONAY 6: cihaz okuma]** — Pzt 30 Kas 11:00 |
| Pzt 30 Kas, 17:00 | **A11a** T-48 sa duyurusu (§D metni) | Emre | — |
| Sal 1 Ara, 10:00 | **A9** Web build'i hazırla (yayınlamadan) | ben | — |
| Sal 1 Ara, 22:00 | **A10** Kostüm provası (Cloud export → self-host import → sayım + reconcile dryRun) | ben | **[ONAY 7: canlı kişisel veri kopyası]** — Sal 1 Ara 20:00 |
| Çar 2 Ara, gündüz | Bulunan sorunların düzeltmesi (varsa) + müşteri vardiya teyidi (02:00'de çalışan var mı) | ben + Emre | — |
| **Çar 2 Ara, 21:00** | **A12** Go/no-go + **geçiş günü onay paketi** (ONAY 9–14) | Emre + ben | Çar 2 Ara 21:00 |
| **Per 3 Ara, 01:00** | B0 son kontrol | ben | — |
| **Per 3 Ara, 02:00** | **T-0** B1 Cloud pause → … → B15 kabul (~03:00) | Emre + ben | ONAY 9–14 (paket) |
| Per 3 Ara, 07:30 | T+1 duyurusu (sabah vardiyasından önce) + PDKS canlı izleme | Emre + ben | — |

### Onaylar — tek liste (14 kesin + 2 koşullu; cihaz komutu onayı yok)

| # | Onay | Adım | Son saat |
|---|---|---|---|
| 1 | Canlı servis değişikliği: olay köprüsü yükseltmesi | A2 | Cmt 28 Kas 23:00 |
| 2 | Ücretli kaynak + sunucu değişikliği: Storage Box + yedek timer'ı | A3 | Paz 29 Kas 10:00 |
| 3 | Sunucu değişikliği: izleme/alarm timer'ı | A5 | Paz 29 Kas 14:00 |
| 4 | Mobil dağıtım: mağaza gönderimi | A6 | Cmt 28 Kas 20:00 |
| 5 | Self-host Convex yayını + secret aktarımı | A7 | Pzt 30 Kas 10:00 |
| 6 | Cihaz okuma (httpHosts GET) | A8 | Pzt 30 Kas 11:00 |
| 7 | Canlı kişisel veri kopyası (kostüm provası) | A10 | Sal 1 Ara 20:00 |
| 8 | *(koşullu)* Commit/push: A1 kapısı kırmızıysa düzeltme | A1 | gerektiğinde |
| **Geçiş günü paketi (A12'de, Çar 2 Ara 21:00, tek seferde verilebilir):** | | | |
| 9 | Canlı kesim başlangıcı: Cloud pause + self-host overwrite import | B1, B3 | Çar 2 Ara 21:00 |
| 10 | Canlı veri yazma: reconcile gerçek mod | B5 | 〃 |
| 11 | Mevcut vhost değişikliği: card-relay upstream (yalnız ayar) | B8 | 〃 |
| 12 | Web yayını | B11 | 〃 |
| 13 | Mobil yayın düğmesi (onay geldiyse) | B12 | 〃 |
| 14 | *(koşullu)* Canlı veri yazma: projede 465'li SMTP varsa 587/STARTTLS'e çevirme | B13 sonrası | 〃 |
| **Sonradan:** | | | |
| 15 | Cloud silme | C5 | D+30 (2 Ocak 2027 civarı) |

Sayım: geçişten önce 7 kesin + 1 koşullu, geçiş günü 5 kesin + 1 koşullu (A12'de tek paket), sonra 1. Cihaz komutu onayı **düştü** (B10 atlandı, kapı açma testi geçiş gecesi yapılmaz).

---

## Checklist

### A. Geçişten önce
- [ ] A1. Yayın commit'i dondur + kapıları koş (`origin/main` 4fab3b43) — Cmt 28 Kas 21:00, ben, 30 dk
- [ ] A2. Olay köprüsünü disk kuyruklu sürüme yükselt — **Paz 29 Kas 02:00**, ben, 1,5 sa **[ONAY 1]**
- [ ] A3. Storage Box + gece şifreli yedek (restic) — Paz 29 Kas, Emre 15 dk + ben 2 sa **[ONAY 2]**
- [ ] A4. Geri yükleme provası (şart, T-0'dan ÖNCE) — **Pzt 30 Kas 14:00**, ben, 1 sa
- [ ] A5. İzleme/alarm, yalnız e-posta — Paz 29 Kas, ben 2 sa + Emre 10 dk **[ONAY 3]**
- [ ] A6. Mobil yeni binary: imza + mağazaya gönder, "elle yayınla" — Cmt 28–Paz 29 Kas, Emre **[ONAY 4]**
- [ ] A7. Self-host'a 4fab3b43 + yeni JWT çifti + yan etkisiz env — Pzt 30 Kas 10:00, ben, 30 dk **[ONAY 5]**
- [ ] A8. Cihaz httpHosts envanteri (salt okuma) — Pzt 30 Kas 11:00, ben, 30 dk **[ONAY 6]**
- [ ] A9. Web build'i hazırla (yayınlamadan) — Sal 1 Ara 10:00, ben, 15 dk
- [ ] A10. Kostüm provası — Sal 1 Ara 22:00, ben, 45 dk **[ONAY 7]**
- [ ] A11. Duyurular: T-48 sa (Pzt 30 Kas 17:00), müşteri vardiya teyidi — Emre, 20 dk
- [ ] A12. Go/no-go + geçiş günü onay paketi — Çar 2 Ara 21:00, Emre + ben, 15 dk

### B. Geçiş günü (T-0 = Perşembe 3 Aralık 02:00)
- [ ] B0. T-60 (01:00): son kontroller + "önce" sağlık görüntüsü
- [ ] B1. T+0 (02:00): Cloud'u durdur (pause) **[ONAY 9]**
- [ ] B2. T+3: son Cloud export
- [ ] B3. T+6: self-host'a `--replace-all` import (ONAY 9 kapsamında)
- [ ] B4. T+9: tablo sayımı karşılaştırması
- [ ] B5. T+13: reconcile dryRun → gerçek mod **[ONAY 10]**
- [ ] B6. T+18: gerçek env'i aç (gateway, mail, şifreleme anahtarları)
- [ ] B7. T+21: olay köprüsünü yeni adrese çevir, kuyruğu boşalt
- [ ] B8. T+24: card-relay (8090) upstream'i, yalnız ayar (canlı trafik yok) **[ONAY 11]**
- [ ] B9. T+26: Windows/IDE köprüsü, yalnız ayar notu (canlıda yok)
- [x] B10. ~~T+28: cihaz httpHosts yazımı~~ — **ATLANIR** (A8: doğrudan Cloud'a gönderen cihaz yok, çift olay riski)
- [ ] B11. T+33: web yayını **[ONAY 12]** — dönüşü zor nokta
- [ ] B12. T+35: mobil "yayınla" düğmesi (onay geldiyse) **[ONAY 13]**
- [ ] B13. T+36: smoke testleri (giriş, ana sayfa, PDKS, kart okutma, mail)
- [ ] B14. T+50: olay mutabakatı (cihaz başına sayım, gerekirse gateway geri okuma) — B7 ile birlikte cihaz tarafındaki tek kontrol
- [ ] B15. T+60 (03:00): kabul + "sonra" sağlık görüntüsü; 07:30'da T+1 duyurusu

### C. Geçişten sonra
- [ ] C1. İlk 24 saat: saatlik kontrol (alarm e-postaları, kuyruk, olay sayıları, hata logları, 03:30 yedeği)
- [ ] C2. Prova kalıntılarını sil (test hesabı doğrulaması, `secrets/prova-env/`, prova export'u, `/tmp/ngs-selfhost`)
- [ ] C3. 1. hafta: her gün yedek kontrolü; Per 10 Ara'da ikinci geri yükleme provası
- [ ] C4. Mobil: onay geldiyse yayın; eski sürüm takibi, duyuru tekrarı
- [ ] C5. D+30 (~2 Ocak 2027): Cloud son export'u arşivle → Cloud'u sil **[ONAY 15]**

---

## 0. Bugünkü durum (2026-11-28 okumaları)

| Konu | Durum |
|---|---|
| Self-host | `/opt/ngs-convex`, Postgres 17, `https://api.ngsplus.app` + `https://site.ngsplus.app` ayakta, TLS 26.02.2027'ye kadar. İçinde **prova verisi** var (Cloud kopyası + 1 prova test hesabı). Çıkış kısıtı kurulu (gateway :8088, nginx :443, SMTP 465/587, api.resend.com). |
| Cloud | `dev:notable-tern-4` (Free). Son yayın 17 Kasım (f083c762). Canlıda olmayan 19 commit var; 9 yeni tablo Cloud'da yok. |
| Yayınlanacak kod | `origin/main` = **4fab3b43**. İçinde f29b6f60 var: 64 karakter index düzeltmesi, PDKS "Too many re-renders" düzeltmesi, `selfHostReconcile`, `selfHostForwarding`, mobil upload host listesi, köprü `MAX_QUEUE`. Ana dizindeki commit'siz `AddShiftDialog.tsx` değişikliği yayına girmez. |
| Olay köprüsü (`ngs-hik-event-bridge`) | **22 Ekim sürümü**: `/opt/ngs-hik-event-bridge/bridge.mjs`, md5 repodakinden farklı. `queue.mjs` yok, yani **disk kuyruğu yok**. Bellek kuyruğu sabit 1000. Env'de `EVENT_QUEUE_DIR` ve `MAX_QUEUE` yok. `CONVEX_SITE_URL` = Cloud site adresi. Son 24 saatte 106 olay iletildi (çoğu ANKA001). |
| Card-relay (8090, ESP32) | nginx `set $convex_upstream notable-tern-4.convex.site`. **Canlıda kullanılmıyor** (Emre 2026-11-28). |
| Windows köprüsü (DS-K2804), IDE MQTT köprüsü | **Canlıda kullanılmıyor** (Emre 2026-11-28). Kullanıma alınırsa `CONVEX_SITE_URL=https://site.ngsplus.app` ile kurulur. |
| Hik relay (`ngs-hik-relay`) | Değişmez. Backend'in `HIK_RELAY_URL`/`HIK_RELAY_SECRET` env'i Cloud'daki değerle aynı kalır. |
| Mobil | `mobile/pubspec.yaml` 1.0.4+1 (1.0.5 commit'li, mağaza build'i yok). Zorunlu güncelleme mekanizması **yok**. Ekim notlarında Android upload key ve Apple Distribution sertifikası eksikti. |
| Özet tabloları (dashboard*) | **Backfill gerekmez.** `DASHBOARD_SUMMARY_2026-11-27.md` §"Doğrulama ve yayın": eski günler eski sorgu yoluyla gösterilir; özet, yayından sonraki İstanbul gününün ilk kart okumasıyla başlar. İsteğe bağlı: sayaç sorununda `dataMigrations:resetDashboardCounts`. |
| Disk | `/` 150 GB, 94 GB boş. |

---

## A. Geçişten önce

### A1. Yayın commit'ini dondur — Cmt 28 Kas 21:00, ben, 30 dk
- **Ne:** `git archive 4fab3b43 | tar -x -C /tmp/ngs-cutover` → `npm ci` → `node_modules/.bin/tsc --noEmit -p tsconfig.app.json`, `eslint src convex`, `vitest run` (tam koşu; yalnız convex yetmez).
- **Doğrulama:** üç kapı 0 hata. `convex/schema.ts`'te 64 karakteri aşan index yok (bekçi test).
- **Geri alma:** yok (salt okuma). Kapı kırmızıysa düzeltme main'e ayrı commit olarak girer **[ONAY 8]**, A1 yeni SHA ile tekrarlanır.
- Geçişe kadar main'e yeni Convex/web değişikliği girerse karar: ya o da dahil edilir ve A1+A10 tekrarlanır, ya geçiş 4fab3b43 ile yapılır.

### A2. Olay köprüsünü disk kuyruklu sürüme yükselt — **Paz 29 Kas 02:00**, ben, 1,5 sa — **[ONAY 1]**
Neden şart: Cloud durdurulunca köprünün POST'ları başarısız olur. Bugünkü sürüm bunları bellekte tutuyor. Adres değişimi için gereken **restart bellek kuyruğunu siler**; 1000'i aşan olaylar da düşer. Erken yapılması, T-0'a kadar 4 gece gözlem payı bırakır.
1. Yedek: `cp -a /opt/ngs-hik-event-bridge /opt/ngs-hik-event-bridge.bak-20261129` ve `/etc/ngs-hik-event-bridge.env` kopyası (0600).
2. Repodaki `infra/hik-event-bridge/bridge.mjs` + `queue.mjs` dosyalarını 4fab3b43'ten kopyala. Env'e yalnız iki satır eklenir: `EVENT_QUEUE_DIR=/var/lib/ngs-hik-event-bridge/queue`, `MAX_QUEUE=20000`. Dizin 0700 olur; 20.000 olay ~20–40 MB eder. `CONVEX_SITE_URL` şimdilik **Cloud'da kalır**.
3. 02:00'de `systemctl restart ngs-hik-event-bridge`.
- **Doğrulama:** `journalctl -u ngs-hik-event-bridge` içinde `forward` olayları sürüyor; Cloud'da yeni `cardReadings` görünüyor. Kuyruk dizini oluşmuş ve boş. Kalıcılık testi: repodaki `bridge.nodetest.mjs` + canlıda restart sonrası gözlem. Paz–Çar her sabah 106/gün civarı olay akışı kontrol edilir.
- **Geri alma:** yedek dizini geri kopyala, env'deki iki satırı sil, restart (~2 dk). Aradaki olaylar cihaz tamponu + gateway geri okumayla tamamlanır.

### A3. Storage Box + gece şifreli yedek — Paz 29 Kas, Emre 15 dk + ben 2 sa — **[ONAY 2]**
1. Emre (10:00): Hetzner Robot → Storage Box **BX11** (1 TB, ~€4/ay KDV hariç), **sunucudan farklı lokasyon**. SSH erişimi açılır, alt hesap oluşturulur, benim public key'im eklenir. Şifre/anahtar chate yazılmaz.
2. Ben (11:00–13:00): sunucuya `restic` kurulur. Repo `sftp:<storagebox>:/ngs-convex` (port 23). Repo parolası `/opt/ngs-convex/secrets/restic_pass` (0600); **Emre ikinci kopyayı kasasına alır**. Parola kaybolursa yedek açılamaz.
3. `ngs-convex-backup.service` + timer:
   - **Her saat:** `docker compose exec -T postgres pg_dump -Fc` (~11 MB, 3 sn) → `restic backup`.
   - **Her gece 03:30:** ek olarak `convex export --include-file-storage` (taşınabilir ZIP; admin key sunucudaki dosyadan) + `docker-compose.yml`, `proxy/`, nginx vhost, egress script'i, imaj digest listesi.
   - Sonra `restic forget --keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune` (gece) → Healthchecks ping'i (A5).
   - Secret'lar (`.env`, `secrets/`) restic içinde şifreli gider; ayrıca Emre'nin kasasında da bulunur.
- **Doğrulama:** Paz 13:00'te elle 1 tam koşu; Pzt 03:30'da otomatik gecelik. `restic snapshots` saatlik + gecelik kayıtları gösterir, `restic check` temiz.
- **Geri alma:** `systemctl disable --now ngs-convex-backup.timer`, Storage Box iptal.
- **Hedef:** RPO ≤1 sa, RTO ≤1 sa.

### A4. Geri yükleme provası — **Pzt 30 Kas 14:00** (yedek: Sal 1 Ara 14:00), ben, 1 sa — **şart, T-0'dan önce**
1. Storage Box'tan Pzt 03:30 gecelik snapshot'ını indir: `restic restore latest --target /opt/ngs-restore-test`.
2. Ayrı compose projesi `ngs-convex-restore`: yalnız `internal: true` ağ (internete/gateway'e çıkışı yok), portlar `127.0.0.1:3310/3311`, aynı imaj digest'leri, aynı `INSTANCE_SECRET`.
3. (a) `pg_restore` ile Postgres'i aç → backend'i başlat → export al → canlı self-host export'uyla **tablo bazında sayı + içerik hash'i** karşılaştır. (b) Boş ikinci örnekte ZIP'ten `convex import --replace-all` → aynı karşılaştırma.
4. Tünelle web'i `VITE_CONVEX_URL=http://127.0.0.1:3310` ile açıp giriş + ana sayfa kontrol et.
5. Kaldır: `docker compose -p ngs-convex-restore down -v`, `rm -rf /opt/ngs-restore-test`.
- **Doğrulama:** iki yolda da sayılar birebir; giriş çalışıyor. Süreler kaydedilir; bunlar gerçek RTO olur.
- **Salı 14:00 ikinci denemesi de başarısızsa:** T-0 ertelenir (iptal kriteri).

### A5. İzleme/alarm — yalnız e-posta — Paz 29 Kas 14:00–16:00, ben 2 sa + Emre 10 dk — **[ONAY 3]**
- **Sunucu içi** `ngs-convex-monitor.timer` (5 dk). Kontroller:
  - `docker inspect` health + restart sayısı (4 konteyner)
  - `/` disk %70 uyarı / %85 kritik
  - RAM kullanılabilir <1,5 GB
  - backend OOM (`dmesg`)
  - sertifika bitişi <14 gün (api, site, relay)
  - son başarılı yedek >2 sa (saatlik) / >26 sa (gecelik)
  - köprü kuyruğu >100 dosya ya da en eski >5 dk
  - `journalctl` içinde `post_pending`/`drop`

  **Alarm e-postası Resend API ile Emre'ye gider.** Ayrı, yalnız gönderim yetkili bir Resend anahtarı `/opt/ngs-convex/secrets/monitor_resend_key` (0600). Gönderen `alarm@send.ngsplus.app`. Aynı alarm 1 saatte bir kez gönderilir, çözülünce "düzeldi" e-postası gelir.
- **Sunucu dışı:** Healthchecks.io (ücretsiz), bildirim kanalı **yalnız e-posta**. (1) Monitor her 5 dk ping atar; gelmezse sunucu ya da Resend çökmüş sayılır, e-posta Healthchecks'ten gelir. (2) Yedek job'ı ping atar. (3) Dış HTTP kontrolü `https://api.ngsplus.app/version` + `https://site.ngsplus.app/card-reader`, 1–5 dk, e-posta bildirimli (Healthchecks ya da UptimeRobot ücretsiz).
- **Emre (10 dk):** Healthchecks hesabı, e-posta adresi doğrulaması. Telefonda bu göndericiler için bildirim açılır; gece fark edilme ancak böyle olur.
- **Doğrulama:** her alarm türü bir kez bilerek tetiklenir (eşik geçici düşürülür) ve Emre'nin e-postasına ulaştığı görülür. Spam klasörü kontrol edilir.
- **Geri alma:** timer'ı kapat.
- **Kabul edilen sınır:** e-posta gece uyandırmaz. Gece arızası en geç sabah fark edilir. Bu yüzden C1'de 07:30 kontrolü ve kart olaylarının kuyruk + geri okumayla kayıpsız tamamlanması önemli.

### A6. Mobil yeni binary — Cmt 28–Paz 29 Kas, Emre — **[ONAY 4]**
- Build: `CONVEX_URL=https://api.ngsplus.app`, `CONVEX_ALLOWED_HOST=api.ngsplus.app`, `CONVEX_UPLOAD_ALLOWED_HOSTS=site.ngsplus.app`, `APP_ENV=production` (`mobile/scripts/build_mobile.sh`, dart-define). Sürüm 1.0.5 (ya da 1.0.6).
- Mağaza: iOS App Store Connect "Manually release this version"; Android Play Console "Managed publishing". Yayın düğmesine B12'de basılır.
- Süre: iOS genelde 1–2 gün, Android ilk sürümde 1–7 gün. Paz akşamı gönderilirse iOS büyük olasılıkla Salı'ya kadar biter; Android yetişmeyebilir.
- **Bu binary geçişten önce yayınlanmaz.** Erken yayınlanırsa self-host'taki prova verisine bağlanır.
- **Onay yetişmezse (Emre kararı):** geçiş yine yapılır. Mobil kullanıcılar birkaç gün `https://ngsplus.app`'i telefon tarayıcısında kullanır; duyuru metinleri §D. Onay gelince B12 (yayın düğmesi) o gün yapılır.
- **Eski uygulama (sahada, Cloud'a bağlı):** Zorunlu güncelleme mekanizması yok. Cloud paused kalacağı için eski uygulama hiçbir yazı yapamaz, bağlantı hatası gösterir. Böylece çift veri (split-brain) oluşmaz. İleriki sürüme minimum sürüm kontrolü eklenmesi ayrı iş.

### A7. Self-host'a yayın kodu + yan etkisiz env — Pzt 30 Kas 10:00, ben, 30 dk — **[ONAY 5]**
- `/tmp/ngs-cutover` (A1 export'u) içinde `.env.local` yalnız `CONVEX_SELF_HOSTED_URL` (tünel) + `CONVEX_SELF_HOSTED_ADMIN_KEY` içerir. Shell'de `CONVEX_*` olmadığı doğrulanır. Sonra `convex deploy --yes`: çıktı `127.0.0.1:<tünel>`'i göstermeli, **Cloud adı geçmemeli**.
- Env, iki gruba ayrılır. Gerçek değerler Cloud'dan doğrudan sunucudaki 0600 dosyaya aktarılır; değer ekrana basılmaz.

| Grup | İsimler | Ne zaman |
|---|---|---|
| **Yan etkisiz (A7'de)** | `JWT_PRIVATE_KEY`, `JWKS` (**yeni çift**), `SITE_URL=https://ngsplus.app`, `ADMIN_SETUP_SECRET`, `OPENAI_API_KEY` (dışarı çıkış zaten engelli) | Pzt 30 Kas |
| **Yan etkili / veri çözen (B6'da)** | `HIK_GATEWAY_HOST/USER/PASS`, `HIK_FORWARDING_URL=https://site.ngsplus.app/card-reader`, `HIK_RELAY_URL`, `HIK_RELAY_SECRET`, `CARD_READER_RELAY_SECRET`, `IDE_BRIDGE_SECRET`, `RESEND_API_KEY`, `MAIL_FROM_EMAIL`, `MAIL_FROM_NAME`, `NOTIFICATION_EMAIL`, **`MAIL_SECRET_KEY`**, **`FINGERPRINT_TEMPLATE_KEY`**, `SELF_HOST_TARGET=1` | Per 3 Ara T+18 |
| **Bilinçli aynı** | `HIK_GATEWAY_DEBUG`, `CARD_READER_ALLOW_UNAUTHENTICATED`, `MOBILE_IDE_ISOLATION_VERIFIED`: Cloud'daki değer neyse o (debug açık değilse açılmaz) | B6 |
| Otomatik | `CONVEX_SITE_URL` = `CONVEX_SITE_ORIGIN` = `https://site.ngsplus.app` (compose'ta) | Kurulu |

- **`MAIL_SECRET_KEY` ve `FINGERPRINT_TEMPLATE_KEY` Cloud'dakiyle birebir aynı olmalı.** Farklı olursa DB'deki şifreli SMTP parolası ve parmak izi şablonları çözülemez. B13'te ikisi de test edilir.
- **JWT: yeni anahtar çifti (karar).** Issuer `https://site.ngsplus.app` olduğu için herkes zaten yeniden giriş yapacak. Prova çifti kullanılmaz, yenisi üretilir.
- **Mail (karar):** sistem mailleri **Resend API** ile (443, izinli, `send.ngsplus.app` doğrulanmış). Hetzner giden 465'i engelliyor. Projede 465'li SMTP ayarı varsa geçişten sonra 587/STARTTLS'e çevrilir **[ONAY 14]**. A10'da prova verisinden hangi projelerin SMTP portu 465 olduğu listelenir (yalnız port alanı; parola okunmaz).
- **Doğrulama:** `convex env list` yalnız isimleri gösterir, beklenen grup tam. `/.well-known/openid-configuration` issuer'ı `https://site.ngsplus.app`.
- **Geri alma:** env sil / önceki deploy'u yeniden push et. Cloud etkilenmez.

### A8. Envanter (salt okuma) — Pzt 30 Kas 11:00, ben, 30 dk — **[ONAY 6]**
- Gateway üzerinden her cihazın `GET /ISAPI/Event/notification/httpHosts` değeri okunur; token'lar maskelenir. Hangi cihaz Cloud `/card-reader`'a doğrudan gönderiyor, hangisi yalnız gateway → köprü yolunu kullanıyor, listelenir. 10 cihazın model/firmware'i ve olay tamponu (AcsEvent geri okuma süresi) not edilir.
- **Çıktı (2026-11-29 yapıldı):** [SELF_HOST_CIHAZ_ENVANTER_2026-11-29.md](SELF_HOST_CIHAZ_ENVANTER_2026-11-29.md) — 8 kayıt, canlı tek Hik ANKA001; doğrudan Cloud'a gönderen yok → **B10 atlanır**. ANKA001'in mevcut httpHosts değeri raporda maskeli yedekli.
- **Yeni cihaz kurulursa:** geçişten sonra doğrudan self-host'a göre kurulur (ISUP → gateway yolu; gerekirse doğrudan HTTP adresi `https://site.ngsplus.app/card-reader`). Geçişten önce Cloud adresiyle yeni cihaz kurulmaz.

### A9. Web build'i hazırla — Sal 1 Ara 10:00, ben, 15 dk
- `/tmp/ngs-cutover` içinde `VITE_CONVEX_URL=https://api.ngsplus.app VITE_CONVEX_SITE_URL=https://site.ngsplus.app npm run build` → `dist/`. **Yayınlanmaz.** `dist` içinde Cloud adresi geçmediği grep ile kontrol edilir.
- Mevcut canlı Netlify deploy id'si not edilir; geri alma = Netlify'da önceki deploy'u "Publish" etmek (~1 dk).

### A10. Kostüm provası — Sal 1 Ara 22:00, ben, 45 dk — **[ONAY 7]**
B2–B5 adımları süre ölçülerek **Cloud durdurulmadan** yapılır. Cloud'a yalnız export (okuma) gider.
- Taze Cloud export → self-host `--replace-all` import → tablo sayımı → reconcile **yalnız dryRun**.
- **Doğrulama:** import hatasız (17 Kasım sonrası daraltılan durum alanlarına uymayan Cloud verisi varsa burada çıkar). Sayımlar birebir. Süreler B planındaki dakikalara sığıyor.
- Sorun çıkarsa Çarşamba gündüz düzeltilir; düzeltme kod gerektirirse **[ONAY 8]** + A1 tekrarı.
- Sonrasında self-host'ta Cloud'un T-1 kopyası kalır, gerçek env hâlâ boştur; zararsızdır.

### A11. Duyurular ve vardiya teyidi — Emre, 20 dk
- **Pzt 30 Kas 17:00:** T-48 sa duyurusu (metin §D-1), müşteri yöneticilerine ve personele.
- Müşteri Çar→Per gecesi 02:00'de çalışıyorsa (gece vardiyası), kapılar kartla çalışmaya devam eder. Yalnız mobil QR/ziyaretçi kiosku 40 dk çalışmaz; gerekirse T-0 vardiya değişiminden uzak bir saate kaydırılır.

### A12. Go/no-go — Çar 2 Ara 21:00, Emre + ben, 15 dk
Hepsi yeşil olmalı:
- A1 kapıları
- A2 köprü 4 gecedir disk kuyruğuyla çalışıyor
- A3 son 24 saatte saatlik + gecelik yedek var
- A4 geri yükleme geçti
- A5 alarm e-postası geldi
- A7 env grubu hazır, iki şifreleme anahtarı kasada
- A10 provası geçti
- Emre 01:00–04:00 uyanık ve erişilebilir

Mobil onay durumu yalnız bilgi: yetişmediyse geçiş yine yapılır. Yeşilse Emre **geçiş günü onay paketini (ONAY 9–14)** verir.

---

## B. Geçiş günü (T-0 = Perşembe 3 Aralık 02:00)

| Saat | Adım | Kim | Komut / yer | Doğrulama | Geri alma |
|---|---|---|---|---|---|
| **T-60** (01:00) | **B0** Son kontrol | ben | `health-snapshot.sh > ops-log/health-before-cutover.txt`. Son 1 saatlik yedek var mı. Köprü kuyruğu boş mu. `site.ngsplus.app/card-reader` 200 mü. | Hepsi yeşil | — |
| **T+0** (02:00) | **B1** Cloud'u durdur | Emre | Cloud Dashboard → notable-tern-4 → Settings → **Pause deployment** | Web "bağlantı" hatası gösterir. Köprü logunda POST hatası, kuyruk dizininde dosya birikiyor. | **Resume** → köprü kuyruğu Cloud'a boşalır, kayıp yok |
| **T+3** | **B2** Son export | ben | `convex export --include-file-storage --path final.zip` (yalnız Cloud hedefli ayrı dizin, `CONVEX_DEPLOYMENT=dev:notable-tern-4`), ardından `sha256sum` | ZIP oluştu, süre <2 dk. Pause altında export çalışmazsa → **iptal** | Resume |
| **T+6** | **B3** Import | ben | Self-host tünel hedefinde `convex import --replace-all -y final.zip` (prova 16 sn) | Hatasız. Prova verisi ve **prova test hesabı bu adımla silinir**. | Resume Cloud |
| **T+9** | **B4** Sayım | ben | Self-host export → tablo bazında satır sayısı + sıralı hash, `final.zip` ile karşılaştır | Cloud'daki tüm tablolar birebir. Fazladan yalnız 9 yeni boş tablo. `users` sayısı = Cloud. | Resume Cloud |
| **T+13** | **B5** Reconcile | ben | `internal.selfHostReconcile.reconcile` sırayla `users, deviceSyncRunTargets, deviceSyncRuns, auditLog, reportDeliveries, deviceEvents`. Önce `dryRun:true` (`continueCursor` ile `isDone`'a kadar), sonra `dryRun:false`. | dryRun A10 ile tutarlı. Gerçek mod etkilenen sayısı = dryRun. | Resume Cloud |
| **T+18** | **B6** Gerçek env | ben | A7 "yan etkili" grup, sunucudaki 0600 dosyadan `convex env set` | `env list` isimleri tam. Backend logunda gateway hatası yok. | Env'i boşalt + Resume Cloud |
| **T+21** | **B7** Köprüyü çevir | ben | `/etc/ngs-hik-event-bridge.env` içinde `CONVEX_SITE_URL=https://site.ngsplus.app` → `systemctl restart ngs-hik-event-bridge` | Kuyruk dosyaları 0'a iniyor, logda `forward` başarılı, self-host'ta yeni `cardReadings` var | Env'i Cloud'a geri al + restart + Resume. Self-host'a düşen olaylar Cloud'da geri okumayla tamamlanır. |
| **T+24** | **B8** Card-relay (yalnız ayar) | ben | `ngs-card-relay` vhost'unda `set $convex_upstream site.ngsplus.app;` (önce dosya yedeği) → `nginx -t` → `systemctl reload nginx`. Canlı trafik yok. | vhost diff'i yalnız 1 satır; `nginx -t` geçti; diğer vhost'lar aynı | Yedek dosya + `nginx -t` + reload |
| **T+26** | **B9** Diğer köprüler | — | Canlıda yok; işlem yok. Kurulum dokümanına yeni adres notu (`CONVEX_SITE_URL=https://site.ngsplus.app`) C2'de eklenir. | — | — |
| **T+28** | **B10** ~~Cihaz httpHosts~~ **ATLANIR** | — | Yapılmaz. A8 envanteri (`SELF_HOST_CIHAZ_ENVANTER_2026-11-29.md`): hiçbir cihaz Cloud `/card-reader`'a doğrudan göndermiyor; tek canlı cihaz ANKA001 olaylarını ISUP → gateway → köprü yoluyla iletiyor (httpHosts yalnız `EHome 157.90.114.86:7663`). `selfHostForwarding write:true` cihaza ikinci, doğrudan bir HTTP yolu ekler → her olay iki kez gelir (dedup yakalasa da gereksiz yük + token + geri alma işi). Olay yolunu yalnız B7 değiştirir. | — | — |
| **T+33** | **B11** Web yayını | ben | `npx netlify-cli deploy --prod --no-build --dir /tmp/ngs-cutover/dist --site f2124c82-3578-4c31-9c0c-21bf4abd5a0a --message "4fab3b43 self-host"` | `curl https://ngsplus.app` yeni asset; tarayıcıda `wss://api.ngsplus.app` | Netlify önceki deploy'u Publish (~1 dk). **Kullanıcı yeni sisteme yazdıktan sonra Cloud'a dönüş = veri kaybı riski.** |
| **T+35** | **B12** Mobil yayın | Emre | Onay geldiyse App Store "Release" / Play "Publish changes"; gelmediyse atlanır, onay gelince yapılır | Mağazada yeni sürüm | Geri çekme yok; yeni build gerekir |
| **T+36** | **B13** Smoke (15 dk) | Emre + ben | (1) Emre'nin gerçek hesabıyla yeniden giriş → ana sayfa, Kişiler, **PDKS**. (2) Bir cihazda gerçek kart okutma → canlı akışta 10 sn içinde. (3) ~~kapı açma~~ geçiş gecesi yapılmaz (cihaz komutu); kart okutma (2) yolu doğrular, web'den kapı açma ilk gündüz Emre isterse ayrı onayla. (4) Şifre sıfırlama/test maili Emre'ye geliyor (Resend). (5) Parmak izi şablonu olan kişinin detayı hatasız (FINGERPRINT anahtarı). (6) Proje SMTP ayar ekranı parolayı çözüyor (MAIL_SECRET anahtarı). (7) Bir fotoğraf/ek açılıyor. (8) Telefon tarayıcısında `ngsplus.app` girişi (mobil yedek yol). | Hepsi geçti | İleri düzeltme; T+50'ye kadar düzelmeyen kritik hata = geri dönüş kararı |
| **T+50** | **B14** Mutabakat | ben | Cihaz başına T-5 dk..T+50 aralığında olay sayısı: köprü logu + self-host `cardReadings`/`deviceEvents`. Eksik cihaz için gateway geri okuma; dedup çift üretmez. | Kayıp yok ya da geri okumayla kapandı | — |
| **T+60** (03:00) | **B15** Kabul | Emre | `health-snapshot.sh > health-after-cutover.txt` (diğer servisler önce/sonra aynı). 465'li SMTP projesi varsa 587'ye çevrilir **[ONAY 14]**. 07:30'da T+1 duyurusu (§D-2). | Diff boş (ngs-convex hariç) | — |

**Kesinti:** Yazma kesintisi T+0'dan T+33'e kadar (~35–40 dk, 02:00–02:40). Duyurudaki pencere 02:00–03:30. Kapılar yerel yetkiyle çalışır. Online karar isteyen akışlar (mobil QR kapı açma, ziyaretçi QR/PIN kiosku) bu sürede çalışmaz.

**Geri dönüş noktaları:**
1. **T+33'ten önce (web yayınından önce):** Cloud resume + köprü/nginx eski değer (cihazda değişiklik yapılmadığı için cihaz geri alması yok). Kayıp yok, ~10 dk.
2. **T+33'ten sonra:** Kullanıcılar yeni sisteme yazdı. Cloud'a dönmek, self-host export'unu Cloud'a overwrite etmek demek; Cloud şeması da daha eski (9 tablo yok). Bu yüzden bu noktadan sonra **ileri düzelt**, Cloud'a dönme.

---

## C. Geçişten sonra

### İlk 24 saat (Per 3 Ara) — ben saatlik özet, Emre alarm e-postası gelirse
- Saatlik kontrol:
  - Alarm e-postası var mı
  - köprü kuyruğu 0 mı
  - cihaz başına olay sayısı geçen Perşembe ile benzer mi
  - backend logunda `ERROR` sayısı
  - `docker stats` RAM (<3 GB beklenir)
  - 03:30 gecelik yedeği ve saatlik yedekler geldi mi
- **07:30:** T+1 duyurusu (§D-2). 08:00 vardiya başlangıcında giriş yoğunluğu ve PDKS canlı izlenir.
- Kullanıcı sorunları: giriş yapamayanlara şifre sıfırlama maili; mobil kullanıcılar telefon tarayıcısına yönlendirilir.
- **C2 temizlik:**
  - `users` içinde `@example.invalid` olmadığını doğrula (B3 sildi).
  - Sunucuda sil: `secrets/prova-env/` (smoke_cred dahil), `import/cloud-notable-tern-4-20261128.zip`, prova dump'ı.
  - Yerelde sil: `/tmp/ngs-selfhost` ve `/tmp/ngs-cutover` içindeki `.env.local`.
  - Kurulum dokümanlarına (köprüler) yeni `CONVEX_SITE_URL` notunu ekle.

### İlk hafta (Per 3 → Per 10 Ara; müşteri açılışı 8–10 Ara)
- Her sabah: yedek (`restic snapshots`), sertifika, disk büyümesi, alarm e-postaları.
- Mobil onay gelince B12 yapılır, §D-3 kısa duyurusu atılır.
- Paz 6 Ara: köprü yedeği `/opt/ngs-hik-event-bridge.bak-*` silinebilir.
- **Pzt 7 Ara:** müşteri açılışı öncesi son kontrol. Yük (500 kişi) için RAM/CPU payı, yedek, alarm.
- **Per 10 Ara:** ikinci geri yükleme provası (A4 tekrarı, gerçek veriyle). Sonra haftalık rutin.
- İleriki mobil sürüme minimum sürüm kontrolü (ayrı iş).

### Cloud'un kapanışı
- Cloud **paused** kalır, **resume edilmez**. Resume, birikmiş cron/scheduler işlerini çalıştırıp çift cihaz komutu/mail gönderebilir.
- **~2 Ocak 2027 (D+30):** son export (paused'da okunabiliyorsa; değilse B2'deki `final.zip`) şifreli olarak Storage Box'a → Cloud deployment silinir **[ONAY 15]**.

---

## D. Duyuru metinleri (Emre gönderir)

**D-1. T-48 sa (Pazartesi 30 Kasım 17:00):**
> **Konu:** NGS Plus planlı bakım — Perşembe 3 Aralık 02:00–03:30
>
> Merhaba,
>
> NGS Plus'ı daha hızlı ve güvenli bir altyapıya taşıyoruz. **Perşembe 3 Aralık gecesi 02:00–03:30** arasında web paneli ve mobil uygulama kullanılamayacak.
>
> - **Kapılar kart, parmak izi ve yüz ile normal çalışmaya devam eder.** Bakım sırasındaki giriş-çıkışlar kaybolmaz, bakım bitince sisteme işlenir.
> - Bakım sırasında mobil QR ile kapı açma ve ziyaretçi QR/PIN kiosku çalışmaz.
> - Bakımdan sonra **web panelinde yeniden giriş yapmanız** gerekecek. Şifreniz değişmiyor.
> - **Mobil uygulama:** bakımdan sonra uygulamanın yeni sürümünü yüklemeniz gerekecek. Yeni sürüm mağazaya gelene kadar telefonunuzun tarayıcısından **https://ngsplus.app** adresini kullanabilirsiniz.
>
> Sorularınız için: info@ngsteknoloji.com
>
> NGS Teknoloji

**D-2. T+1 sa (Perşembe 3 Aralık 07:30, vardiya öncesi):**
> **Konu:** NGS Plus bakımı tamamlandı
>
> Merhaba,
>
> Bu geceki bakım tamamlandı; NGS Plus normal çalışıyor.
>
> - **Web:** https://ngsplus.app adresinde e-posta ve şifrenizle yeniden giriş yapın. Şifrenizi hatırlamıyorsanız "Şifremi unuttum" bağlantısını kullanın.
> - **Mobil:** [onay geldiyse] App Store / Google Play'den uygulamayı güncelleyin, sonra yeniden giriş yapın. [onay gelmediyse] Yeni sürüm mağaza onayında; birkaç gün içinde gelecek. O zamana kadar telefonunuzun tarayıcısından **https://ngsplus.app** adresini kullanın. Eski uygulama bu sürede bağlantı hatası verir; bu beklenen bir durumdur.
> - Bakım sırasındaki kart giriş-çıkışları sisteme işlendi. Eksik görürseniz bize bildirin.
>
> NGS Teknoloji

**D-3. Mobil onay sonradan gelirse (kısa):**
> NGS Plus mobil uygulamasının yeni sürümü App Store / Google Play'de. Lütfen güncelleyip yeniden giriş yapın. Eski sürüm artık çalışmıyor.

---

## Riskler (9)

| # | Risk | Etki | Önlem |
|---|---|---|---|
| 1 | Çalışan köprüde disk kuyruğu yok; restart ya da 1000+ olay → kart olayı kaybı | Yüksek | A2 bu gece (disk kuyruğu + `MAX_QUEUE=20000`), B14 geri okuma, cihaz tamponu |
| 2 | Mobil mağaza onayı gecikir; eski uygulama paused Cloud'da çalışmaz | Orta (karar: kabul) | Paz gönderim, "elle yayınla", §D duyuruları, telefon tarayıcısı yolu (B13-8) |
| 3 | Cloud verisi yeni (daraltılmış) şemaya uymaz → import reddi | Orta | A10 kostüm provası Salı gecesi, Çarşamba düzeltme payı |
| 4 | Pause altında Cloud export çalışmaz | Orta | B2'de 2 dk sınır; çalışmazsa resume + iptal, alternatif dondurma yöntemiyle yeni tarih |
| 5 | Çift yan etki (Cloud resume ya da self-host cron'u erken env ile) → çift cihaz komutu/mail | Yüksek | Yan etkili env yalnız B6'da, reconcile'dan sonra; Cloud resume yasak (T+33 sonrası) |
| 6 | Şifreleme anahtarı uyuşmaz → parmak izi/SMTP verisi okunmaz | Yüksek | A7'de kasadan birebir aktarım, B13 (5)(6) testleri |
| 7 | Alarm yalnız e-posta: gece arızası sabaha kadar fark edilmez; tek sunucuda Convex + gateway + Pafta | Orta | `restart: unless-stopped`, mem_limit'ler, saatlik yedek, 07:30 kontrolü, kart olayları kuyruk/geri okumayla kayıpsız |
| 8 | Cihaz saati manuel (ANKA001 `timeMode: manual`, NTP yok) → saat kayarsa olay zamanı ve ±10 dk dedup penceresi bozulur; ayrıca Cloud'daki model kaydı yanlış (DS-K1T807 yazıyor, cihaz DS-K1T804AMF) | Düşük–orta | B0'da cihaz saatini GET ile kontrol (bugün doğru); geçişten sonra NTP/gateway saat senkronu ve model kaydı düzeltmesi ayrı iş (cihaz yazma = ayrı onay) |
| 9 | Herkesin yeniden girişi + şifresini bilmeyenler, 8–10 Aralık açılışıyla üst üste binmesi | Düşük–orta | Geçiş açılıştan 5 gün önce; Resend ile şifre sıfırlama testi (B13-4) |

## Geçişi iptal et (Cloud resume, yeni tarih)
- A12'de bir madde kırmızı (özellikle A2, A3, A4).
- B2 export hata veriyor ya da 5 dk'yı aşıyor.
- B3 import hatası ya da B4'te açıklanamayan sayı farkı.
- B5 dryRun'da A10'dan farklı ve açıklanamayan etkilenen sayısı.
- B7'den sonra 10 dk içinde köprü kuyruğu boşalmıyor ya da self-host'a olay düşmüyor.
- B13'te giriş, kart okuma ya da şifreleme testi geçmiyor. Bunlar T+33 (web yayını) öncesi tünelle de denenir; T+33 sonrasında iptal yok, ileri düzeltme.
- Emre 01:00–04:00 arasında erişilemez.
- **Mobil onayı iptal kriteri değildir** (Emre kararı).

İptal halinde en yakın yeni tarih: Pazar 6 Aralık 02:00 (açılıştan önce son uygun gece).

---

## Kararlar (2026-11-28, Emre)

1. **T-0:** Perşembe 3 Aralık 2026 02:00 TR. Müşteri açılışı 8–10 Aralık.
2. **Card-relay (ESP32), Windows köprüsü (DS-K2804), IDE MQTT köprüsü canlıda kullanılmıyor.** B8 yalnız ayar değişikliği; B9'da işlem yok.
2a. **(2026-11-29, A8 envanteri)** Cihaz httpHosts yazımı (B10) **atlanır**: doğrudan Cloud'a gönderen cihaz yok. Cihaz tarafında geçiş = B7 (köprü `CONVEX_SITE_URL`) + B14 (sayım). Yeni cihazlar geçişten sonra self-host adresiyle kurulur.
3. **Alarm kanalı yalnız e-posta:** Healthchecks.io e-posta + sunucu içi monitor e-postası (Resend). ntfy yok.
4. **Mobil onayı yetişmezse yine geçiş yapılır;** mobil kullanıcılar birkaç gün web'i (telefon tarayıcısı) kullanır. Duyurular §D.
5. **Mail:** sistem mailleri Resend; projede 465'li SMTP varsa 587/STARTTLS.
6. İtiraz yok:
   - JWT yeni anahtar çifti
   - Cloud 30 gün paused, sonra son export arşivlenip silinir
   - Storage Box BX11, sunucudan farklı lokasyon
   - Yayın commit'i 4fab3b43
