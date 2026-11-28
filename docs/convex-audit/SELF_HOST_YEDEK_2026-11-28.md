**Çalışıyor mu?** Evet. Sunucuda restic ile **saatlik** (pg_dump + dosya deposu + config) ve **gecelik 03:30 TR** (ek olarak `convex export --include-file-storage` + saklama/prune + `restic check`) yedek kurulu, timer'lar açık. Depo şimdilik yerel: `/var/backups/ngs-convex-restic`. Storage Box gelince tek değişken (`RESTIC_REPOSITORY`) değişir.
**Geri yükleme provası (A4):** İki yol da geçti. Tablo sayısı, belge sayısı, içerik hash'i ve `_storage` dosyası birebir. pg_restore yolu **12 sn**, ZIP import yolu **18 sn**; restic'ten açma dahil tüm prova **42 sn**. Veri prova kopyası olduğu için küçük (12.271 belge); gerçek veri büyüdükçe süre ölçülerek güncellenmeli.
**Kaynak etkisi:** Gecelik yedek 9 sn sürdü. En yüksek anlık CPU backend %154 (export sırasında, 1,5 çekirdek), postgres %127; kullanılabilir RAM 8,8 GB'ın altına düşmedi. Diğer servisler önce/sonra aynı.
**Emre'ye:** `/opt/ngs-convex/secrets/restic_pass` dosyasının **kopyasını kasana al**. Bu parola olmadan yedekler açılamaz. Değer bu raporda ve hiçbir çıktıda yok.

# Self-host Convex yedek sistemi + geri yükleme provası — 28 Kasım 2026

Plan: [SELF_HOST_GECIS_PLANI_2026-11-28.md](SELF_HOST_GECIS_PLANI_2026-11-28.md) A3 + A4. Emre onayı (2026-11-28): "Storage Box varmış gibi kuralım, onu en sona bırakalım". Self-host'taki veri **prova kopyası**. Cloud'a, cihazlara, DNS'e, web'e ve mobile dokunulmadı; commit yok. Saatler: sunucu UTC; gecelik timer TR saatine göre.

## 1. Kurulanlar

| Öğe | Yer | Not |
|---|---|---|
| restic 0.16.4 | apt (`restic`) | Depo biçimi v2 (sıkıştırmalı) |
| Depo | `/var/backups/ngs-convex-restic` (0700) | id `f4c9862c3f`; Storage Box gelene kadar yerel |
| Parola | `/opt/ngs-convex/secrets/restic_pass` (0600) | 48 bayt rastgele; **kasaya kopya şart** |
| Ayar | `/etc/ngs-convex-backup.env` (0600) | `RESTIC_REPOSITORY`, `RESTIC_PASSWORD_FILE`, `CONVEX_DIR`, `STAGING_DIR`, `CONVEX_CLI_DIR`. Örnek: [backup.env.example](../../infra/convex-selfhost/backup/backup.env.example) |
| Script | `/usr/local/sbin/ngs-convex-backup.sh hourly\|nightly` | Kopya: [ngs-convex-backup.sh](../../infra/convex-selfhost/backup/ngs-convex-backup.sh) |
| Convex CLI | `/opt/ngs-convex/cli` (`convex@1.47.0`, `--save-exact`, `--ignore-scripts`) | Yalnız `127.0.0.1:3210`'a export için. Admin key dosyadan okunur, ortam değişkeniyle verilir; diske ya da log'a yazılmaz. |
| Unit/timer | `ngs-convex-backup-hourly.{service,timer}` her saat `:15` · `ngs-convex-backup-nightly.{service,timer}` `03:30 Europe/Istanbul` | `Nice=10`, `IOSchedulingClass=idle`, `Persistent=true`. Aynı anda iki yedek çalışmaz (`flock`). |
| Geri yükleme provası | `/opt/ngs-convex/ops/backup/restore-rehearsal.sh`, `restore-compose.yml`, `compare-exports.py` | Kopyalar: [infra/convex-selfhost/backup/](../../infra/convex-selfhost/backup/) |

**Yedeğin içeriği** (restic snapshot, şifreli):
- `convex_self_hosted.pgdump`: `pg_dump -Fc`. Alındıktan sonra `pg_restore -l` ile okunabilirliği kontrol edilir.
- `data/backend`: `storage/files` (kullanıcı dosyaları), `storage/modules` (deploy edilmiş fonksiyon kodu), `credentials`. Geçici `tmp`, `storage/exports`, `storage/snapshot_imports` hariç. Postgres kullanılsa da dosya blob'ları diskte durduğu için pg_dump tek başına yetmez.
- `config/`: `docker-compose.yml`, `.env`, `proxy/`, `secrets/`, nginx vhost, egress script/unit'leri, imaj listesi.
- Yalnız gecelik: `convex-export.zip` (taşınabilir; tablolar + `_storage`). ZIP bütünlüğü `testzip` ile kontrol edilir.

**Saklama (gecelik):** `restic forget --group-by host --keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune`, ardından `restic check`.

**Hata davranışı:** Herhangi bir adım hata verirse script `≠0` ile çıkar, unit `failed` kalır, ayrıntı `journalctl -u ngs-convex-backup-<mod>` içinde. Healthchecks/izleme **henüz yok** (ayrı onay, plan A5). O gelene kadar kontrol: `systemctl is-failed ngs-convex-backup-hourly ngs-convex-backup-nightly` ve `restic snapshots`.

## 2. İlk koşular

| Koşu | Saat (UTC) | Süre | Depoya eklenen | Snapshot |
|---|---|---|---|---|
| Gecelik (elle, `systemctl start`) | 15:09:40 | 9 sn (pg_dump 4, export 2, restic 1, forget+check 2) | 20,1 MiB | `5d95fb8a` |
| Saatlik (elle) | 15:09:59 | 5 sn | 4,2 MiB | `25f40744` |
| Saatlik (**timer ile, ilk zamanlı koşu**) | 15:15:02 | 4 sn | — | `8248d7e7` |

- Depo toplamı 26 MB. Disk `/` 150 GB, 94 GB boş (%36).
- Tahmini büyüme: saatlik pg_dump ~4 MB × 24 + gecelik ~20 MB → prune öncesi ~120 MB/gün; saklama politikasıyla prova verisinde 1 GB'ın altında kalır. Yerel depo için yer bol.
- Gerçek veride (500 kişi, aylık ~10–20 bin kart olayı) export ve dump büyür; ilk hafta `restic stats` ile izlenir.

## 3. Kaynak etkisi (gecelik koşu sırasında, 1 sn örnekleme)

| Ölçüm | Değer |
|---|---|
| Backend CPU (en yüksek) | %154 (export sırasında, kısa süre) |
| Postgres CPU (en yüksek) | %127 (pg_dump sırasında) |
| Backend RAM | ~403 MiB (sınır 4 GiB) |
| Kullanılabilir RAM (en düşük) | 8.808 MB |
| Load average (en yüksek) | 0,64 (8 çekirdek) |
| Diğer servisler | `health-snapshot.sh` önce/sonra **aynı** (aynı başlangıç zamanları, portlar, HTTP yoklamaları); çıkış kuralı yerinde |

Örnekler: `/opt/ngs-convex/ops-log/backup-sample-20261128.txt`.

## 4. Geri yükleme provası (A4) — 2026-11-28 15:1x UTC

`restore-rehearsal.sh` nightly snapshot `5d95fb8a`'yı kullandı. Ayrı compose projesi `ngs-convex-restore`:
- backend + postgres yalnız `internal: true` ağda; internete, gateway'e ve SMTP'ye çıkışı yok.
- Proxy yalnız `127.0.0.1:3310/3311`.
- Aynı imaj digest'leri ve `INSTANCE_SECRET`; backend 2 GiB sınırlı.

Prova iki kez koşuldu (ilki çıktı ayarı içindi), sonuçlar aynı. Log: `/opt/ngs-convex/ops-log/restore-rehearsal-20261128.log`.

| Adım | Süre | Sonuç |
|---|---|---|
| `restic restore` (21 MB) | 1 sn | — |
| **Yol A:** boş Postgres → `pg_restore --exit-on-error` + `data/backend` kopyası → backend healthy | **12 sn** | Export, snapshot'taki ZIP ile **birebir**: tablo 94/94, belge 12.271/12.271, `_storage` 1/1, 451.042 bayt, fark 0 |
| **Yol B:** boş örnek → `convex import --replace-all` (snapshot ZIP'i) | **18 sn** | Export **birebir** (aynı sayılar, fark 0) |
| Kaldırma | <5 sn | Konteyner 0, ağ 0, `/opt/ngs-restore-test` silindi (restore edilen secret kopyaları dahil) |
| **Toplam** | **42 sn** | rc=0 |

Prova sırasında restore örneği ek ~210 MiB RAM kullandı (backend 101 MiB + postgres 104 MiB).

**RTO (bu veri boyutunda):**
- Yerel depodan servisin geri gelmesi ~1 dk.
- Gerçek kesintide buna eklenecekler: kararın verilmesi, canlı compose'un durdurulması, `data/` dizininin değiştirilmesi ve doğrulama. Gerçekçi hedef **≤30 dk**.
- Storage Box'tan indirme süresi veri boyutuna bağlıdır; ilk gerçek-veri provasında (plan C3, 10 Aralık) ölçülmeli.

**Kapsam dışı kalan:** Restore örneği web'le giriş testine açılmadı. Prova verisinde giriş zaten doğrulanmıştı, burada veri eşitliği ölçüldü. Gerçek geçişten sonraki provada (C3) giriş testi de yapılmalı.

## 5. Storage Box'a geçiş — kalan adımlar (~15 dk)

1. Emre: Hetzner Robot → Storage Box BX11 (sunucudan farklı lokasyon) → SSH desteği açık, alt hesap.
2. Sunucuda yalnız bu servis için anahtar: `ssh-keygen -t ed25519 -f /root/.ssh/storagebox_ngs -N ""`. Public key Storage Box'a eklenir (`ssh-copy-id -p 23 -s -i /root/.ssh/storagebox_ngs.pub <user>@<user>.your-storagebox.de`).
3. `/root/.ssh/config`:
   ```
   Host ngs-storagebox
     HostName <user>.your-storagebox.de
     User <user>
     Port 23
     IdentityFile /root/.ssh/storagebox_ngs
   ```
4. `/etc/ngs-convex-backup.env` içinde yalnız `RESTIC_REPOSITORY=sftp:ngs-storagebox:/ngs-convex`.
5. Yeni depo: `restic init --repository-version 2` (aynı parola dosyası). İsteğe bağlı: yerel geçmişi taşımak için `restic copy --from-repo /var/backups/ngs-convex-restic --from-password-file /opt/ngs-convex/secrets/restic_pass`.
6. `systemctl start ngs-convex-backup-nightly.service` → `restic snapshots` → `restore-rehearsal.sh` ile uzaktan bir geri yükleme provası.
7. Yerel depo birkaç gün ikinci kopya olarak tutulur, sonra `rm -rf /var/backups/ngs-convex-restic`.

## 6. Geri alma

```sh
systemctl disable --now ngs-convex-backup-hourly.timer ngs-convex-backup-nightly.timer
rm /etc/systemd/system/ngs-convex-backup-{hourly,nightly}.{service,timer} /usr/local/sbin/ngs-convex-backup.sh && systemctl daemon-reload
rm /etc/ngs-convex-backup.env
rm -rf /var/backups/ngs-convex-restic /var/backups/ngs-convex-staging /var/cache/restic   # yedekler de silinir
rm -rf /opt/ngs-convex/cli /opt/ngs-convex/ops/backup
apt-get remove -y restic
# restic_pass: yedekler silinmediyse SAKLA (silinirse yedek açılamaz)
```

Kurulum canlı compose'a, nginx'e, çıkış kuralına ve diğer servislere dokunmuyor; geri alma da onları etkilemez.

## 7. Açık kalanlar

- **Emre:** `restic_pass` kopyasını kasaya al (en önemli madde).
- Storage Box (§5). Plan gereği en sona bırakıldı. O zamana kadar yedek **aynı sunucuda**; sunucu kaybında yedek de kaybolur.
- İzleme (plan A5, ayrı onay): yedek job'ının Healthchecks ping'i ve "son başarılı yedek >2 sa / >26 sa" alarmı.
- Gerçek veriyle ilk geri yükleme provası: geçişten sonra (plan C3, 10 Aralık). Giriş testi dahil.
