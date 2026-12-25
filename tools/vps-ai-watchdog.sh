#!/usr/bin/env bash
# VPS AI watchdog (runs every minute via systemd timer on the VPS).
# Stops the translation worker (then aruaru-llm if still short) when memory runs low,
# load is high, or a public site stops answering 200. Logs to the journal (tag ai-watchdog).
MIN_AVAIL_MB="${MIN_AVAIL_MB:-80}"
MAX_LOAD="${MAX_LOAD:-6}"
SITES="${SITES:-https://easy-web.tokyo/ https://aruaru.tokyo/ https://maid-cafe.tokyo/ https://audiocafe.tokyo/}"
# Mail settings (SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, SMTP_FROM, NOTIFY_TO) come from
# /etc/ai-watchdog.env (mode 600, never committed). Without it, only the journal is used.
[ -r /etc/ai-watchdog.env ] && . /etc/ai-watchdog.env
notify(){
  [ -n "${NOTIFY_TO:-}" ] && [ -n "${SMTP_HOST:-}" ] || return 0
  printf 'From: %s
To: %s
Subject: =?UTF-8?B?%s?=
Content-Type: text/plain; charset=UTF-8

%s
host: %s
time: %s
'     "$SMTP_FROM" "$NOTIFY_TO" "$(printf '[VPS] AIサービスを停止しました' | base64 -w0)" "$1" "$(hostname)" "$(date '+%F %T %Z')"   | curl -s -m 30 --ssl-reqd --url "smtp://${SMTP_HOST}:${SMTP_PORT:-587}" --user "${SMTP_USER}:${SMTP_PASS}"       --mail-from "$SMTP_FROM" --mail-rcpt "$NOTIFY_TO" -T -     && logger -t ai-watchdog "mail sent" || logger -t ai-watchdog "mail failed"
}
log(){ logger -t ai-watchdog "$*"; echo "$*"; notify "$*"; }
# 2026-12-25: サイト障害ではAIを止めない。止めたAIは資源が戻れば自動で再起動する。
MARK=/var/lib/ai-watchdog.translate-stopped
RESUME_MB="${RESUME_MB:-300}"
avail=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
load=$(awk '{print $1}' /proc/loadavg)
res=""
[ "$avail" -lt "$MIN_AVAIL_MB" ] && res="low memory ${avail}MB"
awk -v l="$load" -v m="$MAX_LOAD" 'BEGIN{exit !(l>m)}' && res="${res:+$res, }high load $load"

if [ -n "$res" ]; then
  if systemctl is-active -q aruaru-translate; then
    systemctl stop aruaru-translate; touch $MARK; log "stopped aruaru-translate: $res"
  elif [ "$avail" -lt "$MIN_AVAIL_MB" ] && systemctl is-active -q aruaru-llm; then
    systemctl stop aruaru-llm; log "stopped aruaru-llm: $res"
  else
    log "problem (no AI service to stop): $res"
  fi
elif [ -e $MARK ] && [ "$avail" -ge "$RESUME_MB" ]; then
  if systemctl start aruaru-translate; then rm -f $MARK; log "restarted aruaru-translate (resources recovered: ${avail}MB, load $load)"; fi
fi

# サイトは3回続けて失敗した時だけ通知(Webサーバー再起動は watchdog.py の担当)
bad=""
for s in $SITES; do
  for i in 1 2 3; do
    c=$(curl -s -o /dev/null -m 15 -w '%{http_code}' "$s" || true)
    [ "$c" = 200 ] && break
    [ $i = 3 ] || sleep 10
  done
  [ "$c" = 200 ] || bad="${bad:+$bad, }$s=$c"
done
if [ -n "$bad" ]; then log "site problem (AI not stopped): $bad"; fi
