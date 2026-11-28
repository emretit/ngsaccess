#!/usr/bin/env bash
# A4 geri yükleme provası. Kullanım: restore-rehearsal.sh [snapshot-id|latest-nightly]
#   Yol A: restic → pg_restore + backend dosya deposu → export → yedekteki ZIP ile karşılaştır
#   Yol B: boş örnek → convex import --replace-all yedek ZIP → export → karşılaştır
# Canlıya dokunmaz: ayrı proje (ngs-convex-restore), internal ağ, 127.0.0.1:3310/3311. Sonunda her şeyi kaldırır.
set -euo pipefail
source /etc/ngs-convex-backup.env; export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE RESTIC_CACHE_DIR=/var/cache/restic
HERE=/opt/ngs-convex/ops/backup; WORK=/opt/ngs-restore-test; P="docker compose -p ngs-convex-restore -f $HERE/restore-compose.yml --env-file /opt/ngs-convex/.env"
export RESTORE_ROOT=$WORK/inst
SNAP=${1:-latest-nightly}
[ "$SNAP" = latest-nightly ] && SNAP=$(restic snapshots --tag nightly --latest 1 --json | python3 -c 'import json,sys; print(json.load(sys.stdin)[-1]["short_id"])')
ts() { date +%s; }
cli() { ( cd /opt/ngs-convex/cli && CONVEX_SELF_HOSTED_URL=http://127.0.0.1:3310 CONVEX_SELF_HOSTED_ADMIN_KEY="$(cat /opt/ngs-convex/secrets/admin_key)" node_modules/.bin/convex "$@" ); }
wait_healthy() { for _ in $(seq 1 60); do [ "$(docker inspect -f '{{.State.Health.Status}}' ngs-convex-restore-backend-1 2>/dev/null)" = healthy ] && return 0; sleep 2; done; return 1; }
teardown() { $P down -v --remove-orphans >/dev/null 2>&1 || true; rm -rf "$RESTORE_ROOT"; }
trap 'teardown; rm -rf "$WORK"' EXIT
rm -rf "$WORK"; install -d -m 0700 "$WORK"
S=$WORK/snap

echo "== snapshot $SNAP"
t0=$(ts); restic restore "$SNAP" --target "$WORK/r" >/dev/null; t1=$(ts)
SNAPDIR=$WORK/r/var/backups/ngs-convex-staging/snapshot; ZIP=$SNAPDIR/convex-export.zip
test -s "$ZIP" && test -s "$SNAPDIR/convex_self_hosted.pgdump"
echo "restic restore: $((t1-t0)) sn ($(du -sh "$WORK/r" | cut -f1))"

echo "== Yol A: pg_restore"
teardown; install -d -m 0700 "$RESTORE_ROOT"; cp -a "$WORK/r/opt/ngs-convex/data/backend" "$RESTORE_ROOT/backend"
t0=$(ts); $P up -d postgres >/dev/null
for _ in $(seq 1 30); do $P exec -T postgres pg_isready -U convex -d convex_self_hosted >/dev/null 2>&1 && break; sleep 2; done
$P exec -T postgres pg_restore -U convex -d convex_self_hosted --no-owner --exit-on-error < "$SNAPDIR/convex_self_hosted.pgdump"
$P up -d >/dev/null; wait_healthy; t1=$(ts)
echo "Yol A hazır (restore + açılış): $((t1-t0)) sn"
cli export --include-file-storage --path "$WORK/a.zip" >/dev/null
python3 "$HERE/compare-exports.py" "$ZIP" "$WORK/a.zip" && echo "Yol A: BİREBİR" || echo "Yol A: FARK VAR"
docker stats --no-stream --format '{{.Name}} {{.MemUsage}}' | grep ngs-convex-restore || true

echo "== Yol B: ZIP --replace-all"
teardown; install -d -m 0700 "$RESTORE_ROOT"
t0=$(ts); $P up -d >/dev/null; wait_healthy
cli import --replace-all -y "$ZIP" >/dev/null; t1=$(ts)
echo "Yol B hazır (boş örnek + import): $((t1-t0)) sn"
cli export --include-file-storage --path "$WORK/b.zip" >/dev/null
python3 "$HERE/compare-exports.py" "$ZIP" "$WORK/b.zip" && echo "Yol B: BİREBİR" || echo "Yol B: FARK VAR"
echo "== kaldırılıyor"
