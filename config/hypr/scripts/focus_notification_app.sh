#!/usr/bin/env bash
set -euo pipefail

# Focus the Hyprland window belonging to the app that sent a notification.
# Usage: focus_notification_app.sh [--dry-run] <desktopEntry> <appName> <summary>

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN=1
    shift
fi

DESKTOP_ENTRY="${1:-}"
APP_NAME="${2:-}"
SUMMARY="${3:-}"

[[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || exit 0
command -v hyprctl >/dev/null 2>&1 || exit 0

TARGET_ADDR="$(/usr/bin/python3 - "$DESKTOP_ENTRY" "$APP_NAME" "$SUMMARY" <<'PY'
import json, re, subprocess, sys

desktop_raw = (sys.argv[1] if len(sys.argv) > 1 else "").strip().lower()
app_raw = (sys.argv[2] if len(sys.argv) > 2 else "").strip().lower()
summary_raw = (sys.argv[3] if len(sys.argv) > 3 else "").strip().lower()

desktop = re.sub(r"\.desktop$", "", desktop_raw)

# Map common notification app names / desktop entries to (class_regex, title_regex)
ALIASES = [
    (r"vesktop|discord", r"vesktop|discord", None),
    (r"slack", r"slack", None),
    (r"google\s*chrome|chrome|chromium", r"google-chrome|chromium", None),
    (r"vs\s*code|visual\s*studio\s*code|^code$", r"^code$|code-url-handler", None),
    (r"athenian\s*music|youtube\s*music|ytmusic", r"youtube-music|athenian-music|chrome-music\.youtube\.com", None),
    (r"spotify", r"spotify", None),
    (r"nautilus|files", r"nautilus", None),
    (r"kitty|terminal", r"^kitty$", None),
    (r"\bobs\b|obs\s*studio", r"obs", None),
    (r"hubstaff", r"hubstaff", None),
    (r"vram\s*guard|btop", r"^kitty$", r"btop"),
    (r"antigravity", r"antigravity", None),
    (r"\bvlc\b", r"vlc", None),
]

try:
    clients = json.loads(subprocess.check_output(["hyprctl", "clients", "-j"], text=True))
except Exception:
    sys.exit(0)

if not isinstance(clients, list) or not clients:
    sys.exit(0)

combined = f"{desktop} {app_raw}".strip()

best_score = 0
best_addr = ""

for c in clients:
    addr = c.get("address") or ""
    if not addr:
        continue
    cls = (c.get("class") or "").lower()
    icls = (c.get("initialClass") or "").lower()
    title = (c.get("title") or "").lower()

    score = 0

    # 1. Exact desktopEntry match against class / initialClass
    if desktop and (desktop == cls or desktop == icls or cls.endswith("." + desktop)):
        score = max(score, 100)

    # 2. Alias regex match
    for src_pat, cls_pat, title_pat in ALIASES:
        if re.search(src_pat, combined):
            cls_hit = bool(cls_pat and (re.search(cls_pat, cls) or re.search(cls_pat, icls)))
            title_hit = bool(title_pat and re.search(title_pat, title))
            if title_pat and title_hit:
                score = max(score, 90)
            elif cls_hit and not title_pat:
                score = max(score, 80)
            elif cls_hit and title_pat:
                score = max(score, 65)

    # 3. Substring match on class / initialClass
    if desktop and len(desktop) >= 3 and (desktop in cls or desktop in icls):
        score = max(score, 60)
    if app_raw and len(app_raw) >= 3 and (app_raw in cls or app_raw in icls):
        score = max(score, 60)

    # 4. Substring match on window title
    if app_raw and len(app_raw) >= 3 and app_raw in title:
        score = max(score, 40)
    if summary_raw and len(summary_raw) >= 5 and summary_raw in title:
        score = max(score, 30)

    if score > best_score:
        best_score = score
        best_addr = addr

if best_addr and best_score >= 40:
    print(best_addr)
PY
)"

[[ -n "$TARGET_ADDR" ]] || exit 0

if (( DRY_RUN == 1 )); then
    printf "MATCH %s\n" "$TARGET_ADDR"
    exit 0
fi

hyprctl dispatch "hl.dsp.focuswindow({ address = \"$TARGET_ADDR\" })" >/dev/null 2>&1 || \
    hyprctl dispatch focuswindow "address:${TARGET_ADDR}" >/dev/null 2>&1 || true
