#!/usr/bin/env bash
# Sunucu geneli + NGS izleme. 5 dk'da bir systemd timer ile çalışır; sorunda Resend ile e-posta.
#   Kontrol çıktısı: "id|seviye|mesaj"  (seviye 0=OK 1=UYARI 2=KRİTİK)
#   Drop-in: /etc/ngs-monitor.d/*.sh  → çıkış kodu seviye, stdout ilk satır mesaj (README.md)
#   Gürültü: aynı kontrol için en fazla saatte bir mail; seviye yükselirse hemen; düzelince "düzeldi".
#   Kullanım: ngs-monitor.sh            (normal koşu)
#             ngs-monitor.sh --dry-run  (mail/ping/state yok, yalnız sonuçları yazar)
set -uo pipefail
ENV_FILE=/etc/ngs-monitor.env
DROPIN_DIR=/etc/ngs-monitor.d
STATE_DIR=/var/lib/ngs-monitor
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
# shellcheck disable=SC1090
[ -r "$ENV_FILE" ] && source "$ENV_FILE"
MAIL_TO=${MAIL_TO:-}; MAIL_FROM=${MAIL_FROM:-}; RESEND_API_KEY=${RESEND_API_KEY:-}; HC_PING_URL=${HC_PING_URL:-}
REPEAT_SEC=${REPEAT_SEC:-3600}
HOST=${MONITOR_NAME:-"Hetzner $(hostname -s)"}
install -d -m 0700 "$STATE_DIR"
RESULTS=()
r() { RESULTS+=("$1|$2|$3"); }

# ---------- sunucu geneli ----------
chk_disk() {
  local p; p=$(df --output=pcent / | tail -1 | tr -dc 0-9)
  if [ "$p" -ge 85 ]; then r disk 2 "/ disk %$p dolu (kritik ≥%85)"
  elif [ "$p" -ge 70 ]; then r disk 1 "/ disk %$p dolu (uyarı ≥%70)"
  else r disk 0 "/ disk %$p"; fi
}
chk_mem() {
  local a; a=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
  if [ "$a" -lt 768 ]; then r mem 2 "kullanılabilir RAM ${a} MB (<768)"
  elif [ "$a" -lt 1536 ]; then r mem 1 "kullanılabilir RAM ${a} MB (<1536)"
  else r mem 0 "kullanılabilir RAM ${a} MB"; fi
}
chk_oom() {
  local n; n=$(journalctl -k --since "-60min" --no-pager -q 2>/dev/null | grep -ciE "out of memory|oom-kill|killed process")
  if [ "$n" -gt 0 ]; then r oom 2 "son 60 dk'da $n OOM satırı (journalctl -k)"; else r oom 0 "OOM yok"; fi
}
chk_load() {
  local l15 c; read -r _ _ l15 _ < /proc/loadavg; c=$(nproc)
  if awk -v l="$l15" -v c="$c" 'BEGIN{exit !(l>2*c)}'; then r load 2 "15 dk yük $l15 (> 2×$c çekirdek)"
  elif awk -v l="$l15" -v c="$c" 'BEGIN{exit !(l>c)}'; then r load 1 "15 dk yük $l15 (> $c çekirdek)"
  else r load 0 "15 dk yük $l15"; fi
}
chk_failed_units() {
  local u; u=$(systemctl list-units --failed --no-legend --plain 2>/dev/null | awk '{print $1}' | tr '\n' ' ')
  if [ -n "${u// /}" ]; then r failed_units 1 "failed unit: $u"; else r failed_units 0 "failed unit yok"; fi
}
chk_certs() {
  local paths p end days worst=0 msg=""
  paths=$(nginx -T 2>/dev/null | awk '$1=="ssl_certificate"{gsub(";","",$2); print $2}' | sort -u)
  for p in $paths; do
    [ -r "$p" ] || { worst=2; msg+="$p okunamıyor; "; continue; }
    end=$(openssl x509 -enddate -noout -in "$p" | cut -d= -f2)
    days=$(( ( $(date -d "$end" +%s) - $(date +%s) ) / 86400 ))
    if [ "$days" -lt 7 ]; then worst=2; msg+="$(basename "$(dirname "$p")") $days gün; "
    elif [ "$days" -lt 14 ]; then [ "$worst" -lt 1 ] && worst=1; msg+="$(basename "$(dirname "$p")") $days gün; "; fi
  done
  if [ "$worst" -gt 0 ]; then r certs "$worst" "sertifika bitişi yakın: $msg"; else r certs 0 "$(echo "$paths" | grep -c .) sertifika ≥14 gün"; fi
}

# ---------- NGS ----------
chk_convex_containers() {
  local c st hl rc prev bad=() lvl=0
  for c in ngs-convex-backend-1 ngs-convex-postgres-1 ngs-convex-proxy-1 ngs-convex-dashboard-1; do
    if ! st=$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}|{{.RestartCount}}' "$c" 2>/dev/null); then
      bad+=("$c yok"); lvl=2; continue; fi
    IFS='|' read -r st hl rc <<< "$st"
    prev=$(cat "$STATE_DIR/restart.$c" 2>/dev/null || echo "$rc")
    [ "$DRY" = 0 ] && echo "$rc" > "$STATE_DIR/restart.$c"
    if [ "$st" != running ] || [ "$hl" = unhealthy ]; then bad+=("$c $st/$hl"); lvl=2
    elif [ "$rc" -gt "$prev" ]; then bad+=("$c yeniden başladı ($prev→$rc)"); [ "$lvl" -lt 1 ] && lvl=1; fi
  done
  if [ "$lvl" -gt 0 ]; then r convex_containers "$lvl" "${bad[*]}"; else r convex_containers 0 "4 konteyner çalışıyor"; fi
}
chk_http() {
  local id=$1 url=$2 code
  code=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$url")
  if [ "$code" = 200 ]; then r "$id" 0 "$url 200"; else r "$id" 2 "$url yanıt $code"; fi
}
last_ok_age() { # $1=unit → son "OK:" satırından bu yana saniye (yoksa çok büyük)
  local t; t=$(journalctl -u "$1" -o short-unix --no-pager -q --since "-8days" 2>/dev/null | grep "OK:" | tail -1 | cut -d. -f1)
  [ -n "$t" ] && echo $(( $(date +%s) - t )) || echo 999999999
}
chk_backups() {
  local h n; h=$(last_ok_age ngs-convex-backup-hourly.service); n=$(last_ok_age ngs-convex-backup-nightly.service)
  # gecelik koşu saatlik yedeği de içerir
  [ "$n" -lt "$h" ] && h=$n
  if [ "$h" -gt 7200 ]; then r backup_hourly 2 "son başarılı yedek $((h/60)) dk önce (>2 sa)"; else r backup_hourly 0 "son yedek $((h/60)) dk önce"; fi
  if [ "$n" -gt 93600 ]; then r backup_nightly 2 "son başarılı gecelik yedek $((n/3600)) sa önce (>26 sa)"; else r backup_nightly 0 "son gecelik $((n/3600)) sa önce"; fi
}
chk_bridge() {
  local q=/var/lib/ngs-hik-event-bridge/queue n oldest age ev
  if ! systemctl is-active --quiet ngs-hik-event-bridge; then r bridge 2 "ngs-hik-event-bridge aktif değil"; return; fi
  if [ -d "$q" ]; then
    n=$(find "$q" -maxdepth 1 -name '*.json' | wc -l)
    oldest=$(find "$q" -maxdepth 1 -name '*.json' -printf '%T@\n' | sort -n | head -1 | cut -d. -f1)
    age=0; [ -n "$oldest" ] && age=$(( $(date +%s) - oldest ))
    if [ "$n" -gt 100 ] || [ "$age" -gt 300 ]; then r bridge_queue 2 "köprü kuyruğu $n dosya, en eski $((age/60)) dk"; else r bridge_queue 0 "köprü kuyruğu $n dosya"; fi
  fi
  ev=$(journalctl -u ngs-hik-event-bridge --since "-10min" --no-pager -q -o cat 2>/dev/null | grep -cE '"event":"(post_pending|drop|queue_error)"')
  if [ "$ev" -gt 0 ]; then r bridge 1 "köprü son 10 dk: $ev post_pending/drop/queue_error"; else r bridge 0 "köprü aktif"; fi
}

# ---------- drop-in ----------
chk_dropins() {
  local f id out rc
  for f in "$DROPIN_DIR"/*.sh; do
    [ -f "$f" ] && [ -x "$f" ] || continue
    id="dropin.$(basename "$f" .sh)"
    out=$(timeout 30 "$f" 2>&1 | head -1); rc=${PIPESTATUS[0]}
    case "$rc" in 0|1|2) ;; 124) rc=1; out="zaman aşımı (30 sn)" ;; *) rc=1; out="beklenmeyen çıkış $rc: $out" ;; esac
    r "$id" "$rc" "${out:-mesaj yok}"
  done
}

chk_disk; chk_mem; chk_oom; chk_load; chk_failed_units; chk_certs
chk_convex_containers
chk_http api_version https://api.ngsplus.app/version
chk_http site_card_reader https://site.ngsplus.app/card-reader
chk_backups; chk_bridge; chk_dropins

# ---------- değerlendirme ----------
now=$(date +%s); ALERTS=(); RECOV=(); worst=0
for line in "${RESULTS[@]}"; do
  IFS='|' read -r id lvl msg <<< "$line"
  [ "$lvl" -gt "$worst" ] && worst=$lvl
  sf="$STATE_DIR/alert.$id"
  prev_lvl=0; prev_sent=0; [ -f "$sf" ] && read -r prev_lvl prev_sent < "$sf"
  if [ "$lvl" -gt 0 ]; then
    if [ "$prev_lvl" -eq 0 ] || [ "$lvl" -gt "$prev_lvl" ] || [ $((now - prev_sent)) -ge "$REPEAT_SEC" ]; then
      ALERTS+=("$([ "$lvl" = 2 ] && echo KRİTİK || echo UYARI): [$id] $msg"); prev_sent=$now
    fi
    [ "$DRY" = 0 ] && echo "$lvl $prev_sent" > "$sf"
  elif [ "$prev_lvl" -gt 0 ]; then
    RECOV+=("DÜZELDİ: [$id] $msg"); [ "$DRY" = 0 ] && rm -f "$sf"
  fi
done

# Artık hiç raporlanmayan (ör. silinmiş drop-in) eski alarmlar da "düzeldi" sayılır.
seen=" $(printf '%s\n' "${RESULTS[@]}" | cut -d'|' -f1 | tr '\n' ' ') "
for sf in "$STATE_DIR"/alert.*; do
  [ -f "$sf" ] || continue; id=${sf##*/alert.}
  case "$seen" in *" $id "*) ;; *) RECOV+=("DÜZELDİ: [$id] kontrol artık raporlanmıyor (kaldırıldı)"); [ "$DRY" = 0 ] && rm -f "$sf" ;; esac
done

if [ "$DRY" = 1 ]; then printf '%s\n' "${RESULTS[@]}"; printf 'ALERT %s\n' "${ALERTS[@]}"; printf 'RECOV %s\n' "${RECOV[@]}"; exit 0; fi

send_mail() { # $1=subject $2=body
  if [ -z "$RESEND_API_KEY" ] || [ -z "$MAIL_TO" ] || [ -z "$MAIL_FROM" ]; then echo "mail ayarı eksik, gönderilmedi: $1" >&2; return 1; fi
  local payload resp
  payload=$(python3 -c 'import json,sys; print(json.dumps({"from":sys.argv[1],"to":[sys.argv[2]],"subject":sys.argv[3],"text":sys.argv[4]}))' "$MAIL_FROM" "$MAIL_TO" "$1" "$2")
  resp=$(curl -s -m 20 -X POST https://api.resend.com/emails -H "Authorization: Bearer $RESEND_API_KEY" -H 'Content-Type: application/json' -d "$payload")
  if echo "$resp" | grep -q '"id"'; then echo "mail gönderildi: $1 → resend $(echo "$resp" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
  else echo "mail HATASI: $1 → $(echo "$resp" | head -c 300)" >&2; return 1; fi
}

if [ "${#ALERTS[@]}" -gt 0 ] || [ "${#RECOV[@]}" -gt 0 ]; then
  if [ "${#ALERTS[@]}" -gt 0 ]; then
    grep -q KRİTİK <<< "${ALERTS[*]}" && tag=KRİTİK || tag=UYARI
    subj="[$HOST izleme] $tag: ${#ALERTS[@]} sorun"; [ "${#RECOV[@]}" -gt 0 ] && subj+=", ${#RECOV[@]} düzeldi"
  else subj="[$HOST izleme] DÜZELDİ: ${#RECOV[@]} kontrol"; fi
  body=$(printf '%s\n' "${ALERTS[@]}" "${RECOV[@]}" | grep .)
  body+=$'\n\n'"Zaman: $(TZ=Europe/Istanbul date '+%Y-%m-%d %H:%M TR')  Sunucu: $HOST"$'\n'"Tüm kontroller: journalctl -u ngs-monitor -n 50   |   elle: ngs-monitor.sh --dry-run"
  send_mail "$subj" "$body" || true
fi

[ -n "$HC_PING_URL" ] && curl -fsS -m 10 --retry 2 -o /dev/null "$HC_PING_URL" || true
echo "ngs-monitor: ${#RESULTS[@]} kontrol, en kötü seviye $worst, yeni alarm ${#ALERTS[@]}, düzelen ${#RECOV[@]}"
exit 0
