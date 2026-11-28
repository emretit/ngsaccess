#!/usr/bin/env bash
# NgAccess self-host Convex yedeği (restic). Kullanım: ngs-convex-backup.sh hourly|nightly
#   hourly : pg_dump + backend dosya deposu (storage/files, modules, credentials) + config
#   nightly: hourly + `convex export --include-file-storage` ZIP + forget/prune + check
# Hedef depo /etc/ngs-convex-backup.env içindeki RESTIC_REPOSITORY ile seçilir (yerel dizin ya da sftp).
# Hata olursa çıkış kodu != 0 → systemd unit "failed" kalır, ayrıntı journal'da.
set -euo pipefail
MODE=${1:-}
case "$MODE" in hourly|nightly) ;; *) echo "usage: $0 hourly|nightly" >&2; exit 2 ;; esac

# shellcheck disable=SC1091
source /etc/ngs-convex-backup.env
: "${RESTIC_REPOSITORY:?}" "${RESTIC_PASSWORD_FILE:?}" "${CONVEX_DIR:?}" "${STAGING_DIR:?}" "${CONVEX_CLI_DIR:?}"
export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE
export RESTIC_CACHE_DIR=${RESTIC_CACHE_DIR:-/var/cache/restic}
umask 077

exec 9>/run/lock/ngs-convex-backup.lock
flock -w 1800 9 || { echo "kilit alınamadı (başka yedek çalışıyor)" >&2; exit 1; }

STAGE="$STAGING_DIR/snapshot"
rm -rf "$STAGE"; install -d -m 0700 "$STAGE" "$STAGE/config"
trap 'rm -rf "$STAGE"' EXIT
cd "$CONVEX_DIR"
t0=$(date +%s)

# 1) Postgres mantıksal dökümü (tutarlı anlık görüntü)
docker compose exec -T postgres pg_dump -U convex -d convex_self_hosted -Fc > "$STAGE/convex_self_hosted.pgdump"
docker compose exec -T postgres pg_restore -l < "$STAGE/convex_self_hosted.pgdump" > /dev/null   # döküm okunabilir mi
t1=$(date +%s)

# 2) Config (restic deposu şifreli; secret'lar burada da şifreli durur)
cp -a docker-compose.yml .env proxy secrets "$STAGE/config/"
cp -a /etc/nginx/sites-available/ngs-convex "$STAGE/config/nginx-ngs-convex.conf"
cp -a /usr/local/sbin/ngs-convex-egress.sh /etc/systemd/system/ngs-convex-egress.service /etc/systemd/system/ngs-convex-egress.timer "$STAGE/config/" 2>/dev/null || true
docker compose images --format json > "$STAGE/config/images.json"

# 3) Gecelik: taşınabilir Convex export (tablolar + _storage dosyaları)
if [ "$MODE" = nightly ]; then
  ( cd "$CONVEX_CLI_DIR"
    CONVEX_SELF_HOSTED_URL=http://127.0.0.1:3210 \
    CONVEX_SELF_HOSTED_ADMIN_KEY="$(cat "$CONVEX_DIR/secrets/admin_key")" \
      node_modules/.bin/convex export --include-file-storage --path "$STAGE/convex-export.zip" )
  python3 -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); assert z.testzip() is None" "$STAGE/convex-export.zip"
fi
t2=$(date +%s)

# 4) restic yedeği (export/snapshot_imports/tmp geçici, hariç)
restic backup --host ngs-convex --tag "$MODE" --one-file-system \
  --exclude "$CONVEX_DIR/data/backend/tmp" \
  --exclude "$CONVEX_DIR/data/backend/storage/exports" \
  --exclude "$CONVEX_DIR/data/backend/storage/snapshot_imports" \
  "$STAGE" "$CONVEX_DIR/data/backend"
t3=$(date +%s)

# 5) Gecelik: saklama + bütünlük
if [ "$MODE" = nightly ]; then
  restic forget --host ngs-convex --group-by host \
    --keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune
  restic check
fi
t4=$(date +%s)
echo "ngs-convex-backup $MODE OK: pg_dump=$((t1-t0))s config+export=$((t2-t1))s restic=$((t3-t2))s forget+check=$((t4-t3))s toplam=$((t4-t0))s"
