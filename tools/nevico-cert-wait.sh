#!/usr/bin/env bash
# nevico.jp の証明書を、DNS がこの VPS を向いた時点で自動取得する(2026-12-02)。
# nevico-cert-wait.timer から10分ごとに呼ばれ、取得できたらタイマーを止める。
# 取得後の配置(open-web-server への登録)は certbot の既存の deploy hook(50-open-web-server.sh)が行う。
set -uo pipefail
log() { logger -t nevico-cert-wait "$*"; echo "$*"; }
MYIP=$(curl -s -4 -m 10 https://api.ipify.org || true)
[ -n "$MYIP" ] || MYIP=160.251.237.162
names=()
for d in nevico.jp www.nevico.jp; do
  ip=$(dig +short A "$d" @8.8.8.8 2>/dev/null | tail -1)
  [ "$ip" = "$MYIP" ] && names+=("-d" "$d")
done
if [ ${#names[@]} -eq 0 ]; then
  log "nevico.jp の DNS がまだこの VPS ($MYIP) を向いていない"
  exit 0
fi
if certbot certonly --non-interactive --agree-tos --webroot -w /var/www/acme-webroot \
     --key-type ecdsa --cert-name nevico.jp "${names[@]}"; then
  log "証明書を取得: ${names[*]}"
  systemctl restart open-web-server
  sleep 5
  code=$(curl -s -o /dev/null -w '%{http_code}' --resolve nevico.jp:443:127.0.0.1 https://nevico.jp/)
  log "https://nevico.jp/ -> $code"
  # www が後から向いた場合に備え、両方そろったときだけ止める。
  if [ ${#names[@]} -eq 4 ]; then systemctl disable --now nevico-cert-wait.timer; log "タイマー停止"; fi
else
  log "certbot 失敗(次回再試行)"
fi
