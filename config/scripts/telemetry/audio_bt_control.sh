#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — PipeWire Audio (Speaker/Mic) & Bluetooth Control Helper
# Usage:
#   audio_bt_control.sh status
#   audio_bt_control.sh set-sink-vol <0..150>
#   audio_bt_control.sh toggle-sink-mute
#   audio_bt_control.sh set-sink <sink-name>
#   audio_bt_control.sh set-source-vol <0..150>
#   audio_bt_control.sh toggle-source-mute
#   audio_bt_control.sh set-source <source-name>
#   audio_bt_control.sh bt-power <on|off>
#   audio_bt_control.sh bt-toggle <MAC>
#   audio_bt_control.sh bt-scan

CMD="${1:-status}"

clamp_vol() {
    local v="${1:-0}"
    v="${v%%%}"
    if ! [[ "$v" =~ ^[0-9]+$ ]]; then
        v=0
    fi
    (( v < 0 )) && v=0
    (( v > 150 )) && v=150
    echo "$v"
}

case "$CMD" in
    status)
        /usr/bin/python3 - <<'PY'
import json, re, subprocess

def run(args, timeout=3):
    try:
        return subprocess.check_output(args, text=True, stderr=subprocess.DEVNULL, timeout=timeout)
    except Exception:
        return ""

def clean_desc(desc):
    if not desc:
        return "Audio Device"
    s = desc.strip()
    s = s.replace("GA104 High Definition Audio Controller Digital Stereo (HDMI)", "HDMI")
    s = re.sub(r"\s+Digital Stereo \(HDMI\)", " HDMI", s)
    s = re.sub(r"\s+Analog Stereo$", "", s)
    s = re.sub(r"\s+Series$", "", s)
    s = re.sub(r"\s{2,}", " ", s).strip()
    return s

def first_vol_pct(obj):
    vol = obj.get("volume") or {}
    for v in vol.values():
        vp = str(v.get("value_percent") or "")
        m = re.search(r"(\d+)", vp)
        if m:
            return int(m.group(1))
    return 0

default_sink = run(["pactl", "get-default-sink"]).strip()
default_source = run(["pactl", "get-default-source"]).strip()

sinks = []
sink_vol, sink_mute = 0, False
try:
    for item in json.loads(run(["pactl", "-f", "json", "list", "sinks"]) or "[]"):
        name = item.get("name") or ""
        if not name:
            continue
        is_def = (name == default_sink)
        vol = first_vol_pct(item)
        mute = bool(item.get("mute", False))
        if is_def:
            sink_vol, sink_mute = vol, mute
        sinks.append({
            "name": name,
            "label": clean_desc(item.get("description") or name),
            "active": is_def,
            "vol": vol,
            "mute": mute,
        })
except Exception:
    pass

sources = []
source_vol, source_mute = 0, False
try:
    for item in json.loads(run(["pactl", "-f", "json", "list", "sources"]) or "[]"):
        name = item.get("name") or ""
        if not name or name.endswith(".monitor"):
            continue
        is_def = (name == default_source)
        vol = first_vol_pct(item)
        mute = bool(item.get("mute", False))
        if is_def:
            source_vol, source_mute = vol, mute
        sources.append({
            "name": name,
            "label": clean_desc(item.get("description") or name),
            "active": is_def,
            "vol": vol,
            "mute": mute,
        })
except Exception:
    pass

bt_powered = False
bt_discovering = False
bt_show = run(["bluetoothctl", "show"])
if re.search(r"Powered:\s*yes", bt_show):
    bt_powered = True
if re.search(r"Discovering:\s*yes", bt_show):
    bt_discovering = True

def parse_bt_list(out):
    devs = {}
    for line in out.splitlines():
        m = re.match(r"Device\s+([0-9A-Fa-f:]{17})\s+(.*)$", line.strip())
        if m:
            mac = m.group(1).upper()
            name = m.group(2).strip() or mac
            devs[mac] = name
    return devs

all_devs = parse_bt_list(run(["bluetoothctl", "devices"]))
conn_devs = parse_bt_list(run(["bluetoothctl", "devices", "Connected"]))
pair_devs = parse_bt_list(run(["bluetoothctl", "devices", "Paired"]))
for d in (conn_devs, pair_devs):
    for mac, name in d.items():
        all_devs.setdefault(mac, name)

bt_devices = []
for mac, name in all_devs.items():
    bt_devices.append({
        "mac": mac,
        "name": name,
        "connected": mac in conn_devs,
        "paired": mac in pair_devs,
    })

bt_devices.sort(key=lambda d: (not d["connected"], not d["paired"], d["name"].lower()))

print(json.dumps({
    "sink_vol": sink_vol,
    "sink_mute": sink_mute,
    "default_sink": default_sink,
    "sinks": sinks,
    "source_vol": source_vol,
    "source_mute": source_mute,
    "default_source": default_source,
    "sources": sources,
    "bt_powered": bt_powered,
    "bt_discovering": bt_discovering,
    "bt_devices": bt_devices,
}))
PY
        ;;
    set-sink-vol)
        VOL="$(clamp_vol "${2:-100}")"
        if (( VOL > 0 )); then
            pactl set-sink-mute @DEFAULT_SINK@ 0 >/dev/null 2>&1 || true
        fi
        pactl set-sink-volume @DEFAULT_SINK@ "${VOL}%" >/dev/null 2>&1 || true
        ;;
    toggle-sink-mute)
        pactl set-sink-mute @DEFAULT_SINK@ toggle >/dev/null 2>&1 || true
        ;;
    set-sink)
        TARGET="${2:-}"
        [[ -n "$TARGET" ]] || exit 1
        pactl set-default-sink "$TARGET" >/dev/null 2>&1 || true
        while read -r stream_id _; do
            [[ -n "${stream_id:-}" ]] && pactl move-sink-input "$stream_id" "$TARGET" >/dev/null 2>&1 || true
        done < <(pactl list short sink-inputs 2>/dev/null || true)
        ;;
    set-source-vol)
        VOL="$(clamp_vol "${2:-100}")"
        if (( VOL > 0 )); then
            pactl set-source-mute @DEFAULT_SOURCE@ 0 >/dev/null 2>&1 || true
        fi
        pactl set-source-volume @DEFAULT_SOURCE@ "${VOL}%" >/dev/null 2>&1 || true
        ;;
    toggle-source-mute)
        pactl set-source-mute @DEFAULT_SOURCE@ toggle >/dev/null 2>&1 || true
        ;;
    set-source)
        TARGET="${2:-}"
        [[ -n "$TARGET" ]] || exit 1
        pactl set-default-source "$TARGET" >/dev/null 2>&1 || true
        while read -r stream_id _; do
            [[ -n "${stream_id:-}" ]] && pactl move-source-output "$stream_id" "$TARGET" >/dev/null 2>&1 || true
        done < <(pactl list short source-outputs 2>/dev/null || true)
        ;;
    bt-power)
        STATE="${2:-on}"
        [[ "$STATE" == "on" || "$STATE" == "off" ]] || exit 1
        bluetoothctl power "$STATE" >/dev/null 2>&1 || true
        ;;
    bt-toggle)
        MAC="${2:-}"
        [[ -n "$MAC" ]] || exit 1
        if bluetoothctl info "$MAC" 2>/dev/null | grep -q "Connected: yes"; then
            bluetoothctl disconnect "$MAC" >/dev/null 2>&1 || true
        else
            bluetoothctl connect "$MAC" >/dev/null 2>&1 || true
        fi
        ;;
    bt-scan)
        (bluetoothctl --timeout 8 scan on >/dev/null 2>&1 &)
        ;;
    *)
        echo "Unknown command: $CMD" >&2
        exit 1
        ;;
esac
