#!/usr/bin/env bash
# VPS auto-recovery: stop memory-heavy AI services, start open-web-server first,
# start open-easy-web first, then open-web-server, then the homepage/web-site services, and measure each domain.
# Usage: tools/vps-recover.sh [ssh-target]   (default: conoha; Actions uses "vps")
# Env: TRIES (default 100), SITES (space-separated URLs to measure)
set -u
T="${1:-conoha}"; TRIES="${TRIES:-100}"
SITES="${SITES:-https://easy-web.tokyo/ https://aruaru.tokyo/ https://audiocafe.tokyo/ https://maid-cafe.tokyo/ https://aon.tokyo/}"
REMOTE='
set +e
systemctl stop "aruaru-llm*" "translate-worker*" 2>/dev/null
free -m | head -2
systemctl restart "open-easy-web*" 2>/dev/null; sleep 2
echo "open-easy-web: $(systemctl is-active open-easy-web 2>&1)"
systemctl restart open-web-server; sleep 2
echo "open-web-server: $(systemctl is-active open-web-server)"
for u in $(systemctl list-unit-files --type=service --state=enabled --no-legend | awk "{print \$1}" | grep -vE "^(aruaru-llm|translate-worker|nginx|kdump|getty@|.*@\.service)"); do
  [ "$(systemctl is-active "$u")" = active ] || { systemctl start "$u"; echo "started $u: $(systemctl is-active "$u")"; }
done
systemctl --failed --no-legend
'
for i in $(seq 1 "$TRIES"); do
  out=$(timeout 60 ssh -o ConnectTimeout=15 -o BatchMode=yes "$T" "$REMOTE" 2>&1)
  echo "== $(date +%T) try $i"; echo "$out" | tail -40
  case "$out" in *"open-web-server: active"*) break;; esac
  sleep 3
done
for s in $SITES; do echo "$s $(curl -s -o /dev/null -m 15 -w '%{http_code}' "$s")"; done
