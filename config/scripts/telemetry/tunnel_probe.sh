#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Cloudflare Tunnel Probe (https://seckrates.com)

MODE="${1:-json}"
TARGET_URL="https://seckrates.com"
HTTP_CODE="000"

if command -v curl >/dev/null 2>&1; then
    HTTP_CODE="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 2 "$TARGET_URL" 2>/dev/null || echo "000")"
    [[ "$HTTP_CODE" =~ ^[0-9]+$ ]] || HTTP_CODE="000"
fi

if (( 10#$HTTP_CODE >= 200 && 10#$HTTP_CODE < 400 )); then
    STATUS="OK"
    COLOR="#7EC699"
    STATE="ok"
else
    STATUS="ERR"
    COLOR="#D16969"
    STATE="err"
fi

case "$MODE" in
    --waybar)
        printf '{"text":"󰅟 %s","tooltip":"%s → HTTP %s","class":"%s"}\n' \
            "$STATUS" "$TARGET_URL" "$HTTP_CODE" "$STATE"
        ;;
    --plain)
        printf "cloudflared %s (%s) ●\n" "$STATUS" "$HTTP_CODE"
        ;;
    *)
        printf '{"status":"%s","code":%d,"color":"%s","state":"%s"}\n' \
            "$STATUS" "$((10#$HTTP_CODE))" "$COLOR" "$STATE"
        ;;
esac
