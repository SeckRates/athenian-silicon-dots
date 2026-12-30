#!/usr/bin/python3
"""Athenian Silicon — Standalone MPV Music Player Backend & MPRIS2 Service.

Uses /usr/bin/python3 (system PySide6 + PyGObject/Gio).
Drives a headless mpv JSON IPC daemon, yt-dlp playlist/search resolver,
LRCLIB + YouTube captions time-synced lyrics fetcher, and live Dark/Light theme sync.
"""

from __future__ import annotations

import json
import os
import random
import re
import signal
import subprocess
import sys
import tempfile
import threading
import time
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

from PySide6.QtCore import (
    Property,
    QAbstractListModel,
    QFileSystemWatcher,
    QModelIndex,
    QObject,
    Qt,
    QTimer,
    QUrl,
    Signal,
    Slot,
)
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtNetwork import QLocalServer, QLocalSocket
from PySide6.QtQml import QQmlApplicationEngine

DEFAULT_PLAYLIST_URL = "https://music.youtube.com/playlist?list=PLfUxJtuBlb0o"
CONFIG_DIR = Path.home() / ".config" / "athenian" / "mpv-music"
STATE_FILE = CONFIG_DIR / "state.json"
THEME_MODE_FILE = Path.home() / ".config" / "athenian" / "theme_mode"
ASSETS_DIR = Path.home() / ".config" / "athenian" / "assets"
LYRICS_CACHE_DIR = Path.home() / ".cache" / "athenian-music" / "lyrics"
TOGGLE_THEME_SCRIPT = Path.home() / ".config" / "hypr" / "scripts" / "toggle_theme.sh"

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/tmp/athenian-{os.getuid()}")
UI_SOCK_PATH = RUNTIME_DIR / "athenian-music-ui.sock"
MPV_SOCK_PATH = RUNTIME_DIR / "athenian-mpv.sock"

TITLE_NOISE_RE = re.compile(
    r"\s*[\(\[]\s*(?:"
    r"official\s+(?:music\s+)?video|official\s+audio|official\s+visualizer|"
    r"official\s+lyric(?:s)?\s+video|music\s+video|lyric(?:s)?\s+video|"
    r"lyrics?|visualizer|audio|hd|hq|4k|8k|remastered(?:\s+\d{4})?|"
    r"mv|m/v|explicit|clean"
    r")\s*[\)\]]\s*",
    re.IGNORECASE,
)
LRC_TAG_RE = re.compile(r"\[(\d+):(\d+(?:\.\d+)?)\]")
INLINE_TIME_RE = re.compile(r"<\d+:\d+(?:\.\d+)?>")
META_TAG_RE = re.compile(r"^\[[a-zA-Z]{2,}:.*\]$")
SPLIT_ARTIST_RE = re.compile(r"\s*(?:,|&|\bfeat\.?|\bft\.?|\bx\b|\bwith\b)\s*", re.IGNORECASE)


def fmt_time(seconds: float | int | None) -> str:
    if seconds is None or seconds < 0:
        return "0:00"
    total = int(seconds)
    h, rem = divmod(total, 3600)
    m, s = divmod(rem, 60)
    if h > 0:
        return f"{h}:{m:02d}:{s:02d}"
    return f"{m}:{s:02d}"


def normalize_media_target(raw: str) -> tuple[str, bool]:
    """Return (yt_dlp_target, is_url)."""
    text = raw.strip()
    if not text:
        return DEFAULT_PLAYLIST_URL.replace("music.youtube.com", "www.youtube.com"), True
    if text.startswith("http://") or text.startswith("https://"):
        norm = re.sub(
            r"^https?://music\.youtube\.com/",
            "https://www.youtube.com/",
            text,
            flags=re.IGNORECASE,
        )
        return norm, True
    if "list=" in text and " " not in text:
        m = re.search(r"list=([A-Za-z0-9_-]+)", text)
        if m:
            return f"https://www.youtube.com/playlist?list={m.group(1)}", True
    return f"ytsearch20:{text}", False


def clean_track_meta(entry: dict[str, Any]) -> dict[str, Any] | None:
    vid = entry.get("id") or ""
    if not vid:
        url = entry.get("url") or ""
        m = re.search(r"(?:v=|youtu\.be/)([A-Za-z0-9_-]{11})", url)
        if m:
            vid = m.group(1)
    if not vid:
        return None

    raw_title = (entry.get("title") or "Untitled").strip()
    if raw_title in ("[Deleted video]", "[Private video]"):
        return None

    channel = (entry.get("channel") or entry.get("uploader") or entry.get("artist") or "").strip()
    channel = re.sub(r"\s*-\s*Topic$", "", channel, flags=re.IGNORECASE).strip()

    cleaned = TITLE_NOISE_RE.sub(" ", raw_title)
    cleaned = re.sub(r"\s{2,}", " ", cleaned).strip(" -–—")
    if not cleaned:
        cleaned = raw_title

    artist = channel or "YouTube Music"
    track_title = cleaned

    if " - " in cleaned:
        left, right = cleaned.split(" - ", 1)
        left, right = left.strip(), right.strip()
        if left and right and len(left) <= 48:
            artist = left
            track_title = right

    dur = int(entry.get("duration") or 0)
    return {
        "videoId": vid,
        "title": track_title,
        "rawTitle": raw_title,
        "artist": artist,
        "duration": dur,
        "durationText": fmt_time(dur) if dur > 0 else "--:--",
        "thumbMax": f"https://i.ytimg.com/vi/{vid}/maxresdefault.jpg",
        "thumbFallback": f"https://i.ytimg.com/vi/{vid}/mqdefault.jpg",
        "url": f"https://www.youtube.com/watch?v={vid}",
    }


def primary_artist_name(artist: str) -> str:
    parts = SPLIT_ARTIST_RE.split(artist, maxsplit=1)
    return (parts[0] if parts else artist).strip()


def parse_lrc(lrc_text: str) -> list[dict[str, Any]]:
    lines: list[dict[str, Any]] = []
    for raw_line in lrc_text.splitlines():
        line = raw_line.strip()
        if not line or META_TAG_RE.match(line):
            continue
        matches = list(LRC_TAG_RE.finditer(line))
        if not matches:
            continue
        lyric_text = line[matches[-1].end():].strip()
        lyric_text = INLINE_TIME_RE.sub("", lyric_text)
        lyric_text = re.sub(r"\s{2,}", " ", lyric_text).strip()
        if not lyric_text:
            lyric_text = "♪"
        for m in matches:
            mins = int(m.group(1))
            secs = float(m.group(2))
            lines.append({"time": mins * 60.0 + secs, "text": lyric_text})
    lines.sort(key=lambda item: item["time"])
    return lines


def parse_plain_lyrics(text: str) -> list[dict[str, Any]]:
    out = []
    for raw_line in text.splitlines():
        line = raw_line.strip()
        out.append({"time": -1.0, "text": line if line else " "})
    # Trim trailing blank lines
    while out and out[-1]["text"] == " ":
        out.pop()
    return out


def fetch_json_url(url: str, timeout: float = 6.0) -> Any:
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "AthenianSiliconMPV/1.0 (+https://github.com/SeckRates)"},
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8", errors="replace"))


def query_lrclib(params: dict[str, str]) -> list[dict[str, Any]]:
    qs = urllib.parse.urlencode(params)
    url = f"https://lrclib.net/api/search?{qs}"
    try:
        data = fetch_json_url(url, timeout=6.0)
        return data if isinstance(data, list) else []
    except Exception:
        return []


def score_lrclib_candidate(cand: dict[str, Any], target_dur: float) -> float:
    has_synced = bool((cand.get("syncedLyrics") or "").strip())
    has_plain = bool((cand.get("plainLyrics") or "").strip())
    if not has_synced and not has_plain:
        return -1e9
    score = 100.0 if has_synced else 40.0
    cand_dur = cand.get("duration")
    if cand_dur is not None and target_dur > 0:
        diff = abs(float(cand_dur) - float(target_dur))
        if diff <= 3.0:
            score += 40.0
        elif diff <= 10.0:
            score += 25.0
        elif diff <= 25.0:
            score += 10.0
        else:
            score -= min(diff * 0.5, 40.0)
    return score


def fetch_youtube_captions(video_id: str) -> list[dict[str, Any]]:
    url = f"https://www.youtube.com/watch?v={video_id}"
    try:
        with tempfile.TemporaryDirectory(prefix="athenian-subs-") as tmpdir:
            cmd = [
                "yt-dlp",
                "--skip-download",
                "--no-warnings",
                "--write-subs",
                "--write-auto-subs",
                "--sub-langs",
                "en.*,en",
                "--sub-format",
                "json3",
                "-o",
                os.path.join(tmpdir, "%(id)s.%(ext)s"),
                url,
            ]
            subprocess.run(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=10,
                check=False,
            )
            sub_files = sorted(Path(tmpdir).glob("*.json3"))
            if not sub_files:
                return []
            # Prefer non-auto subtitles when available (shorter name)
            sub_files.sort(key=lambda p: ("orig" in p.name, len(p.name)))
            payload = json.loads(sub_files[0].read_text(encoding="utf-8", errors="replace"))
            lines: list[dict[str, Any]] = []
            last_text = ""
            for ev in payload.get("events", []):
                segs = ev.get("segs") or []
                txt = "".join(s.get("utf8", "") for s in segs).replace("\n", " ")
                txt = re.sub(r"\s{2,}", " ", txt).strip()
                if not txt or txt == last_text:
                    continue
                t_sec = float(ev.get("tStartMs", 0)) / 1000.0
                lines.append({"time": t_sec, "text": txt})
                last_text = txt
            return lines
    except Exception:
        return []


class PlaylistModel(QAbstractListModel):
    VideoIdRole = Qt.UserRole + 1
    TitleRole = Qt.UserRole + 2
    ArtistRole = Qt.UserRole + 3
    DurationRole = Qt.UserRole + 4
    DurationTextRole = Qt.UserRole + 5
    ThumbMaxRole = Qt.UserRole + 6
    ThumbFallbackRole = Qt.UserRole + 7
    TrackIndexRole = Qt.UserRole + 8

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._all_tracks: list[dict[str, Any]] = []
        self._visible_indices: list[int] = []
        self._filter_text: str = ""

    def roleNames(self) -> dict[int, bytes]:
        return {
            self.VideoIdRole: b"videoId",
            self.TitleRole: b"title",
            self.ArtistRole: b"artist",
            self.DurationRole: b"duration",
            self.DurationTextRole: b"durationText",
            self.ThumbMaxRole: b"thumbMax",
            self.ThumbFallbackRole: b"thumbFallback",
            self.TrackIndexRole: b"trackIndex",
        }

    def rowCount(self, parent: QModelIndex = QModelIndex()) -> int:
        if parent.isValid():
            return 0
        return len(self._visible_indices)

    def data(self, index: QModelIndex, role: int = Qt.DisplayRole) -> Any:
        if not index.isValid() or not (0 <= index.row() < len(self._visible_indices)):
            return None
        true_idx = self._visible_indices[index.row()]
        track = self._all_tracks[true_idx]
        if role == self.VideoIdRole:
            return track["videoId"]
        if role == self.TitleRole:
            return track["title"]
        if role == self.ArtistRole:
            return track["artist"]
        if role == self.DurationRole:
            return track["duration"]
        if role == self.DurationTextRole:
            return track["durationText"]
        if role == self.ThumbMaxRole:
            return track["thumbMax"]
        if role == self.ThumbFallbackRole:
            return track["thumbFallback"]
        if role == self.TrackIndexRole:
            return true_idx
        return None

    def set_tracks(self, tracks: list[dict[str, Any]]) -> None:
        self.beginResetModel()
        self._all_tracks = list(tracks)
        self._rebuild_filter()
        self.endResetModel()

    def set_filter(self, text: str) -> None:
        if text == self._filter_text:
            return
        self.beginResetModel()
        self._filter_text = text
        self._rebuild_filter()
        self.endResetModel()

    def _rebuild_filter(self) -> None:
        q = self._filter_text.strip().lower()
        if not q:
            self._visible_indices = list(range(len(self._all_tracks)))
            return
        self._visible_indices = [
            i
            for i, t in enumerate(self._all_tracks)
            if q in t["title"].lower() or q in t["artist"].lower() or q in t["rawTitle"].lower()
        ]


class LyricsModel(QAbstractListModel):
    LineTimeRole = Qt.UserRole + 1
    LineTextRole = Qt.UserRole + 2
    LineIndexRole = Qt.UserRole + 3

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._lines: list[dict[str, Any]] = []

    def roleNames(self) -> dict[int, bytes]:
        return {
            self.LineTimeRole: b"lineTime",
            self.LineTextRole: b"lineText",
            self.LineIndexRole: b"lineIndex",
        }

    def rowCount(self, parent: QModelIndex = QModelIndex()) -> int:
        if parent.isValid():
            return 0
        return len(self._lines)

    def data(self, index: QModelIndex, role: int = Qt.DisplayRole) -> Any:
        if not index.isValid() or not (0 <= index.row() < len(self._lines)):
            return None
        row = index.row()
        item = self._lines[row]
        if role == self.LineTimeRole:
            return float(item["time"])
        if role == self.LineTextRole:
            return item["text"]
        if role == self.LineIndexRole:
            return row
        return None

    def set_lines(self, lines: list[dict[str, Any]]) -> None:
        self.beginResetModel()
        self._lines = list(lines)
        self.endResetModel()

    def get_time(self, index: int) -> float:
        if 0 <= index < len(self._lines):
            return float(self._lines[index]["time"])
        return -1.0


class MprisService:
    """Lightweight MPRIS2 D-Bus interface powered by GLib/Gio (pumped by Qt6)."""

    INTROSPECTION_XML = """
    <node>
      <interface name="org.mpris.MediaPlayer2">
        <method name="Raise"/>
        <method name="Quit"/>
        <property name="CanQuit" type="b" access="read"/>
        <property name="CanRaise" type="b" access="read"/>
        <property name="HasTrackList" type="b" access="read"/>
        <property name="Identity" type="s" access="read"/>
        <property name="DesktopEntry" type="s" access="read"/>
        <property name="SupportedUriSchemes" type="as" access="read"/>
        <property name="SupportedMimeTypes" type="as" access="read"/>
      </interface>
      <interface name="org.mpris.MediaPlayer2.Player">
        <method name="Next"/>
        <method name="Previous"/>
        <method name="Pause"/>
        <method name="PlayPause"/>
        <method name="Stop"/>
        <method name="Play"/>
        <method name="Seek"><arg direction="in" name="Offset" type="x"/></method>
        <method name="SetPosition">
          <arg direction="in" name="TrackId" type="o"/>
          <arg direction="in" name="Position" type="x"/>
        </method>
        <property name="PlaybackStatus" type="s" access="read"/>
        <property name="Volume" type="d" access="readwrite"/>
        <property name="Metadata" type="a{sv}" access="read"/>
        <property name="Position" type="x" access="read"/>
        <property name="CanGoNext" type="b" access="read"/>
        <property name="CanGoPrevious" type="b" access="read"/>
        <property name="CanPlay" type="b" access="read"/>
        <property name="CanPause" type="b" access="read"/>
        <property name="CanSeek" type="b" access="read"/>
        <property name="CanControl" type="b" access="read"/>
      </interface>
    </node>
    """

    def __init__(self, backend: "AthenianMusicBackend") -> None:
        self._backend = backend
        self._conn = None
        self._owner_id = 0
        self._reg_ids: list[int] = []
        self._GLib = None
        self._Gio = None
        try:
            from gi.repository import Gio, GLib

            self._Gio = Gio
            self._GLib = GLib
            self._node_info = Gio.DBusNodeInfo.new_for_xml(self.INTROSPECTION_XML)
            self._conn = Gio.bus_get_sync(Gio.BusType.SESSION, None)
            for iface_name in ("org.mpris.MediaPlayer2", "org.mpris.MediaPlayer2.Player"):
                iface_info = self._node_info.lookup_interface(iface_name)
                reg_id = self._conn.register_object(
                    "/org/mpris/MediaPlayer2",
                    iface_info,
                    self._on_method_call,
                    self._on_get_property,
                    self._on_set_property,
                )
                self._reg_ids.append(reg_id)
            self._owner_id = Gio.bus_own_name_on_connection(
                self._conn,
                "org.mpris.MediaPlayer2.athenian_music",
                Gio.BusNameOwnerFlags.NONE,
                None,
                None,
            )
        except Exception:
            self._conn = None

    def _build_metadata(self) -> Any:
        GLib = self._GLib
        b = self._backend
        track_id = f"/org/mpris/MediaPlayer2/Track/{max(b._current_index, 0)}"
        vid = b.currentVideoId or "idle"
        length_us = int(max(b.duration, 0.0) * 1_000_000)
        return GLib.Variant(
            "a{sv}",
            {
                "mpris:trackid": GLib.Variant("o", track_id),
                "xesam:title": GLib.Variant("s", b.currentTitle or "Athenian Music"),
                "xesam:artist": GLib.Variant("as", [b.currentArtist or "YouTube Music"]),
                "mpris:artUrl": GLib.Variant("s", b.currentThumbFallback or ""),
                "mpris:length": GLib.Variant("x", length_us),
                "xesam:url": GLib.Variant("s", b.currentUrl or f"https://www.youtube.com/watch?v={vid}"),
            },
        )

    def _playback_status(self) -> str:
        if not self._backend.currentVideoId:
            return "Stopped"
        return "Playing" if self._backend.playing else "Paused"

    def _on_method_call(self, _conn, _sender, _obj_path, iface, method, params, invocation) -> None:
        b = self._backend
        try:
            if iface == "org.mpris.MediaPlayer2":
                if method == "Raise":
                    b.raiseWindowRequested.emit()
                elif method == "Quit":
                    QGuiApplication.quit()
            elif iface == "org.mpris.MediaPlayer2.Player":
                if method == "PlayPause":
                    b.togglePlayPause()
                elif method == "Play":
                    b.setPlaying(True)
                elif method == "Pause":
                    b.setPlaying(False)
                elif method == "Stop":
                    b.stopPlayback()
                elif method == "Next":
                    b.nextTrack()
                elif method == "Previous":
                    b.prevTrack()
                elif method == "Seek":
                    offset_us = params.unpack()[0]
                    b.seekTo(max(0.0, b.position + offset_us / 1_000_000.0))
                elif method == "SetPosition":
                    pos_us = params.unpack()[1]
                    b.seekTo(max(0.0, pos_us / 1_000_000.0))
            invocation.return_value(None)
        except Exception:
            invocation.return_value(None)

    def _on_get_property(self, _conn, _sender, _obj_path, iface, prop_name):
        GLib = self._GLib
        b = self._backend
        if iface == "org.mpris.MediaPlayer2":
            mapping = {
                "CanQuit": GLib.Variant("b", True),
                "CanRaise": GLib.Variant("b", True),
                "HasTrackList": GLib.Variant("b", False),
                "Identity": GLib.Variant("s", "Athenian Music"),
                "DesktopEntry": GLib.Variant("s", "youtube-music"),
                "SupportedUriSchemes": GLib.Variant("as", ["https", "http"]),
                "SupportedMimeTypes": GLib.Variant("as", ["audio/mpeg", "audio/webm", "audio/mp4"]),
            }
            return mapping.get(prop_name)
        if iface == "org.mpris.MediaPlayer2.Player":
            if prop_name == "PlaybackStatus":
                return GLib.Variant("s", self._playback_status())
            if prop_name == "Volume":
                return GLib.Variant("d", max(0.0, min(b.volume / 100.0, 1.3)))
            if prop_name == "Metadata":
                return self._build_metadata()
            if prop_name == "Position":
                return GLib.Variant("x", int(max(b.position, 0.0) * 1_000_000))
            if prop_name in ("CanGoNext", "CanGoPrevious", "CanPlay", "CanPause", "CanSeek", "CanControl"):
                return GLib.Variant("b", True)
        return None

    def _on_set_property(self, _conn, _sender, _obj_path, iface, prop_name, value) -> bool:
        if iface == "org.mpris.MediaPlayer2.Player" and prop_name == "Volume":
            self._backend.setVolume(int(round(value.unpack() * 100)))
            return True
        return False

    def emit_changed(self, playback: bool = True, metadata: bool = True, volume: bool = False) -> None:
        if not self._conn or not self._GLib:
            return
        GLib = self._GLib
        changed: dict[str, Any] = {}
        if playback:
            changed["PlaybackStatus"] = GLib.Variant("s", self._playback_status())
        if metadata:
            changed["Metadata"] = self._build_metadata()
        if volume:
            changed["Volume"] = GLib.Variant("d", max(0.0, min(self._backend.volume / 100.0, 1.3)))
        if not changed:
            return
        try:
            self._conn.emit_signal(
                None,
                "/org/mpris/MediaPlayer2",
                "org.freedesktop.DBus.Properties",
                "PropertiesChanged",
                GLib.Variant(
                    "(sa{sv}as)",
                    ("org.mpris.MediaPlayer2.Player", changed, []),
                ),
            )
        except Exception:
            pass

    def close(self) -> None:
        if not self._conn:
            return
        try:
            for reg_id in self._reg_ids:
                self._conn.unregister_object(reg_id)
            self._reg_ids.clear()
            if self._owner_id:
                self._Gio.bus_unown_name(self._owner_id)
                self._owner_id = 0
        except Exception:
            pass


class AthenianMusicBackend(QObject):
    # Signals for worker threads -> Qt main thread
    _playlistLoaded = Signal(object, str)
    _lyricsLoaded = Signal(str, object, str, bool)

    # UI signals
    raiseWindowRequested = Signal()
    themeChanged = Signal()
    playbackChanged = Signal()
    positionChanged = Signal()
    durationChanged = Signal()
    volumeChanged = Signal()
    trackChanged = Signal()
    nextTrackChanged = Signal()
    playlistMetaChanged = Signal()
    lyricsChanged = Signal()
    lyricIndexChanged = Signal()
    modesChanged = Signal()
    statusMessageChanged = Signal()
    filterChanged = Signal()

    def __init__(self, app: QGuiApplication, initial_url: str = "", self_test: bool = False) -> None:
        super().__init__()
        self._app = app
        self._self_test = self_test
        self._initial_url = initial_url

        CONFIG_DIR.mkdir(parents=True, exist_ok=True)
        LYRICS_CACHE_DIR.mkdir(parents=True, exist_ok=True)
        RUNTIME_DIR.mkdir(parents=True, exist_ok=True)

        self._state = self._load_state()
        self._is_light: bool = self._read_theme_mode()
        self._theme_mtime: float = self._read_theme_mtime()

        self._playlist_model = PlaylistModel(self)
        self._lyrics_model = LyricsModel(self)

        self._tracks: list[dict[str, Any]] = []
        self._play_order: list[int] = []
        self._order_pos: int = -1
        self._current_index: int = -1
        self._playlist_title: str = "Hype"
        self._playlist_loading: bool = False
        self._playlist_filter: str = ""

        self._playing: bool = False
        self._buffering: bool = False
        self._paused: bool = True
        self._position: float = 0.0
        self._duration: float = 0.0
        self._volume: int = int(self._state.get("volume", 85))
        self._muted: bool = False
        self._shuffle: bool = bool(self._state.get("shuffle", False))
        self._repeat_mode: str = str(self._state.get("repeat_mode", "all"))
        if self._repeat_mode not in ("off", "all", "one"):
            self._repeat_mode = "all"

        self._lyrics_status: str = "IDLE"
        self._lyrics_synced: bool = False
        self._current_lyric_index: int = -1
        self._status_message: str = ""

        # Race guard when replacing streams in mpv
        self._load_id: int = 0
        self._pending_load: bool = False
        self._active_lyrics_vid: str = ""
        self._has_auto_started: bool = False
        self._auto_advance_timer = QTimer(self)
        self._auto_advance_timer.setSingleShot(True)
        self._auto_advance_timer.timeout.connect(self._on_delayed_error_advance)
        self._error_load_id: int = -1

        # mpv subprocess + IPC socket
        self._mpv_proc: subprocess.Popen | None = None
        self._mpv_sock = QLocalSocket(self)
        self._mpv_sock.connected.connect(self._on_mpv_connected)
        self._mpv_sock.readyRead.connect(self._on_mpv_ready_read)
        self._mpv_buf = b""
        self._mpv_connected: bool = False
        self._mpv_connect_tries: int = 0
        self._mpv_connect_timer = QTimer(self)
        self._mpv_connect_timer.setInterval(80)
        self._mpv_connect_timer.timeout.connect(self._try_connect_mpv)
        self._mpv_req_id: int = 1
        self._mpv_init_cmds: list[list[Any]] = []
        self._self_test_ipc_ok: bool = False

        # Signals from background threads
        self._playlistLoaded.connect(self._on_playlist_loaded)
        self._lyricsLoaded.connect(self._on_lyrics_loaded)

        # Theme watcher + mtime fallback (handles atomic rename/replace)
        self._theme_watcher = QFileSystemWatcher(self)
        if THEME_MODE_FILE.parent.exists():
            self._theme_watcher.addPath(str(THEME_MODE_FILE.parent))
        if THEME_MODE_FILE.exists():
            self._theme_watcher.addPath(str(THEME_MODE_FILE))
        self._theme_watcher.fileChanged.connect(lambda _p: self._sync_theme())
        self._theme_watcher.directoryChanged.connect(lambda _p: self._sync_theme())
        self._theme_timer = QTimer(self)
        self._theme_timer.setInterval(1000)
        self._theme_timer.timeout.connect(self._sync_theme)
        self._theme_timer.start()

        self._update_window_icon()

        # MPRIS2 (skip during headless self-test to avoid touching session bus)
        self._mpris = None if self_test else MprisService(self)

        # Start mpv engine
        self._start_mpv()

        # Load playlist asynchronously (skip network call during --self-test)
        if not self_test:
            target = initial_url.strip() or str(self._state.get("last_playlist") or DEFAULT_PLAYLIST_URL)
            QTimer.singleShot(200, lambda: self.loadQueryOrUrl(target))

    # ── State & Theme Persistence ────────────────────────────────────────────
    def _load_state(self) -> dict[str, Any]:
        default = {
            "default_playlist": DEFAULT_PLAYLIST_URL,
            "last_playlist": DEFAULT_PLAYLIST_URL,
            "volume": 85,
            "shuffle": False,
            "repeat_mode": "all",
        }
        try:
            if STATE_FILE.exists():
                data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    default.update(data)
        except Exception:
            pass
        return default

    def _save_state(self) -> None:
        try:
            CONFIG_DIR.mkdir(parents=True, exist_ok=True)
            self._state["volume"] = self._volume
            self._state["shuffle"] = self._shuffle
            self._state["repeat_mode"] = self._repeat_mode
            STATE_FILE.write_text(json.dumps(self._state, indent=2) + "\n", encoding="utf-8")
        except Exception:
            pass

    def _read_theme_mode(self) -> bool:
        try:
            if THEME_MODE_FILE.exists():
                return THEME_MODE_FILE.read_text(encoding="utf-8").strip() == "light"
        except Exception:
            pass
        return False

    def _read_theme_mtime(self) -> float:
        try:
            return THEME_MODE_FILE.stat().st_mtime if THEME_MODE_FILE.exists() else 0.0
        except Exception:
            return 0.0

    def _update_window_icon(self) -> None:
        icon_path = ASSETS_DIR / ("icons-light" if self._is_light else "icons") / "ytmusic.png"
        if icon_path.exists():
            self._app.setWindowIcon(QIcon(str(icon_path)))

    def _sync_theme(self) -> None:
        mtime = self._read_theme_mtime()
        light = self._read_theme_mode()
        if THEME_MODE_FILE.exists() and str(THEME_MODE_FILE) not in self._theme_watcher.files():
            self._theme_watcher.addPath(str(THEME_MODE_FILE))
        if mtime != self._theme_mtime or light != self._is_light:
            self._theme_mtime = mtime
            if light != self._is_light:
                self._is_light = light
                self._update_window_icon()
                self.themeChanged.emit()

    # ── mpv IPC Lifecycle ────────────────────────────────────────────────────
    def _start_mpv(self) -> None:
        try:
            if MPV_SOCK_PATH.exists():
                MPV_SOCK_PATH.unlink()
        except Exception:
            pass

        cmd = [
            "mpv",
            "--no-video",
            "--idle=yes",
            "--no-terminal",
            "--no-config",
            f"--input-ipc-server={MPV_SOCK_PATH}",
            "--ytdl-format=bestaudio/best",
            "--audio-client-name=Athenian Music",
            "--cache=yes",
            "--demuxer-max-bytes=64MiB",
            f"--volume={self._volume}",
        ]
        if self._self_test:
            cmd.append("--ao=null")
        try:
            self._mpv_proc = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            self._mpv_connect_tries = 0
            self._mpv_connect_timer.start()
        except FileNotFoundError:
            self._set_status("mpv binary not found in PATH")

    def _try_connect_mpv(self) -> None:
        if self._mpv_connected:
            self._mpv_connect_timer.stop()
            return
        self._mpv_connect_tries += 1
        if self._mpv_connect_tries > 50:
            self._mpv_connect_timer.stop()
            self._set_status("Failed to connect to mpv IPC")
            return
        if MPV_SOCK_PATH.exists():
            self._mpv_sock.connectToServer(str(MPV_SOCK_PATH))

    def _on_mpv_connected(self) -> None:
        self._mpv_connected = True
        self._mpv_connect_timer.stop()
        # Observe runtime properties
        for obs_id, prop in enumerate(
            ("time-pos", "duration", "pause", "core-idle", "eof-reached", "volume", "mute"),
            start=1,
        ):
            self._mpv_send(["observe_property", obs_id, prop])
        # Ask version for self-test handshake confirmation
        self._mpv_send(["get_property", "mpv-version"], req_id=99999)
        for queued in self._mpv_init_cmds:
            self._mpv_send(queued)
        self._mpv_init_cmds.clear()

    def _mpv_send(self, command: list[Any], req_id: int | None = None) -> None:
        if not self._mpv_connected:
            self._mpv_init_cmds.append(command)
            return
        if req_id is None:
            self._mpv_req_id += 1
            req_id = self._mpv_req_id
        payload = (json.dumps({"command": command, "request_id": req_id}) + "\n").encode("utf-8")
        self._mpv_sock.write(payload)
        self._mpv_sock.flush()

    def _on_mpv_ready_read(self) -> None:
        self._mpv_buf += bytes(self._mpv_sock.readAll().data())
        while b"\n" in self._mpv_buf:
            raw, self._mpv_buf = self._mpv_buf.split(b"\n", 1)
            if not raw.strip():
                continue
            try:
                msg = json.loads(raw.decode("utf-8", errors="replace"))
            except Exception:
                continue
            self._handle_mpv_msg(msg)

    def _handle_mpv_msg(self, msg: dict[str, Any]) -> None:
        if msg.get("request_id") == 99999 and msg.get("error") == "success":
            self._self_test_ipc_ok = True
            return

        event = msg.get("event")
        if event == "property-change":
            name = msg.get("name")
            val = msg.get("data")
            if name == "time-pos":
                if val is not None:
                    self._position = max(0.0, float(val))
                    self.positionChanged.emit()
                    self._update_active_lyric()
            elif name == "duration":
                if val is not None and float(val) > 0:
                    self._duration = float(val)
                    self.durationChanged.emit()
                    if self._mpris:
                        self._mpris.emit_changed(playback=False, metadata=True)
            elif name == "pause":
                if val is not None:
                    self._paused = bool(val)
                    new_playing = (not self._paused) and (self._current_index >= 0)
                    if new_playing != self._playing:
                        self._playing = new_playing
                        self.playbackChanged.emit()
                        if self._mpris:
                            self._mpris.emit_changed(playback=True, metadata=False)
            elif name == "core-idle":
                if val is not None:
                    new_buf = bool(val) and (not self._paused) and (self._current_index >= 0)
                    if new_buf != self._buffering:
                        self._buffering = new_buf
                        self.playbackChanged.emit()
            elif name == "volume":
                if val is not None:
                    v = int(round(float(val)))
                    if v != self._volume:
                        self._volume = max(0, min(130, v))
                        self.volumeChanged.emit()
                        if self._mpris:
                            self._mpris.emit_changed(playback=False, metadata=False, volume=True)
            elif name == "mute":
                if val is not None:
                    m = bool(val)
                    if m != self._muted:
                        self._muted = m
                        self.volumeChanged.emit()
        elif event == "start-file":
            self._pending_load = False
            self._buffering = True
            self.playbackChanged.emit()
        elif event == "file-loaded":
            self._pending_load = False
            self._buffering = False
            self._playing = not self._paused
            self._set_status("")
            self.playbackChanged.emit()
            if self._mpris:
                self._mpris.emit_changed(playback=True, metadata=True)
        elif event == "end-file":
            reason = msg.get("reason")
            # Ignore "stop" caused by replacing the active stream with loadfile
            if reason == "stop" or self._pending_load:
                return
            if reason == "eof":
                if self._repeat_mode == "one" and self._current_index >= 0:
                    self.playIndex(self._current_index)
                else:
                    self._advance_auto()
            elif reason == "error":
                self._error_load_id = self._load_id
                self._set_status("Stream error — skipping to next track…")
                self._auto_advance_timer.start(1200)

    def _on_delayed_error_advance(self) -> None:
        if self._error_load_id == self._load_id and self._tracks:
            self._advance_auto()

    def shutdown(self) -> None:
        if self._mpris:
            self._mpris.close()
        try:
            if self._mpv_connected:
                self._mpv_send(["quit"])
        except Exception:
            pass
        if self._mpv_proc and self._mpv_proc.poll() is None:
            try:
                self._mpv_proc.terminate()
                self._mpv_proc.wait(timeout=1.5)
            except Exception:
                try:
                    self._mpv_proc.kill()
                except Exception:
                    pass
        for sock_path in (MPV_SOCK_PATH, UI_SOCK_PATH):
            try:
                if sock_path.exists():
                    sock_path.unlink()
            except Exception:
                pass

    # ── Queue Order Helpers ──────────────────────────────────────────────────
    def _rebuild_play_order(self, keep_current: bool = True) -> None:
        n = len(self._tracks)
        if n == 0:
            self._play_order = []
            self._order_pos = -1
            self.nextTrackChanged.emit()
            return
        if self._shuffle:
            indices = list(range(n))
            if keep_current and 0 <= self._current_index < n:
                indices.remove(self._current_index)
                random.shuffle(indices)
                self._play_order = [self._current_index] + indices
                self._order_pos = 0
            else:
                random.shuffle(indices)
                self._play_order = indices
                self._order_pos = 0 if 0 <= self._current_index < n else -1
        else:
            self._play_order = list(range(n))
            self._order_pos = self._current_index if 0 <= self._current_index < n else -1
        self.nextTrackChanged.emit()

    def _compute_next_index(self) -> int:
        if not self._tracks or not self._play_order:
            return -1
        if self._repeat_mode == "one" and 0 <= self._current_index < len(self._tracks):
            return self._current_index
        if self._order_pos < 0:
            return self._play_order[0]
        if self._order_pos + 1 < len(self._play_order):
            return self._play_order[self._order_pos + 1]
        if self._repeat_mode == "all":
            return self._play_order[0]
        return -1

    def _advance_auto(self) -> None:
        nxt = self._compute_next_index()
        if nxt >= 0:
            self.playIndex(nxt)
        else:
            self._playing = False
            self._paused = True
            self._buffering = False
            self.playbackChanged.emit()

    # ── Playlist & Search Loader ─────────────────────────────────────────────
    def _set_status(self, text: str) -> None:
        if text != self._status_message:
            self._status_message = text
            self.statusMessageChanged.emit()

    def _fetch_playlist_worker(self, raw_input: str) -> None:
        target, is_url = normalize_media_target(raw_input)
        base_cmd = ["yt-dlp", "--flat-playlist", "--dump-single-json", "--no-warnings", target]
        result = None
        err_msg = ""
        try:
            proc = subprocess.run(base_cmd, capture_output=True, text=True, timeout=35, check=False)
            if proc.returncode == 0 and proc.stdout.strip():
                result = json.loads(proc.stdout)
            elif is_url:
                # Retry once with Chrome cookies for unlisted/private playlists
                cookie_cmd = [
                    "yt-dlp",
                    "--cookies-from-browser",
                    "chrome",
                    "--flat-playlist",
                    "--dump-single-json",
                    "--no-warnings",
                    target,
                ]
                proc2 = subprocess.run(cookie_cmd, capture_output=True, text=True, timeout=35, check=False)
                if proc2.returncode == 0 and proc2.stdout.strip():
                    result = json.loads(proc2.stdout)
                else:
                    err_msg = (proc2.stderr or proc.stderr or "Failed to load playlist").strip().splitlines()[-1]
            else:
                err_msg = (proc.stderr or "No search results found").strip().splitlines()[-1]
        except Exception as exc:
            err_msg = str(exc)
        self._playlistLoaded.emit(result, err_msg)

    @Slot(object, str)
    def _on_playlist_loaded(self, data: Any, err_msg: str) -> None:
        self._playlist_loading = False
        if not data or not isinstance(data, dict):
            self._set_status(err_msg or "Could not load playlist")
            self.playlistMetaChanged.emit()
            return

        raw_entries = data.get("entries")
        if raw_entries is None and data.get("id"):
            raw_entries = [data]
        tracks: list[dict[str, Any]] = []
        for entry in raw_entries or []:
            if not isinstance(entry, dict):
                continue
            cleaned = clean_track_meta(entry)
            if cleaned:
                tracks.append(cleaned)

        if not tracks:
            self._set_status("No playable tracks found")
            self.playlistMetaChanged.emit()
            return

        raw_title = (data.get("title") or "Playlist").strip()
        if raw_title.startswith("ytsearch"):
            raw_title = f"Search: {raw_title.split(':', 1)[-1]}"
        self._playlist_title = raw_title
        self._tracks = tracks
        self._playlist_model.set_tracks(tracks)
        self._current_index = -1
        self._rebuild_play_order(keep_current=False)
        self._set_status("")
        self.playlistMetaChanged.emit()

        # Auto-start last saved track on initial startup, or track 0 on subsequent loads
        if tracks:
            if not self._has_auto_started:
                self._has_auto_started = True
                saved_idx = int(self._state.get("last_index", 0) or 0)
                start_idx = saved_idx if 0 <= saved_idx < len(tracks) else 0
            else:
                start_idx = 0
            self.playIndex(start_idx)

    # ── Lyrics Engine ────────────────────────────────────────────────────────
    def _fetch_lyrics_for_current(self, force_refresh: bool = False) -> None:
        if not (0 <= self._current_index < len(self._tracks)):
            return
        track = self._tracks[self._current_index]
        vid = track["videoId"]
        self._active_lyrics_vid = vid
        self._lyrics_model.set_lines([])
        self._lyrics_synced = False
        self._current_lyric_index = -1
        self._lyrics_status = "LOADING…"
        self.lyricsChanged.emit()
        self.lyricIndexChanged.emit()

        t = threading.Thread(
            target=self._lyrics_worker,
            args=(vid, track["title"], track["artist"], float(track["duration"]), force_refresh),
            daemon=True,
        )
        t.start()

    def _lyrics_worker(
        self, vid: str, title: str, artist: str, duration: float, force_refresh: bool
    ) -> None:
        cache_path = LYRICS_CACHE_DIR / f"{vid}.json"
        if not force_refresh and cache_path.exists():
            try:
                cached = json.loads(cache_path.read_text(encoding="utf-8"))
                if cached.get("v") == 2:
                    self._lyricsLoaded.emit(
                        vid,
                        cached.get("lines") or [],
                        cached.get("status") or "NO LYRICS",
                        bool(cached.get("synced", False)),
                    )
                    return
            except Exception:
                pass

        p_artist = primary_artist_name(artist)
        candidates: list[dict[str, Any]] = []
        if p_artist and title:
            candidates = query_lrclib({"track_name": title, "artist_name": p_artist})
        if not candidates and p_artist and title:
            candidates = query_lrclib({"q": f"{p_artist} {title}"})
        if not candidates and title:
            candidates = query_lrclib({"q": title})

        best: dict[str, Any] | None = None
        best_score = -1e9
        for cand in candidates:
            if not isinstance(cand, dict):
                continue
            sc = score_lrclib_candidate(cand, duration)
            if sc > best_score:
                best_score = sc
                best = cand

        lines: list[dict[str, Any]] = []
        status = "NO LYRICS"
        synced = False

        if best and best_score > 0:
            synced_text = (best.get("syncedLyrics") or "").strip()
            plain_text = (best.get("plainLyrics") or "").strip()
            if synced_text:
                lines = parse_lrc(synced_text)
                if lines:
                    status = "LRCLIB SYNCED"
                    synced = True
            if not lines and plain_text:
                lines = parse_plain_lyrics(plain_text)
                if lines:
                    status = "PLAIN LYRICS"
                    synced = False

        if not lines:
            cap_lines = fetch_youtube_captions(vid)
            if cap_lines:
                lines = cap_lines
                status = "YT CAPTIONS"
                synced = True

        try:
            cache_path.write_text(
                json.dumps({"v": 2, "lines": lines, "status": status, "synced": synced}, ensure_ascii=False),
                encoding="utf-8",
            )
        except Exception:
            pass

        self._lyricsLoaded.emit(vid, lines, status, synced)

    @Slot(str, object, str, bool)
    def _on_lyrics_loaded(self, vid: str, lines: Any, status: str, synced: bool) -> None:
        if vid != self._active_lyrics_vid:
            return
        self._lyrics_model.set_lines(lines if isinstance(lines, list) else [])
        self._lyrics_status = status
        self._lyrics_synced = synced
        self._current_lyric_index = -1
        self.lyricsChanged.emit()
        self._update_active_lyric(force=True)

    def _update_active_lyric(self, force: bool = False) -> None:
        if not self._lyrics_synced:
            if force and self._current_lyric_index != -1:
                self._current_lyric_index = -1
                self.lyricIndexChanged.emit()
            return
        n = self._lyrics_model.rowCount()
        if n == 0:
            return
        target_pos = self._position + 0.18
        lo, hi = 0, n - 1
        idx = -1
        while lo <= hi:
            mid = (lo + hi) // 2
            if self._lyrics_model.get_time(mid) <= target_pos:
                idx = mid
                lo = mid + 1
            else:
                hi = mid - 1
        if force or idx != self._current_lyric_index:
            self._current_lyric_index = idx
            self.lyricIndexChanged.emit()

    # ── QML Slots ────────────────────────────────────────────────────────────
    @Slot()
    def loadDefaultPlaylist(self) -> None:
        self.loadQueryOrUrl(DEFAULT_PLAYLIST_URL)

    @Slot(str)
    def loadQueryOrUrl(self, raw_text: str) -> None:
        text = raw_text.strip()
        if not text:
            return
        target, is_url = normalize_media_target(text)
        if is_url:
            self._state["last_playlist"] = text
            self._save_state()
        self._playlist_loading = True
        self._set_status("Loading playlist…" if is_url else f"Searching: {text}…")
        self.playlistMetaChanged.emit()
        threading.Thread(target=self._fetch_playlist_worker, args=(text,), daemon=True).start()

    @Slot(str)
    def setFilterText(self, text: str) -> None:
        if text != self._playlist_filter:
            self._playlist_filter = text
            self._playlist_model.set_filter(text)
            self.filterChanged.emit()

    @Slot(int)
    def playIndex(self, index: int) -> None:
        if not (0 <= index < len(self._tracks)):
            return
        track = self._tracks[index]
        self._auto_advance_timer.stop()
        self._load_id += 1
        self._pending_load = True
        self._current_index = index
        self._state["last_index"] = index
        self._save_state()
        if index in self._play_order:
            self._order_pos = self._play_order.index(index)
        else:
            self._rebuild_play_order(keep_current=True)

        self._position = 0.0
        self._duration = float(track["duration"] or 0.0)
        self._paused = False
        self._playing = True
        self._buffering = True
        self._set_status("")

        self._mpv_send(["set_property", "pause", False])
        self._mpv_send(["loadfile", track["url"], "replace"])

        self.trackChanged.emit()
        self.nextTrackChanged.emit()
        self.positionChanged.emit()
        self.durationChanged.emit()
        self.playbackChanged.emit()
        self._fetch_lyrics_for_current(force_refresh=False)
        if self._mpris:
            self._mpris.emit_changed(playback=True, metadata=True)

    @Slot()
    def togglePlayPause(self) -> None:
        if self._current_index < 0:
            if self._tracks:
                self.playIndex(0)
            return
        self.setPlaying(self._paused)

    @Slot(bool)
    def setPlaying(self, want_play: bool) -> None:
        if self._current_index < 0 and want_play and self._tracks:
            self.playIndex(0)
            return
        self._paused = not want_play
        self._playing = want_play and self._current_index >= 0
        self._mpv_send(["set_property", "pause", self._paused])
        self.playbackChanged.emit()
        if self._mpris:
            self._mpris.emit_changed(playback=True, metadata=False)

    @Slot()
    def stopPlayback(self) -> None:
        self._pending_load = True
        self._mpv_send(["stop"])
        self._playing = False
        self._paused = True
        self._buffering = False
        self._position = 0.0
        self.positionChanged.emit()
        self.playbackChanged.emit()
        if self._mpris:
            self._mpris.emit_changed(playback=True, metadata=False)

    @Slot()
    def nextTrack(self) -> None:
        if not self._tracks:
            return
        nxt = self._compute_next_index()
        if nxt < 0:
            nxt = self._play_order[0] if self._play_order else 0
        if self._repeat_mode == "one" and len(self._play_order) > 1:
            # Manual Next should still step past Repeat One
            pos = (self._order_pos + 1) % len(self._play_order)
            nxt = self._play_order[pos]
        self.playIndex(nxt)

    @Slot()
    def prevTrack(self) -> None:
        if not self._tracks:
            return
        if self._position > 4.0:
            self.seekTo(0.0)
            return
        if self._play_order:
            pos = (self._order_pos - 1) % len(self._play_order)
            self.playIndex(self._play_order[pos])

    @Slot(float)
    def seekTo(self, seconds: float) -> None:
        if self._current_index < 0:
            return
        clamped = max(0.0, seconds)
        if self._duration > 0:
            clamped = min(clamped, self._duration)
        self._position = clamped
        self._mpv_send(["seek", clamped, "absolute"])
        self.positionChanged.emit()
        self._update_active_lyric(force=True)

    @Slot(float)
    def seekRelative(self, delta: float) -> None:
        self.seekTo(self._position + delta)

    @Slot(int)
    def seekToLyric(self, index: int) -> None:
        if not self._lyrics_synced:
            return
        t = self._lyrics_model.get_time(index)
        if t >= 0:
            self.seekTo(t)

    @Slot(int)
    def setVolume(self, vol: int) -> None:
        clamped = max(0, min(130, int(vol)))
        self._volume = clamped
        if self._muted and clamped > 0:
            self._muted = False
            self._mpv_send(["set_property", "mute", False])
        self._mpv_send(["set_property", "volume", clamped])
        self._save_state()
        self.volumeChanged.emit()
        if self._mpris:
            self._mpris.emit_changed(playback=False, metadata=False, volume=True)

    @Slot()
    def toggleMute(self) -> None:
        self._muted = not self._muted
        self._mpv_send(["set_property", "mute", self._muted])
        self.volumeChanged.emit()

    @Slot()
    def toggleShuffle(self) -> None:
        self._shuffle = not self._shuffle
        self._rebuild_play_order(keep_current=True)
        self._save_state()
        self.modesChanged.emit()

    @Slot()
    def cycleRepeatMode(self) -> None:
        order = ("all", "one", "off")
        idx = order.index(self._repeat_mode) if self._repeat_mode in order else 0
        self._repeat_mode = order[(idx + 1) % len(order)]
        self._save_state()
        self.modesChanged.emit()
        self.nextTrackChanged.emit()

    @Slot()
    def refreshLyrics(self) -> None:
        self._fetch_lyrics_for_current(force_refresh=True)

    @Slot()
    def toggleTheme(self) -> None:
        if TOGGLE_THEME_SCRIPT.exists():
            try:
                subprocess.Popen(
                    [str(TOGGLE_THEME_SCRIPT), "toggle"],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                return
            except Exception:
                pass
        # Fallback local toggle if desktop script missing
        self._is_light = not self._is_light
        self._update_window_icon()
        self.themeChanged.emit()

    # ── QML Properties ───────────────────────────────────────────────────────
    def _cur_track(self) -> dict[str, Any] | None:
        if 0 <= self._current_index < len(self._tracks):
            return self._tracks[self._current_index]
        return None

    def _nxt_track(self) -> tuple[int, dict[str, Any] | None]:
        idx = self._compute_next_index()
        if 0 <= idx < len(self._tracks):
            return idx, self._tracks[idx]
        return -1, None

    @Property(bool, notify=themeChanged)
    def isLight(self) -> bool:
        return self._is_light

    @Property(QObject, constant=True)
    def playlistModel(self) -> PlaylistModel:
        return self._playlist_model

    @Property(QObject, constant=True)
    def lyricsModel(self) -> LyricsModel:
        return self._lyrics_model

    @Property(str, notify=playlistMetaChanged)
    def playlistTitle(self) -> str:
        return self._playlist_title

    @Property(int, notify=playlistMetaChanged)
    def trackCount(self) -> int:
        return len(self._tracks)

    @Property(bool, notify=playlistMetaChanged)
    def playlistLoading(self) -> bool:
        return self._playlist_loading

    @Property(str, notify=filterChanged)
    def filterText(self) -> str:
        return self._playlist_filter

    @Property(str, notify=statusMessageChanged)
    def statusMessage(self) -> str:
        return self._status_message

    @Property(int, notify=trackChanged)
    def currentIndex(self) -> int:
        return self._current_index

    @Property(str, notify=trackChanged)
    def currentVideoId(self) -> str:
        t = self._cur_track()
        return t["videoId"] if t else ""

    @Property(str, notify=trackChanged)
    def currentTitle(self) -> str:
        t = self._cur_track()
        return t["title"] if t else ""

    @Property(str, notify=trackChanged)
    def currentArtist(self) -> str:
        t = self._cur_track()
        return t["artist"] if t else ""

    @Property(str, notify=trackChanged)
    def currentThumbMax(self) -> str:
        t = self._cur_track()
        return t["thumbMax"] if t else ""

    @Property(str, notify=trackChanged)
    def currentThumbFallback(self) -> str:
        t = self._cur_track()
        return t["thumbFallback"] if t else ""

    @Property(str, notify=trackChanged)
    def currentUrl(self) -> str:
        t = self._cur_track()
        return t["url"] if t else DEFAULT_PLAYLIST_URL

    @Property(int, notify=nextTrackChanged)
    def nextTrackIndex(self) -> int:
        return self._nxt_track()[0]

    @Property(str, notify=nextTrackChanged)
    def nextTrackTitle(self) -> str:
        t = self._nxt_track()[1]
        return t["title"] if t else "End of queue"

    @Property(str, notify=nextTrackChanged)
    def nextTrackArtist(self) -> str:
        t = self._nxt_track()[1]
        return t["artist"] if t else "—"

    @Property(str, notify=nextTrackChanged)
    def nextTrackThumb(self) -> str:
        t = self._nxt_track()[1]
        return t["thumbMax"] if t else ""

    @Property(str, notify=nextTrackChanged)
    def nextTrackFallback(self) -> str:
        t = self._nxt_track()[1]
        return t["thumbFallback"] if t else ""

    @Property(str, notify=nextTrackChanged)
    def nextTrackDuration(self) -> str:
        t = self._nxt_track()[1]
        return t["durationText"] if t else "--:--"

    @Property(bool, notify=playbackChanged)
    def playing(self) -> bool:
        return self._playing

    @Property(bool, notify=playbackChanged)
    def buffering(self) -> bool:
        return self._buffering

    @Property(float, notify=positionChanged)
    def position(self) -> float:
        return self._position

    @Property(str, notify=positionChanged)
    def positionText(self) -> str:
        return fmt_time(self._position)

    @Property(float, notify=durationChanged)
    def duration(self) -> float:
        return self._duration

    @Property(str, notify=durationChanged)
    def durationText(self) -> str:
        return fmt_time(self._duration) if self._duration > 0 else "--:--"

    @Property(int, notify=volumeChanged)
    def volume(self) -> int:
        return self._volume

    @Property(bool, notify=volumeChanged)
    def muted(self) -> bool:
        return self._muted

    @Property(bool, notify=modesChanged)
    def shuffle(self) -> bool:
        return self._shuffle

    @Property(str, notify=modesChanged)
    def repeatMode(self) -> str:
        return self._repeat_mode

    @Property(str, notify=lyricsChanged)
    def lyricsStatus(self) -> str:
        return self._lyrics_status

    @Property(bool, notify=lyricsChanged)
    def lyricsSynced(self) -> bool:
        return self._lyrics_synced

    @Property(int, notify=lyricIndexChanged)
    def currentLyricIndex(self) -> int:
        return self._current_lyric_index


def try_forward_to_existing(arg: str) -> bool:
    sock = QLocalSocket()
    sock.connectToServer(str(UI_SOCK_PATH))
    if not sock.waitForConnected(180):
        return False
    msg = f"load:{arg}\n" if arg else "raise\n"
    sock.write(msg.encode("utf-8"))
    sock.flush()
    sock.waitForBytesWritten(180)
    sock.disconnectFromServer()
    return True


def main() -> int:
    args = sys.argv[1:]
    self_test = "--self-test" in args
    pos_args = [a for a in args if not a.startswith("--")]
    initial_arg = pos_args[0] if pos_args else ""

    if not self_test and try_forward_to_existing(initial_arg):
        return 0

    app = QGuiApplication(sys.argv)
    app.setApplicationName("youtube-music")
    app.setApplicationDisplayName("Athenian Music")
    QGuiApplication.setDesktopFileName("youtube-music")

    signal.signal(signal.SIGINT, lambda *_: app.quit())
    signal.signal(signal.SIGTERM, lambda *_: app.quit())

    # Ensure GLib/Ctrl+C signals are processed while Qt loop runs
    sig_pump = QTimer()
    sig_pump.setInterval(250)
    sig_pump.timeout.connect(lambda: None)
    sig_pump.start()

    backend = AthenianMusicBackend(app, initial_url=initial_arg, self_test=self_test)

    engine = QQmlApplicationEngine()
    qml_warnings: list[str] = []
    engine.warnings.connect(lambda errs: qml_warnings.extend(e.toString() for e in errs))
    ctx = engine.rootContext()
    ctx.setContextProperty("player", backend)
    ctx.setContextProperty("playlistModel", backend.playlistModel)
    ctx.setContextProperty("lyricsModel", backend.lyricsModel)

    qml_path = Path(__file__).resolve().parent / "Main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_path)))

    if not engine.rootObjects():
        print("ERROR: Failed to load Main.qml", file=sys.stderr)
        for w in qml_warnings:
            print("QML:", w, file=sys.stderr)
        backend.shutdown()
        return 1

    window = engine.rootObjects()[0]

    # Single-instance local server
    ui_server = None
    if not self_test:
        try:
            if UI_SOCK_PATH.exists():
                UI_SOCK_PATH.unlink()
        except Exception:
            pass
        ui_server = QLocalServer()
        ui_server.listen(str(UI_SOCK_PATH))

        def _on_new_client() -> None:
            client = ui_server.nextPendingConnection()
            if not client:
                return
            if client.waitForReadyRead(150):
                payload = bytes(client.readAll().data()).decode("utf-8", errors="replace").strip()
                if payload.startswith("load:"):
                    url = payload[5:].strip()
                    if url:
                        backend.loadQueryOrUrl(url)
            window.show()
            window.raise_()
            window.requestActivate()
            client.close()

        ui_server.newConnection.connect(_on_new_client)
        backend.raiseWindowRequested.connect(
            lambda: (window.show(), window.raise_(), window.requestActivate())
        )

    app.aboutToQuit.connect(backend.shutdown)

    if self_test:
        def _finish_self_test() -> None:
            ok = backend._self_test_ipc_ok and len(engine.rootObjects()) == 1 and not qml_warnings
            print(
                f"SELF_TEST rootObjects={len(engine.rootObjects())} "
                f"mpvIpcOk={backend._self_test_ipc_ok} warnings={len(qml_warnings)}"
            )
            for w in qml_warnings:
                print("QML_WARN:", w, file=sys.stderr)
            backend.shutdown()
            app.exit(0 if ok else 2)

        QTimer.singleShot(1400, _finish_self_test)

    rc = app.exec()
    if ui_server:
        ui_server.close()
    return rc


if __name__ == "__main__":
    raise SystemExit(main())
