#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import os
import re
import subprocess

SKIP_PROCS = {
    "language_server",
    "antigravity",
    "code",
    "chrome",
    "google-chrome",
    "chromium",
    "electron",
    "main",
    "systemd",
    "dbus-daemon",
    "dbus-broker",
}

def fmt_seconds(sec: int) -> str:
    sec = max(0, int(sec))
    d, rem = divmod(sec, 86400)
    h, rem = divmod(rem, 3600)
    m, s = divmod(rem, 60)
    if d > 0:
        return f"{d}d {h}h" if h > 0 else f"{d}d"
    if h > 0:
        return f"{h}h {m}m" if m > 0 else f"{h}h"
    if m > 0:
        return f"{m}m"
    return f"{s}s"

def fmt_docker_status(status: str) -> str:
    s = status.strip()
    m = re.match(r"^Up\s+(.+?)(?:\s*\(.*\))?$", s, re.I)
    if not m:
        return "up"
    body = m.group(1).strip().lower()
    if "less than a second" in body or "a second" in body:
        return "1s"
    if "about a minute" in body:
        return "1m"
    if "about an hour" in body:
        return "1h"
    if "a day" in body:
        return "1d"
    if "a week" in body:
        return "7d"
    m2 = re.match(r"^(\d+)\s+(second|minute|hour|day|week|month|year)s?$", body)
    if m2:
        n = int(m2.group(1))
        unit = m2.group(2)
        return {
            "second": f"{n}s",
            "minute": f"{n}m",
            "hour": f"{n}h",
            "day": f"{n}d",
            "week": f"{n * 7}d",
            "month": f"{n}mo",
            "year": f"{n}y",
        }[unit]
    return body

def proc_uptime(pid: str) -> str:
    try:
        out = subprocess.check_output(
            ["ps", "-o", "etimes=", "-p", pid],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        if out.isdigit():
            return fmt_seconds(int(out))
    except Exception:
        pass
    return "—"

def clean_proc_name(raw_name: str, pid: str) -> str:
    name = raw_name.strip()
    name = re.sub(r"-MainThread$", "", name)
    # Try to enrich generic runtimes from /proc/<pid>/cmdline
    if name in {"node", "python", "python3", "java"} and pid:
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                args = [a.decode("utf-8", "ignore") for a in f.read().split(b"\x00") if a]
            # Pick a meaningful script/jar/package argument if available
            skip_flags = True
            for arg in args[1:]:
                if arg.startswith("-"):
                    if arg in {"-jar", "-cp", "-classpath", "-m"}:
                        skip_flags = False
                    continue
                if name == "java" and not skip_flags:
                    base = os.path.basename(arg)
                    return re.sub(r"\.jar$", "", base) or name
                if any(arg.endswith(ext) for ext in (".js", ".mjs", ".cjs", ".ts", ".py", ".jar")):
                    base = os.path.basename(arg)
                    if base in {"index.js", "main.js", "server.js", "app.js", "main.py", "app.py"}:
                        parent = os.path.basename(os.path.dirname(arg))
                        if parent and parent not in {"dist", "build", "src", "bin"}:
                            return f"{name} ({parent})"
                    return base
                if "/" not in arg and not arg.startswith("-") and len(arg) <= 28:
                    return f"{name} ({arg})"
        except Exception:
            pass
    return name

# 1. Inspect listening TCP sockets first so we know which ports are live (including host-networked ollama)
listening = {}  # port -> (proc_name, pid)
try:
    ss_out = subprocess.check_output(["ss", "-tlpnH"], stderr=subprocess.DEVNULL, text=True)
except Exception:
    ss_out = ""

for line in ss_out.splitlines():
    parts = line.split()
    if len(parts) < 4:
        continue
    local = parts[3]
    if ":" not in local:
        continue
    port_str = local.rsplit(":", 1)[-1]
    if not port_str.isdigit():
        continue
    port = int(port_str)
    if port in listening:
        continue
    proc_name, pid = "", ""
    m = re.search(r'users:\(\("([^"]+)",pid=(\d+)', line)
    if m:
        proc_name, pid = m.group(1), m.group(2)
    listening[port] = (proc_name, pid)

services = []
used_ports = set()

# 2. Parse running Docker containers
try:
    dock_out = subprocess.check_output(
        ["docker", "ps", "--format", "{{.Names}}|{{.Status}}|{{.Ports}}"],
        stderr=subprocess.DEVNULL,
        text=True,
    )
except Exception:
    dock_out = ""

for line in dock_out.splitlines():
    if not line.strip():
        continue
    parts = line.split("|", 2)
    if len(parts) < 3:
        continue
    cname, status, ports_str = parts[0].strip(), parts[1].strip(), parts[2].strip()
    uptime = fmt_docker_status(status)
    found_ports = sorted({int(p) for p in re.findall(r":(\d+)->", ports_str)})
    if not found_ports and "ollama" in cname.lower() and 11434 in listening:
        found_ports = [11434]
    if found_ports:
        for p in found_ports:
            used_ports.add(p)
            services.append({"uptime": uptime, "name": cname, "port": p})

# 3. Append non-Docker listening localhost services (skipping ephemeral & IDE internals)
for port in sorted(listening.keys()):
    if port in used_ports:
        continue
    if port >= 32768:
        continue
    raw_name, pid = listening[port]
    base_lower = re.sub(r"-MainThread$", "", raw_name).lower()
    if base_lower in SKIP_PROCS:
        continue
    if not raw_name:
        if port == 11434:
            services.append({"uptime": "—", "name": "ollama", "port": port})
        continue
    display_name = clean_proc_name(raw_name, pid)
    uptime = proc_uptime(pid) if pid else "—"
    services.append({"uptime": uptime, "name": display_name, "port": port})

services.sort(key=lambda item: (item["port"], item["name"].lower()))
print(json.dumps({"services": services}))
PY
