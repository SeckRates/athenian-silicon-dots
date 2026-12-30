#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Docker Lab Health Probe
# Monitors expected stack: ollama, open-webui, comfyui, n8n, searxng, chromadb, frigate

MODE="${1:-json}"
EXPECTED=("ollama" "open-webui" "comfyui" "n8n" "searxng" "chromadb" "frigate")
EXP_COUNT="${#EXPECTED[@]}"
RUNNING_MATCHED=0
TOTAL_RUNNING=0
STATE="err"
DAEMON_OK=0

if command -v docker >/dev/null 2>&1; then
    if names="$(timeout 2 docker ps --format '{{.Names}}' 2>/dev/null)"; then
        DAEMON_OK=1
        lower_names="$(printf '%s\n' "$names" | tr '[:upper:]' '[:lower:]')"
        if [[ -n "$lower_names" ]]; then
            TOTAL_RUNNING="$(printf '%s\n' "$lower_names" | grep -c . || true)"
        else
            TOTAL_RUNNING=0
        fi
        for svc in "${EXPECTED[@]}"; do
            if printf '%s\n' "$lower_names" | grep -Fq "$svc"; then
                RUNNING_MATCHED=$((RUNNING_MATCHED + 1))
            fi
        done
    fi
fi

if (( DAEMON_OK == 0 )); then
    STATE="err"
    LABEL="OFF"
elif (( RUNNING_MATCHED == EXP_COUNT )); then
    STATE="ok"
    LABEL="${RUNNING_MATCHED}/${EXP_COUNT}"
elif (( TOTAL_RUNNING > 0 && RUNNING_MATCHED >= 5 )); then
    STATE="ok"
    LABEL="${RUNNING_MATCHED}/${EXP_COUNT}"
elif (( TOTAL_RUNNING > 0 )); then
    STATE="warn"
    LABEL="${RUNNING_MATCHED}/${EXP_COUNT}"
else
    STATE="err"
    LABEL="0/${EXP_COUNT}"
fi

case "$MODE" in
    --waybar)
        printf '{"text":" %s","tooltip":"Docker Lab Stack: %s expected (%s total running)","class":"%s"}\n' \
            "$LABEL" "${RUNNING_MATCHED}/${EXP_COUNT}" "$TOTAL_RUNNING" "$STATE"
        ;;
    --plain)
        if (( DAEMON_OK == 0 )); then
            printf "docker offline\n"
        else
            printf "%d docker (%d/%d lab) • ollama\n" "$TOTAL_RUNNING" "$RUNNING_MATCHED" "$EXP_COUNT"
        fi
        ;;
    *)
        printf '{"running":%d,"expected":%d,"total":%d,"daemon":%s,"label":"%s","state":"%s"}\n' \
            "$RUNNING_MATCHED" "$EXP_COUNT" "$TOTAL_RUNNING" \
            "$( ((DAEMON_OK == 1)) && echo true || echo false )" "$LABEL" "$STATE"
        ;;
esac
