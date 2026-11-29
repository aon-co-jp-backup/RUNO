#!/usr/bin/env bash
# VPS AI watchdog (runs every minute via systemd timer on the VPS).
# Stops the translation worker (then aruaru-llm if still short) when memory runs low,
# load is high, or a public site stops answering 200. Logs to the journal (tag ai-watchdog).
MIN_AVAIL_MB="${MIN_AVAIL_MB:-80}"
MAX_LOAD="${MAX_LOAD:-6}"
SITES="${SITES:-https://easy-web.tokyo/ https://aruaru.tokyo/ https://maid-cafe.tokyo/ https://audiocafe.tokyo/}"
log(){ logger -t ai-watchdog "$*"; echo "$*"; }
avail=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
load=$(awk '{print $1}' /proc/loadavg)
bad=""
[ "$avail" -lt "$MIN_AVAIL_MB" ] && bad="low memory ${avail}MB"
awk -v l="$load" -v m="$MAX_LOAD" 'BEGIN{exit !(l>m)}' && bad="${bad:+$bad, }high load $load"
for s in $SITES; do
  c=$(curl -s -o /dev/null -m 15 -w '%{http_code}' "$s")
  [ "$c" = 200 ] || bad="${bad:+$bad, }$s=$c"
done
[ -z "$bad" ] && exit 0
if systemctl is-active -q aruaru-translate; then
  systemctl stop aruaru-translate; log "stopped aruaru-translate: $bad"
else
  avail=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
  if [ "$avail" -lt "$MIN_AVAIL_MB" ] && systemctl is-active -q aruaru-llm; then
    systemctl stop aruaru-llm; log "stopped aruaru-llm: $bad"
  else
    log "problem (no AI service to stop): $bad"
  fi
fi
