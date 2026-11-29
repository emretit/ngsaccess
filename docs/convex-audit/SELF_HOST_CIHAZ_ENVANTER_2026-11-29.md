**Kaç cihaz?** Cloud'da 8 cihaz kaydı var; beklenen ~10 değil.
- Hik 5: 4'ü gateway'e kayıtlı, 1'i DS-K2804 (yerel köprü).
- IDE Smart 2, QR okuyucu 1.
- **Şu an çevrimiçi ve olay gönderen yalnız 1 cihaz:** ANKA001 (DS-K1T804AMF).

**Doğrudan Cloud'a gönderen var mı?** **Hayır.** ANKA001'in `httpHosts` listesinde yalnız ISUP/EHome (157.90.114.86:7663, gateway) var; Cloud `/card-reader` adresi yok. Olaylar cihaz → gateway (ISUP) → `ngs-hik-event-bridge` → Convex yolundan geliyor.
**Geçiş gecesi httpHosts değişikliği:** **0 cihaz.** Plan B10 (httpHosts yazımı) **atlanmalı.** Yazılırsa cihaza ikinci, doğrudan bir olay yolu eklenir (çift kayıt riski, dedup yakalasa da gereksiz). Geçişte değişmesi gereken tek yer köprünün `CONVEX_SITE_URL`'si (B7).
**Geri okuma:** Cihaz olay kaydını serial numarasıyla tutuyor. AcsEvent araması `searchResultPosition` 0–100.000, `beginSerialNo` ≤3·10⁹ destekliyor; ANKA001 son serial ~71.890. Kesinti penceresindeki olaylar (~40 dk) cihazdan geri okunabilir. Tam derinlik (en eski kayıt) yalnız POST arama ile ölçülür; bu görevde POST yasak olduğu için yapılmadı.

# Cihaz envanteri (salt okuma) — 29 Kasım 2026

Plan: [SELF_HOST_GECIS_PLANI_2026-11-28.md](SELF_HOST_GECIS_PLANI_2026-11-28.md) A8. Emre onayı (2026-11-29): "Cihaz envanteri: olay gönderme adresini gateway üzerinden yalnız OKU — Evet, oku".
- **Yöntem:** Sunucudaki gateway (`HIK_GATEWAY_URL`, köprü env'indeki kimlik bilgileri) üzerinden yalnız **GET** ISAPI. Cloud'dan `npx convex data devices` ile salt okuma (deploy/run yok).
- PUT/POST/DELETE, cihaz komutu, restart ve config değişikliği yok.
- Token, şifre, `ehomeKey` ve `apiToken` okunmadı ya da maskelendi.
- Cihaz adları kısaltıldı; personel verisi yok.

Saatler TR (UTC+3).

## 1. Envanter

| # | Cloud id (son 6) | Ad | Tür / model (Cloud) | Model + firmware (cihazdan) | Bağlantı yolu | Durum | Son görülme | httpHosts (GET) |
|---|---|---|---|---|---|---|---|---|
| 1 | `8h48qn` | ANKA… (ISUP id `ANKA001`) | Erişim terminali, kayıtta "DS-K1T807" | **DS-K1T804AMF, V1.4.1 build 240318** | ISUP/EHome → gateway (`hikTransport=gateway`) | **Online** | 29.11 13:03 (köprü son `forward`) | id1: `EHome` → `157.90.114.86:7663`; id2: boş. **Cloud/HTTP adresi yok** |
| 2 | `8grt34` | NGS0… (`NGS0002`) | Erişim terminali, DS-K1T807 | okunamadı | ISUP → gateway | **Offline** (gateway: "The device is offline") | 13.11 04:00 | okunamadı (403 offline) |
| 3 | `8gjtha` | NGS0… (`NGS0001`) | Parmak izi okuyucu, DS-K1T807 | okunamadı | ISUP → gateway | **Offline** | 11.11 09:12 | okunamadı (403 offline) |
| 4 | `86xsc5` | NGS … (`NGScikis2026`) | Kart okuyucu | okunamadı | gateway kaydı eski | gateway "Incorrect parameter" (devIndex geçersiz) | 18.08 16:06 | okunamadı (400) |
| 5 | `895dhp` | Dene… | Kontrol paneli, DS-K2804 | — | `localBridge` (Windows köprüsü, HCNetSDK) | Kullanılmıyor (Emre 2026-11-28) | 25.06 | gateway'de değil |
| 6 | `88ctfg` | ıde2… | IDE Smart panel | — | IDE MQTT köprüsü | Kullanılmıyor | 20.06 | — |
| 7 | `88bpfd` | ide … | IDE Smart panel | — | IDE MQTT köprüsü | Kullanılmıyor | 20.06 | — |
| 8 | `85rr9t` | NGS … | QR kod okuyucu (other) | — | — | Etkin değil | 29.06 | — |

Gateway: **DS-GWAS0101, yazılım V1.8.0.201 build 20250227**, Ubuntu 24.04.3.

**ANKA001 ek bilgiler (GET):**
- Saat: `2026-11-29T13:19:01+03:00`, `timeMode: manual` (NTP değil).
- `AcsCfg.voicePrompt: true`.
- Cloud kaydı: `hikLastSerialNo` 71.890, `hikLastBackfillAt` 28.10 22:26 (ilk geçmiş aktarımı), `hikIsupOnline: true`.
- Köprü son 48 saatte 183 `forward` ve 48 `snapshot` olayı işledi. `post_pending`/`drop` yok.

## 2. Olay tamponu / geri okuma

- **Cihaz:** AcsEvent capabilities (GET) arama aralığını veriyor:
  - `searchResultPosition` 0–100.000
  - `beginSerialNo`/`endSerialNo` 1–3.000.000.000
  - `startTime`/`endTime` filtresi
  - sayfa başı `maxResults` ≤10

  Olaylar cihazda serial numarasıyla saklanıyor ve gateway üzerinden sorgulanabiliyor; 28 Ekim'de 605/605 geçmiş olay bu yolla aktarılmıştı. Modelin kayıt kapasitesi (DS-K1T804 sınıfında on binler düzeyi) ve en eski okunabilir kayıt bu görevde **ölçülmedi**, çünkü `POST /ISAPI/AccessControl/AcsEvent` (salt okuma araması da olsa) yasak kapsamındaydı. Kesinti penceresi (~40 dk, ~5–20 olay) kapasitenin çok altında, geri okuma güvenli.
- **Köprü:** şu an bellek kuyruğu (1000) var, disk kuyruğu yok. A2 yükseltmesinden sonra disk kuyruğu olur. Pencere boyunca kuyruğa düşen olaylar adres değişiminden sonra yeni hedefe gider.
- **Convex geri okuma:** `gatewayBackfill` cron'u (ilk çalışmada 48 sa, sonra 5 dk örtüşme). Self-host'ta yalnız B6'dan (gateway env kurulduktan) sonra çalışır. Dedup cihaz+serial+zaman üzerinden çift kaydı engeller.

## 3. Geçiş gecesi (B8/B10) için sonuç

| Cihaz | httpHosts değişikliği | Ne yapılır |
|---|---|---|
| ANKA001 | **Gerekmiyor** | Olaylar ISUP → gateway → köprü yolundan gelir. Yalnız B7 (köprü `CONVEX_SITE_URL`) etkiler. B14'te cihaz bazında olay sayısı kontrolü. |
| NGS0001, NGS0002 | Gerekmiyor (offline). Çevrimiçi olurlarsa da yol aynı (ISUP → gateway) | Online olduklarında bir kez `GET httpHosts` ile Cloud adresi olmadığını doğrula. |
| NGScikis2026 | — (gateway kaydı geçersiz) | Ayrı temizlik: kayıt mı silinecek, yeniden mi eşlenecek. Geçişle ilgisi yok. |
| DS-K2804, 2 IDE, QR | — (kullanılmıyor) | Kullanıma alınırlarsa yeni adresle kurulur. |

**Öneri — plan güncellemesi:** B10 (`selfHostForwarding write:true`) **yapılmasın.** Bu action cihaza `HIK_FORWARDING_URL` ile doğrudan HTTP olay yolu yazar; bugün hiçbir cihazda böyle bir yol yok. Eklemek her olayı iki kez gönderir (köprü + doğrudan), cihaz token'ı gerektirir ve geri alma işi doğurur. Geçiş gecesi yalnız B7 + B14 yeter.

**Geri alma için mevcut değerin maskeli yedeği (ANKA001, 29.11 13:19):**
```json
{"HttpHostNotificationList":[
 {"HttpHostNotification":{"id":"1","protocolType":"EHome","addressingFormatType":"ipaddress","ipAddress":"157.90.114.86","portNo":7663,"url":""}},
 {"HttpHostNotification":{"id":"2","protocolType":"","addressingFormatType":"","portNo":0,"url":""}}]}
```
Değer secret içermiyor. B10 yapılmazsa geri alınacak bir şey de yok.

## 4. Riskler / bulgular

1. **Beklenenden az canlı cihaz:** 10 değil, **1 aktif Hik** (ANKA001). NGS0001/0002 13 Kasım'dan beri offline. İlk müşterinin 10 cihazı henüz kurulmadı. Kurulumda ISUP → gateway yolu kullanılırsa geçişle ilgili ek iş yok.
2. **Cloud model kaydı yanlış:** ANKA001 Cloud'da "DS-K1T807", cihaz "DS-K1T804AMF" diyor. Yetenek eşlemesi modele bağlıysa ayrıca kontrol edilmeli. Geçişi engellemez.
3. **Cihaz saati manuel (NTP yok):** Saat kayarsa olay zamanları ve dedup penceresi (±10 dk) etkilenir. Bugün doğru (13:19 TR). Ayrı iş: NTP ya da gateway üzerinden saat senkronu.
4. **NGScikis2026 gateway kaydı geçersiz** ("Incorrect parameter"): eski kayıt. Temizlik ayrı karar.
5. **Geri okuma derinliği ölçülmedi:** pencere küçük olduğu için risk düşük. İstenirse ayrı onayla bir `POST AcsEvent` (salt okuma araması) ile en eski serial/zaman ölçülür.
